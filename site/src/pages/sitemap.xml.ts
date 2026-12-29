import { publicPages } from '../lib/catalogue';
import { addressOf } from '../lib/site';

const entry = ({ route, changed }: (typeof publicPages)[number]) =>
  `  <url><loc>${addressOf(route)}</loc>${changed ? `<lastmod>${changed}</lastmod>` : ''}</url>`;

export const GET = () =>
  new Response(
    `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${publicPages.map(entry).join('\n')}
</urlset>
`,
    { headers: { 'Content-Type': 'application/xml' } },
  );
