import { posts, routeOf } from '../lib/posts';
import { addressOf } from '../lib/site';

const newest = posts.map((post) => post.modifiedAt).sort().at(-1);

const pages: { route: string; changed?: string }[] = [
  { route: '/' },
  { route: '/blog', changed: newest },
  ...posts.map((post) => ({ route: routeOf(post), changed: post.modifiedAt })),
];

export const GET = () =>
  new Response(
    `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${pages.map(({ route, changed }) => `  <url><loc>${addressOf(route)}</loc>${changed ? `<lastmod>${changed}</lastmod>` : ''}</url>`).join('\n')}
</urlset>
`,
    { headers: { 'Content-Type': 'application/xml' } },
  );
