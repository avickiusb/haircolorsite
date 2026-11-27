$inPath  = "C:\Users\Holla\Downloads\haircolorsite\parsed\extracted_shades_deduped.json"
$outPath = "C:\Users\Holla\Downloads\haircolorsite\parsed\hair_shades.json"
$csvPath = "C:\Users\Holla\Downloads\haircolorsite\parsed\unknown_tones.csv"

$shades = Get-Content $inPath -Raw -Encoding UTF8 | ConvertFrom-Json

# ---- Per-product-line notation system ----
$systems = @{
    "Topchic"="goldwell_letters"; "Colorance"="goldwell_letters"
    "Elumen"="goldwell_elumen"; "Elumen Pure"="vivid"
    "Igora Royal"="schwarzkopf_dash"; "Igora Royal Absolutes"="schwarzkopf_dash"
    "Igora Vibrance"="schwarzkopf_dash"; "Igora Zero Amm"="schwarzkopf_dash"
    "Illumina Color"="wella_slash"; "Color Touch"="wella_slash"
    "Pure Perfection"="wella_slash"; "Koleston Perfect ME+"="wella_slash"
    "Shinefinity"="wella_slash"; "Color Fresh"="vivid"
    "Color Charm Permanent Liquid"="wella_letters"
    "Color Charm Demi-Permanent"="wella_letters"
    "Majirel"="loreal_dot"; "INOA"="loreal_dot"; "Dia Light / Dia Color"="loreal_dot"
    "Evolution of the Color"="loreal_dot"; "Revlonissimo Colorsmetique"="loreal_dot"
    "Salermvison"="loreal_dot"; "ChromaSilk"="loreal_dot"; "FACTION8 Permanent Color"="loreal_dot"
    "ChromaSilk VIVIDS"="vivid"
    "Chromatics"="redken_letters"; "Cover Fusion"="redken_letters"; "Color Gels Lacquers"="redken_letters"
    "Shades EQ Gloss"="shadeseq_letters"
    "SoColor Pre-Bonded"="alphanumeric"; "The Color"="alphanumeric"; "The Color XG"="alphanumeric"
    "LumiShine Permanent Creme Color"="alphanumeric"; "Permanent Color"="alphanumeric"
    "Color System"="alphanumeric"; "Anti-Aging Permanent Liqui-Creme"="alphanumeric"
    "Yellow Color"="alphanumeric"
}

# ---- Tone maps per system ----
$toneMaps = @{
    "wella_slash" = @{
        "0"=@{tone="Neutral";base="Neutral Base"}; "1"=@{tone="Ash";base="Blue Base"}
        "2"=@{tone="Iridescent";base="Violet Base"}; "3"=@{tone="Gold";base="Yellow Base"}
        "4"=@{tone="Copper";base="Orange Base"}; "5"=@{tone="Mahogany";base="Red-Violet Base"}
        "6"=@{tone="Violet";base="Blue-Violet Base"}; "7"=@{tone="Brown";base="Warm Green-Yellow Base"}
        "8"=@{tone="Pearl";base="Violet-Grey Base"}; "9"=@{tone="Cendre";base="Blue-Grey Base"}
    }
    "loreal_dot" = @{
        "0"=@{tone="Neutral";base="Neutral Base"}; "1"=@{tone="Ash";base="Blue Base"}
        "2"=@{tone="Iridescent";base="Violet Base"}; "3"=@{tone="Gold";base="Yellow Base"}
        "4"=@{tone="Copper";base="Orange Base"}; "5"=@{tone="Mahogany";base="Red-Violet Base"}
        "6"=@{tone="Red";base="Red Base"}; "7"=@{tone="Mocha";base="Green Base"}; "8"=@{tone="Mocha";base="Violet-Green Base"}
    }
    "schwarzkopf_dash" = @{
        "0"=@{tone="Neutral";base="Neutral Base"}; "1"=@{tone="Sandre";base="Blue-Green Base"}
        "2"=@{tone="Ash";base="Blue Base"}; "3"=@{tone="Matt";base="Green Base"}
        "4"=@{tone="Beige";base="Warm Beige Base"}; "5"=@{tone="Gold";base="Yellow Base"}
        "6"=@{tone="Chocolate";base="Brown Base"}; "7"=@{tone="Copper";base="Orange Base"}
        "8"=@{tone="Red";base="Red Base"}; "9"=@{tone="Violet";base="Violet Base"}
    }
    "redken_letters" = @{
        "N"=@{tone="Neutral";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Blue";base="Blue Base"}; "C"=@{tone="Copper";base="Orange Base"}
        "G"=@{tone="Gold";base="Yellow Base"}; "M"=@{tone="Mocha";base="Green Base"}
        "R"=@{tone="Red";base="Red Base"}; "V"=@{tone="Violet";base="Violet Base"}
        "W"=@{tone="Warm";base="Warm Base"}
    }
    "shadeseq_letters" = @{
        "N"=@{tone="Neutral";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Blue";base="Blue Base"}; "C"=@{tone="Copper";base="Orange Base"}
        "G"=@{tone="Gold";base="Yellow Base"}; "P"=@{tone="Pearl";base="Violet Base"}
        "R"=@{tone="Red";base="Red Base"}; "T"=@{tone="Titanium";base="Cool Silver Base"}
        "V"=@{tone="Violet";base="Violet Base"}; "W"=@{tone="Warm";base="Warm Base"}
        "M"=@{tone="Mocha";base="Green Base"}
    }
    "goldwell_letters" = @{
        "N"=@{tone="Neutral";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Brown";base="Brown Base"}; "G"=@{tone="Gold";base="Yellow Base"}
        "K"=@{tone="Copper";base="Orange Base"}; "M"=@{tone="Mocha";base="Green Base"}
        "P"=@{tone="Pearl";base="Violet Base"}; "R"=@{tone="Red";base="Red Base"}
        "V"=@{tone="Violet";base="Violet Base"}; "S"=@{tone="Silver";base="Cool Silver Base"}
    }
    "alphanumeric" = @{
        "N"=@{tone="Neutral";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Blue";base="Blue Base"}; "C"=@{tone="Copper";base="Orange Base"}
        "G"=@{tone="Gold";base="Yellow Base"}; "M"=@{tone="Mocha";base="Green Base"}
        "R"=@{tone="Red";base="Red Base"}; "V"=@{tone="Violet";base="Violet Base"}
        "W"=@{tone="Warm";base="Warm Base"}; "T"=@{tone="Titanium";base="Cool Silver Base"}
    }
    "wella_letters" = @{
        "N"=@{tone="Neutral";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Blue";base="Blue Base"}; "C"=@{tone="Copper";base="Orange Base"}
        "G"=@{tone="Gold";base="Yellow Base"}; "V"=@{tone="Violet";base="Violet Base"}
        "R"=@{tone="Red";base="Red Base"}; "T"=@{tone="Toner";base="Toning Base"}
    }
    "goldwell_elumen" = @{
        "N"=@{tone="Natural";base="Neutral Base"}; "A"=@{tone="Ash";base="Blue Base"}
        "B"=@{tone="Brown";base="Brown Base"}; "G"=@{tone="Gold";base="Yellow Base"}
        "K"=@{tone="Copper";base="Orange Base"}; "R"=@{tone="Red";base="Red Base"}
        "V"=@{tone="Violet";base="Violet Base"}; "P"=@{tone="Pearl";base="Violet Base"}
        "S"=@{tone="Silver";base="Cool Silver Base"}
        "GY"=@{tone="Grey";base="Grey Base"}; "BL"=@{tone="Blue";base="Blue Base"}
        "TQ"=@{tone="Turquoise";base="Blue-Green Base"}; "PK"=@{tone="Pink";base="Pink Base"}
        "YY"=@{tone="Yellow";base="Yellow Base"}; "GN"=@{tone="Green";base="Green Base"}
        "GK"=@{tone="Gold Copper";base="Gold-Copper Base"}; "KK"=@{tone="Copper";base="Orange Base"}
        "RR"=@{tone="Red";base="Red Base"}; "RV"=@{tone="Red Violet";base="Red-Violet Base"}
        "VV"=@{tone="Violet";base="Violet Base"}
    }
}

# ---- Reflect fallback (source data-reflect index) ----
$reflectToTone = @{
    0=@{tone="Neutral";base="Neutral Base"}; 1=@{tone="Ash";base="Blue Base"}
    2=@{tone="Violet";base="Violet Base"}; 3=@{tone="Gold";base="Yellow Base"}
    4=@{tone="Copper";base="Orange Base"}; 5=@{tone="Mahogany";base="Red-Violet Base"}
    6=@{tone="Red";base="Red Base"}; 7=@{tone="Matte";base="Green Base"}
}

# ---- Helpers ----
function Get-HighlightHex($hex) {
    if (-not $hex -or $hex -notmatch '^#([0-9a-fA-F]{6})$') { return $hex }
    $r=[Convert]::ToInt32($hex.Substring(1,2),16); $g=[Convert]::ToInt32($hex.Substring(3,2),16); $b=[Convert]::ToInt32($hex.Substring(5,2),16)
    $r2=[Math]::Min(255,[Math]::Round($r+(255-$r)*0.20)); $g2=[Math]::Min(255,[Math]::Round($g+(255-$g)*0.20)); $b2=[Math]::Min(255,[Math]::Round($b+(255-$b)*0.20))
    return ("#{0:x2}{1:x2}{2:x2}" -f $r2,$g2,$b2)
}
function Get-NormCode($code) { if(-not $code){return ""}; return ($code.ToLower() -replace '[^a-z0-9]','') }
function ConvertTo-Slug($text) {
    if(-not $text){return ""}
    $s=$text.ToLower()
    $s=$s -replace '[àáâãäå]','a' -replace '[èéêë]','e' -replace '[ìíîï]','i' -replace '[òóôõö]','o' -replace '[ùúûü]','u' -replace '[ñ]','n' -replace '[ç]','c'
    $s=$s -replace '[^a-z0-9]+','-'; return $s.Trim('-')
}
function Get-StableId($pl,$code) {
    $inp="$pl|$code"; $md5=[System.Security.Cryptography.MD5]::Create()
    $hash=$md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($inp))
    $hex=($hash | ForEach-Object { $_.ToString("x2") }) -join ""
    return "sh_"+$hex.Substring(0,10)
}
function Get-LevelNum($code,$fallback) {
    if(-not $fallback -or $fallback -eq 0){$fallback=1}
    if($code -match '^(\d{1,2})[,\.]5'){ return [float]$matches[1]+0.5 }
    return [float]$fallback
}
function Test-Grey($code,$name) {
    if(-not $code){return $false}
    if($code -match 'NN'){return $true}
    if($code -match '(?<!\d)00'){return $true}
    if($name -match 'Cover Plus|Extra Coverage'){return $true}
    return $false
}
function Get-ToneChain($code,$system) {
    $c=$code.Trim()
    switch ($system) {
        "wella_slash" { $p=$c -split '/'; if($p.Count -ge 2){return $p[1]}; return "" }
        "loreal_dot"  { $p=$c -split '\.'; if($p.Count -ge 2){return $p[1]}; return "" }
        "schwarzkopf_dash" { if($c -match '^[\d,\.]+-(\w+)$'){return $matches[1]}; return "" }
        "goldwell_elumen"  { if($c -match '^(\w+)@'){return $matches[1].ToUpper()}; return "" }
        "shadeseq_letters" { if($c -match '^(\d{2,3})\s*([A-Za-z].*)$'){return $matches[2]}; return "" }
        "vivid" { return $c }
        default { if($c -match '^(\d{3})([A-Za-z]+)$'){return $matches[2]}; if($c -match '^(\d{1,2})\s*([A-Za-z].*)$'){return $matches[2]}; return "" }
    }
}

# ---- Main loop ----
$enriched = New-Object System.Collections.ArrayList
$unknown = New-Object System.Collections.ArrayList
$slugCounts = @{}

foreach ($s in $shades) {
    $system = $systems[$s.product_line]
    if (-not $system) { $system = "alphanumeric" }

    $levelNum = Get-LevelNum $s.shade_code ([float]$s.level)
    $norm = Get-NormCode $s.shade_code
    $baseSlug = (ConvertTo-Slug $norm) + "-" + (ConvertTo-Slug $s.shade_name)
    $slugKey = "$($s.product_line)|$baseSlug"
    if ($slugCounts.ContainsKey($slugKey)) {
        $slugCounts[$slugKey]++
        $slug = "$baseSlug-$($slugCounts[$slugKey])"
    } else {
        $slugCounts[$slugKey] = 1
        $slug = $baseSlug
    }

    $grey = Test-Grey $s.shade_code $s.shade_name
    $highlight = Get-HighlightHex $s.swatch_hex
    $shadeId = Get-StableId $s.product_line $s.shade_code

    # Tone parsing
    $primaryTone="Unknown"; $secondaryTone=""; $basePigment="Unknown"; $fallbackUsed=$false
    $chain = Get-ToneChain $s.shade_code $system
    $map = $toneMaps[$system]

    if ($chain -and $map) {
        $upper = $chain.ToUpper()
        if ($system -eq "goldwell_elumen") {
            foreach ($len in @(2,1)) {
                if ($upper.Length -ge $len) {
                    $k = $upper.Substring(0,$len)
                    if ($map.ContainsKey($k)) {
                        $primaryTone=$map[$k].tone; $basePigment=$map[$k].base
                        if ($upper.Length -gt $len) { $secondaryTone=$upper.Substring($len) }
                        break
                    }
                }
            }
        } else {
            $first = $upper.Substring(0,1)
            if ($map.ContainsKey($first)) {
                $primaryTone=$map[$first].tone; $basePigment=$map[$first].base
            }
            if ($upper.Length -gt 1) {
                $sec = $upper.Substring(1)
                $secFirst = $sec.Substring(0,1)
                if ($map.ContainsKey($secFirst)) { $secondaryTone=$map[$secFirst].tone } else { $secondaryTone=$sec.ToLower() }
            }
        }
    }

    # Fallback to reflect index
    if ($primaryTone -eq "Unknown" -and $reflectToTone.ContainsKey([int]$s.reflect)) {
        $primaryTone=$reflectToTone[[int]$s.reflect].tone
        $basePigment=$reflectToTone[[int]$s.reflect].base
        $fallbackUsed=$true
    }

    if ($primaryTone -eq "Unknown") {
        $unknown.Add([PSCustomObject]@{
            product_line=$s.product_line; shade_code=$s.shade_code; shade_name=$s.shade_name
            notation_system=$system; tone_chain=$chain; reflect=$s.reflect
        }) | Out-Null
    }

    $enriched.Add([PSCustomObject]@{
        shade_id              = $shadeId
        product_line          = $s.product_line
        brand_title           = $s.brand_title
        source_file           = $s.source_file
        shade_code            = $s.shade_code
        normalized_shade_code = $norm
        shade_name            = $s.shade_name
        slug                  = $slug
        level_numeric         = $levelNum
        level_from_source     = [int]$s.level
        reflect               = [int]$s.reflect
        primary_tone          = $primaryTone
        secondary_tone        = $secondaryTone
        base_pigment_color    = $basePigment
        swatch_hex_primary    = $s.swatch_hex
        swatch_hex_highlight  = $highlight
        is_grey_coverage      = $grey
        notation_system       = $system
        tone_from_fallback    = $fallbackUsed
    }) | Out-Null
}

$enriched | ConvertTo-Json -Depth 10 | Out-File $outPath -Encoding UTF8
$unknown | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8

# ---- Report ----
Write-Host ""
Write-Host "========== Enrichment Summary ==========" -ForegroundColor Cyan
Write-Host ("Total shades enriched:      {0}" -f $enriched.Count)
Write-Host ("Tone: parsed cleanly:       {0}" -f ($enriched | Where-Object { -not $_.tone_from_fallback -and $_.primary_tone -ne 'Unknown' }).Count)
Write-Host ("Tone: from reflect fallback:{0}" -f ($enriched | Where-Object { $_.tone_from_fallback }).Count)
Write-Host ("Tone: UNKNOWN (needs review):{0}" -f $unknown.Count)
Write-Host ("Grey coverage flagged:      {0}" -f ($enriched | Where-Object { $_.is_grey_coverage }).Count)
Write-Host ("Decimal level overrides:    {0}" -f ($enriched | Where-Object { $_.level_numeric -ne [float]$_.level_from_source }).Count)
Write-Host ""
Write-Host "Per-product-line breakdown:" -ForegroundColor Cyan
$enriched | Group-Object product_line | Sort-Object Name | ForEach-Object {
    $u = ($_.Group | Where-Object { $_.primary_tone -eq 'Unknown' }).Count
    $g = ($_.Group | Where-Object { $_.is_grey_coverage }).Count
    Write-Host ("  {0,-45} {1,5} shades | {2,4} unknown | {3,3} grey" -f $_.Name, $_.Count, $u, $g)
}
Write-Host ""
Write-Host "Outputs:" -ForegroundColor Yellow
Write-Host "  $outPath"
Write-Host "  $csvPath"
