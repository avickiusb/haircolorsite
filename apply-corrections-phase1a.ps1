$root = "C:\Users\Holla\Downloads\haircolorsite\site"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

function Load-Json($path) {
    $raw = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    if ($raw -match "^\uFEFF") { $raw = $raw.Substring(1) }
    return $raw | ConvertFrom-Json
}
function Save-Json($path, $data) {
    $json = $data | ConvertTo-Json -Depth 10
    [IO.File]::WriteAllText($path, $json, $utf8NoBom)
}
function Get-FormulaFamily($formulaType) {
    if (-not $formulaType) { return 'unknown' }
    if ($formulaType -match 'Semi-Permanent') { return 'semi' }
    if ($formulaType -match 'Demi-Permanent') { return 'demi' }
    if ($formulaType -match 'Permanent') { return 'permanent' }
    return 'unknown'
}

# STEP 1: Load
Write-Host "=== Step 1: Load data ===" -ForegroundColor Cyan
$shades = Load-Json "$root\src\data\hair_shades.json"
$brands = Load-Json "$root\src\data\brand_lines.json"
$rules = Load-Json "$root\src\data\level_chemistry_rules.json"
Write-Host ("  Shades: {0}, Brands: {1}, Rules: {2}" -f $shades.Count, $brands.Count, $rules.Count) -ForegroundColor Green

$lineFormula = @{}
foreach ($b in $brands) { $lineFormula[$b.product_line] = Get-FormulaFamily $b.formula_type }

# STEP 2: Specific shade fixes
Write-Host "`n=== Step 2: Specific shade fixes ===" -ForegroundColor Cyan
$specFixes = 0
foreach ($s in $shades) {
    if ($s.product_line -eq 'Chromatics' -and $s.shade_code -eq '3Vb' -and $s.secondary_tone -eq 'Blue') {
        $s.secondary_tone = 'Brown'; $s.base_pigment_color = 'Violet-Brown Base'
        Write-Host "  Fixed Chromatics 3Vb: Blue -> Brown" -ForegroundColor Yellow; $specFixes++
    }
    if ($s.product_line -eq 'Shades EQ Gloss' -and $s.shade_code -eq '02ABn') {
        $s.shade_code = '02ABN'; $s.normalized_shade_code = '02abn'
        Write-Host "  Fixed 02ABn -> 02ABN" -ForegroundColor Yellow; $specFixes++
    }
    if ($s.product_line -eq 'Illumina Color' -and $s.shade_code -eq '5/43' -and $s.shade_name -eq 'Light Brown Red Gold') {
        $s.shade_name = 'Light Brown Copper Gold'
        Write-Host "  Fixed Illumina 5/43 name" -ForegroundColor Yellow; $specFixes++
    }
    if ($s.secondary_tone -eq 'w') {
        $s.secondary_tone = 'Warm'
        Write-Host ("  Fixed {0} {1}: 'w' -> 'Warm'" -f $s.product_line, $s.shade_code) -ForegroundColor Yellow; $specFixes++
    }
}
Write-Host ("  Specific fixes: {0}" -f $specFixes) -ForegroundColor Green

# STEP 3: Recompute grey coverage
Write-Host "`n=== Step 3: Recompute is_grey_coverage ===" -ForegroundColor Cyan
$flipped = 0; $greyTotal = 0
foreach ($s in $shades) {
    $lineFam = $lineFormula[$s.product_line]
    $old = [bool]$s.is_grey_coverage
    $isGrey = $false
    if ($lineFam -eq 'permanent') {
        $code = [string]$s.shade_code; $name = [string]$s.shade_name; $tone = [string]$s.primary_tone
        if ($tone -eq 'Neutral' -or $tone -eq 'Natural') { $isGrey = $true }
        elseif ($code -match '^\d{1,2}[.,]?\d?$') { $isGrey = $true }
        elseif ($code -match '[\/\-\.][0N]{1,2}$') { $isGrey = $true }
        elseif ($code -match 'NN|00') { $isGrey = $true }
        elseif ($name -match 'Natural|Cover Plus|Extra Coverage') { $isGrey = $true }
    }
    if ($isGrey) { $greyTotal++; if (-not $old) { $flipped++ } }
    elseif ($old) { $flipped++ }
    $s.is_grey_coverage = $isGrey
}
Write-Host ("  Total grey coverage: {0} (flipped {1} from prior state)" -f $greyTotal, $flipped) -ForegroundColor Green

# STEP 4: Chemistry rules 11-12
Write-Host "`n=== Step 4: Chemistry rules 11-12 ===" -ForegroundColor Cyan
foreach ($r in $rules) {
    if ($r.level_id -eq 11) {
        $r.exposed_underlying_pigment = "Very Pale Yellow (manufacturer high-lift series - not a natural hair level)"
        $r.neutralizing_base_required = "Violet-Pearl toner only; high-lift 11-series lifts natural 6-8 to 9-10 with 30-40 vol developer - never apply to pre-lightened 11 hair"
        Write-Host "  Fixed Level 11" -ForegroundColor Yellow
    }
    if ($r.level_id -eq 12) {
        $r.exposed_underlying_pigment = "Near-White (manufacturer high-lift series - not a natural hair level)"
        $r.neutralizing_base_required = "Violet, Pearl, or Silver toner only; high-lift 12-series lifts natural 6-8 to 9-10 with 30-40 vol developer - never apply to pre-lightened 12 hair"
        Write-Host "  Fixed Level 12" -ForegroundColor Yellow
    }
}

# STEP 5: Brand line formulas
Write-Host "`n=== Step 5: Brand line formula corrections ===" -ForegroundColor Cyan
$linePatches = @{
    'Evolution of the Color' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = "Alfaparf Oxid'o 10/20/30/40 vol (1:2 with Platinum 11)" }
    'Colorance' = @{ 'formula_type' = 'Demi-Permanent Acidic'; 'recommended_developer' = 'Goldwell Colorance Lotion 2% (7 vol)' }
    'Dia Light / Dia Color' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = 'DIActivateur 6 vol (1.8%), 9 vol (2.7%), or 15 vol (4.5%)' }
    'Chromatics' = @{ 'recommended_developer' = 'Redken Chromatics Oil in Cream Developer 10/20/30 vol' }
    'Color Gels Lacquers' = @{ 'recommended_developer' = 'Redken Pro-Oxide 10/20/30/40 vol' }
    'Color Charm Demi-Permanent' = @{ 'recommended_developer' = 'Wella Color Charm 10 Volume Cream Developer' }
    'Color Charm Permanent Liquid' = @{ 'recommended_developer' = 'Wella Color Charm 20 or 40 Volume Cream Developer' }
    'SoColor Pre-Bonded' = @{ 'recommended_developer' = 'Matrix 10/20/30/40 Volume Cream Developer' }
    'Anti-Aging Permanent Liqui-Creme' = @{ 'recommended_developer' = 'AGEbeautiful 10/20/30/40 Volume Cream Developer' }
    'INOA' = @{ 'recommended_developer' = 'INOA Oxydant Riche 10/20/30 vol (3%/6%/9%)' }
    'Majirel' = @{ 'recommended_developer' = 'Majirel Oxydant 12.5 vol (3.75%), 20 vol (6%), 30 vol (9%), 40 vol (12%)' }
    'Igora Vibrance' = @{ 'formula_type' = 'Demi-Permanent (Low-Alkaline MEA)'; 'recommended_developer' = 'Igora Vibrance Activator Lotion 1.9% (6 vol) or 4% (13 vol)' }
    'Color System' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = 'Kuul Cream Developer 10/20/30/40 vol' }
    'Yellow Color' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = 'Yellow Peroxide 5/10/20/30/40 vol (1:2 with Energy Series high-lift)' }
    'Salermvison' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = "Salerm Aloe Vera Oxidant 10/20/30/40 vol (1:1 for resistant grey; 1:2 with Blond Magic)" }
    'Pure Perfection' = @{ 'formula_type' = 'Permanent Oxidative (Ammonia-Free, PPD/PTD-Free)'; 'recommended_developer' = 'Welloxon Perfect 1.9% (6 vol), 3% (10 vol), 6% (20 vol), 9% (30 vol), or 12% (40 vol)' }
    'The Color XG' = @{ 'recommended_developer' = 'Paul Mitchell Cream Developer 5/10/20/30/40 vol' }
    'Revlonissimo Colorsmetique' = @{ 'default_mixing_ratio' = '1:1.5'; 'recommended_developer' = 'Revlonissimo Creme Peroxide 10/20/30/40 vol (1:3 for Intense Blonde HL)' }
}
$lineFixes = 0
foreach ($b in $brands) {
    if ($linePatches.ContainsKey($b.product_line)) {
        $patch = $linePatches[$b.product_line]
        foreach ($field in $patch.Keys) {
            if ($b.$field -ne $patch[$field]) {
                Write-Host ("  {0} - {1}: '{2}' -> '{3}'" -f $b.product_line, $field, $b.$field, $patch[$field]) -ForegroundColor DarkGray
                $b.$field = $patch[$field]; $lineFixes++
            }
        }
    }
}
Write-Host ("  Total line field fixes: {0}" -f $lineFixes) -ForegroundColor Green

# STEP 6: Save
Write-Host "`n=== Step 6: Saving files ===" -ForegroundColor Cyan
Save-Json "$root\src\data\hair_shades.json" $shades
Save-Json "$root\src\data\brand_lines.json" $brands
Save-Json "$root\src\data\level_chemistry_rules.json" $rules
Write-Host "  All 3 files saved (BOM-free)" -ForegroundColor Green

# STEP 7: Verify
Write-Host "`n=== Step 7: Verify ===" -ForegroundColor Cyan
$vShades = Load-Json "$root\src\data\hair_shades.json"
$vBrands = Load-Json "$root\src\data\brand_lines.json"
$vRules = Load-Json "$root\src\data\level_chemistry_rules.json"

$bomBytes = [IO.File]::ReadAllBytes("$root\src\data\hair_shades.json")
$hasBom = ($bomBytes.Length -ge 3 -and $bomBytes[0] -eq 0xEF -and $bomBytes[1] -eq 0xBB -and $bomBytes[2] -eq 0xBF)
Write-Host ("  BOM: {0}" -f $(if($hasBom){'YES-BAD'}else{'none-good'}))

$v3vb = $vShades | Where-Object { $_.product_line -eq 'Chromatics' -and $_.shade_code -eq '3Vb' } | Select-Object -First 1
Write-Host ("  3Vb secondary: '{0}' (expect Brown)" -f $v3vb.secondary_tone) -ForegroundColor $(if($v3vb.secondary_tone -eq 'Brown'){'Green'}else{'Red'})

$v02 = $vShades | Where-Object { $_.shade_code -eq '02ABN' } | Select-Object -First 1
Write-Host ("  02ABN exists: {0}" -f $(if($v02){'YES'}else{'NO'})) -ForegroundColor $(if($v02){'Green'}else{'Red'})

$v543 = $vShades | Where-Object { $_.product_line -eq 'Illumina Color' -and $_.shade_code -eq '5/43' } | Select-Object -First 1
Write-Host ("  5/43 name: '{0}'" -f $v543.shade_name) -ForegroundColor $(if($v543.shade_name -eq 'Light Brown Copper Gold'){'Green'}else{'Red'})

$greyCount = @($vShades | Where-Object { $_.is_grey_coverage -eq $true }).Count
Write-Host ("  Grey coverage count: {0}" -f $greyCount) -ForegroundColor Green

$r11 = $vRules | Where-Object { $_.level_id -eq 11 } | Select-Object -First 1
$r12 = $vRules | Where-Object { $_.level_id -eq 12 } | Select-Object -First 1
Write-Host ("  L11 updated: {0} | L12 updated: {1}" -f $(if($r11.exposed_underlying_pigment -match 'high-lift'){'YES'}else{'NO'}), $(if($r12.exposed_underlying_pigment -match 'high-lift'){'YES'}else{'NO'}))

$chrom = $vBrands | Where-Object { $_.product_line -eq 'Chromatics' } | Select-Object -First 1
Write-Host ("  Chromatics developer: '{0}'" -f $chrom.recommended_developer) -ForegroundColor $(if($chrom.recommended_developer -match 'Oil in Cream'){'Green'}else{'Red'})

$co = $vBrands | Where-Object { $_.product_line -eq 'Colorance' } | Select-Object -First 1
Write-Host ("  Colorance formula: '{0}'" -f $co.formula_type) -ForegroundColor $(if($co.formula_type -match 'Acidic'){'Green'}else{'Red'})

Write-Host "`n=== ALL PATCHES COMPLETE ===" -ForegroundColor Green
Write-Host "Next: run generate_conversions_v7.ps1 to regenerate with corrected tones" -ForegroundColor Yellow