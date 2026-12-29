import assert from 'node:assert/strict';
import { test } from 'node:test';

import { publicationHash, readPublishedPosts, reconcile, PublishingError } from '../tools/posts.mjs';

const document = (id, fields = {}) => ({
  document: {
    name: `projects/p/databases/(default)/documents/posts/${id}`,
    updateTime: '2026-04-27T10:00:00Z',
    fields: {
      isPublished: { booleanValue: true },
      slug: { stringValue: id.toLowerCase() },
      title: { stringValue: `Title of ${id}` },
      summary: { stringValue: 'A summary' },
      contentMarkdown: { stringValue: '# Title\n\nWords' },
      publishedAt: { timestampValue: '2026-04-23T06:40:44Z' },
      tags: { arrayValue: { values: [{ stringValue: 'Flutter' }] } },
      coverImageUrl: { stringValue: 'https://aabhashrai.com/blog-media/a.jpg' },
      ...fields,
    },
  },
  readTime: '2026-12-29T04:14:52.061283Z',
});

/** Answers as Firestore would, noting what was asked. */
const firestore = (documents, count = documents.length) => {
  const asked = [];
  const ask = async (method, body) => {
    asked.push({ method, body });
    return method === 'runQuery'
      ? documents.length ? documents : [{ readTime: '2026-12-29T04:14:52.061283Z' }]
      : [{ result: { aggregateFields: { n: { integerValue: String(count) } } } }];
  };
  return { ask, asked };
};

const read = (documents, count) => readPublishedPosts(firestore(documents, count).ask);
const stopsWith = (pattern) => (error) => error instanceof PublishingError && pattern.test(error.message);

test('a post arrives with everything a page needs', async () => {
  const [post] = await read([document('first')]);
  assert.deepEqual(post, {
    id: 'first',
    slug: 'first',
    title: 'Title of first',
    summary: 'A summary',
    markdown: '# Title\n\nWords',
    cover: 'https://aabhashrai.com/blog-media/a.jpg',
    tags: ['Flutter'],
    publishedAt: '2026-04-23T06:40:44.000Z',
    modifiedAt: '2026-04-27T10:00:00.000Z',
  });
});

test('newest posts come first', async () => {
  const at = (time) => ({ publishedAt: { timestampValue: time } });
  const posts = await read([document('old', at('2026-01-01T00:00:00Z')), document('new', at('2026-05-01T00:00:00Z'))]);
  assert.deepEqual(posts.map((post) => post.slug), ['new', 'old']);
});

test('the count is asked for at the moment the posts were read', async () => {
  const server = firestore([document('first')]);
  await readPublishedPosts(server.ask);
  assert.equal(server.asked[1].body.readTime, '2026-12-29T04:14:52.061283Z');
});

test('a reply with posts missing stops the build', () =>
  assert.rejects(read([document('first')], 3), stopsWith(/sent 1 of 3/)));

test('no posts at all stops the build', () => assert.rejects(read([]), stopsWith(/no published posts/i)));

test('a reply that is not a list of posts stops the build', () =>
  assert.rejects(readPublishedPosts(async () => ({ error: { message: 'denied' } })), stopsWith(/denied/)));

for (const [name, fields, reason] of [
  ['no title', { title: undefined }, /title/],
  ['a blank summary', { summary: { stringValue: ' ' } }, /summary/],
  ['no body', { contentMarkdown: { stringValue: '' } }, /contentMarkdown/],
  ['a date kept as text', { publishedAt: { stringValue: 'April' } }, /publishedAt/],
  ['a slug with a space', { slug: { stringValue: 'my post' } }, /slug/],
  ['a slug with capitals', { slug: { stringValue: 'My-Post' } }, /slug/],
  ['a slug that climbs out of the blog', { slug: { stringValue: '../work' } }, /slug/],
  ['a tag that is not text', { tags: { arrayValue: { values: [{ integerValue: '1' }] } } }, /tags/],
  ['a cover that is not https', { coverImageUrl: { stringValue: 'javascript:alert(1)' } }, /coverImageUrl/],
]) {
  test(`a post with ${name} stops the build and is named`, () =>
    assert.rejects(read([document('good'), document('bad', fields)]), (error) =>
      stopsWith(reason)(error) && /bad/.test(error.message)));
}

test('a post may go without tags or a cover', async () => {
  const [post] = await read([document('plain', { tags: undefined, coverImageUrl: undefined })]);
  assert.deepEqual([post.tags, post.cover], [[], null]);
});

test('two posts at one address stop the build', () =>
  assert.rejects(
    read([document('one'), document('two', { slug: { stringValue: 'one' } })]),
    stopsWith(/one.*two|two.*one/),
  ));

const post = (id, slug = id) => ({ id, slug });
const live = (id, slug = id, formerSlugs = []) => ({ id, slug, formerSlugs });

test('new and unchanged posts are simply published', () => {
  const { posts, redirects } = reconcile([post('a'), post('b')], [live('a')]);
  assert.deepEqual(posts.map((p) => p.formerSlugs), [[], []]);
  assert.deepEqual(redirects, []);
});

test('a renamed post redirects from every address it ever had', () => {
  const { posts, redirects } = reconcile([post('a', 'third')], [live('a', 'second', ['first'])]);
  assert.deepEqual(posts[0].formerSlugs, ['first', 'second']);
  assert.deepEqual(redirects, [
    { from: 'first', to: 'third' },
    { from: 'second', to: 'third' },
  ]);
});

test('a post that takes its old name back does not redirect to itself', () => {
  const { posts, redirects } = reconcile([post('a', 'first')], [live('a', 'second', ['first'])]);
  assert.deepEqual(posts[0].formerSlugs, ['second']);
  assert.deepEqual(redirects, [{ from: 'second', to: 'first' }]);
});

test('a new post at an old address wins over the redirect', () => {
  const { redirects } = reconcile([post('a', 'new-name'), post('b', 'old-name')], [live('a', 'old-name')]);
  assert.deepEqual(redirects, []);
});

test('a post that went missing stops the build until it is named', () => {
  assert.throws(() => reconcile([post('a')], [live('a'), live('b', 'gone')]), stopsWith(/gone/));
  assert.doesNotThrow(() => reconcile([post('a')], [live('a'), live('b', 'gone')], ['gone']));
});

test('naming one missing post does not let another go', () =>
  assert.throws(
    () => reconcile([post('a')], [live('a'), live('b', 'gone'), live('c', 'also-gone')], ['gone']),
    stopsWith(/also-gone/),
  ));

test('only what readers see counts as a change', async () => {
  const before = await read([document('a')]);
  const touched = document('a');
  touched.document.updateTime = '2026-12-01T00:00:00Z';
  assert.equal(publicationHash(await read([touched])), publicationHash(before));
  const edited = await read([document('a', { title: { stringValue: 'Another title' } })]);
  assert.notEqual(publicationHash(edited), publicationHash(before));
});
