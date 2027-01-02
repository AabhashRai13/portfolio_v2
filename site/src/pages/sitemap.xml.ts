import { posts, routeOf } from '../features/blog/posts';
import { games } from '../features/home/games';
import { addressOf } from '../shared/site';

const newestPost = posts.map((post) => post.modifiedAt).sort().at(-1);

/** Every page search engines should know, and when a post last changed. */
const publicPages: { route: string; changed?: string }[] = [
  { route: '/' },
  { route: '/about' },
  { route: '/work' },
  { route: '/contact' },
  { route: '/newsletter' },
  { route: '/services' },
  ...games.map(({ route }) => ({ route })),
  { route: '/blog', changed: newestPost },
  ...posts.map((post) => ({ route: routeOf(post), changed: post.modifiedAt })),
];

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
