import { addressOf, site } from './site';

/** Who made it, for structured data. */
export const author = {
  '@type': 'Person',
  '@id': `${site.url}/#person`,
  name: site.name,
  url: addressOf('/'),
  jobTitle: site.jobTitle,
};
