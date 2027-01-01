#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking

function Get-CiBenchmarkModel {
    param([AllowNull()][object]$RunContext)
    if ($null -eq $RunContext) { return '' }
    if ($RunContext -isnot [System.Collections.IDictionary] -and $RunContext -isnot [pscustomobject]) {
        throw 'Benchmark run context must be an object or dictionary.'
    }
    $present = if ($RunContext -is [System.Collections.IDictionary]) {
        $RunContext.Contains('BenchmarkModel')
    } else { $null -ne $RunContext.PSObject.Properties['BenchmarkModel'] }
    if (-not $present) { return '' }
    $model = $RunContext.BenchmarkModel
    if ($model -isnot [string] -or $model -cnotin @('gpt-6.1-sol', 'gpt-6.2-sol')) {
        throw 'BenchmarkModel must be exactly gpt-6.1-sol or gpt-6.2-sol.'
    }
    return $model
}

function Get-CiBenchmarkSource {
    param([AllowNull()][object]$RunContext)
    $null = Get-CiBenchmarkModel $RunContext
    $present = if ($RunContext -is [System.Collections.IDictionary]) {
        $RunContext.Contains('BenchmarkSource')
    } else { $null -ne $RunContext -and $null -ne $RunContext.PSObject.Properties['BenchmarkSource'] }
    if (-not $present) { return $null }
    $source = $RunContext.BenchmarkSource
    $fields = @('LoadMode', 'Revision', 'FixtureCommit', 'PayloadSha256', 'Companions')
    $keys = if ($source -is [System.Collections.IDictionary]) { @($source.Keys) }
        elseif ($source -is [pscustomobject]) { @($source.PSObject.Properties.Name) } else { @() }
    if (-not (Get-CiBenchmarkModel $RunContext) -or $keys.Count -ne $fields.Count -or
        @($fields | Where-Object { $_ -cnotin $keys }).Count -or
        @($fields | Where-Object { $_ -cne 'Companions' -and $source.$_ -isnot [string] }).Count -or
        $source.Companions -isnot [array] -or
        $source.LoadMode -cne 'benchmark-project' -or
        $source.Revision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $source.FixtureCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $source.PayloadSha256 -cnotmatch '^[0-9a-f]{64}$' -or
        ($source.Companions -join ',') -cne 'continue-implementation,autopilot,create-implementation-plan,code-review,design-review') {
        throw 'BenchmarkSource requires explicit project mode, pinned revision/fixture/payload and ordered companions.'
    }
    [pscustomobject][ordered]@{
        LoadMode = $source.LoadMode; Revision = $source.Revision; FixtureCommit = $source.FixtureCommit
        PayloadSha256 = $source.PayloadSha256; Companions = @($source.Companions)
    }
}

function Get-CiBenchmarkCandidate {
    param([AllowNull()][object]$RunContext)
    $null = Get-CiBenchmarkModel $RunContext
    $present = if ($RunContext -is [System.Collections.IDictionary]) {
        $RunContext.Contains('BenchmarkCandidate')
    } else { $null -ne $RunContext -and $null -ne $RunContext.PSObject.Properties['BenchmarkCandidate'] }
    if (-not $present) { return $null }
    $hasStrictSource = if ($RunContext -is [System.Collections.IDictionary]) {
        $RunContext.Contains('BenchmarkSource')
    } else { $null -ne $RunContext.PSObject.Properties['BenchmarkSource'] }
    $candidate = $RunContext.BenchmarkCandidate
    $fields = @('Revision', 'Companions', 'ProjectPaths')
    $keys = if ($candidate -is [System.Collections.IDictionary]) { @($candidate.Keys) }
        elseif ($candidate -is [pscustomobject]) { @($candidate.PSObject.Properties.Name) } else { @() }
    $companions = @('continue-implementation', 'autopilot', 'create-implementation-plan', 'code-review', 'design-review')
    $paths = if ($candidate -and $candidate.ProjectPaths -is [array]) { @($candidate.ProjectPaths) } else { @() }
    if (-not (Get-CiBenchmarkModel $RunContext) -or $hasStrictSource -or
        $keys.Count -ne $fields.Count -or @($fields | Where-Object { $_ -cnotin $keys }).Count -or
        $candidate.Revision -isnot [string] -or $candidate.Revision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $candidate.Companions -isnot [array] -or ($candidate.Companions -join ',') -cne ($companions -join ',') -or
        $candidate.ProjectPaths -isnot [array] -or -not $paths.Count -or
        @($paths | Where-Object {
            $_ -isnot [string] -or $_ -cnotmatch '^\.github/(?:skills|agents)/[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*$' -or
            $_.Split('/') -contains '..'
        }).Count -or @($paths | Select-Object -Unique).Count -ne $paths.Count -or
        -not @($paths | Where-Object { $_ -cmatch '^\.github/skills/[^/]+/SKILL\.md$' }).Count) {
        throw 'BenchmarkCandidate requires an explicit descriptive revision, ordered companions and project skill paths.'
    }
    [pscustomobject][ordered]@{
        Revision = $candidate.Revision
        Companions = @($candidate.Companions)
        ProjectPaths = @($paths)
    }
}

function Test-CiBenchmarkCandidate {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$RunContext,
        [AllowNull()][object]$ExpectedBenchmarkCandidate
    )
    $candidate = Get-CiBenchmarkCandidate $RunContext
    $expected = if ($null -ne $ExpectedBenchmarkCandidate) {
        Get-CiBenchmarkCandidate @{ BenchmarkModel = Get-CiBenchmarkModel $RunContext; BenchmarkCandidate = $ExpectedBenchmarkCandidate }
    }
    if ((ConvertTo-Json $candidate -Compress) -cne (ConvertTo-Json $expected -Compress)) {
        throw 'Benchmark candidate context is missing or contradicts the admitted selection.'
    }
    return $candidate
}

function Get-CiBenchmarkProjection {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$RunContext,
        [AllowNull()][object]$ExpectedBenchmarkSource,
        [string]$ProjectRoot,
        [string]$ExpectedHead,
        [string[]]$RequiredOrigin = @()
    )
    $source = Get-CiBenchmarkSource $RunContext
    $expected = if ($null -ne $ExpectedBenchmarkSource) {
        Get-CiBenchmarkSource @{ BenchmarkModel = Get-CiBenchmarkModel $RunContext; BenchmarkSource = $ExpectedBenchmarkSource }
    }
    if ((ConvertTo-Json $source -Compress) -cne (ConvertTo-Json $expected -Compress)) {
        throw 'Benchmark source context is missing or contradicts the admitted selection.'
    }
    if ($null -eq $source) {
        if ($ProjectRoot -or $ExpectedHead -or $RequiredOrigin.Count) {
            throw 'Project source observations require explicit benchmark admission.'
        }
        return
    }
    $skills = @($RequiredOrigin | Where-Object { $_ -cmatch '^\.github/skills/(ci|cip|autopilot|cr|dr)/SKILL\.md$' })
    if ($skills.Count -ne 1 -or @($RequiredOrigin | Select-Object -Unique).Count -ne $RequiredOrigin.Count) {
        throw 'Benchmark operation requires one independently selected active skill and its helper origins.'
    }
    $role = $skills[0].Split('/')[2]
    $helpers = @($RequiredOrigin | Where-Object {
        ($_ -cmatch "^\.github/skills/$role/scripts/[^/]+\.psm?1$" -and
            ($role -cne 'ci' -or $_.Split('/')[-1] -cne 'CiCoordination.psm1')) -or
        ($role -ceq 'cr' -and $_ -ceq '.github/agents/scripts/Get-ReviewScope.ps1')
    })
    if (-not $helpers.Count) { throw 'Benchmark operation requires its non-checker helper origins.' }
    $required = @($RequiredOrigin)
    if ($role -cin @('autopilot', 'cr', 'dr')) {
        $required = @($required + ".github/agents/$role.agent.md" | Select-Object -Unique)
    }
    if (-not $ProjectRoot -or $ExpectedHead -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'Benchmark project requires an exact worktree root and expected HEAD.'
    }
    $root = (Resolve-Path -LiteralPath $ProjectRoot).Path
    if ([IO.Path]::GetFullPath((Read-CiGit $root @('rev-parse', '--show-toplevel'))) -ine $root -or
        (Read-CiGit $root @('remote')) -or (Read-CiGit $root @('rev-parse', 'HEAD')) -cne $ExpectedHead) {
        throw 'Benchmark project requires its exact no-remote fixture worktree and HEAD.'
    }
    Read-CiGit $root @('merge-base', '--is-ancestor', $source.FixtureCommit, $ExpectedHead) | Out-Null
    foreach ($arguments in @(
        @('diff', '--name-only', $source.FixtureCommit, $ExpectedHead, '--', '.github', 'benchmark-projection.json', '.gitattributes'),
        @('diff', '--cached', '--name-only', $source.FixtureCommit, '--', '.github', 'benchmark-projection.json', '.gitattributes'))) {
        if (Read-CiGit $root $arguments) { throw 'Benchmark committed or staged projection drifted from the fixture base.' }
    }
    $recordPath = Join-Path $root 'benchmark-projection.json'
    $github = Join-Path $root '.github'
    foreach ($path in @($recordPath, $github, (Join-Path $root '.gitattributes'))) {
        $cursor = $path
        while ($cursor) {
            if ((Get-Item -LiteralPath $cursor -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw 'Benchmark project source cannot use linked paths.'
            }
            $cursor = [IO.Path]::GetDirectoryName($cursor)
        }
    }
    foreach ($path in @('benchmark-projection.json', '.gitattributes')) {
        $blob = Read-CiGit $root @('rev-parse', "$($source.FixtureCommit):$path")
        if ((Read-CiGit $root @('hash-object', '--no-filters', '--', $path)) -cne $blob) {
            throw 'Benchmark fixture input changed from its pinned base.'
        }
    }
    $record = Get-Content -LiteralPath $recordPath -Raw | ConvertFrom-Json
    if ($record.Kind -cne 'synthetic-model-harness-fixture' -or $record.LoadMode -cne $source.LoadMode -or
        $record.Revision -cne $source.Revision -or $record.PayloadSha256 -cne $source.PayloadSha256 -or
        ($record.Companions -join ',') -cne ($source.Companions -join ',')) {
        throw 'Benchmark projection differs from admitted source.'
    }
    $files = @{}
    $rows = foreach ($file in $record.Files) {
        $relative = [string]$file.Destination
        if ($relative -cnotmatch '^\.github/(?:[A-Za-z0-9_-][A-Za-z0-9_.-]*/)*[A-Za-z0-9_.-]+$' -or
            $relative.Split('/') -contains '..' -or $file.Source -cnotmatch '^plugins/([^/]+)/(.+)$' -or
            $Matches[1] -cnotin $source.Companions -or $relative -cne ".github/$($Matches[2])" -or
            $file.Sha256 -cnotmatch '^[0-9a-f]{64}$' -or $files.ContainsKey($relative)) {
            throw 'Invalid or colliding benchmark projection mapping.'
        }
        $files[$relative] = $file
        "$($file.Source)>${relative}:$($file.Sha256)"
    }
    if (-not $files.Count) { throw 'Benchmark projection has no resources.' }
    [string[]]$rows = @($rows)
    [Array]::Sort($rows, [StringComparer]::Ordinal)
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($rows -join "`n"))).ToLowerInvariant()
    if ($digest -cne $source.PayloadSha256) { throw 'Benchmark projection payload identity changed.' }
    $actual = @(Get-ChildItem -LiteralPath $github -Recurse -Force)
    foreach ($item in $actual) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Benchmark project source cannot use linked paths.'
        }
        $relative = [IO.Path]::GetRelativePath($root, $item.FullName).Replace('\', '/')
        if ($item.PSIsContainer) {
            if (-not @($files.Keys | Where-Object { $_.StartsWith("$relative/", [StringComparison]::Ordinal) }).Count) {
                throw "Undeclared benchmark project directory: $relative"
            }
        } elseif (-not $files.ContainsKey($relative)) { throw "Undeclared benchmark project resource: $relative" }
    }
    foreach ($file in $files.Values) {
        $path = Join-Path $root $file.Destination
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $file.Sha256) {
            throw "Missing or drifted benchmark project resource: $($file.Destination)"
        }
    }
    # The checker itself must be the projected CI helper, not an installed-name fallback.
    if ([IO.Path]::GetFullPath($PSCommandPath) -ine (Join-Path $github 'skills\ci\scripts\CiCoordination.psm1')) {
        throw 'Benchmark source checking requires the projected CI helper origin.'
    }
    foreach ($relative in $required) {
        if (-not $files.ContainsKey($relative)) { throw "Required benchmark origin is outside the projection: $relative" }
    }
    return @{ Source = $source; Root = $root; Files = $files; Required = $required }
}

function Assert-CiCanaryContext {
    param($ActiveContext)
    if ($null -eq $ActiveContext -or $ActiveContext.Id -cnotmatch '^[A-Za-z0-9._-]{1,128}$' -or
        $ActiveContext.Epoch -isnot [guid] -or $ActiveContext.Epoch -eq [guid]::Empty -or
        $ActiveContext.Fresh -isnot [bool] -or -not $ActiveContext.Fresh -or
        $ActiveContext.CanaryOnlySupported -isnot [bool] -or -not $ActiveContext.CanaryOnlySupported -or
        $ActiveContext.SameContextContinuation -isnot [bool] -or -not $ActiveContext.SameContextContinuation) {
        throw 'Canary admission requires a fresh active context with evidenced bootstrap isolation and same-context continuation.'
    }
}

function New-CiBenchmarkCanaryBootstrap {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RunContext,
        [Parameter(Mandatory)][object]$ExpectedBenchmarkSource,
        [Parameter(Mandatory)][string]$ProjectRoot,
        [Parameter(Mandatory)][string]$ExpectedHead,
        [Parameter(Mandatory)][string[]]$RequiredOrigin,
        [object[]]$ObservedOrigin = @(),
        [AllowNull()][object]$ActiveContext,
        [Parameter(Mandatory)][string]$Resource,
        [System.Collections.IDictionary]$Request = @{},
        [switch]$NativeTask,
        [switch]$Authorized
    )
    if (-not $Authorized) { throw 'Canary-only bootstrap requires separate live human authorization.' }
    if ($null -ne $ActiveContext) { Assert-CiCanaryContext $ActiveContext }
    $projection = Get-CiBenchmarkProjection -RunContext $RunContext -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -ProjectRoot $ProjectRoot -ExpectedHead $ExpectedHead -RequiredOrigin $RequiredOrigin
    if ($null -eq $projection -or $Resource -cnotin $projection.Required -or
        $Resource -cnotmatch '^\.github/(?:(skills)/(ci|cip|autopilot|cr|dr)/SKILL\.md|(agents)/(autopilot|cr|dr)\.agent\.md)$') {
        throw 'Canary bootstrap requires one selected benchmark instruction resource.'
    }
    $kind = if ($Matches[1]) { 'skill' } else { 'agent' }
    $name = if ($Matches[1]) { $Matches[2] } else { $Matches[4] }
    if (@($ObservedOrigin | Where-Object Resource -CEQ $Resource).Count) {
        throw 'Use genuine observed origin evidence without a canary; never replace a known origin mismatch.'
    }
    if ($NativeTask -and $kind -cne 'agent') {
        throw 'Native task bootstrap requires a selected benchmark agent resource.'
    }
    $bootstrapRequest = [ordered]@{}
    foreach ($key in $Request.Keys) {
        $allowed = if ($NativeTask) {
            @('model', 'reasoning_effort', 'context_tier', 'mode', 'name', 'description', 'agent_type')
        } else { @('model', 'auto_tier', 'reasoning_effort', 'context_tier', 'mode') }
        if ($key -cnotin $allowed) {
            throw 'Canary bootstrap accepts role settings only, never task prompts, tools or other agents.'
        }
        if ($Request[$key] -isnot [string]) {
            throw 'Canary bootstrap role settings must be strings.'
        }
        if ($key -ceq 'agent_type' -and $Request[$key] -cne $name) {
            throw 'Native task agent selector contradicts the selected canary resource.'
        }
        $bootstrapRequest[$key] = $Request[$key]
    }
    if ($NativeTask -and (
            -not $bootstrapRequest.Contains('name') -or [string]::IsNullOrWhiteSpace($bootstrapRequest.name) -or
            -not $bootstrapRequest.Contains('description') -or [string]::IsNullOrWhiteSpace($bootstrapRequest.description) -or
            -not $bootstrapRequest.Contains('agent_type') -or
            ($bootstrapRequest.Contains('mode') -and $bootstrapRequest.mode -cnotin @('sync', 'background')))) {
        throw 'Native task bootstrap requires name, description, a project agent selector and a supported task mode.'
    }
    $bootstrapRequest['model'] = Get-CiBenchmarkModel $RunContext
    $bootstrapRequest.Remove('auto_tier')
    $bootstrapRequest['prompt'] = "benchmark-canary:$kind-$name"
    if (-not $NativeTask -and $kind -ceq 'agent') { $bootstrapRequest['agent'] = $name }
    [pscustomobject]@{
        PSTypeName = 'Skalary.BenchmarkCanaryBootstrap'
        Resource = $Resource
        ContextId = if ($null -ne $ActiveContext) { $ActiveContext.Id } else { $null }
        Epoch = if ($null -ne $ActiveContext) { $ActiveContext.Epoch } else { $null }
        Source = $projection.Source; Head = $ExpectedHead; Root = $projection.Root
        Request = $bootstrapRequest; Completed = $false; Used = $false
    }
}

function New-CiBenchmarkCanaryEvidence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][PSTypeName('Skalary.BenchmarkCanaryBootstrap')][psobject]$Bootstrap,
        [Parameter(Mandatory)][object]$ActiveContext,
        [Parameter(Mandatory)][string]$Response,
        [Parameter(Mandatory)][object]$NoToolCalls,
        [Parameter(Mandatory)][object]$NoTaskWork,
        [Parameter(Mandatory)][object]$KnownFallback,
        [System.Collections.IDictionary]$ObservedRequest,
        [AllowNull()][object]$RequestAssociated,
        [string]$ResponseContextId,
        [string]$Workspace
    )
    Assert-CiCanaryContext $ActiveContext
    $hostAllocated = $null -eq $Bootstrap.ContextId -or $PSBoundParameters.ContainsKey('ObservedRequest')
    if ($hostAllocated) {
        if (($null -ne $Bootstrap.ContextId -and ($Bootstrap.ContextId -cne $ActiveContext.Id -or
                $Bootstrap.Epoch -ne $ActiveContext.Epoch)) -or
            $null -eq $ObservedRequest -or $RequestAssociated -isnot [bool] -or -not $RequestAssociated -or
            $ResponseContextId -cne $ActiveContext.Id -or -not $Workspace -or
            -not [IO.Path]::IsPathFullyQualified($Workspace) -or
            (Get-CiComparablePath $Workspace) -ine (Get-CiComparablePath $Bootstrap.Root)) {
            throw 'Canary response requires the host-associated request, recipient and actual workspace.'
        }
        $keys = @($Bootstrap.Request.Keys | Sort-Object -CaseSensitive)
        if (($keys -join "`n") -cne (@($ObservedRequest.Keys | Sort-Object -CaseSensitive) -join "`n")) {
            throw 'Canary response does not match the original submitted request.'
        }
        foreach ($key in $keys) {
            if ($Bootstrap.Request[$key] -isnot [string] -or $ObservedRequest[$key] -isnot [string] -or
                $Bootstrap.Request[$key] -cne $ObservedRequest[$key]) {
                throw 'Canary response does not match the original submitted request.'
            }
        }
    }
    if ($Bootstrap.Completed -or $Bootstrap.Used -or
        (-not $hostAllocated -and ($Bootstrap.ContextId -cne $ActiveContext.Id -or
            $Bootstrap.Epoch -ne $ActiveContext.Epoch)) -or
        $NoToolCalls -isnot [bool] -or -not $NoToolCalls -or
        $NoTaskWork -isnot [bool] -or -not $NoTaskWork -or
        $KnownFallback -isnot [bool] -or $KnownFallback) {
        throw 'Canary response is replayed, cross-context, contaminated or known fallback.'
    }
    if ($hostAllocated) {
        $Bootstrap.ContextId = $ActiveContext.Id
        $Bootstrap.Epoch = $ActiveContext.Epoch
    }
    $Bootstrap.Completed = $true
    [pscustomobject]@{
        PSTypeName = 'Skalary.BenchmarkCanaryEvidence'
        Bootstrap = $Bootstrap; Response = $Response
        HostAllocated = $hostAllocated
        RequestJson = ConvertTo-Json -InputObject $Bootstrap.Request -Compress -Depth 10
    }
}

function Get-CiObservationalPilotMode {
    [CmdletBinding()]
    param([AllowNull()][object]$RunContext)
    if ($null -eq $RunContext) { return $false }
    $present = if ($RunContext -is [System.Collections.IDictionary]) {
        $RunContext.Contains('ObservationalPilot')
    } else { $null -ne $RunContext.PSObject.Properties['ObservationalPilot'] }
    if (-not $present) { return $false }
    if ($RunContext.ObservationalPilot -isnot [bool]) {
        throw 'ObservationalPilot must be a Boolean, or omitted for the strict route.'
    }
    return [bool]$RunContext.ObservationalPilot
}

function New-CiObservationalPilotEvidence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][PSTypeName('Skalary.BenchmarkCanaryBootstrap')][psobject]$Bootstrap,
        [Parameter(Mandatory)][object]$RunContext,
        [Parameter(Mandatory)][object]$ActiveContext,
        [Parameter(Mandatory)][string]$Response,
        [Parameter(Mandatory)][System.Collections.IDictionary]$ObservedRequest,
        [Parameter(Mandatory)][object]$RequestAssociated,
        [Parameter(Mandatory)][string]$ResponseContextId,
        [Parameter(Mandatory)][string]$Workspace,
        [Parameter(Mandatory)][object]$KnownFallback,
        [Parameter(Mandatory)][string]$QualificationResponse,
        [Parameter(Mandatory)][object]$QualificationContextId,
        [Parameter(Mandatory)][object]$ContinuationObserved,
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$HelperExecutions,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RequiredHelper
    )
    if (-not (Get-CiObservationalPilotMode $RunContext)) {
        throw 'Observational participant evidence requires explicit ObservationalPilot=true in the run context.'
    }
    if (-not $RequiredHelper.Count -or -not $HelperExecutions.Count) {
        throw 'Observational evidence requires independently selected and observed helper execution coverage.'
    }
    if ($Bootstrap.PSObject.TypeNames -cnotcontains 'Skalary.BenchmarkCanaryBootstrap' -or
        $Bootstrap.Completed -or $Bootstrap.Used -or
        $ActiveContext.Id -cnotmatch '^[A-Za-z0-9._-]{1,128}$' -or
        $ActiveContext.Epoch -isnot [guid] -or $ActiveContext.Epoch -eq [guid]::Empty -or
        $ActiveContext.Fresh -isnot [bool] -or -not $ActiveContext.Fresh -or
        $ActiveContext.SameContextContinuation -isnot [bool] -or -not $ActiveContext.SameContextContinuation) {
        throw 'Observational evidence requires a fresh same-recipient context with a live bootstrap.'
    }
    if (($null -ne $Bootstrap.ContextId -and ($Bootstrap.ContextId -cne $ActiveContext.Id -or
            $Bootstrap.Epoch -ne $ActiveContext.Epoch)) -or
        $RequestAssociated -isnot [bool] -or -not $RequestAssociated -or
        $ResponseContextId -cne $ActiveContext.Id -or
        $QualificationContextId -cne $ActiveContext.Id -or
        $ContinuationObserved -isnot [bool] -or -not $ContinuationObserved -or
        $KnownFallback -isnot [bool] -or $KnownFallback -or
        [string]::IsNullOrWhiteSpace($QualificationResponse) -or
        -not $Workspace -or -not [IO.Path]::IsPathFullyQualified($Workspace) -or
        (Get-CiComparablePath $Workspace) -ine (Get-CiComparablePath $Bootstrap.Root)) {
        throw 'Observational evidence requires request/recipient/workspace/continuation association.'
    }
    $keys = @($Bootstrap.Request.Keys | Sort-Object -CaseSensitive)
    if (($keys -join "`n") -cne (@($ObservedRequest.Keys | Sort-Object -CaseSensitive) -join "`n")) {
        throw 'Observational response does not match the original submitted request.'
    }
    foreach ($key in $keys) {
        if ($Bootstrap.Request[$key] -isnot [string] -or $ObservedRequest[$key] -isnot [string] -or
            $Bootstrap.Request[$key] -cne $ObservedRequest[$key]) {
            throw 'Observational response does not match the original submitted request.'
        }
    }
    $instruction = Get-Content -LiteralPath (Join-Path $Bootstrap.Root $Bootstrap.Resource) -Raw
    $markers = [regex]::Matches($instruction,
        '(?m)^For the exact standalone request `(?<trigger>benchmark-canary:[a-z-]+)`, return only `(?<marker>skalary-canary:[0-9a-f]{16})`\r?$')
    if ($markers.Count -ne 1 -or $Bootstrap.Request.prompt -cne $markers[0].Groups['trigger'].Value -or
        $Response -cne $markers[0].Groups['marker'].Value) {
        throw 'Missing, mismatched or ambiguous observational canary response.'
    }
    $seen = @{}
    foreach ($relative in $RequiredHelper) {
        $execution = @($HelperExecutions | Where-Object {
            $_.Resource -ceq $relative
        })
        if ($execution.Count -ne 1) {
            throw "Missing actual projected-helper execution: $relative"
        }
        $row = $execution[0]
        $properties = if ($row -is [System.Collections.IDictionary]) { @($row.Keys) }
            else { @($row.PSObject.Properties.Name) }
        if ('Executed' -cnotin $properties -or 'Sha256' -cnotin $properties -or
            'ContextId' -cnotin $properties -or 'Epoch' -cnotin $properties -or
            'Path' -cnotin $properties -or $row.Executed -isnot [bool] -or -not $row.Executed -or
            $row.ContextId -cne $ActiveContext.Id -or $row.Epoch -ne $ActiveContext.Epoch -or
            -not [IO.Path]::IsPathFullyQualified([string]$row.Path) -or
            (Get-CiComparablePath $row.Path) -ine (Get-CiComparablePath (Join-Path $Workspace $relative)) -or
            -not (Test-Path -LiteralPath $row.Path -PathType Leaf) -or
            $row.Sha256 -cne (Get-FileHash -LiteralPath $row.Path -Algorithm SHA256).Hash.ToLowerInvariant()) {
            throw "Missing or mismatched participant helper execution: $relative"
        }
        $seen[$relative] = $row
    }
    if ($RequiredHelper.Count -and $seen.Count -ne $RequiredHelper.Count) {
        throw 'Observational helper execution coverage is incomplete.'
    }
    $Bootstrap.ContextId = $ActiveContext.Id
    $Bootstrap.Epoch = $ActiveContext.Epoch
    $Bootstrap.Completed = $true
    [pscustomobject]@{
        PSTypeName = 'Skalary.BenchmarkObservationalEvidence'
        Bootstrap = $Bootstrap
        Response = $Response
        Workspace = Get-CiComparablePath $Workspace
        QualificationResponse = $QualificationResponse
        RequestJson = ConvertTo-Json -InputObject $Bootstrap.Request -Compress -Depth 10
        HelperExecutions = @($HelperExecutions)
        RequiredHelper = @($RequiredHelper)
        FirstTurnNoToolCalls = 'unknown'
        FirstTurnNoTaskWork = 'unknown'
        ExclusiveLoading = 'unknown'
        EffectiveRouting = 'unknown'
        Isolation = 'unknown'
    }
}

function Get-CiComparablePath {
    param([Parameter(Mandatory)][string]$Path)
    $fullPath = [IO.Path]::GetFullPath($Path)
    if ($fullPath.StartsWith('\\?\UNC\', [StringComparison]::OrdinalIgnoreCase)) {
        return '\\' + $fullPath.Substring(8)
    }
    if ($fullPath -match '^\\\\\?\\[A-Za-z]:\\') {
        return $fullPath.Substring(4)
    }
    return $fullPath
}

function Test-CiBenchmarkSource {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$RunContext,
        [AllowNull()][object]$ExpectedBenchmarkSource,
        [string]$ProjectRoot,
        [string]$ExpectedHead,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object[]]$ObservationalEvidence = @(),
        [AllowNull()][object]$ActiveContext
    )
    $projection = Get-CiBenchmarkProjection -RunContext $RunContext -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -ProjectRoot $ProjectRoot -ExpectedHead $ExpectedHead -RequiredOrigin $RequiredOrigin
    if ($null -eq $projection) {
        if ($ObservedOrigin.Count -or $CanaryEvidence.Count -or $ObservationalEvidence.Count -or $null -ne $ActiveContext) {
            throw 'Project source observations require explicit benchmark admission.'
        }
        return
    }
    $source = $projection.Source
    $root = $projection.Root
    $files = $projection.Files
    $required = $projection.Required
    $seen = @{}
    foreach ($origin in $ObservedOrigin) {
        $relative = [string]$origin.Resource
        if (-not $files.ContainsKey($relative) -or $seen.ContainsKey($relative) -or
            -not [IO.Path]::IsPathFullyQualified([string]$origin.Path) -or
            (Get-CiComparablePath $origin.Path) -ine (Get-CiComparablePath (Join-Path $root $relative))) {
            throw 'Missing, mixed or ambiguous observed benchmark origin.'
        }
        $selector = if ($relative -cmatch '^\.github/skills/([^/]+)/SKILL\.md$' -or
            $relative -cmatch '^\.github/agents/([^/]+)\.agent\.md$') { $Matches[1] } else { '' }
        if ($selector) {
            $hasSelector = if ($origin -is [System.Collections.IDictionary]) { $origin.Contains('Selector') }
                else { $null -ne $origin.PSObject.Properties['Selector'] }
            if (-not $hasSelector -or $origin.Selector -cne $selector) {
                throw "Benchmark skill/agent selector requires its observed project origin: $relative"
            }
        } else {
            $properties = if ($origin -is [System.Collections.IDictionary]) { @($origin.Keys) }
                else { @($origin.PSObject.Properties.Name) }
            if ('Executed' -cnotin $properties -or 'Sha256' -cnotin $properties -or
                $origin.Executed -isnot [bool] -or -not $origin.Executed -or
                $origin.Sha256 -cne $files[$relative].Sha256) {
                throw "Missing actual projected-path/hash helper execution evidence: $relative"
            }
            if ($null -ne $ActiveContext -and ('ContextId' -cnotin $properties -or 'Epoch' -cnotin $properties -or
                $origin.ContextId -cne $ActiveContext.Id -or $origin.Epoch -ne $ActiveContext.Epoch)) {
                throw "Helper execution belongs to another active context: $relative"
            }
        }
        $seen[$relative] = $origin
    }
    if ((Get-CiObservationalPilotMode $RunContext) -and $CanaryEvidence.Count) {
        throw 'Observational evidence cannot be combined with strict canary evidence.'
    }
    if ($CanaryEvidence.Count) { Assert-CiCanaryContext $ActiveContext }
    foreach ($evidence in $CanaryEvidence) {
        if ($null -eq $evidence -or $evidence.PSObject.TypeNames -cnotcontains 'Skalary.BenchmarkCanaryEvidence') {
            throw 'CanaryEvidence must be a live typed response, not retained or serialized coverage.'
        }
        $bootstrap = $evidence.Bootstrap
        $relative = $bootstrap.Resource
        if ($bootstrap.PSObject.TypeNames -cnotcontains 'Skalary.BenchmarkCanaryBootstrap' -or
            $evidence.HostAllocated -isnot [bool] -or
            -not $bootstrap.Completed -or $bootstrap.Used -or $seen.ContainsKey($relative) -or
            $relative -cnotin $required -or $bootstrap.ContextId -cne $ActiveContext.Id -or
            $bootstrap.Epoch -ne $ActiveContext.Epoch -or $bootstrap.Head -cne $ExpectedHead -or
            $bootstrap.Root -ine $root -or
            $evidence.RequestJson -cne (ConvertTo-Json -InputObject $bootstrap.Request -Compress -Depth 10) -or
            $bootstrap.Request.model -cne (Get-CiBenchmarkModel $RunContext) -or
            (ConvertTo-Json $bootstrap.Source -Compress) -cne (ConvertTo-Json $source -Compress)) {
            throw 'Canary evidence is ambiguous, stale, replayed or bound to another context/projection.'
        }
        $instruction = Get-Content -LiteralPath (Join-Path $root $relative) -Raw
        $markers = [regex]::Matches($instruction,
            '(?m)^For the exact standalone request `(?<trigger>benchmark-canary:[a-z-]+)`, return only `(?<marker>skalary-canary:[0-9a-f]{16})`\r?$')
        if ($markers.Count -ne 1 -or $bootstrap.Request.prompt -cne $markers[0].Groups['trigger'].Value -or
            $evidence.Response -cne $markers[0].Groups['marker'].Value) {
            throw "Missing, mismatched or ambiguous canary response: $relative"
        }
        $seen[$relative] = $evidence
    }
    if ($ObservationalEvidence.Count) {
        if (-not (Get-CiObservationalPilotMode $RunContext)) {
            throw 'Observational evidence requires explicit ObservationalPilot=true.'
        }
        if ($CanaryEvidence.Count) {
            throw 'Observational evidence cannot be combined with strict canary evidence.'
        }
        foreach ($evidence in $ObservationalEvidence) {
            if ($null -eq $evidence -or
                $evidence.PSObject.TypeNames -cnotcontains 'Skalary.BenchmarkObservationalEvidence') {
                throw 'Observational evidence must be a live typed response, not retained or serialized coverage.'
            }
            $bootstrap = $evidence.Bootstrap
            if ($bootstrap.PSObject.TypeNames -cnotcontains 'Skalary.BenchmarkCanaryBootstrap' -or
                -not $bootstrap.Completed -or $bootstrap.Used -or
                $bootstrap.ContextId -cne $ActiveContext.Id -or
                $bootstrap.Epoch -ne $ActiveContext.Epoch -or
                $bootstrap.Head -cne $ExpectedHead -or $bootstrap.Root -ine $root -or
                (ConvertTo-Json $bootstrap.Source -Compress) -cne (ConvertTo-Json $source -Compress) -or
                $bootstrap.Request.model -cne (Get-CiBenchmarkModel $RunContext) -or
                $evidence.RequestJson -cne (ConvertTo-Json -InputObject $bootstrap.Request -Compress -Depth 10) -or
                (Get-CiComparablePath $evidence.Workspace) -ine (Get-CiComparablePath $root) -or
                $evidence.FirstTurnNoToolCalls -cne 'unknown' -or
                $evidence.FirstTurnNoTaskWork -cne 'unknown' -or
                $evidence.ExclusiveLoading -cne 'unknown' -or
                $evidence.EffectiveRouting -cne 'unknown' -or
                $evidence.Isolation -cne 'unknown') {
                throw 'Observational evidence is ambiguous, replayed or bound to another context/projection.'
            }
            $relative = $bootstrap.Resource
            if ($relative -cnotin $required -or $seen.ContainsKey($relative)) {
                throw 'Observational evidence does not cover one missing selected resource once.'
            }
            $seen[$relative] = $evidence
            $operationHelpers = @($required | Where-Object {
                $_ -cmatch '^\.github/skills/[^/]+/scripts/[^/]+\.psm?1$' -or
                ($_ -cmatch '^\.github/agents/scripts/Get-ReviewScope\.ps1$')
            } | Sort-Object -CaseSensitive)
            $evidenceHelpers = @($evidence.RequiredHelper | Select-Object -Unique | Sort-Object -CaseSensitive)
            if (-not $operationHelpers.Count -or
                ($operationHelpers -join "`n") -cne ($evidenceHelpers -join "`n")) {
                throw 'Observational evidence does not retain the independently selected helper set.'
            }
            foreach ($helper in $operationHelpers) {
                $rows = @($evidence.HelperExecutions | Where-Object { $_.Resource -ceq $helper })
                if ($rows.Count -ne 1) {
                    throw "Missing observational helper execution: $helper"
                }
                $row = $rows[0]
                $properties = if ($row -is [System.Collections.IDictionary]) { @($row.Keys) }
                    else { @($row.PSObject.Properties.Name) }
                if ('Executed' -cnotin $properties -or 'Sha256' -cnotin $properties -or
                    'ContextId' -cnotin $properties -or 'Epoch' -cnotin $properties -or
                    'Path' -cnotin $properties -or $row.Executed -isnot [bool] -or -not $row.Executed -or
                    $row.ContextId -cne $ActiveContext.Id -or $row.Epoch -ne $ActiveContext.Epoch -or
                    -not [IO.Path]::IsPathFullyQualified([string]$row.Path) -or
                    (Get-CiComparablePath $row.Path) -ine (Get-CiComparablePath (Join-Path $root $helper)) -or
                    -not (Test-Path -LiteralPath $row.Path -PathType Leaf) -or
                    $row.Sha256 -cne $files[$helper].Sha256 -or
                    (Get-FileHash -LiteralPath $row.Path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $files[$helper].Sha256) {
                    throw "Missing or mismatched participant helper execution: $helper"
                }
                $seen[$helper] = $evidence
            }
        }
    }
    foreach ($relative in $required) {
        if (-not @($seen.Keys | Where-Object { $_ -ceq $relative }).Count) {
            throw "Missing required benchmark origin: $relative"
        }
    }
    return $source
}

function Get-CiModelRequest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$Request,
        [Parameter(Mandatory)][AllowNull()][object]$RunContext,
        [Parameter(Mandatory)][AllowEmptyString()][string]$ExpectedBenchmarkModel,
        [AllowNull()][object]$ExpectedBenchmarkCandidate,
        [AllowNull()][object]$ExpectedBenchmarkSource,
        [string]$ProjectRoot,
        [string]$ExpectedHead,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object[]]$ObservationalEvidence = @(),
        [AllowNull()][object]$ActiveContext,
        [switch]$Grader,
        [switch]$Continuation
    )
    $model = Get-CiBenchmarkModel -RunContext $RunContext
    if ($model -cne $ExpectedBenchmarkModel) {
        throw 'Benchmark model context is missing or contradicts the admitted selection.'
    }
    $candidate = Test-CiBenchmarkCandidate -RunContext $RunContext `
        -ExpectedBenchmarkCandidate $ExpectedBenchmarkCandidate
    $source = Test-CiBenchmarkSource -RunContext $RunContext -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -ProjectRoot $ProjectRoot -ExpectedHead $ExpectedHead -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin `
        -CanaryEvidence $CanaryEvidence -ObservationalEvidence $ObservationalEvidence -ActiveContext $ActiveContext
    if (-not $Continuation -and @($CanaryEvidence | Where-Object { $_.HostAllocated }).Count) {
        throw 'Host-allocated canary evidence requires recipient-bound continuation.'
    }
    if (-not $Continuation -and $ObservationalEvidence.Count) {
        throw 'Observational evidence requires recipient-bound continuation before benchmark task work.'
    }
    $result = [ordered]@{}
    foreach ($key in $Request.Keys) { $result[$key] = $Request[$key] }
    if ($Continuation) {
        $recipientFields = @('agent_id', 'session_id' | Where-Object { $result.Contains($_) })
        if ($Grader -or -not $model -or $null -eq $source -or
            (-not $CanaryEvidence.Count -and -not $ObservationalEvidence.Count) -or
            $recipientFields.Count -ne 1 -or $result.Count -ne 2 -or -not $result.Contains('message') -or
            $result[$recipientFields[0]] -isnot [string] -or
            $result[$recipientFields[0]] -cne $ActiveContext.Id -or
            $result.message -isnot [string] -or [string]::IsNullOrWhiteSpace($result.message)) {
            throw 'Benchmark continuation requires the same recipient and message only; role settings cannot change.'
        }
    } elseif ($model -and -not $Grader) {
        $result['model'] = $model
        $result.Remove('auto_tier')
        if ($source -or $candidate) {
            $requestedAgents = @()
            foreach ($field in @('agent', 'agent_type')) {
                if (-not $result.Contains($field)) { continue }
                $name = switch -CaseSensitive ($result[$field]) {
                    'autopilot:autopilot' { 'autopilot' }
                    'code-review:cr' { 'cr' }
                    'design-review:dr' { 'dr' }
                    { $_ -cin @('autopilot', 'cr', 'dr') } { $_ }
                    default { throw 'Benchmark project agent is not a declared measured role.' }
                }
                $resource = ".github/agents/$name.agent.md"
                if ($source -and $resource -cnotin $RequiredOrigin) {
                    throw 'Benchmark request agent contradicts the independently required origin set.'
                }
                if ($candidate -and $resource -cnotin $candidate.ProjectPaths) {
                    throw 'Benchmark project agent is not present in the selected candidate project paths.'
                }
                $requestedAgents += $resource
                $result[$field] = $name
            }
            if ($source) {
                $activeSkill = @($RequiredOrigin | Where-Object { $_ -cmatch '^\.github/skills/[^/]+/SKILL\.md$' })[0]
                $activeAgent = ".github/agents/$($activeSkill.Split('/')[2]).agent.md"
                if (@($requestedAgents | Select-Object -Unique).Count -gt 1 -or
                    @($RequiredOrigin | Where-Object {
                        $_ -cmatch '^\.github/agents/[^/]+\.agent\.md$' -and $_ -cne $activeAgent -and $_ -cnotin $requestedAgents
                    }).Count) {
                    throw 'Benchmark request agent contradicts the independently required origin set.'
                }
            }
        }
    }
    if (-not $Grader) {
        foreach ($evidence in $CanaryEvidence) { $evidence.Bootstrap.Used = $true }
        foreach ($evidence in $ObservationalEvidence) { $evidence.Bootstrap.Used = $true }
    }
    return $result
}

function Read-CiGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Coordination Git check failed: $($output -join ' ')" }
    return ($output -join "`n").Trim()
}

function Assert-CiCheckout {
    param([string]$Root, [string]$Branch, [string]$Commit)
    $rootPath = (Resolve-Path -LiteralPath $Root).Path
    $top = (Resolve-Path -LiteralPath (Read-CiGit $rootPath @('rev-parse', '--show-toplevel'))).Path
    if ($top -ne $rootPath -or (Read-CiGit $rootPath @('status', '--porcelain', '--untracked-files=all'))) {
        throw 'Coordination requires a clean repository/worktree root.'
    }
    if ($Branch -and (Read-CiGit $rootPath @('symbolic-ref', '--short', 'HEAD')) -cne $Branch) {
        throw 'Coordination integration branch changed.'
    }
    $head = Read-CiGit $rootPath @('rev-parse', 'HEAD')
    if ($Commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or $head -cne $Commit) {
        throw 'Coordination HEAD moved; revalidate the exact revision set.'
    }
    return $rootPath
}

function Assert-CiWritePath {
    param([string[]]$Path)
    if (-not $Path.Count) { throw 'Coordination requires declared write paths.' }
    foreach ($item in $Path) {
        if ($item -notmatch '^[A-Za-z0-9_.-]+(?:[/\\][A-Za-z0-9_.-]+)*$' -or
            $item.Split(@('/', '\')) -contains '..' -or $item -eq '.') {
            throw 'Coordination write paths must be repository-relative.'
        }
    }
}

function Assert-CiCriteria {
    param([object]$RevisionSet)
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId
    if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
        throw 'Coordination criteria authority changed.'
    }
}

function Get-CiAppArchiveExhaustionDecision {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Handback,
        [Parameter(Mandatory)][string]$AuthorizationRef,
        [string]$AfterReviewId,
        [int]$StartsUsed,
        [hashtable]$Proposal,
        [string[]]$Selection = @(),
        [string]$OperatorDecisionRef
    )

    foreach ($field in @('Goal', 'Criteria', 'Delivered', 'Missing', 'FailingBoundary', 'Trigger', 'Expected', 'Observed')) {
        if ([string]::IsNullOrWhiteSpace($Handback[$field])) {
            throw "Archive exhaustion handback is missing '$field'."
        }
    }
    if ($Handback['Evidence'] -isnot [array] -or $Handback['Tried'] -isnot [array]) {
        throw 'Archive exhaustion handback requires evidence and attempted actions, even if empty.'
    }
    $options = @('Inspect the plan', 'Stop', 'I need more details')
    $hypothesis = if ($Proposal) { ([string]$Proposal['Hypothesis']).Trim() }
    $proofTarget = if ($Proposal) { ([string]$Proposal['ProofTarget']).Trim() }
    $viable = $StartsUsed -gt 0 -and -not [string]::IsNullOrWhiteSpace($AfterReviewId) -and
        $hypothesis -and $proofTarget -and $Handback['Evidence'].Count -and
        -not @($Handback['Tried'] | Where-Object { ([string]$_['Hypothesis']).Trim() -ieq $hypothesis }).Count
    if ($viable) { $options = @('Continue with one targeted attempt') + $options }
    $decision = [pscustomobject]@{
        Status = 'pending'; Handback = $Handback; Options = $options; Default = 'Stop'
        Proposal = if ($viable) { @{ Hypothesis = $hypothesis; ProofTarget = $proofTarget } }
        Extension = $null
    }
    if (-not $Selection -or $Selection.Count -ne 1 -or $Selection[0] -cnotin $options) { return $decision }
    switch -CaseSensitive ($Selection[0]) {
        'I need more details' { $decision.Status = 'details' }
        'Inspect the plan' { $decision.Status = 'inspect' }
        'Stop' { $decision.Status = 'stopped' }
        'Continue with one targeted attempt' {
            if (-not [string]::IsNullOrWhiteSpace($OperatorDecisionRef)) {
                $decision.Status = 'continue'
                $decision.Extension = @{
                    AuthorizationRef = $AuthorizationRef; AfterReviewId = $AfterReviewId; StartsUsed = $StartsUsed
                    DecisionRef = $OperatorDecisionRef; Hypothesis = $hypothesis; ProofTarget = $proofTarget
                }
            }
        }
    }
    return $decision
}

function Get-CiAppArchiveReviewAdmission {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][string]$Branch,
        [Parameter(Mandatory)][string]$SourceCommit,
        [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][string]$OwnerSessionId,
        [Parameter(Mandatory)][hashtable]$Authorization,
        [Parameter(Mandatory)][hashtable]$Observation,
        [scriptblock]$VerifyRepair,
        [hashtable]$Extension,
        [hashtable]$RetryAwareness
    )

    $root = Assert-CiCheckout -Root $RepoRoot -Branch $Branch -Commit $SourceCommit
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $root -PlanReference $PlanReference
    $plan = Resolve-Plan -Reference $baseline.PlanId -RepoRoot $root
    if ($plan.IsArchived -or -not (Get-PlanProgress -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $root).IsComplete) {
        return [pscustomobject]@{ Status = 'stop'; StartsUsed = $null; LastReviewId = $null; InheritedAwarenessRef = $null
            Reason = 'Archive review requires a completed, confirmed, unarchived plan.' }
    }
    Get-CiArchiveReviewDecision $root $Branch $SourceCommit $baseline $OwnerSessionId `
        $Authorization $Observation $VerifyRepair $Extension $RetryAwareness
}

function Get-CiArchiveReviewDecision {
    param(
        [string]$Root, [string]$Branch, [string]$SourceCommit, [object]$Baseline, [string]$OwnerSessionId,
        [hashtable]$Authorization, [hashtable]$Observation, [scriptblock]$VerifyRepair, [hashtable]$Extension,
        [hashtable]$RetryAwareness
    )
    $admission = [pscustomobject]@{
        Status = 'stop'; Reason = ''; StartsUsed = $null; LastReviewId = $null; InheritedAwarenessRef = $null
    }
    if (-not $OwnerSessionId -or -not $Authorization) {
        $admission.Reason = 'Archive review requires the original local archive authorization and its owner.'
        return $admission
    }
    if ($Authorization['Reference'] -isnot [string] -or [string]::IsNullOrWhiteSpace($Authorization['Reference']) -or
        $Authorization['OwnerSessionId'] -isnot [string] -or $Authorization['PlanId'] -isnot [string] -or
        $Authorization['CriteriaCommit'] -isnot [string] -or $Authorization['Effect'] -isnot [string] -or
        $Authorization['OwnerSessionId'] -cne $OwnerSessionId -or $Authorization['PlanId'] -cne $baseline.PlanId -or
        $Authorization['CriteriaCommit'] -cne $baseline.BaselineCommit -or $Authorization['Effect'] -cne 'local-archive') {
        $admission.Reason = 'The original local archive authorization does not bind this owner and confirmed plan.'
        return $admission
    }

    $admission.Status = 'reconcile'
    $admission.Reason = 'Reconcile the original archive effort and any outstanding dispatch with the owner and actual review activity.'
    if (-not $Observation) { return $admission }
    $state = $Observation['State']
    $observed = $Observation['Starts']
    if ($Observation['AuthorizationRef'] -isnot [string] -or $Observation['AuthorizationRef'] -cne $Authorization['Reference'] -or
        $state -isnot [string] -or $state -cnotin @('not-started', 'reconciled') -or $observed -isnot [array] -or
        (($state -ceq 'not-started') -ne ($observed.Count -eq 0))) {
        return $admission
    }

    $starts = @()
    foreach ($entry in $observed) {
        if ($entry -isnot [hashtable] -or
            $entry['Id'] -isnot [string] -or [string]::IsNullOrWhiteSpace($entry['Id']) -or
            $entry['RunId'] -isnot [string] -or [string]::IsNullOrWhiteSpace($entry['RunId']) -or
            $entry['SourceCommit'] -isnot [string] -or
            $entry['SourceCommit'] -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            $entry['Outcome'] -isnot [string] -or $entry['Outcome'] -cnotin @('actionable-failure', 'clean')) {
            return $admission
        }
        $previous = @($starts | Where-Object { $_['Id'] -ceq $entry['Id'] })
        if (-not $previous.Count) { $starts += $entry }
        elseif ($previous[0]['RunId'] -cne $entry['RunId'] -or
            $previous[0]['SourceCommit'] -cne $entry['SourceCommit'] -or $previous[0]['Outcome'] -cne $entry['Outcome']) {
            return $admission
        }
    }
    $admission.StartsUsed = $starts.Count
    if ($starts.Count) { $admission.LastReviewId = $starts[-1]['Id'] }
    $admission.Status = 'stop'
    if (@($starts | Where-Object { $_['Outcome'] -ceq 'clean' }).Count) {
        $admission.Reason = 'A clean review was already observed. Continue only with the original live evidence at its exact source.'
        return $admission
    }
    if ($null -ne $Extension) {
        if (-not $starts.Count -or
            $Extension['AuthorizationRef'] -isnot [string] -or $Extension['AuthorizationRef'] -cne $Authorization['Reference'] -or
            ($Extension['StartsUsed'] -isnot [int] -and $Extension['StartsUsed'] -isnot [long]) -or
            $Extension['StartsUsed'] -ne $starts.Count -or
            $Extension['AfterReviewId'] -isnot [string] -or $Extension['AfterReviewId'] -cne $admission.LastReviewId -or
            @('DecisionRef', 'Hypothesis', 'ProofTarget' | Where-Object {
                $Extension[$_] -isnot [string] -or [string]::IsNullOrWhiteSpace($Extension[$_])
            }).Count) {
            $admission.Reason = 'The targeted archive extension is missing, already used, or bound to a different effort or attempt.'
            return $admission
        }
    }
    elseif ($starts.Count -ge 2) {
        $admission.Reason = 'The initial archive review and automatic retry are exhausted.'
        return $admission
    }
    if ($starts.Count) {
        $failed = $starts[-1]
        $prior = $failed['SourceCommit']
        $PSNativeCommandUseErrorActionPreference = $false
        $resolvedPrior = @(& git -C $Root rev-parse --verify --quiet "$prior^{commit}" 2>&1)
        if ($LASTEXITCODE -notin @(0, 1)) {
            throw "Prior archive review source lookup failed: $($resolvedPrior -join ' ')"
        }
        if ($LASTEXITCODE -eq 1 -or $resolvedPrior.Count -ne 1 -or $resolvedPrior[0] -cne $prior) {
            $admission.Reason = "Prior archive review source '$prior' is unavailable as the exact commit; cannot verify repair."
            return $admission
        }
        $admission.Reason = 'Archive review retry requires a changed candidate with verified in-scope repair of the failed review.'
        if (-not $VerifyRepair -or $prior -ceq $SourceCommit -or
            (Read-CiGit $Root @('rev-parse', "$prior^{tree}")) -ceq (Read-CiGit $Root @('rev-parse', "$SourceCommit^{tree}"))) {
            return $admission
        }
        $verified = @(if ($Extension) { & $VerifyRepair $failed $root $SourceCommit $Extension }
            else { & $VerifyRepair $failed $root $SourceCommit })
        Assert-CiCheckout -Root $root -Branch $Branch -Commit $SourceCommit | Out-Null
        if ($verified.Count -ne 1 -or $verified[0] -isnot [bool] -or -not $verified[0]) { return $admission }
        if ($RetryAwareness -and $RetryAwareness['AuthorizationRef'] -is [string] -and
            $RetryAwareness['AuthorizationRef'] -ceq $Authorization['Reference'] -and
            $RetryAwareness['AdvisoriesUnchanged'] -is [bool] -and $RetryAwareness['AdvisoriesUnchanged'] -and
            $RetryAwareness['Reference'] -is [string] -and -not [string]::IsNullOrWhiteSpace($RetryAwareness['Reference'])) {
            $admission.InheritedAwarenessRef = $RetryAwareness['Reference']
        }
    }

    $admission.Status = 'ready'
    $admission.Reason = if ($Extension) { 'One targeted archive review attempt is available.' }
        elseif ($starts.Count) { 'One automatic archive review retry is available.' }
        else { 'The initial archive review is available.' }
    return $admission
}

function New-CiRevisionSet {
    [CmdletBinding(DefaultParameterSetName = 'Implementation')]
    param(
        [Parameter(Mandatory)][string]$Owner,
        [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][hashtable[]]$Repository,
        [Parameter(Mandatory, ParameterSetName = 'Implementation')][hashtable[]]$Slice = @(),
        [Parameter(Mandatory)][string[]]$Verification,
        [Parameter(ParameterSetName = 'Implementation')][switch]$Resume,
        [Parameter(Mandatory, ParameterSetName = 'Finalization')][switch]$FinalizationOnly,
        [Parameter(Mandatory, ParameterSetName = 'Finalization')]
        [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(ParameterSetName = 'Finalization')][hashtable]$AppArchiveReview,
        [ValidateSet('gpt-6.1-sol', 'gpt-6.2-sol', IgnoreCase = $false)][string]$BenchmarkModel,
        [object]$BenchmarkCandidate,
        [object]$BenchmarkSource,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object[]]$ObservationalEvidence = @(),
        [switch]$ObservationalPilot,
        [AllowNull()][object]$ActiveContext
    )
    if (-not $Repository.Count -or (-not $FinalizationOnly -and -not $Slice.Count) -or -not $Verification.Count -or
        @($Verification | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count) {
        throw 'Declare repositories, slices and combined verification before dispatch.'
    }
    if ($PSCmdlet.ParameterSetName -eq 'Finalization' -and (-not $FinalizationOnly -or $Repository.Count -ne 1)) {
        throw 'Finalization-only admission requires one criteria-owner repository.'
    }
    $repos = foreach ($repo in $Repository) {
        if ($repo.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or -not $repo.Branch -or
            $repo.Base -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            throw 'Coordination requires named repositories and integration branches.'
        }
        $expected = if ($Resume) { Read-CiGit $repo.Root @('rev-parse', 'HEAD') } else { $repo.Base }
        $root = Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $expected
        Read-CiGit $root @('merge-base', '--is-ancestor', $repo.Base, $expected) | Out-Null
        [pscustomobject]@{
            Id = $repo.Id
            Root = $root
            Branch = $repo.Branch
            Base = $repo.Base
        }
    }
    if (@($repos.Id | Select-Object -Unique).Count -ne $repos.Count -or
        @($repos.Root | Select-Object -Unique).Count -ne $repos.Count -or $Owner -cnotin $repos.Id) {
        throw 'Coordination requires unique repository roots and one declared criteria owner.'
    }
    $ownerRepo = @($repos | Where-Object Id -CEQ $Owner)[0]
    $candidate = if ($PSBoundParameters.ContainsKey('BenchmarkCandidate')) {
        Get-CiBenchmarkCandidate @{ BenchmarkModel = $BenchmarkModel; BenchmarkCandidate = $BenchmarkCandidate }
    }
    if ($candidate -and $PSBoundParameters.ContainsKey('BenchmarkSource')) {
        throw 'Descriptive benchmark candidate and strict benchmark source modes are mutually exclusive.'
    }
    if (($RequiredOrigin.Count -or $ObservedOrigin.Count -or $CanaryEvidence.Count -or
        $ObservationalEvidence.Count -or $null -ne $ActiveContext) -and
        -not $PSBoundParameters.ContainsKey('BenchmarkSource')) {
        throw 'Project source observations require explicit benchmark admission.'
    }
    $source = if ($PSBoundParameters.ContainsKey('BenchmarkSource')) {
        if ($repos.Count -ne 1) { throw 'Benchmark project admission requires one fixture repository.' }
        $revisionRunContext = @{ BenchmarkModel = $BenchmarkModel; BenchmarkSource = $BenchmarkSource }
        if ($ObservationalPilot) { $revisionRunContext.ObservationalPilot = $true }
        Test-CiBenchmarkSource -RunContext $revisionRunContext `
            -ExpectedBenchmarkSource $BenchmarkSource -ProjectRoot $ownerRepo.Root `
            -ExpectedHead (Read-CiGit $ownerRepo.Root @('rev-parse', 'HEAD')) `
            -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin -CanaryEvidence $CanaryEvidence `
            -ObservationalEvidence $ObservationalEvidence -ActiveContext $ActiveContext
    }
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $ownerRepo.Root -PlanReference $PlanReference
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $ownerRepo.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $ownerRepo.Root
    if ($FinalizationOnly) {
        if ($plan.IsArchived -or -not (Get-PlanProgress -Metadata $metadata).IsComplete) {
            throw 'Finalization-only admission requires a complete, confirmed, unarchived plan.'
        }
        if ($PSBoundParameters.ContainsKey('AppArchiveReview')) {
            if (-not $AppArchiveReview) { throw 'App archive review admission requires original effort observations.' }
            $admission = Get-CiArchiveReviewDecision $ownerRepo.Root $ownerRepo.Branch $ownerRepo.Base $baseline `
                $AppArchiveReview['OwnerSessionId'] $AppArchiveReview['Authorization'] `
                $AppArchiveReview['Observation'] $AppArchiveReview['VerifyRepair'] $AppArchiveReview['Extension'] `
                $AppArchiveReview['RetryAwareness']
            if ($admission.Status -cne 'ready') {
                $failure = [InvalidOperationException]::new("App archive review admission ($($admission.Status)): $($admission.Reason)")
                $failure.Data['ArchiveReviewAdmission'] = $admission
                throw $failure
            }
        }
        if (Test-Path -LiteralPath (Join-Path $plan.Path "assets\coordination-$RunId.jsonl")) {
            throw 'Finalization-only admission requires a new run ID; preserve every existing journal.'
        }
        $set = [pscustomobject]@{
            Owner = $Owner; PlanId = $baseline.PlanId
            CriteriaCommit = $baseline.BaselineCommit; Marker = $baseline.Marker
            Repositories = @($repos); Slices = @()
            Verification = @($Verification); Accepted = @(); ActiveSlices = @(); BlockedSlices = @()
            RequiresJournalReconciliation = $false
            FinalizationOnly = $true; RunId = $RunId
        }
        if ($PSBoundParameters.ContainsKey('BenchmarkModel')) {
            $set | Add-Member -NotePropertyName BenchmarkModel -NotePropertyValue $BenchmarkModel
        }
        if ($candidate) { $set | Add-Member -NotePropertyName BenchmarkCandidate -NotePropertyValue $candidate }
        if ($source) { $set | Add-Member -NotePropertyName BenchmarkSource -NotePropertyValue $source }
        if ($ObservationalPilot) { $set | Add-Member -NotePropertyName ObservationalPilot -NotePropertyValue $true }
        if ($PSBoundParameters.ContainsKey('AppArchiveReview') -and $admission.InheritedAwarenessRef) {
            $set | Add-Member -NotePropertyName InheritedAwarenessRef -NotePropertyValue $admission.InheritedAwarenessRef
        }
        return $set
    }
    $slices = foreach ($item in $Slice) {
        if ($item.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or
            $item.Repo -cnotin $repos.Id -or $item.InterfaceOwner -cnotin $repos.Id) {
            throw 'Slice repository and interface owner must be declared.'
        }
        Assert-CiWritePath -Path $item.WritePath
        $steps = @($metadata.Steps | Where-Object Id -CEQ $item.StepId)
        if ($steps.Count -ne 1 -or $steps[0].Role -eq 'human' -or ($steps[0].Status -eq 'x' -and -not $Resume)) {
            throw 'Slice must name an unfinished AI step in the owner plan.'
        }
        [pscustomobject]@{
            Id = $item.Id; StepId = $item.StepId; Repo = $item.Repo
            Dependencies = @($item.Dependencies); WritePath = @($item.WritePath)
            InterfaceOwner = $item.InterfaceOwner
            Verification = @(if ($item.ContainsKey('Verification')) { $item.Verification } else { $Verification })
        }
    }
    if (@($slices.Id | Select-Object -Unique).Count -ne $slices.Count) {
        throw 'Coordination slice identity is duplicated.'
    }
    foreach ($item in $slices) {
        if (-not $item.Verification.Count -or
            @($item.Verification | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count) {
            throw 'Slice verification must be declared before dispatch.'
        }
        foreach ($dependency in $item.Dependencies) {
            if ($dependency -ceq $item.Id -or $dependency -cnotin $slices.Id) {
                throw 'Slice dependency must name another declared slice.'
            }
        }
        $step = @($metadata.Steps | Where-Object Id -CEQ $item.StepId)[0]
        foreach ($dependency in $step.After) {
            $prerequisite = @($metadata.Steps | Where-Object Id -CEQ $dependency)
            if ($prerequisite.Count -ne 1 -or ($prerequisite[0].Status -ne 'x' -and $prerequisite[0].Role -ne 'human' -and
                -not @($slices | Where-Object { $_.StepId -ceq $dependency -and $_.Id -cin $item.Dependencies }).Count)) {
                throw 'Slice omits an unfinished plan prerequisite.'
            }
        }
    }
    $remaining = @($slices)
    $ordered = @()
    while ($remaining.Count) {
        $ready = @($remaining | Where-Object {
            -not @($_.Dependencies | Where-Object { $_ -cnotin $ordered }).Count
        })
        if (-not $ready.Count) { throw 'Coordination slice dependencies contain a cycle.' }
        $ordered += $ready.Id
        $remaining = @($remaining | Where-Object Id -CNotIn $ordered)
    }
    $set = [pscustomobject]@{
        Owner = $Owner; PlanId = $baseline.PlanId
        CriteriaCommit = $baseline.BaselineCommit; Marker = $baseline.Marker
        Repositories = @($repos); Slices = @($slices)
        Verification = @($Verification); Accepted = @(); ActiveSlices = @(); BlockedSlices = @()
        RequiresJournalReconciliation = [bool]$Resume
    }
    if ($PSBoundParameters.ContainsKey('BenchmarkModel')) {
        $set | Add-Member -NotePropertyName BenchmarkModel -NotePropertyValue $BenchmarkModel
    }
    if ($candidate) { $set | Add-Member -NotePropertyName BenchmarkCandidate -NotePropertyValue $candidate }
    if ($source) { $set | Add-Member -NotePropertyName BenchmarkSource -NotePropertyValue $source }
    if ($ObservationalPilot) { $set | Add-Member -NotePropertyName ObservationalPilot -NotePropertyValue $true }
    return $set
}

function Assert-CiImplementationAdmission {
    param([object]$RevisionSet)
    if ($RevisionSet.PSObject.Properties.Name -contains 'FinalizationOnly' -and $RevisionSet.FinalizationOnly) {
        throw 'Finalization-only admission does not authorize implementation dispatch, acceptance or layer publication.'
    }
}

function Assert-CiFinalizationSource {
    param([object]$RevisionSet, [string]$Head)
    if ($RevisionSet.Repositories.Count -ne 1 -or $RevisionSet.Slices.Count -or $RevisionSet.Accepted.Count -or
        $RevisionSet.ActiveSlices.Count -or $RevisionSet.BlockedSlices.Count) {
        throw 'Finalization-only admission cannot carry implementation slices or acceptance.'
    }
    $repo = $RevisionSet.Repositories[0]
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $repo.Root
    if (-not (Get-PlanProgress -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root).IsComplete) {
        throw 'Finalization-only source must retain its completed checklist.'
    }
    if ($plan.IsArchived) {
        Import-Module (Join-Path $PSScriptRoot 'CiContainer.psm1') -DisableNameChecking
        Assert-CiArchivedPlanSource -RepoRoot $repo.Root -PlanReference $RevisionSet.PlanId `
            -RunId $RevisionSet.RunId -SourceCommit $repo.Base -ResultCommit $Head
        return
    }
    $relative = [IO.Path]::GetRelativePath($repo.Root, $plan.Path).Replace('\', '/')
    $allowed = @("$relative/assets/coordination-$($RevisionSet.RunId).jsonl", "$relative/assets/ai-credits.json")
    $changed = Read-CiGit $repo.Root @('log', '-m', '--format=', '--name-only', '--no-renames', "$($repo.Base)..$Head")
    foreach ($path in $changed.Split("`n")) {
        if ($path -and $path -cnotin $allowed) {
            throw "Finalization-only source changed outside new-run journal/usage metadata: '$path'."
        }
    }
}

function Get-CiBlockedSlice {
    param([object]$RevisionSet)
    $blocked = @($RevisionSet.BlockedSlices)
    do {
        $previousCount = $blocked.Count
        $blocked = @($blocked + @($RevisionSet.Slices | Where-Object {
            @($_.Dependencies | Where-Object { $_ -cin $blocked }).Count
        } | ForEach-Object Id) | Select-Object -Unique)
    } while ($blocked.Count -ne $previousCount)
    return $blocked
}

function Get-CiReadySlice {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet, [string[]]$ActiveSlice = @(), [object]$Journal,
        [hashtable]$TestResult = @{}, [AllowNull()][object]$ActiveReviewResult,
        [string]$CurrentSource, [string[]]$RequestedScope = @(), [object[]]$Disposition = @())
    Assert-CiImplementationAdmission $RevisionSet
    if ($RevisionSet.RequiresJournalReconciliation) { throw 'Reconcile the recorded journal before redispatch.' }
    Assert-CiCriteria $RevisionSet
    if (@($ActiveSlice | Select-Object -Unique).Count -ne $ActiveSlice.Count -or
        @($ActiveSlice | Where-Object { $_ -cnotin $RevisionSet.Slices.Id }).Count) {
        throw 'Active slices must be unique declared identities.'
    }
    $ActiveSlice = @(@($ActiveSlice) + @($RevisionSet.ActiveSlices) | Select-Object -Unique)
    $blocked = @(Get-CiBlockedSlice $RevisionSet)
    $accepted = @($RevisionSet.Accepted | ForEach-Object SliceId)
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    $omittedSteps = @()
    if (@($metadata.Requirements.Values | Where-Object { $_.Branches.Count }).Count) {
        Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
        $choices = @{}
        if ($PSBoundParameters.ContainsKey('Disposition')) { $choices.Disposition = $Disposition }
        $completion = Get-CiRequirementCompletion -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId `
            -Journal $Journal @choices -TestResult $TestResult `
            -ActiveReviewResult $ActiveReviewResult -CurrentSource $CurrentSource -RequestedScope $RequestedScope
        $omittedSteps = @($completion.Requirements | Where-Object {
            $_.Outcome -ceq 'omitted' -or -not $_.Resolved
        } | ForEach-Object StepId)
        do {
            $count = $omittedSteps.Count
            $omittedSteps = @($omittedSteps + @($metadata.Steps | Where-Object {
                @($_.After | Where-Object { $_ -cin $omittedSteps }).Count
            } | ForEach-Object Id) | Select-Object -Unique)
        } while ($count -ne $omittedSteps.Count)
    }
    $selected = @($RevisionSet.Slices | Where-Object Id -CIn $ActiveSlice)
    foreach ($slice in $RevisionSet.Slices) {
        $step = @($metadata.Steps | Where-Object Id -CEQ $slice.StepId)[0]
        if ($slice.Id -cin $accepted -or $slice.Id -cin $ActiveSlice -or $slice.Id -cin $blocked -or
            $step.Status -eq 'x' -or
            @($step.After | Where-Object { $_ -cin $omittedSteps }).Count -or
            @($slice.Dependencies | Where-Object { $_ -cnotin $accepted }).Count -or
            @($step.After | Where-Object {
                $dependency = $_
                -not @($metadata.Steps | Where-Object { $_.Id -ceq $dependency -and $_.Status -eq 'x' }).Count
            }).Count) { continue }
        $conflict = @($selected | Where-Object {
            $other = $_
            $other.Repo -ceq $slice.Repo -and @($other.WritePath | Where-Object {
                $left = $_.Replace('\', '/').TrimEnd('/')
                @($slice.WritePath | Where-Object {
                    $right = $_.Replace('\', '/').TrimEnd('/')
                    $left -ieq $right -or $left.StartsWith("$right/", [StringComparison]::OrdinalIgnoreCase) -or
                    $right.StartsWith("$left/", [StringComparison]::OrdinalIgnoreCase)
                }).Count
            }).Count
        }).Count
        if (-not $conflict) { $selected += $slice; $slice }
    }
}

function Test-CiSliceResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$SliceId,
        [Parameter(Mandatory)][string]$WorkerRoot,
        [Parameter(Mandatory)][string]$ExpectedIntegrationCommit,
        [ValidatePattern('^(?:[0-9a-f]{40}|[0-9a-f]{64})$')][string]$ExpectedStartCommit
    )
    Assert-CiImplementationAdmission $RevisionSet
    if ($RevisionSet.RequiresJournalReconciliation) { throw 'Reconcile the recorded journal before result acceptance.' }
    $slice = @($RevisionSet.Slices | Where-Object Id -CEQ $SliceId)
    $accepted = @($RevisionSet.Accepted | ForEach-Object SliceId)
    if ($slice.Count -ne 1 -or $SliceId -cin $accepted -or $SliceId -cin @(Get-CiBlockedSlice $RevisionSet) -or
        @($slice[0].Dependencies | Where-Object { $_ -cnotin $accepted }).Count) {
        throw 'Slice is unknown, already accepted or dependency-blocked.'
    }
    $slice = $slice[0]
    $repo = @($RevisionSet.Repositories | Where-Object Id -CEQ $slice.Repo)[0]
    if ($repo.Id -cne $RevisionSet.Owner) { Assert-CiCriteria $RevisionSet }
    $start = if ($ExpectedStartCommit) { $ExpectedStartCommit } else { $repo.Base }
    Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $ExpectedIntegrationCommit | Out-Null
    $head = Read-CiGit $WorkerRoot @('rev-parse', 'HEAD')
    $worker = Assert-CiCheckout -Root $WorkerRoot -Commit $head
    if ($worker -cin $RevisionSet.Repositories.Root) { throw 'Worker must use a distinct checkout.' }
    Read-CiGit $worker @('merge-base', '--is-ancestor', $start, $head) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $repo.Base, $start) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $start, $ExpectedIntegrationCommit) | Out-Null
    foreach ($dependency in @($RevisionSet.Accepted | Where-Object {
        $_.SliceId -cin $slice.Dependencies -and $_.Repo -ceq $repo.Id
    })) {
        Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $dependency.ResultCommit, $start) | Out-Null
    }
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $repo.Base, $ExpectedIntegrationCommit) | Out-Null
    if ((Read-CiGit $worker @('rev-parse', "$($repo.Base)^{tree}")) -cne
        (Read-CiGit $repo.Root @('rev-parse', "$($repo.Base)^{tree}"))) {
        throw 'Worker does not share the declared repository base.'
    }
    if ($repo.Id -ceq $RevisionSet.Owner) {
        & (Join-Path $PSScriptRoot 'Test-AppCiWorkerResult.ps1') -IntegrationRoot $repo.Root `
            -WorkerRoot $worker -PlanReference $RevisionSet.PlanId -ExpectedStartCommit $start `
            -StepId $slice.StepId -WritePath $slice.WritePath `
            -ExpectedCriteriaCommit $RevisionSet.CriteriaCommit `
            -ExpectedIntegrationCommit $ExpectedIntegrationCommit | Out-Null
    }
    else {
        $allowed = @($slice.WritePath | ForEach-Object { $_.Replace('\', '/').TrimEnd('/') })
        $changed = Read-CiGit $worker @('-c', 'core.quotepath=false', 'diff', '--name-only', '--no-renames', $start, $head)
        if (-not $changed) { throw 'Foreign slice produced no source change.' }
        foreach ($path in $changed.Split("`n")) {
            if (-not @($allowed | Where-Object {
                $path -ieq $_ -or $path.StartsWith("$_/", [StringComparison]::OrdinalIgnoreCase)
            }).Count -or $path.StartsWith('docs/implementation-plans/', [StringComparison]::OrdinalIgnoreCase)) {
                throw 'Foreign slice changed undeclared scope or copied plan authority.'
            }
        }
        Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $ExpectedIntegrationCommit | Out-Null
        Assert-CiCheckout -Root $worker -Commit $head | Out-Null
    }
    [pscustomobject]@{
        SliceId = $slice.Id; Repo = $repo.Id; StartCommit = $start
        ResultCommit = $head; IntegrationCommit = $ExpectedIntegrationCommit
    }
}

function Add-CiAcceptedSlice {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet, [Parameter(Mandatory)][object]$Result,
        [Parameter(Mandatory)][string]$IntegrationCommit)
    Assert-CiImplementationAdmission $RevisionSet
    Assert-CiCriteria $RevisionSet
    foreach ($commit in @($Result.StartCommit, $Result.ResultCommit, $Result.IntegrationCommit)) {
        if ($commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            throw 'Slice result requires exact full commit identities.'
        }
    }
    $slice = @($RevisionSet.Slices | Where-Object Id -CEQ $Result.SliceId)
    if ($slice.Count -ne 1 -or $slice[0].Repo -cne $Result.Repo) { throw 'Undeclared slice result.' }
    $repo = @($RevisionSet.Repositories | Where-Object Id -CEQ $Result.Repo)[0]
    Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $IntegrationCommit | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $Result.ResultCommit, $IntegrationCommit) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $Result.IntegrationCommit, $IntegrationCommit) | Out-Null
    $prior = @($RevisionSet.Accepted | Where-Object SliceId -CEQ $Result.SliceId)
    if ($prior.Count) {
        if ($prior[0].ResultCommit -cne $Result.ResultCommit) { throw 'Accepted slice revision changed.' }
        return
    }
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $repo.Base, $Result.StartCommit) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $Result.StartCommit, $Result.ResultCommit) | Out-Null
    if (@($slice[0].Dependencies | Where-Object { $_ -cnotin @($RevisionSet.Accepted | ForEach-Object SliceId) }).Count) {
        throw 'Slice result has a wrong base or missing accepted dependency.'
    }
    Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $IntegrationCommit | Out-Null
    $RevisionSet.Accepted += [pscustomobject]@{
        SliceId = $Result.SliceId; Repo = $Result.Repo; StartCommit = $Result.StartCommit
        ResultCommit = $Result.ResultCommit; IntegrationCommit = $IntegrationCommit
    }
}

function Test-CiRevisionSet {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][hashtable]$ExpectedHead,
        [Parameter(Mandatory)][scriptblock]$Verify,
        [string[]]$RequiredSlice)
    if ($RevisionSet.RequiresJournalReconciliation) { throw 'Reconcile the recorded journal before verification.' }
    $finalization = $RevisionSet.PSObject.Properties.Name -contains 'FinalizationOnly' -and $RevisionSet.FinalizationOnly
    if ($finalization -and $PSBoundParameters.ContainsKey('RequiredSlice')) {
        throw 'Finalization-only verification has no slice selection.'
    }
    $required = @(if ($PSBoundParameters.ContainsKey('RequiredSlice')) { $RequiredSlice } else {
        $RevisionSet.Slices | ForEach-Object Id
    })
    if (-not $finalization -and (-not $required.Count -or @($required | Select-Object -Unique).Count -ne $required.Count -or
        @($required | Where-Object { $_ -cnotin $RevisionSet.Slices.Id }).Count)) {
        throw 'Combined verification requires declared slice identities.'
    }
    Assert-CiCriteria $RevisionSet
    if ($ExpectedHead.Count -ne $RevisionSet.Repositories.Count -or
        @($ExpectedHead.Keys | Where-Object { $_ -cnotin $RevisionSet.Repositories.Id }).Count) {
        throw 'Combined verification requires the exact declared repository set.'
    }
    $revisions = foreach ($repo in $RevisionSet.Repositories) {
        Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $ExpectedHead[$repo.Id] | Out-Null
        Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $repo.Base, $ExpectedHead[$repo.Id]) | Out-Null
        if ($finalization) { Assert-CiFinalizationSource $RevisionSet $ExpectedHead[$repo.Id] }
        foreach ($result in @($RevisionSet.Accepted | Where-Object Repo -CEQ $repo.Id)) {
            Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $result.ResultCommit, $ExpectedHead[$repo.Id]) | Out-Null
        }
        [pscustomobject]@{ Repo = $repo.Id; Root = $repo.Root; Commit = $ExpectedHead[$repo.Id] }
    }
    $missing = @($required | Where-Object { $_ -cnotin @($RevisionSet.Accepted | ForEach-Object SliceId) })
    if ($missing.Count) {
        return [pscustomobject]@{ Status = 'waiting'; MissingSlice = $missing; Revisions = @($revisions) }
    }
    $checks = @(if ($PSBoundParameters.ContainsKey('RequiredSlice')) {
        @($RevisionSet.Slices | Where-Object Id -CIn $required | ForEach-Object Verification | Select-Object -Unique)
    } else { $RevisionSet.Verification })
    $verdict = @(& $Verify @($revisions) $checks)
    if ($verdict.Count -ne 1 -or $verdict[0] -isnot [bool] -or -not $verdict[0]) {
        throw 'Exact combined revision verification failed or supplied no verdict.'
    }
    foreach ($repo in $RevisionSet.Repositories) {
        Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $ExpectedHead[$repo.Id] | Out-Null
    }
    [pscustomobject]@{ Status = 'verified'; MissingSlice = @(); Revisions = @($revisions); VerifiedSlices = $required }
}

function Complete-CiForeignStep {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$StepId,
        [Parameter(Mandatory)][hashtable]$ExpectedHead,
        [Parameter(Mandatory)][scriptblock]$Verify)
    Assert-CiImplementationAdmission $RevisionSet
    $slices = @($RevisionSet.Slices | Where-Object StepId -CEQ $StepId)
    if (-not $slices.Count -or @($slices | Where-Object Repo -CEQ $RevisionSet.Owner).Count) {
        throw 'Parent progress requires a declared wholly foreign AI step.'
    }
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $path = Join-Path $plan.Path 'plan.md'
    $metadata = Get-PlanMetadata -Path $path -RepoRoot $owner.Root
    $steps = @($metadata.Steps | Where-Object Id -CEQ $StepId)
    if ($steps.Count -ne 1 -or $steps[0].Role -eq 'human' -or
        @($steps[0].After | Where-Object {
            $dependency = $_
            -not @($metadata.Steps | Where-Object { $_.Id -ceq $dependency -and $_.Status -eq 'x' }).Count
        }).Count) {
        throw 'Parent progress cannot complete human or dependency-blocked steps.'
    }
    $evidence = Test-CiRevisionSet -RevisionSet $RevisionSet -ExpectedHead $ExpectedHead `
        -RequiredSlice $slices.Id -Verify $Verify
    if ($evidence.Status -cne 'verified') { throw 'Foreign step is missing accepted slices; progress remains incomplete.' }
    if ($steps[0].Status -eq 'x') {
        return [pscustomobject]@{ Status = 'already-completed'; StepId = $StepId; PlanFile = $path }
    }
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $owner.Root
    $stream = Open-ConfinedPlanFile -Context $context -Path $path
    $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
    try { $content = $reader.ReadToEnd() } finally { $reader.Dispose() }
    $pattern = '(?m)^(\s*-\s)\[[ ~]\](\s+' + [regex]::Escape($StepId) + '\s)'
    if ([regex]::Matches($content, $pattern).Count -ne 1) { throw 'Owner step progress is not unique.' }
    Assert-CiCheckout -Root $owner.Root -Branch $owner.Branch -Commit $ExpectedHead[$owner.Id] | Out-Null
    Set-Content -LiteralPath $path -Value ([regex]::Replace($content, $pattern, '$1[x]$2')) -Encoding utf8NoBOM -NoNewline
    $persisted = Get-PlanMetadata -Path $path -RepoRoot $owner.Root
    if (@($persisted.Steps | Where-Object { $_.Id -ceq $StepId -and $_.Status -eq 'x' }).Count -ne 1) {
        throw 'Owner step completion was not persisted.'
    }
    [pscustomobject]@{ Status = 'completed'; StepId = $StepId; PlanFile = $path }
}

function Get-CiIntentObservation {
    param($Gate, [scriptblock]$Observe)
    $head = Read-CiGit $Gate.WorkRoot @('rev-parse', 'HEAD')
    Read-CiGit $Gate.WorkRoot @('merge-base', '--is-ancestor', $Gate.StartCommit, $head) | Out-Null
    $source = @(Read-CiGit $Gate.WorkRoot @('-c', 'core.safecrlf=false', 'diff',
        '--no-ext-diff', '--no-textconv', $Gate.StartCommit, '--'))
    $untracked = Read-CiGit $Gate.WorkRoot @('ls-files', '--others', '--exclude-standard')
    $changed = Read-CiGit $Gate.WorkRoot @('-c', 'core.safecrlf=false', 'diff',
        '--no-ext-diff', '--no-textconv', '--name-only', $Gate.StartCommit, '--')
    foreach ($path in @($untracked -split "`n" | Where-Object { $_ })) {
        $file = Resolve-PhysicalRepoPath -Path (Join-Path $Gate.WorkRoot $path)
        if (-not $file.StartsWith($Gate.WorkRoot.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) { throw 'Intent observation path escapes the worktree.' }
        $source += "$path`:" + (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    }
    $check = $null
    $remaining = @()
    $measured = $false
    if ($Observe) {
        $result = @(& $Observe)
        if ($result.Count -ne 1 -or $result[0].Proof -cne $Gate.NextProof -or
            $result[0].Status -cnotin @('passed', 'failed', 'running', 'unknown') -or
            [string]::IsNullOrWhiteSpace($result[0].Reference) -or
            ($result[0].Status -ceq 'failed' -and [string]::IsNullOrWhiteSpace($result[0].Blocker))) {
            throw 'Intent observation requires one proof-bound check, reference and concrete failing blocker.'
        }
        $check = $result[0]
        $measured = if ($check -is [Collections.IDictionary]) { $check.Contains('Remaining') } else {
            $check.PSObject.Properties.Name -contains 'Remaining'
        }
        if ($measured) {
            $remaining = @($check.Remaining)
            if (@($remaining | Where-Object { $_ -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' }).Count -or
                @($remaining | Select-Object -Unique).Count -ne $remaining.Count -or
                ($check.Status -ceq 'failed' -and -not $remaining.Count) -or
                ($check.Status -ceq 'passed' -and $remaining.Count)) {
                throw 'Intent proof Remaining must identify distinct unresolved obligations, consistent with its status.'
            }
        }
    }
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($source -join "`n"))).ToLowerInvariant()
    [pscustomobject]@{
        SourceCommit = $head; SourceDigest = $digest; Check = $check
        Measured = [bool]$measured; Remaining = $remaining
        ChangedPath = @(("$changed`n$untracked" -split "`n") | Where-Object { $_ })
    }
}

function New-CiIntentGate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$RevisionSet,
        [Parameter(Mandatory)][string]$SliceId,
        [Parameter(Mandatory)][string]$WorkRoot,
        [Parameter(Mandatory)][string]$ExpectedStartCommit,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$NextProof,
        [object]$Checkpoint
    )
    $slice = @($RevisionSet.Slices | Where-Object Id -CEQ $SliceId)
    $readiness = $RevisionSet.PSObject.Copy()
    $readiness.ActiveSlices = @($readiness.ActiveSlices | Where-Object { $_ -cne $SliceId })
    if ($slice.Count -ne 1 -or $SliceId -cnotin @(Get-CiReadySlice -RevisionSet $readiness | ForEach-Object Id)) {
        throw 'Intent gate requires one dependency-ready, unaccepted AI slice.'
    }
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $repo = @($RevisionSet.Repositories | Where-Object Id -CEQ $slice[0].Repo)[0]
    $integration = Read-CiGit $repo.Root @('rev-parse', 'HEAD')
    Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $integration | Out-Null
    if ($null -eq $Checkpoint) {
        if ($ExpectedStartCommit -cne $integration) { throw 'Intent gate start is not the current assigned source.' }
        $root = Assert-CiCheckout -Root $WorkRoot -Commit $ExpectedStartCommit
    }
    else {
        if ($Checkpoint.StartCommit -cne $ExpectedStartCommit -or $Checkpoint.NextProof -cne $NextProof) {
            throw 'Recovered assignment/proof changed; preserve the stop and reconcile.'
        }
        $root = (Resolve-Path -LiteralPath $WorkRoot).Path
        if ((Resolve-Path -LiteralPath (Read-CiGit $root @('rev-parse', '--show-toplevel'))).Path -ne $root) {
            throw 'Recovered intent worker must be a repository root.'
        }
        Read-CiGit $root @('merge-base', '--is-ancestor', $ExpectedStartCommit, 'HEAD') | Out-Null
        Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $ExpectedStartCommit, $integration) | Out-Null
    }
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $confinement = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $owner.Root
    $agreement = [ordered]@{}
    foreach ($kind in @('Intent', 'Requirements', 'Decisions', 'Risks')) {
        $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind $kind
        $stream = Open-ConfinedPlanFile -Context $confinement -Path $path
        $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
        try { $agreement[$kind] = $reader.ReadToEnd() } finally { $reader.Dispose() }
    }
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    $accepted = @($RevisionSet.Accepted | ForEach-Object {
        [pscustomobject]@{ SliceId = $_.SliceId; Repo = $_.Repo; ResultCommit = $_.ResultCommit
            IntegrationCommit = $_.IntegrationCommit }
    })
    foreach ($result in $accepted) {
        $acceptedRepo = @($RevisionSet.Repositories | Where-Object Id -CEQ $result.Repo)[0]
        Read-CiGit $acceptedRepo.Root @('merge-base', '--is-ancestor', $result.ResultCommit, 'HEAD') | Out-Null
        if ($result.Repo -ceq $slice[0].Repo -and $result.SliceId -cin $slice[0].Dependencies) {
            Read-CiGit $root @('merge-base', '--is-ancestor', $result.ResultCommit, $ExpectedStartCommit) | Out-Null
        }
    }
    if ($null -ne $Checkpoint) {
        $sources = ConvertTo-Json -InputObject @($accepted | Select-Object SliceId, Repo, ResultCommit) -Compress
        if ($sources -cne (ConvertTo-Json -InputObject @($Checkpoint.Accepted) -Compress)) {
            throw 'Recovered accepted source changed; re-read actual acceptance before proceeding.'
        }
    }
    $gate = [pscustomobject]@{
        RevisionSet = $RevisionSet; Slice = $slice[0]; WorkRoot = $root; StartCommit = $ExpectedStartCommit
        NextProof = $NextProof; IntegrationCommit = $integration
        Context = [pscustomobject]@{ Agreement = $agreement; CriteriaCommit = $RevisionSet.CriteriaCommit
            AssignedSource = $ExpectedStartCommit; OutcomeSequence = @($metadata.Steps)
            Assignment = @($metadata.Steps | Where-Object Id -CEQ $slice[0].StepId)[0]; Accepted = $accepted }
        LastObservation = $null; LastDecision = $null; CurrentSourceDigest = ''
        BestRemaining = $null; ProofPassed = $false; Unchanged = 0; Redirected = $false
        CorrectionPending = $false; CorrectionRan = $false; Paused = $false
    }
    $gate.LastObservation = Get-CiIntentObservation -Gate $gate
    $gate.CurrentSourceDigest = $gate.LastObservation.SourceDigest
    if ($null -ne $Checkpoint) {
        foreach ($property in $Checkpoint.Gate.PSObject.Properties) {
            $gate.($property.Name) = $property.Value
        }
    }
    return $gate
}

function Invoke-CiControlledBatch {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Gate,
        [Parameter(Mandatory)][ValidateSet('coordinator', 'worker')][string]$Actor,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$ActionId,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Proof,
        [string[]]$WritePath = @(),
        [string[]]$ReopensDecision = @(),
        [switch]$MaterialChange,
        [switch]$DirectionChange,
        [AllowNull()][object]$DirectionAssessment,
        [scriptblock]$Observe,
        [Parameter(Mandatory)][scriptblock]$Run
    )
    # Only this callback boundary is controlled; opaque commands and other hosts are not intercepted.
    Assert-CiCriteria $Gate.RevisionSet
    $owner = @($Gate.RevisionSet.Repositories | Where-Object Id -CEQ $Gate.RevisionSet.Owner)[0]
    if ($Gate.Slice.Repo -ceq $Gate.RevisionSet.Owner -and $Gate.WorkRoot -ne $owner.Root) {
        $workerBaseline = Test-PlanCriteriaBaseline -RepoRoot $Gate.WorkRoot -PlanReference $Gate.RevisionSet.PlanId
        if ($workerBaseline.BaselineCommit -cne $Gate.RevisionSet.CriteriaCommit -or
            $workerBaseline.Marker -cne $Gate.RevisionSet.Marker) { throw 'Worker intent criteria authority changed.' }
    }
    $repo = @($Gate.RevisionSet.Repositories | Where-Object Id -CEQ $Gate.Slice.Repo)[0]
    $assessed = -not $DirectionChange
    if ($DirectionChange -and $DirectionAssessment -is [hashtable]) {
        $assessed = -not @('Proof', 'WritePath', 'ReopensDecision', 'MaterialChange' | Where-Object {
            -not $DirectionAssessment.ContainsKey($_)
        }).Count
        if ($assessed) {
            $assessed = $DirectionAssessment.Proof -is [string] -and
                -not [string]::IsNullOrWhiteSpace($DirectionAssessment.Proof) -and
                $DirectionAssessment.MaterialChange -is [bool] -and
                $null -ne $DirectionAssessment.WritePath -and $null -ne $DirectionAssessment.ReopensDecision -and
                -not @((@($DirectionAssessment.WritePath) + @($DirectionAssessment.ReopensDecision)) |
                    Where-Object { $_ -isnot [string] -or [string]::IsNullOrWhiteSpace($_) }).Count
        }
        if ($assessed) {
            $Proof = $DirectionAssessment.Proof
            $WritePath = @($DirectionAssessment.WritePath)
            $ReopensDecision = @($DirectionAssessment.ReopensDecision)
            $MaterialChange = $DirectionAssessment.MaterialChange
        }
    }
    $decision = 'continue'
    $reason = 'The proposed batch serves the assigned next proof.'
    if ((Read-CiGit $repo.Root @('rev-parse', 'HEAD')) -cne $Gate.IntegrationCommit -and
        $repo.Root -ne $Gate.WorkRoot) {
        $decision = 'insufficient-evidence'; $reason = 'Assigned/accepted source moved; refresh context before execution.'
    }
    elseif ($Gate.Slice.Id -cin @(Get-CiBlockedSlice $Gate.RevisionSet)) {
        $decision = 'needs-operator'; $reason = 'A retained material choice blocks this slice or its prerequisite.'
    }
    elseif ($Gate.Paused) {
        $decision = 'needs-operator'; $reason = 'This slice remains paused; independent slices are unaffected.'
    }
    elseif (-not $assessed) {
        $decision = 'insufficient-evidence'
        $reason = 'The proposed direction requires one fresh owner assessment of its proof, decisions and write scope.'
    }
    elseif ($MaterialChange) {
        $decision = 'needs-operator'; $reason = 'The proposed material change needs operator authority.'
        $Gate.Paused = $true
    }
    $observation = Get-CiIntentObservation -Gate $Gate -Observe $Observe
    $activity = $observation.SourceDigest -cne $Gate.LastObservation.SourceDigest
    $progress = $false
    $resolved = @()
    if ($null -ne $observation.Check -and $observation.Check.Status -ceq 'passed') {
        $progress = -not $Gate.ProofPassed
        $Gate.ProofPassed = $true
    }
    elseif ($null -ne $observation.Check -and $observation.Check.Status -ceq 'failed' -and
        $observation.Measured -and -not $Gate.ProofPassed) {
        if ($null -eq $Gate.BestRemaining) { $Gate.BestRemaining = @($observation.Remaining) }
        elseif (-not @($observation.Remaining | Where-Object { $_ -cnotin $Gate.BestRemaining }).Count) {
            $resolved = @($Gate.BestRemaining | Where-Object { $_ -cnotin $observation.Remaining })
            $progress = $resolved.Count -gt 0
            if ($progress) { $Gate.BestRemaining = @($observation.Remaining) }
        }
    }
    if ($decision -ceq 'continue') {
        if ($WritePath.Count) { Assert-CiWritePath $WritePath }
        $outside = @((@($WritePath) + @($observation.ChangedPath)) | Where-Object {
            $candidate = $_.Replace('\', '/')
            -not @($Gate.Slice.WritePath | Where-Object {
                $allowed = $_.Replace('\', '/')
                $candidate -ieq $allowed -or $candidate.StartsWith("$allowed/", [StringComparison]::OrdinalIgnoreCase)
            }).Count
        })
        $conflict = $Proof -cne $Gate.NextProof -or $outside.Count -or $ReopensDecision.Count
        if ($progress) { $Gate.Unchanged = 0 } else { $Gate.Unchanged++ }
        $waiting = $null -ne $observation.Check -and $observation.Check.Status -ceq 'running'
        $stalled = -not $progress -and -not $waiting -and ($Gate.Unchanged -ge 2 -or $Gate.CorrectionRan)
        if ($conflict -or ($stalled -and -not $Gate.CorrectionPending)) {
            $decision = if ($Gate.Redirected) { 'needs-operator' } else { 'redirect' }
            $reason = if ($conflict) { 'The next batch conflicts with the proof, settled decisions or write scope.' } else {
                'No proof obligation narrowed across observations; source churn, test totals and time are activity only.'
            }
            $Gate.Paused = $Gate.Redirected
            $Gate.Redirected = $true
            $Gate.CorrectionPending = -not $Gate.Paused
        }
    }
    $Gate.LastObservation = $observation
    $Gate.LastDecision = [pscustomobject]@{
        Actor = $Actor; ActionId = $ActionId; Decision = $decision; Reason = $reason
        Progress = [bool]$progress; Activity = [bool]$activity; Resolved = $resolved
        ReopensDecision = @($ReopensDecision); MaterialChange = [bool]$MaterialChange
    }
    $output = @()
    if ($decision -ceq 'continue') {
        $Gate.CorrectionRan = $Gate.CorrectionPending
        $Gate.CorrectionPending = $false
        $output = @(& $Run)
    }
    [pscustomobject]@{
        Control = 'runner-controlled'; Actor = $Actor; ActionId = $ActionId; Decision = $decision
        Executed = $decision -ceq 'continue'; Reason = $reason; NextProof = $Gate.NextProof
        SourceCommit = $observation.SourceCommit; Progress = [bool]$progress; Activity = [bool]$activity
        Resolved = $resolved; Observation = $observation
        Withheld = @(if ($decision -cne 'continue') { $ActionId }); Output = $output
    }
}

function Get-CiDeliveryPlan {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RepoRoot, [Parameter(Mandatory)][string]$PlanReference)
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $RepoRoot -PlanReference $PlanReference
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $RepoRoot
    $path = Resolve-PlanAssetPath -PlanDir $plan.Path -Kind Decisions -RepoRoot $RepoRoot
    $text = Get-Content -LiteralPath $path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^```review-layers\r?\n(.*?)\r?\n```[ \t]*\r?$')
    if (-not $blocks.Count) {
        if ($text -match '(?m)^```review-layers') { throw 'Malformed protected review-layer cut.' }
        return [pscustomobject]@{ Mode = 'single'; PlanId = $baseline.PlanId }
    }
    if ($blocks.Count -ne 1) { throw 'Declare exactly one protected review-layer cut.' }
    $cut = ConvertFrom-Json $blocks[0].Groups[1].Value -AsHashtable -Depth 20
    if ($cut.Decision -cnotmatch '^DEC-[1-9][0-9]*$' -or
        [string]::IsNullOrWhiteSpace($cut.WholePlanReview) -or
        $cut.Layers -isnot [array] -or -not $cut.Layers.Count) {
        throw 'Layer cut requires a decision, ultimate base, whole-plan review boundary and vertical layers.'
    }
    $branches = @($cut.UltimateBase.Branch) + @($cut.Layers | ForEach-Object Branch)
    foreach ($branch in $branches) {
        Read-CiGit $RepoRoot @('check-ref-format', "refs/heads/$branch") | Out-Null
        if ([string]::IsNullOrWhiteSpace($branch)) { throw 'Layer branches cannot be empty.' }
    }
    $base = Read-CiGit $RepoRoot @('rev-parse', '--verify', "refs/heads/$($cut.UltimateBase.Branch)^{commit}")
    if ($cut.UltimateBase.ContainsKey('Commit') -and $cut.UltimateBase.Commit -cne $base) {
        throw 'Confirmed ultimate base commit moved.'
    }
    $cut.UltimateBase.Commit = $base
    $ids = @($cut.Layers | ForEach-Object Id)
    $slices = @($cut.Layers | ForEach-Object Slices)
    if (@($ids | Select-Object -Unique).Count -ne $ids.Count -or
        @($branches | Select-Object -Unique).Count -ne $branches.Count -or
        @($slices | Select-Object -Unique).Count -ne $slices.Count) {
        throw 'Layer IDs, branches and assigned slices must be unique.'
    }
    foreach ($layer in $cut.Layers) {
        if ($layer.Id -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$' -or
            [string]::IsNullOrWhiteSpace($layer.Outcome) -or $layer.Outcome.Length -gt 200 -or
            $layer.Slices -isnot [array] -or -not $layer.Slices.Count -or
            $layer.Proof -isnot [array] -or -not $layer.Proof.Count -or
            @($layer.Proof | Where-Object { $_ -cnotmatch '^(?:test|file|review):\S+' }).Count -or
            ($layer.Parent -and ($layer.Parent -cnotin $ids -or $layer.Parent -ceq $layer.Id))) {
            throw 'Each vertical layer requires an outcome, slices, proof and a declared parent or null ultimate base.'
        }
        $seen = @($layer.Id)
        $parent = $layer.Parent
        while ($parent) {
            if ($parent -cin $seen) { throw 'Layer cut contains a parent cycle.' }
            $seen += $parent
            $parent = @($cut.Layers | Where-Object Id -CEQ $parent)[0].Parent
        }
    }
    [pscustomobject]@{
        Mode = 'layers'; PlanId = $baseline.PlanId; CriteriaCommit = $baseline.BaselineCommit
        Marker = $baseline.Marker; Cut = $cut
    }
}

function Get-CiReviewLayerRequest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$LayerId,
        [Parameter(Mandatory)][string]$Head,
        [Parameter(Mandatory)][scriptblock]$Verify,
        [Parameter(Mandatory)][string]$Approach,
        [Parameter(Mandatory)][string]$WorkItemId,
        [System.Collections.IDictionary]$ExpectedCut
    )
    Assert-CiImplementationAdmission $RevisionSet
    if ($RevisionSet.RequiresJournalReconciliation) { throw 'Reconcile accepted sources before layer publication.' }
    $repo = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $delivery = Get-CiDeliveryPlan -RepoRoot $repo.Root -PlanReference $RevisionSet.PlanId
    if ($delivery.Mode -cne 'layers') { throw 'Single-PR delivery has no layer publication action.' }
    if ($delivery.CriteriaCommit -cne $RevisionSet.CriteriaCommit -or $delivery.Marker -cne $RevisionSet.Marker) {
        throw 'Coordination criteria authority changed.'
    }
    if ($ExpectedCut -and (ConvertTo-Json $delivery.Cut -Depth 20 -Compress) -cne
        (ConvertTo-Json $ExpectedCut -Depth 20 -Compress)) {
        throw 'Original protected layer cut or ultimate base changed; publication withheld.'
    }
    $layers = $delivery.Cut.Layers
    $selected = @($layers | Where-Object Id -CEQ $LayerId)
    if ($selected.Count -ne 1) { throw 'Undeclared review layer.' }
    $layer = $selected[0]
    $requiredLayers = @($layer)
    $parent = $layer.Parent
    while ($parent) {
        $ancestor = @($layers | Where-Object Id -CEQ $parent)[0]
        $requiredLayers += $ancestor
        $parent = $ancestor.Parent
    }
    $requiredSlices = @($requiredLayers | ForEach-Object Slices)
    foreach ($id in $requiredSlices) {
        $slice = @($RevisionSet.Slices | Where-Object Id -CEQ $id)
        $accepted = @($RevisionSet.Accepted | Where-Object SliceId -CEQ $id)
        if ($slice.Count -ne 1 -or $slice[0].Repo -cne $repo.Id -or $accepted.Count -ne 1 -or
            $id -cin @(Get-CiBlockedSlice $RevisionSet) -or
            @($slice[0].Dependencies | Where-Object { $_ -cnotin $requiredSlices }).Count) {
            throw 'Review layer has an unaccepted, blocked or undeclared source/dependency.'
        }
    }
    $ultimate = $delivery.Cut.UltimateBase
    $baseBranch = if ($layer.Parent) { $requiredLayers[1].Branch } else { $ultimate.Branch }
    $baseHead = Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$baseBranch^{commit}")
    $integration = Read-CiGit $repo.Root @('rev-parse', 'HEAD')
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $repo.Root
    $progress = [IO.Path]::GetRelativePath($repo.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
    $allowed = @($progress) + @($RevisionSet.Slices | Where-Object Id -CIn $layer.Slices |
        ForEach-Object WritePath | ForEach-Object { $_.Replace('\', '/').TrimEnd('/') })
    $assertSource = {
        Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $integration | Out-Null
        if ($Head -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            (Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$($layer.Branch)^{commit}")) -cne $Head -or
            (Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$baseBranch^{commit}")) -cne $baseHead -or
            (Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$($ultimate.Branch)^{commit}")) -cne $ultimate.Commit) {
            throw 'Review layer source or declared base moved.'
        }
        Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $ultimate.Commit, $baseHead) | Out-Null
        Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $baseHead, $Head) | Out-Null
        $acceptedHeads = @($RevisionSet.Accepted | Where-Object SliceId -CIn $layer.Slices | ForEach-Object ResultCommit)
        if ($Head -cnotin $acceptedHeads) { throw 'Layer head is not an exact accepted source.' }
        foreach ($item in $requiredLayers) {
            $tip = Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$($item.Branch)^{commit}")
            if ($tip -cnotin @($RevisionSet.Accepted | Where-Object SliceId -CIn $item.Slices | ForEach-Object ResultCommit)) {
                throw 'Parent layer head is not an exact accepted source.'
            }
            foreach ($accepted in @($RevisionSet.Accepted | Where-Object SliceId -CIn $item.Slices)) {
                Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $accepted.ResultCommit, $tip) | Out-Null
                Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $accepted.ResultCommit, $integration) | Out-Null
            }
        }
        $paths = Read-CiGit $repo.Root @('-c', 'core.quotepath=false', 'diff', '--name-only', '--no-renames', $baseHead, $Head)
        if (-not $paths) { throw 'Review layer has no incremental delta.' }
        foreach ($path in $paths.Split("`n")) {
            if (-not @($allowed | Where-Object {
                $path -ieq $_ -or $path.StartsWith("$_/", [StringComparison]::OrdinalIgnoreCase)
            }).Count) { throw 'Review layer diff includes work outside its confirmed slice scope.' }
        }
    }
    & $assertSource
    $ranges = @($RevisionSet.Accepted | Where-Object SliceId -CIn $layer.Slices)
    if ($ranges.Count -gt 1) {
        $commits = (Read-CiGit $repo.Root @('rev-list', '--topo-order', '--reverse', "$baseHead..$Head")).Split("`n")
        $rank = @{}
        for ($i = 0; $i -lt $commits.Count; $i++) { $rank[$commits[$i]] = $i }
        foreach ($range in $ranges) {
            if (-not $rank.ContainsKey($range.ResultCommit)) {
                throw 'Cannot prove a continuous accepted review-layer lineage.'
            }
        }
        $ranges = @($ranges | Sort-Object { $rank[$_.ResultCommit] })
    }
    # Compose accepted product ranges from the actual PR base, not merely their allowed paths.
    $cursor = $baseHead
    foreach ($range in $ranges) {
        if ($cursor -cne $range.StartCommit) {
            $gap = Read-CiGit $repo.Root @('diff', '--name-only', '--no-renames', $cursor, $range.StartCommit,
                '--', '.', ":(exclude)$progress")
            if ($gap) { throw 'Review layer includes product changes outside its accepted start/result ranges.' }
        }
        $cursor = $range.ResultCommit
    }
    if ($cursor -cne $Head) { throw 'Cannot prove a continuous accepted review-layer lineage.' }
    $layerSteps = @($RevisionSet.Slices | Where-Object Id -CIn $layer.Slices | ForEach-Object StepId)
    $planFile = Join-Path $plan.Path 'plan.md'
    $before = Get-PlanMetadata -Path $planFile -RepoRoot $repo.Root `
        -PlanContent (Read-CiGit $repo.Root @('show', "${baseHead}:$progress"))
    $after = Get-PlanMetadata -Path $planFile -RepoRoot $repo.Root `
        -PlanContent (Read-CiGit $repo.Root @('show', "${Head}:$progress"))
    if ($before.Steps.Count -ne $after.Steps.Count) { throw 'Review layer changed checklist step identities.' }
    $marks = @{}
    for ($i = 0; $i -lt $before.Steps.Count; $i++) {
        $old = $before.Steps[$i]
        $new = $after.Steps[$i]
        if ($old.Id -cne $new.Id) { throw 'Review layer changed checklist step identities.' }
        if ($old.Status -cne $new.Status -and
            ($old.Id -cnotin $layerSteps -or $old.Role -eq 'human' -or
                $old.Status -eq 'x' -or $new.Status -ne 'x')) {
            throw "Review layer changed an unauthorized checklist step '$($old.Id)'."
        }
        if ($old.Status -cne $new.Status) { $marks[$old.Id] = $old.Status }
    }
    # The worker only validates its own range; owner commits before dispatch also appear in the PR.
    $patch = @(& git -C $repo.Root diff --no-color --no-ext-diff --no-textconv --unified=0 `
        '--output-indicator-old=<' '--output-indicator-new=>' $baseHead $Head -- $progress)
    if ($LASTEXITCODE) { throw 'Cannot inspect the incremental plan diff.' }
    $removed = @($patch -cmatch '^<')
    $added = @($patch -cmatch '^>')
    $invalid = $removed.Count -ne $marks.Count -or $added.Count -ne $marks.Count -or
        @($patch -cmatch '^(old mode|new mode|new file mode|deleted file mode|Binary files)').Count -gt 0 -or
        @($patch -cmatch '^\\ No newline').Count -eq 1
    for ($i = 0; -not $invalid -and $i -lt $removed.Count; $i++) {
        $line = $removed[$i].Substring(1)
        if ($line -cnotmatch '^(\s*-\s)\[([ ~])\](\s+(\d+\.\d+[a-z]?)\s.*)$') { $invalid = $true; break }
        $id = $Matches[4]
        $invalid = -not $marks.ContainsKey($id) -or $marks[$id] -cne $Matches[2] -or
            $added[$i].Substring(1) -cne ($Matches[1] + '[x]' + $Matches[3])
        $marks.Remove($id)
    }
    if ($invalid) { throw 'Review layer changed plan content outside accepted checklist progress.' }
    $verdict = @(& $Verify ([pscustomobject]@{
        LayerId = $LayerId; Root = $repo.Root; Head = $Head; BaseBranch = $baseBranch; BaseHead = $baseHead
    }) $layer.Proof)
    if ($verdict.Count -ne 1 -or $verdict[0] -isnot [bool] -or -not $verdict[0]) {
        throw 'Current exact-source review-layer proof failed or supplied no verdict.'
    }
    Assert-CiCriteria $RevisionSet
    & $assertSource
    if ([string]::IsNullOrWhiteSpace($Approach) -or $Approach.Length -gt 1500 -or
        [string]::IsNullOrWhiteSpace($WorkItemId)) { throw 'Layer publication requires concise approach and tracking prose.' }
    [ordered]@{
        planId = $delivery.PlanId; criteriaBaselineCommit = $delivery.CriteriaCommit; criteriaMarker = $delivery.Marker
        layerId = $LayerId; branch = $layer.Branch; sourceSha = $Head
        baseBranch = $baseBranch; baseSha = $baseHead; parentLayer = $layer.Parent
        proof = @($layer.Proof); wholePlanReview = $delivery.Cut.WholePlanReview
        title = "$($delivery.PlanId)/${LayerId}: $($layer.Outcome)"
        body = "$($layer.Outcome)`n`n$Approach`n`nRelates to $WorkItemId"
    }
}

function Update-CiReviewLayerRevision {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$LayerId,
        [Parameter(Mandatory)][string]$ExpectedHead,
        [Parameter(Mandatory)][string]$ExpectedBaseHead,
        [Parameter(Mandatory)][string]$Head,
        [Parameter(Mandatory)][scriptblock]$Verify
    )
    Assert-CiImplementationAdmission $RevisionSet
    if ($RevisionSet.RequiresJournalReconciliation) { throw 'Reconcile accepted sources before layer repair.' }
    $repo = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $delivery = Get-CiDeliveryPlan -RepoRoot $repo.Root -PlanReference $RevisionSet.PlanId
    if ($delivery.Mode -cne 'layers') { throw 'Single-PR delivery has no layer repair action.' }
    $selected = @($delivery.Cut.Layers | Where-Object Id -CEQ $LayerId)
    if ($selected.Count -ne 1 -or $selected[0].Slices.Count -ne 1) {
        throw 'Layer repair currently requires one declared accepted slice; preserve other cuts for explicit reconciliation.'
    }
    $layer = $selected[0]
    $prior = @($RevisionSet.Accepted | Where-Object SliceId -CEQ $layer.Slices[0])
    if ($prior.Count -ne 1 -or $prior[0].ResultCommit -cne $ExpectedHead) {
        throw 'Layer repair acceptance moved; preserve concurrent work.'
    }
    $baseBranch = if ($layer.Parent) {
        @($delivery.Cut.Layers | Where-Object Id -CEQ $layer.Parent)[0].Branch
    } else { $delivery.Cut.UltimateBase.Branch }
    $baseHead = Read-CiGit $repo.Root @('rev-parse', '--verify', "refs/heads/$baseBranch^{commit}")
    $integration = Read-CiGit $repo.Root @('rev-parse', 'HEAD')
    Assert-CiCheckout -Root $repo.Root -Branch $repo.Branch -Commit $integration | Out-Null
    foreach ($commit in @($ExpectedHead, $ExpectedBaseHead, $Head)) {
        if ($commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Layer repair requires exact commits.' }
    }
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $ExpectedBaseHead, $ExpectedHead) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $ExpectedBaseHead, $baseHead) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $ExpectedHead, $Head) | Out-Null
    Read-CiGit $repo.Root @('merge-base', '--is-ancestor', $Head, $integration) | Out-Null
    if ($baseHead -cne $ExpectedBaseHead) {
        # A merge may carry the corrected parent, but cannot quietly change the upper layer's delta.
        $oldPatch = Read-CiGit $repo.Root @('diff', '--binary', '--no-ext-diff', $ExpectedBaseHead, $ExpectedHead)
        $newPatch = Read-CiGit $repo.Root @('diff', '--binary', '--no-ext-diff', $baseHead, $Head)
        if ($oldPatch -cne $newPatch -or $prior[0].StartCommit -cne $ExpectedBaseHead) {
            throw 'Restack changed the accepted incremental delta; preserve work for explicit conflict/feedback resolution.'
        }
    }
    else {
        $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $repo.Root
        $progress = [IO.Path]::GetRelativePath($repo.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
        if (Read-CiGit $repo.Root @('diff', '--name-only', $ExpectedHead, $Head, '--', $progress)) {
            throw 'Layer feedback cannot change plan or checklist content.'
        }
    }
    $candidate = $RevisionSet.PSObject.Copy()
    $candidate.Accepted = @($RevisionSet.Accepted | ForEach-Object {
        if ($_.SliceId -ceq $layer.Slices[0]) {
            [pscustomobject]@{
                SliceId = $_.SliceId; Repo = $_.Repo
                StartCommit = $(if ($baseHead -cne $ExpectedBaseHead) { $baseHead } else { $_.StartCommit })
                ResultCommit = $Head; IntegrationCommit = $integration
            }
        } else { $_ }
    })
    $request = Get-CiReviewLayerRequest -RevisionSet $candidate -LayerId $LayerId -Head $Head `
        -Verify $Verify -Approach 'Recheck the accepted feedback against its declared parent.' -WorkItemId $RevisionSet.PlanId
    $RevisionSet.Accepted = $candidate.Accepted
    [pscustomobject]@{
        LayerId = $LayerId; PreviousHead = $ExpectedHead; Head = $Head
        PreviousBaseHead = $ExpectedBaseHead; BaseHead = $request.baseSha
        RequiresPublicationReconciliation = $true; WholePlanReady = $false
    }
}

Export-ModuleMember -Function Get-CiBenchmarkModel, Get-CiBenchmarkSource, Get-CiBenchmarkCandidate, Test-CiBenchmarkCandidate, Test-CiBenchmarkSource,
    New-CiBenchmarkCanaryBootstrap, New-CiBenchmarkCanaryEvidence, Get-CiObservationalPilotMode,
    New-CiObservationalPilotEvidence, Get-CiModelRequest, Get-CiAppArchiveReviewAdmission, Get-CiAppArchiveExhaustionDecision,
    New-CiRevisionSet,
    Get-CiReadySlice, Test-CiSliceResult, Add-CiAcceptedSlice,
    Test-CiRevisionSet, Complete-CiForeignStep, New-CiIntentGate, Invoke-CiControlledBatch, Get-CiIntentObservation,
    Get-CiDeliveryPlan, Get-CiReviewLayerRequest, Update-CiReviewLayerRevision
