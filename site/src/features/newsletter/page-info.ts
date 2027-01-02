import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';

const title = 'The newsletter: software and AI, from the inside';
const description = 'Personal stories about building software with and without AI, checked against actual data. One email when there is something worth your time.';

export const newsletterPage: PageInfo = {
  route: '/newsletter',
  title: `${title} | ${site.name}`,
  description,
  data: [
    {
      '@type': 'WebPage',
      '@id': `${addressOf('/newsletter')}#newsletter`,
      url: addressOf('/newsletter'),
      name: title,
      description,
      isPartOf: website,
      author,
    },
  ],
};
