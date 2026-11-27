$root = "C:\Users\Holla\Downloads\haircolorsite\site"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

Write-Host "Loading data" -ForegroundColor Cyan
$convRaw = [IO.File]::ReadAllText("$root\src\data\shade_conversions.json", [Text.Encoding]::UTF8)
if ($convRaw -match "^\uFEFF") { $convRaw = $convRaw.Substring(1) }
$convs = $convRaw | ConvertFrom-Json
Write-Host ("  Conversion records: {0}" -f ($convs.PSObject.Properties | Measure-Object).Count) -ForegroundColor Green

$shadesRaw = [IO.File]::ReadAllText("$root\src\data\hair_shades.json", [Text.Encoding]::UTF8)
if ($shadesRaw -match "^\uFEFF") { $shadesRaw = $shadesRaw.Substring(1) }
$shades = $shadesRaw | ConvertFrom-Json

$brandsRaw = [IO.File]::ReadAllText("$root\src\data\brand_lines.json", [Text.Encoding]::UTF8)
if ($brandsRaw -match "^\uFEFF") { $brandsRaw = $brandsRaw.Substring(1) }
$brands = $brandsRaw | ConvertFrom-Json

$shadeMap = @{}
foreach ($s in $shades) { $shadeMap[$s.shade_id] = $s }
$lineMap = @{}
foreach ($b in $brands) { $lineMap[$b.product_line] = $b }

$pairsScanned = 0
$warmSrcCount = 0
$coolTgtCount = 0
$warmCoolBoth = 0
$src40Count = 0
$tgtNo40Count = 0
$both40Cond = 0
$trigger3Added = 0
$trigger4Added = 0

foreach ($prop in $convs.PSObject.Properties) {
    $record = $prop.Value
    $source = $shadeMap[$prop.Name]
    if (-not $source) { continue }
    $sourceLine = $lineMap[$source.product_line]
    if (-not $sourceLine) { continue }

    $targetIds = @()
    if ($record.best_match) { $targetIds += $record.best_match }
    if ($record.sections) {
        if ($record.sections.salon) { $targetIds += $record.sections.salon }
        if ($record.sections.diy) { $targetIds += $record.sections.diy }
        if ($record.sections.same_line) { $targetIds += $record.sections.same_line }
        if ($record.sections.cross_tone) { $targetIds += $record.sections.cross_tone }
    }
    $targetIds = @($targetIds | Select-Object -Unique)

    if ($null -eq $record.warnings) {
        $record | Add-Member -NotePropertyName warnings -NotePropertyValue ([PSCustomObject]@{}) -Force
    }

    foreach ($targetId in $targetIds) {
        $pairsScanned++
        if ($record.warnings.PSObject.Properties.Name -contains $targetId) { continue }
        $target = $shadeMap[$targetId]
        if (-not $target) { continue }
        $targetLine = $lineMap[$target.product_line]
        if (-not $targetLine) { continue }

        $sBase = [string]$source.base_pigment_color
        $tBase = [string]$target.base_pigment_color
        $sDev = [string]$sourceLine.recommended_developer
        $tDev = [string]$targetLine.recommended_developer

        $sWarm = $sBase -match "Warm|Beige|Brown"
        $tCool = $tBase -match "Blue|Ash|Green|Silver"
        $s40 = $sDev -match "\b40\b"
        $tHasDigit = $tDev -match "\d"
        $tNo40 = -not ($tDev -match "\b40\b")

        if ($sWarm) { $warmSrcCount++ }
        if ($tCool) { $coolTgtCount++ }
        if ($sWarm -and $tCool) { $warmCoolBoth++ }
        if ($s40) { $src40Count++ }
        if ($tNo40 -and $tHasDigit) { $tgtNo40Count++ }
        if ($s40 -and $tNo40 -and $tHasDigit) { $both40Cond++ }

        if ($sWarm -and $tCool) {
            $record.warnings | Add-Member -NotePropertyName $targetId -NotePropertyValue ([PSCustomObject]@{
                tier = "caution"
                message = "Warm base to pure ash: pure ash over porous or high-lift hair can grab green/muddy. Pre-tone warm or dilute ash 20-30 percent with neutral."
            }) -Force
            $trigger3Added++
            continue
        }

        if ($s40 -and $tNo40 -and $tHasDigit) {
            $record.warnings | Add-Member -NotePropertyName $targetId -NotePropertyValue ([PSCustomObject]@{
                tier = "caution"
                message = "Source uses 40 vol for lift; target caps at 30 vol. Same lift needs extended processing (damage risk) or lower level."
            }) -Force
            $trigger4Added++
            continue
        }
    }
}

Write-Host ""
Write-Host "Debug counters:" -ForegroundColor Cyan
Write-Host ("  Pairs scanned: {0}" -f $pairsScanned)
Write-Host ("  Warm source base pairs: {0}" -f $warmSrcCount)
Write-Host ("  Cool target base pairs: {0}" -f $coolTgtCount)
Write-Host ("  Warm-to-cool both: {0}" -f $warmCoolBoth) -ForegroundColor $(if($warmCoolBoth -gt 0){"Green"}else{"DarkGray"})
Write-Host ("  Source dev has 40: {0}" -f $src40Count)
Write-Host ("  Target dev no 40 (with digit): {0}" -f $tgtNo40Count)
Write-Host ("  Both 40 cond met: {0}" -f $both40Cond) -ForegroundColor $(if($both40Cond -gt 0){"Green"}else{"DarkGray"})

Write-Host ""
Write-Host "Triggers added by post-processor:" -ForegroundColor Cyan
Write-Host ("  Trigger 3 (warm->ash): {0}" -f $trigger3Added) -ForegroundColor $(if($trigger3Added -gt 0){"Green"}else{"Yellow"})
Write-Host ("  Trigger 4 (dev volume): {0}" -f $trigger4Added) -ForegroundColor $(if($trigger4Added -gt 0){"Green"}else{"Yellow"})

$json = $convs | ConvertTo-Json -Depth 10
[IO.File]::WriteAllText("$root\src\data\shade_conversions.json", $json, $utf8NoBom)
Write-Host "Saved" -ForegroundColor Green

# Final tally
$newRaw = [IO.File]::ReadAllText("$root\src\data\shade_conversions.json", [Text.Encoding]::UTF8)
if ($newRaw -match "^\uFEFF") { $newRaw = $newRaw.Substring(1) }
$newConvs = $newRaw | ConvertFrom-Json

$crit = 0; $cau = 0; $t1 = 0; $t2 = 0; $t3 = 0; $t4 = 0
foreach ($p in $newConvs.PSObject.Properties) {
    $w = $p.Value.warnings
    if ($w) {
        foreach ($wp in $w.PSObject.Properties) {
            $tier = $wp.Value.tier
            $msg = [string]$wp.Value.message
            if ($tier -eq 'critical') { $crit++ } elseif ($tier -eq 'caution') { $cau++ }
            if ($msg -match 'high-lift') { $t1++ }
            if ($msg -match 'Acidic demi to alkaline') { $t2++ }
            if ($msg -match 'Warm base to pure ash') { $t3++ }
            if ($msg -match 'caps at 30 vol') { $t4++ }
        }
    }
}

Write-Host ""
Write-Host "Final counts in site/src/data/shade_conversions.json:" -ForegroundColor Cyan
Write-Host ("  Critical: {0}" -f $crit)
Write-Host ("  Caution:  {0}" -f $cau)
Write-Host ("  T1 high-lift: {0}" -f $t1) -ForegroundColor $(if($t1 -gt 0){"Green"}else{"Red"})
Write-Host ("  T2 acid->alk: {0}" -f $t2) -ForegroundColor $(if($t2 -gt 0){"Green"}else{"Red"})
Write-Host ("  T3 warm->ash: {0}" -f $t3) -ForegroundColor $(if($t3 -gt 0){"Green"}else{"Yellow"})
Write-Host ("  T4 dev vol:   {0}" -f $t4) -ForegroundColor $(if($t4 -gt 0){"Green"}else{"Yellow"})