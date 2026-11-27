$root = "C:\Users\Holla\Downloads\haircolorsite\site"
$v7Path = "C:\Users\Holla\Downloads\haircolorsite\generate_conversions_v7.ps1"

Write-Host "Reading v7" -ForegroundColor Cyan
$v7 = [IO.File]::ReadAllText($v7Path, [Text.Encoding]::UTF8)
if ($v7 -match "^\uFEFF") { $v7 = $v7.Substring(1) }

$gwMatch = [regex]::Match($v7, '(?s)function Get-Warning \{.*?\n\}')
if (-not $gwMatch.Success) {
    Write-Host "ERROR: Get-Warning not found" -ForegroundColor Red
    exit 1
}
$gwBody = $gwMatch.Value
Write-Host ("Function body: {0} chars" -f $gwBody.Length) -ForegroundColor Green

if ($gwBody -match 'high-lift series') {
    Write-Host "Triggers already present. Skipping." -ForegroundColor Yellow
} else {
    Write-Host "Inserting 4 new warning triggers" -ForegroundColor Cyan

    $newChecks = @"


    # NEW TRIGGER 1: High-Lift target Level 11/12
    if ([double]$t.level_numeric -ge 11) {
        return @{tier="critical"; message="Target is Level 11/12 high-lift series - NOT a toner for pre-lightened hair. High-lift lifts natural 6-8 to 9-10 with 30-40 vol. Applying to bleached 11/12 hair will over-process and muddy."}
    }

    # NEW TRIGGER 2: Acidic demi to alkaline demi
    if ($sFam -eq "demi" -and $tFam -eq "demi") {
        $sFT = [string]$sInfo.formula_type
        $tFT = [string]$tInfo.formula_type
        if ($sFT -match "Acidic" -and $tFT -notmatch "Acidic") {
            return @{tier="caution"; message="Acidic demi to alkaline demi: alkaline can lift virgin roots 0.5-1 level (hot roots). Process minimum time or pre-tone."}
        }
    }

    # NEW TRIGGER 3: Warm base to pure ash
    if ($s.base_pigment_color -and $t.base_pigment_color) {
        $sBase = [string]$s.base_pigment_color
        $tBase = [string]$t.base_pigment_color
        if (($sBase -match "Warm|Beige|Brown") -and ($tBase -match "Blue|Ash")) {
            return @{tier="caution"; message="Warm base to pure ash: pure ash over porous or high-lift hair can grab green/muddy. Pre-tone warm or dilute ash 20-30 percent with neutral."}
        }
    }

    # NEW TRIGGER 4: Developer volume mismatch
    if ($sInfo.recommended_developer -and $tInfo.recommended_developer) {
        $sDev = [string]$sInfo.recommended_developer
        $tDev = [string]$tInfo.recommended_developer
        if (($sDev -match "40 vol") -and ($tDev -notmatch "40 vol")) {
            return @{tier="caution"; message="Source uses 40 vol for lift; target caps at 30 vol. Same lift needs extended processing (damage risk) or lower level."}
        }
    }
"@

    $lastIdx = $gwBody.LastIndexOf('return $null')
    if ($lastIdx -lt 0) {
        Write-Host "ERROR: return null not found" -ForegroundColor Red
        exit 1
    }

    $patchedGw = $gwBody.Substring(0, $lastIdx) + $newChecks + "`n    " + $gwBody.Substring($lastIdx)
    $v7 = $v7.Replace($gwBody, $patchedGw)

    [IO.File]::WriteAllText($v7Path, $v7, [Text.UTF8Encoding]::new($true))
    Write-Host "4 triggers inserted, file saved with UTF-8 BOM" -ForegroundColor Green
}

Write-Host "Syntax check on v7" -ForegroundColor Cyan
$tokens = $null
$errors = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile($v7Path, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) {
    Write-Host ("SYNTAX ERRORS in v7: {0}" -f $errors.Count) -ForegroundColor Red
    $errors | Select-Object -First 10 | ForEach-Object {
        Write-Host ("  Line {0}: {1}" -f $_.Extent.StartLineNumber, $_.Message) -ForegroundColor Red
    }
    exit 1
}
Write-Host "Syntax OK" -ForegroundColor Green

Write-Host "Verifying 4 triggers present" -ForegroundColor Cyan
$reRead = [IO.File]::ReadAllText($v7Path, [Text.Encoding]::UTF8)
if ($reRead -match "^\uFEFF") { $reRead = $reRead.Substring(1) }
$finalGw = [regex]::Match($reRead, '(?s)function Get-Warning \{.*?\n\}').Value
$has1 = $finalGw -match 'high-lift series'
$has2 = $finalGw -match 'Acidic demi to alkaline'
$has3 = $finalGw -match 'Warm base to pure ash'
$has4 = $finalGw -match 'caps at 30 vol'
Write-Host ("  Trigger 1 (high-lift):   {0}" -f $(if($has1){'YES'}else{'NO'})) -ForegroundColor $(if($has1){'Green'}else{'Red'})
Write-Host ("  Trigger 2 (acid->alk):   {0}" -f $(if($has2){'YES'}else{'NO'})) -ForegroundColor $(if($has2){'Green'}else{'Red'})
Write-Host ("  Trigger 3 (warm->ash):   {0}" -f $(if($has3){'YES'}else{'NO'})) -ForegroundColor $(if($has3){'Green'}else{'Red'})
Write-Host ("  Trigger 4 (dev volume):  {0}" -f $(if($has4){'YES'}else{'NO'})) -ForegroundColor $(if($has4){'Green'}else{'Red'})

if (-not ($has1 -and $has2 -and $has3 -and $has4)) {
    Write-Host "Not all triggers present. Aborting." -ForegroundColor Red
    exit 1
}

Write-Host "" -ForegroundColor Cyan
Write-Host "Running v7 (15-20 min)" -ForegroundColor Cyan
Write-Host "Do not close this window. Progress every 500 shades." -ForegroundColor Yellow
$start = Get-Date
& $v7Path
$elapsed = (Get-Date) - $start
Write-Host ("v7 complete in {0}m {1}s" -f $elapsed.Minutes, $elapsed.Seconds) -ForegroundColor Green

$outPath = "$root\src\data\shade_conversions.json"
if (-not (Test-Path -LiteralPath $outPath)) {
    Write-Host "OUTPUT MISSING" -ForegroundColor Red
    exit 1
}

$outSize = [math]::Round((Get-Item -LiteralPath $outPath).Length / 1MB, 1)
Write-Host ("shade_conversions.json: {0} MB" -f $outSize) -ForegroundColor Green

$raw = [IO.File]::ReadAllText($outPath, [Text.Encoding]::UTF8)
if ($raw -match "^\uFEFF") { $raw = $raw.Substring(1) }
$convs = $raw | ConvertFrom-Json

$critical = 0
$caution = 0
$trigger1 = 0
$trigger2 = 0
$trigger3 = 0
$trigger4 = 0
foreach ($prop in $convs.PSObject.Properties) {
    $w = $prop.Value.warnings
    if ($w) {
        foreach ($wp in $w.PSObject.Properties) {
            $tier = $wp.Value.tier
            $msg = [string]$wp.Value.message
            if ($tier -eq 'critical') { $critical++ }
            elseif ($tier -eq 'caution') { $caution++ }
            if ($msg -match 'high-lift') { $trigger1++ }
            if ($msg -match 'Acidic demi to alkaline') { $trigger2++ }
            if ($msg -match 'Warm base to pure ash') { $trigger3++ }
            if ($msg -match 'caps at 30 vol') { $trigger4++ }
        }
    }
}

Write-Host ""
Write-Host "Warning distribution:" -ForegroundColor Cyan
Write-Host ("  Total critical:  {0}" -f $critical)
Write-Host ("  Total caution:   {0}" -f $caution)
Write-Host ""
Write-Host "New trigger fires:" -ForegroundColor Cyan
Write-Host ("  Trigger 1 (high-lift):   {0}" -f $trigger1) -ForegroundColor $(if($trigger1 -gt 0){'Green'}else{'Yellow'})
Write-Host ("  Trigger 2 (acid->alk):   {0}" -f $trigger2) -ForegroundColor $(if($trigger2 -gt 0){'Green'}else{'Yellow'})
Write-Host ("  Trigger 3 (warm->ash):   {0}" -f $trigger3) -ForegroundColor $(if($trigger3 -gt 0){'Green'}else{'Yellow'})
Write-Host ("  Trigger 4 (dev volume):  {0}" -f $trigger4) -ForegroundColor $(if($trigger4 -gt 0){'Green'}else{'Yellow'})
Write-Host ""
Write-Host "PHASE 1B COMPLETE" -ForegroundColor Green