import { defineConfig } from 'astro/config';
export default defineConfig({
  site: 'https://haircolorsite.pages.dev',
  trailingSlash: 'always',
  build: { format: 'directory' }
});