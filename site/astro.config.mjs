import { defineConfig } from 'astro/config';

import site from '../shared/site.json' with { type: 'json' };

export default defineConfig({
  site: site.url,
  trailingSlash: 'never',
  // Files such as blog.html. The server shows them without the ending.
  build: { format: 'file' },
  devToolbar: { enabled: false },
});
