#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking
$script:utf8 = [Text.UTF8Encoding]::new($false, $true)

function ConvertFrom-CiCliVersion {
    param([string[]]$Output, [int]$ExitCode)
    if ($ExitCode -ne 0 -or -not $Output.Count -or $Output.Count -gt 8 -or
        ($Output -join "`n").Length -gt 1024) {
        throw 'Journal CLI version could not be identified.'
    }
    $versionPattern = '\d+\.\d+\.\d+(?:[-+][0-9A-Za-z]+(?:[.-][0-9A-Za-z]+)*)?'
    $versions = @()
    foreach ($line in $Output) {
        if ([string]::IsNullOrWhiteSpace($line) -or
            $line -ceq "Run 'copilot update' to check for updates.") { continue }
        if ($line -cmatch "^(?:GitHub Copilot CLI )?(?<version>$versionPattern)\.?$") {
            $versions += $Matches.version
        }
        else { throw 'Journal CLI version output is not a bounded version response.' }
    }
    if ($versions.Count -ne 1) { throw 'Journal CLI version is missing or ambiguous.' }
    return $versions[0]
}

function Get-CiAppRuntimeHash {
    param([IO.FileInfo]$Cli, $Process)
    while ($null -ne $Process -and $Process.Path -ine $Cli.FullName) { $Process = $Process.Parent }
    if ($null -eq $Process) { throw 'Journal App runtime host is not in the executing process ancestry.' }
    $modulePath = Join-Path $Cli.DirectoryName 'runtime.node'
    $loaded = @($Process.Modules | Where-Object { $_.ModuleName -ieq 'runtime.node' })
    if ($loaded.Count -ne 1 -or $loaded[0].FileName -ine $modulePath) {
        throw 'Journal App runtime requires its actual loaded runtime.node beside the host executable.'
    }
    $component = Get-Item -LiteralPath $modulePath -ErrorAction Stop
    if ($component -isnot [IO.FileInfo] -or ($component.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Journal App runtime component must be a regular file.'
    }
    $hashes = foreach ($file in $Cli, $component) {
        (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
    }
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($script:utf8.GetBytes($hashes -join ':'))).ToLowerInvariant()
}

function Get-CiRuntimeIdentity {
    [CmdletBinding(DefaultParameterSetName = 'Snapshot')]
    param(
        [Parameter(Mandatory)][ValidateSet('app', 'container', 'sandbox')][string]$Runtime,
        [Parameter(Mandatory)][string]$HostVersion,
        [Parameter(Mandatory)][string]$CliPath,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][string]$NativeRoot,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][string]$NativePublisher,
        [Parameter(Mandatory, ParameterSetName = 'Snapshot')][string]$NativeRevision,
        [Parameter(Mandatory)][string[]]$NativeCompanions,
        [Parameter(ParameterSetName = 'Snapshot')][string]$MaterializedSourceRoot = '',
        [Parameter(ParameterSetName = 'Snapshot')][string]$DockerImageId = '',
        [Parameter(Mandatory, ParameterSetName = 'AppInstall')][string]$AppPluginRoot,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][object]$RunContext,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][object]$ExpectedBenchmarkSource,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string]$ProjectRoot,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string]$ExpectedHead,
        [Parameter(Mandatory, ParameterSetName = 'BenchmarkProject')][string[]]$RequiredOrigin,
        [Parameter(ParameterSetName = 'BenchmarkProject')][object[]]$ObservedOrigin = @(),
        [Parameter(ParameterSetName = 'BenchmarkProject')][object[]]$CanaryEvidence = @(),
        [Parameter(ParameterSetName = 'BenchmarkProject')][object]$ActiveContext
    )
    $appInstall = $PSCmdlet.ParameterSetName -ceq 'AppInstall'
    $project = $PSCmdlet.ParameterSetName -ceq 'BenchmarkProject'
    if ($project) {
        if ($Runtime -cne 'app') { throw 'Benchmark project identity is only supported for App runs.' }
        $projection = Test-CiBenchmarkSource -RunContext $RunContext -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
            -ProjectRoot $ProjectRoot -ExpectedHead $ExpectedHead -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin `
            -CanaryEvidence $CanaryEvidence -ActiveContext $ActiveContext
        if ($null -eq $projection -or ($NativeCompanions -join ',') -cne ($projection.Companions -join ',')) {
            throw 'Benchmark project identity requires the admitted companion set.'
        }
        $NativeRevision = $projection.Revision
    } elseif ($appInstall) {
        if ($Runtime -cne 'app') { throw 'Installed plugin identity is only supported for in-context App runs.' }
        $NativeRevision = ''
        $payloadRoot = $AppPluginRoot
    } else {
        $source = Get-Content -LiteralPath (Join-Path $NativeRoot 'native-source.json') -Raw | ConvertFrom-Json
        $expectedRoot = if ($MaterializedSourceRoot) {
            if ($Runtime -cne 'container' -or $NativeRoot -cne '/opt/skalary') {
                throw 'Native source path mapping is only allowed at the fixed container image root.'
            }
            $MaterializedSourceRoot
        } else { $NativeRoot }
        if ($source.Publisher -cne $NativePublisher -or $source.Revision -cne $NativeRevision -or
            $source.Root -cne $expectedRoot -or
            ($source.Companions -join ',') -cne ($NativeCompanions -join ',')) {
            throw 'Journal native source does not match the admitted publisher/revision/companions.'
        }
        $payloadRoot = $NativeRoot
    }
    if ((-not $appInstall -and $NativeRevision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') -or
        [string]::IsNullOrWhiteSpace($HostVersion) -or
        ($Runtime -eq 'container' -and $DockerImageId -cnotmatch '^sha256:[0-9a-f]{64}$') -or
        ($Runtime -ne 'container' -and $DockerImageId)) {
        throw 'Journal requires identifiable host, native revision and applicable exact Podman image ID.'
    }
    $cli = Get-Item -LiteralPath $CliPath -ErrorAction Stop
    if ($cli -isnot [IO.FileInfo] -or ($cli.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Journal CLI identity requires a regular executable file.'
    }
    if ($Runtime -ceq 'app' -and $IsWindows -and $cli.Name -ieq 'copilot-runtime.exe') {
        # The SDK host loads its engine in-process and does not implement --version.
        $cliHash = Get-CiAppRuntimeHash -Cli $cli -Process (Get-Process -Id $PID)
        $version = ConvertFrom-CiCliVersion -Output @($cli.VersionInfo.ProductVersion) -ExitCode 0
    } else {
        $output = @(& $cli.FullName --version 2>&1 | ForEach-Object { [string]$_ })
        $version = ConvertFrom-CiCliVersion -Output $output -ExitCode $LASTEXITCODE
        $cliHash = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    }
    $payload = foreach ($companion in $(if ($project) { @() } else { $NativeCompanions })) {
        if ($companion -cnotmatch '^[a-z0-9][a-z0-9-]*$') { throw 'Invalid native companion identity.' }
        $root = if ($appInstall) { Join-Path $payloadRoot $companion } else { Join-Path $payloadRoot "plugins\$companion" }
        $directories = @((Get-Item -LiteralPath $payloadRoot), (Get-Item -LiteralPath $root)) +
            @(Get-ChildItem -LiteralPath $root -Recurse -Force -Directory)
        if (@($directories | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count) {
            throw 'Journal native resource directories must not be links.'
        }
        $files = @(Get-ChildItem -LiteralPath $root -Recurse -Force -File | Sort-Object FullName)
        if (-not $files.Count) { throw 'Journal native companion has no payload.' }
        foreach ($file in $files) {
            if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                (-not $appInstall -and -not ($file.Attributes -band [IO.FileAttributes]::ReadOnly))) {
                throw 'Journal native payload must use regular resources (read-only for snapshots).'
            }
            [IO.Path]::GetRelativePath($payloadRoot, $file.FullName).Replace('\', '/') + ':' +
                (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        }
        if ($appInstall) {
            $manifest = Get-Content -LiteralPath (Join-Path $root 'plugin.json') -Raw | ConvertFrom-Json
            if ($manifest.name -cne $companion) { throw "Installed companion manifest does not match '$companion'." }
            foreach ($dependency in $manifest.dependencies) {
                if ($dependency -cnotin $NativeCompanions) { throw "Missing installed companion '$dependency' required by '$companion'." }
            }
            $relativeFiles = @($files | ForEach-Object { [IO.Path]::GetRelativePath($root, $_.FullName).Replace('\', '/') })
            foreach ($file in $manifest.files) {
                if ($file.src -cnotin $relativeFiles) { throw "Missing installed resource '$companion/$($file.src)'." }
            }
        }
    }
    [pscustomobject][ordered]@{
        Runtime = $Runtime; HostVersion = $HostVersion; CliVersion = $version
        CliSha256 = $cliHash
        NativeRevision = $NativeRevision; NativeCompanions = @($NativeCompanions)
        NativePayloadSha256 = if ($project) { $projection.PayloadSha256 } else { [Convert]::ToHexString(
            [Security.Cryptography.SHA256]::HashData($script:utf8.GetBytes($payload -join "`n"))).ToLowerInvariant() }
        DockerImageId = $DockerImageId
    }
}

function ConvertTo-CiJournalJson {
    param([object]$Value)
    ConvertTo-Json -InputObject $Value -Depth 40 -Compress
}

function Assert-CiIssueMetadata {
    param($Admission, $Decision)
    if ($null -ne $Admission) {
        $fields = @('IssueUrl', 'Repository', 'PlanCommit', 'PlanPath', 'Agreement')
        $agreementFields = @('Decision', 'Finish', 'Delegated', 'HumanOnly')
        if (@($Admission.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            @($fields | Where-Object { $_ -cnotin $Admission.PSObject.Properties.Name }).Count -or
            $Admission.Repository -cnotmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or
            $Admission.IssueUrl -cnotmatch ('^https://github\.com/' + [regex]::Escape($Admission.Repository) + '/issues/[1-9][0-9]*$') -or
            $Admission.PlanCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            $Admission.PlanPath -cnotmatch '^docs/implementation-plans/[A-Za-z0-9_./-]+/plan\.md$' -or
            $Admission.PlanPath.Split('/') -contains '..' -or
            @($Admission.Agreement.PSObject.Properties.Name | Where-Object { $_ -cnotin $agreementFields }).Count -or
            @($agreementFields | Where-Object { $_ -cnotin $Admission.Agreement.PSObject.Properties.Name }).Count -or
            $Admission.Agreement.Decision -cnotmatch '^DEC-[1-9][0-9]*$' -or
            $Admission.Agreement.Finish -cnotin @('local-work', 'unmerged-pr') -or
            -not @($Admission.Agreement.Delegated).Count -or
            @(@('merge', 'deploy', 'issue-close', 'human-steps') | Where-Object {
                $_ -cnotin $Admission.Agreement.HumanOnly
            }).Count) {
            throw 'Issue admission requires an exact issue/plan and explicit bounded unattended agreement.'
        }
        $values = @($Admission.Agreement.Delegated) + @($Admission.Agreement.HumanOnly)
        $metadata = $Admission
    }
    elseif ($null -ne $Decision) {
        $fields = @('Criterion', 'Choice', 'Assumption', 'Rationale', 'Consequence', 'Disposition')
        if (@($Decision.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            @($fields | Where-Object { $_ -cnotin $Decision.PSObject.Properties.Name }).Count -or
            $Decision.Criterion -cnotmatch '^(?:REQ|DEC|RISK)-[1-9][0-9]*$' -or
            $Decision.Disposition -cnotin @('delegated', 'needs-human')) {
            throw 'Unattended decisions require a criterion, disposition and meaningful handback.'
        }
        $values = @($Decision.Choice, $Decision.Assumption, $Decision.Rationale, $Decision.Consequence)
        $metadata = $Decision
    }
    else { throw 'Missing issue metadata.' }
    foreach ($value in $values) {
        if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value) -or
            $value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
            throw 'Unattended agreement and decisions must be bounded metadata, not source or logs.'
        }
    }
    $json = ConvertTo-CiJournalJson $metadata
    if ($json.Length -gt 8192 -or @(Find-HighConfidenceSecret $json).Count) {
        throw 'Invalid or sensitive unattended metadata.'
    }
}

function Assert-CiIntentCheckpoint {
    param($Checkpoint)
    $fields = @('StartCommit', 'IntegrationCommit', 'NextProof', 'Accepted', 'Gate', 'Runner', 'Phase', 'ActionId')
    $gateFields = @('LastObservation', 'LastDecision', 'BestRemaining', 'ProofPassed', 'Unchanged', 'Redirected',
        'CorrectionPending', 'CorrectionRan', 'Paused')
    $runnerFields = @('CommandDigest', 'Index', 'Correcting', 'CorrectionUsed', 'Trigger', 'Tools', 'Head', 'SourceDigest')
    $json = ConvertTo-CiJournalJson $Checkpoint
    if ($json.Length -gt 16384 -or @(Find-HighConfidenceSecret $json).Count -or
        @($Checkpoint.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
        @($fields | Where-Object { $_ -cnotin $Checkpoint.PSObject.Properties.Name }).Count -or
        @($Checkpoint.Gate.PSObject.Properties.Name | Where-Object { $_ -cnotin $gateFields }).Count -or
        @($gateFields | Where-Object { $_ -cnotin $Checkpoint.Gate.PSObject.Properties.Name }).Count -or
        @($Checkpoint.Runner.PSObject.Properties.Name | Where-Object { $_ -cnotin $runnerFields }).Count -or
        @($runnerFields | Where-Object { $_ -cnotin $Checkpoint.Runner.PSObject.Properties.Name }).Count -or
        $Checkpoint.Phase -cnotin @('started', 'completed', 'decision') -or
        $Checkpoint.ActionId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        $Checkpoint.StartCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.IntegrationCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.Runner.Head -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Checkpoint.Runner.SourceDigest -cnotmatch '^[0-9a-f]{64}$' -or
        $Checkpoint.Runner.CommandDigest -cnotmatch '^[0-9a-f]{64}$' -or
        $Checkpoint.Runner.Trigger -cnotin @('start', 'first-commit', 'ten-tool-completions',
            'direction-change', 'bounded-correction', 'correction-effect') -or
        $Checkpoint.Runner.Index -lt 0 -or $Checkpoint.Runner.Tools -lt 0 -or $Checkpoint.Gate.Unchanged -lt 0) {
        throw 'Invalid or sensitive intent checkpoint metadata; preserve the journal and reconcile.'
    }
    foreach ($value in @($Checkpoint.NextProof)) {
        if ([string]::IsNullOrWhiteSpace($value) -or $value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
            throw 'Intent checkpoint proof must be bounded metadata.'
        }
    }
    foreach ($value in @($Checkpoint.Runner.Correcting, $Checkpoint.Runner.CorrectionUsed,
        $Checkpoint.Gate.ProofPassed, $Checkpoint.Gate.Redirected, $Checkpoint.Gate.CorrectionPending,
        $Checkpoint.Gate.CorrectionRan, $Checkpoint.Gate.Paused)) {
        if ($value -isnot [bool]) { throw 'Intent checkpoint requires explicit boolean state.' }
    }
    $decision = $Checkpoint.Gate.LastDecision
    if (@($decision.PSObject.Properties.Name | Where-Object {
        $_ -cnotin @('Actor', 'ActionId', 'Decision', 'Reason', 'Progress', 'Activity', 'Resolved',
            'ReopensDecision', 'MaterialChange')
    }).Count -or $decision.Actor -cnotin @('coordinator', 'worker') -or
        $decision.ActionId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        $decision.Decision -cnotin @('continue', 'redirect', 'needs-operator', 'insufficient-evidence') -or
        $decision.Reason.Length -gt 240 -or $decision.Reason -match '[\r\n`{}<>]' -or
        $decision.Progress -isnot [bool] -or $decision.Activity -isnot [bool] -or
        $decision.MaterialChange -isnot [bool]) {
        throw 'Intent checkpoint decision is malformed.'
    }
    foreach ($item in @($decision.Resolved) + @($decision.ReopensDecision)) {
        if ($item -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') { throw 'Invalid intent checkpoint decision reference.' }
    }
    foreach ($accepted in $Checkpoint.Accepted) {
        if (@($accepted.PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('SliceId', 'Repo', 'ResultCommit')
        }).Count -or -not $accepted.SliceId -or -not $accepted.Repo -or
            $accepted.ResultCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
            throw 'Intent checkpoint accepted source is malformed.'
        }
    }
    $observation = $Checkpoint.Gate.LastObservation
    if (@($observation.PSObject.Properties.Name | Where-Object {
        $_ -cnotin @('SourceCommit', 'SourceDigest', 'Check', 'Measured', 'Remaining', 'ChangedPath')
    }).Count -or $observation.SourceCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $observation.SourceDigest -cnotmatch '^[0-9a-f]{64}$' -or $observation.Measured -isnot [bool]) {
        throw 'Intent checkpoint observation is malformed.'
    }
    foreach ($item in @($Checkpoint.Gate.BestRemaining) + @($observation.Remaining)) {
        if ($null -ne $item -and $item -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') {
            throw 'Intent checkpoint obligations must be metadata identifiers.'
        }
    }
    foreach ($path in $observation.ChangedPath) {
        if ($path -notmatch '^[A-Za-z0-9_.-]+(?:[/\\][A-Za-z0-9_.-]+)*$' -or
            $path.Split(@('/', '\')) -contains '..') { throw 'Invalid intent checkpoint changed path.' }
    }
    if ($null -ne $observation.Check) {
        $check = $observation.Check
        if (@($check.PSObject.Properties.Name | Where-Object {
            $_ -cnotin @('Proof', 'Status', 'Blocker', 'Reference', 'Remaining')
        }).Count -or $check.Proof -cne $Checkpoint.NextProof -or
            $check.Status -cnotin @('passed', 'failed', 'running', 'unknown')) {
            throw 'Intent checkpoint check is not proof-bound metadata.'
        }
        foreach ($value in @([string]$check.Blocker, [string]$check.Reference)) {
            if ($value.Length -gt 240 -or $value -match '[\r\n`{}<>]') {
                throw 'Intent checkpoint check must not contain logs or source.'
            }
        }
    }
}

function Get-CiJournalRecords {
    param([IO.Stream]$Stream)
    $Stream.Position = 0
    $reader = [IO.StreamReader]::new($Stream, $script:utf8, $false, 4096, $true)
    try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
    if (-not $text.EndsWith("`n", [StringComparison]::Ordinal)) {
        throw 'Coordination journal has an interrupted tail; preserve it and request repair before resume.'
    }
    $records = @()
    foreach ($line in $text.TrimEnd("`n").Split("`n")) {
        try { $record = ConvertFrom-Json -InputObject $line -ErrorAction Stop }
        catch [ArgumentException] { throw 'Coordination journal contains malformed JSON; resume refused.' }
        $records += $record
    }
    if (-not $records.Count -or $records[0].Schema -cne 'skalary/coordination-journal@1') {
        throw 'Unknown coordination journal format.'
    }
    Get-CiBenchmarkModel -RunContext $records[0] | Out-Null
    Get-CiBenchmarkSource -RunContext $records[0] | Out-Null
    if ($records[0].PSObject.Properties.Name -contains 'IssueAdmission') {
        Assert-CiIssueMetadata -Admission $records[0].IssueAdmission
    }
    $finalization = $records[0].PSObject.Properties.Name -contains 'FinalizationOnly'
    if ($finalization -and ($records[0].FinalizationOnly -isnot [bool] -or -not $records[0].FinalizationOnly -or
        $records[0].Repositories.Count -ne 1 -or $records[0].Slices.Count -or
        $records[0].PSObject.Properties.Name -contains 'IssueAdmission')) {
        throw 'Invalid finalization-only journal declaration.'
    }
    $seen = @()
    for ($i = 1; $i -lt $records.Count; $i++) {
        $entry = $records[$i]
        if ($finalization -and ($entry.SliceId -or $entry.Kind -cin @('dispatch', 'integrate', 'checkpoint'))) {
            throw 'Finalization-only journal cannot contain implementation events.'
        }
        $fields = @('RunId', 'WriterId', 'EventId', 'Kind', 'Outcome', 'SliceId', 'Reason',
            'References', 'Withheld', 'Sequence', 'TimeUtc', 'IntentCheckpoint', 'UnattendedDecision')
        if (@($entry.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
            $entry.EventId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
            $entry.Kind -cnotin @('dispatch', 'wait', 'redirect', 'decision', 'integrate', 'review',
                'terminal', 'interrupted', 'restart', 'refused', 'verification', 'feedback', 'checkpoint') -or
            $entry.Outcome -cnotin @('started', 'success', 'failure', 'waiting', 'needs-human', 'offline-rebundle', 'refused') -or
            $entry.Reason.Length -gt 240 -or $entry.Reason -match '[\r\n`{}<>]' -or
            @(Find-HighConfidenceSecret (ConvertTo-CiJournalJson $entry)).Count) {
            throw 'Journal event contains invalid or sensitive non-metadata content.'
        }
        if ($entry.Sequence -ne $i -or $entry.EventId -cin $seen -or
            $entry.RunId -cne $records[0].RunId -or $entry.WriterId -cne $records[0].WriterId) {
            throw 'Coordination journal ordering, event identity or writer changed.'
        }
        $seen += $entry.EventId
        if ($entry.PSObject.Properties.Name -contains 'IntentCheckpoint') {
            if ($entry.Kind -cne 'checkpoint' -or $entry.SliceId -cnotin $records[0].Slices.Id) {
                throw 'Intent checkpoint must name a declared slice.'
            }
            Assert-CiIntentCheckpoint $entry.IntentCheckpoint
        }
        elseif ($entry.Kind -ceq 'checkpoint') { throw 'Missing intent checkpoint metadata.' }
        if ($entry.PSObject.Properties.Name -contains 'UnattendedDecision') {
            if ($records[0].PSObject.Properties.Name -cnotcontains 'IssueAdmission' -or
                $entry.Kind -cne 'decision' -or $entry.SliceId -cnotin $records[0].Slices.Id -or
                $entry.Outcome -cne $(if ($entry.UnattendedDecision.Disposition -ceq 'needs-human') { 'needs-human' } else { 'success' })) {
                throw 'Unattended decision must belong to its issue run and affected slice.'
            }
            Assert-CiIssueMetadata -Decision $entry.UnattendedDecision
        }
        foreach ($reference in $entry.References) {
            $referenceFields = @('Kind', 'Repo', 'Value', 'Available')
            $valid = switch ($reference.Kind) {
                commit { $reference.Value -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -and [bool]$reference.Repo }
                evidence { $reference.Value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' }
                session { $reference.Value -cmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' }
                'pull-request' { $reference.Value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/pull/[1-9][0-9]*$' }
                check { $reference.Value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(?:actions/runs|runs)/[1-9][0-9]*$' }
                default { $reference.Value -cmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$' }
            }
            $withheld = $reference.Value -ceq '[WITHHELD:invalid-or-sensitive-reference]' -and
                $reference.Available -is [bool] -and -not $reference.Available
            if (@($reference.PSObject.Properties.Name | Where-Object { $_ -cnotin $referenceFields }).Count -or
                $reference.Kind -cnotin @('commit', 'evidence', 'artifact', 'usage', 'session', 'decision', 'review', 'pull-request', 'check') -or
                $reference.Available -isnot [bool] -or (-not $valid -and -not $withheld) -or
                ($reference.Repo -and $reference.Repo -cnotin $records[0].Repositories.Id)) {
                throw 'Journal contains an invalid metadata reference.'
            }
        }
    }
    return $records
}

function Open-CiJournalStream {
    param([object]$Journal, [switch]$Create)
    Resolve-ConfinedPlanPath -Context $Journal.Context -Path (Split-Path -Parent $Journal.Path) -PathType Container | Out-Null
    if (Test-Path -LiteralPath $Journal.Path) {
        $checked = Open-ConfinedPlanFile -Context $Journal.Context -Path $Journal.Path
        $checked.Dispose()
    }
    $mode = if ($Create) { [IO.FileMode]::CreateNew } else { [IO.FileMode]::Open }
    [IO.File]::Open($Journal.Path, $mode, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
}

function Open-CiCoordinationJournal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [object]$Feedback,
        [object]$IssueAdmission,
        [switch]$Resume,
        [AllowEmptyString()][string]$ExpectedBenchmarkModel = '',
        [object]$ExpectedBenchmarkSource,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object]$ActiveContext
    )
    $identityFields = @('Runtime', 'HostVersion', 'CliVersion', 'CliSha256', 'NativeRevision',
        'NativeCompanions', 'NativePayloadSha256', 'DockerImageId')
    if (@($Identity.PSObject.Properties.Name | Where-Object { $_ -cnotin $identityFields }).Count -or
        @($identityFields | Where-Object { $_ -cnotin $Identity.PSObject.Properties.Name }).Count -or
        $Identity.Runtime -cnotin @('app', 'container', 'sandbox') -or
        $Identity.CliSha256 -cnotmatch '^[0-9a-f]{64}$' -or
        $Identity.NativePayloadSha256 -cnotmatch '^[0-9a-f]{64}$' -or
        ($Identity.NativeRevision -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -and
            -not ($Identity.Runtime -ceq 'app' -and $Identity.NativeRevision -is [string] -and $Identity.NativeRevision -ceq '')) -or
        [string]::IsNullOrWhiteSpace($Identity.CliVersion) -or
        [string]::IsNullOrWhiteSpace($Identity.HostVersion) -or
        -not $Identity.NativeCompanions.Count -or
        ($Identity.Runtime -eq 'container' -and $Identity.DockerImageId -cnotmatch '^sha256:[0-9a-f]{64}$') -or
        ($Identity.Runtime -ne 'container' -and $Identity.DockerImageId)) {
        throw 'Journal runtime/CLI/plugin/image identity is missing or malformed.'
    }
    $benchmarkModel = Get-CiBenchmarkModel -RunContext $RevisionSet
    if ($benchmarkModel -cne $ExpectedBenchmarkModel) {
        throw 'Benchmark model context is missing or contradicts the admitted selection.'
    }
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    $sourceArguments = @{ RequiredOrigin = $RequiredOrigin; ObservedOrigin = $ObservedOrigin }
    if ($null -ne (Get-CiBenchmarkSource $RevisionSet) -or $null -ne $ExpectedBenchmarkSource) {
        $sourceArguments = @{
            ProjectRoot = $owner.Root
            ExpectedHead = (& git -C $owner.Root rev-parse HEAD)
            RequiredOrigin = $RequiredOrigin
            ObservedOrigin = $ObservedOrigin
        }
        if ($LASTEXITCODE -ne 0) { throw 'Cannot identify benchmark journal worktree HEAD.' }
    }
    $source = Test-CiBenchmarkSource -RunContext $RevisionSet -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -CanaryEvidence $CanaryEvidence -ActiveContext $ActiveContext @sourceArguments
    if ($source -and ($Identity.Runtime -cne 'app' -or $Identity.NativeRevision -cne $source.Revision -or
        $Identity.NativePayloadSha256 -cne $source.PayloadSha256 -or
        ($Identity.NativeCompanions -join ',') -cne ($source.Companions -join ','))) {
        throw 'Benchmark journal runtime identity does not match the projected source.'
    }
    $baseline = Test-PlanCriteriaBaseline -RepoRoot $owner.Root -PlanReference $RevisionSet.PlanId
    if ($baseline.BaselineCommit -cne $RevisionSet.CriteriaCommit -or $baseline.Marker -cne $RevisionSet.Marker) {
        throw 'Journal criteria authority changed.'
    }
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $owner.Root
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $header = [pscustomobject][ordered]@{
        Schema = 'skalary/coordination-journal@1'; RunId = $RunId; WriterId = $WriterId
        PlanId = $RevisionSet.PlanId; CriteriaCommit = $RevisionSet.CriteriaCommit; Marker = $RevisionSet.Marker
        Identity = $Identity; Owner = $RevisionSet.Owner
        Repositories = @($RevisionSet.Repositories | Select-Object Id, Branch, Base)
        Slices = @($RevisionSet.Slices); Verification = @($RevisionSet.Verification)
    }
    if ($benchmarkModel) {
        $header | Add-Member -NotePropertyName BenchmarkModel -NotePropertyValue $benchmarkModel
    }
    if ($source) { $header | Add-Member -NotePropertyName BenchmarkSource -NotePropertyValue $source }
    if ($RevisionSet.PSObject.Properties.Name -contains 'FinalizationOnly' -and $RevisionSet.FinalizationOnly) {
        if ($RunId -cne $RevisionSet.RunId -or $RevisionSet.Repositories.Count -ne 1 -or
            $RevisionSet.Slices.Count -or $RevisionSet.Accepted.Count -or $null -ne $IssueAdmission) {
            throw 'Finalization-only journal requires its new run, sole owner and no implementation or issue admission.'
        }
        if (-not $Resume) {
            if (Test-Path -LiteralPath $path) { throw 'Finalization-only admission requires a new journal.' }
            $head = @(& git -C $owner.Root status --porcelain=v2 --branch --no-ahead-behind --untracked-files=all)
            if ($LASTEXITCODE -ne 0 -or $plan.IsArchived -or
                -not (Get-PlanProgress -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root).IsComplete -or
                "# branch.oid $($owner.Base)" -cnotin $head -or "# branch.head $($owner.Branch)" -cnotin $head -or
                @($head | Where-Object { -not $_.StartsWith('# ', [StringComparison]::Ordinal) }).Count) {
                throw 'Finalization-only admission source moved or is not clean, complete and active.'
            }
        }
        $header | Add-Member -NotePropertyName FinalizationOnly -NotePropertyValue $true
    }
    if ($null -ne $Feedback) {
        if ($Feedback.Enabled -isnot [bool] -or $Feedback.ReadOnly -isnot [bool] -or
            -not $Feedback.ReadOnly -or $Feedback.Owner -cne $WriterId -or
            $Feedback.TerminalOwner -cnotin @('implementation', 'factory') -or
            $Feedback.Destination -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
            -not $Feedback.Artifacts.Count -or
            @($Feedback.PSObject.Properties.Name | Where-Object {
                $_ -cnotin @('Enabled', 'ReadOnly', 'Owner', 'TerminalOwner', 'Destination', 'Artifacts')
            }).Count) {
            throw 'Feedback requires explicit opt-in, owner, read-only artifacts and authorized session destination.'
        }
        foreach ($artifact in $Feedback.Artifacts) {
            if ($artifact.Repo -cne $RevisionSet.Owner -or
                $artifact.Path -cnotmatch ('^(?:plan\.md|assets/(?:intent|design|requirements|risks|decisions)\.md|assets/coordination-' +
                    [regex]::Escape($RunId) + '\.jsonl)$') -or
                @($artifact.PSObject.Properties.Name | Where-Object { $_ -cnotin @('Repo', 'Path') }).Count) {
                throw 'Feedback artifact is not an authorized owner plan or coordination journal reference.'
            }
        }
        if (@($Feedback.Artifacts.Path | Sort-Object -Unique).Count -ne $Feedback.Artifacts.Count -or
            'plan.md' -cnotin $Feedback.Artifacts.Path -or
            "assets/coordination-$RunId.jsonl" -cnotin $Feedback.Artifacts.Path) {
            throw 'Feedback requires unique plan and journal references.'
        }
        $header | Add-Member -NotePropertyName Feedback -NotePropertyValue $Feedback
    }
    if ($null -ne $IssueAdmission) {
        Assert-CiIssueMetadata -Admission $IssueAdmission
        $header | Add-Member -NotePropertyName IssueAdmission -NotePropertyValue $IssueAdmission
    }
    $json = ConvertTo-CiJournalJson $header
    if (@(Find-HighConfidenceSecret $json).Count -or $json -match '(?i)"(?:prompt|transcript|source|token|password)"\s*:') {
        throw 'Journal declaration contains sensitive or non-metadata content.'
    }
    $journal = [pscustomobject]@{ Path = $path; Context = $context; Header = $header; RevisionSet = $RevisionSet }
    $exists = Test-Path -LiteralPath $path
    if ($Resume -and -not $exists) { throw 'Missing coordination journal; resume refused.' }
    $stream = Open-CiJournalStream $journal -Create:(-not $exists)
    try {
        if ($stream.Length -eq 0) {
            if ($exists) { throw 'Empty interrupted coordination journal; resume refused.' }
            $bytes = $script:utf8.GetBytes($json + "`n")
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush($true)
        }
        else {
            $records = @(Get-CiJournalRecords $stream)
            if ((ConvertTo-CiJournalJson $records[0]) -cne $json) {
                throw 'Journal runtime/CLI/plugin/image identity, writer or declared revision set changed; resume refused.'
            }
        }
    }
    finally { $stream.Dispose() }
    return $journal
}

function Read-CiCoordinationJournal {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [switch]$ReadOnly)
    $stream = if ($ReadOnly) { Open-ConfinedPlanFile -Context $Journal.Context -Path $Journal.Path } else { Open-CiJournalStream $Journal }
    try {
        $records = @(Get-CiJournalRecords $stream)
        if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $Journal.Header)) {
            throw 'Journal header changed; resume refused.'
        }
        return $records
    }
    finally { $stream.Dispose() }
}

function Read-CiJournalTransport {
    param([Parameter(Mandatory)][byte[]]$Content)
    if (-not $Content.Length -or $Content.Length -gt 8MB) { throw 'Journal transport must be bounded metadata.' }
    $stream = [IO.MemoryStream]::new($Content, $false)
    try { Get-CiJournalRecords $stream } finally { $stream.Dispose() }
}

function Add-CiJournalEvent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Journal,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$EventId,
        [Parameter(Mandatory)][ValidateSet('dispatch', 'wait', 'redirect', 'decision', 'integrate', 'review',
            'terminal', 'interrupted', 'restart', 'refused', 'verification', 'feedback', 'checkpoint')][string]$Kind,
        [Parameter(Mandatory)][ValidateSet('started', 'success', 'failure', 'waiting', 'needs-human',
            'offline-rebundle', 'refused')][string]$Outcome,
        [Parameter(Mandatory)][string]$Reason,
        [string]$SliceId = '',
        [hashtable[]]$Reference = @(),
        [object]$IntentCheckpoint,
        [object]$UnattendedDecision,
        [switch]$IfNew
    )
    if ($Journal.Header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $Journal.Header.FinalizationOnly -and
        ($SliceId -or $Kind -cin @('dispatch', 'integrate', 'checkpoint'))) {
        throw 'Finalization-only journal does not authorize implementation events.'
    }
    if ($SliceId -and $SliceId -cnotin $Journal.Header.Slices.Id) { throw 'Undeclared journal slice.' }
    $withheld = @()
    if ($Reason.Length -gt 240 -or $Reason -match '[\r\n`{}<>]' -or
        @(Find-HighConfidenceSecret $Reason).Count -or
        $Reason -match '(?i)\b(password|token|secret|api[-_]?key|authorization)\s*[:=]') {
        $Reason = '[WITHHELD:non-metadata-or-sensitive]'
        $withheld += 'reason'
    }
    $refs = foreach ($ref in $Reference) {
        if ($ref.Kind -cnotin @('commit', 'evidence', 'artifact', 'usage', 'session', 'decision', 'review', 'pull-request', 'check')) {
            throw 'Journal accepts metadata references, never source, prompts or transcripts.'
        }
        $repo = if ($ref.ContainsKey('Repo')) { [string]$ref.Repo } else { '' }
        if ($repo -and $repo -cnotin $Journal.Header.Repositories.Id) { throw 'Undeclared journal repository.' }
        $value = [string]$ref.Value
        $available = $true
        $valid = switch ($ref.Kind) {
            commit { $value -cmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -and [bool]$repo }
            evidence { $value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' }
            session { $value -cmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' }
            'pull-request' { $value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/pull/[1-9][0-9]*$' }
            check { $value -cmatch '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(?:actions/runs|runs)/[1-9][0-9]*$' }
            default { $value -cmatch '^assets/[A-Za-z0-9._-]+\.(?:md|json|jsonl)$' }
        }
        if (-not $valid -or @(Find-HighConfidenceSecret $value).Count) {
            $value = '[WITHHELD:invalid-or-sensitive-reference]'
            $available = $false
            $withheld += "reference:$($ref.Kind)"
        }
        elseif ($ref.Kind -cin @('artifact', 'usage', 'decision', 'review')) {
            $target = Join-Path $Journal.Context.PlanPath $value
            $available = Test-Path -LiteralPath $target -PathType Leaf
            if ($available) { Resolve-ConfinedPlanPath -Context $Journal.Context -Path $target | Out-Null }
        }
        [pscustomobject][ordered]@{ Kind = $ref.Kind; Repo = $repo; Value = $value; Available = [bool]$available }
    }
    $body = [pscustomobject][ordered]@{
        RunId = $Journal.Header.RunId; WriterId = $Journal.Header.WriterId; EventId = $EventId
        Kind = $Kind; Outcome = $Outcome; SliceId = $SliceId; Reason = $Reason
        References = @($refs); Withheld = @($withheld)
    }
    if ($null -ne $IntentCheckpoint) {
        if ($Kind -cne 'checkpoint' -or -not $SliceId) { throw 'Checkpoint requires its slice and event kind.' }
        Assert-CiIntentCheckpoint $IntentCheckpoint
        $body | Add-Member -NotePropertyName IntentCheckpoint -NotePropertyValue $IntentCheckpoint
    }
    elseif ($Kind -ceq 'checkpoint') { throw 'Missing intent checkpoint metadata.' }
    if ($null -ne $UnattendedDecision) {
        if ($Journal.Header.PSObject.Properties.Name -cnotcontains 'IssueAdmission' -or
            $Kind -cne 'decision' -or -not $SliceId -or
            $Outcome -cne $(if ($UnattendedDecision.Disposition -ceq 'needs-human') { 'needs-human' } else { 'success' })) {
            throw 'Unattended decision must belong to its issue run and affected slice.'
        }
        Assert-CiIssueMetadata -Decision $UnattendedDecision
        $body | Add-Member -NotePropertyName UnattendedDecision -NotePropertyValue $UnattendedDecision
    }
    $stream = Open-CiJournalStream $Journal
    try {
        $records = @(Get-CiJournalRecords $stream)
        if ((ConvertTo-CiJournalJson $records[0]) -cne (ConvertTo-CiJournalJson $Journal.Header)) {
            throw 'Journal header changed; append refused.'
        }
        $prior = @($records | Select-Object -Skip 1 | Where-Object EventId -CEQ $EventId)
        if ($prior.Count) {
            $oldBody = $prior[0] | Select-Object RunId, WriterId, EventId, Kind, Outcome, SliceId, Reason, References, Withheld
            if ($prior[0].PSObject.Properties.Name -contains 'IntentCheckpoint') {
                $oldBody | Add-Member -NotePropertyName IntentCheckpoint -NotePropertyValue $prior[0].IntentCheckpoint
            }
            if ($prior[0].PSObject.Properties.Name -contains 'UnattendedDecision') {
                $oldBody | Add-Member -NotePropertyName UnattendedDecision -NotePropertyValue $prior[0].UnattendedDecision
            }
            if ((ConvertTo-CiJournalJson $oldBody) -cne (ConvertTo-CiJournalJson $body)) {
                throw 'Journal event identity reused with different content.'
            }
            if ($IfNew) { return $null }
            return $prior[0]
        }
        $body | Add-Member -NotePropertyName Sequence -NotePropertyValue $records.Count
        $body | Add-Member -NotePropertyName TimeUtc -NotePropertyValue ([DateTime]::UtcNow.ToString('o'))
        $stream.Position = $stream.Length
        $bytes = $script:utf8.GetBytes((ConvertTo-CiJournalJson $body) + "`n")
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Flush($true)
        if ($SliceId -and $Kind -eq 'dispatch') {
            $Journal.RevisionSet.ActiveSlices = @(@($Journal.RevisionSet.ActiveSlices) + $SliceId | Select-Object -Unique)
        }
        elseif ($SliceId -and $Kind -cin @('integrate', 'refused')) {
            $Journal.RevisionSet.ActiveSlices = @($Journal.RevisionSet.ActiveSlices | Where-Object { $_ -cne $SliceId })
        }
        if ($null -ne $UnattendedDecision -and $Outcome -ceq 'needs-human') {
            $Journal.RevisionSet.BlockedSlices = @(@($Journal.RevisionSet.BlockedSlices) + $SliceId | Select-Object -Unique)
        }
        return $body
    }
    finally { $stream.Dispose() }
}

function Add-CiJournalIntegration {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [Parameter(Mandatory)][object]$Result,
        [Parameter(Mandatory)][string]$IntegrationCommit, [Parameter(Mandatory)][string]$EventId,
        [Parameter(Mandatory)][hashtable[]]$EvidenceReference)
    if (-not @($EvidenceReference | Where-Object {
        $_.Kind -ceq 'evidence' -and $_.Value -cmatch '^(?:test:[A-Za-z0-9._-]+|review:(?:cr|dr))$' -and
        -not @(Find-HighConfidenceSecret $_.Value).Count
    }).Count) {
        throw 'Journal integration is missing current evidence references.'
    }
    Add-CiAcceptedSlice -RevisionSet $Journal.RevisionSet -Result $Result -IntegrationCommit $IntegrationCommit
    Add-CiJournalEvent -Journal $Journal -EventId $EventId -Kind integrate -Outcome success `
        -SliceId $Result.SliceId -Reason 'Exact checked slice integrated; references are not reusable approval.' `
        -Reference (@(
            @{ Kind = 'commit'; Repo = $Result.Repo; Value = $Result.StartCommit }
            @{ Kind = 'commit'; Repo = $Result.Repo; Value = $Result.ResultCommit }
            @{ Kind = 'commit'; Repo = $Result.Repo; Value = $IntegrationCommit }
        ) + $EvidenceReference)
}

function Restore-CiJournalAcceptance {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Journal, [switch]$ReadOnly)
    if ($Journal.Header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $Journal.Header.FinalizationOnly) {
        throw 'Finalization-only admission has no accepted slices to restore or live review authority to reconstruct.'
    }
    $Journal.RevisionSet.RequiresJournalReconciliation = $true
    $Journal.RevisionSet.Accepted = @()
    $records = @(Read-CiCoordinationJournal $Journal -ReadOnly:$ReadOnly)
    $active = @()
    foreach ($entry in @($records | Select-Object -Skip 1)) {
        if (-not $entry.SliceId) { continue }
        if ($entry.Kind -ceq 'dispatch') { $active = @($active + $entry.SliceId | Select-Object -Unique) }
        elseif ($entry.Kind -cin @('integrate', 'refused')) {
            $active = @($active | Where-Object { $_ -cne $entry.SliceId })
        }
    }
    foreach ($entry in @($records | Select-Object -Skip 1 | Where-Object Kind -CEQ integrate)) {
        $commits = @($entry.References | Where-Object Kind -CEQ commit)
        if ($entry.Outcome -cne 'success' -or $commits.Count -ne 3 -or
            @($commits | Where-Object { -not $_.Available }).Count -or
            -not @($entry.References | Where-Object { $_.Kind -ceq 'evidence' -and $_.Available }).Count) {
            throw 'Journal integration is incomplete or missing evidence; resume refused.'
        }
        $result = [pscustomobject]@{
            SliceId = $entry.SliceId; Repo = $commits[0].Repo; StartCommit = $commits[0].Value
            ResultCommit = $commits[1].Value; IntegrationCommit = $commits[2].Value
        }
        if ($result.Repo -cnotin $Journal.RevisionSet.Repositories.Id -or
            $result.SliceId -cnotin $Journal.RevisionSet.Slices.Id) { throw 'Undeclared journal integration.' }
        if (@($commits | Where-Object Repo -CNE $result.Repo).Count) { throw 'Journal integration repository changed.' }
        $repo = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $result.Repo)[0]
        $slice = @($Journal.RevisionSet.Slices | Where-Object Id -CEQ $result.SliceId)[0]
        $changed = @(& git -C $repo.Root -c core.quotepath=false diff --name-only --no-renames `
            $result.StartCommit $result.ResultCommit)
        if ($LASTEXITCODE -ne 0 -or -not $changed.Count) { throw 'Cannot recover journal slice source scope.' }
        $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot `
            @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0].Root
        $planPath = [IO.Path]::GetRelativePath(
            @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0].Root,
            (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
        if ($result.Repo -ceq $Journal.Header.Owner) {
            if ($plan.IsArchived) {
                $candidates = @($planPath, "docs/implementation-plans/$($plan.FolderName)/plan.md")
                $historicalPaths = @(foreach ($commit in @($result.StartCommit, $result.ResultCommit)) {
                    $tree = @(& git -C $repo.Root -c core.quotepath=false ls-tree $commit -- @candidates)
                    if ($LASTEXITCODE -ne 0 -or $tree.Count -ne 1) {
                        throw "Missing or ambiguous journal plan revision at '$commit'."
                    }
                    if ($tree[0] -cnotmatch '^100(?:644|755) blob (?:[0-9a-f]{40}|[0-9a-f]{64})\t(?<path>.+)$' -or
                        $Matches.path -cnotin $candidates) {
                        throw 'Journal plan revision is not a regular canonical plan file.'
                    }
                    $Matches.path
                })
                if ($historicalPaths[0] -cne $historicalPaths[1]) {
                    throw 'Recovered journal slice moved its plan path.'
                }
                $planPath = $historicalPaths[0]
                if ($ReadOnly -and $Journal.Header.PSObject.Properties.Name -contains 'IssueAdmission' -and
                    $planPath -cne $Journal.Header.IssueAdmission.PlanPath) {
                    throw 'Recovered journal plan path differs from issue admission.'
                }
            }
            $oldText = @(& git -C $repo.Root show "$($result.StartCommit):$planPath")
            if ($LASTEXITCODE -ne 0) { throw 'Missing journal dispatch plan revision.' }
            $newText = @(& git -C $repo.Root show "$($result.ResultCommit):$planPath")
            if ($LASTEXITCODE -ne 0) { throw 'Missing journal result plan revision.' }
            if ($plan.IsArchived) {
                foreach ($text in @(($oldText -join "`n"), ($newText -join "`n"))) {
                    $markers = Get-PlanHeaderMarkers -Content $text
                    $id = if ($markers.PlanId) { $markers.PlanId.ToLowerInvariant() } else { $plan.FolderId }
                    if ($id -cne $Journal.Header.PlanId -or $markers.PlanningConfirmed -cne $Journal.Header.Marker) {
                        throw 'Recovered journal plan identity or criteria marker changed.'
                    }
                }
            }
            $old = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent ($oldText -join "`n")
            $new = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent ($newText -join "`n")
            if (($old.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]') -cne
                ($new.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]')) {
                throw 'Recovered journal slice changed plan content.'
            }
            $completed = @($new.Steps | Where-Object { $_.Id -ceq $slice.StepId -and $_.Status -eq 'x' })
            if ($completed.Count -ne 1 -or
                @($completed[0].After | Where-Object {
                    $dependency = $_
                    -not @($new.Steps | Where-Object { $_.Id -ceq $dependency -and $_.Status -eq 'x' }).Count
                }).Count) {
                throw 'Recovered journal slice has no completed dependency-ready step.'
            }
            for ($i = 0; $i -lt $old.Steps.Count; $i++) {
                if ($old.Steps[$i].Status -ceq $new.Steps[$i].Status) { continue }
                if ($old.Steps[$i].Id -cne $slice.StepId -or $old.Steps[$i].Role -eq 'human' -or
                    $old.Steps[$i].Status -eq 'x' -or $new.Steps[$i].Status -ne 'x') {
                    throw 'Recovered journal slice changed unauthorized checklist progress.'
                }
            }
        }
        foreach ($path in $changed) {
            if ($result.Repo -ceq $Journal.Header.Owner -and $path -ceq $planPath) { continue }
            if (-not @($slice.WritePath | Where-Object {
                $allowed = $_.Replace('\', '/').TrimEnd('/')
                $path -ieq $allowed -or $path.StartsWith("$allowed/", [StringComparison]::OrdinalIgnoreCase)
            }).Count -or ($result.Repo -cne $Journal.Header.Owner -and
                $path.StartsWith('docs/implementation-plans/', [StringComparison]::OrdinalIgnoreCase))) {
                throw 'Recovered journal slice is outside declared source scope.'
            }
        }
        foreach ($reference in @($entry.References | Where-Object Kind -CIn @('artifact', 'usage', 'review'))) {
            if (-not $reference.Available -or
                -not (Test-Path -LiteralPath (Join-Path $Journal.Context.PlanPath $reference.Value))) {
                throw 'Recovered journal integration has missing evidence artifacts.'
            }
            Resolve-ConfinedPlanPath -Context $Journal.Context `
                -Path (Join-Path $Journal.Context.PlanPath $reference.Value) | Out-Null
        }
        $head = @(& git -C $repo.Root rev-parse HEAD)
        if ($LASTEXITCODE -ne 0 -or $head.Count -ne 1) { throw 'Cannot identify journal integration HEAD.' }
        Add-CiAcceptedSlice -RevisionSet $Journal.RevisionSet -Result $result -IntegrationCommit $head[0]
    }
    $owner = @($Journal.RevisionSet.Repositories | Where-Object Id -CEQ $Journal.Header.Owner)[0]
    $plan = Resolve-Plan -Reference $Journal.Header.PlanId -RepoRoot $owner.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    foreach ($slice in $Journal.RevisionSet.Slices) {
        if ($slice.Id -cnotin @($Journal.RevisionSet.Accepted | ForEach-Object SliceId) -and
            @($metadata.Steps | Where-Object { $_.Id -ceq $slice.StepId -and $_.Status -eq 'x' }).Count) {
            throw 'Completed plan step has no accepted journal reference; resume refused.'
        }
    }
    $Journal.RevisionSet.RequiresJournalReconciliation = $false
    $Journal.RevisionSet.ActiveSlices = $active
    $Journal.RevisionSet.BlockedSlices = @($records | Where-Object {
        $_.PSObject.Properties.Name -contains 'UnattendedDecision' -and $_.Outcome -ceq 'needs-human'
    } | ForEach-Object SliceId | Select-Object -Unique)
    [pscustomobject]@{
        Status = 'reconciled'; Accepted = @($Journal.RevisionSet.Accepted); ActiveSlice = $active
        RequiresCurrentEvidenceAndScopeReview = $true
        PendingSlice = @($Journal.Header.Slices.Id | Where-Object {
            $_ -cnotin @($Journal.RevisionSet.Accepted | ForEach-Object SliceId)
        })
    }
}

function Resume-CiCoordinationJournal {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$OwnerRoot, [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$')][string]$RunId,
        [Parameter(Mandatory)][string]$WriterId, [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][hashtable]$RepositoryRoot, [object]$Feedback,
        [AllowEmptyString()][string]$ExpectedBenchmarkModel = '',
        [object]$ExpectedBenchmarkSource,
        [string[]]$RequiredOrigin = @(),
        [object[]]$ObservedOrigin = @(),
        [object[]]$CanaryEvidence = @(),
        [object]$ActiveContext)
    $plan = Resolve-Plan -Reference $PlanReference -RepoRoot $OwnerRoot
    $context = New-PlanConfinementContext -PlanDir $plan.Path -RepoRoot $OwnerRoot
    $path = Join-Path $plan.Path "assets\coordination-$RunId.jsonl"
    $stream = Open-ConfinedPlanFile -Context $context -Path $path
    try { $records = @(Get-CiJournalRecords $stream) } finally { $stream.Dispose() }
    $header = $records[0]
    $benchmarkModel = Get-CiBenchmarkModel -RunContext $header
    if ($benchmarkModel -cne $ExpectedBenchmarkModel) {
        throw 'Benchmark model context is missing or contradicts the admitted selection.'
    }
    $sourceArguments = @{ RequiredOrigin = $RequiredOrigin; ObservedOrigin = $ObservedOrigin }
    if ($null -ne (Get-CiBenchmarkSource $header) -or $null -ne $ExpectedBenchmarkSource) {
        $sourceArguments = @{
            ProjectRoot = $OwnerRoot
            ExpectedHead = (& git -C $OwnerRoot rev-parse HEAD)
            RequiredOrigin = $RequiredOrigin
            ObservedOrigin = $ObservedOrigin
        }
        if ($LASTEXITCODE -ne 0) { throw 'Cannot identify benchmark resume worktree HEAD.' }
    }
    $source = Test-CiBenchmarkSource -RunContext $header -ExpectedBenchmarkSource $ExpectedBenchmarkSource `
        -CanaryEvidence $CanaryEvidence -ActiveContext $ActiveContext @sourceArguments
    if ($header.PSObject.Properties.Name -contains 'FinalizationOnly' -and $header.FinalizationOnly) {
        throw 'Finalization-only admission cannot resume from journal history or reconstruct live review authority.'
    }
    if ($RepositoryRoot.Count -ne $header.Repositories.Count -or
        @($RepositoryRoot.Keys | Where-Object { $_ -cnotin $header.Repositories.Id }).Count -or
        (Resolve-Path -LiteralPath $RepositoryRoot[$header.Owner]).Path -ne (Resolve-Path -LiteralPath $OwnerRoot).Path) {
        throw 'Resume requires the exact declared repository roots and criteria owner.'
    }
    $repositories = @($header.Repositories | ForEach-Object {
        @{ Id = $_.Id; Root = $RepositoryRoot[$_.Id]; Branch = $_.Branch; Base = $_.Base }
    })
    $slices = @($header.Slices | ForEach-Object {
        @{ Id = $_.Id; StepId = $_.StepId; Repo = $_.Repo; Dependencies = @($_.Dependencies)
            WritePath = @($_.WritePath); InterfaceOwner = $_.InterfaceOwner; Verification = @($_.Verification) }
    })
    $modelArgument = @{}
    if ($benchmarkModel) { $modelArgument.BenchmarkModel = $benchmarkModel }
    if ($source) {
        $modelArgument.BenchmarkSource = $source
        $modelArgument.RequiredOrigin = $RequiredOrigin
        $modelArgument.ObservedOrigin = $ObservedOrigin
        $modelArgument.CanaryEvidence = $CanaryEvidence
        $modelArgument.ActiveContext = $ActiveContext
    }
    $set = New-CiRevisionSet -Owner $header.Owner -PlanReference $PlanReference -Repository $repositories `
        -Slice $slices -Verification $header.Verification -Resume @modelArgument
    $journal = Open-CiCoordinationJournal -RevisionSet $set -RunId $RunId -WriterId $WriterId -Identity $Identity `
        -Feedback $Feedback -ExpectedBenchmarkModel $ExpectedBenchmarkModel `
        -ExpectedBenchmarkSource $ExpectedBenchmarkSource -RequiredOrigin $RequiredOrigin -ObservedOrigin $ObservedOrigin `
        -CanaryEvidence $CanaryEvidence -ActiveContext $ActiveContext -Resume
    Restore-CiJournalAcceptance $journal | Out-Null
    return $journal
}

Export-ModuleMember -Function Get-CiRuntimeIdentity, Open-CiCoordinationJournal, Read-CiCoordinationJournal,
    Add-CiJournalEvent, Add-CiJournalIntegration, Restore-CiJournalAcceptance, Resume-CiCoordinationJournal,
    Read-CiJournalTransport
