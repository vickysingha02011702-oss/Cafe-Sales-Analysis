param(
    [string]$MarkdownPath = (Join-Path $PSScriptRoot 'Cafe_Sales_Project_Documentation.md'),
    [string]$OutputPath = (Join-Path $PSScriptRoot 'Cafe_Sales_Project_Documentation.docx')
)

$ErrorActionPreference = 'Stop'

function Escape-Xml([string]$Text) {
    [System.Security.SecurityElement]::Escape($Text)
}

$lines = Get-Content -LiteralPath $MarkdownPath
$paragraphs = New-Object System.Collections.Generic.List[string]
$inCode = $false

foreach ($line in $lines) {
    if ($line -match '^```') {
        $inCode = -not $inCode
        continue
    }

    $style = $null
    $text = $line
    if ($inCode) {
        $style = 'Code'
    } elseif ($line -match '^(#{1,3})\s+(.*)$') {
        $level = $Matches[1].Length
        $style = "Heading$level"
        $text = $Matches[2]
    } elseif ($line -match '^[-*]\s+(.*)$') {
        $style = 'ListParagraph'
        $text = "- " + $Matches[1]
    } elseif ($line -match '^\d+\.\s+(.*)$') {
        $style = 'ListParagraph'
        $text = $line
    } elseif ($line -match '^\|') {
        $style = 'TableText'
    }

    $text = $text -replace '`([^`]*)`', '$1'
    $escaped = Escape-Xml $text
    if ([string]::IsNullOrWhiteSpace($text)) {
        $paragraphs.Add('<w:p/>')
    } else {
        $pPr = if ($style) { "<w:pPr><w:pStyle w:val=`"$style`"/></w:pPr>" } else { '' }
        $runStyle = if ($style -eq 'Code') { '<w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas"/><w:sz w:val="18"/></w:rPr>' } else { '' }
        $paragraphs.Add("<w:p>$pPr<w:r>$runStyle<w:t xml:space=`"preserve`">$escaped</w:t></w:r></w:p>")
    }
}

$documentXml = @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    $($paragraphs -join "`n    ")
    <w:sectPr><w:pgSz w:w="12240" w:h="15840"/><w:pgMar w:top="1080" w:right="1080" w:bottom="1080" w:left="1080"/></w:sectPr>
  </w:body>
</w:document>
"@

$stylesXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:rPr><w:rFonts w:ascii="Aptos" w:hAnsi="Aptos"/><w:sz w:val="22"/></w:rPr></w:style>
  <w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:spacing w:before="280" w:after="120"/></w:pPr><w:rPr><w:b/><w:color w:val="197278"/><w:sz w:val="34"/></w:rPr></w:style>
  <w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:spacing w:before="220" w:after="100"/></w:pPr><w:rPr><w:b/><w:color w:val="2E4057"/><w:sz w:val="28"/></w:rPr></w:style>
  <w:style w:type="paragraph" w:styleId="Heading3"><w:name w:val="heading 3"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:spacing w:before="180" w:after="80"/></w:pPr><w:rPr><w:b/><w:sz w:val="24"/></w:rPr></w:style>
  <w:style w:type="paragraph" w:styleId="Code"><w:name w:val="Code"/><w:basedOn w:val="Normal"/><w:pPr><w:shd w:fill="F2F4F7"/><w:ind w:left="240"/><w:spacing w:before="40" w:after="40"/></w:pPr></w:style>
  <w:style w:type="paragraph" w:styleId="ListParagraph"><w:name w:val="List Paragraph"/><w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="360" w:hanging="180"/></w:pPr></w:style>
  <w:style w:type="paragraph" w:styleId="TableText"><w:name w:val="Table Text"/><w:basedOn w:val="Normal"/><w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas"/><w:sz w:val="18"/></w:rPr></w:style>
</w:styles>
'@

$contentTypes = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>
'@

$rootRels = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>
'@

$documentRels = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>
'@

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("cafe-docx-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $temp '_rels'), (Join-Path $temp 'word\_rels') -Force | Out-Null
[System.IO.File]::WriteAllText((Join-Path $temp '[Content_Types].xml'), $contentTypes, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $temp '_rels\.rels'), $rootRels, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $temp 'word\document.xml'), $documentXml, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $temp 'word\styles.xml'), $stylesXml, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText((Join-Path $temp 'word\_rels\document.xml.rels'), $documentRels, [System.Text.UTF8Encoding]::new($false))

if (Test-Path -LiteralPath $OutputPath) { Remove-Item -LiteralPath $OutputPath -Force }
Add-Type -AssemblyName System.IO.Compression
$stream = [System.IO.File]::Open($OutputPath, [System.IO.FileMode]::CreateNew)
$archive = [System.IO.Compression.ZipArchive]::new($stream, [System.IO.Compression.ZipArchiveMode]::Create)
foreach ($file in Get-ChildItem -LiteralPath $temp -Recurse -File) {
    $relative = $file.FullName.Substring($temp.Length + 1).Replace('\', '/')
    $entry = $archive.CreateEntry($relative, [System.IO.Compression.CompressionLevel]::Optimal)
    $entryStream = $entry.Open()
    $fileStream = [System.IO.File]::OpenRead($file.FullName)
    $fileStream.CopyTo($entryStream)
    $fileStream.Dispose()
    $entryStream.Dispose()
}
$archive.Dispose()
$stream.Dispose()
Remove-Item -LiteralPath $temp -Recurse -Force
Write-Output "Created: $OutputPath"
