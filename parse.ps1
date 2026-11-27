$inputDir  = "C:\Users\Holla\Downloads\haircolorsite\raw"
$outputDir = "C:\Users\Holla\Downloads\haircolorsite\parsed"

if (-not (Test-Path $inputDir)) {
    Write-Host "ERROR: Input directory not found: $inputDir" -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

$allShades  = New-Object System.Collections.ArrayList
$brandsList = New-Object System.Collections.ArrayList

$files = @(Get-ChildItem -Path $inputDir -Filter *.html)
Write-Host "Found $($files.Count) HTML files" -ForegroundColor Cyan

foreach ($file in $files) {
    $fileName = $file.Name
    Write-Host "Processing: $fileName" -ForegroundColor Cyan

    $content = Get-Content $file.FullName -Raw -Encoding UTF8

    # --- File metadata (title + URLs before <section>) ---
    $title = ""
    $urls  = @()
    if ($content -match '(?s)^(.+?)(?=<section class="shades-section")') {
        $meta = $matches[1].Trim()
        $metaLines = @($meta -split "`r?`n" | Where-Object { $_.Trim() -ne "" })
        if ($metaLines.Count -gt 0) {
            $title = $metaLines[0].Trim()
            $urls  = @($metaLines | Select-Object -Skip 1 |
                       ForEach-Object { $_.Trim() } |
                       Where-Object { $_ -match '^https?://' })
        }
    }

    # --- Split into level groups (zero-width lookahead) ---
    $levelSections = @(
        [regex]::Split($content, '(?=<div class="level-group" data-level=")') |
        Where-Object { $_ -match 'data-level="(\d+)"' }
    )

    $fileShades   = New-Object System.Collections.ArrayList
    $productLines = @{}

    foreach ($section in $levelSections) {
        if ($section -notmatch 'data-level="(\d+)"') { continue }
        $level = [int]$matches[1]

        $shadePattern = '(?s)<div class="shade-card" data-reflect="(\d+)"[^>]*>\s*' +
                        '<div class="shade-swatch" style="background-color: (#[0-9a-fA-F]{6});"[^>]*></div>\s*' +
                        '<div class="shade-info"[^>]*>\s*' +
                        '<span class="shade-code"[^>]*>([^<]*)</span>\s*' +
                        '<span class="shade-name"[^>]*>([^<]*)</span>\s*' +
                        '<span class="shade-line"[^>]*>([^<]*)</span>'

        $shadeMatches = [regex]::Matches($section, $shadePattern)

        foreach ($m in $shadeMatches) {
            $reflect = [int]$m.Groups[1].Value
            $hex     = $m.Groups[2].Value
            $code    = $m.Groups[3].Value.Trim()
            $name    = $m.Groups[4].Value.Trim()
            $line    = $m.Groups[5].Value.Trim()

            if ($line -ne "") { $productLines[$line] = $true }

            $shadeObj = [PSCustomObject]@{
                source_file  = $fileName
                brand_title  = $title
                product_line = $line
                level        = $level
                reflect      = $reflect
                shade_code   = $code
                shade_name   = $name
                swatch_hex   = $hex
            }
            $fileShades.Add($shadeObj) | Out-Null
            $allShades.Add($shadeObj)  | Out-Null
        }
    }

    $lineStr = ($productLines.Keys | Sort-Object) -join ", "
    Write-Host "  -> $($fileShades.Count) shades | $($productLines.Keys.Count) line(s): $lineStr" -ForegroundColor Green

    $brandsList.Add([PSCustomObject]@{
        source_file        = $fileName
        brand_title        = $title
        source_urls_pipe   = ($urls -join "|")
        product_lines_pipe = (($productLines.Keys | Sort-Object) -join "|")
        shade_count        = $fileShades.Count
    }) | Out-Null
}

$allShades  | ConvertTo-Json -Depth 10 | Out-File -FilePath "$outputDir\extracted_shades.json"  -Encoding UTF8
$brandsList | ConvertTo-Json -Depth 10 | Out-File -FilePath "$outputDir\extracted_brands.json" -Encoding UTF8

Write-Host "`n========== SUMMARY ==========" -ForegroundColor Cyan
Write-Host "Total shade records: $($allShades.Count)"  -ForegroundColor Yellow
Write-Host "Total brand files:   $($brandsList.Count)" -ForegroundColor Yellow
Write-Host "`nPer-file breakdown:" -ForegroundColor Cyan
$brandsList | ForEach-Object {
    Write-Host ("  {0,-48} {1,5} shades  [{2}]" -f $_.source_file, $_.shade_count, $_.product_lines_pipe)
}
Write-Host "`nOutput files:" -ForegroundColor Cyan
Write-Host "  $outputDir\extracted_shades.json"
Write-Host "  $outputDir\extracted_brands.json"
