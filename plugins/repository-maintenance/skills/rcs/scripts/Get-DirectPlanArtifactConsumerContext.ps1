#requires -Version 7.0
<#
.SYNOPSIS
Returns bounded current Markdown from explicitly selected plans as untrusted historical context.

.DESCRIPTION
Active direct-workflow adapter. It reads only retained Markdown through PlanState confinement, screens
secrets, and frames accepted content once as untrusted historical context.
Use Section for an exact ATX heading or DecisionId for a decision heading or list entry in Decisions.
These selectors require one plan and one artifact and return an inclusive source line range. An
absent or ambiguous selector never returns the full artifact. Omit the selector for a full read.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateCount(1, 3)]
    [string[]]$PlanId,

    [Parameter(Mandatory)]
    [ValidateCount(1, 3)]
    [string[]]$ArtifactKind,

    [Parameter(Mandatory)]
    [ValidateCount(1, 5)]
    [string[]]$Relationship,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$RepoRoot,

    [ValidateSet('Object', 'Json')]
    [string]$Format = 'Object',

    [ValidateRange(1, 1MB)]
    [int]$MaxArtifactBytes = 128KB,

    [ValidateRange(1, 5MB)]
    [int]$MaxTotalBytes = 512KB,

    [ValidateRange(1, 3)]
    [int]$MaxCandidates = 3,

    [ValidateLength(1, 256)]
    [ValidatePattern('\A[^\r\n]*\S[^\r\n]*\z')]
    [string]$Section,

    [ValidatePattern('\ADEC-[1-9][0-9]*\z')]
    [string]$DecisionId
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking

$utf8 = [System.Text.UTF8Encoding]::new($false, $true)
$root = (Resolve-Path -LiteralPath ([System.IO.Path]::GetFullPath($RepoRoot))).Path
$corpus = New-PlanCorpusConfinementContext -RepoRoot $root
$supportedKinds = @('Intent', 'EpicIntent', 'Design', 'Decisions', 'Reviews', 'Learnings')
$supportedRelationships = @(
    'reuses', 'extends', 'supersedes', 'conflicts', 'dependency', 'sibling', 'operator-selected'
)

function New-PublicResult {
    param(
        [Parameter(Mandatory)][string]$Status,
        [AllowNull()][string]$Id,
        [AllowNull()][string]$Kind,
        [AllowNull()][string]$Path,
        [AllowNull()][string]$Relation,
        [AllowNull()][string]$Layout,
        [AllowNull()][object]$Archived,
        [AllowNull()][object]$ByteCount,
        [AllowNull()][string]$Content,
        [AllowNull()][string]$Reason,
        [object]$Range
    )

    $result = [ordered]@{
        status = $Status
        planId = $Id
        artifactKind = $Kind
        path = $Path
        relationship = $Relation
        layout = $Layout
        isArchived = $Archived
        isUntrusted = $true
        authority = 'historical-context-only'
        recordKind = if ($Kind -eq 'EpicIntent') { 'epic' } else { 'plan' }
        epicId = if ($Kind -eq 'EpicIntent') { $Id } else { $null }
        byteCount = $ByteCount
        content = $Content
        reason = $Reason
    }
    if ($Range) {
        $result['startLine'] = $Range.StartLine
        $result['endLine'] = $Range.EndLine
    }
    return [pscustomobject]$result
}

function ConvertTo-RelativePath {
    param([Parameter(Mandatory)][string]$Path)
    ([System.IO.Path]::GetRelativePath($root, $Path)).Replace('\', '/')
}

function Read-ConfinedMarkdown {
    param(
        [Parameter(Mandatory)][object]$Context,
        [Parameter(Mandatory)][string]$Path
    )

    $stream = Open-ConfinedPlanFile -Context $Context -Path $Path
    try {
        if ($stream.Length -eq 0) {
            return [pscustomobject]@{ Status = 'refused'; Bytes = 0; Content = $null; Reason = 'Artifact is empty.' }
        }
        if ($stream.Length -gt $MaxArtifactBytes) {
            return [pscustomobject]@{
                Status = 'oversized'
                Bytes = [int64]$stream.Length
                Content = $null
                Reason = "Artifact exceeds the $MaxArtifactBytes-byte limit."
            }
        }
        $bytes = [byte[]]::new([int]$stream.Length)
        $offset = 0
        while ($offset -lt $bytes.Length) {
            $read = $stream.Read($bytes, $offset, $bytes.Length - $offset)
            if ($read -eq 0) { throw "Artifact '$Path' changed while it was being read." }
            $offset += $read
        }
        $content = $utf8.GetString($bytes)
        if ([string]::IsNullOrWhiteSpace($content)) {
            return [pscustomobject]@{
                Status = 'refused'
                Bytes = [int64]$bytes.Length
                Content = $null
                Reason = 'Artifact is whitespace-only.'
            }
        }
        $secretTypes = @(Find-HighConfidenceSecret -Value $content)
        if ($secretTypes.Count -gt 0) {
            return [pscustomobject]@{
                Status = 'refused'
                Bytes = [int64]$bytes.Length
                Content = $null
                Reason = "Artifact contains high-confidence credential type(s): $($secretTypes -join ', ')."
            }
        }
        return [pscustomobject]@{
            Status = 'accepted'
            Bytes = [int64]$bytes.Length
            Content = $content
            Reason = $null
        }
    }
    finally {
        $stream.Dispose()
    }
}

function Select-MarkdownExcerpt {
    param([string]$Content)

    $lines = [regex]::Split($Content, '(?<=\n)|(?<=\r)(?!\n)')
    $headings = [System.Collections.Generic.List[object]]::new()
    $selections = [System.Collections.Generic.List[object]]::new()
    $sectionTitle = $Section.Trim()
    $decisionPrefix = if ($DecisionId) {
        '^(?:\*\*)?(?:Proposed[ \t]+)?{0}(?![A-Za-z0-9_-])' -f [regex]::Escape($DecisionId)
    }
    $fenceMarker = ''
    $inComment = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i].TrimEnd([char[]]"`r`n")
        if ($i -eq 0) { $line = $line.TrimStart([char]0xfeff) }

        $fence = [regex]::Match($line, '^ {0,3}(?<marker>`{3,}|~{3,})(?<tail>.*)$')
        if ($fenceMarker) {
            if ($fence.Success -and $fence.Groups['marker'].Value[0] -eq $fenceMarker[0] -and
                $fence.Groups['marker'].Length -ge $fenceMarker.Length -and
                [string]::IsNullOrWhiteSpace($fence.Groups['tail'].Value)) {
                $fenceMarker = ''
            }
            continue
        }
        if ($inComment -or $line -match '^[ \t]*<!--') {
            $inComment = -not $line.Contains('-->')
            continue
        }
        if ($fence.Success) {
            $fenceMarker = $fence.Groups['marker'].Value
            continue
        }

        $heading = [regex]::Match($line, '^ {0,3}(?<marker>#{1,6})(?:[ \t]+(?<title>.*)|$)')
        if ($heading.Success) {
            $entry = [pscustomobject]@{ Index = $i; Level = $heading.Groups['marker'].Length; Indent = 0 }
            $headings.Add($entry)
            $title = ($heading.Groups['title'].Value -replace '[ \t]+#+[ \t]*$', '').Trim()
            if (($Section -and [string]::Equals($title, $sectionTitle, [StringComparison]::OrdinalIgnoreCase)) -or
                ($DecisionId -and $title -imatch $decisionPrefix)) {
                $selections.Add($entry)
            }
        }
        elseif ($DecisionId) {
            $item = [regex]::Match($line, '^ {0,3}(?:[-+*]|\d{1,9}[.)])[ \t]+(?<body>.+)$')
            if ($item.Success -and $item.Groups['body'].Value -imatch $decisionPrefix) {
                $selections.Add([pscustomobject]@{ Index = $i; Level = 0; Indent = $item.Groups['body'].Index })
            }
        }
    }
    if ($selections.Count -ne 1) {
        return [pscustomobject]@{
            Status = if ($selections.Count) { 'ambiguous' } else { 'missing' }
            Bytes = $null
            Content = $null
            Reason = if ($selections.Count) { 'Selector matches multiple entries in the artifact.' }
            else { 'Selector was not found in the artifact.' }
        }
    }

    $selected = $selections[0]
    $end = $lines.Count - 1
    if ($selected.Level) {
        foreach ($heading in $headings) {
            if ($heading.Index -gt $selected.Index -and $heading.Level -le $selected.Level) {
                $end = $heading.Index - 1
                break
            }
        }
    }
    else {
        for ($i = $selected.Index + 1; $i -lt $lines.Count; $i++) {
            if ([string]::IsNullOrWhiteSpace($lines[$i])) { continue }
            if (($lines[$i].Length - $lines[$i].TrimStart(' ').Length) -lt $selected.Indent) {
                $end = $i - 1
                break
            }
        }
    }
    while ($end -gt $selected.Index -and [string]::IsNullOrWhiteSpace($lines[$end])) { $end-- }
    $excerpt = $lines[$selected.Index..$end] -join ''
    return [pscustomobject]@{
        Status = 'accepted'
        Bytes = $utf8.GetByteCount($excerpt)
        Content = $excerpt
        Reason = $null
        Range = @{ StartLine = $selected.Index + 1; EndLine = $end + 1 }
    }
}

function Select-ArtifactFields {
    param([object]$Candidate, [string[]]$Fields)

    $result = [ordered]@{}
    foreach ($field in $Fields) {
        if ($Candidate.PSObject.Properties[$field]) { $result[$field] = $Candidate.$field }
    }
    return $result
}

$ids = @($PlanId | Sort-Object -Unique)
$kinds = @($ArtifactKind | Sort-Object -Unique)
$selectingExcerpt = $Section -or $DecisionId
if ($Section -and $DecisionId) { throw 'Specify Section or DecisionId, not both.' }
if ($selectingExcerpt -and ($ids.Count -ne 1 -or $kinds.Count -ne 1 -or $kinds[0] -ceq 'Reviews')) {
    throw 'Section and DecisionId require one plan and one single-file artifact kind; Reviews is not supported.'
}
if ($DecisionId -and $kinds[0] -cne 'Decisions') { throw 'DecisionId requires ArtifactKind Decisions.' }
if ([int64]$ids.Count * [int64]$kinds.Count -gt $MaxCandidates) {
    throw "Selection exceeds the $MaxCandidates-supporting-artifact limit."
}
if ($Relationship.Count -ne 1 -and $Relationship.Count -ne $PlanId.Count) {
    throw 'Relationship must contain one value for all plans or one value aligned with each PlanId.'
}

$relationshipById = @{}
for ($index = 0; $index -lt $PlanId.Count; $index++) {
    $id = [string]$PlanId[$index]
    $relationship = [string]$(if ($Relationship.Count -eq 1) {
            $Relationship[0]
        }
        else {
            $Relationship[$index]
        })
    if ($relationship -cnotin $supportedRelationships) {
        throw "Relationship '$relationship' is not supported."
    }
    if ($relationshipById.ContainsKey($id) -and
        [string]$relationshipById[$id] -cne $relationship) {
        throw "Plan ID '$id' has conflicting relationship values."
    }
    $relationshipById[$id] = $relationship
}

$inventory = @(Get-PlanInventory -RepoRoot $root -CanonicalIdFilter $ids)
$epicInventory = @(Get-EpicInventory -RepoRoot $root | Where-Object { $_.Id -cin $ids })
$candidates = [System.Collections.Generic.List[object]]::new()
foreach ($id in $ids) {
    if ($id -cnotmatch '^(?:[0-9a-f]{6}|\d{3})$') {
        foreach ($kind in $kinds) {
            $candidates.Add((New-PublicResult -Status refused -Id $id -Kind $kind -Path $null `
                        -Relation ([string]$relationshipById[$id]) -Layout $null -Archived $null `
                        -ByteCount $null -Content $null -Reason 'Plan ID is not canonical.'))
        }
        continue
    }
    $planMatches = @($inventory | Where-Object Id -CEQ $id)
    $epicMatches = @($epicInventory | Where-Object Id -CEQ $id)
    $matches = @($planMatches) + @($epicMatches)
    if ($matches.Count -ne 1) {
        foreach ($kind in $kinds) {
            $candidates.Add((New-PublicResult -Status refused -Id $id -Kind $kind -Path $null `
                        -Relation ([string]$relationshipById[$id]) -Layout $null -Archived $null `
                        -ByteCount $null -Content $null -Reason 'Plan ID is not unique in the plan inventory.'))
        }
        continue
    }

    $plan = $matches[0]
    $isEpic = $null -ne $plan.PSObject.Properties['EpicFile']
    $context = New-PlanConfinementContext -PlanDir $plan.Path -CorpusContext $corpus
    $layout = if ($isEpic) { 'epic' } else { Get-PlanLayout -PlanDir $plan.Path }
    foreach ($kind in $kinds) {
        if ($kind -cnotin $supportedKinds) {
            $candidates.Add((New-PublicResult -Status refused -Id $id -Kind $kind -Path $null `
                        -Relation ([string]$relationshipById[$id]) -Layout $layout -Archived ([bool]$plan.IsArchived) `
                        -ByteCount $null -Content $null -Reason "Artifact kind '$kind' is not supported."))
            continue
        }

        if ($isEpic -and $kind -cne 'EpicIntent') {
            $candidates.Add((New-PublicResult -Status refused -Id $id -Kind $kind -Path $null `
                        -Relation ([string]$relationshipById[$id]) -Layout $layout `
                        -Archived ([bool]$plan.IsArchived) -ByteCount $null -Content $null `
                        -Reason 'Epic records expose only their bounded intent artifact.'))
            continue
        }
        if (-not $isEpic -and $kind -ceq 'EpicIntent') {
            $candidates.Add((New-PublicResult -Status missing -Id $id -Kind $kind `
                        -Path $null -Relation ([string]$relationshipById[$id]) -Layout $layout `
                        -Archived ([bool]$plan.IsArchived) -ByteCount $null -Content $null `
                        -Reason 'Selected ID does not resolve to an epic.'))
            continue
        }

        $paths = @()
        if ($isEpic) {
            $paths = @($plan.EpicFile)
        }
        elseif ($kind -eq 'Reviews') {
            $reviews = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Reviews -Layout $layout
            if (Test-Path -LiteralPath $reviews -PathType Container) {
                [void](Resolve-ConfinedPlanPath -Context $context -Path $reviews -PathType Container)
                $paths = @(
                    Get-ChildItem -LiteralPath $reviews -File -Force |
                        Where-Object Name -CMatch '^(?:phase-[1-9][0-9]*|final)\.md$' |
                        Sort-Object Name |
                        ForEach-Object FullName
                )
            }
        }
        else {
            $paths = @(Resolve-PlanAssetPath -PlanDir $plan.Path -Kind $kind -Layout $layout)
        }

        if ($paths.Count -eq 0) {
            $candidates.Add((New-PublicResult -Status missing -Id $id -Kind $kind `
                        -Path (ConvertTo-RelativePath (Resolve-PlanAssetPath -PlanDir $plan.Path `
                                -Kind $kind -Layout $layout)) `
                        -Relation ([string]$relationshipById[$id]) -Layout $layout `
                        -Archived ([bool]$plan.IsArchived) -ByteCount $null -Content $null `
                        -Reason 'Current Markdown artifact does not exist.'))
            continue
        }
        foreach ($path in $paths) {
            if ($candidates.Count -ge $MaxCandidates) {
                throw "Selection expands beyond the $MaxCandidates-supporting-artifact limit."
            }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
                $candidates.Add((New-PublicResult -Status missing -Id $id -Kind $kind `
                            -Path (ConvertTo-RelativePath $path) -Relation ([string]$relationshipById[$id]) `
                            -Layout $layout -Archived ([bool]$plan.IsArchived) -ByteCount $null `
                            -Content $null -Reason 'Current Markdown artifact does not exist.'))
                continue
            }
            $read = Read-ConfinedMarkdown -Context $context -Path $path
            $range = $null
            if ($selectingExcerpt -and $read.Status -ceq 'accepted') {
                $read = Select-MarkdownExcerpt -Content $read.Content
                if ($read.Status -ceq 'accepted') { $range = $read.Range }
            }
            $candidates.Add((New-PublicResult -Status $read.Status -Id $id -Kind $kind `
                        -Path (ConvertTo-RelativePath $path) -Relation ([string]$relationshipById[$id]) `
                        -Layout $layout -Archived ([bool]$plan.IsArchived) -ByteCount $read.Bytes `
                        -Content $read.Content -Reason $read.Reason -Range $range))
        }
    }
}

$accepted = @($candidates | Where-Object status -CEQ 'accepted')
$totalBytes = [int64]0
foreach ($candidate in $accepted) {
    $totalBytes += [int64]$candidate.byteCount
}
if ($totalBytes -gt $MaxTotalBytes) {
    foreach ($candidate in $accepted) {
        $candidate.status = 'oversized'
        $candidate.content = $null
        $candidate.reason = "Accepted selection exceeds the $MaxTotalBytes-byte aggregate limit."
    }
    $accepted = @()
}

$identityFields = @('planId', 'recordKind', 'epicId', 'artifactKind', 'path', 'relationship')
$rangeFields = @('startLine', 'endLine')
$metadataFields = $identityFields + @('layout', 'isArchived', 'isUntrusted', 'authority', 'byteCount') + $rangeFields
$acceptedPayload = @($accepted | ForEach-Object {
        Select-ArtifactFields -Candidate $_ -Fields ($metadataFields + 'content')
    })
$result = [pscustomobject][ordered]@{
    accepted = @($accepted | ForEach-Object {
            Select-ArtifactFields -Candidate $_ -Fields $metadataFields
        })
    diagnostics = @($candidates | Where-Object status -CNE 'accepted')
    provenance = @($accepted | ForEach-Object {
            Select-ArtifactFields -Candidate $_ -Fields ($identityFields + $rangeFields)
        })
    untrustedInput = if ($acceptedPayload.Count -gt 0) {
        ConvertTo-UntrustedReviewBlock `
            -Content (ConvertTo-Json -InputObject $acceptedPayload -Depth 10 -Compress) `
            -Label 'historical context'
    }
    else {
        $null
    }
}

if ($Format -eq 'Json') {
    $result | ConvertTo-Json -Depth 12
}
else {
    $result
}
