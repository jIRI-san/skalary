#requires -Version 7.0

function Get-DocumentSource([string]$Path, [string]$Role, [string]$Folder) {
    $local = Resolve-LocalPath $Path
    try {
        $file = Get-VaultItem $local
        if ($file -is [IO.FileInfo]) {
            return [pscustomobject]@{
                Source = $file.FullName; Relative = "$Folder/$($file.Name)"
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

function Save-WikiDocument([string]$Root) {
    if ([bool]$TopicId -eq [bool]$Inbox) { throw 'Choose exactly one existing topic or Inbox before saving.' }
    if ([bool]$DocumentPath -eq (-not [string]::IsNullOrWhiteSpace($Markdown))) {
        throw 'Select exactly one generated original file or conversation explanation.'
    }
    $heading = ConvertTo-WikiText $Title 120
    $summaryLine = ConvertTo-WikiText $Summary 1000
    if (-not ($heading -and $summaryLine)) { throw 'Supply a document title and short summary.' }
    $directory = Join-Path $Root 'inbox'
    if ($TopicId) {
        $topic = Get-TopicCatalog $Root $TopicId
        $directory = [IO.Path]::GetDirectoryName($topic.Path)
    }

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
    $existing = Get-ExistingCapture $Root (Join-Path $name 'guide.md')
    if ($existing) { return Get-DocumentResult 'duplicate' $existing.Path $primary $attachments }

    $bundle = Join-Path $directory $name
    $stage = Join-Path $directory ('.pw-' + [guid]::NewGuid().ToString('N') + '.tmp')
    if (Get-VaultItem $stage) { throw "Document staging path already exists: '$stage'." }
    [void][IO.Directory]::CreateDirectory($stage)
    try {
        foreach ($source in $sources) {
            $copy = Join-Path $stage $source.Relative
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($copy))
            [IO.File]::Copy($source.Source, $copy)
            if ((Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -cne $source.Digest) {
                throw "A declared document input changed during capture: '$($source.Source)'. No document was saved."
            }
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
        if ($TopicId) { $body += "`n[Topic](<../index.md>)`n" }
        Write-NewWikiFile (Join-Path $stage 'guide.md') $body
        [IO.Directory]::Move($stage, $bundle)
    }
    finally {
        if ([IO.Directory]::Exists($stage)) { [IO.Directory]::Delete($stage, $true) }
    }
    if ($TopicId) {
        $topicText = [IO.File]::ReadAllText($topic.Path, $encoding)
        Set-WikiFile $topic.Path ($topicText.TrimEnd("`r", "`n") + "`n`n- [$heading](<$name/guide.md>)`n")
    }
    return Get-DocumentResult 'saved' (Join-Path $bundle 'guide.md') $primary $attachments
}
