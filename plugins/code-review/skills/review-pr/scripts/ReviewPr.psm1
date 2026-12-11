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
        Provider = 'github'
        Url = $PullRequest
        TargetRepository = "https://github.com/$repository.git"
        SourceRepository = "https://github.com/$source.git"
        TargetRef = "refs/heads/$($metadata.baseRefName)"
        TargetTip = [string]$metadata.baseRefOid
        SourceRef = "refs/heads/$($metadata.headRefName)"
        Head = [string]$metadata.headRefOid
    }
}

function Get-ReviewPrAzureRepository {
    param([string]$Url)
    $segment = '(?:[A-Za-z0-9_.-]|%20)+'
    if ($Url -match "^https://(?:(?<user>[A-Za-z0-9_.-]+)@)?dev\.azure\.com/(?<org>[A-Za-z0-9_.-]+)/(?<project>$segment)/_git/(?<repo>$segment)/?$" -or
        $Url -match "^https://(?<org>[A-Za-z0-9_.-]+)\.visualstudio\.com/(?<project>$segment)/_git/(?<repo>$segment)/?$" -or
        $Url -match "^(?:git@ssh\.dev\.azure\.com:v3/|ssh://git@ssh\.dev\.azure\.com/v3/)(?<org>[A-Za-z0-9_.-]+)/(?<project>$segment)/(?<repo>$segment)$") {
        $parts = @($Matches.org, [Uri]::UnescapeDataString($Matches.project), [Uri]::UnescapeDataString($Matches.repo))
        if (@($parts | Where-Object { $_ -in '.', '..' }).Count -eq 0 -and
            (-not $Matches.ContainsKey('user') -or $Matches.user -ieq $Matches.org)) {
            return $parts -join '/'
        }
    }
    throw "Review PR requires a verifiable Azure DevOps Services repository URL: $Url"
}

function Assert-ReviewPrAzureRepository {
    param($Repository, [string]$Organization)
    $guidPattern = '^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
    if ($null -eq $Repository -or $Repository.id -notmatch $guidPattern -or
        $null -eq $Repository.project -or $Repository.project.id -notmatch $guidPattern) {
        throw 'Review PR Azure repository and project identity are unavailable.'
    }
    $identity = Get-ReviewPrAzureRepository $Repository.remoteUrl
    if ($identity -ine "$Organization/$($Repository.project.name)/$($Repository.name)") {
        throw 'Review PR Azure repository URL and repository/project identity disagree.'
    }
    return $identity
}

function Invoke-ReviewPrAzure {
    param([string[]]$Argument)
    $previous = $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL
    try {
        $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL = 'no'
        $result = Invoke-ReviewPrCommand -FilePath az -Argument $Argument
        if ($result.ExitCode -ne 0) { throw "Review PR Azure metadata lookup failed: $($result.Output)" }
        return $result.Output | ConvertFrom-Json
    } finally {
        $env:AZURE_EXTENSION_USE_DYNAMIC_INSTALL = $previous
    }
}

function Get-ReviewPrAzureMetadata {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$PullRequest, [Parameter(Mandatory)][string]$RepoRoot)
    if ($PullRequest -cnotmatch '^https://dev\.azure\.com/(?<org>[A-Za-z0-9_.-]+)/(?<project>(?:[A-Za-z0-9_.-]|%20)+)/_git/(?<repo>(?:[A-Za-z0-9_.-]|%20)+)/pullrequest/(?<number>[1-9][0-9]*)$') {
        throw 'Select one explicit Azure DevOps Services PR URL: https://dev.azure.com/org/project/_git/repo/pullrequest/number.'
    }
    $organization = $Matches.org
    $number = $Matches.number
    $repositoryUrl = $PullRequest.Substring(0, $PullRequest.LastIndexOf('/pullrequest/', [StringComparison]::Ordinal))
    $selected = Get-ReviewPrAzureRepository $repositoryUrl
    $metadata = Invoke-ReviewPrAzure @(
        'repos', 'pr', 'show', '--id', $number, '--org', "https://dev.azure.com/$organization",
        '--detect', 'false', '--output', 'json', '--only-show-errors'
    )
    if ([string]$metadata.pullRequestId -cne $number -or
        (Assert-ReviewPrAzureRepository $metadata.repository $organization) -ine $selected) {
        throw 'Review PR Azure metadata does not identify the selected PR and target repository.'
    }
    $origin = (Invoke-ReviewPrGit $RepoRoot @('config', '--get', 'remote.origin.url')).Output
    if ((Get-ReviewPrAzureRepository $origin) -ine $selected) {
        throw 'Review PR target repository does not match the caller origin.'
    }
    $source = $metadata.repository
    if ($metadata.PSObject.Properties.Name -contains 'forkSource' -and $null -ne $metadata.forkSource) {
        $fork = $metadata.forkSource
        [void](Assert-ReviewPrAzureRepository $fork.repository $organization)
        if ($fork.name -cne $metadata.sourceRefName -or $fork.repository.id -ieq $metadata.repository.id) {
            throw 'Review PR Azure source ref and fork metadata disagree.'
        }
        $source = Invoke-ReviewPrAzure @(
            'repos', 'show', '--repository', [string]$fork.repository.id,
            '--project', [string]$fork.repository.project.id, '--org', "https://dev.azure.com/$organization",
            '--detect', 'false', '--output', 'json', '--only-show-errors'
        )
        if ($source.id -ine $fork.repository.id -or $source.project.id -ine $fork.repository.project.id -or
            (Assert-ReviewPrAzureRepository $source $organization) -ine
            (Assert-ReviewPrAzureRepository $fork.repository $organization)) {
            throw 'Review PR Azure source repository lookup does not match the selected fork.'
        }
    }
    [pscustomobject]@{
        Provider = 'azure-repos'; Url = $PullRequest
        TargetRepository = [string]$metadata.repository.remoteUrl
        SourceRepository = [string]$source.remoteUrl
        TargetRef = [string]$metadata.targetRefName
        SourceRef = [string]$metadata.sourceRefName
        TargetTip = Get-ReviewPrRemoteTip $RepoRoot $metadata.repository.remoteUrl $metadata.targetRefName
        Head = Get-ReviewPrRemoteTip $RepoRoot $source.remoteUrl $metadata.sourceRefName
    }
}

function Get-ReviewPrMetadata {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$PullRequest, [Parameter(Mandatory)][string]$RepoRoot)
    if ($PullRequest.StartsWith('https://github.com/', [StringComparison]::Ordinal)) {
        return Get-ReviewPrGitHubMetadata $PullRequest
    }
    if ($PullRequest.StartsWith('https://dev.azure.com/', [StringComparison]::Ordinal)) {
        return Get-ReviewPrAzureMetadata $PullRequest $RepoRoot
    }
    throw 'Select one explicit supported GitHub or Azure DevOps Services PR URL.'
}

function Get-ReviewPrRemoteTip {
    param([string]$RepoRoot, [string]$Repository, [string]$Ref)
    if (-not $Ref.StartsWith('refs/heads/', [StringComparison]::Ordinal)) {
        throw 'Review PR requires explicit branch refs.'
    }
    [void](Invoke-ReviewPrGit $RepoRoot @('check-ref-format', $Ref))
    $result = Invoke-ReviewPrGit $RepoRoot @('ls-remote', '--exit-code', '--refs', $Repository, $Ref)
    $lines = @($result.Output -split "`n" | Where-Object { $_ })
    if ($lines.Count -ne 1 -or $lines[0] -cnotmatch '^(?<oid>[0-9a-f]{40}|[0-9a-f]{64})\t(?<ref>.+)$' -or
        $Matches.ref -cne $Ref) {
        throw "Review PR ref is missing or ambiguous: $Repository $Ref."
    }
    return $Matches.oid
}

function Assert-ReviewPrRemoteTip {
    param([string]$RepoRoot, [string]$Repository, [string]$Ref, [string]$Tip)
    if ((Get-ReviewPrRemoteTip $RepoRoot $Repository $Ref) -cne $Tip) {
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
    $repositoryReader = switch ($Metadata.Provider) {
        'github' { 'Get-ReviewPrGitHubRepository' }
        'azure-repos' { 'Get-ReviewPrAzureRepository' }
        default { throw 'Review PR provider is unsupported.' }
    }
    $target = & $repositoryReader $Metadata.TargetRepository
    [void](& $repositoryReader $Metadata.SourceRepository)
    $origin = (Invoke-ReviewPrGit $root @('config', '--get', 'remote.origin.url')).Output
    if ((& $repositoryReader $origin) -ine $target) {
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
    foreach ($endpoint in $endpoints) {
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
    $handoff = if ($Metadata.Provider -ceq 'github') {
        $selection = "$target PR #$($Metadata.Url.Split('/')[-1])"
        $fallback = "Otherwise use GitHub web: $($Metadata.Url) and the pinned exact comparison: $comparison"
        if ($Metadata.SourceRepository -ine $Metadata.TargetRepository) {
            "GitHub fork: $selection from $($Metadata.SourceRepository) at $($Metadata.Head). In-editor fork attachment is unqualified; do not recommend Checkout without substantiated identity and isolation checks. $fallback"
        } else {
            @(
                "GitHub: the official GitHub Pull Requests and Issues extension offers Review Mode, inline comments and human review submission. Selected: $selection ($($Metadata.Url)); pinned head: $($Metadata.Head). Attachment and authentication are unverified, independently of WindowStatus."
                "1. In the prepared VS Code window for $quotedPath, use an already-enabled official extension and authorized profile. Confirm this is an open same-repository PR. The helper does not check extension availability, authentication or PR open state."
                '2. Before Checkout, establish the selected extension version and this worktree configuration''s expected effects on shared refs/config and hooks/filters. Helper protections are per-command and are not inherited by the extension; a separate window does not isolate shared Git state. If effects are unknown, move existing refs, add persistent shared settings or execute checkout code, do not try Checkout against caller-shared state. Report the blocker and keep the fallback.'
                'Keep detached preparation. Only if desktop evidence proves a local ref necessary may a fresh review-owned branch be pinned to the verified head, without moving existing refs or adding persistent shared settings. The helper creates no branch.'
                "3. Only after those preconditions hold, select $selection in the extension's Pull Requests view, then choose Checkout (the documented route into Review Mode). Verify the displayed repository and PR number; run git -C $quotedPath rev-parse HEAD and require $($Metadata.Head)."
                '4. Only after identity matches, open a changed file in the extension, open its inline comment editor and observe the review submission controls. The human owns any typed text or submission; preparation and a successful window request do not prove attachment or Review Mode.'
                "Missing editor/extension/authentication, failed Checkout, wrong head, unrecognized repository or missing controls leaves attachment unqualified. Report the observed blocker; do not force checkout, change setup/auth/trust or submit a review. $fallback"
            ) -join "`n"
        }
    } else {
        "Azure Repos: use the local Git comparison and the Azure Repos web page for human inline comments and votes: $($Metadata.Url). Built-in Git/VS Code does not provide Azure in-editor PR review; no extension attachment or authentication is established."
    }
    [pscustomobject]@{
        Provider = $Metadata.Provider; ProviderHandoff = $handoff
        WorktreePath = $path; Head = $Metadata.Head; TargetTip = $Metadata.TargetTip
        TargetRef = $Metadata.TargetRef; SourceRef = $Metadata.SourceRef
        TargetRepository = $Metadata.TargetRepository; SourceRepository = $Metadata.SourceRepository
        MergeBase = $mergeBase; ChangedFiles = $files
        PullRequest = $Metadata.Url; Comparison = $comparison; ThreeDotComparison = $threeDot
        Instructions = @(
            "Review detached HEAD $($Metadata.Head) against merge base $mergeBase of target $($Metadata.TargetRef) at $($Metadata.TargetTip).",
            "Exact committed comparison (PowerShell): $comparison",
            "Equivalent target triple-dot comparison (PowerShell): $threeDot",
            'In Source Control Graph, use Compare with... only with a ref at this exact merge base. Use Compare with Merge Base only if its inferred endpoints match these OIDs. Otherwise use the printed Git comparison; a plain target-tip diff is different.',
            'Opening a window does not grant Workspace Trust or authorize tasks, setup, hooks, extension installation, comments, reviews, push or merge.'
            'Checkout filters were disabled for preparation; filtered files (including Git LFS pointers) remain their committed bytes, not hydrated content.'
            $handoff
            'Provider resolution is fixture-backed only; live provider access, extension attachment and human review submission remain unqualified.'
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

Export-ModuleMember -Function Get-ReviewPrMetadata, Get-ReviewPrGitHubMetadata, Get-ReviewPrAzureMetadata, Initialize-ReviewPrWorktree, Open-ReviewPrWindow
