import seoConfig from '../data/seo.config.json';
const patterns = (seoConfig as any).patterns;
const descPatterns = (seoConfig as any).descriptions;
export function fillPattern(pattern: string, vars: Record<string, string | number>): string {
  let result = pattern;
  for (const [key, value] of Object.entries(vars)) {
    result = result.replace(new RegExp(`\\{${key}\\}`, 'g'), String(value));
  }
  return result;
}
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
function truncate(text: string, max: number): string {
  if (text.length <= max) return text;
  const cut = text.substring(0, max - 3);
  const lastSpace = cut.lastIndexOf(' ');
  if (lastSpace > max * 0.55) return cut.substring(0, lastSpace).trim() + '...';
  return cut.trim() + '...';
}
export function shadeTitle(shade: any, line: any): string {
  const raw = fillPattern(patterns.shade, {
    code: shade.shade_code, name: shade.shade_name,
    brand: shortBrand(line?.brand_name || shade.brand_title),
    line: shade.product_line, level: shade.level_numeric, tone: shade.primary_tone,
  });
  return truncate(raw, 60);
}
export function shadeDescription(shade: any, line: any, bestMatchCount: number): string {
  const raw = fillPattern(descPatterns.shade, {
    code: shade.shade_code, name: shade.shade_name,
    brand: shortBrand(line?.brand_name || shade.brand_title),
    line: shade.product_line, level: shade.level_numeric, tone: shade.primary_tone,
    n: bestMatchCount || 3,
  });
  return truncate(raw, 158);
}
export function lineTitle(line: any, shadeCount: number): string {
  const raw = fillPattern(patterns.line, { line: line.product_line, n: shadeCount, brand: line.brand_name || '' });
  return truncate(raw, 60);
}
export function lineDescription(line: any, shadeCount: number): string {
  const raw = fillPattern(descPatterns.line, { line: line.product_line, n: shadeCount, nDest: 0, brand: line.brand_name || '' });
  return truncate(raw, 158);
}
export function familyTitle(family: any, shadeCount: number): string {
  const raw = fillPattern(patterns.family, { family: family.label.replace(' Hair Color', ''), n: shadeCount });
  return truncate(raw, 60);
}
export function familyDescription(family: any): string {
  const raw = fillPattern(descPatterns.family, {
    family: family.label.replace(' Hair Color', '').toLowerCase(),
    n: 0, brands: 0, levelMin: family.levelMin, levelMax: family.levelMax,
  });
  return truncate(raw, 158);
}

export function levelTitle(l:number,n:number):string{return truncate(fillPattern(patterns.level,{level:l,n}),60);}
export function levelToneTitle(l:number,t:string,n:number):string{return truncate(fillPattern(patterns.levelTone,{level:l,tone:t,n}),60);}
export function brandTitle(b:string,n:number,lc:number):string{return truncate(fillPattern(patterns.brand,{brand:shortBrand(b),n,lines:lc}),60);}
export function chartTitle(a:string,b:string):string{return truncate(fillPattern(patterns.chart,{brandA:shortBrand(a),brandB:shortBrand(b)}),60);}
export function guideTitle(t:string):string{return truncate(t,60);}