import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';
import { featuredApps, teamApps } from './apps';

const title = 'Selected work: Flutter and Android apps';
const description = `Flutter and Android apps by ${site.name}, a mobile app developer in ${site.country}: a shared shopping list, a charity's donation app, and apps built with a team.`;

export const workPage: PageInfo = {
  route: '/work',
  title: `${title} | ${site.name}`,
  description,
  data: [
    {
      '@type': 'CollectionPage',
      '@id': `${addressOf('/work')}#work`,
      url: addressOf('/work'),
      name: title,
      description,
      isPartOf: website,
      author,
      hasPart: [
        ...featuredApps.map(({ id, name, about, role, systems, stores }) => ({
          '@type': 'MobileApplication',
          name,
          description: about,
          url: `${addressOf('/work')}#${id}`,
          [role]: author,
          ...(systems.length > 0 && { operatingSystem: systems.join(', ') }),
          ...(stores.length > 0 && { sameAs: stores.map(({ address }) => address) }),
        })),
        ...teamApps.map(({ name, about, address }) => ({ '@type': 'MobileApplication', name, description: about, url: address, contributor: author })),
      ],
    },
  ],
};
