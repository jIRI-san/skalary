#requires -Version 7.0

$maxMeetingRules = 10
# Ten names and prompts fit even at six JSON bytes per UTF-16 code unit, plus record fields.
$maxMeetingRuleSettingsBytes = 80KB
$meetingRuleIdPattern = '\A[a-f0-9]{32}\z'

function Test-MeetingRuleText($Name, $Prompt) {
    if ($Name -isnot [string] -or -not $Name.Trim() -or $Name.Length -gt 80 -or $Name -match '[\p{Cc}\p{Zl}\p{Zp}]' -or
        $Prompt -isnot [string] -or -not $Prompt.Trim() -or $Prompt.Length -gt 1200 -or
        ($Prompt -replace '[\r\n\t]') -match '\p{Cc}') { return $false }
    try {
        $null = $encoding.GetByteCount($Name)
        $null = $encoding.GetByteCount($Prompt)
    }
    catch [Text.EncoderFallbackException] { return $false }
    return $true
}

function Read-WikiMeetingRuleSet($Vault, [switch]$PreserveStoredNames) {
    $path = Join-Path $configRoot "skalary-personal-wiki-meeting-rules-$(Get-WikiVaultKey $Vault).json"
    $file = Get-VaultItem $path
    $raw = ''
    $rules = @()
    if ($file) {
        if ($file -isnot [IO.FileInfo]) { throw 'Invalid wiki meeting rule settings file.' }
        $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($file.FullName), $encoding)
        try { $bytes = $reader.ReadBytes($maxMeetingRuleSettingsBytes + 1) }
        finally { $reader.Dispose() }
        if ($bytes.Length -gt $maxMeetingRuleSettingsBytes) { throw 'Wiki meeting rule settings exceed the 80 KiB UTF-8 limit.' }
        $raw = $encoding.GetString($bytes)
        if ($raw.StartsWith([char]0xFEFF)) { $raw = $raw.Substring(1) }
        $rules = ConvertFrom-WorkMeetingJson $raw
        if ($rules -isnot [array] -or $rules.Count -gt $maxMeetingRules) {
            throw "Invalid wiki meeting rule settings: expected an array of up to $maxMeetingRules rules."
        }
        $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($rule in $rules) {
            if ($rule -isnot [System.Collections.IDictionary] -or $rule['id'] -isnot [string] -or $rule.id -cnotmatch $meetingRuleIdPattern -or
                -not (Test-MeetingRuleText $rule['name'] $rule['prompt']) -or
                ($rule.Contains('paused') -and $rule['paused'] -isnot [bool]) -or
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
        throw 'Supply a valid UTF-8 single-line rule name (up to 80 characters) and rule prompt (up to 1200 characters).'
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
        $json = (ConvertTo-Json -InputObject $rules -Compress) + "`n"
        if ($encoding.GetByteCount($json) -gt $maxMeetingRuleSettingsBytes) { throw 'Wiki meeting rule settings exceed the 80 KiB UTF-8 limit.' }
        Set-WikiFile $set.Path $json -BeforeReplace {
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
    $outcomes = ConvertFrom-WorkMeetingJson $Json
    if ($outcomes -isnot [array]) { throw 'Supply the meeting rule results as a JSON array.' }
    foreach ($entry in $outcomes) {
        if ($entry -isnot [System.Collections.IDictionary] -or $entry['id'] -isnot [string] -or
            $entry.id -cnotmatch '\A[a-f0-9]{64}\z' -or -not $Eligible.ContainsKey($entry.id)) {
            throw 'Meeting rule results must identify eligible occurrences in this visit.'
        }
        if (-not $results.ContainsKey($entry.id)) { $results[$entry.id] = [Collections.Generic.List[object]]::new() }
        # Keep one excess row to prove this candidate's result set is invalid without filling its group.
        if ($results[$entry.id].Count -le $Rules.Count) { $results[$entry.id].Add($entry) }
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
    if ($Item -isnot [IO.FileInfo]) { return }
    try {
        if ($Item.Length -gt 64KB) { return }
        $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Item.FullName), $encoding)
        try { $bytes = $reader.ReadBytes(64KB + 1) }
        finally { $reader.Dispose() }
    }
    catch [IO.DirectoryNotFoundException], [IO.PathTooLongException] { throw }
    catch [IO.IOException], [UnauthorizedAccessException] { return }
    if ($bytes.Length -gt 64KB) { return }
    # BOM auto-detection can replace the strict decoder. Select the encoding before decoding.
    $format = switch -Wildcard ([Convert]::ToHexString($bytes, 0, [Math]::Min(4, $bytes.Length))) {
        'FFFE0000' { [Text.UTF32Encoding]::new($false, $true, $true); break }
        '0000FEFF' { [Text.UTF32Encoding]::new($true, $true, $true); break }
        'FFFE*' { [Text.UnicodeEncoding]::new($false, $true, $true); break }
        'FEFF*' { [Text.UnicodeEncoding]::new($true, $true, $true); break }
        'EFBBBF*' { [Text.UTF8Encoding]::new($true, $true); break }
        default { $encoding }
    }
    $offset = $format.GetPreamble().Length
    try { $text = $format.GetString($bytes, $offset, ($bytes.Length - $offset)) }
    catch [Text.DecoderFallbackException] { return }
    $lines = $text -split '\r\n|\n|\r', 12
    if ($lines.Count -lt 11 -or ($lines[0..10] -join "`n") -cnotmatch (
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

function Get-MeetingRuleTaskPath([string]$Root, [string]$CandidateId, [string]$RuleId) {
    $id = Get-WikiDigest "$CandidateId`n$RuleId"
    return Join-Path (Join-Path $Root 'tasks') "meeting-rule-$id.md"
}

function Write-MeetingRuleTask([string]$Path, $Rule, $Candidate, [string]$Reason) {
    $label = ConvertTo-WikiText $Rule.Name 80
    $subject = if ($Candidate.Subject) { ConvertTo-WikiText $Candidate.Subject 160 } else { 'Meeting' }
    $note = ConvertTo-WikiText $Reason 280
    $source = $Candidate.Artifact.SourceUrl.Replace('&', '&amp;')
    $content = @(
        "# Meeting rule: $label", '', "Rule ID: $($Rule.Id)", "Meeting: $subject", "Occurred: $($Candidate.Start)", '',
        "Match: $note", '', "[Source](<$source>)", '', "- [ ] Review meeting match: $label - $subject"
    ) -join "`n"
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    Set-WikiFile $Path "$content`n" -NoClobber
}
