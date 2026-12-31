#requires -Version 7.0

$repositoryHostPattern = '[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?'
$repositoryPathPattern = '[A-Za-z0-9._~+-]+(?:/[A-Za-z0-9._~+-]+)*'

function ConvertTo-WikiRepositoryId([string]$Origin) {
    if (-not $Origin -or $Origin -match '[\s\p{Cc}\\]') { return }
    if ($Origin -match '^(https|ssh)://') {
        $uri = $null
        if (-not [uri]::TryCreate($Origin, [UriKind]::Absolute, [ref]$uri) -or $uri.Query -or $uri.Fragment -or
            ($uri.Scheme -eq 'https' -and -not $uri.IsDefaultPort) -or
            ($uri.Scheme -eq 'ssh' -and $uri.Port -notin @(-1, 22))) { return }
        $server = $uri.IdnHost
        $path = $uri.AbsolutePath
    }
    elseif ($Origin -notmatch '^[a-z]:' -and
        $Origin -match "^(?:[a-z0-9._-]+@)?(?<server>$repositoryHostPattern):(?<path>/?$repositoryPathPattern/?)$") {
        $server = $Matches.server
        $path = $Matches.path
    }
    else { return }

    if ($path.StartsWith('//', [StringComparison]::Ordinal)) { return }
    $server = $server.TrimEnd('.').ToLowerInvariant()
    $path = $path.Trim('/') -creplace '\.git$', ''
    if ($server -cnotmatch "^$repositoryHostPattern$" -or $path -cnotmatch "^$repositoryPathPattern$" -or
        $path -match '(?:^|/)\.{1,2}(?:/|$)') { return }
    return "$server/$path"
}

function Get-TopicRepositories($Topic) {
    $file = Get-VaultItem (Join-Path ([IO.Path]::GetDirectoryName($Topic.Path)) 'repositories.txt')
    if (-not $file) { return }
    if ($file -isnot [IO.FileInfo]) { throw "Invalid repository bindings for topic '$($Topic.Id)'." }
    foreach ($entry in [IO.File]::ReadAllLines($file.FullName, $encoding)) {
        if ($entry -cnotmatch "^$repositoryHostPattern/$repositoryPathPattern$" -or
            $entry -match '(?:^|/)\.{1,2}(?:/|$)') { throw "Invalid repository bindings for topic '$($Topic.Id)'." }
        $entry
    }
}

function Set-TopicRepositories($Topic, [string[]]$Origins) {
    $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $entries = @(foreach ($origin in $Origins) {
        $id = ConvertTo-WikiRepositoryId $origin
        if (-not $id) { throw 'Supply supported HTTPS or SSH repository origins. No bindings were changed.' }
        if ($ids.Add($id)) { $id }
    })
    $path = Join-Path ([IO.Path]::GetDirectoryName($Topic.Path)) 'repositories.txt'
    $current = Get-VaultItem $path
    if ($current -and $current -isnot [IO.FileInfo]) { throw "Invalid repository bindings for topic '$($Topic.Id)'." }
    if ($entries.Count -or $current) {
        $text = if ($entries.Count) { ($entries -join "`n") + "`n" } else { '' }
        Set-WikiFile $path $text
    }
}

function Resolve-DocumentDestination([string]$Root, [string]$Checkout) {
    $topics = @(Get-TopicCatalog $Root)
    $reason = 'no-source-checkout'
    if ($Checkout) {
        $path = Resolve-LocalPath $Checkout
        $checkoutItem = Get-VaultItem $path -MissingBelowFile
        $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $reason = 'origin-unavailable'
        if ($git -and $checkoutItem -is [IO.DirectoryInfo] -and
            -not ($env:GIT_DIR -or $env:GIT_COMMON_DIR -or $env:GIT_WORK_TREE -or $env:GIT_CONFIG)) {
            $PSNativeCommandUseErrorActionPreference = $false
            $origins = @(& $git.Source -C $path config --local --get-all remote.origin.url 2>$null)
            if ($LASTEXITCODE -eq 0) {
                $reason = 'origin-unsupported'
                $id = if ($origins.Count -eq 1) { ConvertTo-WikiRepositoryId $origins[0] }
                if ($id) {
                    $matchingTopics = @($topics | Where-Object { (Get-TopicRepositories $_) -ccontains $id })
                    if ($matchingTopics.Count -eq 1) {
                        return [pscustomobject]@{ Status = 'matched'; TopicId = $matchingTopics[0].Id }
                    }
                    $reason = if ($matchingTopics.Count) { 'ambiguous-match' } else { 'no-match' }
                }
            }
        }
    }
    $choices = @(foreach ($topic in $topics) {
        if ($topic.ParentId) { continue }
        [pscustomobject]@{ Kind = 'topic'; TopicId = $topic.Id; Title = $topic.Title }
    })
    return [pscustomobject]@{
        Status = 'needs-destination'; Reason = $reason
        Destinations = $choices + [pscustomobject]@{ Kind = 'inbox'; TopicId = $null; Title = 'Inbox' }
    }
}
