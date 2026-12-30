import assert from 'node:assert/strict';
import { test } from 'node:test';

import { pictureAddresses, renderArticle } from '../src/features/blog/markdown.ts';

const render = (markdown, { title = 'The title', prepare = async (src) => ({ src }) } = {}) =>
  renderArticle(markdown, title, prepare);
const outline = async (markdown) =>
  [...(await render(markdown)).html.matchAll(/<h(\d)/g)].map(([, level]) => Number(level));
const idsIn = (html) => [...html.matchAll(/ id="(.*?)"/g)].map(([, id]) => id);

test('the title goes, wherever it is, with the line under it', async () => {
  assert.equal((await render('# The title\n\n---\n\nWords')).html, '<p>Words</p>\n');
  const opened = await render('An opening line.\n\n# The **title**\n\nWords');
  assert.equal(opened.html, '<p>An opening line.</p>\n<p>Words</p>\n');
  assert.deepEqual(opened.headings, []);
});

test('a title that differs only in punctuation is still the title', async () => {
  const { html } = await render('# Tom &amp; Jerry — Without the Drama\n\nWords', { title: 'Tom & Jerry, without the drama' });
  assert.equal(html, '<p>Words</p>\n');
});

test('another first heading stays', async () => {
  const { headings } = await render('# Introduction\n\nWords');
  assert.deepEqual(headings, [{ id: 'introduction', text: 'Introduction', level: 2 }]);
});

test('a line under anything but the title stays', async () => {
  assert.match((await render('# Introduction\n\n---\n\nWords')).html, /<hr>/);
});

test('headings step down one level at a time', async () => {
  assert.deepEqual(await outline('## a\n#### b\n#### c\n### d\n## e'), [2, 3, 3, 3, 2]);
  assert.deepEqual(await outline('#### a\n## b\n### c'), [2, 2, 3]);
  assert.deepEqual(await outline('# a\n## b\n### c\n#### d\n##### e\n###### f'), [2, 3, 4, 5, 6, 6]);
});

test('no heading takes an id that is taken', async () => {
  const { html } = await render('## Comments\n## Content\n## Setup\n## Setup\n## Setup 1\n## Newsletter email\n## 世界\n## !');
  const ids = idsIn(html);
  assert.equal(new Set([...ids, 'content', 'comments', 'comments-title', 'newsletter-email']).size, ids.length + 4);
  assert.equal(ids[2], 'setup');
});

test('an address copied from HTML opens the page it names', async () => {
  for (const written of ['[x](https://e.com/?a=1&amp;b=2)', '[x](https://e.com/?a=1&b=2)']) {
    assert.match((await render(written)).html, /href="https:\/\/e\.com\/\?a=1&amp;b=2"/);
  }
});

test('a link that is only an address is shown without its scheme', async () => {
  const { html } = await render('See https://www.e.com/a-page?x=1&y=2 and [e.com](https://e.com).');
  assert.match(html, /<a href="https:\/\/www\.e\.com\/a-page\?x=1&amp;y=2">e\.com\/a-page\?x=1&amp;y=2<\/a>/);
  assert.match(html, />e\.com<\/a>/);
});

test('links that run code are dropped', async () => {
  for (const address of ['javascript:alert(1)', 'java&#115;cript:alert(1)', 'data:text/html,x']) {
    assert.doesNotMatch((await render(`[x](${address})`)).html, /href/);
  }
});

test('a picture has its size, or none when that is unknown', async () => {
  const prepare = async (src) => (src === 'known.png' ? { src: '/k.webp', width: 40, height: 100 } : { src });
  const { html } = await render('![K](known.png)\n\n![](https://e.com/a.png?a=1&amp;b=2)', { prepare });
  assert.match(html, /<img src="\/k\.webp" alt="K" width="40" height="100" /);
  assert.match(html, /<img src="https:\/\/e\.com\/a\.png\?a=1&amp;b=2" alt="" loading/);
});

test('every picture of a post is found', () => {
  assert.deepEqual(pictureAddresses('![a](/a.png)\n\n- [![b](https://e.com/b.png?x&amp;y)](/b)\n\n`![c](c.png)`'), [
    '/a.png',
    'https://e.com/b.png?x&y',
  ]);
});
