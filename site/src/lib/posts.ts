import fs from 'node:fs';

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

interface Snapshot {
  posts: Post[];
}

const wordsPerMinute = 200;

function readSnapshot(): Snapshot {
  try {
    return JSON.parse(fs.readFileSync('snapshot.json', 'utf8'));
  } catch {
    throw new Error('Take a snapshot of the posts first: npm run snapshot -- --nothing-live');
  }
}

/** Newest first. */
export const posts = readSnapshot().posts;

export const routeOf = (post: Post) => `/blog/${post.slug}`;

export const dateOf = (iso: string) =>
  new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric', year: 'numeric', timeZone: 'Australia/Sydney' }).format(new Date(iso));

export function readTimeOf({ markdown }: Post): string {
  const words = markdown.replace(/[#*_`>\-[\]()]/g, ' ').split(/\s+/).filter(Boolean);
  return `${Math.max(1, Math.ceil(words.length / wordsPerMinute))} min read`;
}
