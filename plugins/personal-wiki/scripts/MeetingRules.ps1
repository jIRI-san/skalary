#requires -Version 7.0

$maxMeetingRules = 10
$meetingRuleIdPattern = '\A[a-f0-9]{32}\z'

function ConvertFrom-MeetingRuleJson([string]$Json) {
    # Use PowerShell's bundled JSON library so ISO-looking strings also survive on 7.0-7.4.
    $reader = [Newtonsoft.Json.JsonTextReader]::new([IO.StringReader]::new($Json))
    try {
        $reader.DateParseHandling = 'None'
        $settings = [Newtonsoft.Json.Linq.JsonLoadSettings]@{ DuplicatePropertyNameHandling = 'Error' }
        $value = [Newtonsoft.Json.Linq.JToken]::Load($reader, $settings)
        if ($reader.Read()) { throw 'Expected a single meeting rule JSON value.' }
        $serializer = [Newtonsoft.Json.JsonSerializer]::Create(
            [Newtonsoft.Json.JsonSerializerSettings]@{ MetadataPropertyHandling = 'Ignore' })
        return ,($value.ToObject([Collections.Generic.Dictionary[string, object][]], $serializer))
    }
    finally { $reader.Close() }
}

function Test-MeetingRuleText($Name, $Prompt) {
    return $Name -is [string] -and $Name.Trim() -and $Name.Length -le 80 -and $Name -notmatch '[\p{Cc}\p{Zl}\p{Zp}]' -and
        $Prompt -is [string] -and $Prompt.Trim() -and $Prompt.Length -le 1200 -and
        ($Prompt -replace '[\r\n\t]') -notmatch '\p{Cc}'
}

function Read-WikiMeetingRuleSet($Vault, [switch]$PreserveStoredNames) {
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
            if ($rule -isnot [System.Collections.IDictionary] -or $rule['id'] -isnot [string] -or $rule.id -cnotmatch $meetingRuleIdPattern -or
                -not (Test-MeetingRuleText $rule['name'] $rule['prompt']) -or
                ($rule.ContainsKey('paused') -and $rule['paused'] -isnot [bool]) -or
                -not $ids.Add($rule.id) -or -not $names.Add($rule.name.Trim())) {
                throw 'Invalid wiki meeting rule settings: expected unique IDs and names, bounded prompts and a Boolean pause state.'
            }
        }
        $rules = @(foreach ($rule in $rules) {
            $name = if ($PreserveStoredNames) { $rule.name } else { ConvertTo-WikiSingleLineText $rule.name }
            [ordered]@{ id = $rule.id; name = $name; prompt = $rule.prompt; paused = $rule['paused'] -eq $true }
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
        $prior = $Set.Rules | Where-Object { [string]::Equals($_.id, $RuleId, [StringComparison]::Ordinal) }
        if (-not $prior) { throw 'Select an existing meeting rule ID in this wiki.' }
    }
    $priorLabel = if ($prior) { ConvertTo-WikiSingleLineText $prior.name }
    $draft = if ($Change -in @('Pause', 'Resume')) {
        $paused = $Change -eq 'Pause'
        if ($Title -or $RulePrompt) { throw 'Change the pause state by rule ID without changing its name or prompt.' }
        if ($prior.paused -eq $paused) {
            if ($paused) { throw 'This rule is already paused.' }
            throw 'This rule is already enabled.'
        }
        [ordered]@{ id = $prior.id; name = $priorLabel; prompt = $prior.prompt; paused = $paused }
    }
    else {
        [ordered]@{
            id = if ($prior) { $prior.id }
            name = ConvertTo-WikiSingleLineText $Title; prompt = $RulePrompt; paused = [bool]($prior -and $prior.paused)
        }
    }
    if (-not [string]::Equals($priorLabel, $draft.name, [StringComparison]::Ordinal) -and @($Set.Rules | Where-Object {
        -not [string]::Equals($_.id, $draft.id, [StringComparison]::Ordinal) -and
            [string]::Equals((ConvertTo-WikiSingleLineText $_.name), $draft.name, [StringComparison]::OrdinalIgnoreCase)
    }).Count) {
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
    if ($Action -eq 'PreviewMeetingRule') {
        return Get-WikiMeetingRulePreview $vault (Read-WikiMeetingRuleSet $vault -PreserveStoredNames) $RuleChange
    }
    if (-not ($Confirmed -and $ExpectedInputId)) { throw 'Preview and explicitly confirm the meeting rule before saving.' }
    $change = $Action -replace 'MeetingRule$', ''
    return Invoke-WorkMeetingWrite $vault {
        $current = Get-BoundPersonalVault $VaultKey
        $set = Read-WikiMeetingRuleSet $current -PreserveStoredNames
        $preview = Get-WikiMeetingRulePreview $current $set $change
        if ($preview.InputId -cne $ExpectedInputId) { throw 'The meeting rule differs from the preview. Preview it again before saving.' }
        $id = if ($change -eq 'Add') { [guid]::NewGuid().ToString('N') } else { $preview.RuleId }
        $prior = $set.Rules | Where-Object { [string]::Equals($_.id, $id, [StringComparison]::Ordinal) }
        # Do not collapse distinct legacy names on an edit that leaves the displayed label unchanged.
        $name = if ($prior -and [string]::Equals((ConvertTo-WikiSingleLineText $prior.name), $preview.Name,
                [StringComparison]::Ordinal)) { $prior.name } else { $preview.Name }
        $rule = [ordered]@{ id = $id; name = $name; prompt = $preview.Prompt; paused = $preview.Paused }
        $rules = @($set.Rules | Where-Object { -not [string]::Equals($_.id, $id, [StringComparison]::Ordinal) }) + @($rule)
        $json = ConvertTo-Json -InputObject $rules -Compress
        Set-WikiFile $set.Path "$json`n" -BeforeReplace {
            if ((Read-WikiMeetingRuleSet (Get-BoundPersonalVault $VaultKey)).Revision -cne $set.Revision) {
                throw 'Meeting rule settings changed during the save. Preview the change again.'
            }
        }
        return [pscustomobject]@{ Status = 'saved'; VaultKey = $VaultKey; RuleId = $rule.id; Name = $preview.Name; Paused = $rule.paused }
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
            $entry.id -cnotmatch '\A[a-f0-9]{64}\z' -or -not $Eligible.ContainsKey($entry.id)) {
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
    if (@($Result.psbase.Keys | Where-Object { $_ -cnotmatch '\A(?:id|ruleId|eventId|onlineMeetingId|artifactId|status|reason)\z' }).Count) {
        return 'invalid-result'
    }
    if ([string]::Equals($Result['status'], 'no-match', [StringComparison]::Ordinal) -and $null -eq $Result['reason']) { return }
    $reason = $Result['reason']
    if (-not [string]::Equals($Result['status'], 'match', [StringComparison]::Ordinal) -or $reason -isnot [string] -or -not $reason.Trim() -or
        $reason.Length -gt 280 -or $reason -match '[\p{Cc}\p{Zl}\p{Zp}]') {
        return 'invalid-result'
    }
    if (-not $Candidate.Artifact.SourceUrl) { return 'missing-source' }
}

function Get-ScheduledMeetingRuleGap($Rules, $Candidate, $Results) {
    if ($Candidate.Artifact.Kind -cne 'transcript') { return 'transcript-required' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($outcome in $Results) {
        $id = $outcome['ruleId']
        if ($id -isnot [string] -or -not $Rules.ContainsKey($id)) { return 'unexpected-rule' }
        if (-not $seen.Add($id)) { return 'duplicate-result' }
        $gap = Get-MeetingRuleResultGap $Candidate $outcome
        if ($gap) { return $gap }
    }
    if ($seen.Count -ne $Rules.Count) { return 'missing-result' }
}

function Read-MeetingRuleTask([IO.FileSystemInfo]$Item, [string]$ExpectedRuleId) {
    if ($Item -isnot [IO.FileInfo] -or $Item.Length -gt 64KB) { return }
    $lines = @(Get-Content -LiteralPath $Item.FullName -Encoding utf8 -TotalCount 11)
    if ($lines.Count -ne 11 -or ($lines -join "`n") -cnotmatch (
            '\A# Meeting rule: (?<label>\S[^\n]*)\n\nRule ID: (?<id>[a-f0-9]{32})\n' +
            'Meeting: (?<subject>\S[^\n]*)\nOccurred: (?<time>\S+)\n\nMatch: (?<reason>\S[^\n]*)\n\n' +
            '\[Source\]\(<(?<link>[^<>\n]+)>\)\n\n- \[[ xX]\][ \t]+\S[^\n]*\z')) { return }
    if (($ExpectedRuleId -and -not [string]::Equals($Matches.id, $ExpectedRuleId, [StringComparison]::Ordinal)) -or
        -not (Test-WorkSourceLink $Matches.link.Replace('&amp;', '&'))) { return }
    $instant = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParseExact($Matches.time, 'o', [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None, [ref]$instant)) { return }
    $label = ConvertFrom-WikiText $Matches.label
    $subject = ConvertFrom-WikiText $Matches.subject
    $reason = ConvertFrom-WikiText $Matches.reason
    if (-not $label.Trim() -or $label.Length -gt 80 -or -not $subject.Trim() -or $subject.Length -gt 160 -or
        -not $reason.Trim() -or $reason.Length -gt 280) { return }
    return [pscustomobject]@{ RuleLabel = $label; Subject = $subject; Occurred = $Matches.time; Context = $reason }
}

function Write-MeetingRuleTask([string]$Root, $Rule, $Candidate, [string]$Reason) {
    $id = Get-WikiDigest "$($Candidate.Id)`n$($Rule.Id)"
    $directory = Join-Path $Root 'tasks'
    $path = Join-Path $directory "meeting-rule-$id.md"
    $item = Get-VaultItem $path
    if ($item) {
        if (-not (Read-MeetingRuleTask $item $Rule.Id)) { return [pscustomobject]@{ Status = 'invalid-existing' } }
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
    Set-WikiFile $path "$content`n" -NoClobber
    return [pscustomobject]@{ Status = 'created'; CandidateId = $Candidate.Id; RuleId = $Rule.Id; Path = $path }
}
