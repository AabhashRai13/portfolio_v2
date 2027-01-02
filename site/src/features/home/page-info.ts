import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';
import { person } from '../about/person';

const home = addressOf('/');

export const homePage: PageInfo = {
  route: '/',
  title: site.title,
  description: site.description,
  data: [
    {
      ...website,
      alternateName: new URL(site.url).hostname,
      description: site.description,
      inLanguage: site.language,
      publisher: { '@id': person['@id'] },
    },
    {
      '@type': 'ProfilePage',
      '@id': `${home}#profile`,
      url: home,
      name: site.title,
      isPartOf: { '@id': website['@id'] },
      mainEntity: person,
    },
  ],
};
