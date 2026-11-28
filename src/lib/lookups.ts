import shadesData from '../data/hair_shades.json';
import convsData from '../data/shade_conversions.json';
import confidenceData from '../data/shade_confidence.json';
import brandLinesData from '../data/brand_lines.json';
import rulesData from '../data/level_chemistry_rules.json';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';

function deriveFormulaFamily(ft: string): string {
  if (!ft) return 'unknown';
  if (ft.includes('Semi-Permanent')) return 'semi';
  if (ft.includes('Demi-Permanent')) return 'demi';
  if (ft.includes('Permanent')) return 'permanent';
  return 'unknown';
}

export const shades = shadesData as any[];
export const conversions = convsData as Record<string, any>;
export const confidence = confidenceData as Record<string, string>;
export const brands = (brandLinesData as any[]).map(b => ({
  ...b,
  formula_family: deriveFormulaFamily(b.formula_type),
}));
export const chemistryRules = rulesData as any[];

export const shadeMap: Map<string, any> = new Map(shades.map((s: any) => [s.shade_id, s]));
export const confidenceMap: Map<string, string> = new Map(Object.entries(confidence));
export const lineMap: Map<string, any> = new Map(brands.map((b: any) => [b.product_line, b]));

export function buildToneIndex(): Map<string, any[]> {
  const m = new Map<string, any[]>();
  for (const s of shades) {
    const t = s.primary_tone as string;
    if (!m.has(t)) m.set(t, []);
    m.get(t)!.push(s);
  }
  return m;
}

export function buildLevelIndex(): Map<number, any[]> {
  const m = new Map<number, any[]>();
  for (const s of shades) {
    const lv = Math.round(Number(s.level_numeric));
    if (!m.has(lv)) m.set(lv, []);
    m.get(lv)!.push(s);
  }
  return m;
}

export function buildLineIndex(): Map<string, any[]> {
  const m = new Map<string, any[]>();
  for (const s of shades) {
    const ln = s.product_line as string;
    if (!m.has(ln)) m.set(ln, []);
    m.get(ln)!.push(s);
  }
  return m;
}

export function getShadesByLine(lineSlug: string): any[] {
  return shades.filter((s: any) => s.product_line_slug === lineSlug);
}

export function getUniqueLines(): { slug: string; line: string; brand: string; count: number }[] {
  const bySlug = new Map<string, { slug: string; line: string; brand: string; count: number }>();
  for (const s of shades) {
    const slug = s.product_line_slug;
    if (!slug) continue;
    if (!bySlug.has(slug)) {
      const brandInfo = brands.find((b: any) => b.product_line === s.product_line);
      bySlug.set(slug, { slug, line: s.product_line, brand: brandInfo?.brand_name || s.brand_title, count: 0 });
    }
    bySlug.get(slug)!.count++;
  }
  return Array.from(bySlug.values()).sort((a, b) => a.brand.localeCompare(b.brand) || a.line.localeCompare(b.line));
}

export function getUniqueBrands(): { slug: string; name: string; count: number }[] {
  const bySlug = new Map<string, { slug: string; name: string; count: number }>();
  for (const b of brands) {
    const slug = slugify(b.brand_name);
    if (!bySlug.has(slug)) bySlug.set(slug, { slug, name: b.brand_name, count: 0 });
    const lineCount = shades.filter((s: any) => s.product_line === b.product_line).length;
    bySlug.get(slug)!.count += lineCount;
  }
  return Array.from(bySlug.values()).sort((a, b) => a.name.localeCompare(b.name));
}

export function slugify(text: string): string {
  return text.toLowerCase().replace(/[àáâãäå]/g,'a').replace(/[èéêë]/g,'e').replace(/[ìíîï]/g,'i').replace(/[òóôõö]/g,'o').replace(/[ùúûü]/g,'u').replace(/[ñ]/g,'n').replace(/[ç]/g,'c').replace(/[^a-z0-9]+/g,'-').replace(/^-+|-+$/g,'');
}

export function getShadesByFamily(familySlug: string): any[] {
  const families: Record<string, { tones: string[]; lvMin: number; lvMax: number }> = {
    red: { tones: ['Copper', 'Mahogany', 'Red', 'Orange'], lvMin: 1, lvMax: 12 },
    copper: { tones: ['Copper', 'Orange'], lvMin: 1, lvMax: 12 },
    mahogany: { tones: ['Mahogany', 'Red'], lvMin: 1, lvMax: 12 },
    brown: { tones: ['Brown', 'Chocolate', 'Mocha'], lvMin: 1, lvMax: 8 },
    ash: { tones: ['Ash', 'Cendre', 'Silver', 'Titanium', 'Matte'], lvMin: 1, lvMax: 12 },
    violet: { tones: ['Violet', 'Pearl', 'Iridescent'], lvMin: 1, lvMax: 12 },
    gold: { tones: ['Gold', 'Beige', 'Warm'], lvMin: 1, lvMax: 12 },
    neutral: { tones: ['Neutral', 'Natural', 'Grey'], lvMin: 1, lvMax: 12 },
    blonde: { tones: [], lvMin: 6, lvMax: 10 },
    brunette: { tones: [], lvMin: 3, lvMax: 5 },
    black: { tones: [], lvMin: 1, lvMax: 2 },
    platinum: { tones: ['Ash', 'Cendre', 'Violet', 'Pearl', 'Titanium', 'Silver', 'Iridescent', 'Neutral'], lvMin: 9, lvMax: 12 },
    cool: { tones: ['Ash', 'Cendre', 'Violet', 'Pearl', 'Blue', 'Silver', 'Titanium', 'Iridescent', 'Matte', 'Green'], lvMin: 1, lvMax: 12 },
    warm: { tones: ['Gold', 'Copper', 'Red', 'Mahogany', 'Brown', 'Chocolate', 'Warm', 'Beige', 'Orange', 'Pink', 'Mocha'], lvMin: 1, lvMax: 12 },
  };
  const cfg = families[familySlug];
  if (!cfg) return [];
  return shades.filter((s: any) => {
    const lv = Number(s.level_numeric);
    if (lv < cfg.lvMin || lv > cfg.lvMax) return false;
    if (cfg.tones.length === 0) return true;
    return cfg.tones.includes(s.primary_tone);
  });
}

// ---------------------------------------------------------------------------
// Shade overrides — hand-authored content for the top-N shades.
// Drop a JSON file into src/data/shade-overrides/{any}.json with a
// "shade_id" field. That shade's page will use the override's
// hero_commentary as the lead paragraph and replace 2 of the 4 generic
// FAQs with the shade-specific ones. Files starting with "_" are skipped.
// The EXAMPLE file lives outside the folder so it never renders.
// ---------------------------------------------------------------------------
const _overridesById: Map<string, any> = (() => {
  const candidates = [
    join(process.cwd(), 'src', 'data', 'shade-overrides'),
    join(process.cwd(), 'site', 'src', 'data', 'shade-overrides'),
  ];
  const dir = candidates.find(d => existsSync(d));
  if (!dir) return new Map();
  const map = new Map<string, any>();
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.json') || file.startsWith('_')) continue;
    try {
      const raw = readFileSync(join(dir, file), 'utf-8');
      const data = JSON.parse(raw);
      if (data && data.shade_id) map.set(data.shade_id, data);
    } catch (e) {
      console.warn(`[overrides] Skipped invalid file: ${file}`);
    }
  }
  if (map.size > 0) {
    console.log(`[overrides] Loaded ${map.size} shade override${map.size === 1 ? '' : 's'}`);
  }
  return map;
})();

export const overridesById = _overridesById;
export const overridesCount = _overridesById.size;
export function getOverride(shadeId: string): any | null {
  return _overridesById.get(shadeId) || null;
}

// ---------------------------------------------------------------------------
// Level overrides — hand-authored content per level (1-10).
// Drop a JSON file into src/data/level-overrides/{n}.json with "level": N.
// ---------------------------------------------------------------------------
const _levelOverridesById: Map<number, any> = (() => {
  const candidates = [
    join(process.cwd(), 'src', 'data', 'level-overrides'),
    join(process.cwd(), 'site', 'src', 'data', 'level-overrides'),
  ];
  const dir = candidates.find(d => existsSync(d));
  if (!dir) return new Map();
  const map = new Map<number, any>();
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.json') || file.startsWith('_')) continue;
    try {
      const raw = readFileSync(join(dir, file), 'utf-8');
      const data = JSON.parse(raw);
      if (data && typeof data.level === 'number') map.set(data.level, data);
    } catch (e) {
      console.warn(`[level-overrides] Skipped invalid file: ${file}`);
    }
  }
  if (map.size > 0) {
    console.log(`[level-overrides] Loaded ${map.size} level override${map.size === 1 ? '' : 's'}`);
  }
  return map;
})();

export const levelOverridesById = _levelOverridesById;
export const levelOverridesCount = _levelOverridesById.size;
export function getLevelOverride(level: number): any | null {
  return _levelOverridesById.get(level) || null;
}

// ---------------------------------------------------------------------------
// Brand overrides — hand-authored content per brand.
// Drop a JSON file into src/data/brand-overrides/{slug}.json with "brand_slug".
// ---------------------------------------------------------------------------
const _brandOverridesBySlug: Map<string, any> = (() => {
  const candidates = [
    join(process.cwd(), 'src', 'data', 'brand-overrides'),
    join(process.cwd(), 'site', 'src', 'data', 'brand-overrides'),
  ];
  const dir = candidates.find(d => existsSync(d));
  if (!dir) return new Map();
  const map = new Map<string, any>();
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.json') || file.startsWith('_')) continue;
    try {
      const raw = readFileSync(join(dir, file), 'utf-8');
      const data = JSON.parse(raw);
      if (data && data.brand_slug) map.set(data.brand_slug, data);
    } catch (e) {
      console.warn(`[brand-overrides] Skipped invalid file: ${file}`);
    }
  }
  if (map.size > 0) {
    console.log(`[brand-overrides] Loaded ${map.size} brand override${map.size === 1 ? '' : 's'}`);
  }
  return map;
})();

export const brandOverridesBySlug = _brandOverridesBySlug;
export const brandOverridesCount = _brandOverridesBySlug.size;
export function getBrandOverride(brandSlug: string): any | null {
  return _brandOverridesBySlug.get(brandSlug) || null;
}

// ---------------------------------------------------------------------------
// Family overrides — hand-authored content per color family.
// Drop a JSON file into src/data/family-overrides/{slug}.json with "family_slug".
// ---------------------------------------------------------------------------
const _familyOverridesBySlug: Map<string, any> = (() => {
  const candidates = [
    join(process.cwd(), 'src', 'data', 'family-overrides'),
    join(process.cwd(), 'site', 'src', 'data', 'family-overrides'),
  ];
  const dir = candidates.find(d => existsSync(d));
  if (!dir) return new Map();
  const map = new Map<string, any>();
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.json') || file.startsWith('_')) continue;
    try {
      const raw = readFileSync(join(dir, file), 'utf-8');
      const data = JSON.parse(raw);
      if (data && data.family_slug) map.set(data.family_slug, data);
    } catch (e) {
      console.warn(`[family-overrides] Skipped invalid file: ${file}`);
    }
  }
  if (map.size > 0) {
    console.log(`[family-overrides] Loaded ${map.size} family override${map.size === 1 ? '' : 's'}`);
  }
  return map;
})();

export const familyOverridesBySlug = _familyOverridesBySlug;
export const familyOverridesCount = _familyOverridesBySlug.size;
export function getFamilyOverride(familySlug: string): any | null {
  return _familyOverridesBySlug.get(familySlug) || null;
}

// ---------------------------------------------------------------------------
// Line overrides — hand-authored content per product line.
// Drop a JSON file into src/data/line-overrides/{slug}.json with "line_slug".
// ---------------------------------------------------------------------------
const _lineOverridesBySlug: Map<string, any> = (() => {
  const candidates = [
    join(process.cwd(), 'src', 'data', 'line-overrides'),
    join(process.cwd(), 'site', 'src', 'data', 'line-overrides'),
  ];
  const dir = candidates.find(d => existsSync(d));
  if (!dir) return new Map();
  const map = new Map<string, any>();
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.json') || file.startsWith('_')) continue;
    try {
      const raw = readFileSync(join(dir, file), 'utf-8');
      const data = JSON.parse(raw);
      if (data && data.line_slug) map.set(data.line_slug, data);
    } catch (e) {
      console.warn(`[line-overrides] Skipped invalid file: ${file}`);
    }
  }
  if (map.size > 0) {
    console.log(`[line-overrides] Loaded ${map.size} line override${map.size === 1 ? '' : 's'}`);
  }
  return map;
})();

export const lineOverridesBySlug = _lineOverridesBySlug;
export const lineOverridesCount = _lineOverridesBySlug.size;
export function getLineOverride(lineSlug: string): any | null {
  return _lineOverridesBySlug.get(lineSlug) || null;
}