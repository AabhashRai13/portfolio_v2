import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { ownApps, teamApps } from './apps';

const title = 'Selected work: Flutter and Android apps';
const description = `Apps ${site.name} built end to end, from first screen to release: a donation app in Flutter, a government service, and an offline-first Android app.`;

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
      author,
      hasPart: [
        ...ownApps.map(({ id, name, about, systems, stores }) => ({
          '@type': 'MobileApplication',
          name,
          description: about,
          url: `${addressOf('/work')}#${id}`,
          author,
          ...(systems.length > 0 && { operatingSystem: systems.join(', ') }),
          ...(stores.length > 0 && { sameAs: stores.map(({ address }) => address) }),
        })),
        ...teamApps.map(({ name, about, address }) => ({ '@type': 'MobileApplication', name, description: about, url: address })),
      ],
    },
  ],
};
