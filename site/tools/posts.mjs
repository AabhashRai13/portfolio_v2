import { createHash } from 'node:crypto';

import site from '../../shared/site.json' with { type: 'json' };

/** Stops a publication, with the reason in words. */
export class PublishingError extends Error {}

const published = {
  from: [{ collectionId: 'posts' }],
  where: { fieldFilter: { field: { fieldPath: 'isPublished' }, op: 'EQUAL', value: { booleanValue: true } } },
};

const slugPattern = /^[a-z0-9]+(-[a-z0-9]+)*$/;

/**
 * Every published post, newest first. `ask(method, body)` puts one request to
 * Firestore. A count taken at the same moment proves none is missing.
 */
export async function readPublishedPosts(ask) {
  const reply = await ask('runQuery', { structuredQuery: published });
  if (!Array.isArray(reply)) {
    throw new PublishingError(`Firestore did not list the posts: ${reply?.error?.message ?? 'unexpected reply'}`);
  }
  const documents = reply.flatMap((entry) => entry.document ?? []);
  const expected = await countAt(ask, reply.at(-1)?.readTime);
  if (documents.length !== expected) {
    throw new PublishingError(`Firestore sent ${documents.length} of ${expected} published posts.`);
  }
  if (expected === 0) throw new PublishingError('There are no published posts.');

  const posts = documents.map(toPost);
  refuseSharedAddresses(posts);
  return posts.sort((a, b) => b.publishedAt.localeCompare(a.publishedAt));
}

async function countAt(ask, readTime) {
  const reply = await ask('runAggregationQuery', {
    readTime,
    structuredAggregationQuery: { structuredQuery: published, aggregations: [{ alias: 'n', count: {} }] },
  });
  const count = Number(reply?.[0]?.result?.aggregateFields?.n?.integerValue);
  if (!Number.isInteger(count)) throw new PublishingError('Firestore did not count the posts.');
  return count;
}

function toPost({ name, updateTime, fields = {} }) {
  const id = name.split('/').at(-1);
  const problems = [];
  const required = (field) => {
    const text = fields[field]?.stringValue?.trim();
    if (!text) problems.push(`${field} is missing`);
    return text;
  };
  const oneLine = (field) => required(field)?.replace(/\s+/g, ' ');

  const slug = required('slug');
  if (slug && !slugPattern.test(slug)) {
    problems.push(`slug "${slug}" may only hold lowercase letters, digits and single hyphens`);
  }
  const publishedAt = new Date(fields.publishedAt?.timestampValue ?? NaN);
  if (Number.isNaN(publishedAt.valueOf())) problems.push('publishedAt is not a date');
  const tags = (fields.tags?.arrayValue?.values ?? []).map((tag) => tag.stringValue?.trim());
  if (tags.some((tag) => !tag)) problems.push('tags must all be text');
  const coverAddress = fields.coverImageUrl?.stringValue?.trim();
  const cover = coverAddress ? URL.parse(coverAddress, site.url) : null;
  if (coverAddress && cover?.protocol !== 'https:') problems.push('coverImageUrl must start with https://');

  const post = {
    id,
    slug,
    title: oneLine('title'),
    summary: oneLine('summary'),
    markdown: required('contentMarkdown'),
    cover: cover?.href ?? null,
    tags,
  };
  if (problems.length) throw new PublishingError(`The post "${id}" cannot be published: ${problems.join('; ')}.`);
  return { ...post, publishedAt: publishedAt.toISOString(), modifiedAt: new Date(updateTime).toISOString() };
}

function refuseSharedAddresses(posts) {
  const owners = new Map();
  for (const { id, slug } of posts) {
    if (owners.has(slug)) {
      throw new PublishingError(`The posts "${owners.get(slug)}" and "${id}" both want the address ${slug}.`);
    }
    owners.set(slug, id);
  }
}

/**
 * Sets the posts against those that are live. A renamed post keeps its former
 * addresses as redirects. A post that is gone has to be named in `removed`,
 * because a deploy deletes its page.
 */
export function reconcile(posts, livePosts, removed = []) {
  const current = new Set(posts.map((post) => post.id));
  const unexpected = livePosts.filter((post) => !current.has(post.id) && !removed.includes(post.slug));
  if (unexpected.length) {
    const slugs = unexpected.map((post) => post.slug).join(',');
    throw new PublishingError(`These live posts are no longer published: ${slugs}. If that is right, deploy again with them named as removed.`);
  }

  const before = new Map(livePosts.map((post) => [post.id, post]));
  const withHistory = posts.map((post) => {
    const known = before.get(post.id);
    const addresses = known ? [...known.formerSlugs, known.slug] : [];
    return { ...post, formerSlugs: [...new Set(addresses)].filter((slug) => slug !== post.slug) };
  });
  const taken = new Set(posts.map((post) => post.slug));
  const redirects = withHistory.flatMap((post) =>
    post.formerSlugs.filter((slug) => !taken.has(slug)).map((from) => ({ from, to: post.slug })),
  );
  return { posts: withHistory, redirects };
}

/** Changes only when a reader would see a difference, in the words or in our own pictures. */
export function publicationHash(posts, pictures = {}) {
  const visible = posts.map(({ slug, title, summary, markdown, cover, tags, publishedAt }) => [
    slug, title, summary, markdown, cover, tags, publishedAt,
  ]);
  const shown = Object.values(pictures).map(({ src }) => src);
  return createHash('sha256').update(JSON.stringify([visible, shown])).digest('hex');
}
