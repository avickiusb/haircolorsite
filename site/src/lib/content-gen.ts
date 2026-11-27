// Generates unique editorial content per shade, based on tone + level + formula
// Not templated boilerplate — tone-specific and level-specific prose

const TONE_INSIGHTS: Record<string, { intro: string; character: string; pairs: string }> = {
  'Ash': {
    intro: 'Ash sits in the cool family of hair colors, using blue-based pigment to neutralize warm tones. It\'s the workhorse neutralizer for brunettes and dark blondes.',
    character: 'On its own, ash reads matte, almost dusty. It\'s designed to cancel orange and gold, not to add visible coolness. Pure ash over a warm base produces a neutral result, not a gray one.',
    pairs: 'Ash pairs best with violet for icy blondes, gold for balanced browns, and alone for true neutral brunettes.',
  },
  'Violet': {
    intro: 'Violet is the primary cool neutralizer at higher levels, targeting yellow pigment specifically. It\'s what makes platinum look platinum and eliminates yellow from light blondes.',
    character: 'Violet deposit reads as icy cool on light hair and cool-neutral on medium hair. It\'s more visible than ash at high levels because yellow is easier to cancel than orange.',
    pairs: 'Violet pairs with pearl for shimmering platinum, ash for cool blondes with orange remnants, and matte for extreme silver finishes.',
  },
  'Pearl': {
    intro: 'Pearl is a soft violet-grey tone that adds a cool shimmer to blonde and platinum shades without going stark. It\'s the "soft cool" counterpart to pure violet.',
    character: 'Pearl reads slightly warmer than pure violet, with a subtle metallic quality. It\'s ideal over Level 9–10 bases to add dimension without producing a flat cool result.',
    pairs: 'Pearl pairs with gold for champagne tones, ash for icy blondes, and alone for elegant platinum.',
  },
  'Iridescent': {
    intro: 'Iridescent is the L\'Oréal family equivalent of pearl — a violet-based cool tone with shimmer. It reads almost metallic on pre-lightened blonde.',
    character: 'Iridescent produces a cooler, more dimensional result than plain violet. The base is violet-blue, which neutralizes yellow while adding a cool undertone.',
    pairs: 'Iridescent pairs with gold for cool champagne, ash for cool blondes, and alone for platinum toners.',
  },
  'Gold': {
    intro: 'Gold is the warmth of natural hair color, using yellow-based pigment to add shine and depth. It\'s the classic sunlit blonde and honey brown tone.',
    character: 'Gold reads warm and slightly yellow, but not orange. It adds dimension without aggressive warmth — this is the tone that makes hair look lit-from-within rather than flat.',
    pairs: 'Gold pairs with beige for natural blondes, copper for warm browns, and alone for true warm blonde.',
  },
  'Beige': {
    intro: 'Beige is a balanced tone that sits between gold and violet — warm but not yellow, cool but not icy. It\'s the most "wearable" tone in the blonde family.',
    character: 'Beige reads as natural brown-blonde, with neither visible warmth nor coolness. It\'s what many people mean when they ask for "natural hair color" because it mimics the balanced warmth of untreated hair.',
    pairs: 'Beige pairs with gold for warm beige, violet for cool beige, and alone for the classic neutral blonde.',
  },
  'Copper': {
    intro: 'Copper is pure orange-based warmth — the color of a penny, of autumn leaves, of natural red hair. It\'s the most visible warm tone and fades fastest.',
    character: 'Copper reads bright, warm, and distinctly orange-based. It shows on medium browns and darker blondes most vividly because orange pigment reads strongly at those levels.',
    pairs: 'Copper pairs with gold for warm browns, red for fiery reds, and mahogany for deep auburn.',
  },
  'Mahogany': {
    intro: 'Mahogany is red-violet — deeper and cooler than pure copper, warmer than pure violet. It\'s the rich brown-red of classic auburn hair.',
    character: 'Mahogany reads as a deep, warm brown with a red-violet undertone. It\'s the base of many chocolate and "cherry" shades and adds dimension without the brightness of copper.',
    pairs: 'Mahogany pairs with copper for auburn, red for cherry, and alone for classic chocolate brown.',
  },
  'Red': {
    intro: 'Red is pure, unmediated red pigment — intense, vivid, and inherently unstable. It\'s the most demanding tone to maintain and the most dramatic to look at.',
    character: 'Red reads as a bold warm tone, sometimes slightly orange, sometimes slightly violet depending on the base formula. It fades fastest of all tones because red pigment molecules are largest and release earliest.',
    pairs: 'Red pairs with copper for orange-red, violet for cherry-red, and alone for fire-engine red.',
  },
  'Brown': {
    intro: 'Brown is the neutral family anchor — not warm, not cool, but built on balanced warm-to-neutral pigments. It\'s the safest base for natural-looking results.',
    character: 'Brown reads warm-but-balanced. Depending on the formula, brown can lean slightly warm (via gold undertone), slightly cool (via ash), or stay truly neutral.',
    pairs: 'Brown pairs with gold for warm browns, ash for cool browns, and alone for classic neutral brunette.',
  },
  'Chocolate': {
    intro: 'Chocolate is a deep brown-red tone with visible warmth but no brightness. It\'s the tone of high-quality dark chocolate — rich, dimensional, and slightly warm.',
    character: 'Chocolate reads warm but muted. It adds depth at Levels 3–6 without the brightness of copper or the vividness of red.',
    pairs: 'Chocolate pairs with mahogany for deeper richness, copper for warm chocolate, and alone for classic dark brown.',
  },
  'Neutral': {
    intro: 'Neutral sits exactly between warm and cool — no visible warmth, no visible coolness, just balanced deposit. It\'s the safest tone for grey coverage and natural-looking results.',
    character: 'Neutral reads as the natural color of the hair level without added tone. This is what many people think of as "natural brown" or "natural blonde" — because it mirrors what untreated hair looks like.',
    pairs: 'Neutral pairs with any tone to soften it — add gold for a hint of warmth, ash for a hint of coolness.',
  },
  'Matte': {
    intro: 'Matte is an aggressive cool tone using green-based pigment to produce an ultra-cool, almost silver effect. It\'s the most powerful neutralizer in the cool family.',
    character: 'Matte reads cool-gray, sometimes with a subtle green tint on over-porous hair. It\'s used for extreme brassiness correction, not for everyday color.',
    pairs: 'Matte pairs with ash for cool blondes, silver for metallic finishes, and alone for correction work.',
  },
  'Titanium': {
    intro: 'Titanium is a metallic cool ash — the "gunmetal" of hair color. It\'s specifically used as a toner over pre-lightened hair for a cool metallic sheen.',
    character: 'Titanium reads cold, metallic, and slightly silvery. It\'s not a natural tone — it\'s editorial and avant-garde. Over level 9–10, it produces a distinctly modern cool finish.',
    pairs: 'Titanium pairs with silver for metallic blonde, ash for cool brunette, and alone for editorial finishes.',
  },
  'Silver': {
    intro: 'Silver is a metallic cool tone, closely related to titanium but slightly softer. It\'s used for cool platinum finishes and grey-blending.',
    character: 'Silver reads cool with a metallic sheen, softer than titanium. It\'s the classic "silver blonde" and works beautifully over pre-lightened hair.',
    pairs: 'Silver pairs with ash for cool greys, violet for cool platinum, and alone for metallic finishes.',
  },
  'Cendre': {
    intro: 'Cendre is the French term for "ash" — it\'s a blue-green-based cool tone, more aggressive than standard ash. It produces an especially cool, matte result.',
    character: 'Cendre reads cooler than ash because it contains green in addition to blue. On medium levels, it produces a distinctly cool result; on high levels, it can look almost grey.',
    pairs: 'Cendre pairs with ash for maximum coolness, gold for a balanced cool blonde, and alone for editorial cool finishes.',
  },
  'Sandra': {
    intro: 'Sandra (Sandre) is a soft warm tone that leans slightly beige. It\'s used to add warmth without the yellow intensity of pure gold.',
    character: 'Sandra reads as a gentle warm blonde, close to natural hair color. It\'s between neutral and gold — less yellow than gold, warmer than neutral.',
    pairs: 'Sandra pairs with beige for natural blondes, gold for warmer blondes, and alone for a soft warm finish.',
  },
  'Blue': {
    intro: 'Blue is a specific cool tone that targets orange brassiness directly. It\'s more aggressive than ash for canceling visible orange.',
    character: 'Blue reads aggressively cool — sometimes going past neutral into visible blue on over-porous hair. It\'s the direct opposite of orange on the color wheel.',
    pairs: 'Blue pairs with ash for strong brassiness correction, violet for balanced coolness, and alone for correction work.',
  },
  'Green': {
    intro: 'Green is the direct opposite of red — used specifically to neutralize unwanted red tones in browns and darker blondes.',
    character: 'Green reads cool and slightly murky on its own. It\'s not a visible shade; it\'s a corrective base used inside brown and beige formulas.',
    pairs: 'Green pairs with ash for cool browns, blue for cool dark blondes, and alone for neutralizing red in brunette work.',
  },
  'Mocha': {
    intro: 'Mocha is a violet-green-based brown tone that reads as a cool, dimensional brown. It\'s the "cold coffee" of hair color.',
    character: 'Mocha reads cooler than a neutral brown but warmer than true ash. It\'s a balanced cool-brown that avoids both warmth and stark coolness.',
    pairs: 'Mocha pairs with chocolate for deeper richness, ash for cooler browns, and alone for modern brown shades.',
  },
  'Warm': {
    intro: 'Warm is a broad warm tone that leans slightly gold without being pure gold. It\'s the "natural warmth" tone.',
    character: 'Warm reads as gentle warmth — closer to natural hair color than vivid warmth. It\'s used to soften cool tones without adding visible gold.',
    pairs: 'Warm pairs with gold for brighter warmth, beige for soft balance, and alone for a warm natural finish.',
  },
  'Natural': {
    intro: 'Natural is a balanced tone designed to look like untreated hair color. It\'s the default "safe" choice for grey coverage and correction work.',
    character: 'Natural reads as perfectly neutral hair color — no warmth, no coolness. It\'s designed to match the natural pigment of hair at each level.',
    pairs: 'Natural pairs with any tone to modulate it, and is often used as the base for gray-coverage formulas.',
  },
};

function toneInsight(tone: string): { intro: string; character: string; pairs: string } {
  if (TONE_INSIGHTS[tone]) return TONE_INSIGHTS[tone];
  return {
    intro: `${tone} is a specialized tone in the hair color spectrum.`,
    character: `The ${tone} base modifies the natural pigment at the target level to produce its specific character.`,
    pairs: `${tone} is used in specific formulations where its unique pigment alignment is required.`,
  };
}

export function generateColoristNotes(shade: any, line: any, levelRule: any): string {
  const tone = toneInsight(shade.primary_tone);
  const level = Math.round(Number(shade.level_numeric));
  const formulaType = line.formula_family === 'demi' ? 'demi-permanent' : line.formula_family === 'semi' ? 'semi-permanent direct dye' : 'permanent';
  const lift = line.formula_family === 'demi' ? 'zero lift' : line.formula_family === 'semi' ? 'deposit only' : 'lift and deposit';

  return `${tone.intro} ${tone.character} At Level ${level}, the underlying pigment your hair exposes during processing is ${levelRule?.exposed_underlying_pigment?.toLowerCase() || 'pigment specific to that level'}, so the ${shade.primary_tone.toLowerCase()} base interacts with that specific underlying pigment to produce its result.

As a ${formulaType} shade, ${shade.shade_code} provides ${lift} and is designed to behave predictably when applied at ${line.default_mixing_ratio || 'the manufacturer-specified'} ratio with ${line.recommended_developer || 'the matching developer'}. ${tone.pairs}`;
}

export function generateAchievingGuide(shade: any, line: any, levelRule: any): string[] {
  const level = Math.round(Number(shade.level_numeric));
  const tone = shade.primary_tone;
  const isDemi = line.formula_family === 'demi';
  const isSemi = line.formula_family === 'semi';
  const steps: string[] = [];

  steps.push(`Confirm your starting level. ${shade.shade_code} sits at Level ${level} (${levelRule?.level_name || ''}). If your hair is already at this level, proceed. If it's darker, you'll need to lift first — you cannot deposit up to a lighter level.`);

  if (!isDemi && !isSemi) {
    steps.push(`Pre-lighten if needed. To apply ${shade.shade_code} on hair darker than Level ${level}, lift first using a bleach or high-lift formula to Level ${level}. Never skip lift — permanent color won't lighten more than 4 levels in one session.`);
  } else if (isDemi) {
    steps.push(`Prepare the base. ${shade.shade_code} is a demi-permanent gloss with zero lift. Apply only to hair that's already at Level ${level} or lighter. If you're at Level ${level - 1} or darker, the demi will not show its true character.`);
  } else {
    steps.push(`Apply to pre-lightened hair. ${shade.shade_code} is a direct dye. For true ${shade.shade_name.toLowerCase()} results, apply over hair pre-lightened to Level ${level} or lighter. On natural hair, expect a ${tone.toLowerCase()} overlay on your natural base.`);
  }

  steps.push(`Mix at the correct ratio. ${line.default_mixing_ratio ? `Combine ${line.default_mixing_ratio} with ${line.recommended_developer || 'the matching developer'}.` : 'This shade is ready to use — no developer required.'} Mix to a smooth, even consistency. Do not adjust the ratio — the manufacturer's ratio is calibrated for the formula's specific chemistry.`);

  steps.push(`Apply with intent. Section clean hair and apply from mid-lengths to ends first, then roots — hair closer to the scalp processes faster due to body heat.${tone === 'Violet' || tone === 'Pearl' || tone === 'Ash' ? ' For cool tones, work quickly and evenly — cool pigments absorb faster on the first application.' : ''}${tone === 'Gold' || tone === 'Copper' || tone === 'Red' ? ' For warm tones, pre-saturate the hair with cool water before applying — warm pigments can over-develop on dry hair.' : ''}`);

  const processing = isDemi ? '20 minutes on damp hair' : isSemi ? '20–30 minutes on pre-lightened hair' : '30–35 minutes on dry hair';
  steps.push(`Process for ${processing}. Do not extend processing time hoping for a richer result — extended processing over-deposits pigment and reduces longevity.`);

  steps.push(`Rinse thoroughly with cool water. Skip shampoo for the first 24 hours. Cool-water rinses and post-color conditioning with a bond builder extend color life by 20–30% on average.`);

  return steps;
}

export function generateCommonMistakes(shade: any, line: any): { mistake: string; fix: string }[] {
  const tone = shade.primary_tone;
  const isDemi = line.formula_family === 'demi';
  const isSemi = line.formula_family === 'semi';
  const mistakes: { mistake: string; fix: string }[] = [];

  if (!isDemi && !isSemi) {
    mistakes.push({
      mistake: 'Applying permanent color over previously colored hair',
      fix: 'Permanent color opens the cuticle more aggressively on already-processed hair. If you colored within the last 6 weeks, use a demi-permanent to refresh tone — not a permanent formula. Over-processing causes porosity damage, uneven color, and rapid fade.',
    });
  }

  if (isDemi) {
    mistakes.push({
      mistake: 'Expecting lift from a demi-permanent formula',
      fix: `${shade.shade_code} is a deposit-only formula. It cannot lighten hair — only add tone or deepen. If you need to go lighter, use a permanent formula or pre-lighten first.`,
    });
    mistakes.push({
      mistake: 'Using permanent developer with a demi formula',
      fix: 'Demi formulas require their activating lotion (6–9 volume equivalent), not standard 20-volume developer. Using 20-volume with a demi formula creates a permanent reaction on top of the demi, causing unpredictable results and unnecessary cuticle damage.',
    });
  }

  if (isSemi) {
    mistakes.push({
      mistake: 'Applying direct dye over natural (unlightened) hair',
      fix: `Semi-permanent direct dyes are designed for pre-lightened hair. Applied over natural hair, the color reads as a faint tint, not the intended ${shade.primary_tone.toLowerCase()} result. Pre-lighten to at least Level ${Math.round(Number(shade.level_numeric)) - 1}.`,
    });
    mistakes.push({
      mistake: 'Trying to remove direct dye with standard color remover',
      fix: 'Semi-permanent direct dyes bind differently than oxidative color. Standard color removers won\'t lift them. Direct dye removal requires a bleach bath or specialized direct dye remover, and is best handled by a professional.',
    });
  }

  if (['Ash', 'Violet', 'Cendre', 'Matte', 'Titanium', 'Silver'].includes(tone)) {
    mistakes.push({
      mistake: `Applying ${tone.toLowerCase()} over hair that hasn't been lifted to Level ${Math.round(Number(shade.level_numeric))}`,
      fix: `Cool pigments need adequate lift to work. If you're applying ${tone.toLowerCase()} at Level ${Math.round(Number(shade.level_numeric))} over hair still at Level ${Math.round(Number(shade.level_numeric)) - 2}, the underlying warm pigment will bleed through the cool deposit and produce a murky warm result. Pre-lighten first.`,
    });
  }

  if (['Gold', 'Copper', 'Red'].includes(tone)) {
    mistakes.push({
      mistake: 'Expecting warm tones to last as long as cool tones',
      fix: `${tone} pigments fade 2–3x faster than cool pigments. Expect to refresh every 3–4 weeks (not 6–8) and use a color-depositing shampoo in the ${tone.toLowerCase()} family between salon visits.`,
    });
  }

  return mistakes;
}

export function generateDirectAnswer(shade: any, line: any, levelRule: any, bestMatch: any | null): string {
  const level = Math.round(Number(shade.level_numeric));
  const levelName = levelRule?.level_name || `Level ${level}`;
  const formula = line.formula_family === 'demi' ? 'demi-permanent' : line.formula_family === 'semi' ? 'semi-permanent' : 'permanent';
  const lift = line.formula_family === 'demi' ? 'zero-lift deposit' : line.formula_family === 'semi' ? 'direct deposit' : 'lift and deposit';

  const matchClause = bestMatch
    ? `The closest cross-brand equivalent is ${bestMatch.shade_code} ${bestMatch.shade_name} in ${bestMatch.product_line}.`
    : `No verified cross-brand equivalent exists at the same level and tone.`;

  return `${line.brand_name || shade.brand_title} ${shade.product_line} ${shade.shade_code} (${shade.shade_name}) is a Level ${level} ${levelName.replace(/^Level \d+ — /, '')} shade with a ${shade.primary_tone.toLowerCase()} base. It's a ${formula} formula providing ${lift}, ${line.default_mixing_ratio ? 'mixed ' + line.default_mixing_ratio + ' with ' + (line.recommended_developer || 'the matching developer') : 'ready to apply'}. At Level ${level}, hair exposes ${levelRule?.exposed_underlying_pigment?.toLowerCase() || 'underlying pigment'}, which the ${shade.primary_tone.toLowerCase()} base is designed to work with. ${matchClause}`;
}