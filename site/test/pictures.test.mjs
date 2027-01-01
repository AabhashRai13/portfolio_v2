import assert from 'node:assert/strict';
import { test } from 'node:test';

import sharp from 'sharp';

import { readPictures } from '../tools/pictures.mjs';
import { PublishingError } from '../tools/posts.mjs';

const draw = (width, height, colour = 'red') =>
  sharp({ create: { width, height, channels: 3, background: colour } }).png().toBuffer();
const tall = await draw(40, 100);
const post = { id: 'a-post', slug: 'a-post', cover: null, markdown: '' };

/** Answers each address with a picture, a status or an outage, and counts. */
const server = (answers) => {
  const asked = [];
  const download = async (address) => {
    asked.push(address);
    const answer = answers[address] ?? 404;
    if (answer === 'outage') throw new TypeError('fetch failed');
    return typeof answer === 'number' ? new Response('no', { status: answer }) : new Response(answer);
  };
  return { asked, download };
};
const read = (markdown, answers, cover = null) =>
  readPictures([{ ...post, markdown, cover }], { download: server(answers).download, pause: 0 });
const ours = (path) => `https://aabhashrai.com/blog-media/${path}`;

test('our own picture can be resized, and its address changes with it', async () => {
  const before = (await read('![a](/blog-media/a.png)', { [ours('a.png')]: tall })).pictures['/blog-media/a.png'];
  assert.deepEqual([before.width, before.height], [40, 100]);
  assert.match(before.src, /^https:\/\/aabhashrai\.com\/blog-media\/a\.png\?v=[0-9a-f]{12}$/);
  const after = (await read('![a](/blog-media/a.png)', { [ours('a.png')]: await draw(40, 100, 'blue') })).pictures['/blog-media/a.png'];
  assert.notEqual(after.src, before.src);
});

test('a photo taken sideways is measured as it is shown', async () => {
  const sideways = await sharp({ create: { width: 100, height: 40, channels: 3, background: 'red' } })
    .jpeg().withMetadata({ orientation: 6 }).toBuffer();
  const { pictures } = await read(`![a](${ours('a.jpg')})`, { [ours('a.jpg')]: sideways });
  assert.deepEqual([pictures[ours('a.jpg')].width, pictures[ours('a.jpg')].height], [40, 100]);
});

test("another site's picture stays there, at its own size", async () => {
  const { pictures, warnings } = await read('![a](https://e.com/a.png)', { 'https://e.com/a.png': tall });
  assert.deepEqual(pictures['https://e.com/a.png'], { src: 'https://e.com/a.png', width: 40, height: 100 });
  assert.deepEqual(warnings, []);
});

test('a picture that cannot be read is named, and stops nothing', async () => {
  for (const [address, answer] of [
    ['https://e.com/a.png', 404],
    ['https://e.com/a.png', 503],
    ['https://e.com/a.png', 'outage'],
    ['https://e.com/a.png', Buffer.from('<html>')],
    [ours('a.png'), 404],
    [ours('a.png'), Buffer.from('<html>')],
  ]) {
    const { pictures, warnings } = await read(`![a](${address})`, { [address]: answer });
    assert.deepEqual(pictures[address], { src: address });
    assert.match(warnings.join(), /a-post.*a\.png/);
  }
});

test('an address that is not one stops nothing', async () => {
  const { pictures, warnings } = await read('![a](http://[)', {});
  assert.deepEqual(pictures['http://['], { src: 'http://[' });
  assert.equal(warnings.length, 1);
});

test('our own site being down stops the build', () =>
  assert.rejects(read(`![a](${ours('a.png')})`, { [ours('a.png')]: 'outage' }), PublishingError));

test('our own picture comes along as a file, so the build asks nobody for it', async () => {
  const { pictures, files } = await read(`![a](${ours('a.png')}) ![b](https://e.com/b.png)`, {
    [ours('a.png')]: tall,
    'https://e.com/b.png': tall,
  });
  const { src, file } = pictures[ours('a.png')];
  assert.equal(file, `a-${new URL(src).searchParams.get('v')}.png`);
  assert.deepEqual(files, { [file]: tall });
});

test('our own site gets more time to come back than another', async () => {
  const answerAfter = (outages) => {
    let asked = 0;
    return async () => {
      if (asked++ < outages) throw new TypeError('fetch failed');
      return new Response(tall);
    };
  };
  const look = (address, outages) =>
    readPictures([{ ...post, markdown: `![a](${address})` }], { download: answerAfter(outages), pause: 0 });
  assert.deepEqual((await look(ours('a.png'), 5)).warnings, []);
  assert.equal((await look('https://e.com/a.png', 5)).warnings.length, 1);
});

test('a drawing is shown as it is', async () => {
  const svg = Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="40" height="100"/>');
  const { pictures } = await read(`![a](${ours('a.svg')})`, { [ours('a.svg')]: svg });
  assert.deepEqual([pictures[ours('a.svg')].width, pictures[ours('a.svg')].file], [40, undefined]);
});

test('covers count, and each picture is read once', async () => {
  const { asked, download } = server({ [ours('a.png')]: tall });
  await readPictures([{ ...post, cover: ours('a.png'), markdown: `![a](${ours('a.png')})` }, post], { download, pause: 0 });
  assert.deepEqual(asked, [ours('a.png')]);
});
