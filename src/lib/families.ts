export interface ColorFamily {
  slug: string;
  label: string;
  shortDescription: string;
  longDescription: string;
  tones: string[];
  levelMin: number;
  levelMax: number;
}

import { SHADES_FMT, LINES_FMT, BRANDS_FMT } from './stats';

export const COLOR_FAMILIES: ColorFamily[] = [
  {
    slug: 'red', label: 'Red Hair Color',
    shortDescription: `Every red, copper, and mahogany shade across all ${LINES_FMT} product lines.`,
    longDescription: 'Red hair color spans a wide spectrum from subtle auburn to bold fire-engine red. The shades below include copper, mahogany, and true red tones from every professional salon line, beauty-supply brand, and retail box dye in our database. Filter by level or formula type to find your match.',
    tones: ['Copper', 'Mahogany', 'Red', 'Orange'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'copper', label: 'Copper Hair Color',
    shortDescription: 'Orange-based copper shades across every brand and level.',
    longDescription: 'Copper hair gets its warmth from orange-based pigments. These shades range from subtle strawberry copper at Level 7 to intense burnt copper at Level 4. Copper tones fade fastest of any hair color — we list every major equivalent so you can match your current formula exactly when you touch up.',
    tones: ['Copper', 'Orange'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'mahogany', label: 'Mahogany Hair Color',
    shortDescription: 'Deep red-violet mahogany shades across all brands.',
    longDescription: 'Mahogany sits between red and violet — deeper and cooler than copper but warmer than a pure violet. These shades work beautifully on Level 4–6 bases for a rich, dimensional brown-red finish. Every mahogany shade from Redken, Wella, L\'Oréal, Schwarzkopf, and 20+ other lines is listed here.',
    tones: ['Mahogany', 'Red'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'brown', label: 'Brown Hair Color',
    shortDescription: 'Every brown, chocolate, and mocha shade across all brands.',
    longDescription: 'Brown is the most-worn hair color in the world. This collection includes every neutral brown, chocolate, mocha, and warm brown shade from all 37 professional and DIY lines. Filter by level (4 = medium brown, 5 = light brown, 6 = dark blonde) to find your exact match.',
    tones: ['Brown', 'Chocolate', 'Mocha'],
    levelMin: 1, levelMax: 8,
  },
  {
    slug: 'ash', label: 'Ash Hair Color',
    shortDescription: 'Cool ash, cendre, and silver shades that neutralize brassiness.',
    longDescription: 'Ash hair color uses blue and green undertones to cancel warm brassiness — the #1 reason DIY hair color goes wrong. Every ash, cendre, silver, and titanium shade in our database is listed here, organized by level so you can find the exact ash that cancels the underlying pigment at your starting level.',
    tones: ['Ash', 'Cendre', 'Silver', 'Titanium', 'Matte'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'violet', label: 'Violet Hair Color',
    shortDescription: 'Violet, pearl, and iridescent shades for platinum and cool blondes.',
    longDescription: 'Violet-based shades cancel yellow brassiness and create the icy, platinum finishes that dominate current trends. Every violet, pearl, and iridescent shade from Redken Shades EQ, Wella, L\'Oréal, and every other major line is listed here. Filter by level 9–10 for platinum toners, or level 4–6 for violet brunettes.',
    tones: ['Violet', 'Pearl', 'Iridescent'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'gold', label: 'Gold Hair Color',
    shortDescription: 'Warm golden, beige, and honey shades across every brand.',
    longDescription: `Gold hair color brings warmth and shine — from honey beige at Level 7 to deep golden brown at Level 4. These shades use yellow-based pigments to create natural-looking warmth. Every gold, beige, and warm tone from all ${LINES_FMT} lines is listed here.`,
    tones: ['Gold', 'Beige', 'Warm'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'neutral', label: 'Neutral Hair Color',
    shortDescription: 'Neutral and natural tones — the safest grey-coverage matches.',
    longDescription: 'Neutral shades sit exactly between warm and cool, making them the safest choice for grey coverage and color corrections. Every neutral and natural shade in our database is listed here. The "NN" and "00" series from each brand are designed specifically for 100% grey coverage.',
    tones: ['Neutral', 'Natural', 'Grey'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'blonde', label: 'Blonde Hair Color',
    shortDescription: 'All blonde shades across every brand and tone.',
    longDescription: 'Blonde spans Levels 6 through 10. From dark ash blonde to platinum ice, this collection lists every blonde shade in every tone family — ash, gold, violet, pearl, and neutral. Use the level filters to narrow down, and cross-reference across brands to find your exact dupe.',
    tones: [], levelMin: 6, levelMax: 10,
  },
  {
    slug: 'brunette', label: 'Brunette Hair Color',
    shortDescription: 'All brunette shades across every brand and tone.',
    longDescription: 'Brunette covers Levels 3 through 5 — dark brown, medium brown, and light brown. Every brunette shade from all 37 brands is listed here, organized by level and tone. Filter by cool, warm, or neutral to match your exact undertone.',
    tones: [], levelMin: 3, levelMax: 5,
  },
  {
    slug: 'black', label: 'Black Hair Color',
    shortDescription: 'Every black and near-black shade across every brand.',
    longDescription: 'Black hair color sits at Levels 1 and 2. These shades range from jet black to blue-black, violet-black, and warm black. Every black shade in our database is listed here with its exact formula type and brand specification.',
    tones: [], levelMin: 1, levelMax: 2,
  },
  {
    slug: 'platinum', label: 'Platinum Hair Color',
    shortDescription: 'Icy platinum and very light cool blonde shades.',
    longDescription: 'Platinum is the lightest and coolest of the blonde families — Levels 9 through 10 in ash, violet, pearl, and cendre tones. These shades require a pre-lightened base (usually level 10+) and are typically toners or demi-permanent glosses, not permanent colors.',
    tones: ['Ash', 'Cendre', 'Violet', 'Pearl', 'Titanium', 'Silver', 'Iridescent', 'Neutral'],
    levelMin: 9, levelMax: 12,
  },
  {
    slug: 'cool', label: 'Cool Hair Color',
    shortDescription: 'Every cool-toned shade — ash, violet, blue, silver, and more.',
    longDescription: 'Cool hair color uses blue, green, and violet undertones to neutralize warmth. This collection includes every ash, cendre, violet, pearl, blue, silver, titanium, and iridescent shade in the database — the largest and most-searched category on this site.',
    tones: ['Ash', 'Cendre', 'Violet', 'Pearl', 'Blue', 'Silver', 'Titanium', 'Iridescent', 'Matte', 'Green'],
    levelMin: 1, levelMax: 12,
  },
  {
    slug: 'warm', label: 'Warm Hair Color',
    shortDescription: 'Every warm-toned shade — gold, copper, red, and more.',
    longDescription: 'Warm hair color uses yellow, orange, and red undertones to create depth and shine. This collection includes every gold, copper, red, mahogany, brown, chocolate, beige, and warm shade in the database — perfect for finding warm alternatives to cool or neutral tones.',
    tones: ['Gold', 'Copper', 'Red', 'Mahogany', 'Brown', 'Chocolate', 'Warm', 'Beige', 'Orange', 'Pink', 'Mocha'],
    levelMin: 1, levelMax: 12,
  },
];

export function getFamily(slug: string): ColorFamily | undefined {
  return COLOR_FAMILIES.find(f => f.slug === slug);
}