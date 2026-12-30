#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('ShowConfig', 'PreviewConfig', 'SetConfig', 'ListTopics', 'NewTopic', 'InspectCapture', 'Capture',
        'Search', 'PrepareDeeperSearch', 'ResolveDeeperSearch')]
    [string]$Action,
    [string]$VaultPath,
    [ValidateSet('Setup', 'Attach')][string]$Mode,
    [switch]$Confirmed,
    [string]$Title,
    [string]$Description,
    [string[]]$Aliases = @(),
    [string]$Url,
    [string]$Summary,
    [string]$TopicId,
    [string]$ExpectedVaultRoot,
    [string]$ExpectedVaultId,
    [switch]$Unreadable,
    [string]$Query,
    [string]$ExpectedInputId,
    [string[]]$MatchIds
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$encoding = [Text.UTF8Encoding]::new($false, $true)
$pathComparison = if ($IsWindows -or $IsMacOS) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
$topicPattern = '^topic-[a-z0-9-]{1,48}-[a-f0-9]{8}$'
$idPattern = '^[a-f0-9]{32}$'

function Resolve-LocalPath([string]$Path) {
    if (-not [IO.Path]::IsPathFullyQualified($Path)) { throw "Use an absolute local path: '$Path'." }
    if ($IsWindows -and $Path.StartsWith('\\')) { throw "Network and device paths are not supported: '$Path'." }
    $full = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($Path))
    if ($IsWindows) {
        $drive = [IO.Path]::GetPathRoot($full)
        if ($drive -notmatch '^[a-z]:\\$' -or
            [IO.DriveInfo]::new($drive).DriveType -notin @('Fixed', 'Removable', 'Ram') -or
            $full.Substring($drive.Length) -match '[:*?"<>|]|[. ](?:\\|$)|(?:^|\\)(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:[.\\]|$)') {
            throw "Use an ordinary path on a local drive: '$Path'."
        }
    }
    return $full
}

function Get-VaultItem([string]$Path) {
    $parent = [IO.Path]::GetDirectoryName($Path)
    if ($parent) {
        $parentItem = Get-VaultItem $parent
        if (-not $parentItem) { return }
        if ($parentItem -isnot [IO.DirectoryInfo]) { throw "Not a directory: '$parent'." }
    }
    try { $item = Get-Item -LiteralPath $Path -Force }
    catch [System.Management.Automation.ItemNotFoundException] { return }
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked wiki path is not allowed: '$Path'." }
    return $item
}

function Test-Within([string]$Root, [string]$Path) {
    $prefix = [IO.Path]::TrimEndingDirectorySeparator($Root)
    if (-not [IO.Path]::EndsInDirectorySeparator($prefix)) { $prefix += [IO.Path]::DirectorySeparatorChar }
    return $Path.Equals($Root, $pathComparison) -or $Path.StartsWith($prefix, $pathComparison)
}

function Assert-SeparatePath([string]$Root, [string]$Other) {
    if ((Test-Within $Root $Other) -or (Test-Within $Other $Root)) {
        throw "Vault root '$Root' overlaps '$Other'."
    }
}

function Get-Settings {
    $file = Get-VaultItem $settingsPath
    if (-not $file) { return }
    if ($file -isnot [IO.FileInfo] -or $file.Length -gt 8192) { throw "Invalid wiki settings: '$settingsPath'." }
    $settings = [IO.File]::ReadAllText($settingsPath, $encoding) | ConvertFrom-Json -AsHashtable -NoEnumerate
    if ($settings -isnot [System.Collections.IDictionary] -or
        $settings['personalRoot'] -isnot [string] -or $settings['personalVaultId'] -isnot [string] -or
        $settings['personalVaultId'] -cnotmatch $idPattern) {
        throw "Invalid wiki selection in '$settingsPath'."
    }
    $settings.personalRoot = Resolve-LocalPath $settings.personalRoot
    Assert-SeparatePath $settings.personalRoot $configRoot
    return $settings
}

function Get-VaultId([string]$Root) {
    $marker = Get-VaultItem (Join-Path $Root '.personal-wiki')
    if ($marker -isnot [IO.FileInfo] -or $marker.Length -gt 64) { throw "Unrecognized wiki vault: '$Root'." }
    $id = [IO.File]::ReadAllText($marker.FullName, $encoding).Trim()
    if ($id -cnotmatch $idPattern) { throw "Invalid wiki vault marker: '$($marker.FullName)'." }
    foreach ($directory in @('topics', 'inbox')) {
        if ((Get-VaultItem (Join-Path $Root $directory)) -isnot [IO.DirectoryInfo]) {
            throw "Wiki vault '$Root' is missing its '$directory' folder."
        }
    }
    return $id
}

function Get-CurrentVault {
    $settings = Get-Settings
    if (-not $settings) { throw 'No personal wiki is selected. Use /pw-config first.' }
    $root = $settings.personalRoot
    if ((Get-VaultItem $root) -isnot [IO.DirectoryInfo]) { throw "Selected wiki vault is missing: '$root'." }
    $id = Get-VaultId $root
    if ($id -cne $settings.personalVaultId) { throw "Selected wiki vault identity changed: '$root'. Use /pw-config to attach it explicitly." }
    return [pscustomobject]@{ VaultRoot = $root; VaultId = $id }
}

function Get-VaultProposal([string]$Path) {
    $settings = Get-Settings
    if (-not $Path) {
        if ($settings) { throw 'Supply the new vault path explicitly when a personal wiki is already selected.' }
        $Path = $defaultRoot
    }
    $root = Resolve-LocalPath $Path
    Assert-SeparatePath $root $configRoot
    if ($settings -and -not $root.Equals($settings.personalRoot, $pathComparison)) {
        Assert-SeparatePath $root $settings.personalRoot
    }
    $item = Get-VaultItem $root
    if ($item -and $item -isnot [IO.DirectoryInfo]) { throw "Vault root is not a directory: '$root'." }
    if ($item -and (Get-ChildItem -LiteralPath $root -Force | Select-Object -First 1)) {
        return [pscustomobject]@{ Mode = 'Attach'; VaultRoot = $root; VaultId = Get-VaultId $root }
    }
    if ($settings -and $root.Equals($settings.personalRoot, $pathComparison)) {
        throw "The selected vault is missing or empty: '$root'. Choose another root or restore it."
    }
    return [pscustomobject]@{ Mode = 'Setup'; VaultRoot = $root; VaultId = $null }
}

function Write-NewWikiFile([string]$Path, [string]$Content) {
    $file = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $bytes = $encoding.GetBytes($Content)
        $file.Write($bytes, 0, $bytes.Length)
    }
    finally { $file.Dispose() }
}

function Set-WikiFile([string]$Path, [string]$Content) {
    $temporary = Join-Path ([IO.Path]::GetDirectoryName($Path)) ('.pw-' + [guid]::NewGuid().ToString('N') + '.tmp')
    Write-NewWikiFile $temporary $Content
    try { [IO.File]::Move($temporary, $Path, $true) }
    finally { if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) } }
}

function ConvertTo-WikiText([string]$Text, [int]$Limit) {
    $text = ($Text -replace '[\s\p{Cc}]+', ' ').Trim()
    if ($text.Length -gt $Limit) { throw "Wiki text must be at most $Limit characters." }
    $text = $text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
    return ($text -replace '([\\`*_\[\]{}~|#()])', '\$1') -replace '^(-|\+|=)', '\$1' `
        -replace '^(\d{1,9})(\.)(?= |$)', '$1\$2'
}

function Get-TopicCatalog([string]$Root, [string]$OnlyTopic) {
    $topicRoot = Join-Path $Root 'topics'
    $folders = if ($OnlyTopic) {
        if ($OnlyTopic -cnotmatch $topicPattern) { throw 'Invalid wiki topic ID.' }
        $folder = Get-VaultItem (Join-Path $topicRoot $OnlyTopic)
        if ($folder -isnot [IO.DirectoryInfo]) { throw "Wiki topic '$OnlyTopic' was not found." }
        $folder
    }
    else { Get-ChildItem -LiteralPath $topicRoot -Force | Sort-Object Name }
    foreach ($folder in $folders) {
        if ($folder.Name -cnotmatch $topicPattern) { continue }
        $page = Get-VaultItem (Join-Path $folder.FullName 'index.md')
        if ($page -isnot [IO.FileInfo]) { throw "Topic page is missing: '$($folder.FullName)'." }
        $header = @(Get-Content -LiteralPath $page.FullName -Encoding utf8 -TotalCount 6)
        if ($header.Count -lt 6 -or $header[0] -notlike '# *' -or $header[4] -notlike 'Aliases:*') {
            throw "Invalid wiki topic header: '$($page.FullName)'."
        }
        [pscustomobject]@{
            Id = $folder.Name; Title = $header[0].Substring(2)
            Description = $header[2]; Aliases = $header[4].Substring(8).Trim()
            Path = $page.FullName
        }
    }
}

function Resolve-SourceUrl([string]$InputUrl) {
    $uri = $null
    if ($InputUrl.Length -gt 4096 -or $InputUrl -match '[\s\p{Cc}<>\\]' -or
        -not [uri]::TryCreate($InputUrl, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -cne 'https' -or
        $uri.UserInfo -or $uri.HostNameType -ne [UriHostNameType]::Dns -or $uri.IdnHost -notmatch '\.' -or
        $uri.IdnHost.TrimEnd('.') -match '(?:^|\.)(?:localhost|local|internal|onion|home\.arpa)$') {
        throw 'Supply one public HTTPS source URL without credentials.'
    }
    $canonical = [UriBuilder]::new($uri)
    $canonical.Host = $uri.IdnHost.TrimEnd('.')
    $canonical.Fragment = ''
    return $canonical.Uri.AbsoluteUri
}

function Get-ExistingCapture([string]$Root, [string]$Name) {
    $folders = @(Get-Item -LiteralPath (Join-Path $Root 'inbox'))
    $folders += @(Get-ChildItem -LiteralPath (Join-Path $Root 'topics') -Force |
            Where-Object { $_.Name -cmatch $topicPattern })
    foreach ($folder in $folders) {
        $note = Get-VaultItem (Join-Path $folder.FullName $Name)
        if ($note -is [IO.FileInfo]) {
            return [pscustomobject]@{ Status = 'duplicate'; Path = $note.FullName }
        }
        if ($note) { throw "Capture path is not a file: '$($note.FullName)'." }
    }
}

function Get-WikiDigest([string]$Text) {
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($encoding.GetBytes($Text))).ToLowerInvariant()
}

function ConvertFrom-WikiText([string]$Text) {
    return [Net.WebUtility]::HtmlDecode(($Text -replace '\\([\\`*_\[\]{}~|#()+=.-])', '$1'))
}

function Get-SearchRecords([string]$Root, [string]$OnlyTopic) {
    $directories = @()
    foreach ($topic in Get-TopicCatalog $Root $OnlyTopic) {
        [pscustomobject]@{
            Kind = 'topic'; Path = $topic.Path; Title = ConvertFrom-WikiText $topic.Title
            Text = ConvertFrom-WikiText $topic.Description; Aliases = ConvertFrom-WikiText $topic.Aliases
            Source = ''; Key = $topic.Id
        }
        $directories += [IO.Path]::GetDirectoryName($topic.Path)
    }
    if (-not $OnlyTopic) { $directories += Join-Path $Root 'inbox' }
    foreach ($directory in $directories) {
        foreach ($file in Get-ChildItem -LiteralPath $directory -Force -Filter 'ref-*.md') {
            if ($file.Name -cnotmatch '^ref-[a-f0-9]{64}\.md$') { continue }
            if ((Get-VaultItem $file.FullName) -isnot [IO.FileInfo]) { throw "Wiki note is not a file: '$($file.FullName)'." }
            $header = @(Get-Content -LiteralPath $file.FullName -Encoding utf8 -TotalCount 5)
            if ($header.Count -lt 5 -or $header[0] -notlike '# *' -or -not $header[2].Trim()) {
                throw "Invalid wiki note header: '$($file.FullName)'."
            }
            $source = [regex]::Match($header[4], '^\[Source\]\(<(.+)>\)$')
            if (-not $source.Success) { throw "Invalid wiki note source: '$($file.FullName)'." }
            [pscustomobject]@{
                Kind = 'note'; Path = $file.FullName; Title = ConvertFrom-WikiText $header[0].Substring(2)
                Text = ConvertFrom-WikiText $header[2]; Aliases = ''
                Source = [Net.WebUtility]::HtmlDecode($source.Groups[1].Value); Key = $file.BaseName
            }
        }
    }
}

function Get-RankedSearchRecords([string]$Root, [string]$OnlyTopic, [string]$Text) {
    $terms = @($Text.Split(' ') | Sort-Object -Unique)
    $rows = foreach ($record in Get-SearchRecords $Root $OnlyTopic) {
        $haystack = @($record.Title, $record.Text, $record.Aliases, $record.Source, $record.Key) -join "`n"
        $phrase = $haystack.Contains($Text, [StringComparison]::OrdinalIgnoreCase)
        $termCount = @($terms | Where-Object { $haystack.Contains($_, [StringComparison]::OrdinalIgnoreCase) }).Count
        [pscustomobject]@{
            Record = $record
            Score = if ($phrase) { 1000 } else { $termCount }
            Match = if ($phrase) { 'phrase' } elseif ($termCount -eq $terms.Count) { 'all-terms' }
                    elseif ($termCount) { 'partial' } else { 'none' }
        }
    }
    $rows | Sort-Object @{ Expression = 'Score'; Descending = $true }, { $_.Record.Path }
}

function New-SearchLink($Record, [string]$Match) {
    return [pscustomobject]@{
        Kind = $Record.Kind; Title = $Record.Title; Link = ([uri]$Record.Path).AbsoluteUri; Match = $Match
    }
}

function Get-DeeperSearchInput($Vault, [string]$OnlyTopic, [string]$Text, [object[]]$Ranked, $Coverage) {
    $packet = [ordered]@{ query = $Text; candidates = @() }
    $json = $packet | ConvertTo-Json -Depth 5 -Compress
    $mapping = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    foreach ($row in $Ranked) {
        $record = $row.Record
        $id = 'r' + ($packet.candidates.Count + 1)
        if ($record.Kind -eq 'topic') {
            if ($Coverage.TopicsChecked -ge 20) { continue }
            $candidate = [ordered]@{ id = $id; kind = 'topic'; title = $record.Title; description = $record.Text; aliases = $record.Aliases }
        }
        else {
            if ($Coverage.NotesChecked -ge 12) { continue }
            $candidate = [ordered]@{ id = $id; kind = 'note'; summary = $record.Text }
        }
        $packet.candidates += $candidate
        $proposed = $packet | ConvertTo-Json -Depth 5 -Compress
        if ($encoding.GetByteCount($proposed) -gt 6KB) {
            $packet.candidates = @($packet.candidates | Select-Object -SkipLast 1)
            continue
        }
        $json = $proposed
        $mapping.Add($id, $record)
        if ($record.Kind -eq 'topic') { $Coverage.TopicsChecked++ } else { $Coverage.NotesChecked++ }
    }
    $Coverage.Complete = $Coverage.TopicsChecked -eq $Coverage.TopicsAvailable -and
        $Coverage.NotesChecked -eq $Coverage.NotesAvailable
    $binding = [ordered]@{
        root = $Vault.VaultRoot; vault = $Vault.VaultId; topic = $OnlyTopic; input = $json
        paths = @($packet.candidates | ForEach-Object { $mapping[$_.id].Path })
    } | ConvertTo-Json -Depth 5 -Compress
    return [pscustomobject]@{
        ModelInput = $json; InputId = Get-WikiDigest $binding; Mapping = $mapping
    }
}

$profileRoot = if ($IsWindows) { $env:USERPROFILE } else { $env:HOME }
if (-not $profileRoot) { $profileRoot = [Environment]::GetFolderPath('UserProfile') }
$profileRoot = Resolve-LocalPath $profileRoot
$configRoot = if ($env:COPILOT_HOME) { Resolve-LocalPath $env:COPILOT_HOME } else { Join-Path $profileRoot '.copilot' }
$settingsPath = Join-Path $configRoot 'skalary-personal-wiki.json'
$defaultRoot = Join-Path $profileRoot 'PersonalWiki'

switch ($Action) {
    ShowConfig {
        if (-not (Get-Settings)) {
            return [pscustomobject]@{ Status = 'unconfigured'; SettingsPath = $settingsPath; ProposedRoot = $defaultRoot }
        }
        $vault = Get-CurrentVault
        return [pscustomobject]@{
            Status = 'configured'; SettingsPath = $settingsPath; VaultRoot = $vault.VaultRoot; VaultId = $vault.VaultId
        }
    }
    PreviewConfig { return Get-VaultProposal $VaultPath }
    SetConfig {
        if (-not ($Confirmed -and $VaultPath -and $Mode)) { throw 'Preview an explicit path and confirm its setup or attachment first.' }
        $proposal = Get-VaultProposal $VaultPath
        if ($proposal.Mode -ne $Mode -or ($Mode -eq 'Attach' -and $proposal.VaultId -cne $ExpectedVaultId)) {
            throw 'The vault no longer matches the confirmed proposal. Preview it again.'
        }
        $root = $proposal.VaultRoot
        $id = $proposal.VaultId
        if ($Mode -eq 'Setup') {
            $id = [guid]::NewGuid().ToString('N')
            foreach ($directory in @('topics', 'inbox')) { [void][IO.Directory]::CreateDirectory((Join-Path $root $directory)) }
            Write-NewWikiFile (Join-Path $root '.personal-wiki') "$id`n"
        }
        [void][IO.Directory]::CreateDirectory($configRoot)
        $json = [ordered]@{ personalRoot = $root; personalVaultId = $id } | ConvertTo-Json
        Set-WikiFile $settingsPath "$json`n"
        return [pscustomobject]@{ Status = 'configured'; VaultRoot = $root; VaultId = $id }
    }
    ListTopics {
        $vault = Get-CurrentVault
        return Get-TopicCatalog $vault.VaultRoot
    }
    NewTopic {
        $vault = Get-CurrentVault
        $heading = ConvertTo-WikiText $Title 120
        if (-not $heading) { throw 'Supply a topic title.' }
        if ($Aliases.Count -gt 8) { throw 'Supply up to eight topic aliases.' }
        $descriptionLine = ConvertTo-WikiText $Description 300
        $aliasLine = ($Aliases | ForEach-Object { ConvertTo-WikiText $_ 80 }) -join ', '
        $slug = ($Title.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
        if (-not $slug) { $slug = 'untitled' }
        $slug = $slug.Substring(0, [Math]::Min(48, $slug.Length))
        $id = 'topic-' + $slug + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
        $folder = Join-Path $vault.VaultRoot 'topics' $id
        if (Get-VaultItem $folder) { throw "Topic ID collision: '$id'." }
        [void][IO.Directory]::CreateDirectory($folder)
        $page = Join-Path $folder 'index.md'
        Write-NewWikiFile $page "# $heading`n`n$descriptionLine`n`nAliases: $aliasLine`n`n## References`n"
        return [pscustomobject]@{ Status = 'created'; Id = $id; Path = $page }
    }
    { $_ -in @('InspectCapture', 'Capture') } {
        $vault = Get-CurrentVault
        if ($Action -eq 'Capture' -and (
                $vault.VaultId -cne $ExpectedVaultId -or -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison))) {
            throw 'The selected wiki vault changed after capture inspection. No note was written.'
        }
        $source = Resolve-SourceUrl $Url
        $hash = Get-WikiDigest $source
        $name = "ref-$hash.md"
        $existing = Get-ExistingCapture $vault.VaultRoot $name
        if ($existing) { return $existing }
        if ($Action -eq 'InspectCapture') {
            return [pscustomobject]@{
                Status = 'ready'; SourceUrl = $source; VaultRoot = $vault.VaultRoot; VaultId = $vault.VaultId
                Topics = @(Get-TopicCatalog $vault.VaultRoot)
            }
        }
        if ($Unreadable) {
            if ($Summary.Trim()) { throw 'An unreadable source cannot supply a summary.' }
            return [pscustomobject]@{ Status = 'unreadable'; SourceUrl = $source; Reason = 'No readable, permitted source evidence; no note was saved.' }
        }
        $summaryLine = ConvertTo-WikiText $Summary 1000
        if (-not $summaryLine) { throw 'Supply a short evidenced summary or report that the source is unreadable.' }
        $hostName = ([uri]$source).IdnHost
        $directory = Join-Path $vault.VaultRoot 'inbox'
        if ($TopicId) {
            if ($TopicId -cnotmatch $topicPattern) { throw 'Invalid wiki topic ID.' }
            $directory = Join-Path $vault.VaultRoot 'topics' $TopicId
            $topicPage = Get-VaultItem (Join-Path $directory 'index.md')
            if ($topicPage -isnot [IO.FileInfo]) { throw "Wiki topic '$TopicId' was not found." }
            $topicText = [IO.File]::ReadAllText($topicPage.FullName, $encoding)
        }
        $note = Join-Path $directory $name
        $topicLink = if ($TopicId) { "`n[Topic](<index.md>)`n" } else { '' }
        $sourceLink = $source.Replace('&', '&amp;')
        Write-NewWikiFile $note "# $hostName`n`n$summaryLine`n`n[Source](<$sourceLink>)`n$topicLink"
        if ($TopicId) {
            Set-WikiFile $topicPage.FullName ($topicText.TrimEnd("`r", "`n") + "`n`n- [$hostName](<$name>)`n")
        }
        return [pscustomobject]@{ Status = $(if ($TopicId) { 'filed' } else { 'inbox' }); Path = $note }
    }
    { $_ -in @('Search', 'PrepareDeeperSearch', 'ResolveDeeperSearch') } {
        $text = ($Query -replace '\s+', ' ').Trim()
        if (-not $text -or $text.Length -gt 256) { throw 'Supply a wiki search query of 1 to 256 characters.' }
        if ($Action -eq 'ResolveDeeperSearch' -and
            (-not $ExpectedInputId -or -not $PSBoundParameters.ContainsKey('MatchIds'))) {
            throw 'Supply the prepared search input ID and explicit result IDs, or an explicit empty array.'
        }
        $vault = Get-CurrentVault
        $ranked = @(Get-RankedSearchRecords $vault.VaultRoot $TopicId $text)
        $topicCount = @($ranked | Where-Object { $_.Record.Kind -eq 'topic' }).Count
        $coverage = [pscustomobject]@{
            TopicId = $TopicId; TopicsAvailable = $topicCount; NotesAvailable = $ranked.Count - $topicCount
            TopicsChecked = 0; NotesChecked = 0; Complete = $false
        }
        if ($Action -eq 'Search') {
            $coverage.TopicsChecked = $coverage.TopicsAvailable
            $coverage.NotesChecked = $coverage.NotesAvailable
            $coverage.Complete = $true
            $hits = @($ranked | Where-Object Score -GT 0)
            $links = @($hits | Select-Object -First 20 | ForEach-Object { New-SearchLink $_.Record $_.Match })
            return [pscustomobject]@{
                Mode = 'plain'; Status = $(if ($hits.Count) { 'matched' } else { 'no-match' })
                Coverage = $coverage; MatchCount = $hits.Count; Results = $links
            }
        }
        $snapshot = Get-DeeperSearchInput $vault $TopicId $text $ranked $coverage
        if ($Action -eq 'PrepareDeeperSearch') {
            return [pscustomobject]@{
                Mode = 'deeper'; Status = $(if ($snapshot.Mapping.Count) { 'ready' } else { 'no-candidates' })
                ModelInput = $snapshot.ModelInput; InputId = $snapshot.InputId; Coverage = $coverage
            }
        }
        if ($ExpectedInputId -cne $snapshot.InputId) { throw 'The prepared deeper search input changed. No result was applied.' }
        $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $links = @(foreach ($id in $MatchIds) {
            if (-not $snapshot.Mapping.ContainsKey($id)) { throw "Deeper search result '$id' was not a prepared candidate." }
            if ($seen.Add($id)) { New-SearchLink $snapshot.Mapping[$id] 'semantic' }
        })
        return [pscustomobject]@{
            Mode = 'deeper'; Status = $(if ($links.Count) { 'matched' } else { 'no-match' })
            Coverage = $coverage; Results = $links
        }
    }
}
