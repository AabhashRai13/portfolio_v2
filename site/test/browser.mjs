// Looks at a finished build in Chrome, as if it were the live site:
//
//   npm run build && npm run test:browser
//
// Nothing can leave this computer. Firebase and Google are stand-ins.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { after, before, beforeEach, test } from 'node:test';

import { openChrome } from './chrome.mjs';

const root = new URL('../dist/', import.meta.url).pathname;
const { posts } = JSON.parse(fs.readFileSync(new URL('../snapshot.json', import.meta.url), 'utf8'));
const live = 'https://aabhashrai.com';
const address = `${live}/blog/${posts[0].slug}`;
const types = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.webp': 'image/webp', '.woff2': 'font/woff2' };

/** What the stand-ins do in the test at hand. */
let services;
let requests;
let chrome;

function answer(request) {
  requests.push(request);
  const { host, pathname } = new URL(request.url);
  if (host === 'aabhashrai.com') return servedFile(pathname);
  if (host === 'elsewhere.test') return servedPicture(pathname);
  const service = Object.keys(services).find((part) => request.url.includes(part));
  return service && services[service](request);
}

async function servedFile(pathname) {
  if (pathname === '/flutter_bootstrap.js' && services.flutter) return { type: 'text/javascript', body: services.flutter };
  const file = path.join(root, path.extname(pathname) ? pathname : `${pathname === '/' ? '/index' : pathname}.html`);
  if (!fs.existsSync(file)) return { status: 404, type: 'text/plain', body: '' };
  const type = types[path.extname(file)];
  const body = fs.readFileSync(file);
  if (services.late && body.includes(services.late)) await aMoment();
  return { type, body: services.edit && type.startsWith('text/') ? services.edit(body.toString()) : body };
}

/** The sizes that test/odd_posts.mjs gives them. */
function servedPicture(pathname) {
  const [width, height] = { '/tall.png': [300, 900], '/wide.png': [1600, 400] }[pathname] ?? [];
  if (!width) return { status: 404, type: 'text/plain', body: '' };
  return { type: 'image/svg+xml', body: `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}"/>` };
}

const json = (value, status = 200) => ({ status, body: JSON.stringify(value) });
const counted = (count) => () => json([{ result: { aggregateFields: { aggregate_0: { integerValue: String(count) } } } }]);
const refused = () => json({ error: { status: 'PERMISSION_DENIED', message: 'refused', code: 403 } }, 403);
const aMoment = () => new Promise((resume) => setTimeout(resume, 700));
const tokenScript = `{
  let passed;
  window.grecaptcha = { enterprise: {
    ready: (run) => run(),
    render: (_, { callback }) => ((passed = callback), 0),
    execute: async () => (passed(), 'proof'),
  } };
}`;
const sentTo = (part) => requests.filter(({ url, method }) => url.includes(part) && method === 'POST');

before(async () => {
  chrome = await openChrome(answer);
});
after(() => chrome.close());
beforeEach(() => {
  requests = [];
  services = {
    ':runAggregationQuery': counted(7),
    ':runQuery': () => json([{ readTime: '2026-12-29T00:00:00Z' }]),
    ':commit': () => json({ writeResults: [{}], commitTime: '2026-12-29T00:00:00Z' }),
    'recaptcha/enterprise.js': () => ({ type: 'text/javascript', body: tokenScript }),
    exchangeRecaptchaEnterpriseToken: () => json({ token: 'a.b.c', ttl: '3600s' }),
    subscribeToNewsletter: () => json({ result: { result: 'success' } }),
  };
});

/** Opens a page for one test and closes it afterwards. */
async function open(t, url, size) {
  const page = await chrome.openPage(size);
  t.after(page.close);
  await page.open(url);
  return page;
}
const fill = (page, form, values) =>
  page.run(`(() => {
    const form = document.querySelector('${form}');
    for (const [name, value] of Object.entries(${JSON.stringify(values)})) form.elements[name].value = value;
    form.requestSubmit();
  })()`);
const said = (page, form) => page.until(`document.querySelector('${form} .feedback').textContent`);

for (const width of [1440, 390]) {
  test(`no picture in a post is stretched at ${width} px, or moves the text as it loads`, async (t) => {
    const boxes = `Object.fromEntries([...document.querySelectorAll('.prose img')].map((image) => [image.src, image.getBoundingClientRect().height]))`;
    for (const { slug } of posts) {
      const page = await open(t, `${live}/blog/${slug}`, { width, height: 900 });
      const waiting = await page.run(`document.querySelectorAll('.prose img').forEach((image) => (image.loading = 'eager')), ${boxes}`);
      await page.until(`[...document.querySelectorAll('.prose img')].every((image) => image.complete)`);
      const shown = await page.run(`[...document.querySelectorAll('.prose img')].filter((image) => image.naturalWidth).map((image) => {
        const { width, height } = image.getBoundingClientRect();
        const fills = getComputedStyle(image).objectFit === 'fill';
        return { src: image.src, isSized: image.hasAttribute('width'), height, stretch: fills ? (width / height) / (image.naturalWidth / image.naturalHeight) : 1 };
      })`);
      for (const { src, isSized, height, stretch } of shown) {
        assert.ok(Math.abs(stretch - 1) < 0.02, `${src} in ${slug} is ${stretch.toFixed(2)} times too wide`);
        if (isSized) assert.ok(Math.abs(waiting[src] - height) < 1, `${src} in ${slug} grew from ${waiting[src]} to ${height}`);
      }
    }
  });
}

test('a browser without ::details-content keeps a menu to open', async (t) => {
  services.edit = (text) => text.replaceAll('::details-content', '::not-yet-known');
  const page = await open(t, `${live}/blog`);
  await page.run(`document.querySelector('.menu summary').click()`);
  assert.ok(await page.run(`document.querySelector('.menu summary').offsetHeight >= 44`));
  assert.ok(await page.run(`[...document.querySelectorAll('.menu nav a')].every((link) => link.offsetHeight >= 44)`));
});

test('on a wide screen the links need no opening', async (t) => {
  const page = await open(t, `${live}/blog`);
  assert.equal(await page.run(`document.querySelector('.menu summary').offsetHeight`), 0);
  assert.ok(await page.run(`document.querySelector('.menu nav a').checkVisibility()`));
});

test('the read count goes up by the look that was recorded', async (t) => {
  const page = await open(t, address);
  assert.equal(await page.until(`document.querySelector('[data-views]:not([hidden])')?.textContent`), '8 reads');
});

test('the read count is shown even when the look cannot be recorded', async (t) => {
  services[':commit'] = refused;
  const page = await open(t, address);
  assert.equal(await page.until(`document.querySelector('[data-views]:not([hidden])')?.textContent`), '7 reads');
});

test('an early sign-up waits until it can prove where it comes from', async (t) => {
  services.late = 'exchangeRecaptchaEnterpriseToken';
  const page = await open(t, address);
  await fill(page, '[data-newsletter]', { email: 'reader@example.com' });
  assert.match(await said(page, '[data-newsletter]'), /on the list/);
  await page.until(`!document.querySelector('[data-love]').hidden`);
  if (!requests.some(({ url }) => url.includes('recaptcha'))) return t.skip('this build has no App Check key');
  const [{ headers }] = sentTo('subscribeToNewsletter');
  assert.ok(Object.keys(headers).some((name) => /^x-firebase-appcheck$/i.test(name)), 'sent without a token');
});

test('a refused address is explained, and an outage is not blamed on it', async (t) => {
  const page = await open(t, address);
  services.subscribeToNewsletter = () =>
    json({ error: { status: 'INVALID_ARGUMENT', message: 'A valid email address is required.' } }, 400);
  await fill(page, '[data-newsletter]', { email: 'a@b' });
  assert.equal(await said(page, '[data-newsletter]'), 'A valid email address is required.');
  services.subscribeToNewsletter = () => json({ error: { status: 'UNAVAILABLE', message: 'x' } }, 503);
  await fill(page, '[data-newsletter]', { email: 'reader@example.com' });
  assert.match(await page.until(`document.querySelector('[data-newsletter] .feedback').textContent.match(/unreachable.*/)?.[0]`), /try again later/);
});

test('spaces do not count towards a comment', async (t) => {
  const page = await open(t, address);
  const form = '[data-comment-form]';
  await page.until(`!document.querySelector('${form}').hidden`);
  await page.until(`!document.querySelector('[data-views]').hidden`);
  const sentBefore = sentTo(':commit').length;
  for (const values of [{ name: 'a  ', message: 'Hello there' }, { name: 'Reader', message: '    ' }]) {
    await fill(page, form, values);
    assert.ok(await page.run(`!document.querySelector('${form}').checkValidity()`));
    assert.match(await page.run(`document.querySelector('${form} :invalid').validationMessage`), /at least [34] characters/);
    await page.run(`document.querySelectorAll('${form} :invalid').forEach((field) => field.dispatchEvent(new Event('input', { bubbles: true })))`);
  }
  assert.equal(sentTo(':commit').length, sentBefore);

  await fill(page, form, { name: ' Reader ', message: ' Hello there ' });
  assert.match(await said(page, form), /submitted for review/);
  const { fields } = JSON.parse(sentTo(':commit').at(-1).body).writes[0].update;
  assert.deepEqual([fields.authorName.stringValue, fields.message.stringValue], ['Reader', 'Hello there']);
});

const note = { name: 'Ada', email: 'ada@example.com', message: 'An app for my shop' };

test('a contact message is sent with its topic, and the visitor told when to expect a reply', async (t) => {
  services['api.emailjs.com'] = () => ({ status: 200, type: 'text/plain', body: 'OK' });
  const page = await open(t, `${live}/contact`);
  await fill(page, '.contact form', { ...note, topic: 'New app' });
  assert.equal(await said(page, '.contact form'), "Got it. I'll reply to ada@example.com within one business day.");
  const [sent] = sentTo('api.emailjs.com').map(({ postData }) => JSON.parse(postData));
  assert.deepEqual(sent.template_params, { ...note, message: 'Topic: New app\n\nAn app for my shop' });
  assert.ok(!('accessToken' in sent), 'only the public key belongs in a page');
});

test('a contact message that does not go through leaves an address to write to, and the words', async (t) => {
  services['api.emailjs.com'] = () => ({ status: 503, type: 'text/plain', body: 'no' });
  const page = await open(t, `${live}/contact`);
  await fill(page, '.contact form', note);
  assert.match(await said(page, '.contact form'), /write to .+@.+ instead/);
  assert.equal(await page.run(`document.querySelector('.contact form').elements.message.value`), note.message);
});

test('the newsletter page signs a reader up', async (t) => {
  const page = await open(t, `${live}/newsletter`);
  await fill(page, '[data-newsletter]', { email: 'ada@example.com' });
  assert.match(await said(page, '[data-newsletter]'), /on the list/);
  assert.equal(sentTo('subscribeToNewsletter').length, 1);
});

test('the carousel turns by arrow, pill, key and side poster, and opens the middle one', async (t) => {
  const page = await open(t, `${live}/work`);
  const middle = () => page.run(`document.querySelector('[data-place=middle] strong').textContent`);
  const click = (selector) => page.run(`document.querySelector('${selector}').click()`);
  assert.equal(await middle(), 'Babe, Get This');
  await click('.next');
  assert.equal(await middle(), 'Sadaqa');
  await click('.pills button:nth-child(3)');
  assert.equal(await middle(), 'Public IDPoor');
  await page.run(`document.querySelector('.stage').dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true }))`);
  assert.equal(await middle(), 'Babe, Get This');
  await click('[data-place=left] a');
  assert.equal(await middle(), 'Public IDPoor');
  await click('[data-place=middle] a');
  assert.ok(await page.until(`location.pathname === '/work/idpoor'`));
});

test('YouTube is asked for nothing until the video is played', async (t) => {
  const page = await open(t, `${live}/about`);
  assert.equal(requests.filter(({ url }) => url.includes('youtube')).length, 0);
  await page.run(`document.querySelector('.video').click()`);
  assert.match(await page.until(`document.querySelector('.video iframe')?.src`), /youtube-nocookie\.com\/embed\/jRT0dsBE3Tg/);
});

/** Flutter's loader, and a phone that only notes what it is told. */
const flutterScript = `
  window.told = {};
  window._flutter = { loader: { load: async ({ onEntrypointLoaded }) => onEntrypointLoaded({
    initializeEngine: async () => ({ runApp: async () => ({
      addView: ({ hostElement, initialData }) => {
        told.box = hostElement.className;
        told.page = initialData;
        initialData.listen((setting) => (told.setting = setting));
        initialData.showDrawn();
        return 7;
      },
      removeView: (view) => (told.removed = view),
    }) }),
  }) } };`;
const isDrawingShown = `document.querySelector('.phone').checkVisibility({ visibilityProperty: true })`;

test('the phone takes the place of its drawing, and hears of the theme and of scrolling', async (t) => {
  services.flutter = flutterScript;
  const page = await open(t, `${live}/`);
  await page.until(`!${isDrawingShown}`);
  const { left, top, scale, isDark } = await page.run('told.setting');
  const drawn = await page.run(`(({ x, y, width }) => ({ x, y, width }))(document.querySelector('.phone').getBoundingClientRect())`);
  assert.equal(await page.run('told.box'), 'box');
  assert.ok(Math.abs(left - drawn.x) <= 1 && Math.abs(top - drawn.y) <= 1 && Math.abs(scale * 300 - drawn.width) <= 1);
  await page.run(`document.querySelector('.theme').click()`);
  await page.until(`told.setting.isDark === ${!isDark}`);
  await page.run(`scrollTo({ top: 3000, behavior: 'instant' })`);
  await page.until('!told.setting.isInView');
});

test('a narrow window has no phone, and a wide one gets it back', async (t) => {
  services.flutter = flutterScript;
  const page = await open(t, `${live}/`, { width: 390, height: 844 });
  assert.ok(await page.run(isDrawingShown));
  assert.equal(requests.filter(({ url }) => url.includes('flutter')).length, 0);
  await page.resize({ width: 1200 });
  await page.until(`!${isDrawingShown}`);
  await page.resize({ width: 390 });
  await page.until(`told.removed === 7 && ${isDrawingShown}`);
});

for (const width of [360, 390, 768]) {
  test(`everything on the first screen fits a window of ${width} px`, async (t) => {
    const page = await open(t, `${live}/`, { width, height: 844 });
    await page.until('document.fonts.status === "loaded"');
    const right = await page.run(`Math.max(...[...document.querySelectorAll('.glass, .glass :is(h1, p, a, button)')].map((part) => { const range = document.createRange(); range.selectNodeContents(part); return Math.max(part.getBoundingClientRect().right, range.getBoundingClientRect().right); }))`);
    assert.ok(right <= width, `something reaches ${right}`);
  });
}

test('without Flutter the drawing stays, and its tiles are links', async (t) => {
  const page = await open(t, `${live}/`);
  assert.ok(requests.some(({ url }) => url.endsWith('/flutter_bootstrap.js')));
  assert.ok(await page.run(isDrawingShown));
  await page.run(`document.querySelector('.tiles a').click()`);
  await page.until(`location.pathname === '/work'`);
});

test('whoever is on a tile of the drawing keeps it until they leave', async (t) => {
  services.flutter = flutterScript.replace('initialData.showDrawn()', "(document.querySelector('.tiles a').focus(), initialData.showDrawn())");
  const page = await open(t, `${live}/`);
  await page.until(`told.setting && document.querySelector('.phone').getAnimations().length === 0`);
  assert.ok(await page.run(isDrawingShown));
  await page.run(`document.activeElement.blur()`);
  await page.until(`!${isDrawingShown}`);
});

test('a message from the phone goes out once, and a refusal reaches the phone', async (t) => {
  services.flutter = flutterScript;
  services['api.emailjs.com'] = () => ({ type: 'text/plain', body: 'OK' });
  const page = await open(t, `${live}/`);
  await page.until('told.page');
  const send = `told.page.send('Ada', 'ada@example.com', 'Hello').then(() => 'sent', () => 'refused')`;
  assert.equal(await page.run(send), 'sent');
  assert.deepEqual(JSON.parse(sentTo('api.emailjs.com')[0].postData).template_params, { name: 'Ada', email: 'ada@example.com', message: 'Hello' });
  assert.equal(await page.run(`dataLayer.filter(([, name]) => name === 'contact_submitted').length`), 1);
  services['api.emailjs.com'] = () => ({ status: 503, type: 'text/plain', body: 'no' });
  assert.equal(await page.run(send), 'refused');
});
