$root = "C:\Users\Holla\Downloads\haircolorsite\site"
$dist = "$root\dist"

# ============ PART 1: 3Vb diagnostic ============
Write-Host "=== 3Vb diagnostic ===" -ForegroundColor Cyan

$3vb = Get-ChildItem -Recurse "$dist\shade\chromatics" -Filter index.html -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '3vb' } | Select-Object -First 1
if (-not $3vb) {
    Write-Host "  3Vb page not found" -ForegroundColor Yellow
} else {
    $html = [IO.File]::ReadAllText($3vb.FullName, [Text.Encoding]::UTF8)

    # Get the H1 and hero section
    $h1Match = [regex]::Match($html, '(?s)<h1[^>]*>(.+?)</h1>')
    if ($h1Match.Success) {
        $h1 = ($h1Match.Groups[1].Value -replace '<[^>]+>', '').Trim()
        Write-Host ("  H1: {0}" -f $h1)
    }

    # Get the eyebrow (brand + line)
    $eyebrowMatch = [regex]::Match($html, '(?s)<div class="eyebrow">([^<]+)</div>')
    if ($eyebrowMatch.Success) {
        Write-Host ("  Eyebrow: {0}" -f $eyebrowMatch.Groups[1].Value.Trim())
    }

    # Get all instances of "Violet Blue" with 100-char context
    $violetBlueMatches = [regex]::Matches($html, '(?i)(.{100}violet[^a-z]{0,5}blue.{100})')
    Write-Host ("  'Violet Blue' occurrences: {0}" -f $violetBlueMatches.Count)
    $violetBlueMatches | Select-Object -First 3 | ForEach-Object {
        $ctx = $_.Groups[1].Value
        $ctx = ($ctx -replace '\s+', ' ').Trim()
        Write-Host ("    ...{0}..." -f $ctx) -ForegroundColor DarkGray
    }

    # Get the base pigment color shown in decoder
    $decoderMatch = [regex]::Match($html, '(?s)\[(Vb|B|b)\]\s*</span>\s*<span[^>]*>([^<]+)</span>')
    if ($decoderMatch.Success) {
        Write-Host ("  Decoder tone text: {0}" -f $decoderMatch.Groups[2].Value.Trim())
    }

    # Look for the specific hex colors of 3Vb swatch
    $swatchMatch = [regex]::Match($html, '(?s)Rendered swatch (#[0-9a-fA-F]{6})')
    if ($swatchMatch.Success) {
        Write-Host ("  Swatch hex: {0}" -f $swatchMatch.Groups[1].Value)
    }
}

# ============ PART 2: og-default.jpg generation ============
Write-Host ""
Write-Host "=== Generating og-default.jpg ===" -ForegroundColor Cyan

Add-Type -AssemblyName System.Drawing

$w = 1200
$h = 630
$bmp = New-Object System.Drawing.Bitmap($w, $h)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

# Paper background
$bgBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(243, 242, 238))
$g.FillRectangle($bgBrush, 0, 0, $w, $h)

# 4 logo bars (matching site favicon/logo)
$bars = @(
    @{ Color = [System.Drawing.Color]::FromArgb(58, 40, 28); Height = 60 },
    @{ Color = [System.Drawing.Color]::FromArgb(147, 106, 69); Height = 75 },
    @{ Color = [System.Drawing.Color]::FromArgb(204, 169, 111); Height = 90 },
    @{ Color = [System.Drawing.Color]::FromArgb(226, 201, 141); Height = 105 }
)
$barX = 100
$barBase = 480
for ($i = 0; $i -lt 4; $i++) {
    $b = New-Object System.Drawing.SolidBrush ($bars[$i].Color)
    $g.FillRectangle($b, $barX + ($i * 25), $barBase - $bars[$i].Height, 18, $bars[$i].Height)
    $b.Dispose()
}

# Brand name
$displayFont = $null
foreach ($name in @('Georgia', 'Times New Roman', 'Segoe UI', 'Arial')) {
    try {
        $displayFont = New-Object System.Drawing.Font($name, 64, [System.Drawing.FontStyle]::Bold)
        break
    } catch { continue }
}
if (-not $displayFont) { $displayFont = New-Object System.Drawing.Font("Arial", 64, [System.Drawing.FontStyle]::Bold) }

$inkBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(17, 19, 24))
$g.DrawString("HairColorConvert", $displayFont, $inkBrush, 210, $barBase - 115)

# Tagline
$tagFont = $null
foreach ($name in @('Georgia', 'Times New Roman', 'Segoe UI', 'Arial')) {
    try {
        $tagFont = New-Object System.Drawing.Font($name, 28, [System.Drawing.FontStyle]::Regular)
        break
    } catch { continue }
}
if (-not $tagFont) { $tagFont = New-Object System.Drawing.Font("Arial", 28) }

$muteBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(91, 97, 108))
$g.DrawString("Every hair color shade, decoded across 37 brands.", $tagFont, $muteBrush, 100, 500)

# Signal accent bar
$sigBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(191, 59, 20))
$g.FillRectangle($sigBrush, 100, 555, 300, 5)

# Stats
$statsFont = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Regular)
$statsBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(62, 67, 77))
$g.DrawString("2,656 shades  |  484 conversion charts  |  55 level-tone hubs", $statsFont, $statsBrush, 100, 580)

# Save
$outPath = "$root\public\og-default.jpg"
$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
$encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality, 92L)
$bmp.Save($outPath, $jpegCodec, $encoderParams)

$g.Dispose()
$bmp.Dispose()

$imgSize = [math]::Round((Get-Item $outPath).Length / 1KB, 1)
Write-Host ("  og-default.jpg: {0} KB (1200x630)" -f $imgSize) -ForegroundColor Green

# ============ PART 3: Fix sitemap generator ============
Write-Host ""
Write-Host "=== Fixing sitemap generator ===" -ForegroundColor Cyan

$sitemapScript = @"
import { readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';

const DIST = 'dist';
const SITE = 'https://haircolorsite.pages.dev';
const TODAY = new Date().toISOString().split('T')[0];

const EXCLUDE_PATHS = ['/admin', '/404', '/verification'];

function walk(dir, files = []) {
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    const stat = statSync(full);
    if (stat.isDirectory()) walk(full, files);
    else if (entry === 'index.html' || (entry.endsWith('.html') && dir === DIST)) files.push(full);
  }
  return files;
}

function urlFor(file) {
  let rel = relative(DIST, file).replace(/\\\\/g, '/');
  rel = rel.replace(/index\.html`$/, '').replace(/\.html`$/, '');
  if (rel === '' || rel === '/') return SITE + '/';
  return SITE + '/' + rel + (rel.endsWith('/') ? '' : '/');
}

function isExcluded(url) {
  const path = url.replace(SITE, '');
  return EXCLUDE_PATHS.some(p => path === p || path === p + '/' || path.startsWith(p + '/'));
}

function priorityFor(url) {
  if (url === SITE + '/') return '1.0';
  if (url.includes('/shade/') && url.split('/').filter(Boolean).length >= 4) return '0.9';
  if (url.includes('/colors/family/')) return '0.9';
  if (url.includes('/colors/level-')) return '0.85';
  if (url.includes('/colors/level/')) return '0.8';
  if (url.includes('/shade/')) return '0.8';
  if (url.includes('/brands/')) return '0.7';
  if (url.includes('/convert/')) return '0.7';
  if (url.includes('/guides/')) return '0.6';
  return '0.5';
}

function groupKey(url) {
  const path = url.replace(SITE, '');
  if (path === '/') return 'main';
  if (path.startsWith('/shade/')) return 'shades';
  if (path.startsWith('/brands/')) return 'brands';
  if (path.startsWith('/colors/')) return 'colors';
  if (path.startsWith('/convert/')) return 'convert';
  if (path.startsWith('/guides/')) return 'guides';
  if (path.startsWith('/shades/')) return 'shades';
  return 'pages';
}

function sitemapXml(urls) {
  const entries = urls.map(u => `  <url>\n    <loc>`${u}</loc>\n    <lastmod>`${TODAY}</lastmod>\n    <priority>`${priorityFor(u)}</priority>\n  </url>`).join('\n');
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n`${entries}\n</urlset>\n`;
}

console.log('Generating sitemaps...');
const files = walk(DIST);
const allUrls = files.map(urlFor);
const urls = allUrls.filter(u => !isExcluded(u));
console.log(`  `${allUrls.length} pages found, `${urls.length} after exclusions, `${allUrls.length - urls.length} excluded`);

const groups = new Map();
for (const url of urls) {
  const g = groupKey(url);
  if (!groups.has(g)) groups.set(g, []);
  groups.get(g).push(url);
}

const sitemapFiles = [];
for (const [key, urlsInGroup] of groups) {
  const sitemapFile = `sitemap-`${key}.xml`;
  writeFileSync(join(DIST, sitemapFile), sitemapXml(urlsInGroup));
  sitemapFiles.push({ file: sitemapFile, count: urlsInGroup.length });
  console.log(`  `${sitemapFile}: `${urlsInGroup.length} URLs`);
}

const indexEntries = sitemapFiles.map(s => `  <sitemap>\n    <loc>`${SITE}/`${s.file}</loc>\n    <lastmod>`${TODAY}</lastmod>\n  </sitemap>`).join('\n');
writeFileSync(join(DIST, 'sitemap-index.xml'), `<?xml version="1.0" encoding="UTF-8"?>\n<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n`${indexEntries}\n</sitemapindex>\n`);
console.log(`  sitemap-index.xml: `${sitemapFiles.length} child sitemaps, `${urls.length} total URLs`);
"@

$sitemapPath = "$root\scripts\generate-sitemap.mjs"
[IO.File]::WriteAllText($sitemapPath, $sitemapScript, [Text.UTF8Encoding]::new($false))
Write-Host "  Sitemap generator updated" -ForegroundColor Green

# ============ PART 4: Verify ============
Write-Host ""
Write-Host "=== Verify ===" -ForegroundColor Cyan

$imgExists = Test-Path -LiteralPath "$root\public\og-default.jpg"
Write-Host ("  og-default.jpg exists: {0}" -f $(if($imgExists){'YES'}else{'NO'})) -ForegroundColor $(if($imgExists){'Green'}else{'Red'})

$sitemapContent = [IO.File]::ReadAllText($sitemapPath, [Text.Encoding]::UTF8)
$hasExclude = $sitemapContent -match '/admin.*?/404'
Write-Host ("  Sitemap excludes /admin and /404: {0}" -f $(if($hasExclude){'YES'}else{'NO'})) -ForegroundColor $(if($hasExclude){'Green'}else{'Red'})

Write-Host ""
Write-Host "PHASE 2A COMPLETE" -ForegroundColor Green