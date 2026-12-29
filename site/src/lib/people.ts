import { addressOf, site } from './site';

/** Who made it, for structured data. */
export const author = {
  '@type': 'Person',
  '@id': `${site.url}/#person`,
  name: site.name,
  url: addressOf('/'),
  jobTitle: site.jobTitle,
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
