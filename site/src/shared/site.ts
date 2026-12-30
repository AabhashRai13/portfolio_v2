import site from '../../../shared/site.json';

export { site };

/**
 * The one public address of a route. Astro's own idea of the current page can
 * end in .html, so canonical links, the sitemap and social tags all use this.
 */
export function addressOf(route: string): string {
  if (!/^\/([a-z0-9-]+(\/[a-z0-9-]+)*)?$/.test(route)) {
    throw new Error(`"${route}" is not a clean route`);
  }
  return `${site.url}${route}`;
}

export const sections = [
  { label: 'Work', route: '/work' },
  { label: 'Services', route: '/services' },
  { label: 'About', route: '/about' },
  { label: 'Writing', route: '/blog' },
  { label: 'Contact', route: '/contact' },
];
