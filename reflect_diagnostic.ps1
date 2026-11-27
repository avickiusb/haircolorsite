$path = "C:\Users\Holla\Downloads\haircolorsite\parsed\hair_shades.json"
$csvOut = "C:\Users\Holla\Downloads\haircolorsite\parsed\reflect_diagnostic.csv"
$shades = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json

# Standard reflect scale (validated in PART 1)
$reflectNames = @{0="Neutral";1="Ash";2="Violet";3="Gold";4="Copper";5="Mahogany";6="Red";7="Matte"}

function Get-PrimaryToneChar($code, $system) {
    $c = $code.Trim()
    switch ($system) {
        "wella_slash"      { if ($c -match '^[\d,\.]+/(\w+)') { return $matches[1].Substring(0,1) } }
        "loreal_dot"       { if ($c -match '^[\d,]+\.(\w+)') { return $matches[1].Substring(0,1) } }
        "schwarzkopf_dash" { if ($c -match '^[\d,\.]+-(\w+)') { return $matches[1].Substring(0,1) } }
        "shadeseq_letters" { if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) } }
        "redken_letters"   { if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) } }
        "goldwell_letters" { if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) } }
        "goldwell_elumen"  { if ($c -match '^(\w+)@') { return $matches[1].Substring(0,1) } }
        "wella_letters" {
            if ($c -match '^([A-Za-z])\d+$') { return $matches[1] }
            if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) }
        }
        "alphanumeric" {
            if ($c -match '^\d{3}([A-Za-z]+)$') { return $matches[1].Substring(0,1) }
            if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) }
        }
        default { if ($c -match '^\d+\s*([A-Za-z].*)$') { return $matches[1].Substring(0,1) } }
    }
    return $null
}

# ========== PART 1: What does each reflect index actually represent? ==========
Write-Host "`n=== PART 1: Validate reflect -> tone mapping ===" -ForegroundColor Cyan
Write-Host "(For each primary_tone we assigned, what reflect values appear?)`n"
$byPT = $shades | Group-Object primary_tone
Write-Host ("{0,-14} {1,5} | {2}" -f "Tone", "Count", "Reflect distribution")
foreach ($g in $byPT | Sort-Object Name) {
    $r = @{}
    foreach ($s in $g.Group) { $k = [int]$s.reflect; if (-not $r.ContainsKey($k)) { $r[$k]=0 }; $r[$k]++ }
    $dist = ($r.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)($($reflectNames[[int]$_.Key])):$($_.Value)" }) -join "  "
    Write-Host ("{0,-14} {1,5} | {2}" -f $g.Name, $g.Count, $dist)
}

# ========== PART 2: Per-system tone-char analysis ==========
Write-Host "`n=== PART 2: For each (notation_system, tone_char), what reflect dominates? ===" -ForegroundColor Cyan
$groups = @{}
foreach ($s in $shades) {
    $tc = Get-PrimaryToneChar $s.shade_code $s.notation_system
    if (-not $tc) { continue }
    $key = "$($s.notation_system)|||$tc"
    if (-not $groups.ContainsKey($key)) { $groups[$key] = @{system=$s.notation_system; tone=$tc; reflects=@{}; count=0} }
    $groups[$key].count++
    $k = [int]$s.reflect
    if (-not $groups[$key].reflects.ContainsKey($k)) { $groups[$key].reflects[$k]=0 }
    $groups[$key].reflects[$k]++
}

$results = @()
foreach ($k in $groups.Keys) {
    $g = $groups[$k]
    if ($g.count -lt 3) { continue }
    $dom = ($g.reflects.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1)
    $conf = [math]::Round(($dom.Value / $g.count) * 100, 1)
    $results += [PSCustomObject]@{
        system=$g.system; tone_char=$g.tone; count=$g.count
        dominant_reflect=$dom.Key; dominant_tone=$reflectNames[[int]$dom.Key]; confidence_pct=$conf
    }
}
Write-Host ("Total (system, tone_char) groups with >=3 shades: {0}" -f $results.Count)
$results | Sort-Object system, tone_char | Export-Csv -Path $csvOut -NoTypeInformation -Encoding UTF8
Write-Host ("Saved full report to: $csvOut")

# ========== PART 3: Compare our map to reflect truth ==========
Write-Host "`n=== PART 3: Our map vs reflect truth ===" -ForegroundColor Cyan
$ourMaps = @{
    "wella_slash"=@{"0"="Neutral";"1"="Ash";"2"="Matt";"3"="Gold";"4"="Red";"5"="Mahogany";"6"="Violet";"7"="Brown";"8"="Pearl";"9"="Cendre"}
    "loreal_dot"=@{"0"="Neutral";"1"="Ash";"2"="Iridescent";"3"="Gold";"4"="Copper";"5"="Mahogany";"6"="Red";"7"="Green";"8"="Mocha"}
    "schwarzkopf_dash"=@{"0"="Neutral";"1"="Sandre";"2"="Ash";"3"="Matt";"4"="Beige";"5"="Gold";"6"="Chocolate";"7"="Copper";"8"="Red";"9"="Violet"}
    "wella_letters"=@{"N"="Neutral";"A"="Ash";"B"="Brown";"C"="Cool";"G"="Gold";"W"="Warm";"R"="Red";"V"="Violet";"T"="Toner"}
    "shadeseq_letters"=@{"N"="Neutral";"A"="Ash";"B"="Blue";"C"="Copper";"G"="Gold";"P"="Pearl";"R"="Red";"T"="Titanium";"V"="Violet";"W"="Warm";"M"="Mocha"}
    "redken_letters"=@{"N"="Neutral";"A"="Ash";"B"="Blue";"C"="Copper";"G"="Gold";"M"="Mocha";"R"="Red";"V"="Violet";"W"="Warm"}
    "goldwell_letters"=@{"N"="Neutral";"A"="Ash";"B"="Brown";"G"="Gold";"K"="Copper";"M"="Matt";"P"="Pearl";"R"="Red";"S"="Silver";"V"="Violet"}
}

$familyOf = @{
    "Neutral"="neutral";"Ash"="cool";"Cendre"="cool";"Matt"="cool";"Green"="cool";"Blue"="cool";"Silver"="cool";"Titanium"="cool"
    "Violet"="violet";"Iridescent"="violet";"Pearl"="violet";"Mocha"="violet"
    "Gold"="warm";"Beige"="warm";"Warm"="warm";"Brown"="warm";"Chocolate"="warm";"Sandre"="warm"
    "Copper"="red";"Mahogany"="red";"Red"="red"
}

$mismatches = @()
Write-Host ("{0,-18} {1,-3} {2,-10} {3,-12} {4,6} {5,6}  {6}" -f "System","Chr","Our Map","Reflect","Conf%","Count","Status")
foreach ($r in ($results | Sort-Object system, tone_char)) {
    if (-not $ourMaps.ContainsKey($r.system)) { continue }
    $ours = $ourMaps[$r.system][$r.tone_char]
    if (-not $ours) { continue }
    $ourFam = $familyOf[$ours]; $refFam = $familyOf[$r.dominant_tone]
    $match = ($ours -eq $r.dominant_tone) -or ($ourFam -and $ourFam -eq $refFam)
    $status = if ($match) { "OK" } else { "MISMATCH" }
    if (-not $match -and $r.confidence_pct -ge 70) { $mismatches += $r }
    $color = if ($match) { "Green" } else { "Yellow" }
    Write-Host ("{0,-18} {1,-3} {2,-10} {3,-12} {4,6} {5,6}  {6}" -f $r.system, $r.tone_char, $ours, $r.dominant_tone, $r.confidence_pct, $r.count, $status) -ForegroundColor $color
}

Write-Host ("`nSuspicious map entries (>=70% confidence, family mismatch): {0}" -f $mismatches.Count) -ForegroundColor Yellow

# ========== PART 4: Specific claims to settle ==========
Write-Host "`n=== PART 4: Specific problem questions ===" -ForegroundColor Cyan
$checks = @(
    @{s="wella_slash"; t="6"; q="Violet or Red?"}
    @{s="wella_slash"; t="4"; q="Copper or Red?"}
    @{s="wella_slash"; t="2"; q="Matt or Iridescent?"}
    @{s="loreal_dot";  t="7"; q="Green or Mocha?"}
    @{s="loreal_dot";  t="8"; q="Mocha or Pearl?"}
    @{s="wella_letters"; t="C"; q="Cool or Copper?"}
    @{s="wella_letters"; t="B"; q="Brown or Blue?"}
    @{s="goldwell_letters"; t="M"; q="Matt or Mocha?"}
    @{s="redken_letters"; t="B"; q="Blue or Brown?"}
    @{s="shadeseq_letters"; t="T"; q="Titanium or Toner?"}
)
foreach ($pc in $checks) {
    $f = $results | Where-Object { $_.system -eq $pc.s -and $_.tone_char -eq $pc.t }
    if ($f) {
        $verdict = if ($ourMaps[$pc.s][$pc.t] -eq $f.dominant_tone) { "OUR MAP CORRECT" } else { "OUR MAP WRONG -> should be " + $f.dominant_tone }
        Write-Host ("  {0,-18} {1,-2}  {2,-18} | Reflect: {3,-12} | {4,5}% | {5}" -f $pc.s, $pc.t, $pc.q, $f.dominant_tone, $f.confidence_pct, $verdict)
    } else {
        Write-Host ("  {0,-18} {1,-2}  {2,-18} | NO DATA in dataset" -f $pc.s, $pc.t, $pc.q)
    }
}

Write-Host "`nDone. Diagnostic complete." -ForegroundColor Cyan
