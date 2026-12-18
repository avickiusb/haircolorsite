import seoConfig from '../data/seo.config.json';
const patterns = (seoConfig as any).patterns;
const descPatterns = (seoConfig as any).descriptions;

// Short, searchable line identifiers. Users search "Shades EQ 09V",
// not "Redken Shades EQ Gloss 09V" — the two-letter abbreviations are
// what actually get typed.
const LINE_SHORT: Record<string, string> = {
  "Anti-Aging Permanent Liqui-Creme": "AGEbeautiful",
  "Evolution of the Color": "Alfaparf Evolution",
  "Colorance": "Goldwell Colorance",
  "Elumen": "Goldwell Elumen",
  "Elumen Pure": "Goldwell Elumen Pure",
  "Topchic": "Goldwell Topchic",
  "LumiShine Permanent Creme Color": "Joico LumiShine",
  "Permanent Color": "Kenra Permanent",
  "Color System": "Kuul Color",
  "Dia Light / Dia Color": "L'Oreal Dia",
  "INOA": "L'Oreal INOA",
  "Majirel": "L'Oreal Majirel",
  "SoColor Pre-Bonded": "Matrix SoColor",
  "The Color": "Paul Mitchell",
  "The Color XG": "Paul Mitchell XG",
  "ChromaSilk": "Pravana ChromaSilk",
  "ChromaSilk VIVIDS": "Pravana VIVIDS",
  "FACTION8 Permanent Color": "Pulp Riot FACTION8",
  "Chromatics": "Redken Chromatics",
  "Color Gels Lacquers": "Redken Color Gels",
  "Cover Fusion": "Redken Cover Fusion",
  "Shades EQ Gloss": "Shades EQ",
  "Revlonissimo Colorsmetique": "Revlonissimo",
  "Salermvison": "Salermvison",
  "Igora Royal": "Igora Royal",
  "Igora Royal Absolutes": "Igora Absolutes",
  "Igora Vibrance": "Igora Vibrance",
  "Igora Zero Amm": "Igora Zero Amm",
  "Color Charm Demi-Permanent": "Color Charm Demi",
  "Color Charm Permanent Liquid": "Wella Color Charm",
  "Color Fresh": "Wella Color Fresh",
  "Color Touch": "Wella Color Touch",
  "Illumina Color": "Wella Illumina",
  "Koleston Perfect ME+": "Wella Koleston",
  "Pure Perfection": "Wella Pure Perfection",
  "Shinefinity": "Wella Shinefinity",
  "Yellow Color": "Yellow Professional",
};

function shortBrand(name: string): string {
  if (!name) return '';
  const map: Record<string, string> = {
    "L'Oréal Professionnel": "L'Oréal",
    "Revlon Professional": "Revlon",
    "Alfaparf Milano": "Alfaparf",
    "Yellow Professional": "Yellow",
  };
  return map[name] || name;
}

function getLineId(line: any, shade: any): string {
  const pl = shade?.product_line || '';
  if (LINE_SHORT[pl]) return LINE_SHORT[pl];
  const b = shortBrand(line?.brand_name || shade?.brand_title || '');
  return b ? `${b} ${pl}`.trim() : pl;
}

// A shade is a "toner" if its line is demi/semi/acidic OR the code is a
// known toner prefix (Wella Color Charm T18/T14/T28 are toners inside a
// permanent line — line-level formula_type alone misses them).
const TONER_COOL_TONES = [
  'violet', 'ash', 'pearl', 'blue', 'silver', 'cendre',
  'iridescent', 'cool', 'grey', 'gray', 'platinum', 'steel',
  'titanium', 'chrome', 'smoke', 'smokey', 'smoked'
];

function isTonerShade(shade: any, line: any): boolean {
  // 1. Explicit is_toner override (future colorist verification)
  if (typeof shade?.is_toner === 'boolean') return shade.is_toner;

  // 2. T-prefix code is always a toner (Wella T18/T14/T28 inside a permanent line)
  const code = String(shade?.shade_code || '').trim();
  if (/^T\d/i.test(code)) return true;

  // 3. Otherwise must be in a demi/semi/acidic line
  const ft = String(line?.formula_type || '').toLowerCase();
  if (!/demi|semi|acidic|toner/.test(ft)) return false;

  // 4. Level from field, fallback to code prefix (data: level often blank)
  let level = parseInt(
    String(shade?.level ?? shade?.shade_level ?? shade?.Level ?? '0'), 10
  );
  if (!level) {
    const codeLevel = parseInt(code.replace(/^0+/, '').replace(/[^0-9].*$/, ''), 10);
    level = codeLevel || 0;
  }

  // 5. Cool-tone signal from primary_tone / secondary_tone / shade_name
  const toneText = (
    String(shade?.primary_tone || '') + ' ' +
    String(shade?.secondary_tone || '') + ' ' +
    String(shade?.shade_name || '')
  ).toLowerCase();
  const isCool = TONER_COOL_TONES.some(t => toneText.includes(t));

  // 6. High-level cool shades in a demi/acidic line = toner (level 7 is a valid toner level)
  return level >= 7 && isCool;
}

export function fillPattern(pattern: string, vars: Record<string, string | number>): string {
  let result = pattern;
  for (const [key, value] of Object.entries(vars)) {
    result = result.replace(new RegExp(`\\{${key}\\}`, 'g'), String(value));
  }
  return result;
}

function truncate(text: string, max: number): string {
  if (text.length <= max) return text;
  const cut = text.substring(0, max - 3);
  const lastSpace = cut.lastIndexOf(' ');
  if (lastSpace > max * 0.55) return cut.substring(0, lastSpace).trim() + '...';
  return cut.trim() + '...';
}

// Shades: exact-match base + optional searched hook.
// Base is NEVER truncated unless it alone exceeds 60.
export function shadeTitle(shade: any, line: any): string {
  const lineId = getLineId(line, shade);
  const base = `${lineId} ${shade.shade_code} ${shade.shade_name}`.trim();

  // Only toner shades get a hook. "Toner" and "dupe" are genuinely typed
  // in search for toner shades; they are not for obscure permanent shades.
  // For non-toner: exact match only. No filler.
  if (isTonerShade(shade, line) && base.length <= 52) {
    const hooks = [': Toner', ': Dupes', ''];
    for (const h of hooks) {
      if ((base + h).length <= 60) return base + h;
    }
  }

  return truncate(base, 60);
}

// Descriptions: lead with the identifier, add ONE specific fact + the equivalent count
export function shadeDescription(shade: any, line: any, bestMatchCount: number): string {
  const lineId = getLineId(line, shade);
  const base = `${lineId} ${shade.shade_code} ${shade.shade_name}`;
  const n = bestMatchCount || 3;
  const tone = shade.primary_tone || 'color';
  const level = shade.level_numeric;

  // Build desc without character pressure — truncate at 158 with natural cut
  const candidates = [
    `${base} is a Level ${level} ${tone} shade. See the ${n} closest cross-brand equivalents, plus mixing ratio and developer guidance.`,
    `${base}: Level ${level} ${tone}. ${n} closest cross-brand matches with mixing ratios and tone warnings.`,
    `${base}: Level ${level} ${tone} with ${n} closest equivalents across other brands.`,
    `${base}: Level ${level} ${tone}.`,
  ];
  for (const c of candidates) {
    if (c.length <= 158) return c;
  }
  return truncate(candidates[0], 158);
}

// Lines: exact full name + Chart/Shades. Brand prefix always included.
export function lineTitle(line: any, shadeCount: number): string {
  const fullName = String(line.product_line || '');
  const brandName = shortBrand(line.brand_name || '');
  const alreadyPrefixed = fullName.toLowerCase().includes(brandName.toLowerCase());
  const base = alreadyPrefixed ? fullName : `${brandName} ${fullName}`.trim();

  const hooks = [': Chart and Shades', ': Shades and Chart', ': Chart', ': Shades', ''];
  for (const h of hooks) {
    if ((base + h).length <= 60) return base + h;
  }
  return truncate(base, 60);
}

export function lineDescription(line: any, shadeCount: number): string {
  const fullName = String(line.product_line || '');
  const brandName = shortBrand(line.brand_name || '');
  const alreadyPrefixed = fullName.toLowerCase().includes(brandName.toLowerCase());
  const base = alreadyPrefixed ? fullName : `${brandName} ${fullName}`.trim();

  const candidates = [
    `Full ${base} shade chart: ${shadeCount} shades with level, tone, and closest cross-brand equivalents.`,
    `All ${shadeCount} ${base} shades with level, tone, and cross-brand equivalents.`,
    `Every ${base} shade with level, tone, and cross-brand equivalents.`,
  ];
  for (const c of candidates) {
    if (c.length <= 158) return c;
  }
  return truncate(candidates[0], 158);
}

// Families: "{family} Hair Color: N shades across M brands" — "hair color" is the search phrase
export function familyTitle(family: any, shadeCount: number): string {
  const familyName = family.label.replace(' Hair Color', '').replace(/ Hair$/, '');
  const candidates = [
    `${familyName} Hair Color: ${shadeCount} Shades Across Brands`,
    `${familyName} Hair Color Shades: ${shadeCount} Shades`,
    `${familyName} Hair Color`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

export function familyDescription(family: any): string {
  const familyName = String(family.label || '').replace(' Hair Color', '').replace(/ Hair$/, '').toLowerCase();
  const n = family.count || family.shadeCount || 0;
  const brands = family.brandCount || family.brands || 0;
  const lo = family.levelMin || 1;
  const hi = family.levelMax || 10;

  const candidates = [
    `${n} ${familyName} hair color shades across ${brands} brands, spanning Levels ${lo}-${hi}. Filterable by brand, level, and undertone.`,
    `${n} ${familyName} shades across ${brands} brands, Levels ${lo}-${hi}. Filter by brand, level, undertone.`,
    `${n} ${familyName} hair color shades across ${brands} brands.`,
  ];
  for (const c of candidates) {
    if (c.length <= 158) return c;
  }
  return truncate(candidates[0], 158);
}

// Level: "Level N Hair" is the mass-volume phrase, "Best Toners" the intent modifier
export function levelTitle(l: number, n: number): string {
  const candidates = [
    `Level ${l} Hair Color: Best Toners and Shades`,
    `Level ${l} Hair Color: Best Toners`,
    `Level ${l} Hair Color: Shades and Toners`,
    `Level ${l} Hair Color Guide`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

export function levelToneTitle(l: number, t: string, n: number): string {
  const candidates = [
    `Level ${l} ${t} Hair: Best Toners and Shades`,
    `Level ${l} ${t} Hair: Best Toners`,
    `Level ${l} ${t} Hair Color Guide`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

// Brand: "hair color chart" is the searched phrase, brand prefix always
export function brandTitle(b: string, n: number, lc: number): string {
  const brand = shortBrand(b);
  const candidates = [
    `${brand} Hair Color Chart: ${n} Shades, ${lc} ${lc === 1 ? 'Line' : 'Lines'}`,
    `${brand} Hair Color Chart: ${n} Shades`,
    `${brand} Color Chart: ${n} Shades`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

// Chart: inputs are full product_line names. Map through LINE_SHORT
// so "Koleston Perfect ME+" becomes "Wella Koleston".
export function chartTitle(a: string, b: string): string {
  const aId = LINE_SHORT[a] || a;
  const bId = LINE_SHORT[b] || b;
  const candidates = [
    `${aId} to ${bId} Conversion Chart`,
    `${aId} to ${bId} Conversion`,
    `${aId} to ${bId} Shade Equivalents`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

// Convert line landing: the "X conversions" page for each source line.
export function convertLineTitle(productLine: string): string {
  const id = LINE_SHORT[productLine] || productLine;
  const candidates = [
    `${id} Conversions: Every Cross-Brand Chart`,
    `${id} Cross-Brand Conversion Charts`,
    `${id} Conversions`,
  ];
  for (const c of candidates) {
    if (c.length <= 60) return c;
  }
  return truncate(candidates[0], 60);
}

// Family meta description: prefer the rich editorial over the thin shortDescription.
export function familyMetaDescription(editorial: string, shortDesc: string): string {
  if (editorial && editorial.length >= 100) {
    return truncate(editorial, 158);
  }
  return truncate(shortDesc || '', 158);
}

// Guide: use the title as-is — it IS the search phrase. No filler suffix.
export function guideTitle(t: string): string {
  return truncate(t, 60);
}