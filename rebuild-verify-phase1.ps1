$root = "C:\Users\Holla\Downloads\haircolorsite\site"
$dist = "$root\dist"

Write-Host "=== Rebuilding site ===" -ForegroundColor Cyan
Set-Location $root
Remove-Item -Recurse -Force "$dist" -ErrorAction SilentlyContinue
Remove-Item -LiteralPath "$root\public\shade-index.json" -ErrorAction SilentlyContinue

$start = Get-Date
$output = & npm run build 2>&1 | Out-String
$elapsed = (Get-Date) - $start
Write-Host ("Build complete in {0}m {1}s" -f $elapsed.Minutes, $elapsed.Seconds) -ForegroundColor Green
$output | Select-String -Pattern 'page\(s\) built' | ForEach-Object { Write-Host $_.Line }

Write-Host ""
Write-Host "=== Phase 1A corrections (data changes) ===" -ForegroundColor Cyan

# Check 1: 3Vb shows "Violet Brown" not "Violet Blue"
$3vb = Get-ChildItem -Recurse "$dist\shade\chromatics" -Filter index.html -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '3vb' } | Select-Object -First 1
if ($3vb) {
    $html = [IO.File]::ReadAllText($3vb.FullName, [Text.Encoding]::UTF8)
    $hasBrown = $html -match 'Violet.*Brown|Brown.*Violet'
    $hasBlue = $html -match 'Violet.*Blue|Blue.*Violet'
    Write-Host ("  Chromat 3Vb: 'Violet Brown' present={0}, 'Violet Blue' present={1}" -f $(if($hasBrown){'YES'}else{'NO'}), $(if($hasBlue){'YES-BAD'}else{'NO'})) -ForegroundColor $(if($hasBrown -and -not $hasBlue){'Green'}else{'Red'})
} else {
    Write-Host "  Chromat 3Vb: page not found" -ForegroundColor Yellow
}

# Check 2: 02ABN casing
$02abn = Get-ChildItem -Recurse "$dist\shade\shades-eq-gloss" -Filter index.html -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '02abn' } | Select-Object -First 1
if ($02abn) {
    $html = [IO.File]::ReadAllText($02abn.FullName, [Text.Encoding]::UTF8)
    $hasUppercase = $html -match '02ABN'
    Write-Host ("  02ABN uppercase code: {0}" -f $(if($hasUppercase){'YES'}else{'NO'})) -ForegroundColor $(if($hasUppercase){'Green'}else{'Red'})
} else {
    Write-Host "  02ABN: page not found" -ForegroundColor Yellow
}

# Check 3: Illumina 5/43 name
$543 = Get-ChildItem -Recurse "$dist\shade\illumina-color" -Filter index.html -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '543' -or $_.FullName -match '5-43' } | Select-Object -First 1
if ($543) {
    $html = [IO.File]::ReadAllText($543.FullName, [Text.Encoding]::UTF8)
    $hasCorrectName = $html -match 'Light Brown Copper Gold'
    $hasOldName = $html -match 'Light Brown Red Gold'
    Write-Host ("  Illumina 5/43: 'Copper Gold'={0}, 'Red Gold'={1}" -f $(if($hasCorrectName){'YES'}else{'NO'}), $(if($hasOldName){'YES-BAD'}else{'NO'})) -ForegroundColor $(if($hasCorrectName -and -not $hasOldName){'Green'}else{'Red'})
} else {
    Write-Host "  Illumina 5/43: page not found" -ForegroundColor Yellow
}

# Check 4: Grey coverage count on rendered pages (sample)
$greySample = "$dist\shade\color-charm-permanent-liquid\6nn-intense-dark-blonde\index.html"
if (Test-Path -LiteralPath $greySample) {
    $html = [IO.File]::ReadAllText($greySample, [Text.Encoding]::UTF8)
    $hasGreyFaq = $html -match 'Yes.*grey coverage|formulated for grey'
    Write-Host ("  6NN grey coverage shown: {0}" -f $(if($hasGreyFaq){'YES'}else{'NO'})) -ForegroundColor $(if($hasGreyFaq){'Green'}else{'Yellow'})
}

Write-Host ""
Write-Host "=== Phase 1B corrections (warnings in JSON) ===" -ForegroundColor Cyan

$convRaw = [IO.File]::ReadAllText("$root\src\data\shade_conversions.json", [Text.Encoding]::UTF8)
if ($convRaw -match "^\uFEFF") { $convRaw = $convRaw.Substring(1) }
$convs = $convRaw | ConvertFrom-Json

$crit = 0; $cau = 0; $t1 = 0; $t2 = 0; $t3 = 0; $t4 = 0
foreach ($p in $convs.PSObject.Properties) {
    $w = $p.Value.warnings
    if ($w) {
        foreach ($wp in $w.PSObject.Properties) {
            $tier = $wp.Value.tier
            $msg = [string]$wp.Value.message
            if ($tier -eq 'critical') { $crit++ } elseif ($tier -eq 'caution') { $cau++ }
            if ($msg -match 'Target is Level 11') { $t1++ }
            if ($msg -match 'Acidic demi to alkaline') { $t2++ }
            if ($msg -match 'Warm base to pure ash') { $t3++ }
            if ($msg -match 'Source uses 40 vol') { $t4++ }
        }
    }
}
Write-Host ("  Critical: {0}" -f $crit)
Write-Host ("  Caution:  {0}" -f $cau)
Write-Host ("  T1 high-lift: {0}" -f $t1) -ForegroundColor $(if($t1 -gt 0){'Green'}else{'Red'})
Write-Host ("  T2 acid->alk: {0}" -f $t2) -ForegroundColor $(if($t2 -gt 0){'Green'}else{'Red'})
Write-Host ("  T3 warm->ash: {0}" -f $t3) -ForegroundColor $(if($t3 -gt 0){'Green'}else{'Yellow'})
Write-Host ("  T4 dev vol:   {0}" -f $t4) -ForegroundColor $(if($t4 -gt 0){'Green'}else{'Yellow'})

Write-Host ""
Write-Host "=== Phase 1A: brand line formula spot checks ===" -ForegroundColor Cyan

$brandsRaw = [IO.File]::ReadAllText("$root\src\data\brand_lines.json", [Text.Encoding]::UTF8)
if ($brandsRaw -match "^\uFEFF") { $brandsRaw = $brandsRaw.Substring(1) }
$brands = $brandsRaw | ConvertFrom-Json

$checks = @(
    @{ Line = 'Chromatics'; Expect = 'Oil in Cream' },
    @{ Line = 'Colorance'; Expect = 'Acidic' },
    @{ Line = 'Dia Light / Dia Color'; Expect = 'DIActivateur' },
    @{ Line = 'Pure Perfection'; Expect = 'Ammonia-Free' },
    @{ Line = 'Evolution of the Color'; Expect = '1:1.5' },
    @{ Line = 'Igora Vibrance'; Expect = 'Low-Alkaline' }
)
foreach ($c in $checks) {
    $line = $brands | Where-Object { $_.product_line -eq $c.Line } | Select-Object -First 1
    if ($line) {
        $combined = "$($line.formula_type) $($line.recommended_developer) $($line.default_mixing_ratio)"
        $found = $combined -match [regex]::Escape($c.Expect)
        Write-Host ("  {0,-25} contains '{1}': {2}" -f $c.Line, $c.Expect, $(if($found){'YES'}else{'NO'})) -ForegroundColor $(if($found){'Green'}else{'Red'})
    } else {
        Write-Host ("  {0}: line not found" -f $c.Line) -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "=== Phase 1A: Level 11/12 chemistry ===" -ForegroundColor Cyan

$rulesRaw = [IO.File]::ReadAllText("$root\src\data\level_chemistry_rules.json", [Text.Encoding]::UTF8)
if ($rulesRaw -match "^\uFEFF") { $rulesRaw = $rulesRaw.Substring(1) }
$rules = $rulesRaw | ConvertFrom-Json

$r11 = $rules | Where-Object { $_.level_id -eq 11 } | Select-Object -First 1
$r12 = $rules | Where-Object { $_.level_id -eq 12 } | Select-Object -First 1
Write-Host ("  Level 11 mentions high-lift: {0}" -f $(if($r11.exposed_underlying_pigment -match 'high-lift'){'YES'}else{'NO'})) -ForegroundColor $(if($r11.exposed_underlying_pigment -match 'high-lift'){'Green'}else{'Red'})
Write-Host ("  Level 12 mentions high-lift: {0}" -f $(if($r12.exposed_underlying_pigment -match 'high-lift'){'YES'}else{'NO'})) -ForegroundColor $(if($r12.exposed_underlying_pigment -match 'high-lift'){'Green'}else{'Red'})

Write-Host ""
Write-Host "=== Final page count ===" -ForegroundColor Cyan
$htmlCount = @(Get-ChildItem -Recurse $dist -Filter *.html).Count
Write-Host ("  Total pages: {0}" -f $htmlCount)

Write-Host ""
Write-Host "PHASE 1 COMPLETE" -ForegroundColor Green