import shades from '../data/hair_shades.json';
import brandLines from '../data/brand_lines.json';

const shadesArr = shades as any[];
const linesArr = brandLines as any[];

export const totalShades = shadesArr.length;
export const totalLines = linesArr.length;
export const totalBrands = new Set(linesArr.map(l => l.brand_name)).size;

export const SHADES_FMT = totalShades.toLocaleString('en-US');
export const LINES_FMT = totalLines.toLocaleString('en-US');
export const BRANDS_FMT = totalBrands.toLocaleString('en-US');