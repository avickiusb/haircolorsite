export function breadcrumbSchema(items: { name: string; href: string }[]): object {
  return {
    '@context': 'https://schema.org',
    '@type': 'BreadcrumbList',
    itemListElement: items.map((item, i) => ({
      '@type': 'ListItem',
      position: i + 1,
      name: item.name,
      ...(i < items.length - 1 ? { item: item.href } : {}),
    })),
  };
}

export function productSchema(shade: any, line: any, url: string): object {
  return {
    '@context': 'https://schema.org',
    '@type': 'Product',
    name: `${shade.product_line} ${shade.shade_code} ${shade.shade_name}`,
    sku: shade.normalized_shade_code,
    brand: { '@type': 'Brand', name: line?.brand_name || shade.brand_title },
    color: shade.shade_name,
    description: `${shade.shade_name} — Level ${shade.level_numeric} ${shade.primary_tone} ${shade.product_line} shade.`,
    url,
    additionalProperty: [
      { '@type': 'PropertyValue', name: 'Level', value: shade.level_numeric },
      { '@type': 'PropertyValue', name: 'Primary Tone', value: shade.primary_tone },
      { '@type': 'PropertyValue', name: 'Formula Type', value: line?.formula_type || 'Unknown' },
      { '@type': 'PropertyValue', name: 'Mixing Ratio', value: line?.default_mixing_ratio || '' },
    ],
  };
}

export function faqSchema(faqs: { question: string; answer: string }[]): object {
  return {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: faqs.map(f => ({
      '@type': 'Question',
      name: f.question,
      acceptedAnswer: { '@type': 'Answer', text: f.answer },
    })),
  };
}

export function collectionPageSchema(name: string, description: string, url: string, count: number): object {
  return {
    '@context': 'https://schema.org',
    '@type': 'CollectionPage',
    name, description, url,
    mainEntity: { '@type': 'ItemList', numberOfItems: count },
  };
}

export function websiteSchema(siteUrl: string, siteName: string): object {
  return {
    '@context': 'https://schema.org',
    '@type': 'WebSite',
    name: siteName,
    url: siteUrl,
    potentialAction: {
      '@type': 'SearchAction',
      target: `${siteUrl}/shades/?q={search_term_string}`,
      'query-input': 'required name=search_term_string',
    },
  };
}
export function articleSchema(opts: {
  title: string;
  description: string;
  url: string;
  author: string;
  datePublished: string;
  dateModified?: string;
  image?: string;
  siteName?: string;
}): object {
  const data: any = {
    '@context': 'https://schema.org',
    '@type': 'Article',
    headline: opts.title,
    description: opts.description,
    mainEntityOfPage: { '@type': 'WebPage', '@id': opts.url },
    author: { '@type': 'Person', name: opts.author },
    datePublished: opts.datePublished,
    publisher: {
      '@type': 'Organization',
      name: opts.siteName || 'HairColorConvert',
    },
  };
  if (opts.dateModified) data.dateModified = opts.dateModified;
  if (opts.image) data.image = opts.image;
  return data;
}

// DefinedTerm schema for shade pages — a shade code is a term in the brand's
// color taxonomy. DefinedTerm replaces Product because Google now requires
// offers / review / aggregateRating on Product (we have none — not a store page).
export function definedTermSchema(shade: any, line: any, canon?: string): Record<string, any> {
  const brand = line?.brand_name || shade?.brand_title || '';
  const prodLine = shade?.product_line || line?.product_line || '';
  const code = String(shade?.shade_code || '').trim();
  const name = String(shade?.shade_name || '').trim();
  const level = shade?.level ?? shade?.shade_level ?? '';
  const tone = shade?.primary_tone || '';
  const termSetName = [brand, prodLine].filter(Boolean).join(' ');
  const lineUrl = canon ? canon.replace(/[^/]+\/?$/, '') : undefined;

  const term: Record<string, any> = {
    '@context': 'https://schema.org',
    '@type': 'DefinedTerm',
    name: [code, name].filter(Boolean).join(' '),
    termCode: code,
    description: [name, level ? 'Level ' + level : '', tone, prodLine].filter(Boolean).join(' — ') + ' shade.',
  };
  if (canon) term.url = canon;
  if (termSetName) {
    term.inDefinedTermSet = {
      '@type': 'DefinedTermSet',
      name: termSetName,
      ...(lineUrl ? { url: lineUrl } : {}),
    };
  }
  return term;
}
