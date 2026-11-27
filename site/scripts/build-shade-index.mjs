import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';

function readJson(path) {
  let raw = readFileSync(path, 'utf8');
  if (raw.charCodeAt(0) === 0xFEFF) raw = raw.slice(1);
  return JSON.parse(raw);
}

const shades = readJson('src/data/hair_shades.json');
const index = shades.map((s) => ({
  c: s.normalized_shade_code,
  ln: s.product_line,
  ls: s.product_line_slug,
  n: s.shade_name,
  s: s.slug,
  b: s.brand_title,
  l: s.level_numeric,
  t: s.primary_tone,
  p: s.swatch_hex_primary,
  h: s.swatch_hex_highlight,
}));

mkdirSync('public', { recursive: true });
writeFileSync('public/shade-index.json', JSON.stringify(index), { encoding: 'utf8' });
console.log(`[build-shade-index] Wrote public/shade-index.json (${index.length} shades, ${(JSON.stringify(index).length / 1024).toFixed(1)} KB)`);