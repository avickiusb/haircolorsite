# ================================================================
# Hair Color Site — shade_conversions.json Generator
# Produces: best_match (3), sections (salon/diy/same_line/cross_tone),
#           warnings (critical/caution/silent)
# ================================================================

$inShades = "C:\Users\Holla\Downloads\haircolorsite\parsed\hair_shades.json"
$inBrands = "C:\Users\Holla\Downloads\haircolorsite\parsed\brand_lines.json"
$outPath  = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_conversions.json"

$shades = Get-Content $inShades -Raw -Encoding UTF8 | ConvertFrom-Json
$brands = Get-Content $inBrands -Raw -Encoding UTF8 | ConvertFrom-Json

# ---- Line metadata ----
$lineInfo = @{}
foreach ($b in $brands) {
    $ft = [string]$b.formula_type
    $family = "unknown"
    if ($ft -match 'Semi-Permanent') { $family = "semi" }
    elseif ($ft -match 'Demi-Permanent') { $family = "demi" }
    elseif ($ft -match 'Permanent') { $family = "permanent" }
    $lineInfo[$b.product_line] = @{
        brand_name           = [string]$b.brand_name
        market_tier          = [string]$b.market_tier
        formula_type         = $ft
        formula_family       = $family
        default_mixing_ratio = [string]$b.default_mixing_ratio
    }
}

# ---- Indexes ----
$byId = @{}; $byTone = @{}; $byLevel = @{}; $byLine = @{}
foreach ($s in $shades) {
    $byId[$s.shade_id] = $s
    $t = [string]$s.primary_tone
    if (-not $byTone.ContainsKey($t)) { $byTone[$t] = New-Object System.Collections.ArrayList }
    [void]$byTone[$t].Add($s)
    $lv = [string]([double]$s.level_numeric)
    if (-not $byLevel.ContainsKey($lv)) { $byLevel[$lv] = New-Object System.Collections.ArrayList }
    [void]$byLevel[$lv].Add($s)
    $ln = [string]$s.product_line
    if (-not $byLine.ContainsKey($ln)) { $byLine[$ln] = New-Object System.Collections.ArrayList }
    [void]$byLine[$ln].Add($s)
}

# ---- Match score (for ordering dupes within a tier) ----
function Get-MatchScore {
    param($s, $t)
    $sInfo = $lineInfo[$s.product_line]
    $tInfo = $lineInfo[$t.product_line]
    $score = 0
    if ($sInfo.formula_family -eq $tInfo.formula_family) { $score += 10 }
    $delta = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($delta -eq 0) { $score += 6 } elseif ($delta -le 0.5) { $score += 2 }
    if ($s.secondary_tone -and $s.secondary_tone -eq $t.secondary_tone) { $score += 5 }
    if ([bool]$s.is_grey_coverage -and [bool]$t.is_grey_coverage) { $score += 8 }
    elseif (-not [bool]$s.is_grey_coverage -and -not [bool]$t.is_grey_coverage) { $score += 3 }
    if ($sInfo.brand_name -ne $tInfo.brand_name) { $score += 2 }
    return $score
}

# ---- Warning generator ----
function Get-Warning {
    param($s, $t)
    if (-not $s -or -not $t) { return $null }
    $sInfo = $lineInfo[$s.product_line]
    $tInfo = $lineInfo[$t.product_line]
    $sFam = $sInfo.formula_family
    $tFam = $tInfo.formula_family

    if ($sFam -eq "permanent" -and $tFam -eq "demi") {
        return @{tier="critical"; message="Permanent -> Demi: no lift, refresh only. Grey coverage will be weaker. Use 6-vol developer."}
    }
    if ($sFam -eq "demi" -and $tFam -eq "permanent") {
        return @{tier="critical"; message="Demi -> Permanent: will lift 1 level and deposit stronger. Drop developer by 10 vol to compensate."}
    }
    if ($sFam -eq "semi" -and $tFam -eq "permanent") {
        return @{tier="critical"; message="Semi (direct dye) -> Permanent: permanent deposits AND lifts. Strand-test first; direct dye removal requires professional clarification."}
    }
    if ($sFam -eq "permanent" -and $tFam -eq "semi") {
        return @{tier="critical"; message="Permanent -> Semi (direct dye): semi cannot lift and won't cover grey. Use only over pre-lightened hair."}
    }
    if ($sFam -eq "demi" -and $tFam -eq "semi") {
        return @{tier="critical"; message="Demi -> Semi (direct dye): semi is deposit-only over pre-lightened hair; won't tone from a darker base."}
    }
    if ($sFam -eq "semi" -and $tFam -eq "demi") {
        return @{tier="caution"; message="Semi -> Demi: demi uses low-vol developer and provides more even coverage than direct dye."}
    }

    if ($sInfo.default_mixing_ratio -and $tInfo.default_mixing_ratio -and $sInfo.default_mixing_ratio -ne $tInfo.default_mixing_ratio) {
        return @{tier="caution"; message=("Mixing ratio differs: {0} ({1}) vs {2} ({3}). Do not combine formulas." -f $s.product_line, $sInfo.default_mixing_ratio, $t.product_line, $tInfo.default_mixing_ratio)}
    }

    if ([bool]$s.is_grey_coverage -and -not [bool]$t.is_grey_coverage) {
        return @{tier="caution"; message="Source covers grey hair; target may not provide full grey coverage. Confirm before replacing."}
    }

    $delta = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($delta -eq 0.5) {
        return @{tier="caution"; message=("Half-level shift ({0:N1} -> {1:N1}). Expect a subtle lightness change; strand-test recommended." -f [double]$s.level_numeric, [double]$t.level_numeric)}
    }

    return $null
}

function Sort-ByScore {
    param($list, $src)
    if ($list.Count -eq 0) { return @() }
    return @($list | Sort-Object -Property @(
        @{Expression={Get-MatchScore $src $_}; Descending=$true},
        @{Expression={[Math]::Abs([double]$_.level_numeric - [double]$src.level_numeric)}; Descending=$false},
        @{Expression={$_.shade_id}; Descending=$false}
    ))
}

# ---- Main loop ----
$conversions = @{}
$totalLinks = 0
$emptyShades = 0
$warningCounts = @{critical=0; caution=0}
$counter = 0

foreach ($s in $shades) {
    $counter++
    if ($counter % 500 -eq 0) {
        Write-Host ("  Processed {0}/{1}..." -f $counter, $shades.Count) -ForegroundColor DarkGray
    }

    $sInfo = $lineInfo[$s.product_line]
    $sLevel = [double]$s.level_numeric
    $sTone = [string]$s.primary_tone

    $toneBucket = @()
    if ($byTone.ContainsKey($sTone)) { $toneBucket = $byTone[$sTone] }

    $salonList = New-Object System.Collections.ArrayList
    $diyList = New-Object System.Collections.ArrayList
    $retailList = New-Object System.Collections.ArrayList
    $sameBrandCrossLineList = New-Object System.Collections.ArrayList

    foreach ($c in $toneBucket) {
        if ($c.shade_id -eq $s.shade_id) { continue }
        if ($c.product_line -eq $s.product_line) { continue }
        $cLevel = [double]$c.level_numeric
        if ([Math]::Abs($cLevel - $sLevel) -gt 0.5) { continue }
        $cInfo = $lineInfo[$c.product_line]
        if ($cInfo.brand_name -eq $sInfo.brand_name) { [void]$sameBrandCrossLineList.Add($c) }
        elseif ($cInfo.market_tier -eq "Professional Salon") { [void]$salonList.Add($c) }
        elseif ($cInfo.market_tier -eq "Beauty Supply DIY") { [void]$diyList.Add($c) }
        elseif ($cInfo.market_tier -eq "Retail Box Dye") { [void]$retailList.Add($c) }
    }

    $salonSorted     = Sort-ByScore $salonList $s
    $diySorted       = Sort-ByScore $diyList $s
    $retailSorted    = Sort-ByScore $retailList $s
    $sameBrandSorted = Sort-ByScore $sameBrandCrossLineList $s

    $bestMatch = @()
    if ($salonSorted.Count -gt 0) { $bestMatch += $salonSorted[0].shade_id; $salonSorted = @($salonSorted | Select-Object -Skip 1) }
    if ($diySorted.Count -gt 0) { $bestMatch += $diySorted[0].shade_id; $diySorted = @($diySorted | Select-Object -Skip 1) }
    if ($retailSorted.Count -gt 0) { $bestMatch += $retailSorted[0].shade_id; $retailSorted = @($retailSorted | Select-Object -Skip 1) }
    if ($bestMatch.Count -lt 3 -and $sameBrandSorted.Count -gt 0) {
        $bestMatch += $sameBrandSorted[0].shade_id
        $sameBrandSorted = @($sameBrandSorted | Select-Object -Skip 1)
    }

    $salonSection = @($salonSorted | Select-Object -First 7 | ForEach-Object { $_.shade_id })
    $diySection   = @($diySorted   | Select-Object -First 5 | ForEach-Object { $_.shade_id })

    $siblings = @()
    if ($byLine.ContainsKey($s.product_line)) {
        $siblings = @($byLine[$s.product_line] | Where-Object { $_.shade_id -ne $s.shade_id })
    }

    $sameLine = @()
    $darker = @($siblings | Where-Object { [double]$_.level_numeric -lt $sLevel } | Sort-Object { [double]$_.level_numeric } -Descending | Select-Object -First 1)
    if ($darker.Count -gt 0) { $sameLine += $darker[0].shade_id }
    $lighter = @($siblings | Where-Object { [double]$_.level_numeric -gt $sLevel } | Sort-Object { [double]$_.level_numeric } | Select-Object -First 1)
    if ($lighter.Count -gt 0) { $sameLine += $lighter[0].shade_id }

    $warmerTones = @("Gold","Copper","Red","Warm","Mahogany","Brown")
    $warmer = @($siblings | Where-Object { $_.shade_id -notin $sameLine -and $_.primary_tone -in $warmerTones } | Select-Object -First 1)
    if ($warmer.Count -gt 0) { $sameLine += $warmer[0].shade_id }

    $coolerTones = @("Ash","Violet","Pearl","Blue","Silver","Titanium","Cendre","Iridescent","Matte")
    $cooler = @($siblings | Where-Object { $_.shade_id -notin $sameLine -and $_.primary_tone -in $coolerTones } | Select-Object -First 1)
    if ($cooler.Count -gt 0) { $sameLine += $cooler[0].shade_id }

    $crossToneList = @()
    $levelsToCheck = @([string]($sLevel - 0.5), [string]$sLevel, [string]($sLevel + 0.5))
    foreach ($lv in $levelsToCheck) {
        if ($byLevel.ContainsKey($lv)) {
            foreach ($sh in $byLevel[$lv]) {
                if ($sh.shade_id -eq $s.shade_id) { continue }
                if ($sh.shade_id -in $sameLine) { continue }
                if ($sh.primary_tone -eq $sTone) { continue }
                $crossToneList += $sh
            }
        }
    }
    $crossToneSorted = @($crossToneList | Sort-Object -Property @(
        @{Expression={if ($lineInfo[$_.product_line].brand_name -eq $sInfo.brand_name) {0} else {1}}; Descending=$false},
        @{Expression={if ($_.product_line -eq $s.product_line) {0} else {1}}; Descending=$false},
        @{Expression={$_.shade_id}; Descending=$false}
    ))
    $crossTone = @($crossToneSorted | Select-Object -First 3 | ForEach-Object { $_.shade_id })

    $warnings = @{}
    $linkedIds = @($bestMatch) + @($salonSection) + @($diySection) + @($sameLine) + @($crossTone)
    foreach ($tid in $linkedIds) {
        if (-not $byId.ContainsKey($tid)) { continue }
        $w = Get-Warning $s $byId[$tid]
        if ($w) {
            $warnings[$tid] = $w
            $warningCounts[$w.tier] = 1 + [int]$warningCounts[$w.tier]
        }
    }

    if ($bestMatch.Count -eq 0 -and $salonSection.Count -eq 0 -and $diySection.Count -eq 0) { $emptyShades++ }

    $conversions[$s.shade_id] = @{
        best_match = @($bestMatch)
        sections = @{
            salon      = @($salonSection)
            diy        = @($diySection)
            same_line  = @($sameLine)
            cross_tone = @($crossTone)
        }
        warnings = $warnings
    }

    $totalLinks += $bestMatch.Count + $salonSection.Count + $diySection.Count + $sameLine.Count + $crossTone.Count
}

Write-Host ("  Processed {0}/{0}" -f $shades.Count) -ForegroundColor DarkGray

$conversions | ConvertTo-Json -Depth 10 | Out-File $outPath -Encoding UTF8

Write-Host ""
Write-Host "========== CONVERSION GENERATION COMPLETE ==========" -ForegroundColor Cyan
Write-Host ("Shades processed:               {0,6}" -f $shades.Count)
Write-Host ("Total links generated:          {0,6}" -f $totalLinks)
Write-Host ("Shades with 0 cross-line dupes: {0,6}" -f $emptyShades)
Write-Host ("Critical warnings:              {0,6}" -f $warningCounts.critical)
Write-Host ("Caution warnings:               {0,6}" -f $warningCounts.caution)
$fileSize = (Get-Item $outPath).Length
Write-Host ("File size:                      {0:N1} MB" -f ($fileSize / 1MB))

# ---- Preview ----
Write-Host ""
Write-Host "========== PREVIEW: WHAT REAL USERS SEE ==========" -ForegroundColor Cyan

function Show-Shade($sid) {
    if (-not $byId.ContainsKey($sid)) { return }
    $s = $byId[$sid]
    $conv = $conversions[$sid]

    Write-Host ""
    Write-Host ("=== {0} {1}  ({2} | Level {3} | {4}) ===" -f $s.shade_code, $s.shade_name, $s.product_line, $s.level_numeric, $s.primary_tone) -ForegroundColor Yellow

    $bm = @($conv.best_match)
    if ($bm.Count -gt 0) {
        Write-Host "  BEST MATCH:" -ForegroundColor Green
        foreach ($tid in $bm) {
            if (-not $byId.ContainsKey($tid)) { continue }
            $t = $byId[$tid]
            $warn = ""
            if ($conv.warnings.ContainsKey($tid)) { $warn = "  [" + $conv.warnings[$tid].tier.ToUpper() + "]" }
            Write-Host ("    {0,-10} {1,-40} {2}{3}" -f $t.shade_code, $t.shade_name, $t.product_line, $warn)
        }
    }

    foreach ($sec in @("salon","diy","same_line","cross_tone")) {
        $items = @($conv.sections[$sec])
        if ($items.Count -gt 0) {
            Write-Host ("  {0} ({1}):" -f $sec.ToUpper(), $items.Count) -ForegroundColor DarkCyan
            foreach ($tid in $items) {
                if (-not $byId.ContainsKey($tid)) { continue }
                $t = $byId[$tid]
                $warn = ""
                if ($conv.warnings.ContainsKey($tid)) { $warn = "  [" + $conv.warnings[$tid].tier.ToUpper() + "]" }
                Write-Host ("    {0,-10} {1,-40} {2}{3}" -f $t.shade_code, $t.shade_name, $t.product_line, $warn)
            }
        }
    }
}

$previewIds = @()
$p1 = $shades | Where-Object { $_.product_line -eq "Shades EQ Gloss" -and $_.level_numeric -eq 9 -and $_.primary_tone -eq "Violet" } | Select-Object -First 1
if ($p1) { $previewIds += $p1.shade_id }
$p2 = $shades | Where-Object { $_.product_line -eq "Igora Royal" -and $_.level_numeric -eq 6 -and $_.primary_tone -eq "Neutral" } | Select-Object -First 1
if ($p2) { $previewIds += $p2.shade_id }
$p3 = $shades | Where-Object { $_.product_line -eq "Color Charm Permanent Liquid" -and $_.primary_tone -eq "Gold" } | Select-Object -First 1
if ($p3) { $previewIds += $p3.shade_id }
$p4 = $shades | Where-Object { $_.product_line -eq "ChromaSilk VIVIDS" } | Select-Object -First 1
if ($p4) { $previewIds += $p4.shade_id }
$p5 = $shades | Where-Object { $_.product_line -eq "Anti-Aging Permanent Liqui-Creme" -and [bool]$_.is_grey_coverage } | Select-Object -First 1
if ($p5) { $previewIds += $p5.shade_id }
$p6 = $shades | Where-Object { $_.primary_tone -eq "Titanium" } | Select-Object -First 1
if ($p6) { $previewIds += $p6.shade_id }

foreach ($pid in $previewIds) { Show-Shade $pid }

Write-Host ""
Write-Host "Output: $outPath" -ForegroundColor Yellow
