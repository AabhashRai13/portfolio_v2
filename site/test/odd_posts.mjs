// Takes a snapshot of posts that are written oddly but must still be published:
//
//   npm run test:odd-posts
//
// Nothing a writer does in these may fail the build or the page checks.
import fs from 'node:fs';

import sharp from 'sharp';

import { readPictures, savePictures } from '../tools/pictures.mjs';
import { publicationHash, readPublishedPosts, reconcile } from '../tools/posts.mjs';
import { document, firestore } from './stand_ins.mjs';

const text = (stringValue) => ({ stringValue });
const post = (id, title, markdown, fields = {}) =>
  document(id, { title: text(title), contentMarkdown: text(markdown), coverImageUrl: undefined, ...fields });

const odd = [
  post('poem', 'O', 'the rain\ncame *in*,\n\nsmall &\nslow', { summary: text('Rain.') }),
  post('same-summary', 'O', '1. ~~x~~\n2. `y`', { summary: text('Rain.') }),
  post('verse-with-ids', 'Verse', '## Comments\n\nOne.\n\n## Content\n\nTwo.\n\n## Newsletter email\n\n## Setup\n## Setup\n## Setup 1'),
  post('levels', 'Levels', '#### Deep\n\nWords.\n\n## Up\n\n#### Down two\n\n#### Beside it\n\n###### Down again\n\n> ## Quoted'),
  post('late-title', 'The & title', 'A line first.\n\n# The &amp; title\n\n---\n\nWords.\n\n# Another part\n\nMore.'),
  post(
    'links',
    'Links',
    [
      '[Full size](/blog-media/x.png), [gone](/no-such-page), [site](//e.com/a), https://www.e.com/a?b=1&c=2,',
      '[copied](https://e.com/?a=1&amp;b=2), [nothing](), <a@e.com>, [run](javascript:alert(1)).',
      '',
      '| a | b |\n|---|--:|\n| `c` | <b>d</b> |',
    ].join('\n'),
    { summary: text('Two lines\nof summary, with "quotes" & <b>tags</b>.') },
  ),
  post(
    'code',
    'navigator.serviceWorker.register() explained',
    '```js\nnavigator.serviceWorker.register(\'/sw.js\');\nText("&nbsp;" && a&b; &amp;lt;);\n```\n\nIn words: &nbsp; a&b; R&D &foo; `&copy;`\n\n    <h1>indented</h1>\n\n<script>alert(1)</script>\n\n```html\n<img src="/not/here.png">\n<a href="/not/here">x</a>\n```',
    { summary: text('<script>serviceWorker.register</script>') },
  ),
  post(
    'pictures',
    'Pictures',
    [
      '![Ours, tall](/blog-media/flutter-architecture-flow.png)',
      '![Ours, gone](https://aabhashrai.com/blog-media/no-such-picture.png)',
      '![Tall, elsewhere](https://elsewhere.test/tall.png)',
      '![Wide, elsewhere](https://elsewhere.test/wide.png)',
      '![Gone, elsewhere](https://elsewhere.test/gone.png)',
      '![Not an address](http://[)',
      '![](https://elsewhere.test/tall.png?a=1&amp;b=2)',
    ].join('\n\n'),
    { coverImageUrl: text('https://elsewhere.test/wide.png') },
  ),
  post('cover-gone', 'Cover gone', 'Words.', { coverImageUrl: text('/blog-media/no-such-cover.png'), tags: undefined }),
  post('only-a-picture', '🎉', '![x](https://elsewhere.test/tall.png)'),
  // The Flutter service page recommends this one, and another that is not here.
  post('flutter-recommended-architecture', 'Recommended', 'Words.'),
  post('from-a-city', 'Hello Sydney', 'Words.', { summary: text('Written in Sydney.') }),
  post('other-letters', '世界', '## 世界\n\nनमस्ते संसार\n\n## 世界'),
];

const draw = (width, height) =>
  sharp({ create: { width, height, channels: 3, background: '#bfa181' } }).png().toBuffer();
const elsewhere = { '/tall.png': await draw(300, 900), '/wide.png': await draw(1600, 400) };

/** Our own pictures are the real ones. */
async function download(address, options) {
  const { host, pathname } = new URL(address);
  if (host !== 'elsewhere.test') return fetch(address, options);
  return elsewhere[pathname] ? new Response(elsewhere[pathname]) : new Response('', { status: 404 });
}

const { posts, redirects } = reconcile(await readPublishedPosts(firestore(odd).ask), []);
const { pictures, files, warnings } = await readPictures(posts, { download });
savePictures(files);
fs.writeFileSync('snapshot.json', JSON.stringify({ hash: publicationHash(posts, pictures), posts, redirects, pictures }, null, 2));
console.log(`${posts.length} odd posts.\n${warnings.join('\n')}`);
