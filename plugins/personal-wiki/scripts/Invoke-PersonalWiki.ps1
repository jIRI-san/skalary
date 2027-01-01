#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('ShowConfig', 'PreviewConfig', 'SetConfig', 'ListMeetingRules', 'PreviewMeetingRule',
        'AddMeetingRule', 'EditMeetingRule', 'PauseMeetingRule', 'ResumeMeetingRule',
        'ListTopics', 'NewTopic', 'InspectCapture', 'PrepareCaptureRouting', 'Capture',
        'InspectInbox', 'MoveInboxNote', 'OpenPersonalWiki',
        'SaveDocument', 'GetTopicRepositories', 'SetTopicRepositories',
        'Search', 'PrepareDeeperSearch', 'ResolveDeeperSearch', 'PrepareWorkIntake', 'ScreenWorkCalendar', 'ReceiveWorkIntake',
        'PrepareTeamsIntake', 'PrepareTeamsLinks', 'ReceiveTeamsLinks', 'WriteTeamsTasks', 'ReportScheduledTeamsCoverage',
        'WriteMeetingRecords', 'PrepareScheduledSync', 'ScreenScheduledCalendar', 'InspectScheduledEvidence', 'CompleteScheduledSync',
        'ListTasks', 'ShowMorningBrief', 'WriteMorningBrief', 'WikiOverview')]
    [string]$Action,
    [string]$VaultPath,
    # Legacy scope names remain accepted but no longer select separate storage or features.
    [ValidateSet('Wiki', 'Personal', 'Work')][string]$Scope = 'Wiki',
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
    [string]$NoteId,
    [string]$VaultKey,
    [string]$ProjectId,
    [string[]]$TopicPath = @(),
    [string]$NewTopicTitle,
    [string]$EvidenceId,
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
    [ValidateSet('Add', 'Edit', 'Pause', 'Resume')][string]$RuleChange = 'Add',
    [string]$RuleId,
    [string]$RulePrompt,
    [switch]$MeetingRulesApproved,
    [string]$MeetingRuleResultsJson,
    [string]$AsOf
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$encoding = [Text.UTF8Encoding]::new($false, $true)
$pathComparison = if ($IsWindows -or $IsMacOS) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
$documentPattern = '^doc-[a-f0-9]{64}$'
$topicPattern = '^topic-(?<slug>[a-z0-9-]{1,48})-[a-f0-9]{8}$'
$maxTopicDepth = 4
$referencePattern = '^ref-(?:[a-z0-9-]{1,48}-)?(?<digest>[a-f0-9]{64})\.md$'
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

function Get-WindowsWikiReparseTag([string]$Path) {
    if (-not ('Skalary.PersonalWiki.WindowsReparsePoint' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;

namespace Skalary.PersonalWiki
{
    public static class WindowsReparsePoint
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        private struct FindData
        {
            public FileAttributes Attributes;
            public FILETIME CreationTime, LastAccessTime, LastWriteTime;
            public uint FileSizeHigh, FileSizeLow, ReparseTag, Reserved;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
            public string FileName;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)]
            public string AlternateFileName;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern IntPtr FindFirstFileW(string path, out FindData data);

        [DllImport("kernel32.dll", ExactSpelling = true, SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool FindClose(IntPtr handle);

        public static uint ReadTag(string path)
        {
            var handle = FindFirstFileW(@"\\?\" + path, out var data);
            if (handle == new IntPtr(-1) || !FindClose(handle))
                throw new Win32Exception(Marshal.GetLastWin32Error());

            return (data.Attributes & FileAttributes.ReparsePoint) != 0 ? data.ReparseTag : 0;
        }
    }
}
'@
    }
    return [Skalary.PersonalWiki.WindowsReparsePoint]::ReadTag($Path)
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
    # Only Cloud Files placeholders (including tags CLOUD_1 through CLOUD_F) are not treated as links.
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
        (-not $IsWindows -or ((Get-WindowsWikiReparseTag $Path) -band 0xFFFF0FFFu) -ne 0x9000001Au)) {
        throw "Linked wiki path is not allowed: '$Path'."
    }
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
        (-not $settings.Contains('vaultRoot') -and -not $settings.Contains('personalRoot') -and -not $settings.Contains('workRoot'))) {
        throw "Invalid wiki selection in '$settingsPath'."
    }
    foreach ($kind in @('vault', 'personal', 'work')) {
        $rootKey = "${kind}Root"
        $idKey = if ($kind -eq 'vault') { 'vaultId' } else { "${kind}VaultId" }
        if (-not $settings.Contains($rootKey) -and -not $settings.Contains($idKey)) { continue }
        if ($settings[$rootKey] -isnot [string] -or $settings[$idKey] -isnot [string] -or
            $settings[$idKey] -cnotmatch $idPattern) {
            throw "Invalid $kind wiki selection in '$settingsPath'."
        }
        $settings[$rootKey] = Resolve-LocalPath $settings[$rootKey]
        Assert-SeparatePath $settings[$rootKey] $configRoot
    }
    return $settings
}

function Get-SelectedWiki($Settings) {
    if (-not $Settings) { return }
    if ($Settings['vaultRoot']) {
        return [pscustomobject]@{ VaultRoot = $Settings['vaultRoot']; VaultId = $Settings['vaultId'] }
    }
    if ($Settings['personalRoot'] -and $Settings['workRoot']) {
        throw "Two legacy wiki vaults are configured: '$($Settings['personalRoot'])' and '$($Settings['workRoot'])'. Use /pw-config attach <folder> to choose one. Existing files will not be merged or moved."
    }
    $prefix = if ($Settings['personalRoot']) { 'personal' } else { 'work' }
    return [pscustomobject]@{ VaultRoot = $Settings["${prefix}Root"]; VaultId = $Settings["${prefix}VaultId"] }
}

function Get-VaultId([string]$Root) {
    $ids = @(@(foreach ($name in @('.wiki', '.personal-wiki', '.work-wiki')) {
        $marker = Get-VaultItem (Join-Path $Root $name)
        if (-not $marker) { continue }
        if ($marker -isnot [IO.FileInfo] -or $marker.Length -gt 64) { throw "Invalid wiki vault marker: '$($marker.FullName)'." }
        $value = [IO.File]::ReadAllText($marker.FullName, $encoding).Trim()
        if ($value -cnotmatch $idPattern) { throw "Invalid wiki vault marker: '$($marker.FullName)'." }
        $value
    }) | Select-Object -Unique)
    if ($ids.Count -ne 1) { throw "Unrecognized or conflicting wiki vault markers: '$Root'." }
    foreach ($directory in @('topics', 'inbox')) {
        if ((Get-VaultItem (Join-Path $Root $directory)) -isnot [IO.DirectoryInfo]) {
            throw "Wiki vault '$Root' is missing its '$directory' folder."
        }
    }
    return $ids[0]
}

function Get-CurrentVault {
    $selection = Get-SelectedWiki (Get-Settings)
    if (-not $selection) { throw 'No wiki is selected. Use /pw-config first.' }
    $root = $selection.VaultRoot
    if ((Get-VaultItem $root) -isnot [IO.DirectoryInfo]) { throw "Selected wiki vault is missing: '$root'." }
    $id = Get-VaultId $root
    if ($id -cne $selection.VaultId) { throw "Selected wiki vault identity changed: '$root'. Use /pw-config to attach it explicitly." }
    return [pscustomobject]@{ VaultRoot = $root; VaultId = $id }
}

function Get-ApprovedWorkVault {
    if (-not ($WorkScopeApproved -and $ExpectedVaultRoot -and $ExpectedVaultId)) {
        throw 'Work provider intake requires explicit approved processing and retention in the selected wiki.'
    }
    $vault = Get-CurrentVault
    if ($vault.VaultId -cne $ExpectedVaultId -or -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison)) {
        throw 'The selected wiki is not the approved destination. Stop before any work reads or writes.'
    }
    return $vault
}

function Get-BoundWikiVault {
    $vault = Get-CurrentVault
    if ($vault.VaultId -cne $ExpectedVaultId -or -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison)) {
        throw 'The selected wiki vault changed after destination selection. No changes were made.'
    }
    return $vault
}

function Get-VaultProposal([string]$Path, $Settings) {
    $selectedRoots = @(if ($Settings) {
        foreach ($name in 'vaultRoot', 'personalRoot', 'workRoot') {
            if ($Settings[$name]) { $Settings[$name] }
        }
    })
    if (-not $Path) {
        if ($Settings) { throw 'Supply the vault path explicitly when a wiki is already selected.' }
        $Path = $defaultRoot
    }
    $root = Resolve-LocalPath $Path
    Assert-SeparatePath $root $configRoot
    $isSelected = $false
    foreach ($selected in $selectedRoots) {
        if ($root.Equals($selected, $pathComparison)) { $isSelected = $true }
        else { Assert-SeparatePath $root $selected }
    }
    $item = Get-VaultItem $root
    if ($item -and $item -isnot [IO.DirectoryInfo]) { throw "Vault root is not a directory: '$root'." }
    if ($item -and (Get-ChildItem -LiteralPath $root -Force | Select-Object -First 1)) {
        return [pscustomobject]@{ Mode = 'Attach'; VaultRoot = $root; VaultId = Get-VaultId $root }
    }
    if ($isSelected) {
        throw "The selected vault is missing or empty: '$root'. Choose another root or restore it."
    }
    return [pscustomobject]@{ Mode = 'Setup'; VaultRoot = $root; VaultId = $null }
}

function Write-NewWikiFile([string]$Path, [string]$Content, [Text.Encoding]$FileEncoding = $encoding) {
    $file = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
    try {
        $preamble = $FileEncoding.GetPreamble()
        if ($preamble.Length) { $file.Write($preamble, 0, $preamble.Length) }
        $bytes = $FileEncoding.GetBytes($Content)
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

function Set-WikiFile([string]$Path, [string]$Content, [Text.Encoding]$FileEncoding = $encoding,
    [scriptblock]$BeforeReplace, [switch]$NoClobber) {
    $temporary = Join-Path ([IO.Path]::GetDirectoryName($Path)) ('.pw-' + [guid]::NewGuid().ToString('N') + '.tmp')
    Write-NewWikiFile $temporary $Content $FileEncoding
    try {
        if ($BeforeReplace) { & $BeforeReplace }
        [IO.File]::Move($temporary, $Path, (-not $NoClobber))
    }
    finally { if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) } }
}

function Read-WikiTextSnapshot([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $reader = [IO.StreamReader]::new([IO.MemoryStream]::new($bytes), $encoding, $true)
    try {
        $text = $reader.ReadToEnd()
        $format = $reader.CurrentEncoding
        [pscustomobject]@{
            Text = $text; Encoding = $format
            CanRewrite = [Convert]::ToBase64String($bytes) -ceq
                [Convert]::ToBase64String([byte[]]($format.GetPreamble() + $format.GetBytes($text)))
            Revision = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)).ToLowerInvariant()
        }
    }
    finally { $reader.Dispose() }
}

function ConvertTo-WikiSingleLineText([string]$Text) {
    return ($Text -replace '[\s\p{Cc}]+', ' ').Trim()
}

function ConvertTo-WikiText([string]$Text, [int]$Limit) {
    $text = ConvertTo-WikiSingleLineText $Text
    if ($text.Length -gt $Limit) { throw "Wiki text must be at most $Limit characters." }
    $text = $text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
    return ($text -replace '([\\`*_\[\]{}~|#()])', '\$1') -replace '^(-|\+|=)', '\$1' `
        -replace '^(\d{1,9})(\.)(?= |$)', '$1\$2'
}

function Read-WikiPageHeader([IO.TextReader]$Reader, [switch]$Reference) {
    $heading = $Reader.ReadLine()
    if ($heading -cnotlike '# *' -or $null -eq $Reader.ReadLine()) { return }
    $marker = if ($Reference) { '^\[Source\]\(<(.+)>\)$' } else { '^(?i:Aliases):(.*)$' }
    $limit = if ($Reference) { 1000 } else { 300 }
    $lines = [Collections.Generic.List[string]]::new()
    while ($lines.Count -le ($limit + 2) -and $null -ne ($line = $Reader.ReadLine())) {
        if ($lines.Count -ge 2 -and [string]::IsNullOrWhiteSpace($lines[-1]) -and $line -cmatch $marker) {
            $lines.RemoveAt($lines.Count - 1)
            return [pscustomobject]@{
                Title = $heading.Substring(2); Detail = $lines -join "`n"; DetailLineCount = $lines.Count
                Metadata = $Matches[1]; ParentLine = if (-not $Reference) { $Reader.ReadLine() }
            }
        }
        $lines.Add($line)
    }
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
        $reader = [IO.File]::OpenText($page.FullName)
        try { $header = Read-WikiPageHeader $reader }
        finally { $reader.Dispose() }
        if (-not $header -or $null -eq $header.ParentLine) {
            throw "Invalid wiki topic header: '$($page.FullName)'."
        }
        $parentId = if ($header.ParentLine -like 'Parent:*') {
            $parent = $header.ParentLine.Substring(7).Trim()
            if ($parent -cnotmatch $topicPattern) { throw "Invalid wiki topic parent: '$($page.FullName)'." }
            $parent
        }
        [pscustomobject]@{
            Id = $folder.Name; Title = $header.Title
            Description = $header.Detail; Aliases = $header.Metadata.Trim()
            ParentId = $parentId; Path = $page.FullName
        }
    }
}

function Get-TopicLineage($TopicsById, [string]$Id) {
    if ($Id -cnotmatch $topicPattern) { throw 'Invalid wiki topic ID.' }
    $lineage = @()
    for ($current = $Id; $current; $current = $topic.ParentId) {
        if ($lineage.Count -ge $maxTopicDepth) { throw "Wiki topic '$Id' exceeds $maxTopicDepth levels or has a parent cycle." }
        $topic = $TopicsById[$current]
        if (-not $topic) { throw "Wiki topic '$current' was not found." }
        $lineage = @($topic) + $lineage
    }
    return $lineage
}

function Get-WikiTopicIndex([string]$Root) {
    $topics = @{}
    foreach ($topic in Get-TopicCatalog $Root) { $topics[$topic.Id] = $topic }
    return $topics
}

function Get-WikiProjectRoot($TopicsById, [string]$Id) {
    if (-not $Id) { throw 'Supply an existing project root ID.' }
    $lineage = @(Get-TopicLineage $TopicsById $Id)
    if ($lineage.Count -ne 1) { throw 'Select an existing project root.' }
    return $lineage[0]
}

function Get-WikiProjectTopics($TopicsById, [string]$Id) {
    foreach ($topic in $TopicsById.Values) {
        if (@(Get-TopicLineage $TopicsById $topic.Id)[0].Id -ceq $Id) { $topic }
    }
}

function ConvertTo-WikiTopicName([string]$Name) {
    $heading = ConvertTo-WikiText $Name 120
    if (-not $heading) { throw 'Every topic path segment must have a name.' }
    return ConvertFrom-WikiText $heading
}

function ConvertTo-WikiTopicPath([string[]]$PathNames, [switch]$ChildPath) {
    if ($ChildPath -and (-not $PathNames -or $PathNames.Count -ge $maxTopicDepth)) {
        throw "Supply one to $($maxTopicDepth - 1) child names; the project counts as the first topic level."
    }
    if (-not $PathNames -or $PathNames.Count -gt $maxTopicDepth) {
        throw "Supply one to $maxTopicDepth names for an explicit topic path."
    }
    foreach ($name in $PathNames) {
        ConvertTo-WikiTopicName $name
    }
}

function Find-WikiTopicChild($TopicsById, [string]$ParentId, [string]$Name) {
    foreach ($topic in $TopicsById.Values) {
        if ("$($topic.ParentId)" -cne "$ParentId") { continue }
        foreach ($label in @($topic.Title) + @($topic.Aliases -split ',')) {
            if ((ConvertFrom-WikiText $label).Trim() -ieq $Name) { $topic; break }
        }
    }
}

function New-WikiTopic([string]$Root, [string]$Name, [string]$Detail, [string[]]$TopicAliases, [string]$ParentId) {
    $heading = ConvertTo-WikiText $Name 120
    if (-not $heading) { throw 'Supply a topic title.' }
    if ($TopicAliases.Count -gt 8) { throw 'Supply up to eight topic aliases.' }
    $descriptionLine = ConvertTo-WikiText $Detail 300
    $aliasLine = ($TopicAliases | ForEach-Object { ConvertTo-WikiText $_ 80 }) -join ', '
    $parentLine = if ($ParentId) { "Parent: $ParentId" }
    $slug = ($Name.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $slug) { $slug = 'untitled' }
    $slug = $slug.Substring(0, [Math]::Min(48, $slug.Length))
    $id = 'topic-' + $slug + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $folder = Join-Path $Root 'topics' $id
    if (Get-VaultItem $folder) { throw "Topic ID collision: '$id'." }
    [void][IO.Directory]::CreateDirectory($folder)
    $page = Join-Path $folder 'index.md'
    Write-NewWikiFile $page "# $heading`n`n$descriptionLine`n`nAliases: $aliasLine`n$parentLine`n## References`n"
    return [pscustomobject]@{ Status = 'created'; Id = $id; Path = $page }
}

function Get-OrCreateWikiTopicPath($Vault, $TopicsById, [string[]]$Names, [scriptblock]$CheckBinding, $ParentTopic,
    [string]$RequiredTopicId) {
    $current = $ParentTopic
    $parentId = if ($current) { $current.Id }
    $index = 0
    for (; $index -lt $Names.Count; $index++) {
        $matches = @(Find-WikiTopicChild $TopicsById $parentId $Names[$index])
        if ($matches.Count -gt 1) {
            $parentLabel = if ($parentId) { $parentId } else { 'wiki root' }
            throw "Ambiguous topic path segment '$($Names[$index])' under '$parentLabel'."
        }
        if (-not $matches) { break }
        $current = $matches[0]
        $parentId = $current.Id
    }
    if ($RequiredTopicId -and ($index -lt $Names.Count -or $current.Id -cne $RequiredTopicId)) {
        throw "The explicit path conflicts with the saved review topic '$RequiredTopicId'. Use the saved topic or change it in review."
    }
    if ($index -eq $Names.Count) {
        return [pscustomobject]@{ Status = 'existing'; Id = $current.Id; Path = $current.Path }
    }
    $null = & $CheckBinding
    for (; $index -lt $Names.Count; $index++) {
        $current = New-WikiTopic $Vault.VaultRoot $Names[$index] '' @() $parentId
        $parentId = $current.Id
    }
    return $current
}

function Get-BoundCaptureVault {
    $current = Get-CurrentVault
    if ($current.VaultId -cne $ExpectedVaultId -or -not $current.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison)) {
        throw 'The selected wiki vault changed after capture inspection. No note was written.'
    }
    return $current
}

function Invoke-PersonalWikiWrite($Vault, [scriptblock]$Apply) {
    $mutex = [Threading.Mutex]::new($false, "skalary-personal-wiki-capture-$(Get-WikiVaultKey $Vault)")
    try {
        try { $acquired = $mutex.WaitOne(0) }
        catch [Threading.AbandonedMutexException] {
            $mutex.ReleaseMutex()
            throw 'An earlier wiki write was interrupted. Inspect the selected vault before retrying.'
        }
        if (-not $acquired) { throw 'Another wiki write is active. Inspect the selected vault before retrying.' }
        try { & $Apply }
        finally { $mutex.ReleaseMutex() }
    }
    finally { $mutex.Dispose() }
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

function Get-WikiReferenceName([string]$Digest, [string]$DestinationId) {
    if (-not $DestinationId) { return "ref-$Digest.md" }
    if ($DestinationId -cnotmatch $topicPattern) { throw 'Invalid wiki topic ID.' }
    return "ref-$($Matches['slug'])-$Digest.md"
}

function Find-WikiCaptureFile([string]$Directory, [string]$Name) {
    $note = Get-VaultItem (Join-Path $Directory $Name)
    if ($Name -cmatch '^ref-([a-f0-9]{64})\.md$') {
        $alternates = @(Get-ChildItem -LiteralPath $Directory -Force -Filter "ref-*-$($Matches[1]).md" |
                Where-Object Name -CMatch $referencePattern)
        if ($alternates.Count -gt 1 -or ($note -and $alternates)) {
            throw "Multiple wiki notes match '$Name' in '$Directory'."
        }
        if ($alternates) { $note = Get-VaultItem $alternates[0].FullName }
    }
    if ($note -and $note -isnot [IO.FileInfo]) { throw "Capture path is not a file: '$($note.FullName)'." }
    return $note
}

function Get-ExistingCapture([string]$Root, [string]$Name) {
    $folders = @(Get-Item -LiteralPath (Join-Path $Root 'inbox'))
    $folders += @(Get-ChildItem -LiteralPath (Join-Path $Root 'topics') -Force |
            Where-Object { $_.Name -cmatch $topicPattern })
    foreach ($folder in $folders) {
        $note = Find-WikiCaptureFile $folder.FullName $Name
        if ($note) { return [pscustomobject]@{ Status = 'duplicate'; Path = $note.FullName } }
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

function Read-WikiReference([string]$Path) {
    $file = Get-VaultItem $Path
    if ($file -isnot [IO.FileInfo]) { throw "Wiki note is not a file: '$Path'." }
    if ($file.Name -cnotmatch $referencePattern) { throw "Invalid wiki note name: '$Path'." }
    $key = "ref-$($Matches['digest'])"
    $reader = [IO.File]::OpenText($file.FullName)
    try { $header = Read-WikiPageHeader $reader -Reference }
    finally { $reader.Dispose() }
    if (-not $header -or -not $header.Detail.Trim()) {
        throw "Invalid wiki note header or source: '$Path'."
    }
    [pscustomobject]@{
        Kind = 'note'; Path = $Path; Title = ConvertFrom-WikiText $header.Title
        Text = ConvertFrom-WikiText $header.Detail; Aliases = ''
        Source = [Net.WebUtility]::HtmlDecode($header.Metadata); Key = $key
    }
}

function Get-BoundPersonalVault([string]$Key) {
    $vault = Get-CurrentVault
    if ($Key -cne (Get-WikiVaultKey $vault)) {
        throw 'The selected wiki vault changed. Refresh before continuing.'
    }
    return $vault
}

function Move-WikiInboxNote([string]$Key, [string]$Id, [string]$DestinationId, [string[]]$Names) {
    if ($Id -cnotmatch '^ref-[a-f0-9]{64}$' -or (-not $Names -and $DestinationId -cnotmatch $topicPattern)) {
        if ($Names) { throw 'Select a saved Inbox reference.' }
        throw 'Select a saved Inbox reference and an existing destination topic.'
    }
    $vault = Get-BoundPersonalVault $Key
    return Invoke-PersonalWikiWrite $vault {
        $current = Get-BoundPersonalVault $Key
        $root = $current.VaultRoot
        $identityName = "$Id.md"
        $inboxNote = Find-WikiCaptureFile (Join-Path $root 'inbox') $identityName
        if (-not $inboxNote) { throw 'The note is no longer in Inbox.' }
        $source = $inboxNote.FullName
        $reference = Read-WikiReference $source
        $url = Resolve-SourceUrl $reference.Source
        $digest = Get-WikiDigest $url
        if ($Id -cne "ref-$digest") { throw 'The Inbox note does not match its saved source.' }
        $topicsById = Get-WikiTopicIndex $root
        $topic = if ($Names) {
            Get-OrCreateWikiTopicPath $current $topicsById $Names { Get-BoundPersonalVault $Key }
        }
        else { @(Get-TopicLineage $topicsById $DestinationId)[-1] }
        $destinationId = $topic.Id
        $directory = [IO.Path]::GetDirectoryName($topic.Path)
        if (Find-WikiCaptureFile $directory $identityName) {
            throw 'A note with that source already exists in the destination. Nothing was moved.'
        }
        $name = Get-WikiReferenceName $digest $DestinationId
        $destination = Join-Path $directory $name
        $page = [IO.File]::ReadAllText($topic.Path, $encoding)
        $hostName = ([uri]$url).IdnHost
        $null = Get-BoundPersonalVault $Key
        [IO.File]::Move($source, $destination)
        try {
            if (-not $page.Contains("](<$name>)", [StringComparison]::Ordinal)) {
                Set-WikiFile $topic.Path ($page.TrimEnd("`r", "`n") + "`n`n- [$hostName](<$name>)`n")
            }
        }
        catch [IO.IOException], [UnauthorizedAccessException] {
            try { [IO.File]::Move($destination, $source) }
            catch [IO.IOException], [UnauthorizedAccessException] {
                throw "The note moved to topic '$DestinationId', but its index update and the return to Inbox both failed: $($_.Exception.Message)"
            }
            throw "The topic index could not be updated. The note was returned to Inbox: $($_.Exception.Message)"
        }
        [pscustomobject]@{ Status = 'moved'; TopicId = $DestinationId; NoteId = $Id; Path = $destination }
    }
}

function Open-PersonalWikiInCode([string]$Key, [scriptblock]$SelectFile) {
    $vault = Get-BoundPersonalVault $Key
    $target = if ($SelectFile) { & $SelectFile $vault.VaultRoot }
    $cli = Get-Command code -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $launcher = if ($cli) {
        if ($IsWindows -and [IO.Path]::GetExtension($cli.Source) -ine '.exe') {
            # Use the installed executable rather than passing a vault path through a batch shell.
            Join-Path (Split-Path -Parent (Split-Path -Parent $cli.Source)) 'Code.exe'
        } else { $cli.Source }
    }
    if (-not $launcher -or -not (Test-Path -LiteralPath $launcher -PathType Leaf)) {
        if ($SelectFile) { throw "VS Code's 'code' launcher is unavailable. Open the Markdown file from the selected wiki in VS Code." }
        throw "VS Code's 'code' launcher is unavailable. Open the selected wiki with File > Open Folder."
    }
    $null = Get-BoundPersonalVault $Key
    $launch = [Diagnostics.ProcessStartInfo]::new()
    $launch.FileName = $launcher
    $launch.UseShellExecute = $IsWindows
    if ($SelectFile) {
        $launch.ArgumentList.Add('--reuse-window')
        $launch.ArgumentList.Add($target.FullName)
    } else {
        $launch.ArgumentList.Add('--new-window')
        $launch.ArgumentList.Add($vault.VaultRoot)
    }
    $process = [Diagnostics.Process]::Start($launch)
    if (-not $process) { throw 'The VS Code launch request was not accepted.' }
    try {
        if ($process.WaitForExit(250) -and $process.ExitCode -ne 0) {
            throw "The VS Code launch request failed (exit $($process.ExitCode))."
        }
    }
    finally { $process.Dispose() }
    return [pscustomobject]@{ Status = 'requested'; VaultRoot = $vault.VaultRoot }
}

function Get-WikiCaptureSummaries($Vault, [string]$Project, $ProjectTopics, [string]$Source, [string]$Draft) {
    $limit = 12
    $files = @(foreach ($topic in $ProjectTopics) {
        $directory = [IO.Path]::GetDirectoryName($topic.Path)
        foreach ($entry in Get-ChildItem -LiteralPath $directory -Force -Filter 'ref-*.md') {
            if ($entry.Name -cmatch $referencePattern) {
                [pscustomobject]@{ TopicId = $topic.Id; File = $entry }
            }
        }
    })
    $recent = $files | Sort-Object @{ Expression = { $_.File.LastWriteTimeUtc }; Descending = $true }, { $_.File.FullName } |
        Select-Object -First $limit
    $vaultKey = Get-WikiVaultKey $Vault
    $summaries = @(foreach ($entry in $recent) {
        $note = Read-WikiReference $entry.File.FullName
        $canonical = Resolve-SourceUrl $note.Source
        if ($note.Key -cne "ref-$(Get-WikiDigest $canonical)" -or $canonical -ceq $Source) {
            throw "Saved capture '$($note.Key)' is not distinct, canonical capture evidence."
        }
        if ($note.Text.Length -gt 1000) { throw "Saved capture '$($note.Key)' has an oversized summary." }
        $identity = ConvertTo-Json -InputObject @($vaultKey, $Project, $Source, $Draft, $entry.TopicId, $note.Key, $note.Text) -Compress
        [pscustomobject]@{ Id = Get-WikiDigest $identity; TopicId = $entry.TopicId; Summary = $note.Text }
    })
    return [pscustomobject]@{ Summaries = $summaries; SummariesCapped = $files.Count -gt $limit }
}

function New-InferredWikiCaptureTopic($Vault, $TopicsById, [string]$Source, [string]$Draft) {
    $lineage = @(Get-TopicLineage $TopicsById $TopicId)
    if ($lineage[0].Id -cne $ProjectId) { throw 'The inferred topic parent is outside the selected project.' }
    if ($lineage.Count -ge $maxTopicDepth) { throw "Wiki topics are limited to $maxTopicDepth levels including the project." }
    $name = ConvertTo-WikiTopicName $NewTopicTitle
    if (Find-WikiTopicChild $TopicsById $TopicId $name) { throw "A topic with that name or alias already exists under '$TopicId'." }
    if ($EvidenceId -cnotmatch '^[a-f0-9]{64}$') { throw 'Select one distinct saved capture from the prepared project summaries.' }
    $topics = @(Get-WikiProjectTopics $TopicsById $ProjectId)
    $prepared = Get-WikiCaptureSummaries $Vault $ProjectId $topics $Source $Draft
    if (-not ($prepared.Summaries | Where-Object Id -CEQ $EvidenceId)) {
        throw 'Saved capture evidence is stale or outside the prepared project summaries. No topic or note was written.'
    }
    $null = Get-BoundCaptureVault
    return New-WikiTopic $Vault.VaultRoot $name '' @() $TopicId
}

function Get-WikiReferenceRecords([string]$Directory) {
    foreach ($file in Get-ChildItem -LiteralPath $Directory -Force -Filter 'ref-*.md') {
        if ($file.Name -cmatch $referencePattern) { Read-WikiReference $file.FullName }
    }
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
        Get-WikiReferenceRecords $directory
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

function Get-LocalSearchHits([object[]]$Ranked, [string]$Text) {
    $hits = @($Ranked | Where-Object Score -GT 0)
    $node = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $node) {
        return [pscustomobject]@{ Mode = 'plain'; PlainReason = 'node-unavailable'; Hits = $hits }
    }
    $version = & $node.Source --version
    if ($LASTEXITCODE -ne 0 -or "$version" -notmatch '^v(\d+)\.\d+\.\d+(?:-.*)?$') {
        throw 'Could not determine the Node.js version for wiki search.'
    }
    if ([int]$Matches[1] -lt 18) {
        return [pscustomobject]@{ Mode = 'plain'; PlainReason = 'node-unsupported'; Hits = $hits }
    }
    $packet = @{
        query = $Text
        records = @(foreach ($row in $Ranked) {
            if ($row.Record.Kind -ceq 'document') { $row.Record | Select-Object Title, Text }
            else { $row.Record | Select-Object Title, Text, Aliases, Source, Key }
        })
    } | ConvertTo-Json -Depth 5 -Compress
    $OutputEncoding = $encoding
    $output = $packet | & $node.Source (Join-Path $PSScriptRoot 'Search-Wiki.mjs')
    if ($LASTEXITCODE -ne 0) { throw 'Fuzzy wiki search failed. No plain-search fallback was applied.' }
    $indices = ConvertFrom-Json -InputObject ($output -join "`n") -NoEnumerate
    if ($indices -isnot [array]) { throw 'Invalid fuzzy wiki search results.' }
    $seen = [Collections.Generic.HashSet[int]]::new()
    foreach ($index in $indices) {
        if (($index -isnot [int] -and $index -isnot [long]) -or
            $index -lt 0 -or $index -ge $Ranked.Count -or -not $seen.Add([int]$index)) {
            throw 'Invalid fuzzy wiki search result index.'
        }
        $row = $Ranked[$index]
        if ($row.Score -eq 0) {
            $row.Match = 'fuzzy'
            $hits += $row
        }
    }
    return [pscustomobject]@{ Mode = 'fuzzy'; PlainReason = $null; Hits = $hits }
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
        scope = 'wiki'; root = $Vault.VaultRoot; vault = $Vault.VaultId; topic = $OnlyTopic; input = $json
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
        if (-not $settings) {
            return [pscustomobject]@{
                Status = 'unconfigured'; SettingsPath = $settingsPath; Scope = 'Wiki'
                ProposedRoot = $defaultRoot
            }
        }
        $vault = Get-CurrentVault
        return [pscustomobject]@{
            Status = 'configured'; SettingsPath = $settingsPath; Scope = 'Wiki'; VaultRoot = $vault.VaultRoot; VaultId = $vault.VaultId
            VaultKey = Get-WikiVaultKey $vault
        }
    }
    PreviewConfig { return Get-VaultProposal $VaultPath (Get-Settings) }
    SetConfig {
        if (-not ($Confirmed -and $VaultPath -and $Mode)) { throw 'Preview an explicit path and confirm its setup or attachment first.' }
        $settings = Get-Settings
        if (-not $settings) { $settings = [ordered]@{} }
        $proposal = Get-VaultProposal $VaultPath $settings
        if ($proposal.Mode -ne $Mode -or ($Mode -eq 'Attach' -and $proposal.VaultId -cne $ExpectedVaultId)) {
            throw 'The vault no longer matches the confirmed proposal. Preview it again.'
        }
        $root = $proposal.VaultRoot
        $id = $proposal.VaultId
        if ($Mode -eq 'Setup') {
            $id = [guid]::NewGuid().ToString('N')
            foreach ($directory in @('topics', 'inbox')) { [void][IO.Directory]::CreateDirectory((Join-Path $root $directory)) }
            Write-NewWikiFile (Join-Path $root '.wiki') "$id`n"
        }
        [void][IO.Directory]::CreateDirectory($configRoot)
        $settings = [ordered]@{ vaultRoot = $root; vaultId = $id }
        $json = $settings | ConvertTo-Json
        Set-WikiFile $settingsPath "$json`n"
        return [pscustomobject]@{ Status = 'configured'; VaultRoot = $root; VaultId = $id }
    }
    { $_ -in @('ListMeetingRules', 'PreviewMeetingRule', 'AddMeetingRule', 'EditMeetingRule', 'PauseMeetingRule', 'ResumeMeetingRule') } {
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        . (Join-Path $PSScriptRoot 'MeetingRules.ps1')
        return Invoke-WikiMeetingRuleConfig
    }
    ListTopics {
        $vault = Get-CurrentVault
        return Get-TopicCatalog $vault.VaultRoot
    }
    NewTopic {
        if ($PSBoundParameters.ContainsKey('TopicPath')) {
            if ($Inbox -or $PSBoundParameters.ContainsKey('Title') -or $PSBoundParameters.ContainsKey('Description') -or
                $PSBoundParameters.ContainsKey('Aliases') -or $PSBoundParameters.ContainsKey('TopicId') -or
                $PSBoundParameters.ContainsKey('ProjectId') -or $PSBoundParameters.ContainsKey('NewTopicTitle') -or
                $PSBoundParameters.ContainsKey('EvidenceId')) {
                throw 'An explicit topic path cannot be combined with another topic selector or single-topic metadata.'
            }
            $vault = Get-BoundWikiVault
            $names = @(ConvertTo-WikiTopicPath $TopicPath)
            return Invoke-PersonalWikiWrite $vault {
                $current = Get-BoundWikiVault
                Get-OrCreateWikiTopicPath $current (Get-WikiTopicIndex $current.VaultRoot) $names { Get-BoundWikiVault }
            }
        }
        $vault = Get-CurrentVault
        return New-WikiTopic $vault.VaultRoot $Title $Description $Aliases
    }
    { $_ -in @('InspectInbox', 'MoveInboxNote') } {
        if ($Action -eq 'MoveInboxNote') {
            $names = @(if ($PSBoundParameters.ContainsKey('TopicPath')) {
                if ($Inbox -or $PSBoundParameters.ContainsKey('TopicId') -or $PSBoundParameters.ContainsKey('ProjectId') -or
                    $PSBoundParameters.ContainsKey('NewTopicTitle') -or $PSBoundParameters.ContainsKey('EvidenceId')) {
                    throw 'An explicit topic path cannot be combined with a topic ID, Inbox, project ID or inferred routing evidence.'
                }
                ConvertTo-WikiTopicPath $TopicPath
            })
            return Move-WikiInboxNote $VaultKey $NoteId $TopicId $names
        }
        $vault = Get-CurrentVault
        return [pscustomobject]@{
            VaultKey = Get-WikiVaultKey $vault
            Notes = @(Get-WikiReferenceRecords (Join-Path $vault.VaultRoot 'inbox') |
                Select-Object @{n='Id'; e={$_.Key}}, Title, Source, Text)
            Topics = @(Get-TopicCatalog $vault.VaultRoot | Select-Object Id, ParentId,
                @{n='Title'; e={ConvertFrom-WikiText $_.Title}}, @{n='Aliases'; e={ConvertFrom-WikiText $_.Aliases}})
        }
    }
    OpenPersonalWiki {
        return Open-PersonalWikiInCode $VaultKey
    }
    { $_ -in @('InspectCapture', 'PrepareCaptureRouting', 'Capture') } {
        $vault = if ($Action -eq 'InspectCapture') { Get-CurrentVault } else { Get-BoundCaptureVault }
        $source = Resolve-SourceUrl $Url
        $explicitPath = $PSBoundParameters.ContainsKey('TopicPath')
        $inferredBranch = $PSBoundParameters.ContainsKey('NewTopicTitle') -or $PSBoundParameters.ContainsKey('EvidenceId')
        if ($Action -eq 'Capture' -and $explicitPath -and
            ($Inbox -or $PSBoundParameters.ContainsKey('TopicId') -or $inferredBranch)) {
            throw 'An explicit path cannot be combined with a destination topic ID, Inbox or inferred branch evidence.'
        }
        $hash = Get-WikiDigest $source
        $identityName = Get-WikiReferenceName $hash
        $existing = Get-ExistingCapture $vault.VaultRoot $identityName
        if ($existing) { return $existing }
        if ($Action -eq 'InspectCapture') {
            return [pscustomobject]@{
                Status = 'ready'; SourceUrl = $source; VaultRoot = $vault.VaultRoot; VaultId = $vault.VaultId
                Topics = @(Get-TopicCatalog $vault.VaultRoot)
            }
        }
        if ($Unreadable) {
            if ($Action -ne 'Capture') { throw 'Project routing requires a readable source.' }
            if ($Summary.Trim()) { throw 'An unreadable source cannot supply a summary.' }
            return [pscustomobject]@{ Status = 'unreadable'; SourceUrl = $source; Reason = 'No readable, permitted source evidence; no note was saved.' }
        }
        $summaryLine = ConvertTo-WikiText $Summary 1000
        if (-not $summaryLine) { throw 'Supply a short evidenced summary or report that the source is unreadable.' }
        $projectRoute = $PSBoundParameters.ContainsKey('ProjectId')
        if ($Action -eq 'PrepareCaptureRouting') {
            if ($TopicId -or $explicitPath -or $inferredBranch) { throw 'Prepare routing for one existing project, not a destination proposal.' }
            $index = Get-WikiTopicIndex $vault.VaultRoot
            $project = Get-WikiProjectRoot $index $ProjectId
            $topics = @(Get-WikiProjectTopics $index $project.Id | Sort-Object Title, Id)
            $prepared = Get-WikiCaptureSummaries $vault $project.Id $topics $source $summaryLine
            return [pscustomobject]@{
                Status = 'ready'; ProjectId = $project.Id
                Topics = @($topics | Select-Object Id, ParentId, Title, Description, Aliases)
                Summaries = $prepared.Summaries; SummariesCapped = $prepared.SummariesCapped
            }
        }
        if ($inferredBranch -and -not ($ProjectId -and $TopicId -and $NewTopicTitle -and $EvidenceId)) {
            throw 'An inferred child needs a project root, parent topic, child name and saved capture evidence.'
        }
        if ($projectRoute -and (-not $ProjectId -or -not ($explicitPath -or $TopicId))) {
            throw 'A project route requires a project root ID and a destination topic ID or explicit path.'
        }
        return Invoke-PersonalWikiWrite $vault {
            $current = Get-BoundCaptureVault
            $duplicate = Get-ExistingCapture $current.VaultRoot $identityName
            if ($duplicate) { return $duplicate }
            $destinationId = $TopicId
            $directory = Join-Path $current.VaultRoot 'inbox'
            if ($explicitPath -or $destinationId) {
                $topicsById = Get-WikiTopicIndex $current.VaultRoot
                $topic = if ($explicitPath) {
                    $names = @(ConvertTo-WikiTopicPath $TopicPath -ChildPath:$projectRoute)
                    $project = if ($projectRoute) { Get-WikiProjectRoot $topicsById $ProjectId }
                    Get-OrCreateWikiTopicPath $current $topicsById $names { Get-BoundCaptureVault } $project
                }
                elseif ($inferredBranch) {
                    $null = Get-WikiProjectRoot $topicsById $ProjectId
                    New-InferredWikiCaptureTopic $current $topicsById $source $summaryLine
                }
                else {
                    $lineage = @(Get-TopicLineage $topicsById $destinationId)
                    if ($projectRoute -and $lineage[0].Id -cne $ProjectId) {
                        throw 'The destination topic is outside the selected project.'
                    }
                    $lineage[-1]
                }
                $destinationId = $topic.Id
                $topicPage = Get-VaultItem $topic.Path
                if ($topicPage -isnot [IO.FileInfo]) { throw "Wiki topic '$destinationId' is no longer available." }
                $directory = [IO.Path]::GetDirectoryName($topicPage.FullName)
                $topicText = [IO.File]::ReadAllText($topicPage.FullName, $encoding)
            }
            $name = Get-WikiReferenceName $hash $destinationId
            $note = Join-Path $directory $name
            $hostName = ([uri]$source).IdnHost
            $topicLink = if ($destinationId) { "`n[Topic](<index.md>)`n" } else { '' }
            $sourceLink = $source.Replace('&', '&amp;')
            $null = Get-BoundCaptureVault
            Write-NewWikiFile $note "# $hostName`n`n$summaryLine`n`n[Source](<$sourceLink>)`n$topicLink"
            if ($destinationId) {
                Set-WikiFile $topicPage.FullName ($topicText.TrimEnd("`r", "`n") + "`n`n- [$hostName](<$name>)`n")
            }
            return [pscustomobject]@{ Status = $(if ($destinationId) { 'filed' } else { 'inbox' }); TopicId = $destinationId; Path = $note }
        }
    }
    SaveDocument {
        $vault = Get-BoundWikiVault
        $names = @(if ($PSBoundParameters.ContainsKey('TopicPath')) {
            if ($Inbox -or $PSBoundParameters.ContainsKey('TopicId') -or $PSBoundParameters.ContainsKey('ProjectId') -or
                $PSBoundParameters.ContainsKey('NewTopicTitle') -or $PSBoundParameters.ContainsKey('EvidenceId')) {
                throw 'An explicit topic path cannot be combined with a topic ID, Inbox, project ID or inferred routing evidence.'
            }
            ConvertTo-WikiTopicPath $TopicPath
        })
        if (-not ($names -or $TopicId -or $Inbox)) {
            . (Join-Path $PSScriptRoot 'ProjectRouting.ps1')
            $destination = Resolve-DocumentDestination $vault.VaultRoot $SourceCheckout
            if ($destination.Status -ne 'matched') { return $destination }
            $TopicId = $destination.TopicId
        }
        . (Join-Path $PSScriptRoot 'DocumentCapture.ps1')
        return Invoke-PersonalWikiWrite $vault {
            $current = Get-BoundWikiVault
            Save-WikiDocument $current $names
        }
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
        $vault = if ($ExpectedVaultRoot -or $ExpectedVaultId) { Get-BoundWikiVault } else { Get-CurrentVault }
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
            $search = Get-LocalSearchHits $ranked $text
            $hits = @($search.Hits)
            $links = @($hits | Select-Object -First 20 | ForEach-Object { New-SearchLink $_.Record $_.Match })
            return [pscustomobject]@{
                Mode = $search.Mode; PlainReason = $search.PlainReason
                Status = $(if ($hits.Count) { 'matched' } else { 'no-match' })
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
        if ($DueDate -and ($batch.Targets.Count + $batch.Unresolved.Count) -ne 1) {
            throw 'A user-supplied due date must apply to one exact selected Teams message.'
        }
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
        $names = @(if ($Action -eq 'WriteMeetingRecords' -and $PSBoundParameters.ContainsKey('TopicPath')) {
            if ($Inbox -or $PSBoundParameters.ContainsKey('TopicId') -or $PSBoundParameters.ContainsKey('ProjectId') -or
                $PSBoundParameters.ContainsKey('NewTopicTitle') -or $PSBoundParameters.ContainsKey('EvidenceId') -or
                $PSBoundParameters.ContainsKey('RoutingJson')) {
                throw 'An explicit meeting topic path cannot be combined with another destination or routing selector.'
            }
            ConvertTo-WikiTopicPath $TopicPath
        })
        $checkWindow = {
            $bound = Get-WorkWindow
            if ($ExpectedWindowId -cne $bound.WindowId) { throw 'The approved work destination changed before updating meeting records.' }
            return $bound
        }
        return Invoke-WorkMeetingWrite $window {
            $current = & $checkWindow
            if ($Action -eq 'WriteMeetingRecords') {
                if ($SelectIds -or $DismissIds -or $ExpectedReviewId) { throw 'Complete attendance review separately before filing meeting records.' }
                $intake = Save-WorkIntake $current $calendar $ObservationJson -InspectOnly
                $candidate = $intake.Candidates | Where-Object Id -CEQ $CandidateId
                if (-not $candidate -or $candidate.State -ne 'eligible') {
                    throw 'Only an eligible occurrence with available artifacts can be filed.'
                }
                if ($names) {
                    # Manual hierarchy writes take the meeting lock before the wiki writer lock.
                    return Invoke-PersonalWikiWrite $current {
                        $bound = & $checkWindow
                        Write-WorkMeetingRecords $bound.VaultRoot $candidate $calendar.AccountId -Json $RecordJson `
                            -TopicNames $names -CheckBinding $checkWindow
                    }
                }
                return Write-WorkMeetingRecords $current.VaultRoot $candidate $calendar.AccountId $TopicId $RecordJson
            }
            return Save-WorkIntake $current $calendar $ObservationJson $SelectIds $ExpectedReviewId -Dismissal $DismissIds
        }
    }
    { $_ -in @('PrepareScheduledSync', 'ScreenScheduledCalendar', 'InspectScheduledEvidence', 'CompleteScheduledSync') } {
        if ($PSBoundParameters.ContainsKey('TopicPath')) { throw 'Named topic paths are only for manual meeting filing.' }
        if ($SelectIds -or $DismissIds -or $ExpectedReviewId) { throw 'Scheduled work cannot make review decisions.' }
        if ($From -or $Until) { throw 'The scheduled visit determines its own bounded window.' }
        . (Join-Path $PSScriptRoot 'WorkIntake.ps1')
        . (Join-Path $PSScriptRoot 'MeetingRecords.ps1')
        . (Join-Path $PSScriptRoot 'MeetingRules.ps1')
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
