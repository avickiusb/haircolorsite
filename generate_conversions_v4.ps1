# ================================================================
# shade_conversions.json Generator (v4)
# Fixes: 11 verified tone-map corrections (Wella /2 /4, Color Charm
# C/W/B, L'Oreal .7, Matrix B/J/P, Goldwell M/Bl/O/Pk),
# purity penalty for secondary tones, Matrix-only letter system,
# corrected warmth axis (Matt=green-cool, not "neutral").
# ================================================================

$inShades = "C:\Users\Holla\Downloads\haircolorsite\parsed\hair_shades.json"
$inBrands = "C:\Users\Holla\Downloads\haircolorsite\parsed\brand_lines.json"
$outPath  = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_conversions.json"

$shades = Get-Content $inShades -Raw -Encoding UTF8 | ConvertFrom-Json
$brands = Get-Content $inBrands -Raw -Encoding UTF8 | ConvertFrom-Json

$lineInfo = @{}
foreach ($b in $brands) {
    $ft = [string]$b.formula_type
    $family = "unknown"
    if ($ft -match 'Semi-Permanent') { $family = "semi" }
    elseif ($ft -match 'Demi-Permanent') { $family = "demi" }
    elseif ($ft -match 'Permanent') { $family = "permanent" }
    $lineInfo[$b.product_line] = @{
        brand_name = [string]$b.brand_name; market_tier = [string]$b.market_tier
        formula_type = $ft; formula_family = $family
        default_mixing_ratio = [string]$b.default_mixing_ratio
    }
}

# CORRECTED warmth axis (verified)
$toneRank = @{
    "Blue"=0; "Titanium"=1; "Silver"=2; "Ash"=3; "Matt"=4; "Cendre"=5;
    "Violet"=6; "Pearl"=7; "Iridescent"=8; "Neutral"=9; "Jade"=9;
    "Beige"=10; "Warm"=11; "Gold"=12; "Brown"=13; "Chocolate"=13;
    "Copper"=14; "Mahogany"=15; "Orange"=15; "Red"=16; "Pink"=17
}
function Get-ToneRank($tone) {
    if ($toneRank.ContainsKey([string]$tone)) { return $toneRank[[string]$tone] }
    return -1
}
function Get-ToneDistance($a, $b) {
    $ra = Get-ToneRank $a; $rb = Get-ToneRank $b
    if ($ra -lt 0 -or $rb -lt 0) { return 99 }
    return [Math]::Abs($ra - $rb)
}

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

function Test-Compatible {
    param($s, $t)
    $sFam = $lineInfo[$s.product_line].formula_family
    $tFam = $lineInfo[$t.product_line].formula_family
    if ($sFam -eq "semi" -and $tFam -ne "semi") { return $false }
    if ($tFam -eq "semi" -and $sFam -ne "semi") { return $false }
    return $true
}

function Get-MatchScore {
    param($s, $t)
    $sInfo = $lineInfo[$s.product_line]
    $tInfo = $lineInfo[$t.product_line]
    $score = 0
    if ($sInfo.formula_family -eq $tInfo.formula_family) { $score += 10 }
    $lvl = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($lvl -eq 0)       { $score += 8 }
    elseif ($lvl -le 0.5) { $score += 3 }
    $toneDist = Get-ToneDistance $s.primary_tone $t.primary_tone
    if ($toneDist -eq 0)     { $score += 10 }
    elseif ($toneDist -eq 1) { $score += 6 }
    elseif ($toneDist -eq 2) { $score += 3 }
    elseif ($toneDist -le 4) { $score += 1 }
    # PURITY PENALTY (fixes "Pink Shimmer" bug)
    $sSec = [string]$s.secondary_tone; $tSec = [string]$t.secondary_tone
    if (-not $sSec -and $tSec) { $score -= 6 }
    elseif ($sSec -and -not $tSec) { $score -= 4 }
    elseif ($sSec -and $tSec -and $sSec -ne $tSec) { $score -= 3 }
    elseif ($sSec -and $sSec -eq $tSec) { $score += 5 }
    if ([bool]$s.is_grey_coverage -eq [bool]$t.is_grey_coverage) { $score += 3 }
    if ($sInfo.brand_name -ne $tInfo.brand_name) { $score += 2 }
    return $score
}

function Get-Warning {
    param($s, $t)
    if (-not $s -or -not $t) { return $null }
    $sInfo = $lineInfo[$s.product_line]; $tInfo = $lineInfo[$t.product_line]
    $sFam = $sInfo.formula_family; $tFam = $tInfo.formula_family
    if ($sFam -eq "permanent" -and $tFam -eq "demi") { return @{tier="critical"; message="Permanent -> Demi: no lift, refresh only. Grey coverage will be weaker. Use 6-vol developer."} }
    if ($sFam -eq "demi" -and $tFam -eq "permanent") { return @{tier="critical"; message="Demi -> Permanent: will lift 1 level and deposit stronger. Drop developer by 10 vol to compensate."} }
    if ($sFam -eq "semi" -and $tFam -eq "permanent") { return @{tier="critical"; message="Semi (direct dye) -> Permanent: permanent deposits AND lifts. Strand-test first."} }
    if ($sFam -eq "permanent" -and $tFam -eq "semi") { return @{tier="critical"; message="Permanent -> Semi (direct dye): semi cannot lift and won't cover grey. Use only over pre-lightened hair."} }
    if ($sFam -eq "demi" -and $tFam -eq "semi")     { return @{tier="critical"; message="Demi -> Semi (direct dye): semi is deposit-only over pre-lightened hair; won't tone from a darker base."} }
    if ($sFam -eq "semi" -and $tFam -eq "demi")     { return @{tier="caution"; message="Semi -> Demi: demi uses low-vol developer and provides more even coverage than direct dye."} }
    if ($sInfo.default_mixing_ratio -and $tInfo.default_mixing_ratio -and $sInfo.default_mixing_ratio -ne $tInfo.default_mixing_ratio) {
        return @{tier="caution"; message=("Mixing ratio differs: {0} ({1}) vs {2} ({3}). Do not combine formulas." -f $s.product_line, $sInfo.default_mixing_ratio, $t.product_line, $tInfo.default_mixing_ratio)}
    }
    if ([bool]$s.is_grey_coverage -and -not [bool]$t.is_grey_coverage) { return @{tier="caution"; message="Source covers grey hair; target may not provide full grey coverage."} }
    $delta = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($delta -eq 0.5) { return @{tier="caution"; message=("Half-level shift ({0:N1} -> {1:N1}). Subtle lightness change; strand-test recommended." -f [double]$s.level_numeric, [double]$t.level_numeric)} }
    return $null
}

function Sort-ByScore {
    param($list, $src)
    if ($list.Count -eq 0) { return @() }
    return @($list | Sort-Object -Property @(
        @{Expression={Get-MatchScore $src $_}; Descending=$true},
        @{Expression={[Math]::Abs([double]$_.level_numeric - [double]$src.level_numeric)}; Descending=$false},
        @{Expression={Get-ToneDistance $src.primary_tone $_.primary_tone}; Descending=$false},
        @{Expression={$_.shade_id}; Descending=$false}
    ))
}

$BEST_MATCH_MIN_SCORE = 18
$SECTION_MIN_SCORE    = 13

$conversions = @{}
$totalLinks = 0; $emptyShades = 0
$warningCounts = @{critical=0; caution=0}
$counter = 0

foreach ($s in $shades) {
    $counter++
    if ($counter % 500 -eq 0) { Write-Host ("  Processed {0}/{1}..." -f $counter, $shades.Count) -ForegroundColor DarkGray }

    $sInfo = $lineInfo[$s.product_line]
    $sLevel = [double]$s.level_numeric
    $sTone  = [string]$s.primary_tone
    $sRank  = Get-ToneRank $sTone

    $exactPool = @()
    if ($byTone.ContainsKey($sTone)) {
        $exactPool = @($byTone[$sTone] | Where-Object {
            $_.shade_id -ne $s.shade_id -and $_.product_line -ne $s.product_line -and
            [Math]::Abs([double]$_.level_numeric - $sLevel) -le 0.5 -and (Test-Compatible $s $_)
        })
    }

    $candidatePool = New-Object System.Collections.ArrayList
    if ($exactPool.Count -ge 5) {
        foreach ($c in $exactPool) { [void]$candidatePool.Add($c) }
    } else {
        foreach ($c in $shades) {
            if ($c.shade_id -eq $s.shade_id) { continue }
            if ($c.product_line -eq $s.product_line) { continue }
            if ([Math]::Abs([double]$c.level_numeric - $sLevel) -gt 0.5) { continue }
            if (-not (Test-Compatible $s $c)) { continue }
            if ((Get-ToneDistance $sTone $c.primary_tone) -le 3) { [void]$candidatePool.Add($c) }
        }
    }

    $salon = New-Object System.Collections.ArrayList
    $diy = New-Object System.Collections.ArrayList
    $retail = New-Object System.Collections.ArrayList
    $sameBrandCross = New-Object System.Collections.ArrayList

    foreach ($c in $candidatePool) {
        $cInfo = $lineInfo[$c.product_line]
        if ($cInfo.brand_name -eq $sInfo.brand_name) { [void]$sameBrandCross.Add($c) }
        elseif ($cInfo.market_tier -eq "Professional Salon") { [void]$salon.Add($c) }
        elseif ($cInfo.market_tier -eq "Beauty Supply DIY") { [void]$diy.Add($c) }
        elseif ($cInfo.market_tier -eq "Retail Box Dye")    { [void]$retail.Add($c) }
    }

    $salonSorted     = Sort-ByScore $salon $s
    $diySorted       = Sort-ByScore $diy $s
    $retailSorted    = Sort-ByScore $retail $s
    $sameBrandSorted = Sort-ByScore $sameBrandCross $s

    $bestMatch = @()
    $pool = @()
    if ($salonSorted.Count -gt 0)     { $pool += [PSCustomObject]@{shade=$salonSorted[0];     cat="salon"} }
    if ($diySorted.Count -gt 0)       { $pool += [PSCustomObject]@{shade=$diySorted[0];       cat="diy"} }
    if ($retailSorted.Count -gt 0)    { $pool += [PSCustomObject]@{shade=$retailSorted[0];    cat="retail"} }
    if ($sameBrandSorted.Count -gt 0) { $pool += [PSCustomObject]@{shade=$sameBrandSorted[0]; cat="same"} }

    $scoredPool = @()
    foreach ($p in $pool) {
        $scoredPool += [PSCustomObject]@{item=$p; score=(Get-MatchScore $s $p.shade)}
    }
    $scoredPool = @($scoredPool | Sort-Object -Property @{Expression={$_.score}; Descending=$true}, @{Expression={$_.item.cat}; Descending=$false})

    foreach ($sp in $scoredPool) {
        if ($bestMatch.Count -ge 3) { break }
        if ($sp.score -ge $BEST_MATCH_MIN_SCORE) {
            $bestMatch += $sp.item.shade.shade_id
            switch ($sp.item.cat) {
                "salon"  { $salonSorted = @($salonSorted | Select-Object -Skip 1) }
                "diy"    { $diySorted = @($diySorted | Select-Object -Skip 1) }
                "retail" { $retailSorted = @($retailSorted | Select-Object -Skip 1) }
                "same"   { $sameBrandSorted = @($sameBrandSorted | Select-Object -Skip 1) }
            }
        }
    }

    $salonSection = @($salonSorted | Where-Object { (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 7 | ForEach-Object { $_.shade_id })
    $diySection   = @($diySorted   | Where-Object { (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 5 | ForEach-Object { $_.shade_id })

    $sameLine = @()
    $siblings = @()
    if ($byLine.ContainsKey($s.product_line)) {
        $siblings = @($byLine[$s.product_line] | Where-Object { $_.shade_id -ne $s.shade_id })
    }
    $nearby = @($siblings | Where-Object {
        [Math]::Abs([double]$_.level_numeric - $sLevel) -le 2 -and
        (Get-ToneDistance $sTone $_.primary_tone) -le 4
    })
    if ($nearby.Count -lt 2) {
        $nearby = @($siblings | Where-Object {
            [Math]::Abs([double]$_.level_numeric - $sLevel) -le 3 -and
            (Get-ToneDistance $sTone $_.primary_tone) -le 6
        })
    }
    if ($nearby.Count -lt 2) { $nearby = $siblings }

    $darker  = @($nearby | Where-Object { [double]$_.level_numeric -lt $sLevel } | Sort-Object { [double]$_.level_numeric } -Descending | Select-Object -First 1)
    if ($darker.Count -gt 0)  { $sameLine += $darker[0].shade_id }
    $lighter = @($nearby | Where-Object { [double]$_.level_numeric -gt $sLevel } | Sort-Object { [double]$_.level_numeric } | Select-Object -First 1)
    if ($lighter.Count -gt 0) { $sameLine += $lighter[0].shade_id }
    $warmer = @($nearby | Where-Object { $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -gt $sRank } | Sort-Object { (Get-ToneRank $_.primary_tone) - $sRank } | Select-Object -First 1)
    if ($warmer.Count -gt 0) { $sameLine += $warmer[0].shade_id }
    $cooler = @($nearby | Where-Object { $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -lt $sRank -and (Get-ToneRank $_.primary_tone) -ge 0 } | Sort-Object { $sRank - (Get-ToneRank $_.primary_tone) } | Select-Object -First 1)
    if ($cooler.Count -gt 0) { $sameLine += $cooler[0].shade_id }

    $crossToneList = @()
    foreach ($lv in @([string]($sLevel - 0.5), [string]$sLevel, [string]($sLevel + 0.5))) {
        if ($byLevel.ContainsKey($lv)) {
            foreach ($sh in $byLevel[$lv]) {
                if ($sh.shade_id -eq $s.shade_id) { continue }
                if ($sh.shade_id -in $sameLine) { continue }
                if ($sh.primary_tone -eq $sTone) { continue }
                if (-not (Test-Compatible $s $sh)) { continue }
                $crossToneList += $sh
            }
        }
    }
    $crossToneSorted = @($crossToneList | Sort-Object -Property @(
        @{Expression={Get-ToneDistance $sTone $_.primary_tone}; Descending=$false},
        @{Expression={if ($_.product_line -ne $s.product_line) {0} else {1}}; Descending=$false},
        @{Expression={$_.shade_id}; Descending=$false}
    ))
    $crossTone = @($crossToneSorted | Select-Object -First 3 | ForEach-Object { $_.shade_id })

    $warnings = @{}
    foreach ($tid in (@($bestMatch) + @($salonSection) + @($diySection) + @($sameLine) + @($crossTone))) {
        if (-not $byId.ContainsKey($tid)) { continue }
        $w = Get-Warning $s $byId[$tid]
        if ($w) { $warnings[$tid] = $w; $warningCounts[$w.tier] = 1 + [int]$warningCounts[$w.tier] }
    }

    if ($bestMatch.Count -eq 0 -and $salonSection.Count -eq 0 -and $diySection.Count -eq 0) { $emptyShades++ }

    $conversions[$s.shade_id] = @{
        best_match = @($bestMatch)
        sections = @{ salon = @($salonSection); diy = @($diySection); same_line = @($sameLine); cross_tone = @($crossTone) }
        warnings = $warnings
    }
    $totalLinks += $bestMatch.Count + $salonSection.Count + $diySection.Count + $sameLine.Count + $crossTone.Count
}

Write-Host ("  Processed {0}/{0}" -f $shades.Count) -ForegroundColor DarkGray
$conversions | ConvertTo-Json -Depth 10 | Out-File $outPath -Encoding UTF8

Write-Host ""
Write-Host "========== V4 COMPLETE (verified maps) ==========" -ForegroundColor Cyan
Write-Host ("Shades processed:               {0,6}" -f $shades.Count)
Write-Host ("Total links generated:          {0,6}" -f $totalLinks)
Write-Host ("Shades with 0 cross-line dupes: {0,6}" -f $emptyShades)
Write-Host ("Critical warnings:              {0,6}" -f $warningCounts.critical)
Write-Host ("Caution warnings:               {0,6}" -f $warningCounts.caution)
Write-Host ("File size:                      {0:N1} MB" -f ((Get-Item $outPath).Length / 1MB))
