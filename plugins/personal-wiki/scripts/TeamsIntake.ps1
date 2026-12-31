#requires -Version 7.0

function Get-TeamsCollectionCoverage([string[]]$DeniedSources) {
    foreach ($source in 'saved', 'reminders') {
        if ($source -cin $DeniedSources) {
            [pscustomobject]@{ Source = $source; Status = 'denied'; Choices = @(); Reason = 'Read not permitted; no link fallback.' }
        }
        else {
            [pscustomobject]@{
                Source = $source; Status = 'unsupported'
                Choices = @('exact-links', 'retry-later', 'cancel')
                Reason = 'No supported Work IQ 3.7.3 collection read was verified for this source.'
            }
        }
    }
}

function Get-TeamsMessageTarget($Link) {
    if (-not (Test-WorkSourceLink $Link)) { return }
    $uri = [uri]$Link
    if ($uri.IdnHost -notin @('teams.microsoft.com', 'teams.cloud.microsoft') -or -not $uri.IsDefaultPort -or
        $uri.Fragment -or $uri.AbsolutePath -cnotmatch '^/l/message/([^/]+)/([^/]+)$') { return }
    $container = [uri]::UnescapeDataString($Matches[1])
    $messageId = [uri]::UnescapeDataString($Matches[2])
    if ($container -cnotmatch '^19:[a-zA-Z0-9._-]{1,300}@[a-zA-Z0-9.]{1,40}$' -or
        $messageId -cnotmatch '^[a-zA-Z0-9_-]{1,128}$') { return }
    $parameters = @{}
    if ($uri.Query) {
        foreach ($item in $uri.Query.Substring(1).Split('&')) {
            $parts = $item.Split('=', 2)
            $key = $parts[0]
            if ($parts.Count -ne 2 -or $key -cnotin @('groupId', 'tenantId', 'parentMessageId', 'teamName',
                    'channelName', 'createdTime', 'context', 'ngc', 'allowXTenantAccess') -or
                $parameters.ContainsKey($key)) { return }
            $parameters[$key] = [uri]::UnescapeDataString($parts[1])
        }
    }
    $guidFormat = '^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    if ($parameters.ContainsKey('tenantId') -and $parameters.tenantId -notmatch $guidFormat) { return }
    if ($parameters.ContainsKey('parentMessageId') -and $parameters.parentMessageId -cne $messageId) { return }
    if ($parameters.ContainsKey('context') -and $parameters.context -cnotmatch '^\{\s*"contextType"\s*:\s*"chat"\s*\}$') { return }
    $containerSegment = [uri]::EscapeDataString($container)
    $messageSegment = [uri]::EscapeDataString($messageId)
    $teamId = $null
    if ($parameters.ContainsKey('groupId')) {
        if ($parameters.groupId -notmatch $guidFormat -or $container -cnotmatch '@thread\.tacv2$' -or
            $parameters.ContainsKey('context')) { return }
        $kind = 'channel'
        $teamId = $parameters.groupId.ToLowerInvariant()
        $path = "/teams/$teamId/channels/$containerSegment/messages/$messageSegment"
    }
    elseif ($container -cmatch '@(?:thread\.v2|unq\.gbl\.spaces)$') {
        $kind = 'chat'
        $path = "/chats/$containerSegment/messages/$messageSegment"
    }
    else { return }
    $tenantId = if ($parameters.ContainsKey('tenantId')) { $parameters.tenantId.ToLowerInvariant() }
    return [pscustomobject]@{
        Kind = $kind; TeamId = $teamId; ContainerId = $container; MessageId = $messageId; Path = $path; TenantId = $tenantId
    }
}

function New-TeamsLinkBatch($Vault, [string]$AccountId, [string]$Source, [string[]]$Links) {
    if (-not (Test-WorkId $AccountId)) { throw 'Bind the exact approved authenticated Work IQ profile ID before reading Teams links.' }
    if (-not $Links) { throw 'Supply at least one explicitly selected Teams message link. No read was prepared.' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $selected = @(foreach ($link in $Links) {
        $target = Get-TeamsMessageTarget $link
        if (-not $target) { throw 'A selected link is not a supported exact Teams chat or root channel message URL. No read was prepared.' }
        $identity = if ($target.TenantId) { "$($target.Path)`n$($target.TenantId)" } else { $target.Path }
        if ($seen.Add($identity)) {
            $target | Add-Member -NotePropertyName Id -NotePropertyValue (Get-WikiDigest $identity)
            $target
        }
    })
    $binding = ConvertTo-Json -InputObject @((Get-WikiVaultKey $Vault), $AccountId, $Source, $selected.Id) -Depth 3 -Compress
    $conflicts = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($group in ($selected | Group-Object Path -CaseSensitive)) {
        $tenants = @($group.Group | Where-Object TenantId | ForEach-Object TenantId | Select-Object -Unique)
        if ($tenants.Count -gt 1) { $null = $conflicts.Add($group.Name) }
    }
    $targets = @($selected | Where-Object { -not $conflicts.Contains($_.Path) })
    $unresolved = @(foreach ($target in $selected) {
        if ($conflicts.Contains($target.Path)) {
            [pscustomobject]@{
                TargetId = $target.Id; Path = $target.Path
                Status = 'unverified'; Reason = 'conflicting-tenant-ids'; Message = $null
            }
        }
    })
    return [pscustomobject]@{
        Status = if ($targets.Count) { 'ready' } else { 'unverified' }
        Source = $Source; AccountId = $AccountId
        InputId = Get-WikiDigest $binding; Targets = $targets; Unresolved = $unresolved
    }
}

function Read-TeamsLinkResults($Batch, [string]$Json) {
    $report = $Json | ConvertFrom-Json -AsHashtable -NoEnumerate
    if ($report -isnot [System.Collections.IDictionary] -or $report['accountId'] -isnot [string] -or
        $report.accountId -cne $Batch.AccountId) { throw 'Teams read results do not identify the approved authenticated account.' }
    if ($report['results'] -isnot [array]) { throw 'Supply a JSON array of exact message read results, including when none were returned.' }
    $results = [Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    $ids = @($Batch.Targets | ForEach-Object Id)
    foreach ($entry in $report.results) {
        if ($entry -isnot [System.Collections.IDictionary] -or $entry['targetId'] -isnot [string] -or
            $entry.targetId -cnotin $ids -or $entry['status'] -isnot [string] -or
            $entry.status -cnotin @('available', 'empty', 'unsupported', 'denied', 'unavailable') -or
            -not $results.TryAdd($entry.targetId, $entry)) {
            throw 'Teams read results must identify one outcome per exact selected target.'
        }
    }

    $outcomes = @(foreach ($target in $Batch.Targets) {
        $entry = $null
        $state = if ($results.TryGetValue($target.Id, [ref]$entry)) { $entry.status } else { 'unavailable' }
        $message = $null
        if ($state -ceq 'available') {
            $link = Get-TeamsMessageTarget $entry['webUrl']
            $channel = $entry['channelIdentity']
            $containerMatches = if ($target.Kind -ceq 'chat') {
                $entry['chatId'] -is [string] -and $entry['chatId'] -ceq $target.ContainerId -and -not $channel
            }
            else {
                -not $entry['chatId'] -and $channel -is [System.Collections.IDictionary] -and
                    $channel['teamId'] -is [string] -and $channel['teamId'] -eq $target.TeamId -and
                    $channel['channelId'] -is [string] -and $channel['channelId'] -ceq $target.ContainerId
            }
            if (-not ($entry['id'] -is [string] -and $entry.id -ceq $target.MessageId -and $null -eq $entry['replyToId'] -and $containerMatches -and
                    $link -and $link.Path -ceq $target.Path -and
                    (-not $target.TenantId -or -not $link.TenantId -or $link.TenantId -ceq $target.TenantId))) {
                $state = 'unverified'
            }
            else {
                $message = [pscustomobject]@{
                    Id = Get-WikiDigest "$($Batch.AccountId)`n$($target.Path)"
                    AccountId = $Batch.AccountId; Kind = $target.Kind; TeamId = $target.TeamId
                    ContainerId = $target.ContainerId; MessageId = $entry.id; SourceUrl = $entry.webUrl
                    Source = 'exact-link'; SavedMembership = 'unknown'; ReminderAt = $null
                }
            }
        }
        [pscustomobject]@{ TargetId = $target.Id; Status = $state; Message = $message }
    }) + $Batch.Unresolved
    $states = @($outcomes.Status | Select-Object -Unique)
    $status = if ($states.Count -eq 1 -and $states[0] -ne 'available') { $states[0] }
              elseif (@($states | Where-Object { $_ -cnotin @('available', 'empty') }).Count) { 'partial' }
              else { 'complete' }
    return [pscustomobject]@{ Status = $status; Source = $Batch.Source; Mode = 'exact-links'; Outcomes = $outcomes }
}

function Write-TeamsReviewTask($Vault, $Message, [string]$Date, [string]$ZoneId) {
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $reminder = $Message.ReminderAt
    if ($null -ne $reminder) {
        if ($Message.Source -cne 'native-reminder' -or -not $ZoneId -or $reminder -isnot [string] -or
            $reminder -cnotmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,7})?(?:Z|[+-]\d{2}:\d{2})\z') {
            throw 'A Teams reminder date requires verified native-reminder evidence, its original timestamp with offset and a named time zone.'
        }
        $zone = [TimeZoneInfo]::FindSystemTimeZoneById($ZoneId)
        $local = [TimeZoneInfo]::ConvertTime((ConvertTo-WikiInstant $reminder), $zone)
        $Date = $local.ToString('yyyy-MM-dd', $culture)
    }
    elseif ($Date) {
        $parsed = [datetime]::MinValue
        if (-not [datetime]::TryParseExact($Date, 'yyyy-MM-dd', $culture, [Globalization.DateTimeStyles]::None, [ref]$parsed)) {
            throw 'Supply the chosen Teams task due date as YYYY-MM-DD.'
        }
    }

    $directory = Join-Path $Vault.VaultRoot 'tasks'
    $path = Join-Path $directory "teams-$($Message.Id).md"
    $item = Get-VaultItem $path
    if ($item) {
        if ($item -isnot [IO.FileInfo]) { throw 'The existing Teams task path is not a regular file.' }
        return [pscustomobject]@{ Status = 'existing'; Id = $Message.Id; Path = $path }
    }
    $due = if ($Date) { " (Due: $Date)" } else { '' }
    $metadata = if ($null -ne $reminder) { "`nReminder timestamp: $reminder`n" } else { '' }
    [void][IO.Directory]::CreateDirectory($directory)
    Write-NewWikiFile $path "# Teams message review`n`n[Source](<$($Message.SourceUrl)>)`n$metadata`n- [ ] Review Teams message$due`n"
    return [pscustomobject]@{ Status = 'created'; Id = $Message.Id; Path = $path }
}
