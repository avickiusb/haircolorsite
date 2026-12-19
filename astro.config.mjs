import { readFileSync } from 'node:fs';
const _siteConfig = JSON.parse(readFileSync(new URL('./src/data/site.config.json', import.meta.url), 'utf-8'));

import { defineConfig } from 'astro/config';
export default defineConfig({
  site: _siteConfig.siteUrl,
  trailingSlash: 'always',
  build: { format: 'directory' }
});