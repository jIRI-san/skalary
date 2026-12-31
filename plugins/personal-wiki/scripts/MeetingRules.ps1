#requires -Version 7.0

$maxMeetingRules = 10

function ConvertFrom-MeetingRuleJson([string]$Json) {
    # Use PowerShell's bundled JSON library so ISO-looking strings also survive on 7.0-7.4.
    $settings = [Newtonsoft.Json.JsonSerializerSettings]@{
        DateParseHandling = 'None'
        MetadataPropertyHandling = 'Ignore'
    }
    return ,([Newtonsoft.Json.JsonConvert]::DeserializeObject($Json, [Collections.Generic.Dictionary[string, object][]], $settings))
}

function Test-MeetingRuleText($Name, $Prompt) {
    return $Name -is [string] -and $Name.Trim() -and $Name.Length -le 80 -and $Name -notmatch '[\p{Cc}\p{Zl}\p{Zp}]' -and
        $Prompt -is [string] -and $Prompt.Trim() -and $Prompt.Length -le 1200 -and
        ($Prompt -replace '[\r\n\t]') -notmatch '\p{Cc}'
}

function Read-WikiMeetingRuleSet($Vault) {
    $path = Join-Path $configRoot "skalary-personal-wiki-meeting-rules-$(Get-WikiVaultKey $Vault).json"
    $file = Get-VaultItem $path
    $raw = ''
    $rules = @()
    if ($file) {
        if ($file -isnot [IO.FileInfo] -or $file.Length -gt 65536) { throw 'Invalid wiki meeting rule settings file.' }
        $raw = [IO.File]::ReadAllText($path, $encoding)
        $rules = ConvertFrom-MeetingRuleJson $raw
        if ($rules -isnot [array] -or $rules.Count -gt $maxMeetingRules) {
            throw "Invalid wiki meeting rule settings: expected an array of up to $maxMeetingRules rules."
        }
        $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($rule in $rules) {
            if ($rule -isnot [System.Collections.IDictionary] -or $rule['id'] -isnot [string] -or $rule.id -cnotmatch $idPattern -or
                -not (Test-MeetingRuleText $rule['name'] $rule['prompt']) -or
                ($rule.ContainsKey('paused') -and $rule['paused'] -isnot [bool]) -or
                -not $ids.Add($rule.id) -or -not $names.Add($rule.name.Trim())) {
                throw 'Invalid wiki meeting rule settings: expected unique IDs and names, bounded prompts and a Boolean pause state.'
            }
        }
        $rules = @(foreach ($rule in $rules) {
            [ordered]@{ id = $rule.id; name = $rule.name.Trim(); prompt = $rule.prompt; paused = $rule['paused'] -eq $true }
        })
    }
    return [pscustomobject]@{ Path = $path; Revision = Get-WikiDigest $raw; Rules = $rules }
}

function Get-WikiMeetingRulePreview($Vault, $Set, [string]$Change) {
    if ($Change -in @('Add', 'Edit') -and -not (Test-MeetingRuleText $Title $RulePrompt)) {
        throw 'Supply a single-line rule name (up to 80 characters) and a rule prompt (up to 1200 characters).'
    }
    $prior = $null
    if ($Change -eq 'Add') {
        if ($RuleId) { throw 'A new meeting rule must not supply a rule ID.' }
        if ($Set.Rules.Count -ge $maxMeetingRules) { throw "This wiki already has $maxMeetingRules meeting rules." }
    }
    else {
        $prior = $Set.Rules | Where-Object id -CEQ $RuleId
        if (-not $prior) { throw 'Select an existing meeting rule ID in this wiki.' }
    }
    $draft = if ($Change -in @('Pause', 'Resume')) {
        $paused = $Change -eq 'Pause'
        if ($Title -or $RulePrompt) { throw 'Change the pause state by rule ID without changing its name or prompt.' }
        if ($prior.paused -eq $paused) {
            if ($paused) { throw 'This rule is already paused.' }
            throw 'This rule is already enabled.'
        }
        [ordered]@{ id = $prior.id; name = $prior.name; prompt = $prior.prompt; paused = $paused }
    }
    else {
        [ordered]@{ id = $RuleId; name = $Title.Trim(); prompt = $RulePrompt.Trim(); paused = [bool]($prior -and $prior.paused) }
    }
    if (@($Set.Rules | Where-Object { $_.id -cne $RuleId -and $_.name -ieq $draft.name }).Count) {
        throw 'A meeting rule with that name already exists in this wiki.'
    }
    $proposal = ConvertTo-Json -InputObject $draft -Compress
    return [pscustomobject]@{
        Status = 'preview'; VaultRoot = $Vault.VaultRoot; VaultKey = $VaultKey; Change = $Change
        RuleId = $draft.id; Name = $draft.name; Prompt = $draft.prompt; Paused = $draft.paused; SettingsPath = $Set.Path
        InputId = Get-WikiDigest "$VaultKey`n$($Set.Revision)`n$($Change.ToLowerInvariant())`n$proposal"
    }
}

function Invoke-WikiMeetingRuleConfig {
    $vault = Get-BoundPersonalVault $VaultKey
    if ($Action -eq 'ListMeetingRules') {
        return [pscustomobject]@{ VaultRoot = $vault.VaultRoot; Rules = (Read-WikiMeetingRuleSet $vault).Rules }
    }
    if ($Action -eq 'PreviewMeetingRule') { return Get-WikiMeetingRulePreview $vault (Read-WikiMeetingRuleSet $vault) $RuleChange }
    if (-not ($Confirmed -and $ExpectedInputId)) { throw 'Preview and explicitly confirm the meeting rule before saving.' }
    $change = $Action -replace 'MeetingRule$', ''
    return Invoke-WorkMeetingWrite $vault {
        $current = Get-BoundPersonalVault $VaultKey
        $set = Read-WikiMeetingRuleSet $current
        $preview = Get-WikiMeetingRulePreview $current $set $change
        if ($preview.InputId -cne $ExpectedInputId) { throw 'The meeting rule differs from the preview. Preview it again before saving.' }
        $id = if ($change -eq 'Add') { [guid]::NewGuid().ToString('N') } else { $preview.RuleId }
        $rule = [ordered]@{ id = $id; name = $preview.Name; prompt = $preview.Prompt; paused = $preview.Paused }
        $rules = @($set.Rules | Where-Object id -CNE $id) + @($rule)
        $json = ConvertTo-Json -InputObject $rules -Compress
        Set-WikiFile $set.Path "$json`n" -BeforeReplace {
            if ((Read-WikiMeetingRuleSet (Get-BoundPersonalVault $VaultKey)).Revision -cne $set.Revision) {
                throw 'Meeting rule settings changed during the save. Preview the change again.'
            }
        }
        return [pscustomobject]@{ Status = 'saved'; VaultKey = $VaultKey; RuleId = $rule.id; Name = $rule.name; Paused = $rule.paused }
    }
}

function Read-ScheduledMeetingRuleResults($Rules, $Eligible, [string]$Json) {
    $results = @{}
    if (-not $Json) { return $results }
    if (-not $Rules.Count) { throw 'Meeting rule results require an opted-in transcript visit and an enabled rule.' }
    $outcomes = ConvertFrom-MeetingRuleJson $Json
    if ($outcomes -isnot [array] -or $outcomes.Count -gt ($Eligible.Count * $maxMeetingRules)) {
        throw "Supply the meeting rule results as a JSON array of at most $maxMeetingRules results per eligible occurrence."
    }
    foreach ($entry in $outcomes) {
        if ($entry -isnot [System.Collections.IDictionary] -or $entry['id'] -isnot [string] -or
            $entry.id -cnotmatch '^[a-f0-9]{64}$' -or -not $Eligible.ContainsKey($entry.id)) {
            throw 'Meeting rule results must identify eligible occurrences in this visit.'
        }
        if (-not $results.ContainsKey($entry.id)) { $results[$entry.id] = [Collections.Generic.List[object]]::new() }
        $results[$entry.id].Add($entry)
    }
    return $results
}

function Get-MeetingRuleResultGap($Candidate, $Result) {
    foreach ($field in 'eventId', 'onlineMeetingId', 'artifactId', 'status') {
        if ($Result[$field] -isnot [string]) { return 'invalid-result' }
    }
    if (-not [string]::Equals($Result['eventId'], $Candidate.EventId, [StringComparison]::Ordinal) -or
        -not [string]::Equals($Result['onlineMeetingId'], $Candidate.Artifact.MeetingId, [StringComparison]::Ordinal) -or
        -not [string]::Equals($Result['artifactId'], $Candidate.Artifact.Id, [StringComparison]::Ordinal)) {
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

function Get-ScheduledMeetingRuleGap($Rules, $Candidate, $Results) {
    if ($Candidate.Artifact.Kind -cne 'transcript') { return 'transcript-required' }
    $seen = @{}
    foreach ($outcome in $Results) {
        $id = $outcome['ruleId']
        if ($id -isnot [string] -or $id -cnotmatch $idPattern -or -not $Rules.ContainsKey($id)) { return 'unexpected-rule' }
        if ($seen.ContainsKey($id)) { return 'duplicate-result' }
        $seen[$id] = $true
        $gap = Get-MeetingRuleResultGap $Candidate $outcome
        if ($gap) { return $gap }
    }
    if ($seen.Count -ne $Rules.Count) { return 'missing-result' }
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
