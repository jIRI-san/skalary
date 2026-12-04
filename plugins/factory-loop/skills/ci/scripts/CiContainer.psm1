#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SecretGuard.psm1') -DisableNameChecking

function Read-CiContainerGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -c core.fsmonitor=false -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Container Git verification failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

function Test-CiContainerBundle {
    param([Parameter(Mandatory)][object]$Repository, [Parameter(Mandatory)][string]$Path,
        [string]$ExpectedCommit = $Repository.Base, [string]$RunId = '')
    $refs = foreach ($line in (Read-CiContainerGit $Repository.Root @('bundle', 'list-heads', $Path)).Split("`n")) {
        if ($line -cnotmatch '^(?<commit>[0-9a-f]{40}|[0-9a-f]{64}) (?<name>refs/\S+)$') {
            throw 'Container bundle advertises an invalid ref.'
        }
        [pscustomobject]@{ Commit = $Matches.commit; Name = $Matches.name }
    }
    $primary = "refs/heads/$($Repository.Branch)"
    $selected = @($refs | Where-Object Name -CEQ $primary)
    if ($selected.Count -ne 1 -or $selected[0].Commit -cne $ExpectedCommit -or
        @($refs.Name | Select-Object -Unique).Count -ne $refs.Count) {
        throw 'Container bundle does not advertise the exact admitted integration source.'
    }
    foreach ($ref in $refs) {
        if ($ref.Name -ceq $primary -or ($RunId -and (
            $ref.Name.StartsWith("refs/heads/skalary-ci-$RunId-", [StringComparison]::Ordinal) -or
            $ref.Name.StartsWith("refs/skalary/ci/$RunId/", [StringComparison]::Ordinal)))) { continue }
        throw "Container bundle includes unrelated ref '$($ref.Name)'."
    }
    return @($refs)
}

function New-CiContainerBundle {
    param([Parameter(Mandatory)][object]$Repository, [Parameter(Mandatory)][string]$Path,
        [string]$ExpectedCommit = $Repository.Base, [string]$RunId = '')
    $refs = @("refs/heads/$($Repository.Branch)")
    if ($RunId) {
        $owned = Read-CiContainerGit $Repository.Root @('for-each-ref', '--format=%(refname)',
            "refs/heads/skalary-ci-$RunId-*", "refs/skalary/ci/$RunId/")
        if ($owned) { $refs += @($owned.Split("`n") | Sort-Object) }
    }
    Read-CiContainerGit $Repository.Root (@('bundle', 'create', $Path) + $refs) | Out-Null
    Test-CiContainerBundle $Repository -Path $Path -ExpectedCommit $ExpectedCommit -RunId $RunId
}

function Get-CiContainerHostApproval {
    param([Parameter(Mandatory)][object]$RevisionSet, [string]$Commit = '')
    $owner = @($RevisionSet.Repositories | Where-Object Id -CEQ $RevisionSet.Owner)[0]
    if (-not $Commit) { return [pscustomobject]@{ Commit = ''; Steps = @() } }
    if ($Commit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') { throw 'Host approval needs an exact commit.' }
    Read-CiContainerGit $owner.Root @('merge-base', '--is-ancestor', $owner.Base, $Commit) | Out-Null
    $plan = Resolve-Plan -Reference $RevisionSet.PlanId -RepoRoot $owner.Root
    $path = [IO.Path]::GetRelativePath($owner.Root, (Join-Path $plan.Path 'plan.md')).Replace('\', '/')
    $path = $path.Replace('docs/implementation-plans/archived/', 'docs/implementation-plans/')
    $before = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root `
        -PlanContent (Read-CiContainerGit $owner.Root @('show', "$($owner.Base):$path"))
    $steps = @()
    $commits = Read-CiContainerGit $owner.Root @('rev-list', '--reverse', "$($owner.Base)..$Commit")
    foreach ($current in @($commits.Split("`n") | Where-Object { $_ })) {
        $parents = (Read-CiContainerGit $owner.Root @('rev-list', '--parents', '-n', '1', $current)).Split(' ')
        if ($parents.Count -ne 2) { throw 'Host approvals must be linear human-only commits, not arbitrary merged heads.' }
        $changed = Read-CiContainerGit $owner.Root @('diff', '--name-only', '--no-renames', $parents[1], $current)
        if (@($changed.Split("`n") | Where-Object { $_ -and $_ -cne $path }).Count) {
            throw 'Host approval changed source or criteria; use normal reconfirmation for material changes.'
        }
        $after = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root `
            -PlanContent (Read-CiContainerGit $owner.Root @('show', "${current}:$path"))
        if (($before.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]') -cne
            ($after.Content -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]') -or
            $before.Steps.Count -ne $after.Steps.Count) { throw 'Host approval changed immutable plan content.' }
        for ($i = 0; $i -lt $before.Steps.Count; $i++) {
            if ($before.Steps[$i].Status -ceq $after.Steps[$i].Status) { continue }
            if ($before.Steps[$i].Role -cne 'human' -or $before.Steps[$i].Status -ceq 'x' -or
                $after.Steps[$i].Status -cne 'x') { throw 'Host approval may only complete an existing human gate.' }
            $steps += $before.Steps[$i].Id
        }
        $before = $after
    }
    [pscustomobject]@{ Commit = $Commit; Steps = @($steps | Select-Object -Unique) }
}

function Write-CiContainerRecovery {
    param([Parameter(Mandatory)][object]$Declaration, [Parameter(Mandatory)][string]$AttemptId,
        [Parameter(Mandatory)][int]$ExitCode, [Parameter(Mandatory)][string]$Directory,
        [Parameter(Mandatory)][string]$UsageDirectory, [string]$HostApprovalCommit = '')
    [void](New-Item -ItemType Directory -Path $Directory -Force)
    $set = $Declaration.RevisionSet
    $repos = foreach ($repo in $set.Repositories) {
        $head = Read-CiContainerGit $repo.Root @('rev-parse', "refs/heads/$($repo.Branch)")
        $refs = @(New-CiContainerBundle $repo -Path (Join-Path $Directory "$($repo.Id).bundle") `
            -ExpectedCommit $head -RunId $Declaration.RunId)
        [pscustomobject]@{ Repo = $repo.Id; Commit = $head; Branch = $repo.Branch; Base = $repo.Base
            Dirty = [bool](Read-CiContainerGit $repo.Root @('status', '--porcelain', '--untracked-files=all'))
            Refs = $refs }
    }
    $owner = @($set.Repositories | Where-Object Id -CEQ $set.Owner)[0]
    $plan = Resolve-Plan -Reference $set.PlanId -RepoRoot $owner.Root
    $journalPath = Join-Path $plan.Path "assets/coordination-$($Declaration.RunId).jsonl"
    $journalAvailable = Test-Path -LiteralPath $journalPath
    $blocker = $null
    if ($journalAvailable) {
        $journal = Open-CiCoordinationJournal $set -RunId $Declaration.RunId `
            -WriterId $Declaration.WriterId -Identity $Declaration.Identity `
            -Feedback $(if ($Declaration.PSObject.Properties.Name -contains 'Feedback') { $Declaration.Feedback } else { $null }) -Resume
        $records = @(Read-CiCoordinationJournal $journal)
        $blocker = @($records | Select-Object -Skip 1 | Where-Object {
            $_.Kind -cin @('wait', 'interrupted', 'terminal')
        } | Select-Object -Last 1)
        $blocker = if ($blocker.Count) { $blocker[0] } else { $null }
        if ((Get-Item -LiteralPath $journal.Path).Length -gt 8MB) { throw 'Recovery journal exceeds the bounded metadata transport.' }
        Copy-Item -LiteralPath $journal.Path -Destination (Join-Path $Directory 'journal.jsonl')
    }
    $usage = @()
    if (Test-Path -LiteralPath $UsageDirectory) {
        $files = @(Get-ChildItem -LiteralPath $UsageDirectory -File -Filter 'session-usage-whole-plan-*.json')
        if ($files.Count -gt 64) { throw 'Recovery usage exceeds the bounded transport; preserve the container.' }
        foreach ($file in $files) {
            if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -gt 256KB -or
                $file.Name -cnotmatch '^session-usage-whole-plan-[A-Za-z0-9-]+\.json$') {
                throw 'Recovery usage must be bounded regular sidecars.'
            }
            $text = Get-Content -LiteralPath $file.FullName -Raw
            $null = $text | ConvertFrom-Json
            if (@(Find-HighConfidenceSecret $text).Count -or
                $text -match '(?i)"(?:prompt|transcript|source|token|password)"\s*:') {
                throw 'Recovery usage contains forbidden payload or credential content.'
            }
            $usagePath = "usage/$($file.Name)"
            [void](New-Item -ItemType Directory -Path (Join-Path $Directory 'usage') -Force)
            Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $Directory $usagePath)
            $usage += [pscustomobject]@{ Path = $usagePath
                Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() }
        }
    }
    $packet = [pscustomobject]@{ RunId = $Declaration.RunId; AttemptId = $AttemptId
        CriteriaCommit = $set.CriteriaCommit; Identity = $Declaration.Identity; ExitCode = $ExitCode
        Accepted = $false; Scope = @($Declaration.Scope); Repositories = @($repos); JournalAvailable = [bool]$journalAvailable
        Blocker = $blocker; Usage = $usage; HostApprovalCommit = $HostApprovalCommit }
    $packet | ConvertTo-Json -Depth 40 | Set-Content (Join-Path $Directory 'recovery.json') -Encoding utf8NoBOM
    $packet
}

function Read-CiContainerRecovery {
    param([Parameter(Mandatory)][object]$Declaration, [Parameter(Mandatory)][string]$AttemptId,
        [Parameter(Mandatory)][string]$Directory, [Parameter(Mandatory)][int]$ExitCode)
    $path = Join-Path $Directory 'recovery.json'
    $metadata = Get-Item -LiteralPath $path
    if (($metadata.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $metadata.Length -gt 256KB) {
        throw 'Stopped recovery must be bounded regular metadata.'
    }
    $packet = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    if ($packet.RunId -cne $Declaration.RunId -or $packet.AttemptId -cne $AttemptId -or
        $packet.CriteriaCommit -cne $Declaration.RevisionSet.CriteriaCommit -or
        $packet.ExitCode -ne $ExitCode -or $packet.Accepted -isnot [bool] -or $packet.Accepted -or
        (ConvertTo-Json $packet.Identity -Depth 20 -Compress) -cne
        (ConvertTo-Json $Declaration.Identity -Depth 20 -Compress) -or
        (ConvertTo-Json @($packet.Scope) -Compress) -cne (ConvertTo-Json @($Declaration.Scope) -Compress) -or
        ($packet.Repositories.Repo -join ',') -cne ($Declaration.RevisionSet.Repositories.Id -join ',')) {
        throw 'Stopped transport has stale run, source or runtime identity; it is not acceptance.'
    }
    $allowed = @('recovery.json', 'journal.jsonl') + @($packet.Repositories | ForEach-Object { "$($_.Repo).bundle" })
    foreach ($usage in $packet.Usage) {
        if ($usage.Path -cnotmatch '^usage/session-usage-whole-plan-[A-Za-z0-9-]+\.json$' -or
            $usage.Sha256 -cnotmatch '^[0-9a-f]{64}$') { throw 'Stopped usage has an invalid metadata path.' }
        $allowed += $usage.Path
    }
    foreach ($file in Get-ChildItem -LiteralPath $Directory -Recurse -Force) {
        if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Stopped transport contains a link.' }
        if ($file.PSIsContainer) { continue }
        $relative = [IO.Path]::GetRelativePath($Directory, $file.FullName).Replace('\', '/')
        if ($relative -cnotin $allowed) { throw 'Stopped transport contains an undeclared payload.' }
    }
    if ($packet.JournalAvailable -isnot [bool]) { throw 'Stopped journal availability is not explicit.' }
    if ($packet.JournalAvailable) {
        if ((Get-Item -LiteralPath (Join-Path $Directory 'journal.jsonl')).Length -gt 8MB) {
            throw 'Recovery journal exceeds the bounded metadata transport.'
        }
        $records = @(Read-CiJournalTransport -Content ([IO.File]::ReadAllBytes((Join-Path $Directory 'journal.jsonl'))))
        $header = $records[0]
        $set = $Declaration.RevisionSet
        if ($header.RunId -cne $Declaration.RunId -or $header.WriterId -cne $Declaration.WriterId -or
            $header.PlanId -cne $set.PlanId -or $header.CriteriaCommit -cne $set.CriteriaCommit -or
            $header.Marker -cne $set.Marker -or $header.Owner -cne $set.Owner -or
            (ConvertTo-Json $header.Identity -Depth 20 -Compress) -cne
            (ConvertTo-Json $Declaration.Identity -Depth 20 -Compress) -or
            (ConvertTo-Json @($header.Repositories) -Compress) -cne
            (ConvertTo-Json @($set.Repositories | Select-Object Id, Branch, Base) -Compress) -or
            (ConvertTo-Json @($header.Slices) -Depth 20 -Compress) -cne
            (ConvertTo-Json @($set.Slices) -Depth 20 -Compress) -or
            (ConvertTo-Json @($header.Verification) -Compress) -cne (ConvertTo-Json @($set.Verification) -Compress)) {
            throw 'Stopped journal declaration changed.'
        }
        $expectedFeedback = if ($Declaration.PSObject.Properties.Name -contains 'Feedback') { $Declaration.Feedback } else { $null }
        $actualFeedback = if ($header.PSObject.Properties.Name -contains 'Feedback') { $header.Feedback } else { $null }
        if ((ConvertTo-Json $expectedFeedback -Depth 20 -Compress) -cne
            (ConvertTo-Json $actualFeedback -Depth 20 -Compress)) { throw 'Stopped feedback authorization changed.' }
        if ($null -ne $packet.Blocker -and -not @($records | Select-Object -Skip 1 | Where-Object {
            (ConvertTo-Json $_ -Depth 20 -Compress) -ceq (ConvertTo-Json $packet.Blocker -Depth 20 -Compress)
        }).Count) { throw 'Stopped blocker is not a bounded event in this run journal.' }
    }
    foreach ($repo in $Declaration.RevisionSet.Repositories) {
        $entry = @($packet.Repositories | Where-Object Repo -CEQ $repo.Id)[0]
        if ($entry.Branch -cne $repo.Branch -or $entry.Base -cne $repo.Base) {
            throw 'Stopped integration branch or original base changed.'
        }
        $refs = @(Test-CiContainerBundle $repo -Path (Join-Path $Directory "$($repo.Id).bundle") `
            -ExpectedCommit $entry.Commit -RunId $Declaration.RunId)
        if ((ConvertTo-Json $refs -Compress) -cne (ConvertTo-Json @($entry.Refs) -Compress)) {
            throw 'Stopped bundle refs differ from its recovery metadata.'
        }
    }
    foreach ($usage in $packet.Usage) {
        if ((Get-FileHash -LiteralPath (Join-Path $Directory $usage.Path) -Algorithm SHA256).Hash.ToLowerInvariant() -cne
            $usage.Sha256) { throw 'Stopped usage bytes changed.' }
    }
    $packet | Add-Member -NotePropertyName Sha256 -NotePropertyValue (
        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant())
    $packet
}

function Apply-CiContainerResume {
    param([Parameter(Mandatory)][object]$Declaration, [Parameter(Mandatory)][object]$Control,
        [Parameter(Mandatory)][object]$Recovery, [string]$ApprovalBundle = '')
    if ($Control.RunId -cne $Declaration.RunId -or $Control.AttemptId -cne $Recovery.AttemptId -or
        $Control.RecoverySha256 -cne $Recovery.Sha256 -or -not $Recovery.JournalAvailable -or $null -eq $Recovery.Blocker -or
        $Control.EventId -cne $Recovery.Blocker.EventId -or $Recovery.ExitCode -notin @(42, 43, 143) -or
        [string]::IsNullOrWhiteSpace($Control.Reason) -or $Control.Reason.Length -gt 240 -or
        $Control.Reason -match '[\r\n`{}<>]' -or @(Find-HighConfidenceSecret $Control.Reason).Count) {
        throw 'Resume needs an explicit bounded operator response to this exact stopped snapshot.'
    }
    if ($Control.FeedDirectory -and ($Control.FeedDirectory -cne "/tmp/ci-resume-feed-$($Recovery.Sha256)" -or
        -not (Test-Path -LiteralPath $Control.FeedDirectory -PathType Container))) {
        throw 'Explicit resume feed is missing or changed.'
    }
    $set = $Declaration.RevisionSet
    foreach ($repo in $set.Repositories) {
        $entry = @($Recovery.Repositories | Where-Object Repo -CEQ $repo.Id)[0]
        if ((Read-CiContainerGit $repo.Root @('rev-parse', "refs/heads/$($repo.Branch)")) -cne $entry.Commit) {
            throw 'Retained source moved after its stopped snapshot.'
        }
    }
    $feedback = if ($Declaration.PSObject.Properties.Name -contains 'Feedback') { $Declaration.Feedback }
    $journalFinalization = $Declaration.PSObject.Properties.Name -contains 'JournalFinalization' -and
        $Declaration.JournalFinalization
    $run = Open-CiContainerRun $set -RunId $Declaration.RunId -WriterId $Declaration.WriterId `
        -Identity $Declaration.Identity -RequestedScope $Declaration.Scope -Resume `
        -HostApprovalCommit $Control.ApprovalCommit -Feedback $feedback -JournalFinalization:$journalFinalization
    $owner = @($set.Repositories | Where-Object Id -CEQ $set.Owner)[0]
    if ($Control.ApprovalCommit) {
        if (-not $ApprovalBundle) { throw 'Operator approval bundle is missing.' }
        Test-CiContainerBundle $owner -Path $ApprovalBundle -ExpectedCommit $Control.ApprovalCommit | Out-Null
        Read-CiContainerGit $owner.Root @('-c', 'core.hooksPath=/dev/null', 'fetch', '--no-tags', $ApprovalBundle,
            "refs/heads/$($owner.Branch):refs/skalary/ci/$($Declaration.RunId)/approval-$($Control.ApprovalCommit)") | Out-Null
    }
    $approval = Get-CiContainerHostApproval $set -Commit $Control.ApprovalCommit
    $plan = Resolve-Plan -Reference $set.PlanId -RepoRoot $owner.Root
    $planPath = Join-Path $plan.Path 'plan.md'
    $text = Get-Content -LiteralPath $planPath -Raw
    $updated = $text
    foreach ($step in $approval.Steps) {
        $pattern = '(?m)^(\s*-\s)\[[ ~]\](\s+' + [regex]::Escape($step) + '\s)'
        $updated = [regex]::Replace($updated, $pattern, '${1}[x]${2}')
    }
    if ($updated -cne $text) {
        if (Read-CiContainerGit $owner.Root @('status', '--porcelain', '--untracked-files=all')) {
            throw 'Resolve existing dirty parent work before applying a host human approval.'
        }
        Set-Content -LiteralPath $planPath -Value $updated -NoNewline -Encoding utf8NoBOM
    }
    $refs = if ($approval.Commit) { @(@{ Kind = 'commit'; Repo = $set.Owner; Value = $approval.Commit }) } else { @() }
    Add-CiJournalEvent $run.Journal -EventId "resume-$($Recovery.Sha256.Substring(0, 16))" -Kind decision `
        -Outcome success -Reason $Control.Reason -Reference $refs | Out-Null
    $paths = @([IO.Path]::GetRelativePath($owner.Root, $run.Journal.Path))
    if ($updated -cne $text) { $paths += [IO.Path]::GetRelativePath($owner.Root, $planPath) }
    Read-CiContainerGit $owner.Root (@('-c', 'core.hooksPath=/dev/null', 'commit', '--only', '-m',
        "Relay explicit operator response for $($Control.EventId)", '--') + $paths) | Out-Null
    $approval
}

function Receive-CiContainerResume {
    param([Parameter(Mandatory)][object]$Declaration, [Parameter(Mandatory)][string]$AttemptId,
        [string]$ControlDirectory = '/tmp/ci-control', [string]$RecoveryDirectory = '/tmp/ci-return')
    $controlPath = Join-Path $ControlDirectory 'resume.json'
    $bundlePath = Join-Path $ControlDirectory 'approval.bundle'
    if (-not (Test-Path -LiteralPath $controlPath -PathType Leaf)) {
        throw 'Retained run needs an explicit operator response, not a blind restart.'
    }
    $control = Get-Content -LiteralPath $controlPath -Raw | ConvertFrom-Json
    $recovery = Read-CiContainerRecovery -Declaration $Declaration -AttemptId $AttemptId `
        -Directory $RecoveryDirectory -ExitCode (
            Get-Content (Join-Path $RecoveryDirectory 'recovery.json') -Raw | ConvertFrom-Json).ExitCode
    $approval = Apply-CiContainerResume $Declaration -Control $control -Recovery $recovery -ApprovalBundle $bundlePath
    Remove-Item -LiteralPath $controlPath
    if (Test-Path -LiteralPath $bundlePath) { Remove-Item -LiteralPath $bundlePath }
    $approval | Add-Member -NotePropertyName Control -NotePropertyValue $control
    $approval
}

function Assert-CiContainerCapabilities {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Capabilities, [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][object]$Identity, [object]$Declaration, [object]$PilotGrant)
    $fields = @('Evidence', 'TokenSha256', 'Identity', 'Copilot', 'Tools', 'Publisher', 'Deploy', 'GitCredentials')
    if ($null -ne $PilotGrant) { $fields += @('RepositoryScope', 'RepositoryWrite') }
    if (@($fields | Where-Object { $_ -cnotin $Capabilities.PSObject.Properties.Name }).Count -or
        @($Capabilities.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
        $Capabilities.Evidence -cnotmatch '^qualification:[A-Za-z0-9._-]+$' -or
        $Capabilities.Copilot -isnot [bool] -or -not $Capabilities.Copilot -or
        $Capabilities.Tools -isnot [bool] -or -not $Capabilities.Tools -or
        (ConvertTo-Json $Capabilities.Identity -Depth 20 -Compress) -cne
        (ConvertTo-Json $Identity -Depth 20 -Compress)) {
        throw 'Container requires observed Copilot-only qualification; publisher, deployment and Git credentials are forbidden.'
    }
    $hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($Token))).ToLowerInvariant()
    if ($Capabilities.TokenSha256 -cne $hash -or $Token -match '[\r\n]' -or -not $Token) {
        throw 'Container credential does not match its effective-capability qualification.'
    }
    if ($null -eq $PilotGrant) {
        if (@('Publisher', 'Deploy', 'GitCredentials' | Where-Object {
            $Capabilities.$_ -isnot [bool] -or $Capabilities.$_
        }).Count) {
            throw 'Container requires observed Copilot-only qualification; publisher, deployment and Git credentials are forbidden.'
        }
        return
    }

    $grantFields = @('Repository', 'Issue', 'Declaration', 'TokenSha256')
    if (@($grantFields | Where-Object { $_ -cnotin $PilotGrant.PSObject.Properties.Name }).Count -or
        @($PilotGrant.PSObject.Properties.Name | Where-Object { $_ -cnotin $grantFields }).Count -or
        $PilotGrant.Repository -cne 'jIRI-san/qz' -or
        ($PilotGrant.Issue -isnot [int] -and $PilotGrant.Issue -isnot [long]) -or $PilotGrant.Issue -ne 3 -or
        $PilotGrant.TokenSha256 -cne $hash -or $null -eq $Declaration -or
        (ConvertTo-Json $PilotGrant.Declaration -Depth 40 -Compress) -cne
        (ConvertTo-Json $Declaration -Depth 40 -Compress)) {
        throw 'QZ pilot grant must bind the exact host declaration and credential for issue 3.'
    }
    $set = $Declaration.RevisionSet
    if ($set.PlanId -cne 'd1ead9' -or @($set.Repositories).Count -ne 1 -or
        $set.Repositories[0].Id -cne $set.Owner -or
        $set.CriteriaCommit -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $set.Marker -cnotmatch '^sha256:[0-9a-f]{64}$' -or
        $set.Repositories[0].Base -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
        $Declaration.RunId -cnotmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,95}$' -or
        $Identity.Runtime -cne 'container' -or $Identity.DockerImageId -cnotmatch '^sha256:[0-9a-f]{64}$' -or
        $Capabilities.Publisher -isnot [bool] -or -not $Capabilities.Publisher -or
        $Capabilities.GitCredentials -isnot [bool] -or -not $Capabilities.GitCredentials -or
        $Capabilities.Deploy -isnot [string] -or $Capabilities.Deploy -cne 'unqualified' -or
        $Capabilities.RepositoryScope -cne 'all-operator-owned-repositories' -or
        $Capabilities.RepositoryWrite -isnot [array] -or
        $Capabilities.RepositoryWrite.Count -ne 3 -or
        @($Capabilities.RepositoryWrite | Where-Object { $_ -isnot [string] }).Count -or
        $Capabilities.RepositoryWrite[0] -cne 'code' -or
        $Capabilities.RepositoryWrite[1] -cne 'pull-requests' -or
        $Capabilities.RepositoryWrite[2] -cne 'workflows') {
        throw 'QZ pilot requires its confirmed single-repository run and truthful repository-write capability declaration.'
    }
    $remote = Read-CiContainerGit $set.Repositories[0].Root @('remote', 'get-url', 'origin')
    if ($remote -cnotin @('https://github.com/jIRI-san/qz', 'https://github.com/jIRI-san/qz.git',
        'git@github.com:jIRI-san/qz.git', 'git@github.com:jIRI-san/qz')) {
        throw 'QZ pilot repository does not match the host-approved target.'
    }
}

function Open-CiContainerRun {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$RunId, [Parameter(Mandatory)][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][string[]]$RequestedScope, [switch]$Resume, [string]$HostApprovalCommit = '',
        [object]$Feedback, [switch]$JournalFinalization)
    if ($Identity.Runtime -cne 'container' -or -not $RequestedScope.Count -or
        @($RequestedScope | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count -or
        @($RequestedScope | Select-Object -Unique).Count -ne $RequestedScope.Count) {
        throw 'Container run requires exact image identity and an ordered review scope.'
    }
    $journal = Open-CiCoordinationJournal -RevisionSet $RevisionSet -RunId $RunId `
        -WriterId $WriterId -Identity $Identity -Feedback $Feedback -Resume:$Resume
    $scopeHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json @($RequestedScope) -Compress)))).ToLowerInvariant()
    Add-CiJournalEvent $journal -EventId run-scope -Kind verification -Outcome started `
        -Reason 'Declared ordered whole-plan review scope.' `
        -Reference @(@{ Kind = 'session'; Value = "scope-$scopeHash" }) | Out-Null
    Add-CiJournalEvent $journal -EventId run-lifecycle -Kind verification -Outcome started `
        -Reason $(if ($JournalFinalization) { 'Reviewed source and journal archival; no legacy learning dependency.' }
            else { 'Legacy source learning and archive lifecycle.' }) | Out-Null
    if ($Resume) {
        $records = @(Read-CiCoordinationJournal $journal)
        if (@($records | Select-Object -Skip 1 | Where-Object {
            $_.Kind -ceq 'review' -or ($_.Kind -ceq 'terminal' -and $_.Outcome -ceq 'success')
        }).Count) {
            throw 'Container lost live terminal authority; do not reconstruct or repeat a review from journal history.'
        }
    }
    [pscustomobject]@{ RevisionSet = $RevisionSet; Journal = $journal; Identity = $Identity
        RunId = $RunId; WriterId = $WriterId; Scope = @($RequestedScope); HostApprovalCommit = $HostApprovalCommit
        JournalFinalization = [bool]$JournalFinalization }
}

function Get-CiContainerHeads {
    param([Parameter(Mandatory)][object]$Run)
    $heads = @{}
    foreach ($repo in $Run.RevisionSet.Repositories) {
        $status = (Read-CiContainerGit $repo.Root @('status', '--porcelain=v2', '--branch',
            '--no-ahead-behind', '--untracked-files=all')).Split("`n")
        $branch = @($status | Where-Object { $_.StartsWith('# branch.head ', [StringComparison]::Ordinal) })
        $head = @($status | Where-Object { $_.StartsWith('# branch.oid ', [StringComparison]::Ordinal) })
        if ($branch.Count -ne 1 -or $branch[0].Substring(14) -cne $repo.Branch -or $head.Count -ne 1 -or
            $head[0] -cnotmatch '^# branch\.oid (?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            @($status | Where-Object { -not $_.StartsWith('# ', [StringComparison]::Ordinal) }).Count) {
            throw 'Container requires clean committed integration roots on their declared branches.'
        }
        $heads[$repo.Id] = $head[0].Substring(13)
    }
    $heads
}

function New-CiContainerReviewBinding {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Run,
        [Parameter(Mandatory)][AllowNull()][object]$ActiveReviewResult,
        [Parameter(Mandatory)][scriptblock]$Verify)
    if ($null -eq $ActiveReviewResult) {
        throw 'Container completion requires one original clean live review of the completed active source and exact scope.'
    }
    $heads = Get-CiContainerHeads $Run
    $owner = @($Run.RevisionSet.Repositories | Where-Object Id -CEQ $Run.RevisionSet.Owner)[0]
    if (-not (Test-DirectReviewResult -Result $ActiveReviewResult -Kind cr `
            -CurrentSource $heads[$owner.Id] -RequestedScope $Run.Scope)) {
        throw 'Container completion requires one original clean live review of the completed active source and exact scope.'
    }
    # The whole-plan review source is the owner head; foreign heads must be explicit in that same live object.
    $revisions = @($Run.RevisionSet.Repositories | ForEach-Object {
        [pscustomobject]@{ Repo = $_.Id; Commit = $heads[$_.Id] }
    })
    if ($ActiveReviewResult.PSObject.Properties.Name -cnotcontains 'Revisions' -or
        (ConvertTo-Json @($ActiveReviewResult.Revisions) -Compress) -cne
        (ConvertTo-Json $revisions -Compress)) {
        throw 'Container review does not bind every exact source revision.'
    }
    $plan = Resolve-Plan -Reference $Run.RevisionSet.PlanId -RepoRoot $owner.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    if ($plan.IsArchived -or @($metadata.Steps | Where-Object Status -NE x).Count) {
        throw 'Container completion requires one original clean live review of the completed active source and exact scope.'
    }
    $verified = Test-CiRevisionSet -RevisionSet $Run.RevisionSet -ExpectedHead $heads -Verify $Verify
    if ($verified.Status -cne 'verified') { throw 'Container source set is missing accepted slices or current evidence.' }
    $existing = @(Read-CiCoordinationJournal $Run.Journal | Select-Object -Skip 1 | Where-Object Kind -EQ review)
    if ($existing.Count) { throw 'Container terminal review was already bound; never repeat it.' }
    Add-CiJournalEvent $Run.Journal -EventId final-review -Kind review -Outcome success `
        -Reason 'One live clean review over the complete source set.' `
        -Reference @(@{ Kind = 'evidence'; Value = 'review:cr' }) | Out-Null
    [pscustomobject]@{ RunId = $Run.RunId; Identity = $Run.Identity; Scope = @($Run.Scope)
        Sources = $revisions; Review = $ActiveReviewResult; Checks = @($Run.RevisionSet.Verification)
        JournalFinalization = $Run.JournalFinalization }
}

function Read-CiContainerTree {
    param([string]$Root, [string]$Commit, [string[]]$Path)
    $tree = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
    $output = Read-CiContainerGit $Root (@('ls-tree', '-r', '-z', $Commit, '--') + $Path)
    foreach ($entry in $output.Split("`0")) {
        if (-not $entry) { continue }
        if ($entry -cnotmatch '(?s)^[0-9]{6} (?<type>blob|commit) (?<hash>[0-9a-f]{40}|[0-9a-f]{64})\t(?<path>.+)$') {
            throw 'Container lifecycle tree has an invalid Git entry.'
        }
        $tree.Add($Matches.path, "$($Matches.type) $($Matches.hash)")
    }
    return ,$tree
}

function Assert-CiContainerLifecycle {
    param([object]$Run, [object]$Binding, [hashtable]$Heads)
    $set = $Run.RevisionSet
    foreach ($repo in $set.Repositories) {
        $source = @($Binding.Sources | Where-Object Repo -CEQ $repo.Id)
        if ($source.Count -ne 1) { throw 'Container result source repository set changed.' }
        $commit = $source[0].Commit
        Read-CiContainerGit $repo.Root @('merge-base', '--is-ancestor', $repo.Base, $commit) | Out-Null
        Read-CiContainerGit $repo.Root @('merge-base', '--is-ancestor', $commit, $Heads[$repo.Id]) | Out-Null
        if ($repo.Id -cne $set.Owner) {
            if ($Heads[$repo.Id] -cne $commit) { throw 'Foreign source changed after container review.' }
            continue
        }
        $plan = Resolve-Plan -Reference $set.PlanId -RepoRoot $repo.Root
        if (-not $plan.IsArchived) { throw 'Container finalization did not commit the archive.' }
        $archive = [IO.Path]::GetRelativePath($repo.Root, $plan.Path).Replace('\', '/')
        $active = $archive.Replace('docs/implementation-plans/archived/', 'docs/implementation-plans/')
        $journalFinalization = $Run.PSObject.Properties.Name -contains 'JournalFinalization' -and $Run.JournalFinalization
        $learning = ''
        if (-not $journalFinalization) {
            $learning = Read-CiContainerGit $repo.Root @('log', '-1', '--format=%H', '--', 'docs/feedback/recent-learning.md')
            if ((Read-CiContainerGit $repo.Root @('rev-parse', "$learning^")) -cne $commit) {
                throw 'Container learning must immediately follow the reviewed source.'
            }
            $text = Read-CiContainerGit $repo.Root @('show', "${learning}:docs/feedback/recent-learning.md")
            if (-not $text.Contains("Source commit: ``$commit``") -or
                -not $text.Contains("Source plan: ``$($plan.Id) $($plan.Slug)``")) {
                throw 'Container learning source changed.'
            }
        }
        $archiveCommit = Read-CiContainerGit $repo.Root @('log', '--no-renames', '--diff-filter=A',
            '-1', '--format=%H', '--', "$archive/plan.md")
        if (-not $archiveCommit -or $archiveCommit -ceq $learning) {
            throw 'Container learning and archive must be separate ordered commits.'
        }
        Read-CiContainerGit $repo.Root @('merge-base', '--is-ancestor',
            $(if ($journalFinalization) { $commit } else { $learning }), $archiveCommit) | Out-Null
        $changes = (Read-CiContainerGit $repo.Root @('log', '--format=', '--name-only', '--no-renames',
            "$commit..$($Heads[$repo.Id])")).Split("`n")
        foreach ($path in $changes) {
            if (-not $path -or (-not $journalFinalization -and $path -ceq 'docs/feedback/recent-learning.md') -or
                $path.StartsWith("$active/", [StringComparison]::Ordinal) -or
                $path.StartsWith("$archive/", [StringComparison]::Ordinal)) { continue }
            throw "Container lifecycle changed reviewed source '$path'."
        }
        # Only journal/usage metadata may change while moving the plan; all other assets remain byte-identical.
        $originalTree = Read-CiContainerTree $repo.Root $commit @($active)
        $finalTree = Read-CiContainerTree $repo.Root $Heads[$repo.Id] @($active, $archive)
        $protectedFiles = @($originalTree.Keys | Where-Object {
            $_ -cne "$active/assets/ai-credits.json" -and $_ -cne "$active/assets/coordination-$($Run.RunId).jsonl"
        })
        foreach ($file in $protectedFiles) {
            if ($originalTree[$file] -cnotmatch '^blob ') { throw "Container reviewed plan asset '$file' is not a blob." }
            $destination = $archive + $file.Substring($active.Length)
            if (-not $finalTree.ContainsKey($destination) -or $originalTree[$file] -cne $finalTree[$destination]) {
                throw "Container archive changed reviewed plan asset '$file'."
            }
        }
        $lifecycleCommits = (Read-CiContainerGit $repo.Root @('rev-list', "$commit..$($Heads[$repo.Id])")).Split("`n")
        foreach ($later in $lifecycleCommits) {
            $tree = if ($later -ceq $Heads[$repo.Id]) { $finalTree } else {
                Read-CiContainerTree $repo.Root $later @($active, $archive)
            }
            foreach ($file in $protectedFiles) {
                $destination = $archive + $file.Substring($active.Length)
                $entries = @($file, $destination | Where-Object { $tree.ContainsKey($_) })
                if ($entries.Count -ne 1 -or $tree[$entries[0]] -cne $originalTree[$file]) {
                    throw "Container lifecycle changed reviewed plan asset '$file', even if later restored."
                }
            }
            foreach ($file in $tree.Keys) {
                $original = if ($file.StartsWith("$archive/", [StringComparison]::Ordinal)) {
                    $active + $file.Substring($archive.Length)
                } else { $file }
                if (-not $originalTree.ContainsKey($original) -and $original -cne "$active/assets/ai-credits.json" -and
                    $original -cne "$active/assets/coordination-$($Run.RunId).jsonl") {
                    throw 'Container lifecycle added an unrelated post-review asset.'
                }
            }
        }
        if (@($finalTree.Keys | Where-Object { $_.StartsWith("$active/", [StringComparison]::Ordinal) }).Count) {
            throw 'Container archive retained an active duplicate plan.'
        }
    }
}

function Assert-CiArchivedPlanSource {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$RepoRoot, [Parameter(Mandatory)][string]$PlanReference,
        [Parameter(Mandatory)][string]$RunId, [Parameter(Mandatory)][string]$SourceCommit,
        [Parameter(Mandatory)][string]$ResultCommit)
    $run = [pscustomobject]@{ RunId = $RunId; JournalFinalization = $true
        RevisionSet = [pscustomobject]@{ Owner = 'owner'; PlanId = $PlanReference
            Repositories = @([pscustomobject]@{ Id = 'owner'; Root = $RepoRoot; Base = $SourceCommit }) } }
    Assert-CiContainerLifecycle $run ([pscustomobject]@{
        Sources = @([pscustomobject]@{ Repo = 'owner'; Commit = $SourceCommit })
    }) @{ owner = $ResultCommit }
}

function Assert-CiContainerSource {
    param([object]$Set, [object[]]$Sources, [object[]]$ReturnedRepositories, [string[]]$ApprovedHumanStep = @())
    foreach ($repo in $Set.Repositories) {
        $returned = @($ReturnedRepositories | Where-Object Id -CEQ $repo.Id)[0]
        $source = @($Sources | Where-Object Repo -CEQ $repo.Id)[0].Commit
        $allowed = @($Set.Slices | Where-Object Repo -CEQ $repo.Id | ForEach-Object WritePath |
            ForEach-Object { $_.Replace('\', '/').TrimEnd('/') })
        $planPath = ''
        if ($repo.Id -ceq $Set.Owner) {
            $beforePlan = Resolve-Plan -Reference $Set.PlanId -RepoRoot $repo.Root
            $planPath = [IO.Path]::GetRelativePath($repo.Root, (Join-Path $beforePlan.Path 'plan.md')).Replace('\', '/')
            $old = Get-PlanMetadata -Path (Join-Path $beforePlan.Path 'plan.md') -RepoRoot $repo.Root `
                -PlanContent (Read-CiContainerGit $repo.Root @('show', "$($repo.Base):$planPath"))
            $sourceText = Read-CiContainerGit $returned.Root @('show', "${source}:$planPath")
            $new = Get-PlanMetadata -Path (Join-Path $beforePlan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent $sourceText
            $normalize = { param($text) ($text -replace '\r\n', "`n" -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]').Trim() }
            if ((& $normalize $old.Content) -cne (& $normalize $new.Content) -or
                $old.Steps.Count -ne $new.Steps.Count) { throw 'Container source changed immutable plan content.' }
            for ($i = 0; $i -lt $old.Steps.Count; $i++) {
                if ($new.Steps[$i].Status -cne 'x' -or
                    ($old.Steps[$i].Role -ceq 'human' -and $old.Steps[$i].Status -cne 'x' -and
                        $old.Steps[$i].Id -cnotin $ApprovedHumanStep)) {
                    throw 'Container source is incomplete or granted an unauthorized human approval.'
                }
            }
        }
        $changed = (Read-CiContainerGit $returned.Root @('diff', '--name-only', '--no-renames', $repo.Base, $source)).Split("`n")
        foreach ($path in $changed) {
            if (-not $path -or $path -ceq $planPath) { continue }
            if ($planPath -and $path -ceq ((Split-Path $planPath -Parent).Replace('\', '/') +
                "/assets/coordination-$($Set.RunId).jsonl")) { continue }
            if (-not @($allowed | Where-Object {
                $path -ceq $_ -or $path.StartsWith("$_/", [StringComparison]::Ordinal)
            }).Count) { throw "Container source '$path' is outside declared write scope." }
        }
    }
}

function Assert-CiContainerTerminal {
    param([object]$Run, [object[]]$Sources)
    $journal = Open-CiCoordinationJournal -RevisionSet $Run.RevisionSet -RunId $Run.RunId `
        -WriterId $Run.WriterId -Identity $Run.Identity `
        -Feedback $(if ($Run.Journal.PSObject.Properties.Name -contains 'Header' -and
            $Run.Journal.Header.PSObject.Properties.Name -contains 'Feedback') { $Run.Journal.Header.Feedback } else { $null }) -Resume
    $terminal = @(Read-CiCoordinationJournal $journal | Select-Object -Skip 1 |
        Where-Object { $_.Kind -ceq 'terminal' -and $_.Outcome -ceq 'success' })
    if ($terminal.Count -ne 1) { throw 'Container result is missing one committed terminal-success journal event.' }
    foreach ($source in $Sources) {
        if (-not @($terminal[0].References | Where-Object {
            $_.Kind -ceq 'commit' -and $_.Repo -ceq $source.Repo -and
            $_.Value -ceq $source.Commit -and $_.Available
        }).Count) { throw 'Container terminal journal is missing an exact reviewed source reference.' }
    }
}

function Complete-CiContainerRun {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Run, [Parameter(Mandatory)][object]$Binding,
        [Parameter(Mandatory)][string]$AttemptId,
        [Parameter(Mandatory)][scriptblock]$Verify,
        [switch]$ValidateOnly)
    if ($Binding.RunId -cne $Run.RunId -or
        $Binding.JournalFinalization -cne $Run.JournalFinalization -or
        (ConvertTo-Json $Binding.Identity -Compress) -cne (ConvertTo-Json $Run.Identity -Compress) -or
        (ConvertTo-Json @($Binding.Scope) -Compress) -cne (ConvertTo-Json @($Run.Scope) -Compress)) {
        throw 'Container live review run/identity/scope changed.'
    }
    $ownerSource = @($Binding.Sources | Where-Object Repo -CEQ $Run.RevisionSet.Owner)[0].Commit
    if (-not (Test-DirectReviewResult $Binding.Review -Kind cr -CurrentSource $ownerSource -RequestedScope $Run.Scope)) {
        throw 'Container lost its live clean review.'
    }
    if (-not $ValidateOnly) { Assert-CiContainerTerminal $Run $Binding.Sources }
    $heads = Get-CiContainerHeads $Run
    Assert-CiContainerLifecycle $Run $Binding $heads
    $verified = Test-CiRevisionSet $Run.RevisionSet -ExpectedHead $heads -Verify $Verify
    if ($verified.Status -cne 'verified') { throw 'Container final evidence is incomplete.' }
    if ($ValidateOnly) { return [pscustomobject]@{ Status = 'validated'; Sources = $Binding.Sources } }
    [pscustomobject][ordered]@{
        Schema = 'skalary/ci-container-result@1'; RunId = $Run.RunId; AttemptId = $AttemptId
        PlanId = $Run.RevisionSet.PlanId; CriteriaCommit = $Run.RevisionSet.CriteriaCommit
        Identity = $Run.Identity; Scope = @($Run.Scope); Sources = @($Binding.Sources)
        Results = @($verified.Revisions | Select-Object Repo, Commit)
        Review = $Binding.Review; Checks = @($Binding.Checks); Verdict = 'complete'
        HostApprovalCommit = $Run.HostApprovalCommit
        JournalFinalization = $Run.JournalFinalization
    }
}

function Test-CiContainerResult {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Declaration,
        [Parameter(Mandatory)][AllowNull()][object]$Result,
        [Parameter(Mandatory)][string]$AttemptId,
        [Parameter(Mandatory)][hashtable]$ReturnedRoot,
        [Parameter(Mandatory)][int]$ExitCode, [string]$HostApprovalCommit = '', [hashtable]$HostAutoCrlf)
    if ($ExitCode -ne 0) {
        return [pscustomobject]@{ Status = switch ($ExitCode) { 42 { 'needs-human' } 43 { 'offline-rebundle' } 143 { 'interrupted' } default { 'failed' } }
            ExitCode = $ExitCode; Accepted = $false }
    }
    $set = $Declaration.RevisionSet
    $approval = Get-CiContainerHostApproval $set -Commit $HostApprovalCommit
    if ($null -eq $Result -or $Result.Schema -cne 'skalary/ci-container-result@1' -or
        $Result.Verdict -cne 'complete' -or $Result.AttemptId -cne $AttemptId -or
        $Result.RunId -cne $Declaration.RunId -or $Result.PlanId -cne $set.PlanId -or
        $Result.CriteriaCommit -cne $set.CriteriaCommit -or
        (ConvertTo-Json $Result.Identity -Depth 20 -Compress) -cne
        (ConvertTo-Json $Declaration.Identity -Depth 20 -Compress) -or
        (ConvertTo-Json @($Result.Scope) -Compress) -cne (ConvertTo-Json @($Declaration.Scope) -Compress) -or
        (ConvertTo-Json @($Result.Checks) -Compress) -cne (ConvertTo-Json @($set.Verification) -Compress) -or
        $ReturnedRoot.Count -ne $set.Repositories.Count -or
        @($ReturnedRoot.Keys | Where-Object { $_ -cnotin $set.Repositories.Id }).Count -or
        $Result.Sources.Count -ne $set.Repositories.Count -or $Result.Results.Count -ne $set.Repositories.Count -or
        (@($Result.Sources.Repo) -join ',') -cne (@($set.Repositories.Id) -join ',') -or
        (@($Result.Results.Repo) -join ',') -cne (@($set.Repositories.Id) -join ',')) {
        throw 'Container result is missing or has stale run/source/scope/runtime authority.'
    }
    if (($HostApprovalCommit -and $Result.PSObject.Properties.Name -cnotcontains 'HostApprovalCommit') -or
        ($Result.PSObject.Properties.Name -ccontains 'HostApprovalCommit' -and
            $Result.HostApprovalCommit -cne $HostApprovalCommit)) { throw 'Container human approval authority changed.' }
    $source = @($Result.Sources | Where-Object Repo -CEQ $set.Owner)[0].Commit
    if (-not (Test-DirectReviewResult $Result.Review -Kind cr -CurrentSource $source -RequestedScope $Declaration.Scope) -or
        (ConvertTo-Json @($Result.Review.Revisions) -Compress) -cne (ConvertTo-Json @($Result.Sources) -Compress)) {
        throw 'Container result has no original clean source-set review.'
    }
    $repos = foreach ($repo in $set.Repositories) {
        $expectedHost = if ($repo.Id -ceq $set.Owner -and $HostApprovalCommit) { $HostApprovalCommit } else { $repo.Base }
        $statusArgs = @('status', '--porcelain', '--untracked-files=all')
        if ($null -ne $HostAutoCrlf) {
            $policy = $HostAutoCrlf[$repo.Id]
            if ($policy -isnot [string] -or $policy -cnotin @('true', 'false', 'input')) {
                throw 'Missing or invalid admitted host checkout line-ending policy.'
            }
            $statusArgs = @('-c', "core.autocrlf=$policy") + $statusArgs
        }
        if ((Read-CiContainerGit $repo.Root @('rev-parse', 'HEAD')) -cne $expectedHost -or
            (Read-CiContainerGit $repo.Root $statusArgs)) {
            throw 'Container host base moved or became dirty.'
        }
        $root = (Resolve-Path -LiteralPath $ReturnedRoot[$repo.Id]).Path
        if ($root -eq (Resolve-Path -LiteralPath $repo.Root).Path) { throw 'Container return must be a distinct checkout.' }
        [pscustomobject]@{ Id = $repo.Id; Root = $root; Base = $repo.Base; Branch = $repo.Branch }
    }
    $run = [pscustomobject]@{ RevisionSet = [pscustomobject]@{ Repositories = @($repos); Owner = $set.Owner
        PlanId = $set.PlanId; CriteriaCommit = $set.CriteriaCommit; Marker = $set.Marker
        Slices = $set.Slices; Verification = $set.Verification }
        RunId = $Declaration.RunId; WriterId = $Declaration.WriterId; Identity = $Declaration.Identity
        JournalFinalization = ($Declaration.PSObject.Properties.Name -contains 'JournalFinalization' -and $Declaration.JournalFinalization)
        Journal = [pscustomobject]@{ Header = $Declaration } }
    $returnedLifecycle = $Result.PSObject.Properties.Name -contains 'JournalFinalization' -and $Result.JournalFinalization
    if ($returnedLifecycle -cne $run.JournalFinalization) { throw 'Container journal finalization authority changed.' }
    $heads = Get-CiContainerHeads $run
    foreach ($entry in $Result.Results) {
        if ($heads[$entry.Repo] -cne $entry.Commit) { throw 'Returned container HEAD changed.' }
    }
    Assert-CiContainerLifecycle $run ([pscustomobject]@{ Sources = $Result.Sources }) $heads
    Assert-CiContainerTerminal $run $Result.Sources
    $sourceSet = [pscustomobject]@{ Repositories = $set.Repositories; Slices = $set.Slices
        Owner = $set.Owner; PlanId = $set.PlanId; RunId = $Declaration.RunId }
    Assert-CiContainerSource $sourceSet $Result.Sources @($repos) -ApprovedHumanStep $approval.Steps
    [pscustomobject]@{ Status = 'complete'; ExitCode = 0; Accepted = $true; Results = $Result.Results; Sources = $Result.Sources }
}

Export-ModuleMember -Function Assert-CiContainerCapabilities, Open-CiContainerRun, Get-CiContainerHeads,
    New-CiContainerReviewBinding, Complete-CiContainerRun, Test-CiContainerResult,
    New-CiContainerBundle, Test-CiContainerBundle, Get-CiContainerHostApproval,
    Write-CiContainerRecovery, Read-CiContainerRecovery, Apply-CiContainerResume, Receive-CiContainerResume,
    Assert-CiArchivedPlanSource
