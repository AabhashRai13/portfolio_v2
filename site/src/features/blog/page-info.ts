import { author } from '../../shared/author';
import type { PageInfo } from '../../shared/layout/page-info';
import { addressOf, site } from '../../shared/site';
import { website } from '../../shared/website';
import { posts, routeOf, type Post } from './posts';

const title = `Writing on Flutter, Android and software | ${site.name}`;
const description = `Articles by ${site.name}, a senior mobile engineer, on Flutter architecture, mobile development and the craft of building software.`;

const blog = {
  '@type': 'Blog',
  '@id': `${addressOf('/blog')}#blog`,
  url: addressOf('/blog'),
  name: `Writing by ${site.name}`,
  isPartOf: website,
};

export const blogPage: PageInfo = {
  route: '/blog',
  title,
  description,
  data: [
    {
      ...blog,
      description,
      inLanguage: site.language,
      author,
      blogPost: posts.map((post) => ({ '@type': 'BlogPosting', headline: post.title, url: addressOf(routeOf(post)), datePublished: post.publishedAt })),
    },
  ],
};

export function postPage(post: Post): PageInfo {
  const address = addressOf(routeOf(post));
  return {
    route: routeOf(post),
    title: `${post.title} | ${site.name}`,
    description: post.summary,
    image: post.cover ?? undefined,
    imageAlt: post.title,
    type: 'article',
    screen: '/blog/:slug',
    data: [
      {
        '@type': 'BlogPosting',
        '@id': `${address}#article`,
        mainEntityOfPage: address,
        isPartOf: blog,
        url: address,
        headline: post.title,
        description: post.summary,
        image: post.cover ?? new URL(site.socialImage, site.url).href,
        datePublished: post.publishedAt,
        dateModified: post.modifiedAt,
        keywords: post.tags,
        inLanguage: site.language,
        author,
        publisher: author,
      },
      {
        '@type': 'BreadcrumbList',
        itemListElement: [
          { '@type': 'ListItem', position: 1, name: 'Writing', item: addressOf('/blog') },
          { '@type': 'ListItem', position: 2, name: post.title, item: address },
        ],
      },
    ],
  };
}
