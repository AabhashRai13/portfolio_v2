import introVideo from '../../assets/images/intro-video.jpg';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';
import { intro } from './intro-video';
import { person } from './person';

const title = `About ${site.name}, senior Flutter developer in ${site.country}`;
const description = `${site.name} is a senior Flutter and Android developer with more than six years of building mobile apps, from first idea to the App Store and Google Play.`;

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
      isPartOf: website,
      mainEntity: person,
      video: {
        '@type': 'VideoObject',
        name: `${site.name} introduces himself`,
        description: `A one-minute introduction to ${site.name}, senior Flutter developer.`,
        thumbnailUrl: new URL(introVideo.src, site.url).href,
        uploadDate: intro.uploadedAt,
        duration: intro.duration,
        url: intro.address,
        embedUrl: intro.player,
      },
    },
  ],
};
