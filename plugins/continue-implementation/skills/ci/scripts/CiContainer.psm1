#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'CiCoordination.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'CoordinationJournal.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'DirectWorkflow.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'PlanState.psm1') -DisableNameChecking

function Read-CiContainerGit {
    param([string]$Root, [string[]]$Argument)
    $output = @(& git -C $Root @Argument 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Container Git verification failed: $($output -join ' ')" }
    ($output -join "`n").Trim()
}

function Assert-CiContainerCapabilities {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Capabilities, [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][object]$Identity)
    $fields = @('Evidence', 'TokenSha256', 'Identity', 'Copilot', 'Tools', 'Publisher', 'Deploy', 'GitCredentials')
    if (@($fields | Where-Object { $_ -cnotin $Capabilities.PSObject.Properties.Name }).Count -or
        @($Capabilities.PSObject.Properties.Name | Where-Object { $_ -cnotin $fields }).Count -or
        $Capabilities.Evidence -cnotmatch '^qualification:[A-Za-z0-9._-]+$' -or
        $Capabilities.Copilot -isnot [bool] -or -not $Capabilities.Copilot -or
        $Capabilities.Tools -isnot [bool] -or -not $Capabilities.Tools -or
        @('Publisher', 'Deploy', 'GitCredentials' | Where-Object {
            $Capabilities.$_ -isnot [bool] -or $Capabilities.$_
        }).Count -or
        (ConvertTo-Json $Capabilities.Identity -Depth 20 -Compress) -cne
        (ConvertTo-Json $Identity -Depth 20 -Compress)) {
        throw 'Container requires observed Copilot-only qualification; publisher, deployment and Git credentials are forbidden.'
    }
    $hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes($Token))).ToLowerInvariant()
    if ($Capabilities.TokenSha256 -cne $hash -or $Token -match '[\r\n]' -or -not $Token) {
        throw 'Container credential does not match its effective-capability qualification.'
    }
}

function Open-CiContainerRun {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$RevisionSet,
        [Parameter(Mandatory)][string]$RunId, [Parameter(Mandatory)][string]$WriterId,
        [Parameter(Mandatory)][object]$Identity,
        [Parameter(Mandatory)][string[]]$RequestedScope, [switch]$Resume)
    if ($Identity.Runtime -cne 'container' -or -not $RequestedScope.Count -or
        @($RequestedScope | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count -or
        @($RequestedScope | Select-Object -Unique).Count -ne $RequestedScope.Count) {
        throw 'Container run requires exact image identity and an ordered review scope.'
    }
    $journal = Open-CiCoordinationJournal -RevisionSet $RevisionSet -RunId $RunId `
        -WriterId $WriterId -Identity $Identity -Resume:$Resume
    $scopeHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json @($RequestedScope) -Compress)))).ToLowerInvariant()
    Add-CiJournalEvent $journal -EventId run-scope -Kind verification -Outcome started `
        -Reason 'Declared ordered whole-plan review scope.' `
        -Reference @(@{ Kind = 'session'; Value = "scope-$scopeHash" }) | Out-Null
    if ($Resume) {
        $records = @(Read-CiCoordinationJournal $journal)
        if (@($records | Select-Object -Skip 1 | Where-Object {
            $_.Kind -ceq 'review' -or ($_.Kind -ceq 'terminal' -and $_.Outcome -ceq 'success')
        }).Count) {
            throw 'Container lost live terminal authority; do not reconstruct or repeat a review from journal history.'
        }
    }
    [pscustomobject]@{ RevisionSet = $RevisionSet; Journal = $journal; Identity = $Identity
        RunId = $RunId; WriterId = $WriterId; Scope = @($RequestedScope) }
}

function Get-CiContainerHeads {
    param([Parameter(Mandatory)][object]$Run)
    $heads = @{}
    foreach ($repo in $Run.RevisionSet.Repositories) {
        if ((Read-CiContainerGit $repo.Root @('symbolic-ref', '--short', 'HEAD')) -cne $repo.Branch -or
            (Read-CiContainerGit $repo.Root @('status', '--porcelain', '--untracked-files=all'))) {
            throw 'Container requires clean committed integration roots on their declared branches.'
        }
        $heads[$repo.Id] = Read-CiContainerGit $repo.Root @('rev-parse', 'HEAD')
    }
    $heads
}

function New-CiContainerReviewBinding {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Run,
        [Parameter(Mandatory)][AllowNull()][object]$ActiveReviewResult,
        [Parameter(Mandatory)][scriptblock]$Verify)
    $heads = Get-CiContainerHeads $Run
    $owner = @($Run.RevisionSet.Repositories | Where-Object Id -CEQ $Run.RevisionSet.Owner)[0]
    $plan = Resolve-Plan -Reference $Run.RevisionSet.PlanId -RepoRoot $owner.Root
    $metadata = Get-PlanMetadata -Path (Join-Path $plan.Path 'plan.md') -RepoRoot $owner.Root
    if ($plan.IsArchived -or @($metadata.Steps | Where-Object Status -NE x).Count -or
        $null -eq $ActiveReviewResult -or
        -not (Test-DirectReviewResult -Result $ActiveReviewResult -Kind cr `
            -CurrentSource $heads[$owner.Id] -RequestedScope $Run.Scope)) {
        throw 'Container completion requires one original clean live review of the completed active source and exact scope.'
    }
    $verified = Test-CiRevisionSet -RevisionSet $Run.RevisionSet -ExpectedHead $heads -Verify $Verify
    if ($verified.Status -cne 'verified') { throw 'Container source set is missing accepted slices or current evidence.' }
    # The whole-plan review source is the owner head; foreign heads must be explicit in that same live object.
    $revisions = @($verified.Revisions | Select-Object Repo, Commit)
    if ($ActiveReviewResult.PSObject.Properties.Name -cnotcontains 'Revisions' -or
        (ConvertTo-Json @($ActiveReviewResult.Revisions) -Compress) -cne
        (ConvertTo-Json $revisions -Compress)) {
        throw 'Container review does not bind every exact source revision.'
    }
    $existing = @(Read-CiCoordinationJournal $Run.Journal | Select-Object -Skip 1 | Where-Object Kind -EQ review)
    if ($existing.Count) { throw 'Container terminal review was already bound; never repeat it.' }
    Add-CiJournalEvent $Run.Journal -EventId final-review -Kind review -Outcome success `
        -Reason 'One live clean review over the complete source set.' `
        -Reference @(@{ Kind = 'evidence'; Value = 'review:cr' }) | Out-Null
    [pscustomobject]@{ RunId = $Run.RunId; Identity = $Run.Identity; Scope = @($Run.Scope)
        Sources = $revisions; Review = $ActiveReviewResult; Checks = @($Run.RevisionSet.Verification) }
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
        $learning = Read-CiContainerGit $repo.Root @('log', '-1', '--format=%H', '--', 'docs/feedback/recent-learning.md')
        if ((Read-CiContainerGit $repo.Root @('rev-parse', "$learning^")) -cne $commit) {
            throw 'Container learning must immediately follow the reviewed source.'
        }
        $text = Read-CiContainerGit $repo.Root @('show', "${learning}:docs/feedback/recent-learning.md")
        if (-not $text.Contains("Source commit: ``$commit``") -or
            -not $text.Contains("Source plan: ``$($plan.Id) $($plan.Slug)``")) {
            throw 'Container learning source changed.'
        }
        $archiveCommit = Read-CiContainerGit $repo.Root @('log', '--no-renames', '--diff-filter=A',
            '-1', '--format=%H', '--', "$archive/plan.md")
        if (-not $archiveCommit -or $archiveCommit -ceq $learning) {
            throw 'Container learning and archive must be separate ordered commits.'
        }
        Read-CiContainerGit $repo.Root @('merge-base', '--is-ancestor', $learning, $archiveCommit) | Out-Null
        $changes = (Read-CiContainerGit $repo.Root @('log', '--format=', '--name-only', '--no-renames',
            "$commit..$($Heads[$repo.Id])")).Split("`n")
        foreach ($path in $changes) {
            if (-not $path -or $path -ceq 'docs/feedback/recent-learning.md' -or
                $path.StartsWith("$active/", [StringComparison]::Ordinal) -or
                $path.StartsWith("$archive/", [StringComparison]::Ordinal)) { continue }
            throw "Container lifecycle changed reviewed source '$path'."
        }
        # Only journal/usage metadata may change while moving the plan; all other assets remain byte-identical.
        $files = (Read-CiContainerGit $repo.Root @('ls-tree', '-r', '--name-only', $commit, '--', $active)).Split("`n")
        $originalBlobs = @{}
        foreach ($file in $files) {
            if (-not $file -or $file -ceq "$active/assets/ai-credits.json" -or
                $file -ceq "$active/assets/coordination-$($Run.RunId).jsonl") { continue }
            $destination = $archive + $file.Substring($active.Length)
            $originalBlobs[$file] = Read-CiContainerGit $repo.Root @('rev-parse', "${commit}:$file")
            if ($originalBlobs[$file] -cne
                (Read-CiContainerGit $repo.Root @('rev-parse', "$($Heads[$repo.Id]):$destination"))) {
                throw "Container archive changed reviewed plan asset '$file'."
            }
        }
        $lifecycleCommits = (Read-CiContainerGit $repo.Root @('rev-list', "$commit..$($Heads[$repo.Id])")).Split("`n")
        foreach ($later in $lifecycleCommits) {
            $tree = (Read-CiContainerGit $repo.Root @('ls-tree', '-r', $later, '--', $active, $archive)).Split("`n")
            foreach ($file in $files) {
                if (-not $file -or $file -ceq "$active/assets/ai-credits.json" -or
                    $file -ceq "$active/assets/coordination-$($Run.RunId).jsonl") { continue }
                $destination = $archive + $file.Substring($active.Length)
                $entries = @($tree | Where-Object {
                    $_.EndsWith("`t$file", [StringComparison]::Ordinal) -or
                    $_.EndsWith("`t$destination", [StringComparison]::Ordinal)
                })
                $original = $originalBlobs[$file]
                if ($entries.Count -ne 1 -or $entries[0] -cnotmatch (" blob " + $original + "`t")) {
                    throw "Container lifecycle changed reviewed plan asset '$file', even if later restored."
                }
            }
        }

        $after = (Read-CiContainerGit $repo.Root @('ls-tree', '-r', '--name-only', $Heads[$repo.Id], '--', $archive)).Split("`n")
        foreach ($file in $after) {
            $original = $active + $file.Substring($archive.Length)
            if ($original -cnotin $files -and $original -cne "$active/assets/ai-credits.json" -and
                $original -cne "$active/assets/coordination-$($Run.RunId).jsonl") {
                throw 'Container archive added an unrelated post-review asset.'
            }
        }
        if (Read-CiContainerGit $repo.Root @('ls-tree', '-r', '--name-only', $Heads[$repo.Id], '--', $active)) {
            throw 'Container archive retained an active duplicate plan.'
        }
    }
}

function Assert-CiContainerSource {
    param([object]$Set, [object[]]$Sources, [object[]]$ReturnedRepositories)
    foreach ($repo in $Set.Repositories) {
        $returned = @($ReturnedRepositories | Where-Object Id -CEQ $repo.Id)[0]
        $source = @($Sources | Where-Object Repo -CEQ $repo.Id)[0].Commit
        $allowed = @($Set.Slices | Where-Object Repo -CEQ $repo.Id | ForEach-Object WritePath |
            ForEach-Object { $_.Replace('\', '/').TrimEnd('/') })
        $planPath = ''
        if ($repo.Id -ceq $Set.Owner) {
            $beforePlan = Resolve-Plan -Reference $Set.PlanId -RepoRoot $repo.Root
            $planPath = [IO.Path]::GetRelativePath($repo.Root, (Join-Path $beforePlan.Path 'plan.md')).Replace('\', '/')
            $old = Get-PlanMetadata -Path (Join-Path $beforePlan.Path 'plan.md') -RepoRoot $repo.Root
            $sourceText = Read-CiContainerGit $returned.Root @('show', "${source}:$planPath")
            $new = Get-PlanMetadata -Path (Join-Path $beforePlan.Path 'plan.md') -RepoRoot $repo.Root -PlanContent $sourceText
            $normalize = { param($text) ($text -replace '\r\n', "`n" -replace '(?m)^(\s*-\s)\[[ x~]\]', '$1[ ]').Trim() }
            if ((& $normalize $old.Content) -cne (& $normalize $new.Content) -or
                $old.Steps.Count -ne $new.Steps.Count) { throw 'Container source changed immutable plan content.' }
            for ($i = 0; $i -lt $old.Steps.Count; $i++) {
                if ($new.Steps[$i].Status -cne 'x' -or
                    ($old.Steps[$i].Role -ceq 'human' -and $new.Steps[$i].Status -cne $old.Steps[$i].Status)) {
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
        -WriterId $Run.WriterId -Identity $Run.Identity -Resume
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
        (ConvertTo-Json $Binding.Identity -Compress) -cne (ConvertTo-Json $Run.Identity -Compress) -or
        (ConvertTo-Json @($Binding.Scope) -Compress) -cne (ConvertTo-Json @($Run.Scope) -Compress)) {
        throw 'Container live review run/identity/scope changed.'
    }
    $ownerSource = @($Binding.Sources | Where-Object Repo -CEQ $Run.RevisionSet.Owner)[0].Commit
    if (-not (Test-DirectReviewResult $Binding.Review -Kind cr -CurrentSource $ownerSource -RequestedScope $Run.Scope)) {
        throw 'Container lost its live clean review.'
    }
    $heads = Get-CiContainerHeads $Run
    Assert-CiContainerLifecycle $Run $Binding $heads
    $verified = Test-CiRevisionSet $Run.RevisionSet -ExpectedHead $heads -Verify $Verify
    if ($verified.Status -cne 'verified') { throw 'Container final evidence is incomplete.' }
    if ($ValidateOnly) { return [pscustomobject]@{ Status = 'validated'; Sources = $Binding.Sources } }
    Assert-CiContainerTerminal $Run $Binding.Sources
    [pscustomobject][ordered]@{
        Schema = 'skalary/ci-container-result@1'; RunId = $Run.RunId; AttemptId = $AttemptId
        PlanId = $Run.RevisionSet.PlanId; CriteriaCommit = $Run.RevisionSet.CriteriaCommit
        Identity = $Run.Identity; Scope = @($Run.Scope); Sources = @($Binding.Sources)
        Results = @($verified.Revisions | Select-Object Repo, Commit)
        Review = $Binding.Review; Checks = @($Binding.Checks); Verdict = 'complete'
    }
}

function Test-CiContainerResult {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Declaration,
        [Parameter(Mandatory)][AllowNull()][object]$Result,
        [Parameter(Mandatory)][string]$AttemptId,
        [Parameter(Mandatory)][hashtable]$ReturnedRoot,
        [Parameter(Mandatory)][int]$ExitCode)
    if ($ExitCode -ne 0) {
        return [pscustomobject]@{ Status = switch ($ExitCode) { 42 { 'needs-human' } 43 { 'offline-rebundle' } 143 { 'interrupted' } default { 'failed' } }
            ExitCode = $ExitCode; Accepted = $false }
    }
    $set = $Declaration.RevisionSet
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
    $source = @($Result.Sources | Where-Object Repo -CEQ $set.Owner)[0].Commit
    if (-not (Test-DirectReviewResult $Result.Review -Kind cr -CurrentSource $source -RequestedScope $Declaration.Scope) -or
        (ConvertTo-Json @($Result.Review.Revisions) -Compress) -cne (ConvertTo-Json @($Result.Sources) -Compress)) {
        throw 'Container result has no original clean source-set review.'
    }
    $repos = foreach ($repo in $set.Repositories) {
        if ((Read-CiContainerGit $repo.Root @('rev-parse', 'HEAD')) -cne $repo.Base -or
            (Read-CiContainerGit $repo.Root @('status', '--porcelain', '--untracked-files=all'))) {
            throw 'Container host base moved or became dirty.'
        }
        $root = (Resolve-Path -LiteralPath $ReturnedRoot[$repo.Id]).Path
        if ($root -eq (Resolve-Path -LiteralPath $repo.Root).Path) { throw 'Container return must be a distinct checkout.' }
        [pscustomobject]@{ Id = $repo.Id; Root = $root; Base = $repo.Base; Branch = $repo.Branch }
    }
    $run = [pscustomobject]@{ RevisionSet = [pscustomobject]@{ Repositories = @($repos); Owner = $set.Owner
        PlanId = $set.PlanId; CriteriaCommit = $set.CriteriaCommit; Marker = $set.Marker
        Slices = $set.Slices; Verification = $set.Verification }
        RunId = $Declaration.RunId; WriterId = $Declaration.WriterId; Identity = $Declaration.Identity }
    $heads = Get-CiContainerHeads $run
    foreach ($entry in $Result.Results) {
        if ($heads[$entry.Repo] -cne $entry.Commit) { throw 'Returned container HEAD changed.' }
    }
    Assert-CiContainerLifecycle $run ([pscustomobject]@{ Sources = $Result.Sources }) $heads
    Assert-CiContainerTerminal $run $Result.Sources
    $sourceSet = [pscustomobject]@{ Repositories = $set.Repositories; Slices = $set.Slices
        Owner = $set.Owner; PlanId = $set.PlanId; RunId = $Declaration.RunId }
    Assert-CiContainerSource $sourceSet $Result.Sources @($repos)
    [pscustomobject]@{ Status = 'complete'; ExitCode = 0; Accepted = $true; Results = $Result.Results; Sources = $Result.Sources }
}

Export-ModuleMember -Function Assert-CiContainerCapabilities, Open-CiContainerRun, Get-CiContainerHeads,
    New-CiContainerReviewBinding, Complete-CiContainerRun, Test-CiContainerResult
