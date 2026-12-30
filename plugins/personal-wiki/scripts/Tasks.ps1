#requires -Version 7.0

function Get-WikiTaskClock([string]$When, [string]$ZoneId, [switch]$ForWrite) {
    $zone = if ($ZoneId) { [TimeZoneInfo]::FindSystemTimeZoneById($ZoneId) } else { [TimeZoneInfo]::Local }
    if ($When -match '^\d{4}-\d{2}-\d{2}$' -and -not $ForWrite) {
        $day = [datetime]::ParseExact($When, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        return [pscustomobject]@{ Day = $day; TimeZone = $zone.Id; Instant = $null }
    }
    $instant = if ($When) { ConvertTo-WikiInstant $When } else { [DateTimeOffset]::UtcNow }
    $local = [TimeZoneInfo]::ConvertTime($instant, $zone)
    return [pscustomobject]@{ Day = $local.Date; TimeZone = $zone.Id; Instant = $local }
}

function Read-WikiTaskLists([string]$Root) {
    $directory = Get-VaultItem (Join-Path $Root 'tasks')
    if (-not $directory) { return }
    if ($directory -isnot [IO.DirectoryInfo]) { throw 'The wiki task path is not a directory.' }
    foreach ($entry in Get-ChildItem -LiteralPath $directory.FullName -Filter '*.md' -Force) {
        if ($entry.Extension -ine '.md') { continue }
        $file = Get-VaultItem $entry.FullName
        if ($file -isnot [IO.FileInfo]) { throw "The wiki task list is not a regular file: '$($entry.FullName)'." }
        $line = 0
        foreach ($row in [IO.File]::ReadAllLines($file.FullName, $encoding)) {
            $line++
            if ($row -cnotmatch '^- \[ \](?:[ \t]+(?<body>.*))?$') { continue }
            $body = ([string]$Matches['body']).Trim() -creplace ' \[Meeting\]\(<\.\./topics/topic-[a-z0-9-]{1,48}-[a-f0-9]{8}/meeting-[a-f0-9]{64}\.md>\)$', ''
            $due = $null
            if ($body -cmatch '(?<!\\)\(Due:') {
                $parsed = [datetime]::MinValue
                if ($body -cnotmatch '^(?<text>.*?)[ \t]+\(Due: (?<date>\d{4}-\d{2}-\d{2})\)$' -or
                    -not [datetime]::TryParseExact($Matches.date, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture,
                        [Globalization.DateTimeStyles]::None, [ref]$parsed)) {
                    throw "Invalid task deadline in '$($file.FullName)' at line ${line}. Use (Due: YYYY-MM-DD)."
                }
                $due = $Matches.date
                $body = $Matches.text
            }
            if (-not $body.Trim()) { throw "Empty task in '$($file.FullName)' at line $line." }
            [pscustomobject]@{ Text = ConvertFrom-WikiText $body; DueDate = $due; Path = $file.FullName; Line = $line }
        }
    }
}

function Get-WikiTaskProjection([string]$Root, $Clock) {
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $day = $Clock.Day.ToString('yyyy-MM-dd', $culture)
    $weekday = ([int]$Clock.Day.DayOfWeek + 6) % 7
    $friday = $Clock.Day.AddDays(4 - $weekday).ToString('yyyy-MM-dd', $culture)
    $groups = [ordered]@{
        Overdue = [Collections.Generic.List[object]]::new()
        Today = [Collections.Generic.List[object]]::new()
        LaterThisWeek = [Collections.Generic.List[object]]::new()
        Undated = [Collections.Generic.List[object]]::new()
    }
    foreach ($task in Read-WikiTaskLists $Root | Sort-Object DueDate, Path, Line) {
        if (-not $task.DueDate) { $groups.Undated.Add($task) }
        elseif ([string]::CompareOrdinal($task.DueDate, $day) -lt 0) { $groups.Overdue.Add($task) }
        elseif ($task.DueDate -ceq $day) { $groups.Today.Add($task) }
        elseif ([string]::CompareOrdinal($task.DueDate, $friday) -le 0) { $groups.LaterThisWeek.Add($task) }
    }
    $view = [ordered]@{ Status = 'ready'; AsOf = $day; TimeZone = $Clock.TimeZone; Through = $friday }
    foreach ($group in $groups.Keys) { $view[$group] = $groups[$group].ToArray() }
    return [pscustomobject]$view
}

function Get-WikiMorningBriefFile([string]$Path) {
    $file = Get-VaultItem $Path
    if ($file -and $file -isnot [IO.FileInfo]) { throw "The dated morning brief is not a regular file: '$Path'." }
    return $file
}

function Read-WikiMorningBrief([IO.FileInfo]$File, [string]$LookupDate, [string]$LookupTimeZone, [switch]$IncludeText) {
    $result = [pscustomobject]@{
        Status = 'missing'; LookupDate = $LookupDate; LookupTimeZone = $LookupTimeZone
        AsOf = $null; TimeZone = $null; GeneratedAt = $null; Path = $null
    }
    if (-not $File) { return $result }
    if ($IncludeText -and $File.Length -gt 65536) { throw 'The dated morning brief exceeds the 64 KiB overview limit.' }

    $reader = [IO.StreamReader]::new($File.FullName, $encoding, $true)
    try {
        $heading = $reader.ReadLine()
        [void]$reader.ReadLine()
        $saved = $reader.ReadLine()
        $generated = $reader.ReadLine()
        if ($IncludeText) { $body = $reader.ReadToEnd() }
    }
    finally { $reader.Dispose() }
    $invalid = "Invalid saved morning brief metadata: '$($File.FullName)'."
    if ($heading -cne "# Morning brief: $LookupDate" -or
        $saved -cnotmatch '^As of: (?<date>\d{4}-\d{2}-\d{2}) \((?<zone>.+)\)$' -or $Matches.date -cne $LookupDate) {
        throw $invalid
    }
    $zoneId = $Matches.zone
    try { $zone = [TimeZoneInfo]::FindSystemTimeZoneById($zoneId) }
    catch [TimeZoneNotFoundException], [InvalidTimeZoneException] { throw $invalid }
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $instant = [DateTimeOffset]::MinValue
    if ($generated -cnotmatch '^Generated at: (?<timestamp>.+)$' -or
        -not [DateTimeOffset]::TryParseExact($Matches.timestamp, 'o', $culture, [Globalization.DateTimeStyles]::None, [ref]$instant)) {
        throw $invalid
    }
    $local = [TimeZoneInfo]::ConvertTime($instant, $zone)
    if ($local.Offset -ne $instant.Offset -or $local.ToString('yyyy-MM-dd', $culture) -cne $LookupDate) { throw $invalid }

    $result.Status = 'found'
    $result.AsOf = $local.ToString('yyyy-MM-dd', $culture)
    $result.TimeZone = $zoneId
    $result.GeneratedAt = $instant.ToString('o', $culture)
    $result.Path = $File.FullName
    if ($IncludeText) { $result | Add-Member -NotePropertyName Text -NotePropertyValue $body.Trim() }
    return $result
}

function Invoke-WikiTasks {
    $write = $Action -eq 'WriteMorningBrief'
    $vault = if ($Scope -eq 'Work') { Get-ApprovedWorkVault } else { Get-CurrentVault }
    if ($write -and ($vault.VaultId -cne $ExpectedVaultId -or
        -not $vault.VaultRoot.Equals($ExpectedVaultRoot, $pathComparison))) {
        throw 'The selected wiki vault is not the approved morning brief destination.'
    }
    $clock = Get-WikiTaskClock $AsOf $TimeZone -ForWrite:$write
    if ($Action -eq 'ListTasks') { return Get-WikiTaskProjection $vault.VaultRoot $clock }
    $day = $clock.Day.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
    $directory = Join-Path $vault.VaultRoot 'briefs'
    $path = Join-Path $directory "$day.md"
    $file = Get-WikiMorningBriefFile $path
    if (-not $write) { return Read-WikiMorningBrief $file $day $clock.TimeZone }
    if ($clock.Day.DayOfWeek -in @([DayOfWeek]::Saturday, [DayOfWeek]::Sunday)) {
        throw 'Morning briefs are generated only on weekdays in the selected time zone.'
    }
    $view = Get-WikiTaskProjection $vault.VaultRoot $clock
    $labels = [ordered]@{ Overdue = 'Overdue'; Today = 'Due today'; LaterThisWeek = "Later through Friday ($($view.Through))"; Undated = 'Undated' }
    $timestamp = $clock.Instant.ToString('o', [Globalization.CultureInfo]::InvariantCulture)
    $lines = @(
        "# Morning brief: $day", '', "As of: $day ($($clock.TimeZone))", "Generated at: $timestamp"
        foreach ($bucket in $labels.Keys) {
            '', "## $($labels[$bucket])", ''
            if (-not $view.$bucket.Count) { 'None.'; continue }
            foreach ($task in $view.$bucket) {
                $description = ConvertTo-WikiText $task.Text ([int]::MaxValue)
                $due = if ($task.DueDate) { " (Due: $($task.DueDate))" } else { '' }
                $source = [uri]::EscapeDataString([IO.Path]::GetFileName($task.Path))
                "- $description$due [Task list](<../tasks/$source>)"
            }
        }
    )
    [void][IO.Directory]::CreateDirectory($directory)
    $content = ($lines -join "`n") + "`n"
    $status = 'unchanged'
    if (-not $file -or [IO.File]::ReadAllText($path, $encoding) -cne $content) {
        Set-WikiFile $path $content
        $status = 'written'
    }
    return [pscustomobject]@{ Status = $status; AsOf = $day; TimeZone = $clock.TimeZone; GeneratedAt = $timestamp; Path = $path }
}
