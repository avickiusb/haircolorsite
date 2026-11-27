export function levelName(n: number): string {
  const map: Record<number, string> = {
    1: 'Black', 2: 'Very Dark Brown', 3: 'Dark Brown', 4: 'Medium Brown',
    5: 'Light Brown', 6: 'Dark Blonde', 7: 'Medium Blonde', 8: 'Light Blonde',
    9: 'Very Light Blonde', 10: 'Lightest Blonde', 11: 'Platinum', 12: 'Ultra Blonde',
  };
  const key = Math.round(n);
  return map[key] || `Level ${key}`;
}

export function formulaShort(formulaType: string): string {
  if (formulaType.includes('Semi-Permanent')) return 'Semi-Permanent';
  if (formulaType.includes('Demi-Permanent')) return 'Demi-Permanent';
  if (formulaType.includes('Permanent')) return 'Permanent';
  return formulaType;
}

export function marketTierShort(tier: string): string {
  if (tier.includes('Professional')) return 'Salon';
  if (tier.includes('Beauty Supply')) return 'Beauty Supply';
  if (tier.includes('Retail')) return 'Drugstore';
  if (tier.includes('Vivid')) return 'Vivid';
  return tier;
}

export function shuffleSeeded<T>(arr: T[], seed: number): T[] {
  const copy = [...arr];
  let s = seed;
  for (let i = copy.length - 1; i > 0; i--) {
    s = (s * 9301 + 49297) % 233280;
    const j = Math.floor((s / 233280) * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}
export function pluralize(count: number, singular: string, plural?: string): string {
  const word = count === 1 ? singular : (plural || singular + 's');
  return `${count} ${word}`;
}