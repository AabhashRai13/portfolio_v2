import { posts, routeOf } from './posts';

const newestPost = posts.map((post) => post.modifiedAt).sort().at(-1);

/** Every page search engines should know, and when a post last changed. */
export const publicPages: { route: string; changed?: string }[] = [
  { route: '/' },
  { route: '/about' },
  { route: '/work' },
  { route: '/contact' },
  { route: '/newsletter' },
  { route: '/services' },
  { route: '/blog', changed: newestPost },
  ...posts.map((post) => ({ route: routeOf(post), changed: post.modifiedAt })),
];
