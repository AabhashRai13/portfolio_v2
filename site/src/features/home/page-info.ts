import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { person } from '../about/person';

const home = addressOf('/');

export const homePage: PageInfo = {
  route: '/',
  title: site.title,
  description: site.description,
  data: [
    {
      '@type': 'WebSite',
      '@id': `${home}#website`,
      url: home,
      name: site.name,
      description: site.description,
      inLanguage: 'en',
      publisher: { '@id': person['@id'] },
    },
    {
      '@type': 'ProfilePage',
      '@id': `${home}#profile`,
      url: home,
      name: site.title,
      isPartOf: { '@id': `${home}#website` },
      mainEntity: person,
    },
  ],
};
