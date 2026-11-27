# ================================================================
# Hair Color Site — shade_conversions.json Generator (v3)
# Fix: continuous tone axis (17 ranks) replaces binary cool/warm/neutral
#      Same-line ±3 rank max. Rare-tone fallback = adjacent rank only.
#      Debug logging for Best Match to catch missing pairs.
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

# Warmth axis (0 = coolest, 16 = warmest) — placement by hair chemistry, not color theory
$toneRank = @{
    "Blue"=0; "Titanium"=1; "Silver"=2; "Ash"=3; "Cendre"=4;
    "Violet"=5; "Pearl"=6; "Iridescent"=7;
    "Neutral"=8; "Matte"=8; "Grey"=8;
    "Beige"=9; "Warm"=10; "Gold"=11; "Brown"=12;
    "Copper"=13; "Mahogany"=14; "Red"=15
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
    if ($toneDist -eq 0)     { $score += 10 }  # exact tone
    elseif ($toneDist -eq 1) { $score += 6 }   # adjacent rank
    elseif ($toneDist -eq 2) { $score += 3 }   # two ranks
    elseif ($toneDist -le 4) { $score += 1 }   # edge of acceptable
    $sSec = [string]$s.secondary_tone; $tSec = [string]$t.secondary_tone
    if ($sSec -and $sSec -eq $tSec) { $score += 5 }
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
$SAMELINE_MAX_RANK_DIST = 3
$SAMELINE_EXTEND_RANK_DIST = 5

$conversions = @{}
$totalLinks = 0; $emptyShades = 0
$warningCounts = @{critical=0; caution=0}
$poolDebug = @()
$counter = 0

foreach ($s in $shades) {
    $counter++
    if ($counter % 500 -eq 0) { Write-Host ("  Processed {0}/{1}..." -f $counter, $shades.Count) -ForegroundColor DarkGray }

    $sInfo = $lineInfo[$s.product_line]
    $sLevel = [double]$s.level_numeric
    $sTone  = [string]$s.primary_tone
    $sRank  = Get-ToneRank $sTone

    # Candidate pool: prioritize exact tone; expand by tone distance if thin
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
        # Expand to nearby tone ranks (within 3) as fallback for rare tones
        foreach ($c in $shades) {
            if ($c.shade_id -eq $s.shade_id) { continue }
            if ($c.product_line -eq $s.product_line) { continue }
            if ([Math]::Abs([double]$c.level_numeric - $sLevel) -gt 0.5) { continue }
            if (-not (Test-Compatible $s $c)) { continue }
            $dist = Get-ToneDistance $sTone $c.primary_tone
            if ($dist -le 3) { [void]$candidatePool.Add($c) }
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

    # Pool: one per category, then score-sort. Track original sizes.
    $salonOrigCount = $salonSorted.Count
    $diyOrigCount = $diySorted.Count
    $retailOrigCount = $retailSorted.Count
    $sameOrigCount = $sameBrandSorted.Count

    $bestMatch = @()
    $pool = @()
    if ($salonSorted.Count -gt 0)     { $pool += [PSCustomObject]@{shade=$salonSorted[0];     cat="salon"} }
    if ($diySorted.Count -gt 0)       { $pool += [PSCustomObject]@{shade=$diySorted[0];       cat="diy"} }
    if ($retailSorted.Count -gt 0)    { $pool += [PSCustomObject]@{shade=$retailSorted[0];    cat="retail"} }
    if ($sameBrandSorted.Count -gt 0) { $pool += [PSCustomObject]@{shade=$sameBrandSorted[0]; cat="same"} }

    $scoredPool = @()
    foreach ($p in $pool) {
        $sc = Get-MatchScore $s $p.shade
        $scoredPool += [PSCustomObject]@{item=$p; score=$sc}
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

    # Debug: capture shades where pool had items but best_match ended up short
    $potentialBM = @($scoredPool | Where-Object { $_.score -ge $BEST_MATCH_MIN_SCORE }).Count
    if ($potentialBM -gt $bestMatch.Count) {
        $poolDebug += [PSCustomObject]@{
            shade_code = $s.shade_code; product_line = $s.product_line
            pool_size = $pool.Count; potential = $potentialBM; actual = $bestMatch.Count
            scores = ($scoredPool | ForEach-Object { "$($_.item.cat)=$($_.score)" }) -join ", "
        }
    }

    $salonSection = @($salonSorted | Where-Object { (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 7 | ForEach-Object { $_.shade_id })
    $diySection   = @($diySorted   | Where-Object { (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 5 | ForEach-Object { $_.shade_id })

    # Same-line: hard tone-rank constraint (±3, extend to ±5 if thin)
    $sameLine = @()
    $siblings = @()
    if ($byLine.ContainsKey($s.product_line)) {
        $siblings = @($byLine[$s.product_line] | Where-Object { $_.shade_id -ne $s.shade_id })
    }
    $nearby = @($siblings | Where-Object {
        [Math]::Abs([double]$_.level_numeric - $sLevel) -le 2 -and
        (Get-ToneDistance $sTone $_.primary_tone) -le $SAMELINE_MAX_RANK_DIST
    })
    if ($nearby.Count -lt 2) {
        $nearby = @($siblings | Where-Object {
            [Math]::Abs([double]$_.level_numeric - $sLevel) -le 3 -and
            (Get-ToneDistance $sTone $_.primary_tone) -le $SAMELINE_EXTEND_RANK_DIST
        })
    }
    if ($nearby.Count -lt 2) { $nearby = $siblings }  # last resort

    $darker  = @($nearby | Where-Object { [double]$_.level_numeric -lt $sLevel } | Sort-Object { [double]$_.level_numeric } -Descending | Select-Object -First 1)
    if ($darker.Count -gt 0)  { $sameLine += $darker[0].shade_id }
    $lighter = @($nearby | Where-Object { [double]$_.level_numeric -gt $sLevel } | Sort-Object { [double]$_.level_numeric } | Select-Object -First 1)
    if ($lighter.Count -gt 0) { $sameLine += $lighter[0].shade_id }

    $sourceRank = $sRank
    $warmer = @($nearby | Where-Object {
        $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -gt $sourceRank
    } | Sort-Object { (Get-ToneRank $_.primary_tone) - $sourceRank } | Select-Object -First 1)
    if ($warmer.Count -gt 0) { $sameLine += $warmer[0].shade_id }

    $cooler = @($nearby | Where-Object {
        $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -lt $sourceRank -and (Get-ToneRank $_.primary_tone) -ge 0
    } | Sort-Object { $sourceRank - (Get-ToneRank $_.primary_tone) } | Select-Object -First 1)
    if ($cooler.Count -gt 0) { $sameLine += $cooler[0].shade_id }

    # Cross-tone: same level, different tone, prefer same warmth region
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

    # Warnings
    $warnings = @{}
    $linkedIds = @($bestMatch) + @($salonSection) + @($diySection) + @($sameLine) + @($crossTone)
    foreach ($tid in $linkedIds) {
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
Write-Host "========== V3 GENERATION COMPLETE ==========" -ForegroundColor Cyan
Write-Host ("Shades processed:               {0,6}" -f $shades.Count)
Write-Host ("Total links generated:          {0,6}" -f $totalLinks)
Write-Host ("Shades with 0 cross-line dupes: {0,6}" -f $emptyShades)
Write-Host ("Critical warnings:              {0,6}" -f $warningCounts.critical)
Write-Host ("Caution warnings:               {0,6}" -f $warningCounts.caution)
Write-Host ("File size:                      {0:N1} MB" -f ((Get-Item $outPath).Length / 1MB))
Write-Host ""
if ($poolDebug.Count -gt 0) {
    Write-Host ("DEBUG: {0} shades had pool>actual best match (first 5):" -f $poolDebug.Count) -ForegroundColor Yellow
    $poolDebug | Select-Object -First 5 | Format-Table -AutoSize
}
