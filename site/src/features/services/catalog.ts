import { addressOf, site } from '../../shared/site';

/** What the services are called together, for structured data. */
export const catalog = {
  '@type': 'OfferCatalog',
  '@id': `${addressOf('/services')}#services`,
  name: `App development services by ${site.name}`,
  url: addressOf('/services'),
};
