import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { services } from './services';

const title = 'Mobile app and full stack development services';
const description =
  'Independent engineer based in Australia. I build Flutter, native Android and full stack apps in React, Node.js, TypeScript and AWS, and take over existing ones.';

export const servicesPage: PageInfo = {
  route: '/services',
  title: `${title} | ${site.name}`,
  description,
  data: [
    {
      '@type': 'OfferCatalog',
      '@id': `${addressOf('/services')}#services`,
      url: addressOf('/services'),
      name: title,
      description,
      itemListElement: services.map(({ id, name, about }) => ({
        '@type': 'Offer',
        itemOffered: { '@type': 'Service', name, description: about, url: `${addressOf('/services')}#${id}`, provider: author },
      })),
    },
  ],
};
