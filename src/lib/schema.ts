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