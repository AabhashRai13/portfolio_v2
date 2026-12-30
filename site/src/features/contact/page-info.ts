import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';

const title = `Contact ${site.name}, senior mobile engineer`;
const description = `Tell ${site.name} about the app you are building or need rescued. Independent Flutter and native Android engineer based in Australia. Replies within one business day.`;

export const contactPage: PageInfo = {
  route: '/contact',
  title,
  description,
  data: [
    {
      '@type': 'ContactPage',
      '@id': `${addressOf('/contact')}#contact`,
      url: addressOf('/contact'),
      name: title,
      description,
      mainEntity: { ...author, email: `mailto:${site.email}`, sameAs: Object.values(site.profiles) },
    },
  ],
};
