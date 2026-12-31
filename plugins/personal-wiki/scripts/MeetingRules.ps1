#requires -Version 7.0

function Test-MeetingRuleText($Name, $Prompt) {
    return $Name -is [string] -and $Name.Trim() -and $Name.Length -le 80 -and $Name -notmatch '[\p{Cc}\p{Zl}\p{Zp}]' -and
        $Prompt -is [string] -and $Prompt.Trim() -and $Prompt.Length -le 1200 -and
        ($Prompt -replace '[\r\n\t]') -notmatch '\p{Cc}'
}

function Read-WikiMeetingRuleSet($Vault) {
    $path = Join-Path $configRoot "skalary-personal-wiki-meeting-rules-$(Get-WikiVaultKey $Vault).json"
    $file = Get-VaultItem $path
    $raw = ''
    $rule = $null
    if ($file) {
        if ($file -isnot [IO.FileInfo] -or $file.Length -gt 8192) { throw 'Invalid wiki meeting rule settings file.' }
        $raw = [IO.File]::ReadAllText($path, $encoding)
        $rules = $raw | ConvertFrom-Json -AsHashtable -NoEnumerate
        if ($rules -isnot [array] -or $rules.Count -ne 1 -or $rules[0] -isnot [System.Collections.IDictionary]) {
            throw 'Invalid wiki meeting rule settings: expected one rule.'
        }
        $rule = $rules[0]
        if ($rule['id'] -isnot [string] -or $rule.id -cnotmatch $idPattern -or
            -not (Test-MeetingRuleText $rule['name'] $rule['prompt'])) {
            throw 'Invalid wiki meeting rule settings: expected a stable ID, name and prompt.'
        }
        $rule = [pscustomobject]@{ Id = $rule.id; Name = $rule.name; Prompt = $rule.prompt }
    }
    return [pscustomobject]@{ Path = $path; Revision = Get-WikiDigest $raw; Rule = $rule }
}

function Get-WikiMeetingRulePreview($Vault) {
    if (-not (Test-MeetingRuleText $Title $RulePrompt)) {
        throw 'Supply a single-line rule name (up to 80 characters) and a rule prompt (up to 1200 characters).'
    }
    $set = Read-WikiMeetingRuleSet $Vault
    if ($set.Rule) { throw 'This wiki already has a meeting rule.' }
    $selection = [ordered]@{ name = $Title.Trim(); prompt = $RulePrompt.Trim() }
    $proposal = ConvertTo-Json -InputObject $selection -Compress
    return [pscustomobject]@{
        Status = 'preview'; VaultRoot = $Vault.VaultRoot; VaultKey = $VaultKey
        Name = $selection.name; Prompt = $selection.prompt; SettingsPath = $set.Path
        InputId = Get-WikiDigest "$VaultKey`n$($set.Revision)`n$proposal"
    }
}

function Invoke-WikiMeetingRuleConfig {
    $vault = Get-BoundPersonalVault $VaultKey
    if ($Action -eq 'PreviewMeetingRule') { return Get-WikiMeetingRulePreview $vault }
    if (-not ($Confirmed -and $ExpectedInputId)) { throw 'Preview and explicitly confirm the meeting rule before saving.' }
    return Invoke-WorkMeetingWrite $vault {
        $preview = Get-WikiMeetingRulePreview (Get-BoundPersonalVault $VaultKey)
        if ($preview.InputId -cne $ExpectedInputId) { throw 'The meeting rule differs from the preview. Preview it again before saving.' }
        $rule = [ordered]@{ id = [guid]::NewGuid().ToString('N'); name = $preview.Name; prompt = $preview.Prompt }
        $json = ConvertTo-Json -InputObject @($rule) -Compress
        Write-NewWikiFile $preview.SettingsPath "$json`n"
        return [pscustomobject]@{ Status = 'saved'; VaultKey = $VaultKey; RuleId = $rule.id; Name = $rule.name }
    }
}

function Read-ScheduledMeetingRuleResults($Rule, $Eligible, [string]$Json) {
    $results = @{}
    if (-not $Json) { return $results }
    if (-not $Rule) { throw 'Meeting rule results require an opted-in transcript visit and a saved rule.' }
    $outcomes = $Json | ConvertFrom-Json -AsHashtable -NoEnumerate
    if ($outcomes -isnot [array] -or $outcomes.Count -gt $Eligible.Count) {
        throw 'Supply meeting rule results as a JSON array with at most one result per eligible occurrence.'
    }
    foreach ($entry in $outcomes) {
        if ($entry -isnot [System.Collections.IDictionary] -or $entry['id'] -isnot [string] -or
            $entry.id -cnotmatch '^[a-f0-9]{64}$' -or -not $Eligible.ContainsKey($entry.id) -or
            $Eligible[$entry.id].Artifact.Kind -cne 'transcript' -or $results.ContainsKey($entry.id)) {
            throw 'Meeting rule results must identify unique eligible transcript occurrences.'
        }
        $results[$entry.id] = $entry
    }
    return $results
}

function Get-ScheduledMeetingRuleGap($Rule, $Candidate, $Result) {
    if (-not $Result) { return 'missing-result' }
    foreach ($field in 'ruleId', 'eventId', 'onlineMeetingId', 'artifactId', 'status') {
        if ($Result[$field] -isnot [string]) { return 'invalid-result' }
    }
    if ($Result['ruleId'] -cne $Rule.Id -or $Result['eventId'] -cne $Candidate.EventId -or
        $Result['onlineMeetingId'] -cne $Candidate.Artifact.MeetingId -or $Result['artifactId'] -cne $Candidate.Artifact.Id) {
        return 'identity-mismatch'
    }
    if (@($Result.psbase.Keys | Where-Object { $_ -cnotin @('id', 'ruleId', 'eventId', 'onlineMeetingId', 'artifactId', 'status', 'reason') }).Count) {
        return 'invalid-result'
    }
    if ($Result['status'] -ceq 'no-match' -and $null -eq $Result['reason']) { return }
    $reason = $Result['reason']
    if ($Result['status'] -cne 'match' -or $reason -isnot [string] -or -not $reason.Trim() -or
        $reason.Length -gt 280 -or $reason -match '[\p{Cc}\p{Zl}\p{Zp}]') {
        return 'invalid-result'
    }
    if (-not $Candidate.Artifact.SourceUrl) { return 'missing-source' }
}

function Write-MeetingRuleTask([string]$Root, $Rule, $Candidate, [string]$Reason) {
    $id = Get-WikiDigest "$($Candidate.Id)`n$($Rule.Id)"
    $directory = Join-Path $Root 'tasks'
    $path = Join-Path $directory "meeting-rule-$id.md"
    $item = Get-VaultItem $path
    if ($item) {
        if ($item -isnot [IO.FileInfo]) { throw 'The existing meeting rule task path is not a regular file.' }
        return [pscustomobject]@{ Status = 'existing'; CandidateId = $Candidate.Id; RuleId = $Rule.Id; Path = $path }
    }
    $label = ConvertTo-WikiText $Rule.Name 80
    $subject = if ($Candidate.Subject) { ConvertTo-WikiText $Candidate.Subject 160 } else { 'Meeting' }
    $note = ConvertTo-WikiText $Reason 280
    $source = $Candidate.Artifact.SourceUrl.Replace('&', '&amp;')
    $content = @(
        "# Meeting rule: $label", '', "Rule ID: $($Rule.Id)", "Meeting: $subject", "Occurred: $($Candidate.Start)", '',
        "Match: $note", '', "[Source](<$source>)", '', "- [ ] Review meeting match: $label - $subject"
    ) -join "`n"
    [void][IO.Directory]::CreateDirectory($directory)
    Write-NewWikiFile $path "$content`n"
    return [pscustomobject]@{ Status = 'created'; CandidateId = $Candidate.Id; RuleId = $Rule.Id; Path = $path }
}
