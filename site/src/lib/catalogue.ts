import { getCollection } from 'astro:content';

import { posts, routeOf } from './posts';

const inOrder = (a: { data: { order: number } }, b: { data: { order: number } }) => a.data.order - b.data.order;

export const caseStudies = (await getCollection('work')).sort(inOrder);
export const services = (await getCollection('services')).sort(inOrder);

export const caseStudyRoute = (id: string) => `/work/${id}`;
export const serviceRoute = (id: string) => `/services/${id}`;

const newestPost = posts.map((post) => post.modifiedAt).sort().at(-1);

/** Every page search engines should know, and when a post last changed. */
export const publicPages: { route: string; changed?: string }[] = [
  { route: '/' },
  { route: '/about' },
  { route: '/work' },
  { route: '/work/all' },
  { route: '/contact' },
  { route: '/newsletter' },
  { route: '/services' },
  ...services.map(({ id }) => ({ route: serviceRoute(id) })),
  ...caseStudies.map(({ id }) => ({ route: caseStudyRoute(id) })),
  { route: '/blog', changed: newestPost },
  ...posts.map((post) => ({ route: routeOf(post), changed: post.modifiedAt })),
];
