import { addressOf, site } from './site';

/** The site each page is part of, for structured data. */
export const website = {
  '@type': 'WebSite',
  '@id': `${site.url}/#website`,
  name: site.name,
  url: addressOf('/'),
};
