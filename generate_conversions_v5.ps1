# ================================================================
# v5 Generator — applies only fixes the diagnostic proves
# + confidence_flag layer
# ================================================================

$shadesPath = "C:\Users\Holla\Downloads\haircolorsite\parsed\hair_shades.json"
$brandsPath = "C:\Users\Holla\Downloads\haircolorsite\parsed\brand_lines.json"
$convPath   = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_conversions.json"
$confPath   = "C:\Users\Holla\Downloads\haircolorsite\parsed\shade_confidence.json"

# ---- Step A: Patch hair_shades.json (Matt->Matte, Shades EQ M->Matte) ----
Write-Host "=== A. Patching hair_shades.json ===" -ForegroundColor Cyan
$shades = Get-Content $shadesPath -Raw -Encoding UTF8 | ConvertFrom-Json
$mattPatched = 0; $seqPatched = 0
foreach ($s in $shades) {
    if ($s.primary_tone -eq "Matt")   { $s.primary_tone = "Matte";   $mattPatched++ }
    if ($s.secondary_tone -eq "Matt") { $s.secondary_tone = "Matte"; $mattPatched++ }
    if ($s.product_line -eq "Shades EQ Gloss" -and $s.primary_tone -eq "Mocha") {
        $s.primary_tone = "Matte"; $seqPatched++
    }
}
$shades | ConvertTo-Json -Depth 10 | Out-File $shadesPath -Encoding UTF8
Write-Host ("  Matt->Matte: {0} fields | ShadesEQ Mocha->Matte: {1} shades" -f $mattPatched, $seqPatched) -ForegroundColor Green

# ---- Step B: Confidence flags ----
Write-Host "`n=== B. Computing confidence flags ===" -ForegroundColor Cyan
function Get-Confidence($s) {
    $tone = [string]$s.primary_tone
    $reflect = [int]$s.reflect
    if ([string]::IsNullOrEmpty($tone) -or $tone -eq "Unknown") { return "low" }
    if ($tone -in @("Mocha","Brown","Chocolate","Natural","Grey")) { return "medium" }
    if ($reflect -eq 8) { return "medium" }
    if ($s.tone_from_fallback) { return "medium" }
    $expected = @{
        "Neutral"=@(0); "Ash"=@(1); "Cendre"=@(1); "Silver"=@(1); "Sandre"=@(1); "Titanium"=@(1)
        "Iridescent"=@(2); "Pearl"=@(2); "Blue"=@(2)
        "Gold"=@(3); "Beige"=@(3); "Warm"=@(3)
        "Copper"=@(4)
        "Mahogany"=@(5)
        "Red"=@(6)
        "Matte"=@(7); "Green"=@(7)
    }
    if ($expected.ContainsKey($tone) -and $reflect -in $expected[$tone]) { return "high" }
    return "medium"
}
$confidence = @{}
$confCounts = @{high=0; medium=0; low=0}
foreach ($s in $shades) {
    $c = Get-Confidence $s
    $confidence[$s.shade_id] = $c
    $confCounts[$c]++
}
$confidence | ConvertTo-Json -Depth 5 | Out-File $confPath -Encoding UTF8
Write-Host ("  high: {0} | medium: {1} | low: {2}" -f $confCounts.high, $confCounts.medium, $confCounts.low) -ForegroundColor Green

# ---- Step C: Setup ----
$brands = Get-Content $brandsPath -Raw -Encoding UTF8 | ConvertFrom-Json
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
    "Violet"=6; "Pearl"=7; "Iridescent"=8; "Neutral"=9; "Jade"=9;
    "Beige"=10; "Warm"=11; "Gold"=12; "Brown"=13; "Chocolate"=13;
    "Copper"=14; "Mahogany"=15; "Orange"=15; "Red"=16; "Pink"=17
}
function Get-ToneRank($tone) { if ($toneRank.ContainsKey([string]$tone)) { return $toneRank[[string]$tone] }; return -1 }
function Get-ToneDistance($a, $b) {
    $ra = Get-ToneRank $a; $rb = Get-ToneRank $b
    if ($ra -lt 0 -or $rb -lt 0) { return 99 }
    return [Math]::Abs($ra - $rb)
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
    # STRONGER PURITY PENALTY
    if (-not $sSec -and $tSec) { $score -= 10 }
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
    return $null
}

$BEST_MATCH_MIN_SCORE = 18
$SECTION_MIN_SCORE    = 13
$SAMELINE_MAX_DIST    = 3

# ---- Step D: Main conversion loop ----
Write-Host "`n=== C. Generating conversions ===" -ForegroundColor Cyan
$conversions = @{}
$totalLinks = 0; $emptyShades = 0
$warningCounts = @{critical=0; caution=0}
$bestMatchCounts = @{}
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

    # FIX: Best Match = top 3 from FULL candidate pool (not one per category)
    $allCandidates = @($salonSorted) + @($diySorted) + @($retailSorted) + @($sameSorted)
    $allCandidates = @($allCandidates | Sort-Object -Property @(
        @{Expression={Get-MatchScore $s $_}; Descending=$true},
        @{Expression={$_.shade_id}; Descending=$false}
    ) | Select-Object -Unique)
    $bestMatch = @($allCandidates | Where-Object { (Get-MatchScore $s $_) -ge $BEST_MATCH_MIN_SCORE } | Select-Object -First 3 | ForEach-Object { $_.shade_id })

    $k = $bestMatch.Count; $bestMatchCounts[$k] = 1 + [int]$bestMatchCounts[$k]

    # Sections exclude best matches
    $salonSection = @($salonSorted | Where-Object { $_.shade_id -notin $bestMatch -and (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 7 | ForEach-Object { $_.shade_id })
    $diySection   = @($diySorted   | Where-Object { $_.shade_id -notin $bestMatch -and (Get-MatchScore $s $_) -ge $SECTION_MIN_SCORE } | Select-Object -First 5 | ForEach-Object { $_.shade_id })

    # Same-line: capped at tone distance 3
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

    # Cross-tone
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

Write-Host "`n========== V5 COMPLETE ==========" -ForegroundColor Cyan
Write-Host ("Total links:            {0,6}" -f $totalLinks)
Write-Host ("Empty shades:           {0,6}" -f $emptyShades)
Write-Host ("Critical warnings:      {0,6}" -f $warningCounts.critical)
Write-Host ("Caution warnings:       {0,6}" -f $warningCounts.caution)
Write-Host ("File size:              {0:N1} MB" -f ((Get-Item $convPath).Length / 1MB))
Write-Host ""
Write-Host "Best Match distribution:" -ForegroundColor Cyan
foreach ($k in ($bestMatchCounts.Keys | Sort-Object)) { Write-Host ("  {0} best matches: {1,5} shades" -f $k, $bestMatchCounts[$k]) }

# ---- Verification checks ----
Write-Host "`n========== VERIFICATION ==========" -ForegroundColor Cyan

# Check 1: 4G Color Charm should now have 3 Best Matches
$c4g = $shades | Where-Object { $_.product_line -eq "Color Charm Permanent Liquid" -and $_.shade_code -eq "4G" } | Select-Object -First 1
if ($c4g) {
    $bm = @($conversions[$c4g.shade_id].best_match)
    Write-Host ("Check 1: 4G Color Charm Best Match count = {0} (was 1 before fix)" -f $bm.Count) -ForegroundColor $(if($bm.Count -ge 2){"Green"}else{"Red"})
}

# Check 2: 09V Platinum Ice should NOT contain Pink Shimmer (09/65)
$c09v = $shades | Where-Object { $_.product_line -eq "Shades EQ Gloss" -and $_.shade_code -eq "09V" } | Select-Object -First 1
if ($c09v) {
    $pinkShimmer = $shades | Where-Object { $_.product_line -eq "Shinefinity" -and $_.shade_code -eq "09/65" } | Select-Object -First 1
    if ($pinkShimmer) {
        $conv = $conversions[$c09v.shade_id]
        $hasPink = ($pinkShimmer.shade_id -in @($conv.best_match)) -or ($pinkShimmer.shade_id -in @($conv.sections.salon))
        Write-Host ("Check 2: 09V still contains Pink Shimmer? {0} (should be NO)" -f $(if($hasPink){"YES-BAD"}else{"NO-GOOD"})) -ForegroundColor $(if($hasPink){"Red"}else{"Green"})
    }
}

# Check 3: 06T Iron should NOT contain Ruby (Red)
$c06T = $shades | Where-Object { $_.primary_tone -eq "Titanium" } | Select-Object -First 1
if ($c06T) {
    $conv = $conversions[$c06T.shade_id]
    $allIds = @($conv.best_match) + @($conv.sections.salon) + @($conv.sections.diy) + @($conv.sections.same_line)
    $rubyIds = @($allIds | Where-Object { $byId.ContainsKey($_) -and $byId[$_].primary_tone -eq "Red" })
    Write-Host ("Check 3: {0} contains Red-family matches? {1} (should be NO)" -f $c06T.shade_code, $(if($rubyIds.Count -gt 0){"YES-BAD ($($rubyIds.Count))"}else{"NO-GOOD"})) -ForegroundColor $(if($rubyIds.Count -gt 0){"Red"}else{"Green"})
}

# ---- Preview ----
Write-Host "`n========== PREVIEW ==========" -ForegroundColor Cyan
function Show-S($sid) {
    if (-not $byId.ContainsKey($sid) -or -not $conversions.ContainsKey($sid)) { return }
    $s = $byId[$sid]; $c = $conversions[$sid]
    $conf = $confidence[$sid].ToUpper()
    Write-Host ""
    Write-Host ("=== {0} {1}  ({2} | L{3} | {4} | {5}) ===" -f $s.shade_code, $s.shade_name, $s.product_line, $s.level_numeric, $s.primary_tone, $conf) -ForegroundColor Yellow
    $bm = @($c.best_match)
    if ($bm.Count -gt 0) {
        Write-Host "  BEST MATCH:" -ForegroundColor Green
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
$p = $shades | Where-Object { $_.product_line -eq "Igora Royal" -and [double]$_.level_numeric -eq 6 -and $_.primary_tone -eq "Neutral" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.product_line -eq "Color Charm Permanent Liquid" -and $_.shade_code -eq "4G" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.product_line -eq "ChromaSilk VIVIDS" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.product_line -eq "Anti-Aging Permanent Liqui-Creme" -and [bool]$_.is_grey_coverage } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }
$p = $shades | Where-Object { $_.primary_tone -eq "Titanium" } | Select-Object -First 1
if ($p) { $previewShades += $p.shade_id }

foreach ($pid2 in $previewShades) { Show-S $pid2 }
