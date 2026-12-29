import { skills } from '../data/skills';
import portrait from '../images/intro-video.jpg';
import { addressOf, site } from './site';

/** Who made it, for structured data. */
export const author = {
  '@type': 'Person',
  '@id': `${site.url}/#person`,
  name: site.name,
  url: addressOf('/'),
  jobTitle: site.jobTitle,
};

export const person = {
  ...author,
  description: site.description,
  email: `mailto:${site.email}`,
  image: new URL(portrait.src, site.url).href,
  address: { '@type': 'PostalAddress', addressCountry: 'AU' },
  knowsAbout: skills.map(({ name }) => name),
  sameAs: Object.values(site.profiles),
};

export const breadcrumbs = (...trail: { name: string; route: string }[]) => ({
  '@type': 'BreadcrumbList',
  itemListElement: trail.map(({ name, route }, index) => ({
    '@type': 'ListItem',
    position: index + 1,
    name,
    item: addressOf(route),
  })),
});
