#requires -Version 7.0
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-ReviewPrCommand {
    param([string]$FilePath, [string[]]$Argument)
    $output = @(& $FilePath @Argument 2>&1 | ForEach-Object { [string]$_ })
    [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = $output -join "`n" }
}

function Invoke-ReviewPrGit {
    param([string]$RepoRoot, [string[]]$Argument, [switch]$AllowFailure)
    $hooks = if ($IsWindows) { 'NUL' } else { '/dev/null' }
    $result = Invoke-ReviewPrCommand -FilePath git -Argument (@(
        '-C', $RepoRoot, '-c', "core.hooksPath=$hooks", '-c', 'core.fsmonitor=false',
        '-c', 'submodule.recurse=false'
    ) + $Argument)
    if ($result.ExitCode -ne 0 -and -not $AllowFailure) {
        throw "Review PR Git failed ($($Argument[0])): $($result.Output)"
    }
    return $result
}

function Get-ReviewPrGitHubRepository {
    param([string]$Url)
    if ($Url -match '^https://github\.com/(?<repo>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+?)(?:\.git)?/?$' -or
        $Url -match '^(?:git@github\.com:|ssh://git@github\.com/)(?<repo>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+?)(?:\.git)?$') {
        return $Matches.repo
    }
    throw "Review PR requires a verifiable GitHub repository URL: $Url"
}

function Get-ReviewPrGitHubMetadata {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$PullRequest)
    if ($PullRequest -cnotmatch '^https://github\.com/(?<repo>[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)/pull/(?<number>[1-9][0-9]*)$') {
        throw 'Select one explicit GitHub PR URL: https://github.com/owner/repo/pull/number.'
    }
    $repository = $Matches.repo
    $number = $Matches.number
    $result = Invoke-ReviewPrCommand -FilePath gh -Argument @(
        'pr', 'view', $number, '--repo', $repository, '--json',
        'number,url,baseRefName,baseRefOid,headRefName,headRefOid,headRepository,headRepositoryOwner,isCrossRepository'
    )
    if ($result.ExitCode -ne 0) { throw "Review PR metadata lookup failed: $($result.Output)" }
    $metadata = $result.Output | ConvertFrom-Json
    if ([string]$metadata.number -cne $number -or $metadata.url -cne $PullRequest -or
        $null -eq $metadata.headRepository -or $null -eq $metadata.headRepositoryOwner) {
        throw 'Review PR metadata does not identify the selected PR and source repository.'
    }
    $source = "$($metadata.headRepositoryOwner.login)/$($metadata.headRepository.name)"
    [void](Get-ReviewPrGitHubRepository "https://github.com/$source")
    if ([bool]$metadata.isCrossRepository -ne ($source -ine $repository)) {
        throw 'Review PR source repository and fork metadata disagree.'
    }
    [pscustomobject]@{
        Url = $PullRequest
        TargetRepository = "https://github.com/$repository.git"
        SourceRepository = "https://github.com/$source.git"
        TargetRef = "refs/heads/$($metadata.baseRefName)"
        TargetTip = [string]$metadata.baseRefOid
        SourceRef = "refs/heads/$($metadata.headRefName)"
        Head = [string]$metadata.headRefOid
    }
}

function Assert-ReviewPrRemoteTip {
    param([string]$RepoRoot, [string]$Repository, [string]$Ref, [string]$Tip)
    $result = Invoke-ReviewPrGit $RepoRoot @('ls-remote', '--exit-code', '--refs', $Repository, $Ref)
    $lines = @($result.Output -split "`n" | Where-Object { $_ })
    if ($lines.Count -ne 1 -or $lines[0] -cne "$Tip`t$Ref") {
        throw "Review PR ref is missing, ambiguous, or stale: $Repository $Ref (expected $Tip)."
    }
}

function Initialize-ReviewPrWorktree {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)]$Metadata,
        [Parameter(Mandatory)][string]$WorktreePath
    )
    $root = [IO.Path]::GetFullPath((Invoke-ReviewPrGit $RepoRoot @('rev-parse', '--show-toplevel')).Output)
    $target = Get-ReviewPrGitHubRepository $Metadata.TargetRepository
    [void](Get-ReviewPrGitHubRepository $Metadata.SourceRepository)
    $origin = (Invoke-ReviewPrGit $root @('config', '--get', 'remote.origin.url')).Output
    if ((Get-ReviewPrGitHubRepository $origin) -ine $target) {
        throw 'Review PR target repository does not match the caller origin.'
    }
    foreach ($endpoint in @(
        @{ Ref = $Metadata.TargetRef; Tip = $Metadata.TargetTip },
        @{ Ref = $Metadata.SourceRef; Tip = $Metadata.Head }
    )) {
        if ($endpoint.Tip -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$' -or
            -not $endpoint.Ref.StartsWith('refs/heads/', [StringComparison]::Ordinal)) {
            throw 'Review PR requires full commit OIDs and explicit branch refs.'
        }
        [void](Invoke-ReviewPrGit $root @('check-ref-format', $endpoint.Ref))
    }
    if ((Invoke-ReviewPrGit $root @('rev-parse', '--is-shallow-repository')).Output -cne 'false') {
        throw 'Review PR requires complete ancestry; the caller repository is shallow.'
    }
    $filters = Invoke-ReviewPrGit $root @('config', '--name-only', '--get-regexp', '^filter\..*\.(smudge|process)$') -AllowFailure
    if ($filters.ExitCode -notin 0, 1) { throw "Review PR filter inspection failed: $($filters.Output)" }
    $checkoutConfig = @()
    foreach ($key in @($filters.Output -split "`n" | Where-Object { $_ } | Sort-Object -Unique)) {
        $checkoutConfig += @('-c', "$key=", '-c', (($key -replace '\.(smudge|process)$', '.required') + '=false'))
    }
    $path = [IO.Path]::GetFullPath($WorktreePath)
    if ($path -ieq $root -or $path.StartsWith(
        $root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase
    ) -or (Test-Path -LiteralPath $path)) {
        throw 'Review PR worktree must be a fresh path outside the caller checkout.'
    }
    $parent = Get-Item -LiteralPath (Split-Path $path -Parent) -ErrorAction Stop
    if ($parent -isnot [IO.DirectoryInfo]) { throw 'Review PR worktree parent must be an existing directory.' }
    while ($null -ne $parent) {
        if ($parent.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Review PR worktree parent must not traverse a filesystem link.'
        }
        $parent = $parent.Parent
    }
    $endpoints = @(
        @{ Repository = $Metadata.TargetRepository; Ref = $Metadata.TargetRef; Tip = $Metadata.TargetTip },
        @{ Repository = $Metadata.SourceRepository; Ref = $Metadata.SourceRef; Tip = $Metadata.Head }
    )
    foreach ($endpoint in $endpoints) {
        Assert-ReviewPrRemoteTip $root $endpoint.Repository $endpoint.Ref $endpoint.Tip
        [void](Invoke-ReviewPrGit $root @(
            'fetch', '--no-tags', '--no-write-fetch-head', '--no-recurse-submodules',
            $endpoint.Repository, $endpoint.Ref
        ))
        [void](Invoke-ReviewPrGit $root @('cat-file', '-e', "$($endpoint.Tip)^{commit}"))
        Assert-ReviewPrRemoteTip $root $endpoint.Repository $endpoint.Ref $endpoint.Tip
    }
    $bases = @((Invoke-ReviewPrGit $root @('merge-base', '--all', $Metadata.TargetTip, $Metadata.Head)).Output -split "`n")
    if ($bases.Count -ne 1 -or $bases[0] -cnotmatch '^(?:[0-9a-f]{40}|[0-9a-f]{64})$') {
        throw 'Review PR requires one unique merge base; no comparison was prepared.'
    }
    $mergeBase = $bases[0]
    $files = @((Invoke-ReviewPrGit $root @(
        'diff', '--no-ext-diff', '--no-textconv', '--name-only', '-z', $mergeBase, $Metadata.Head, '--'
    )).Output -split "`0" | Where-Object { $_ })
    [void](Invoke-ReviewPrGit $root ($checkoutConfig + @('worktree', 'add', '--detach', $path, $Metadata.Head)))
    if ((Invoke-ReviewPrGit $path @('rev-parse', 'HEAD')).Output -cne $Metadata.Head) {
        throw "Review PR checkout has the wrong HEAD; retained folder: $path"
    }
    $quotedPath = "'" + $path.Replace("'", "''") + "'"
    $comparison = "git -C $quotedPath diff --no-ext-diff --no-textconv $mergeBase $($Metadata.Head) --"
    $threeDot = "git -C $quotedPath diff --no-ext-diff --no-textconv $($Metadata.TargetTip)...$($Metadata.Head) --"
    [pscustomobject]@{
        WorktreePath = $path; Head = $Metadata.Head; TargetTip = $Metadata.TargetTip
        TargetRef = $Metadata.TargetRef; MergeBase = $mergeBase; ChangedFiles = $files
        PullRequest = $Metadata.Url; Comparison = $comparison; ThreeDotComparison = $threeDot
        Instructions = @(
            "Review detached HEAD $($Metadata.Head) against merge base $mergeBase of target $($Metadata.TargetRef) at $($Metadata.TargetTip).",
            "Exact committed comparison (PowerShell): $comparison",
            "Equivalent target triple-dot comparison (PowerShell): $threeDot",
            'In Source Control Graph, use Compare with... only with a ref at this exact merge base. Use Compare with Merge Base only if its inferred endpoints match these OIDs. Otherwise use the printed Git comparison; a plain target-tip diff is different.',
            'Opening a window does not grant Workspace Trust or authorize tasks, setup, hooks, extension installation, comments, reviews, push or merge.'
            'Checkout filters were disabled for preparation; filtered files (including Git LFS pointers) remain their committed bytes, not hydrated content.'
        )
        WindowStatus = 'not-requested'; WindowDetail = 'Editor launch has not been requested.'
    }
}

function Open-ReviewPrWindow {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Review, [switch]$NoEditor)
    if ($NoEditor) {
        $Review.WindowStatus = 'not-requested'
        $Review.WindowDetail = 'No editor requested (for example, a headless host); review folder and exact comparison retained.'
        return $Review
    }
    $editor = Get-Command code -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $editor) {
        $Review.WindowStatus = 'unavailable'
        $Review.WindowDetail = 'VS Code CLI code is unavailable; no window opened. Review folder and exact comparison retained.'
        return $Review
    }
    $launch = Invoke-ReviewPrCommand -FilePath $editor.Source -Argument @('--new-window', $Review.WorktreePath)
    if ($launch.ExitCode -ne 0) {
        $Review.WindowStatus = 'failed'
        $Review.WindowDetail = "VS Code launch failed ($($launch.ExitCode)): $($launch.Output). Review folder and exact comparison retained."
    } else {
        $Review.WindowStatus = 'requested'
        $Review.WindowDetail = 'VS Code accepted --new-window; actual separate-window/Graph behavior requires a human desktop check.'
    }
    return $Review
}

Export-ModuleMember -Function Get-ReviewPrGitHubMetadata, Initialize-ReviewPrWorktree, Open-ReviewPrWindow
