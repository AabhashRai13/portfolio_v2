import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';
import { catalog } from './catalog';
import { services } from './services';

const title = 'Flutter app development, Android & full stack';
const description = `Flutter app development for iOS and Android, native Android in Kotlin, and full stack work in React, Node.js and AWS, by a freelance developer in ${site.country}.`;

export const servicesPage: PageInfo = {
  route: '/services',
  title: `${title} | ${site.name}`,
  description,
  data: [
    {
      '@type': 'WebPage',
      '@id': `${addressOf('/services')}#page`,
      url: addressOf('/services'),
      name: title,
      description,
      isPartOf: website,
      mainEntity: {
        ...catalog,
        itemListElement: services.map(({ id, name, about }) => ({
          '@type': 'Offer',
          itemOffered: {
            '@type': 'Service',
            '@id': `${addressOf('/services')}#${id}`,
            url: `${addressOf('/services')}#${id}`,
            name,
            description: about,
            provider: author,
            areaServed: { '@type': 'Country', name: site.country },
          },
        })),
      },
    },
  ],
};
