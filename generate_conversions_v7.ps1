# ================================================================
# v7 Generator — two surgical fixes
# 1. Hard exclusion: pure source + far-warm-secondary target = skip
# 2. Name-based B disambiguation for alphanumeric lines
# ================================================================

$shadesPath = "C:\Users\Holla\Downloads\haircolorsite\src\data\hair_shades.json"
$brandsPath = "C:\Users\Holla\Downloads\haircolorsite\parsed\brand_lines.json"
$convPath   = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_conversions.json"
$confPath   = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_confidence.json"

$shades = Get-Content $shadesPath -Raw -Encoding UTF8 | ConvertFrom-Json
$brands = Get-Content $brandsPath -Raw -Encoding UTF8 | ConvertFrom-Json
$confidence = Get-Content $confPath -Raw -Encoding UTF8 | ConvertFrom-Json
$confLookup = @{}
foreach ($prop in $confidence.PSObject.Properties) { $confLookup[$prop.Name] = $prop.Value }

# ---- Patch: name-based B disambiguation for alphanumeric lines ----
Write-Host "=== A. Fixing B-letter classification using shade name ===" -ForegroundColor Cyan
$bFixed = 0
$bSamples = @()
foreach ($s in $shades) {
    if ($s.notation_system -ne "alphanumeric") { continue }
    $name = [string]$s.shade_name
    $hasBrown = $name -match 'Brown'
    $hasBlue  = $name -match 'Blue'
    # Primary tone B → Brown if name has Brown and no Blue
    if ($s.primary_tone -eq "Blue" -and $hasBrown -and -not $hasBlue) {
        $s.primary_tone = "Brown"
        $s.base_pigment_color = "Brown Base"
        $bFixed++
        if ($bSamples.Count -lt 5) { $bSamples += "$($s.product_line) $($s.shade_code): Blue -> Brown (name: $name)" }
    }
    if ($s.secondary_tone -eq "Blue" -and $hasBrown -and -not $hasBlue) {
        $s.secondary_tone = "Brown"
    }
}
$shades | ConvertTo-Json -Depth 10 | Out-File $shadesPath -Encoding UTF8
Write-Host ("  Re-classified {0} alphanumeric B -> Brown" -f $bFixed) -ForegroundColor Green
foreach ($bs in $bSamples) { Write-Host "    $bs" }

# ---- Setup ----
$lineInfo = @{}
foreach ($b in $brands) {
    $ft = [string]$b.formula_type
    $family = "unknown"
    if ($ft -match 'Semi-Permanent') { $family = "semi" }
    elseif ($ft -match 'Demi-Permanent') { $family = "demi" }
    elseif ($ft -match 'Permanent') { $family = "permanent" }
    $lineInfo[$b.product_line] = @{
        brand_name=[string]$b.brand_name; market_tier=[string]$b.market_tier
        formula_type=$ft; formula_family=$family
        default_mixing_ratio=[string]$b.default_mixing_ratio
    }
}

$toneRank = @{
    "Blue"=0; "Titanium"=1; "Silver"=2; "Ash"=3; "Matte"=4; "Cendre"=5;
    "Violet"=6; "Pearl"=7; "Iridescent"=8; "Neutral"=9; "Jade"=10;
    "Beige"=11; "Warm"=12; "Gold"=13; "Brown"=14; "Chocolate"=14;
    "Mocha"=15; "Copper"=16; "Mahogany"=17; "Orange"=17; "Red"=18; "Pink"=19
}
function Get-ToneRank($tone) { if ($toneRank.ContainsKey([string]$tone)) { return $toneRank[[string]$tone] }; return -1 }
function Get-ToneDistance($a, $b) {
    $ra = Get-ToneRank $a; $rb = Get-ToneRank $b
    if ($ra -lt 0 -or $rb -lt 0) { return 99 }
    return [Math]::Abs($ra - $rb)
}
function Test-FarWarmSecondary($src, $tgt) {
    # HARD EXCLUSION: pure source + target with warm secondary far from source primary
    $sSec = [string]$src.secondary_tone
    $tSec = [string]$tgt.secondary_tone
    if ($sSec -and $sSec.Length -gt 0) { return $false }  # source not pure
    if (-not $tSec -or $tSec.Length -eq 0) { return $false }  # target no secondary
    $dist = Get-ToneDistance $src.primary_tone $tSec
    if ($dist -gt 6) { return $true }  # far warm secondary
    return $false
}

$byId=@{}; $byTone=@{}; $byLevel=@{}; $byLine=@{}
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

function Test-Compatible($s, $t) {
    $sFam = $lineInfo[$s.product_line].formula_family
    $tFam = $lineInfo[$t.product_line].formula_family
    if ($sFam -eq "semi" -and $tFam -ne "semi") { return $false }
    if ($tFam -eq "semi" -and $sFam -ne "semi") { return $false }
    return $true
}

function Get-MatchScore($s, $t) {
    $sInfo = $lineInfo[$s.product_line]; $tInfo = $lineInfo[$t.product_line]
    $score = 0
    if ($sInfo.formula_family -eq $tInfo.formula_family) { $score += 10 }
    $lvl = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($lvl -eq 0) { $score += 8 } elseif ($lvl -le 0.5) { $score += 3 }
    $dist = Get-ToneDistance $s.primary_tone $t.primary_tone
    if ($dist -eq 0) { $score += 10 } elseif ($dist -eq 1) { $score += 6 } elseif ($dist -eq 2) { $score += 3 } elseif ($dist -le 4) { $score += 1 }
    $sSec = [string]$s.secondary_tone; $tSec = [string]$t.secondary_tone
    if (-not $sSec -and $tSec) {
        $secDist = Get-ToneDistance $s.primary_tone $tSec
        if ($secDist -gt 4) { $score -= 15 } else { $score -= 6 }
    }
    elseif ($sSec -and -not $tSec) { $score -= 6 }
    elseif ($sSec -and $tSec -and $sSec -ne $tSec) { $score -= 4 }
    elseif ($sSec -and $sSec -eq $tSec) { $score += 5 }
    if ([bool]$s.is_grey_coverage -eq [bool]$t.is_grey_coverage) { $score += 3 }
    if ($sInfo.brand_name -ne $tInfo.brand_name) { $score += 2 }
    return $score
}

function Get-Warning($s, $t) {
    if (-not $s -or -not $t) { return $null }
    $sInfo = $lineInfo[$s.product_line]; $tInfo = $lineInfo[$t.product_line]
        $sFam = $sInfo.formula_family; $tFam = $tInfo.formula_family

    # NEW TRIGGER 1 (Section F): High-Lift target Level 11/12 - CRITICAL
    if ([double]$t.level_numeric -ge 11) {
        return @{tier="critical"; message="Target is Level 11/12 high-lift series - NOT a toner for pre-lightened hair. High-lift lifts natural 6-8 to 9-10 with 30-40 vol. Applying to bleached 11/12 hair will over-process and muddy."}
    }
    if ($sFam -eq "permanent" -and $tFam -eq "demi") { return @{tier="critical"; message="Permanent -> Demi: no lift, refresh only. Grey coverage will be weaker. Use 6-vol developer."} }
    if ($sFam -eq "demi" -and $tFam -eq "permanent") { return @{tier="critical"; message="Demi -> Permanent: will lift 1 level and deposit stronger. Drop developer by 10 vol to compensate."} }
    if ($sFam -eq "semi" -and $tFam -eq "permanent") { return @{tier="critical"; message="Semi (direct dye) -> Permanent: permanent deposits AND lifts. Strand-test first."} }
    if ($sFam -eq "permanent" -and $tFam -eq "semi") { return @{tier="critical"; message="Permanent -> Semi (direct dye): semi cannot lift and won't cover grey. Use only over pre-lightened hair."} }
    if ($sFam -eq "demi" -and $tFam -eq "semi") { return @{tier="critical"; message="Demi -> Semi (direct dye): semi is deposit-only over pre-lightened hair."} }
    if ($sFam -eq "semi" -and $tFam -eq "demi") { return @{tier="caution"; message="Semi -> Demi: demi provides more even coverage than direct dye."} }
    if ($sInfo.default_mixing_ratio -and $tInfo.default_mixing_ratio -and $sInfo.default_mixing_ratio -ne $tInfo.default_mixing_ratio) {
        return @{tier="caution"; message=("Mixing ratio differs: {0} vs {1}. Do not combine formulas." -f $sInfo.default_mixing_ratio, $tInfo.default_mixing_ratio)}
    }
    if ([bool]$s.is_grey_coverage -and -not [bool]$t.is_grey_coverage) { return @{tier="caution"; message="Source covers grey; target may not. Confirm before replacing."} }
    $delta = [Math]::Abs([double]$s.level_numeric - [double]$t.level_numeric)
    if ($delta -eq 0.5) { return @{tier="caution"; message=("Half-level shift ({0:N1} -> {1:N1}). Subtle lightness change." -f [double]$s.level_numeric, [double]$t.level_numeric)} }
    # NEW TRIGGER 2 (Section F): Acidic demi to alkaline demi
    if ($sFam -eq "demi" -and $tFam -eq "demi") {
        $sFT = [string]$sInfo.formula_type
        $tFT = [string]$tInfo.formula_type
        if ($sFT -match "Acidic" -and $tFT -notmatch "Acidic") {
            return @{tier="caution"; message="Acidic demi to alkaline demi: alkaline can lift virgin roots 0.5-1 level (hot roots). Process minimum time or pre-tone."}
        }
    }

    # NEW TRIGGER 3 (Section F): Warm base to pure ash base
    # v4.0 rewrite per audit rule (b): gate on primary/secondary tones, not base string.
    # Excludes cool-dominant shades (e.g. Violet-Brown 3Vb) from false positives.
    if ($s.primary_tone -and $t.base_pigment_color) {
        $sPri = [string]$s.primary_tone
        $sSec = [string]$s.secondary_tone
        $tBase = [string]$t.base_pigment_color
        $warmTones = @('Gold','Copper','Red','Warm','Beige','Chocolate','Brown')
        $coolPrimaries = @('Blue','Violet','Ash','Silver','Titanium','Matte','Cendre','Green')
        $sIsWarm = ($warmTones -contains $sPri) -or ($warmTones -contains $sSec)
        $sIsCoolDominant = $coolPrimaries -contains $sPri
        if ($sIsWarm -and -not $sIsCoolDominant -and $s.level_numeric -and ([double]$s.level_numeric -ge 9) -and ($tBase -match "Blue|Ash")) {
            return @{tier="caution"; message="Warm base to pure ash: pure ash over porous or high-lift hair can grab green/muddy. Pre-tone warm or dilute ash 20-30 percent with neutral."}
        }
    }

    # NEW TRIGGER 4 (Section F): Developer volume mismatch
    if ($sInfo.recommended_developer -and $tInfo.recommended_developer) {
        $sDev = [string]$sInfo.recommended_developer
        $tDev = [string]$tInfo.recommended_developer
        if (($sDev -match "40 vol") -and ($tDev -notmatch "40 vol")) {
            return @{tier="caution"; message="Source uses 40 vol for lift; target caps at 30 vol. Same lift needs extended processing (damage risk) or lower level."}
        }
    }
    return $null
}

$BEST_MATCH_MIN_SCORE = 18
$SECTION_MIN_SCORE    = 15
$SAMELINE_MAX_DIST    = 3

Write-Host "`n=== B. Generating conversions ===" -ForegroundColor Cyan
$conversions = @{}
$totalLinks = 0; $emptyShades = 0
$warningCounts = @{critical=0; caution=0}
$bestMatchCounts = @{}
$excludedByPurity = 0
$counter = 0

foreach ($s in $shades) {
    $counter++
    if ($counter % 500 -eq 0) { Write-Host ("  {0}/{1}..." -f $counter, $shades.Count) -ForegroundColor DarkGray }

    $sInfo = $lineInfo[$s.product_line]
    $sLevel = [double]$s.level_numeric
    $sTone = [string]$s.primary_tone
    $sRank = Get-ToneRank $sTone

    $exactPool = @()
    if ($byTone.ContainsKey($sTone)) {
        $exactPool = @($byTone[$sTone] | Where-Object {
            $_.shade_id -ne $s.shade_id -and $_.product_line -ne $s.product_line -and
            [Math]::Abs([double]$_.level_numeric - $sLevel) -le 0.5 -and (Test-Compatible $s $_)
        })
    }
    $candidatePool = New-Object System.Collections.ArrayList
    if ($exactPool.Count -ge 5) {
        foreach ($c in $exactPool) {
            if (Test-FarWarmSecondary $s $c) { $excludedByPurity++; continue }
            [void]$candidatePool.Add($c)
        }
    } else {
        foreach ($c in $shades) {
            if ($c.shade_id -eq $s.shade_id) { continue }
            if ($c.product_line -eq $s.product_line) { continue }
            if ([Math]::Abs([double]$c.level_numeric - $sLevel) -gt 0.5) { continue }
            if (-not (Test-Compatible $s $c)) { continue }
            if ((Get-ToneDistance $sTone $c.primary_tone) -le 3) {
                if (Test-FarWarmSecondary $s $c) { $excludedByPurity++; continue }
                [void]$candidatePool.Add($c)
            }
        }
    }

    $salon=New-Object System.Collections.ArrayList; $diy=New-Object System.Collections.ArrayList
    $retail=New-Object System.Collections.ArrayList; $sameCross=New-Object System.Collections.ArrayList
    foreach ($c in $candidatePool) {
        $cInfo = $lineInfo[$c.product_line]
        if ($cInfo.brand_name -eq $sInfo.brand_name) { [void]$sameCross.Add($c) }
        elseif ($cInfo.market_tier -eq "Professional Salon") { [void]$salon.Add($c) }
        elseif ($cInfo.market_tier -eq "Beauty Supply DIY") { [void]$diy.Add($c) }
        elseif ($cInfo.market_tier -eq "Retail Box Dye")    { [void]$retail.Add($c) }
    }

    $salonSorted = @($salon | Sort-Object -Property @{Expression={Get-MatchScore $s $_}; Descending=$true}, @{Expression={$_.shade_id}; Descending=$false})
    $diySorted   = @($diy   | Sort-Object -Property @{Expression={Get-MatchScore $s $_}; Descending=$true}, @{Expression={$_.shade_id}; Descending=$false})
    $retailSorted = @($retail | Sort-Object -Property @{Expression={Get-MatchScore $s $_}; Descending=$true}, @{Expression={$_.shade_id}; Descending=$false})
    $sameSorted  = @($sameCross | Sort-Object -Property @{Expression={Get-MatchScore $s $_}; Descending=$true}, @{Expression={$_.shade_id}; Descending=$false})

    $scored = New-Object System.Collections.ArrayList
    foreach ($cat in @($salonSorted, $diySorted, $retailSorted, $sameSorted)) {
        foreach ($item in $cat) {
            [void]$scored.Add([PSCustomObject]@{shade_id=$item.shade_id; score=(Get-MatchScore $s $item)})
        }
    }
    $scoredSorted = @($scored | Sort-Object -Property @(
        @{Expression={$_.score}; Descending=$true},
        @{Expression={$_.shade_id}; Descending=$false}
    ))
    $bestMatch = @()
    foreach ($sc in $scoredSorted) {
        if ($bestMatch.Count -ge 3) { break }
        if ($sc.score -ge $BEST_MATCH_MIN_SCORE) { $bestMatch += $sc.shade_id }
    }
    $k = $bestMatch.Count; $bestMatchCounts[$k] = 1 + [int]$bestMatchCounts[$k]

    $salonSection = @($salonSorted | Where-Object { $_.shade_id -notin $bestMatch -and (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 7 | ForEach-Object { $_.shade_id })
    $diySection   = @($diySorted   | Where-Object { $_.shade_id -notin $bestMatch -and (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 5 | ForEach-Object { $_.shade_id })

    $sameLine = @()
    $siblings = @()
    if ($byLine.ContainsKey($s.product_line)) { $siblings = @($byLine[$s.product_line] | Where-Object { $_.shade_id -ne $s.shade_id }) }
    $nearby = @($siblings | Where-Object {
        [Math]::Abs([double]$_.level_numeric - $sLevel) -le 2 -and
        (Get-ToneDistance $sTone $_.primary_tone) -le $SAMELINE_MAX_DIST
    })
    if ($nearby.Count -lt 2) {
        $nearby = @($siblings | Where-Object {
            [Math]::Abs([double]$_.level_numeric - $sLevel) -le 3 -and
            (Get-ToneDistance $sTone $_.primary_tone) -le $SAMELINE_MAX_DIST
        })
    }
    $darker = @($nearby | Where-Object { [double]$_.level_numeric -lt $sLevel } | Sort-Object { [double]$_.level_numeric } -Descending | Select-Object -First 1)
    if ($darker.Count -gt 0) { $sameLine += $darker[0].shade_id }
    $lighter = @($nearby | Where-Object { [double]$_.level_numeric -gt $sLevel } | Sort-Object { [double]$_.level_numeric } | Select-Object -First 1)
    if ($lighter.Count -gt 0) { $sameLine += $lighter[0].shade_id }
    $warmer = @($nearby | Where-Object { $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -gt $sRank } | Sort-Object { (Get-ToneRank $_.primary_tone) - $sRank } | Select-Object -First 1)
    if ($warmer.Count -gt 0) { $sameLine += $warmer[0].shade_id }
    $cooler = @($nearby | Where-Object { $_.shade_id -notin $sameLine -and (Get-ToneRank $_.primary_tone) -lt $sRank -and (Get-ToneRank $_.primary_tone) -ge 0 } | Sort-Object { $sRank - (Get-ToneRank $_.primary_tone) } | Select-Object -First 1)
    if ($cooler.Count -gt 0) { $sameLine += $cooler[0].shade_id }

    $crossToneList = @()
    foreach ($lv in @([string]($sLevel-0.5), [string]$sLevel, [string]($sLevel+0.5))) {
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
    foreach ($tid in (@($bestMatch)+@($salonSection)+@($diySection)+@($sameLine)+@($crossTone))) {
        if (-not $byId.ContainsKey($tid)) { continue }
        $w = Get-Warning $s $byId[$tid]
        if ($w) { $warnings[$tid] = $w; $warningCounts[$w.tier] = 1 + [int]$warningCounts[$w.tier] }
    }

    if ($bestMatch.Count -eq 0 -and $salonSection.Count -eq 0 -and $diySection.Count -eq 0) { $emptyShades++ }

    $conversions[$s.shade_id] = @{
        best_match = @($bestMatch)
        sections = @{ salon=@($salonSection); diy=@($diySection); same_line=@($sameLine); cross_tone=@($crossTone) }
        warnings = $warnings
    }
    $totalLinks += $bestMatch.Count + $salonSection.Count + $diySection.Count + $sameLine.Count + $crossTone.Count
}

$conversions | ConvertTo-Json -Depth 10 | Out-File $convPath -Encoding UTF8

# Auto-copy to Astro src so npm run build never picks up stale conversions
$srcConvPath = "C:\Users\Holla\Downloads\haircolorsite\src\data\shade_conversions.json"
Copy-Item -LiteralPath $convPath -Destination $srcConvPath -Force
Write-Host "Copied shade_conversions.json -> src/data/" -ForegroundColor Green

Write-Host "`n========== V7 COMPLETE ==========" -ForegroundColor Cyan
Write-Host ("Total links:            {0,6}" -f $totalLinks)
Write-Host ("Empty shades:           {0,6}" -f $emptyShades)
Write-Host ("Excluded by purity:     {0,6}" -f $excludedByPurity)
Write-Host ("Critical warnings:      {0,6}" -f $warningCounts.critical)
Write-Host ("Caution warnings:       {0,6}" -f $warningCounts.caution)
Write-Host ("File size:              {0:N1} MB" -f ((Get-Item $convPath).Length / 1MB))
Write-Host ""
Write-Host "Best Match distribution:" -ForegroundColor Cyan
foreach ($k in ($bestMatchCounts.Keys | Sort-Object)) { Write-Host ("  {0} best matches: {1,5} shades" -f $k, $bestMatchCounts[$k]) }

Write-Host "`n========== VERIFICATION ==========" -ForegroundColor Cyan

# Check 1: 4G best matches
$c4g = $shades | Where-Object { $_.product_line -eq "Color Charm Permanent Liquid" -and $_.shade_code -eq "4G" } | Select-Object -First 1
if ($c4g) {
    $bm = @($conversions[$c4g.shade_id].best_match)
    $pass = if ($bm.Count -ge 2) { "PASS" } else { "FAIL" }
    $color = if ($bm.Count -ge 2) { "Green" } else { "Red" }
    Write-Host ("Check 1: 4G Best Match count = {0} [{1}]" -f $bm.Count, $pass) -ForegroundColor $color
}

# Check 2: 09V must NOT contain Pink Shimmer
$c09v = $shades | Where-Object { $_.product_line -eq "Shades EQ Gloss" -and $_.shade_code -eq "09V" } | Select-Object -First 1
$pinkShimmer = $shades | Where-Object { $_.product_line -eq "Shinefinity" -and $_.shade_code -eq "09/65" } | Select-Object -First 1
if ($c09v -and $pinkShimmer) {
    $conv = $conversions[$c09v.shade_id]
    $allIds = @($conv.best_match) + @($conv.sections.salon) + @($conv.sections.diy)
    $hasPink = $pinkShimmer.shade_id -in $allIds
    $pass = if (-not $hasPink) { "PASS" } else { "FAIL" }
    $color = if (-not $hasPink) { "Green" } else { "Red" }
    Write-Host ("Check 2: 09V contains Pink Shimmer? {0} [{1}]" -f $(if($hasPink){"YES"}else{"NO"}), $pass) -ForegroundColor $color
}

# Check 3: 06T Titanium cross-tone cool count
$coolTones = @("Blue","Titanium","Silver","Ash","Matte","Cendre","Violet","Pearl","Iridescent")
$c06T = $shades | Where-Object { $_.primary_tone -eq "Titanium" } | Select-Object -First 1
if ($c06T) {
    $conv = $conversions[$c06T.shade_id]
    $ctTones = @()
    foreach ($tid in $conv.sections.cross_tone) {
        if ($byId.ContainsKey($tid)) { $ctTones += $byId[$tid].primary_tone }
    }
    $coolCount = @($ctTones | Where-Object { $_ -in $coolTones }).Count
    $pass = if ($coolCount -ge 2) { "PASS" } else { "FAIL" }
    $color = if ($coolCount -ge 2) { "Green" } else { "Red" }
    Write-Host ("Check 3: 06T cross-tone cool = {0}/{1} [{2}]" -f $coolCount, $ctTones.Count, $pass) -ForegroundColor $color
    foreach ($tid in $conv.sections.cross_tone) {
        if ($byId.ContainsKey($tid)) { $t = $byId[$tid]; Write-Host ("   -> {0,-8} {1,-36} {2,-30} [{3}]" -f $t.shade_code, $t.shade_name, $t.product_line, $t.primary_tone) }
    }
}

# Check 4: Kenra 6BC should now be Brown, not Blue
$kenra6bc = $shades | Where-Object { $_.product_line -eq "Permanent Color" -and $_.shade_code -eq "6BC" } | Select-Object -First 1
if ($kenra6bc) {
    $pass = if ($kenra6bc.primary_tone -eq "Brown") { "PASS" } else { "FAIL" }
    $color = if ($kenra6bc.primary_tone -eq "Brown") { "Green" } else { "Red" }
    Write-Host ("Check 4: Kenra 6BC primary_tone = '{0}' [{1}]" -f $kenra6bc.primary_tone, $pass) -ForegroundColor $color
}

# Check 5: Joico 6BA should stay Blue
$joico6ba = $shades | Where-Object { $_.product_line -eq "LumiShine Permanent Creme Color" -and $_.shade_code -eq "6BA" } | Select-Object -First 1
if ($joico6ba) {
    $pass = if ($joico6ba.primary_tone -eq "Blue") { "PASS" } else { "FAIL" }
    $color = if ($joico6ba.primary_tone -eq "Blue") { "Green" } else { "Red" }
    Write-Host ("Check 5: Joico 6BA primary_tone = '{0}' [{1}]" -f $joico6ba.primary_tone, $pass) -ForegroundColor $color
}

Write-Host "`n========== PREVIEW ==========" -ForegroundColor Cyan
function Show-S($sid) {
    if (-not $byId.ContainsKey($sid) -or -not $conversions.ContainsKey($sid)) { return }
    $s = $byId[$sid]; $c = $conversions[$sid]
    $conf = if ($confLookup.ContainsKey($sid)) { $confLookup[$sid].ToUpper() } else { "?" }
    Write-Host ""
    Write-Host ("=== {0} {1}  ({2} | L{3} | {4} | {5}) ===" -f $s.shade_code, $s.shade_name, $s.product_line, $s.level_numeric, $s.primary_tone, $conf) -ForegroundColor Yellow
    $bm = @($c.best_match)
    if ($bm.Count -gt 0) {
        Write-Host ("  BEST MATCH ({0}):" -f $bm.Count) -ForegroundColor Green
        foreach ($tid in $bm) {
            if (-not $byId.ContainsKey($tid)) { continue }
            $t = $byId[$tid]
            $w = ""; if ($c.warnings -and $c.warnings.PSObject.Properties.Name -contains $tid) { $w = "  [" + $c.warnings.$tid.tier.ToUpper() + "]" }
            Write-Host ("    {0,-10} {1,-36} {2,-42}{3}" -f $t.shade_code, $t.shade_name, $t.product_line, $w)
        }
    } else { Write-Host "  BEST MATCH: (none)" -ForegroundColor DarkGray }
    foreach ($sec in @("salon","diy","same_line","cross_tone")) {
        $items = @($c.sections.$sec)
        if ($items.Count -gt 0) {
            Write-Host ("  {0} ({1}):" -f $sec.ToUpper(), $items.Count) -ForegroundColor DarkCyan
            foreach ($tid in $items) {
                if (-not $byId.ContainsKey($tid)) { continue }
                $t = $byId[$tid]
                $w = ""; if ($c.warnings -and $c.warnings.PSObject.Properties.Name -contains $tid) { $w = "  [" + $c.warnings.$tid.tier.ToUpper() + "]" }
                Write-Host ("    {0,-10} {1,-36} {2,-42}{3}" -f $t.shade_code, $t.shade_name, $t.product_line, $w)
            }
        }
    }
}

$previewShades = @()
$p = $shades | Where-Object { $_.product_line -eq "Shades EQ Gloss" -and [double]$_.level_numeric -eq 9 -and $_.primary_tone -eq "Violet" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.primary_tone -eq "Titanium" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.product_line -eq "Color Charm Permanent Liquid" -and $_.shade_code -eq "4G" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }

foreach ($pid2 in $previewShades) { Show-S $pid2 }
