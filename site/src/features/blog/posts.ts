import fs from 'node:fs';

import type { ImageMetadata } from 'astro';

import type { Picture } from './markdown';

export interface Post {
  id: string;
  slug: string;
  title: string;
  summary: string;
  markdown: string;
  cover: string | null;
  tags: string[];
  publishedAt: string;
  modifiedAt: string;
}

/** What the snapshot learned about a picture. Without a size, it could not be read. */
interface KnownPicture extends Picture {
  /** Ours, and of a kind the build can make smaller copies of. */
  file?: string;
}

interface Snapshot {
  posts: Post[];
  /** By the address the post gives it. */
  pictures: Record<string, KnownPicture>;
}

const wordsPerMinute = 200;

function readSnapshot(): Snapshot {
  try {
    return JSON.parse(fs.readFileSync('snapshot.json', 'utf8'));
  } catch {
    throw new Error('Take a snapshot of the posts first: npm run snapshot -- --nothing-live');
  }
}

const snapshot = readSnapshot();

/** Newest first. */
export const posts = snapshot.posts;
export const pictures = snapshot.pictures;

const files = import.meta.glob<{ default: ImageMetadata }>('../../../snapshot-pictures/*', { eager: true });

/** The picture as the build can make smaller copies of it, if it can. */
export function originalOf({ src, file }: KnownPicture): ImageMetadata | undefined {
  if (!file) return undefined;
  const found = files[`../../../snapshot-pictures/${file}`];
  if (!found) throw new Error(`${src} is not in snapshot-pictures. Take a new snapshot of the posts.`);
  return found.default;
}

export const routeOf = (post: Post) => `/blog/${post.slug}`;

export const dateOf = (iso: string) =>
  new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric', year: 'numeric', timeZone: 'UTC' }).format(new Date(iso));

export function readTimeOf({ markdown }: Post): string {
  const words = markdown.replace(/[#*_`>\-[\]()]/g, ' ').split(/\s+/).filter(Boolean);
  return `${Math.max(1, Math.ceil(words.length / wordsPerMinute))} min read`;
}
