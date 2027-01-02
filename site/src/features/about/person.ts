import portrait from '../../assets/images/intro-video.jpg';
import { author } from '../../shared/author';
import { site } from '../../shared/site';
import { catalog } from '../services/catalog';
import { skills } from './skills';

/** Everything about the owner that search engines may show. */
export const person = {
  ...author,
  description: site.description,
  email: `mailto:${site.email}`,
  image: new URL(portrait.src, site.url).href,
  address: { '@type': 'PostalAddress', addressCountry: 'AU' },
  knowsAbout: skills.map(({ name }) => name),
  hasOfferCatalog: catalog,
  sameAs: Object.values(site.profiles),
};
