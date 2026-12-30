import introVideo from '../../assets/images/intro-video.jpg';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { person } from './person';

const title = `About ${site.name}, senior mobile engineer`;
const description = `${site.name} is an independent mobile engineer with more than six years of building iOS and Android apps, from first idea to the App Store and Google Play.`;

export const aboutPage: PageInfo = {
  route: '/about',
  title,
  description,
  image: introVideo.src,
  imageAlt: `${site.name} in the intro video`,
  data: [
    {
      '@type': 'ProfilePage',
      '@id': `${addressOf('/about')}#about`,
      url: addressOf('/about'),
      name: title,
      description,
      mainEntity: person,
    },
  ],
};
