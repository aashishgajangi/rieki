// @ts-check
// rieki.app — fully static (same setup as gajangi.com): nginx serves dist/.
import { defineConfig } from 'astro/config'
import sitemap from '@astrojs/sitemap'
import tailwindcss from '@tailwindcss/vite'

export default defineConfig({
  site: 'https://rieki.app',
  trailingSlash: 'never',
  integrations: [sitemap({ filter: (page) => !page.endsWith('/404') })],
  build: {
    // /privacy.html (served as /privacy by nginx try_files), no trailing slash.
    format: 'file',
    // Inline CSS: no render-blocking request (hash-pinned in the CSP).
    inlineStylesheets: 'always',
    assets: '_assets',
  },
  vite: { plugins: [tailwindcss()] },
})
