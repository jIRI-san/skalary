#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('ShowConfig', 'PreviewConfig', 'SetConfig', 'ListTopics', 'NewTopic', 'InspectCapture', 'Capture', 'SaveDocument',
        'GetTopicRepositories', 'SetTopicRepositories',
        'Search', 'PrepareDeeperSearch', 'ResolveDeeperSearch', 'PrepareWorkIntake', 'ScreenWorkCalendar', 'ReceiveWorkIntake',
        'PrepareTeamsIntake', 'PrepareTeamsLinks', 'ReceiveTeamsLinks', 'WriteTeamsTasks', 'ReportScheduledTeamsCoverage',
        'WriteMeetingRecords', 'PrepareScheduledSync', 'ScreenScheduledCalendar', 'InspectScheduledEvidence', 'CompleteScheduledSync',
        'ListTasks', 'ShowMorningBrief', 'WriteMorningBrief', 'WikiOverview')]
    [string]$Action,
    [string]$VaultPath,
    [ValidateSet('Personal', 'Work')][string]$Scope = 'Personal',
    [ValidateSet('Setup', 'Attach')][string]$Mode,
    [switch]$Confirmed,
    [string]$Title,
    [string]$Description,
    [string[]]$Aliases = @(),
    [string]$Url,
    [string]$Summary,
    [string]$TopicId,
    [string[]]$Repository,
    [string]$SourceCheckout,
    [switch]$Inbox,
    [string]$DocumentPath,
    [string]$Markdown,
    [string[]]$AttachmentPath = @(),
    [string]$ExpectedVaultRoot,
    [string]$ExpectedVaultId,
    [switch]$Unreadable,
    [string]$Query,
    [string]$ExpectedInputId,
    [string[]]$MatchIds,
    [switch]$WorkScopeApproved,
    [string]$From,
    [string]$Until,
    [string]$TimeZone,
    [string]$ExpectedWindowId,
    [string]$CalendarJson,
    [string]$ObservationJson,
    [string[]]$SelectIds,
    [string[]]$DismissIds,
    [string]$ExpectedReviewId,
    [string]$CandidateId,
    [string]$RecordJson,
    [string]$SyncAt,
    [string]$ExpectedAccountId,
    [ValidateSet('saved', 'reminders', IgnoreCase = $false)][string]$TeamsSource,
    [ValidateSet('saved', 'reminders', IgnoreCase = $false)][string[]]$DeniedTeamsSource = @(),
    [ValidateSet('saved', 'reminders', IgnoreCase = $false)][string[]]$ApprovedTeamsSources,
    [string[]]$MessageLinks,
    [string]$DueDate,
    [ValidateSet('transcript', 'aiInsight', IgnoreCase = $false)][string[]]$ApprovedArtifactKinds,
    [string]$RoutingJson,
    [string]$AsOf
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$encoding = [Text.UTF8Encoding]::new($false, $true)
$pathComparison = if ($IsWindows -or $IsMacOS) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
$topicPattern = '^topic-[a-z0-9-]{1,48}-[a-f0-9]{8}$'
$documentPattern = '^doc-[a-f0-9]{64}$'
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

function Get-VaultItem([string]$Path, [switch]$MissingBelowFile) {
    $parent = [IO.Path]::GetDirectoryName($Path)
    if ($parent) {
        $parentItem = Get-VaultItem $parent -MissingBelowFile:$MissingBelowFile
        if (-not $parentItem) { return }
        if ($MissingBelowFile -and $parentItem -is [IO.FileInfo]) { return }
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
        (-not $settings.Contains('personalRoot') -and -not $settings.Contains('workRoot'))) {
        throw "Invalid wiki selection in '$settingsPath'."
    }
    foreach ($kind in @('personal', 'work')) {
        $rootKey = "${kind}Root"
        $idKey = "${kind}VaultId"
        if (-not $settings.Contains($rootKey) -and -not $settings.Contains($idKey)) { continue }
        if ($settings[$rootKey] -isnot [string] -or $settings[$idKey] -isnot [string] -or
            $settings[$idKey] -cnotmatch $idPattern) {
            throw "Invalid $kind wiki selection in '$settingsPath'."
        }
        $settings[$rootKey] = Resolve-LocalPath $settings[$rootKey]
        Assert-SeparatePath $settings[$rootKey] $configRoot
    }
    if ($settings['personalRoot'] -and $settings['workRoot']) {
        Assert-SeparatePath $settings['workRoot'] $settings['personalRoot']
    }
    return $settings
}

function Assert-WorkDestination([string]$Root) {
    for ($path = $Root; $path; $path = [IO.Path]::GetDirectoryName($path)) {
        if (Get-VaultItem (Join-Path $path '.git')) {
            throw "The work wiki vault must be outside any Git repository: '$Root'."
        }
    }
}

function Get-VaultId([string]$Root, [string]$Kind = 'Personal') {
    $marker = Get-VaultItem (Join-Path $Root ".$($Kind.ToLowerInvariant())-wiki")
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

function Get-CurrentVault([string]$Kind = 'Personal') {
    $settings = Get-Settings
    $prefix = $Kind.ToLowerInvariant()
    if (-not $settings -or -not $settings["${prefix}Root"]) { throw "No $prefix wiki is selected. Use /pw-config first." }
    $root = $settings["${prefix}Root"]
    if ((Get-VaultItem $root) -isnot [IO.DirectoryInfo]) { throw "Selected wiki vault is missing: '$root'." }
    if ($Kind -eq 'Work') { Assert-WorkDestination $root }
    $id = Get-VaultId $root $Kind
    if ($id -cne $settings["${prefix}VaultId"]) { throw "Selected wiki vault identity changed: '$root'. Use /pw-config to attach it explicitly." }
    return [pscustomobject]@{ VaultRoot = $root; VaultId = $id }
}

function Get-ApprovedWorkVault {
    if (-not ($WorkScopeApproved -and $ExpectedVaultRoot -and $ExpectedVaultId)) {
        throw 'Work wiki access requires explicit approved processing and retention in the selected work vault.'
    }
    $vault = Get-CurrentVault 'Work'
    if ($vault.VaultId -cne $ExpectedVaultId -or -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison)) {
        throw 'The selected work vault is not the approved destination. Stop before any work reads or writes.'
    }
    return $vault
}

function Get-BoundWikiVault {
    $vault = if ($Scope -eq 'Work') { Get-ApprovedWorkVault } else { Get-CurrentVault }
    if ($vault.VaultId -cne $ExpectedVaultId -or -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison)) {
        throw 'The selected wiki vault changed after destination selection. No changes were made.'
    }
    return $vault
}

function Get-VaultProposal([string]$Path, [string]$Kind, $Settings) {
    $prefix = $Kind.ToLowerInvariant()
    $selected = if ($Settings) { $Settings["${prefix}Root"] }
    $other = if ($Settings) {
        if ($Kind -eq 'Work') { $Settings['personalRoot'] } else { $Settings['workRoot'] }
    }
    if (-not $Path) {
        if ($Kind -eq 'Work') { throw 'Supply an explicit work vault path. There is no default work vault.' }
        if ($selected) { throw 'Supply the new vault path explicitly when a personal wiki is already selected.' }
        $Path = $defaultRoot
    }
    $root = Resolve-LocalPath $Path
    Assert-SeparatePath $root $configRoot
    if ($other) { Assert-SeparatePath $root $other }
    if ($selected -and -not $root.Equals($selected, $pathComparison)) { Assert-SeparatePath $root $selected }
    $item = Get-VaultItem $root
    if ($item -and $item -isnot [IO.DirectoryInfo]) { throw "Vault root is not a directory: '$root'." }
    if ($Kind -eq 'Work') { Assert-WorkDestination $root }
    if ($item -and (Get-ChildItem -LiteralPath $root -Force | Select-Object -First 1)) {
        return [pscustomobject]@{ Mode = 'Attach'; VaultRoot = $root; VaultId = Get-VaultId $root $Kind }
    }
    if ($selected -and $root.Equals($selected, $pathComparison)) {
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

function ConvertTo-WikiInstant($Value, [TimeZoneInfo]$Zone) {
    if ($Value -is [datetime] -and $Value.Kind -ne [DateTimeKind]::Unspecified) {
        return [DateTimeOffset]::new($Value)
    }
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $styles = [Globalization.DateTimeStyles]::None
    $instant = [DateTimeOffset]::MinValue
    if ($Value -is [string] -and $Value -match '^\d{4}-\d{2}-\d{2}T.+(?:Z|[+-]\d{2}:\d{2})$' -and
        [DateTimeOffset]::TryParse($Value, $culture, $styles, [ref]$instant)) {
        return $instant
    }
    $local = [datetime]::MinValue
    $formats = [string[]]@('yyyy-MM-dd', 'yyyy-MM-ddTHH:mm', 'yyyy-MM-ddTHH:mm:ss', 'yyyy-MM-ddTHH:mm:ss.FFFFFFF')
    if ($Zone -and [datetime]::TryParseExact($Value, $formats, $culture, $styles, [ref]$local) -and
        -not $Zone.IsInvalidTime($local) -and -not $Zone.IsAmbiguousTime($local)) {
        return [DateTimeOffset]::new($local, $Zone.GetUtcOffset($local))
    }
    throw [FormatException]::new('Supply an ISO date/time in the requested zone, or an explicit offset for an ambiguous time.')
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

function Get-WikiVaultKey($Vault) {
    $root = $Vault.VaultRoot
    if ($pathComparison -eq [StringComparison]::OrdinalIgnoreCase) { $root = $root.ToUpperInvariant() }
    return Get-WikiDigest "$root`n$($Vault.VaultId)"
}

function ConvertFrom-WikiText([string]$Text) {
    return [Net.WebUtility]::HtmlDecode(($Text -replace '\\([\\`*_\[\]{}~|#()+=.-])', '$1'))
}

function Get-SearchRecords([string]$Root, [string]$OnlyTopic, [switch]$InboxOnly) {
    $directories = @()
    $topics = if (-not $InboxOnly) { Get-TopicCatalog $Root $OnlyTopic }
    foreach ($topic in $topics) {
        [pscustomobject]@{
            Kind = 'topic'; Path = $topic.Path; Title = ConvertFrom-WikiText $topic.Title
            Text = ConvertFrom-WikiText $topic.Description; Aliases = ConvertFrom-WikiText $topic.Aliases
            Source = ''; Key = $topic.Id
        }
        $directories += [IO.Path]::GetDirectoryName($topic.Path)
    }
    if (-not $OnlyTopic) { $directories += Join-Path $Root 'inbox' }
    foreach ($directory in $directories) {
        Get-SavedDocumentRecords $directory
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
        $haystack = if ($record.Kind -ceq 'document') { "$($record.Title)`n$($record.Text)" }
                    else { @($record.Title, $record.Text, $record.Aliases, $record.Source, $record.Key) -join "`n" }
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
    $result = [ordered]@{
        Kind = $Record.Kind; Title = $Record.Title; Link = ([uri]$Record.Path).AbsoluteUri; Match = $Match
    }
    if ($Record.Kind -ceq 'document') { $result.Locations = Get-SavedDocumentLocations $Record.Path }
    return [pscustomobject]$result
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
        scope = $Scope.ToLowerInvariant(); root = $Vault.VaultRoot; vault = $Vault.VaultId; topic = $OnlyTopic; input = $json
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
        $settings = Get-Settings
        if (-not $settings -or -not $settings["$($Scope.ToLowerInvariant())Root"]) {
            return [pscustomobject]@{
                Status = 'unconfigured'; SettingsPath = $settingsPath; Scope = $Scope
                ProposedRoot = if ($Scope -eq 'Personal') { $defaultRoot }
            }
        }
        $vault = Get-CurrentVault $Scope
        return [pscustomobject]@{
            Status = 'configured'; SettingsPath = $settingsPath; Scope = $Scope; VaultRoot = $vault.VaultRoot; VaultId = $vault.VaultId
            VaultKey = Get-WikiVaultKey $vault
        }
    }
    PreviewConfig { return Get-VaultProposal $VaultPath $Scope (Get-Settings) }
    SetConfig {
        if (-not ($Confirmed -and $VaultPath -and $Mode)) { throw 'Preview an explicit path and confirm its setup or attachment first.' }
        if ($Scope -eq 'Work' -and -not $WorkScopeApproved) { throw 'The work vault destination must be explicitly approved.' }
        $settings = Get-Settings
        if (-not $settings) { $settings = [ordered]@{} }
        $proposal = Get-VaultProposal $VaultPath $Scope $settings
        if ($proposal.Mode -ne $Mode -or ($Mode -eq 'Attach' -and $proposal.VaultId -cne $ExpectedVaultId)) {
            throw 'The vault no longer matches the confirmed proposal. Preview it again.'
        }
        $root = $proposal.VaultRoot
        $id = $proposal.VaultId
        if ($Mode -eq 'Setup') {
            $id = [guid]::NewGuid().ToString('N')
            foreach ($directory in @('topics', 'inbox')) { [void][IO.Directory]::CreateDirectory((Join-Path $root $directory)) }
            Write-NewWikiFile (Join-Path $root ".$($Scope.ToLowerInvariant())-wiki") "$id`n"
        }
        [void][IO.Directory]::CreateDirectory($configRoot)
        $prefix = $Scope.ToLowerInvariant()
        $settings["${prefix}Root"] = $root
        $settings["${prefix}VaultId"] = $id
        $json = $settings | ConvertTo-Json
        Set-WikiFile $settingsPath "$json`n"
        return [pscustomobject]@{ Status = 'configured'; VaultRoot = $root; VaultId = $id }
    }
    ListTopics {
        $vault = if ($Scope -eq 'Work') { Get-ApprovedWorkVault } else { Get-CurrentVault }
        return Get-TopicCatalog $vault.VaultRoot
    }
    NewTopic {
        $vault = if ($Scope -eq 'Work') { Get-ApprovedWorkVault } else { Get-CurrentVault }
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
    SaveDocument {
        $vault = Get-BoundWikiVault
        if (-not ($TopicId -or $Inbox)) {
            . (Join-Path $PSScriptRoot 'ProjectRouting.ps1')
            $destination = Resolve-DocumentDestination $vault.VaultRoot $SourceCheckout
            if ($destination.Status -ne 'matched') { return $destination }
            $vault = Get-BoundWikiVault
            $TopicId = $destination.TopicId
        }
        . (Join-Path $PSScriptRoot 'DocumentCapture.ps1')
        return Save-WikiDocument $vault.VaultRoot
    }
    { $_ -in @('GetTopicRepositories', 'SetTopicRepositories') } {
        $vault = Get-BoundWikiVault
        if (-not $TopicId) { throw 'Choose an existing wiki topic before managing its repositories.' }
        $topic = Get-TopicCatalog $vault.VaultRoot $TopicId
        . (Join-Path $PSScriptRoot 'ProjectRouting.ps1')
        if ($Action -eq 'SetTopicRepositories') {
            if (-not $PSBoundParameters.ContainsKey('Repository')) { throw 'Supply the complete repository list; use an explicit empty array to clear it.' }
            Set-TopicRepositories $topic $Repository
        }
        return [pscustomobject]@{ TopicId = $topic.Id; Repositories = @(Get-TopicRepositories $topic) }
    }
    { $_ -in @('Search', 'PrepareDeeperSearch', 'ResolveDeeperSearch') } {
        $vault = if ($Scope -eq 'Work') { Get-ApprovedWorkVault } else { Get-CurrentVault }
        . (Join-Path $PSScriptRoot 'DocumentCapture.ps1')
        $text = ($Query -replace '\s+', ' ').Trim()
        if (-not $text -or $text.Length -gt 256) { throw 'Supply a wiki search query of 1 to 256 characters.' }
        if ($Action -eq 'ResolveDeeperSearch' -and
            (-not $ExpectedInputId -or -not $PSBoundParameters.ContainsKey('MatchIds'))) {
            throw 'Supply the prepared search input ID and explicit result IDs, or an explicit empty array.'
        }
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
    { $_ -in @('PrepareTeamsIntake', 'PrepareTeamsLinks', 'ReceiveTeamsLinks', 'WriteTeamsTasks', 'ReportScheduledTeamsCoverage') } {
        if ($Scope -ne 'Work') { throw 'Teams intake requires the explicitly approved work wiki scope.' }
        $vault = Get-ApprovedWorkVault
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        . (Join-Path $PSScriptRoot 'TeamsIntake.ps1')
        $sources = @(Get-TeamsCollectionCoverage $DeniedTeamsSource)
        if ($Action -eq 'PrepareTeamsIntake') { return [pscustomobject]@{ Sources = $sources } }
        if ($Action -eq 'ReportScheduledTeamsCoverage') {
            if (-not $ApprovedTeamsSources -or -not (Test-WorkId $ExpectedAccountId)) {
                throw 'Scheduled Teams reporting requires separately approved sources and the approved work account ID.'
            }
            return [pscustomobject]@{
                Status = 'blocked'; CheckpointAdvanced = $false
                Sources = @($sources | Where-Object { $_.Source -cin $ApprovedTeamsSources } | Select-Object Source, Status, Reason)
            }
        }
        if (-not $TeamsSource) { throw 'Choose the unavailable Teams source before submitting message links.' }
        $source = $sources | Where-Object Source -CEQ $TeamsSource
        if ($source.Status -ceq 'denied') { return $source }
        $batch = New-TeamsLinkBatch $vault $ExpectedAccountId $TeamsSource $MessageLinks
        if ($Action -eq 'PrepareTeamsLinks') { return $batch }
        if ($batch.InputId -cne $ExpectedInputId) { throw 'The approved account, source or selected Teams links changed. No results were admitted.' }
        $receipt = Read-TeamsLinkResults $batch $ObservationJson
        if ($Action -eq 'ReceiveTeamsLinks') { return $receipt }
        if ($DueDate -and $batch.Targets.Count -ne 1) { throw 'A user-supplied due date must apply to one exact selected Teams message.' }
        $vault = Get-ApprovedWorkVault
        $receipt | Add-Member -NotePropertyName Tasks -NotePropertyValue @(
            foreach ($outcome in $receipt.Outcomes) {
                if ($outcome.Message) { Write-TeamsReviewTask $vault $outcome.Message $DueDate $TimeZone }
            }
        )
        return $receipt
    }
    { $_ -in @('PrepareWorkIntake', 'ScreenWorkCalendar', 'ReceiveWorkIntake', 'WriteMeetingRecords') } {
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        $window = Get-WorkWindow
        if ($Action -eq 'PrepareWorkIntake') { return $window }
        if ($ExpectedWindowId -cne $window.WindowId) { throw 'The work window or approved destination changed. Stop before any further work reads or writes.' }
        $calendar = Read-WorkCalendar $window $CalendarJson
        if ($Action -eq 'ScreenWorkCalendar' -or $calendar.Status -notin @('complete', 'incomplete')) { return $calendar }
        . (Join-Path $PSScriptRoot 'MeetingRecords.ps1')
        return Invoke-WorkMeetingWrite $window {
            $current = Get-WorkWindow
            if ($ExpectedWindowId -cne $current.WindowId) { throw 'The approved work destination changed before updating meeting records.' }
            if ($Action -eq 'WriteMeetingRecords') {
                if ($SelectIds -or $DismissIds -or $ExpectedReviewId) { throw 'Complete attendance review separately before filing meeting records.' }
                $intake = Save-WorkIntake $current $calendar $ObservationJson -InspectOnly
                $candidate = $intake.Candidates | Where-Object Id -CEQ $CandidateId
                if (-not $candidate -or $candidate.State -ne 'eligible') {
                    throw 'Only an eligible occurrence with available artifacts can be filed.'
                }
                return Write-WorkMeetingRecords $current.VaultRoot $candidate $calendar.AccountId $TopicId $RecordJson
            }
            return Save-WorkIntake $current $calendar $ObservationJson $SelectIds $ExpectedReviewId -Dismissal $DismissIds
        }
    }
    { $_ -in @('PrepareScheduledSync', 'ScreenScheduledCalendar', 'InspectScheduledEvidence', 'CompleteScheduledSync') } {
        if ($SelectIds -or $DismissIds -or $ExpectedReviewId) { throw 'Scheduled work cannot make review decisions.' }
        if ($From -or $Until) { throw 'The scheduled visit determines its own bounded window.' }
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        . (Join-Path $PSScriptRoot 'MeetingRecords.ps1')
        . (Join-Path $PSScriptRoot 'ScheduledSync.ps1')
        return Invoke-ScheduledWorkSync
    }
    { $_ -in @('ListTasks', 'ShowMorningBrief', 'WriteMorningBrief') } {
        . (Join-Path $PSScriptRoot 'Tasks.ps1')
        return Invoke-WikiTasks
    }
    WikiOverview {
        . (Join-Path $PSScriptRoot 'DocumentCapture.ps1')
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        . (Join-Path $PSScriptRoot 'MeetingRecords.ps1')
        . (Join-Path $PSScriptRoot 'Tasks.ps1')
        . (Join-Path $PSScriptRoot 'WikiOverview.ps1')
        try { return Invoke-WikiOverview }
        catch {
            [Console]::Error.WriteLine($_.Exception.Message)
            exit 1
        }
    }
}
