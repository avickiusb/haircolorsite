import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';

function readJson(path) {
  let raw = readFileSync(path, 'utf8');
  // Strip UTF-8 BOM if present
  if (raw.charCodeAt(0) === 0xFEFF) raw = raw.slice(1);
  return JSON.parse(raw);
}

const MIN_MATCHES = 3;
console.log('[build-valid-pairs] Loading...');
const shades = readJson('src/data/hair_shades.json');
const convs = readJson('src/data/shade_conversions.json');

const shadeMap = {};
for (const s of shades) shadeMap[s.shade_id] = s;

const bySlug = {};
for (const s of shades) {
  if (!s.product_line_slug) continue;
  if (!bySlug[s.product_line_slug]) bySlug[s.product_line_slug] = [];
  bySlug[s.product_line_slug].push(s);
}
const slugs = Object.keys(bySlug).sort();

function countMatches(fromSlug, toSlug) {
  const fromShades = bySlug[fromSlug];
  const toShades = bySlug[toSlug];
  if (!fromShades || !toShades) return 0;
  const toProductLine = toShades[0].product_line;
  let matched = 0;
  for (const s of fromShades) {
    const c = convs[s.shade_id];
    if (!c) continue;
    const ids = [];
    if (c.best_match) ids.push(...c.best_match);
    if (c.sections?.salon) ids.push(...c.sections.salon);
    if (c.sections?.diy) ids.push(...c.sections.diy);
    let hit = false;
    for (const id of ids) {
      const t = shadeMap[id];
      if (t && t.product_line === toProductLine) { hit = true; break; }
    }
    if (hit) matched++;
  }
  return matched;
}

const validPairs = [];
for (let i = 0; i < slugs.length; i++) {
  for (let j = i + 1; j < slugs.length; j++) {
    const a = slugs[i], b = slugs[j];
    const total = countMatches(a, b) + countMatches(b, a);
    if (total >= MIN_MATCHES) validPairs.push({ from: a, to: b, total });
  }
}
mkdirSync('src/data', { recursive: true });
writeFileSync('src/data/valid-pairs.json', JSON.stringify(validPairs, null, 2), { encoding: 'utf8' });
console.log(`[build-valid-pairs] Kept ${validPairs.length} pairs (>= ${MIN_MATCHES} matches)`);