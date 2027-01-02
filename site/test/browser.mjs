// Looks at a finished build in Chrome, as if it were the live site:
//
//   npm run build && npm run test:browser
//
// Nothing can leave this computer. Firebase and Google are stand-ins.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import sharp from 'sharp';

import { builtFile } from './built_site.mjs';
import { openChrome } from './chrome.mjs';
import { contrast } from './contrast.mjs';
import { handsOn } from './hands.mjs';

const { posts } = JSON.parse(fs.readFileSync(new URL('../snapshot.json', import.meta.url), 'utf8'));
const live = 'https://aabhashrai.com';
/** What Safari's bars leave of an iPhone 14. */
const iPhone = { width: 390, height: 664, mobile: true };
const address = `${live}/blog/${posts[0].slug}`;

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
  const file = builtFile(pathname);
  if (services.lost && file.body.includes(services.lost)) return undefined;
  if (services.late && file.body.includes(services.late)) await aMoment();
  return services.edit && file.type.startsWith('text/') ? { ...file, body: services.edit(file.body.toString()) } : file;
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
const wait = (milliseconds) => new Promise((resume) => setTimeout(resume, milliseconds));
const aMoment = () => wait(700);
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

test('the posts stand in the order the menu names, also after going back', async (t) => {
  const page = await open(t, `${live}/blog`);
  const stories = `[...document.querySelectorAll('.stories h3 a')].map(({ pathname }) => pathname).join()`;
  const chooseOrder = (value) =>
    page.run(`(() => { const order = document.querySelector('select'); order.value = '${value}'; order.dispatchEvent(new Event('change')); })()`);
  const recentFirst = await page.run(stories);
  const oldestFirst = recentFirst.split(',').reverse().join();
  await chooseOrder('oldest');
  assert.equal(await page.run(stories), oldestFirst);

  await page.open(`${live}/about`);
  await page.run('history.back()');
  await page.until(`performance.getEntriesByType('navigation')[0].type === 'back_forward' && document.querySelector('select').value === 'oldest'`);
  await page.until(`${stories} === '${oldestFirst}'`);
  await chooseOrder('recent');
  assert.equal(await page.run(stories), recentFirst);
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

test('a sign-up that failed without App Check can be tried again', async (t) => {
  services.lost = 'exchangeRecaptchaEnterpriseToken';
  const page = await open(t, address);
  await fill(page, '[data-newsletter]', { email: 'reader@example.com' });
  const answer = await said(page, '[data-newsletter]');
  if (/on the list/.test(answer)) return t.skip('this build has no App Check key');
  assert.match(answer, /reload it and try again/);
  delete services.lost;
  await fill(page, '[data-newsletter]', { email: 'reader@example.com' });
  assert.match(await said(page, '[data-newsletter]'), /on the list/);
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
const choose = (page, topic) => page.run(`document.querySelector('.topic input[value="${topic}"]').click()`);

test('a contact message is sent with its topic, and the visitor told when to expect a reply', async (t) => {
  services['api.emailjs.com'] = () => ({ status: 200, type: 'text/plain', body: 'OK' });
  const page = await open(t, `${live}/contact`);
  await choose(page, 'New app');
  await fill(page, '.contact form', note);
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

test('an address that nobody can reply to is not accepted', async (t) => {
  services['api.emailjs.com'] = () => ({ status: 200, type: 'text/plain', body: 'OK' });
  const page = await open(t, `${live}/contact`);
  for (const email of ['ada@gmail', 'ada@gmail.c', 'ada@']) {
    await fill(page, '.contact form', { ...note, email });
    assert.equal(await page.run(`document.querySelector('.contact form :invalid')?.name`), 'email', email);
  }
  assert.match(await page.run(`document.querySelector('.contact [name=email]').title`), /dot after the @/);
  assert.equal(sentTo('api.emailjs.com').length, 0);
  await fill(page, '.contact form', { ...note, email: "ada.o'neil+app@mail.example.co.uk" });
  assert.match(await said(page, '.contact form'), /^Got it/);
});

test('a name can be one character long, but not a space', async (t) => {
  services['api.emailjs.com'] = () => ({ status: 200, type: 'text/plain', body: 'OK' });
  const page = await open(t, `${live}/contact`);
  await fill(page, '.contact form', { ...note, name: ' ' });
  assert.equal(await page.run(`document.querySelector('.contact form :invalid')?.name`), 'name');
  assert.equal(sentTo('api.emailjs.com').length, 0);
  await fill(page, '.contact form', { ...note, name: '李' });
  assert.match(await said(page, '.contact form'), /^Got it/);
});

test('one topic can be chosen at a time, and taken back', async (t) => {
  const page = await open(t, `${live}/contact`);
  const { press } = handsOn(page);
  const chosen = () => page.run(`[...document.querySelectorAll('.topic :checked')].map(({ value }) => value).join()`);
  await choose(page, 'Hiring');
  assert.equal(await chosen(), 'Hiring');
  await choose(page, 'New app');
  assert.equal(await chosen(), 'New app');
  await choose(page, 'New app');
  assert.equal(await chosen(), '');
  await page.run(`document.querySelector('.topic input').focus()`);
  await press(' ');
  assert.equal(await chosen(), 'New app');
  await press(' ');
  assert.equal(await chosen(), '');
});

for (const [route, form, values] of [
  ['/contact', '.contact form', note],
  ['/newsletter', '[data-newsletter]', { email: 'ada@example.com' }],
  [address.slice(live.length), '[data-comment-form]', { name: 'Reader', message: 'Hello there' }],
]) {
  test(`whoever sends the form on ${route} from the keyboard lands on the answer`, async (t) => {
    services['api.emailjs.com'] = () => ({ status: 200, type: 'text/plain', body: 'OK' });
    const page = await open(t, `${live}${route}`);
    await page.until(`!document.querySelector('${form}').hidden`);
    await page.run(`(() => {
      const form = document.querySelector('${form}');
      for (const [name, value] of Object.entries(${JSON.stringify(values)})) form.elements[name].value = value;
      form.querySelector('button').focus();
    })()`);
    await handsOn(page).press('Enter');
    await said(page, form);
    assert.ok(await page.until(`document.activeElement.matches('${form} .feedback')`));
  });
}

test('the newsletter page signs a reader up', async (t) => {
  const page = await open(t, `${live}/newsletter`);
  await fill(page, '[data-newsletter]', { email: 'ada@example.com' });
  assert.match(await said(page, '[data-newsletter]'), /on the list/);
  assert.equal(sentTo('subscribeToNewsletter').length, 1);
});

for (const width of [1440, 390]) {
  test(`the video plays at the size of its picture at ${width} px, and is not a way out`, async (t) => {
    const page = await open(t, `${live}/about`, { width, height: 900 });
    const sizeOf = (selector) => page.run(`(({ width, height }) => [width, height].map(Math.round))(document.querySelector('${selector}').getBoundingClientRect())`);
    const picture = await sizeOf('.video img');
    await page.run(`document.querySelector('[data-video]').click()`);
    assert.match(await page.until(`document.querySelector('.video iframe')?.src`), /youtube-nocookie\.com\/embed\/jRT0dsBE3Tg/);
    assert.deepEqual(await sizeOf('.video iframe'), picture);
    assert.ok(picture[0] > width / 3 && Math.abs(picture[0] / picture[1] - 16 / 9) < 0.02);
    assert.ok(!(await page.run(`dataLayer.some(([, event]) => event === 'outbound_click')`)));
  });
}

test('what About shows further down arrives when it is scrolled to', async (t) => {
  const page = await open(t, `${live}/about`);
  const waiting = `document.querySelectorAll('.waiting').length`;
  assert.ok((await page.run(waiting)) > 1);
  await page.run(`document.querySelector('.fit').scrollIntoView({ behavior: 'instant', block: 'center' })`);
  await page.until(`getComputedStyle(document.querySelector('.fit li:last-child')).opacity === '1'`);
});

test('the clock on About names the country and keeps time', async (t) => {
  const page = await open(t, `${live}/about`);
  const clock = `document.querySelector('[data-clock]').textContent`;
  const first = await page.run(clock);
  assert.match(first, /^Australia · \d+:\d\d:\d\d\s[ap]m AE[SD]T$/);
  await page.until(`${clock} !== ${JSON.stringify(first)}`);
});

for (const width of [320, 340]) {
  test(`the clock on About stays on one line at ${width} px, also at the longest time`, async (t) => {
    const page = await open(t, `${live}/about`);
    await page.resize({ width, mobile: true });
    // What a scrollbar takes from a desktop window that is zoomed in to this width.
    await page.run(`document.body.style.marginRight = '4px'`);
    await page.until(`document.fonts.status === 'loaded' && document.querySelector('[data-clock]').textContent.includes('·')`);
    const [country, longestTime] = await page.run(`(() => {
      const clock = document.querySelector('[data-clock]');
      const heightWith = (words) => ((clock.textContent = words), clock.offsetHeight);
      const now = clock.textContent;
      return [heightWith(now.split(' · ')[0]), heightWith(now.replace(/\\d+:/, '12:'))];
    })()`);
    assert.equal(longestTime, country);
  });
}

test('a rolling link keeps its words for whoever listens to it', async (t) => {
  const page = await open(t, `${live}/about`);
  assert.equal(await page.run(`document.querySelector('.call').getAttribute('aria-label')`), "Tell me what you're building");
});

test('YouTube is asked for nothing until the video is played', async (t) => {
  const page = await open(t, `${live}/about`);
  assert.equal(requests.filter(({ url }) => url.includes('youtube')).length, 0);
  await page.run(`document.querySelector('[data-video]').click()`);
  await page.until(`document.querySelector('.video iframe')`);
  for (let waits = 0; waits < 20 && !requests.some(({ url }) => url.includes('youtube')); waits++) await wait(100);
  assert.ok(requests.some(({ url }) => url.includes('youtube')));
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
  // The page ends with the first screen, so there is nothing to scroll to.
  await page.run(`document.body.append(Object.assign(document.createElement('div'), { style: 'height: 200vh' })), scrollTo({ top: 3000, behavior: 'instant' })`);
  await page.until('!told.setting.isInView');
});

test('the phone stays out of sight until it takes the place of its drawing', async (t) => {
  services.flutter = flutterScript.replace('initialData.showDrawn();', '');
  const isPhoneShown = `document.querySelector('.box').checkVisibility({ visibilityProperty: true })`;
  const page = await open(t, `${live}/`);
  await page.until('told.page');
  assert.equal(await page.run(isPhoneShown), false);
  await page.run('told.page.showDrawn()');
  await page.until(`${isPhoneShown} && !${isDrawingShown}`);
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

test('the lines around the name stay whole on a narrow phone', async (t) => {
  const page = await open(t, `${live}/`, iPhone);
  const heightsAt = async (width) => {
    await page.resize({ width });
    return page.run(`['.meta', '.role'].map((line) => document.querySelector(line).offsetHeight)`);
  };
  await page.until('document.fonts.status === "loaded"');
  const whole = await heightsAt(480);
  for (const width of [390, 375, 360]) assert.deepEqual(await heightsAt(width), whole, `a line breaks at ${width} px`);
});

test('on the narrowest phones each fact around the name has a line of its own, and no dot is left over', async (t) => {
  const page = await open(t, `${live}/`, iPhone);
  await page.until('document.fonts.status === "loaded"');
  for (const width of [354, 320]) {
    await page.resize({ width });
    const { facts, rows } = await page.run(`(() => {
      const facts = [...document.querySelectorAll('.meta > *, .role > *')].filter((part) => part.checkVisibility());
      const words = document.createRange();
      const rows = facts.flatMap((fact) => (words.selectNodeContents(fact), [...words.getClientRects()].map(({ top }) => top)));
      return { facts: facts.map((fact) => fact.textContent), rows };
    })()`);
    assert.equal(facts.length, 4, `${width} px shows ${facts.join(' | ')}`);
    assert.ok(!facts.includes('·'));
    assert.ok(rows.length === 4 && new Set(rows).size === 4, `the lines start at ${rows.join(', ')} at ${width} px`);
  }
});

test('without Flutter the drawing stays, and its tiles are links', async (t) => {
  const page = await open(t, `${live}/`);
  assert.ok(requests.some(({ url }) => url.endsWith('/flutter_bootstrap.js')));
  assert.ok(await page.run(isDrawingShown));
  await page.run(`document.querySelector('.tiles a').click()`);
  await page.until(`location.pathname === '/work'`);
});

test('a phone that takes long to arrive is still shown', async (t) => {
  const longWaitsAreOver = `<script>{
    const wait = setTimeout;
    window.setTimeout = (run, delay, ...rest) => wait(run, delay > 5000 ? 0 : delay, ...rest);
  }</script>`;
  services.edit = (text) => text.replace('<head>', `<head>${longWaitsAreOver}`);
  services.flutter = flutterScript.replace('onEntrypointLoaded({', '(await new Promise((resume) => setTimeout(resume, 1500)), onEntrypointLoaded)({');
  const page = await open(t, `${live}/`);
  assert.ok(await page.run(isDrawingShown));
  await page.until(`!${isDrawingShown}`);
});

for (const [width, height] of [[1440, 900], [1366, 641], [1000, 625], [1093, 513]]) {
  test(`the first screen fits ${width} × ${height}, and its words can be read`, async (t) => {
    const page = await open(t, `${live}/`, { width, height });
    const { panel, hint } = await page.run(`({
      panel: document.querySelector('.glass').getBoundingClientRect().bottom,
      hint: document.querySelector('.hint').getBoundingClientRect().bottom,
    })`);
    assert.ok(Math.abs(height - 24 - panel) < 1 && hint <= panel - 10, `the panel ends at ${panel}, its last line at ${hint}`);
    const label = await page.run(`parseFloat(getComputedStyle(document.querySelector('.tiles .label')).fontSize)`);
    assert.ok(label >= 8.8, `the tiles have words of ${label} px`);
  });
}

test('the words on every tile without a photo behind them can be read, in both themes', async (t) => {
  const page = await open(t, `${live}/`, { width: 390, height: 844 });
  for (const theme of ['light', 'dark']) {
    await page.run(`document.documentElement.dataset.theme = '${theme}'`);
    const tiles = await page.run(`[...document.querySelectorAll('.tiles .tile:not([href="/about"])')].map((tile) => ({
      name: tile.querySelector('.label').textContent,
      behind: getComputedStyle(tile).backgroundColor,
      words: getComputedStyle(tile.querySelector('.label')).color,
    }))`);
    assert.deepEqual(tiles.map(({ name }) => name), ['Work', 'Writing', 'Contact']);
    for (const { name, words, behind } of tiles) {
      const found = contrast(...[words, behind].map((colour) => colour.match(/\d+/g).map(Number)));
      assert.ok(found >= 4.5, `${name} in ${theme} is ${found.toFixed(2)}:1`);
    }
  }
});

test('the shut Games folder is a small see-through square with nothing in it but its games', async (t) => {
  const page = await open(t, `${live}/`, iPhone);
  const { width, height, opacity, inside, games } = await page.run(`(() => {
    const pane = document.querySelector('.games .pane');
    return {
      width: pane.offsetWidth,
      height: pane.offsetHeight,
      opacity: Number(getComputedStyle(pane).backgroundColor.match(/\\/ ([.\\d]+)/)[1]),
      inside: [...pane.children].map((part) => part.localName),
      games: document.querySelectorAll('.games li').length,
    };
  })()`);
  assert.equal(width, height);
  assert.ok(width <= 64, `it is ${width} px wide`);
  assert.ok(opacity < 0.4, `its glass is ${opacity} opaque`);
  assert.deepEqual(inside, Array(games).fill('img'));
});

test('an iPhone shows the Games folder down to its name without scrolling', async (t) => {
  const page = await open(t, `${live}/`, iPhone);
  await page.until('document.fonts.status === "loaded"');
  const end = await page.run(`document.querySelector('.games .name').getBoundingClientRect().bottom`);
  assert.ok(end <= iPhone.height, `its name ends at ${end} px`);
});

const gamesFolder = `document.querySelector('.tiles details')`;
const bunk = '.tiles details a[href="/game/bunk"]';

async function openGames(t, size, theme = 'light') {
  const page = await open(t, `${live}/`, size);
  const hands = handsOn(page);
  await page.run(`document.documentElement.dataset.theme = '${theme}'`);
  await page.until(`document.querySelector('.phone').getAnimations().length === 0`);
  await hands.click(await hands.centreOf('.tiles summary'));
  await page.until(`${gamesFolder}.open && document.querySelector('${bunk}').checkVisibility() && document.querySelector('.tiles .folder').getAnimations().length === 0`);
  return { ...page, ...hands };
}

test('the Games folder opens over the tiles, and Escape or a tap beside its games closes it', async (t) => {
  const page = await openGames(t, { width: 390, height: 844 });
  await page.press('Escape');
  await page.until(`!${gamesFolder}.open`);
  await page.click(await page.centreOf('.tiles summary'));
  await page.until(`${gamesFolder}.open`);
  const overWork = await page.run(`(({ x, y }) => ({ x: x + 40, y: y + 40 }))(document.querySelector('.tiles').getBoundingClientRect())`);
  await page.click(overWork);
  await page.until(`!${gamesFolder}.open`);
  assert.equal(await page.run('location.pathname'), '/', 'the tap went through to the tile behind');
});

const isHandleNamed = (name) => `document.querySelector('.tiles summary').ariaLabel === '${name}'`;
const focused = `(document.activeElement.ariaLabel ?? document.activeElement.textContent).trim()`;

/** The least contrast between the words of an element and what shines through behind them. */
async function contrastOf(page, element) {
  const { words, ...clip } = await page.run(`(() => {
    const element = ${element};
    const text = document.createRange();
    text.selectNode([...element.childNodes].findLast((node) => node.nodeType === Node.TEXT_NODE && node.data.trim()));
    const { x, y, width, height } = text.getBoundingClientRect();
    const words = getComputedStyle(element).color;
    element.style.color = 'transparent';
    // On the tilted phone the box of a word reaches into what stands above it.
    return { words, x, y: y + 2, width, height: height - 4 };
  })()`);
  const { data } = await page.command('Page.captureScreenshot', { format: 'png', clip: { ...clip, scale: 1 } });
  const pixels = await sharp(Buffer.from(data, 'base64')).removeAlpha().raw().toBuffer();
  const colour = words.match(/\d+/g).map(Number);
  let least = Infinity;
  for (let at = 0; at < pixels.length; at += 3) least = Math.min(least, contrast(colour, [...pixels.subarray(at, at + 3)]));
  return least;
}

for (const [where, size] of [['on a phone', iPhone], ['in the drawn phone', { width: 1440, height: 900 }]]) {
  for (const theme of ['light', 'dark']) {
    test(`the words in the open Games folder can be read ${where}, in the ${theme} theme`, async (t) => {
      const page = await openGames(t, size, theme);
      // The glass is drawn a little later than the folder has grown.
      await aMoment();
      const title = await contrastOf(page, `document.querySelector('.folder p')`);
      const game = await contrastOf(page, `document.querySelector('${bunk}')`);
      assert.ok(title >= 3 && game >= 4.5, `the title is ${title.toFixed(2)}:1, Bunk ${game.toFixed(2)}:1`);
    });
  }
}

test('no key reaches the tiles behind the open Games folder, nor does a screen reader', async (t) => {
  const page = await openGames(t, { width: 390, height: 844 });
  const isBehind = `!!document.activeElement.closest('.tiles .home > a')`;
  await page.until(isHandleNamed('Close Games'));
  await page.run(`document.querySelector('.tiles summary').focus()`);
  await page.press('Tab');
  assert.equal(await page.run(focused), 'Bunk');
  await page.press('Tab');
  assert.equal(await page.run(isBehind), false);
  await page.run(`document.querySelector('.tiles summary').focus()`);
  await page.pressShiftTab();
  assert.equal(await page.run(isBehind), false, 'Shift+Tab went to a tile behind');
  assert.ok(await page.run(`!document.activeElement.matches('.tiles summary')`), 'Shift+Tab stayed where it was');

  await page.press('Escape');
  await page.until(isHandleNamed('Open Games'));
  await page.run(`document.querySelector('.tiles summary').focus()`);
  await page.pressShiftTab();
  assert.equal(await page.run(focused), 'Open Contact');
});

test('Escape on a game gives the shut folder the focus back, and one elsewhere leaves it alone', async (t) => {
  const page = await openGames(t, { width: 390, height: 844 });
  await page.run(`document.querySelector('${bunk}').focus()`);
  await page.press('Escape');
  await page.until(`!${gamesFolder}.open`);
  assert.ok(await page.run(`document.activeElement.matches('.tiles summary')`), 'the handle does not have the focus');
  await page.press('Enter');
  await page.until(`${gamesFolder}.open`);
  await page.run(`document.querySelector('.theme').focus()`);
  await page.press('Escape');
  await page.until(`!${gamesFolder}.open`);
  assert.ok(await page.run(`document.activeElement.matches('.theme')`));
});

test('a game in the folder leads to the game', async (t) => {
  const page = await openGames(t, { width: 390, height: 844 });
  await page.click(await page.centreOf(bunk));
  // The game is no page of this build, so only the request for it shows here.
  for (let tries = 0; tries < 100 && !requests.some(({ url }) => url === `${live}/game/bunk`); tries++) await wait(50);
  assert.ok(requests.some(({ url }) => url === `${live}/game/bunk`));
});

test('the screen of the drawn phone has room for the Games folder down to its name', async (t) => {
  const page = await open(t, `${live}/`);
  const { end, room } = await page.run(`(() => {
    const name = document.querySelector('.games .name');
    return { end: name.offsetTop + name.offsetHeight, room: document.querySelector('.tiles').offsetHeight };
  })()`);
  assert.ok(end > room - 20 && end <= room, `its name ends at ${end} of ${room} px`);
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
