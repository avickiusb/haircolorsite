import { readdirSync, statSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';

const DIST = 'dist';
import { readFileSync as _readCfg } from 'node:fs';
const _cfg = JSON.parse(_readCfg('src/data/site.config.json', 'utf8'));
const SITE = (_cfg.siteUrl || _cfg.domain).replace(/\/$/, '');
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
  let rel = relative(DIST, file).replace(/\\/g, '/');
  rel = rel.replace(/index\.html$/, '').replace(/\.html$/, '');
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
  const entries = urls.map(function(u) {
    return '  <url>\n    <loc>' + u + '</loc>\n    <lastmod>' + TODAY + '</lastmod>\n    <priority>' + priorityFor(u) + '</priority>\n  </url>';
  }).join('\n');
  return '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' + entries + '\n</urlset>\n';
}

console.log('Generating sitemaps...');
const files = walk(DIST);
const allUrls = files.map(urlFor);
const urls = allUrls.filter(function(u) { return !isExcluded(u); });
console.log('  ' + allUrls.length + ' pages found, ' + urls.length + ' after exclusions, ' + (allUrls.length - urls.length) + ' excluded');

const groups = new Map();
for (const url of urls) {
  const g = groupKey(url);
  if (!groups.has(g)) groups.set(g, []);
  groups.get(g).push(url);
}

const sitemapFiles = [];
for (const [key, urlsInGroup] of groups) {
  const sitemapFile = 'sitemap-' + key + '.xml';
  writeFileSync(join(DIST, sitemapFile), sitemapXml(urlsInGroup));
  sitemapFiles.push({ file: sitemapFile, count: urlsInGroup.length });
  console.log('  ' + sitemapFile + ': ' + urlsInGroup.length + ' URLs');
}

const indexEntries = sitemapFiles.map(function(s) {
  return '  <sitemap>\n    <loc>' + SITE + '/' + s.file + '</loc>\n    <lastmod>' + TODAY + '</lastmod>\n  </sitemap>';
}).join('\n');
writeFileSync(join(DIST, 'sitemap-index.xml'), '<?xml version="1.0" encoding="UTF-8"?>\n<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' + indexEntries + '\n</sitemapindex>\n');
console.log('  sitemap-index.xml: ' + sitemapFiles.length + ' child sitemaps, ' + urls.length + ' total URLs');