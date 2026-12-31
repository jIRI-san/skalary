#requires -Version 7.0

function Get-SavedDocumentRecords([string]$Directory) {
    foreach ($entry in Get-ChildItem -LiteralPath $Directory -Force -Filter 'doc-*') {
        if ($entry.Name -cnotmatch $documentPattern) { continue }
        $note = Get-VaultItem (Join-Path $entry.FullName 'guide.md')
        if ($note -isnot [IO.FileInfo]) { throw "The saved guide is missing in '$($entry.FullName)'." }
        $header = @(Get-Content -LiteralPath $note.FullName -Encoding utf8 -TotalCount 3)
        if ($header.Count -lt 3 -or $header[0] -notlike '# *' -or -not $header[2].Trim()) {
            throw "Invalid saved guide header: '$($note.FullName)'."
        }
        [pscustomobject]@{
            Kind = 'document'; Key = $entry.Name; Path = $note.FullName
            Title = ConvertFrom-WikiText $header[0].Substring(2); Text = ConvertFrom-WikiText $header[2]
        }
    }
}

function Get-SavedDocumentFile($Folder) {
    if ($Folder -isnot [IO.DirectoryInfo]) { throw "Invalid saved document folder: '$Folder'." }
    $entries = @(Get-ChildItem -LiteralPath $Folder.FullName -Force)
    if ($entries.Count -ne 1 -or (Get-VaultItem $entries[0].FullName) -isnot [IO.FileInfo]) {
        throw "Expected one saved file in '$($Folder.FullName)'."
    }
    return $entries[0].FullName
}

function Get-SavedDocumentLocations([string]$Note) {
    $bundle = [IO.Path]::GetDirectoryName($Note)
    $explanation = Get-VaultItem (Join-Path $bundle 'explanation.md')
    $original = Get-VaultItem (Join-Path $bundle 'original')
    $primary = if (-not $original -and $explanation -is [IO.FileInfo]) { $explanation.FullName }
               elseif ($original -and -not $explanation) { Get-SavedDocumentFile $original }
               else { throw "The saved guide '$Note' does not have one original or explanation." }
    $attachments = Get-VaultItem (Join-Path $bundle 'attachments')
    $files = @(if ($attachments) {
        if ($attachments -isnot [IO.DirectoryInfo]) { throw "Invalid saved attachments folder: '$($attachments.FullName)'." }
        foreach ($slot in Get-ChildItem -LiteralPath $attachments.FullName -Force | Sort-Object { $_.Name.Length }, Name) {
            if ($slot.Name -cnotmatch '^[1-9][0-9]*$') { throw "Invalid saved attachment slot: '$($slot.FullName)'." }
            Get-SavedDocumentFile (Get-VaultItem $slot.FullName)
        }
    })
    return [pscustomobject]@{ Document = $primary; Attachments = $files }
}

function Get-DocumentSource([string]$Path, [string]$Role, [string]$Folder) {
    $local = Resolve-LocalPath $Path
    try {
        $file = Get-VaultItem $local -MissingBelowFile
        if ($file -is [IO.FileInfo]) {
            return [pscustomobject]@{
                Source = $file.FullName; Role = $Role; Relative = "$Folder/$($file.Name)"
                Digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
                Issue = $null
            }
        }
        $reason = 'The declared path is missing or is not a file.'
    }
    catch [IO.IOException], [UnauthorizedAccessException] {
        $reason = $_.Exception.Message
    }
    return [pscustomobject]@{ Issue = [pscustomobject]@{ Role = $Role; Path = $local; Reason = $reason } }
}

function Copy-DocumentSource([string]$Source, [string]$Destination, [byte[]]$Buffer) {
    try {
        if ((Get-VaultItem $Source -MissingBelowFile) -isnot [IO.FileInfo]) {
            return 'The declared path disappeared during capture.'
        }
        $reader = [IO.File]::OpenRead($Source)
    }
    catch [IO.IOException], [UnauthorizedAccessException] { return $_.Exception.Message }
    try {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Destination))
        $writer = [IO.File]::Open($Destination, 'CreateNew', 'Write', 'None')
        try {
            while ($true) {
                try { $count = $reader.Read($Buffer, 0, $Buffer.Length) }
                catch [IO.IOException], [UnauthorizedAccessException] { return $_.Exception.Message }
                if ($count -eq 0) { break }
                $writer.Write($Buffer, 0, $count)
            }
        }
        finally { $writer.Dispose() }
    }
    finally { $reader.Dispose() }
}

function ConvertTo-DocumentLink([string]$Relative) {
    return (($Relative -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')
}

function Get-DocumentResult([string]$Status, [string]$Note, [string]$Primary, [string[]]$Attachments) {
    $bundle = [IO.Path]::GetDirectoryName($Note)
    $payload = @(foreach ($relative in @($Primary) + $Attachments) {
        $file = Get-VaultItem (Join-Path $bundle $relative)
        if ($file -isnot [IO.FileInfo]) { throw "The saved bundle is incomplete at '$Note': '$relative' is missing." }
        [pscustomobject]@{ Path = $file.FullName; Link = ConvertTo-DocumentLink $relative }
    })
    return [pscustomobject]@{
        Status = $Status; Path = $Note; Document = $payload[0]
        Attachments = @($payload | Select-Object -Skip 1)
    }
}

function Add-DocumentTopicLink([string]$Directory, [string]$Guide, [string]$Heading) {
    $page = Get-VaultItem (Join-Path $Directory 'index.md')
    if ($page -isnot [IO.FileInfo]) { throw "Topic page is missing: '$Directory'." }
    $link = [IO.Path]::GetRelativePath($Directory, $Guide).Replace('\', '/')
    $space = '[ \t]*(?:(?>\r\n|\r|\n)[ \t]*)?'
    # Titles allow escaped delimiters and line endings, but not blank lines.
    $titleBody = '(?:\\(?:[^\r\n]|(?=[\r\n]))|[^{0}\\\r\n]|(?>\r\n|\r|\n)(?![ \t]*[\r\n]))*'
    $title = '"{0}"|''{1}''|\({2}\)' -f ($titleBody -f '"'), ($titleBody -f "'"), ($titleBody -f '()')
    $pattern = '\]\({0}(?:<(?:\./)?{1}>|(?:\./)?{1})(?:(?=[ \t\r\n]){0}(?:{2}))?{0}\)' -f `
        $space, [regex]::Escape($link), $title
    $snapshot = Read-WikiTextSnapshot $page.FullName
    if ($snapshot.Text -cmatch $pattern) { return }
    if (-not $snapshot.CanRewrite) { throw "Cannot safely update the topic index: '$($page.FullName)'." }

    $guideTitle = Get-Content -LiteralPath $Guide -Encoding utf8 -TotalCount 1
    if ($guideTitle -clike '# *') {
        $label = ConvertFrom-WikiText $guideTitle.Substring(2)
        if ($label.Trim() -and $label.Length -le 120) { $Heading = ConvertTo-WikiText $label 120 }
    }
    $newline = [regex]::Match($snapshot.Text, '\r\n|\n|\r').Value
    if (-not $newline) { $newline = "`n" }
    $separator = if ($snapshot.Text -cmatch '[\r\n]\z') { $newline } else { $newline + $newline }
    $text = $snapshot.Text + "$separator- [$Heading](<$link>)$newline"
    Set-WikiFile $page.FullName $text $snapshot.Encoding -BeforeReplace { $null = Get-BoundWikiVault }
}

function Save-WikiDocument($Vault, [string[]]$Names) {
    if (-not $Names -and [bool]$TopicId -eq [bool]$Inbox) {
        throw 'Choose exactly one existing topic or Inbox before saving.'
    }
    if ([bool]$DocumentPath -eq (-not [string]::IsNullOrWhiteSpace($Markdown))) {
        throw 'Select exactly one generated original file or conversation explanation.'
    }
    $heading = ConvertTo-WikiText $Title 120
    $summaryLine = ConvertTo-WikiText $Summary 1000
    if (-not ($heading -and $summaryLine)) { throw 'Supply a document title and short summary.' }
    $root = $Vault.VaultRoot
    $topic = if ($TopicId) { Get-TopicCatalog $root $TopicId }

    $sources = @(if ($DocumentPath) { Get-DocumentSource $DocumentPath 'original' 'original' }
        for ($i = 0; $i -lt $AttachmentPath.Count; $i++) {
            Get-DocumentSource $AttachmentPath[$i] 'attachment' "attachments/$($i + 1)"
        })
    $issues = @($sources | Where-Object Issue | ForEach-Object Issue)
    if ($issues.Count) {
        return [pscustomobject]@{ Status = 'incomplete'; MissingInputs = $issues; Reason = 'No document was saved.' }
    }

    $primary = 'explanation.md'
    if ($DocumentPath) { $primary = $sources[0].Relative }
    $identity = @(if (-not $DocumentPath) { [ordered]@{ Relative = $primary; Digest = Get-WikiDigest $Markdown } }
        foreach ($source in $sources) { [ordered]@{ Relative = $source.Relative; Digest = $source.Digest } })
    $name = 'doc-' + (Get-WikiDigest (ConvertTo-Json -InputObject $identity -Compress))
    $attachments = @(foreach ($source in $sources) {
        if ($source.Relative -ne $primary) { $source.Relative }
    })
    $existing = Get-ExistingCapture $root (Join-Path $name 'guide.md')
    if ($existing) {
        $result = Get-DocumentResult 'duplicate' $existing.Path $primary $attachments
        $owner = [IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($existing.Path))
        if (-not $owner.Equals((Join-Path $root 'inbox'), $pathComparison)) {
            Add-DocumentTopicLink $owner $existing.Path $heading
        }
        return $result
    }

    if ($Names) {
        $topicsById = Get-WikiTopicIndex $root
        $topic = Get-OrCreateWikiTopicPath $Vault $topicsById $Names { Get-BoundWikiVault }
    }
    $directory = if ($topic) { [IO.Path]::GetDirectoryName($topic.Path) } else { Join-Path $root 'inbox' }
    $bundle = Join-Path $directory $name
    $stage = Join-Path $directory ('.pw-' + [guid]::NewGuid().ToString('N') + '.tmp')
    if (Get-VaultItem $stage) { throw "Document staging path already exists: '$stage'." }
    [void][IO.Directory]::CreateDirectory($stage)
    try {
        $copyIssues = @(if ($sources.Count) {
            $buffer = [byte[]]::new(64KB)
            foreach ($source in $sources) {
                $copy = Join-Path $stage $source.Relative
                $reason = Copy-DocumentSource $source.Source $copy $buffer
                if ($reason) {
                    [pscustomobject]@{ Role = $source.Role; Path = $source.Source; Reason = $reason }
                    continue
                }
                if ((Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -cne $source.Digest) {
                    throw "A declared document input changed during capture: '$($source.Source)'. No document was saved."
                }
            }
        })
        if ($copyIssues.Count) {
            return [pscustomobject]@{ Status = 'incomplete'; MissingInputs = $copyIssues; Reason = 'No document was saved.' }
        }
        if (-not $DocumentPath) { Write-NewWikiFile (Join-Path $stage $primary) $Markdown }
        $primaryLabel = if ($DocumentPath) { 'Original' } else { 'Explanation' }
        $body = "# $heading`n`n$summaryLine`n`n[$primaryLabel](<$(ConvertTo-DocumentLink $primary)>)`n"
        if ($attachments.Count) {
            $body += "`n## Attachments`n"
            foreach ($relative in $attachments) {
                $label = ConvertTo-WikiText ([IO.Path]::GetFileName($relative)) 255
                $body += "`n- [$label](<$(ConvertTo-DocumentLink $relative)>)"
            }
            $body += "`n"
        }
        if ($topic) { $body += "`n[Topic](<../index.md>)`n" }
        Write-NewWikiFile (Join-Path $stage 'guide.md') $body
        $null = Get-BoundWikiVault
        [IO.Directory]::Move($stage, $bundle)
    }
    finally {
        if ([IO.Directory]::Exists($stage)) { [IO.Directory]::Delete($stage, $true) }
    }
    $guide = Join-Path $bundle 'guide.md'
    if ($topic) { Add-DocumentTopicLink $directory $guide $heading }
    return Get-DocumentResult 'saved' $guide $primary $attachments
}
