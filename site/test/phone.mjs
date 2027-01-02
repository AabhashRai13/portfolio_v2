// Uses the home page of an assembled release in Chrome, with the real Flutter
// phone in it. The stand-in of test/browser.mjs takes no pointer and no key:
//
//   npm run test:phone
//
// Nothing can leave this computer, so CanvasKit comes from the phone's build.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, beforeEach, test } from 'node:test';

import { openChrome } from './chrome.mjs';
import { handsOn } from './hands.mjs';

const folder = (name) => new URL(`../../build/${name}/`, import.meta.url).pathname;
const release = process.env.RELEASE ?? folder('release');
const canvasKit = path.join(folder('phone'), 'canvaskit');
const live = 'https://aabhashrai.com';
const types = {
  '.html': 'text/html',
  '.css': 'text/css',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.webp': 'image/webp',
  '.woff2': 'font/woff2',
};

function answer({ url }) {
  const { host, pathname } = new URL(url);
  if (host === 'www.gstatic.com') return fileAt(path.join(canvasKit, pathname.replace(/^\/flutter-canvaskit\/\w+/, '')));
  if (host !== 'aabhashrai.com') return undefined;
  if (pathname === '/') return fileAt(path.join(release, 'index.html'));
  if (/^\/game(\/bunk)?$/.test(pathname)) return fileAt(path.join(release, 'pages/game.html'));
  return fileAt(path.join(release, path.extname(pathname) ? pathname : `pages${pathname}.html`));
}

function fileAt(file) {
  if (!fs.existsSync(file)) return { status: 404, type: 'text/plain', body: '' };
  return { type: types[path.extname(file)] ?? 'application/octet-stream', body: fs.readFileSync(file) };
}

let chrome;
beforeEach(async () => {
  chrome = await openChrome(answer);
});
afterEach(() => chrome.close());

/** The home page once the real phone stands in it, with what a visitor can do there. */
async function openHome({ width = 1440, height = 900, touch = false, reducedMotion = false } = {}) {
  const page = await chrome.openPage({ width, height });
  if (touch) await page.command('Emulation.setTouchEmulationEnabled', { enabled: true });
  if (reducedMotion) await page.command('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: 'reduce' }] });
  await page.open(`${live}/`);
  // The page ends with the first screen. This gives a wheel or a key something to move.
  await page.run(`document.body.append(Object.assign(document.createElement('div'), { style: 'height: 200vh' }))`);
  await page.until(`!document.querySelector('.phone').checkVisibility({ visibilityProperty: true })`);
  await page.until(`document.querySelector('${tile('/work')}')`);
  const hands = handsOn(page);
  /** A key scrolls smoothly, and the next step must not begin on the way. */
  const stopScrolling = () =>
    page.until(`new Promise((resume) => { const from = scrollY; setTimeout(() => resume(scrollY === from), 150); })`);
  return {
    ...page,
    ...hands,
    toTop: async () => {
      await stopScrolling();
      await page.run(`scrollTo({ top: 0, behavior: 'instant' })`);
    },
    hasScrolled: () => page.until('scrollY > 20'),
    /** Lets a wrong move show itself. */
    settle: () => new Promise((resume) => setTimeout(resume, 700)),
  };
}
const tile = (route) => `.box [flt-tappable][href$="${route}"]`;
const phone = '.box flt-semantics[style*="pointer-events: all"]';
const beside = { x: 150, y: 600 };
const centreOfButton = (page, name) =>
  page.run(`(({ x, y, width, height }) => ({ x: x + width / 2, y: y + height / 2 }))([...document.querySelectorAll('.box [flt-tappable][role=button]')].find((button) => button.textContent === 'Open ${name}').getBoundingClientRect())`);

for (const [device, width, height] of [
  ['an iPad Air on its side', 1180, 820],
  ['a large iPad Pro upright', 1024, 1366],
]) {
  test(`a finger scrolls the page beside the phone on ${device}`, async () => {
    const page = await openHome({ width, height, touch: true });
    for (const start of [beside, { x: width - 60, y: 500 }, await page.centreOf('h1')]) {
      await page.swipe(start, 0, -400);
      await page.hasScrolled();
      await page.toTop();
    }
  });
}

test('a click beside the phone leaves the keys to the page', async () => {
  const page = await openHome();
  for (const spot of [beside, await page.centreOf('h1')]) {
    for (const key of ['PageDown', 'ArrowDown', ' ']) {
      await page.click(spot);
      assert.equal(await page.run('document.activeElement === document.body'), true);
      await page.press(key);
      await page.hasScrolled();
      await page.toTop();
    }
  }
  assert.equal(await page.run('location.pathname'), '/');
});

test('the words behind the phone can be selected', async () => {
  const page = await openHome();
  const from = await page.centreOf('.tagline .word:nth-child(2)');
  const to = await page.centreOf('.tagline .word:last-child');
  await page.drag(from, to.x - from.x);
  assert.match(await page.until('getSelection().toString()'), /FOUNDERS/i);
});

test('the keys scroll the page from a tile too, and Enter opens it', async () => {
  const page = await openHome();
  await page.run(`document.querySelector('${tile('/work')}').focus()`);
  for (const key of ['PageDown', 'ArrowDown', ' ']) {
    await page.press(key);
    await page.hasScrolled();
    await page.toTop();
  }
  await page.settle();
  assert.equal(await page.run('location.pathname'), '/');
  await page.press('Enter');
  await page.until(`location.pathname === '/work'`);
});

test('a phone held by a tile follows the pointer out of its outline, and springs back', async () => {
  const page = await openHome();
  const start = await page.centreOf(phone);
  const hand = await page.centreOf(tile('/blog'));
  await page.pull(hand, -420, 60);
  await page.settle();
  const pulled = await page.centreOf(phone);
  assert.ok(Math.abs(pulled.x - start.x + 420) < 40, `it moved ${pulled.x - start.x} px`);
  await page.letGo({ x: hand.x - 420, y: hand.y + 60 });
  await page.settle();
  await page.settle();
  const home = await page.centreOf(phone);
  assert.ok(Math.abs(home.x - start.x) < 10, `it stopped ${home.x - start.x} px from its place`);
  assert.equal(await page.run('document.activeElement === document.body'), true, 'a tile has the focus');
  await page.press(' ');
  await page.hasScrolled();
  assert.equal(await page.run('location.pathname'), '/');
});

test('a finger picks the phone up instead of scrolling the page, and the phone springs back', async () => {
  const page = await openHome({ width: 1180, height: 712, touch: true });
  const start = await page.centreOf(phone);
  await page.pullByFinger(await page.centreOf(tile('/blog')), 0, -200);
  await page.settle();
  const pulled = await page.centreOf(phone);
  assert.equal(await page.run('scrollY'), 0, 'the page scrolled');
  assert.ok(start.y - pulled.y > 100, `it moved ${start.y - pulled.y} px`);
  await page.liftFinger();
  await page.settle();
  await page.settle();
  const home = await page.centreOf(phone);
  assert.ok(Math.abs(home.y - start.y) < 10, `it stopped ${home.y - start.y} px from its place`);
  assert.equal(await page.run('location.pathname'), '/');
});

test('a click without a mouse, as a screen reader makes, still counts after a pull', async () => {
  const page = await openHome();
  await page.drag(await page.centreOf(tile('/blog')), 200);
  await page.settle();
  await page.run(`document.querySelector('.box [flt-tappable][role=button]').click()`);
  await page.until(`document.querySelector('.box textarea')`);
});

test('a press on the edge of the phone gives no tile the focus', async () => {
  const page = await openHome();
  const { x, y } = await page.centreOf(phone);
  await page.click({ x, y: y - 250 });
  await page.settle();
  assert.equal(await page.run('document.activeElement === document.body'), true);
});

test('a click on a tile opens it, and one on Contact the form, which Escape closes', async () => {
  const page = await openHome();
  const contact = await page.centreOf('.box [flt-tappable][role=button]');
  const writing = await page.centreOf(tile('/blog'));
  assert.ok(contact.x > writing.x + 80 && Math.abs(contact.y - writing.y) < 40, 'Contact is not beside Writing');
  await page.click(contact);
  await page.until(`document.querySelector('.box textarea')`);
  await page.settle();
  await page.click(await page.centreOf('.box textarea'));
  await page.settle();
  await page.command('Input.insertText', { text: 'An app' });
  await page.until(`document.querySelector('.box textarea').value === 'An app'`);
  await page.press('Escape');
  await page.until(`document.querySelector('${tile('/work')}')`);
  await page.settle();
  await page.click(await page.centreOf(tile('/work')));
  await page.until(`location.pathname === '/work'`);
});

test('the phone comes forward under the mouse and goes back when it leaves', async () => {
  const page = await openHome();
  await page.point(await page.centreOf(tile('/work')));
  await page.until(`document.querySelector('.hero.forward')`);
  await page.point(beside);
  await page.until(`!document.querySelector('.hero.forward')`);
});

test('the wheel scrolls the page over the phone', async () => {
  const page = await openHome();
  await page.scroll(await page.centreOf(tile('/blog')), 0, 300);
  await page.hasScrolled();
});

test('Games opens its folder, Escape closes it, and Bunk in it leads to the game', async () => {
  const page = await openHome();
  await page.click(await centreOfButton(page, 'Games'));
  await page.until(`document.querySelector('${tile('/game/bunk')}')`);
  await page.press('Escape');
  await page.until(`document.querySelector('${tile('/blog')}')`);
  await page.settle();
  await page.click(await centreOfButton(page, 'Games'));
  await page.until(`document.querySelector('${tile('/game/bunk')}')`);
  await page.settle();
  await page.click(await page.centreOf(tile('/game/bunk')));
  await page.until(`location.pathname === '/game/bunk'`);
});

const isFocused = (name) => `document.activeElement.matches('.box [flt-tappable]') && [document.activeElement.textContent, document.activeElement.ariaLabel].includes('Open ${name}')`;
const isGamesFolderOpen = `!!document.querySelector('${tile('/game/bunk')}')`;

async function tabTo(page, tileName) {
  const names = ['Work', 'About', 'Writing', 'Contact', 'Games'];
  await page.run(`document.querySelector('${tile('/work')}').focus()`);
  for (const name of names.slice(1, names.indexOf(tileName) + 1)) {
    await page.press('Tab');
    await page.until(isFocused(name));
  }
}

/** The home page with the Games folder opened by Enter, and the focus on Bunk in it. */
async function openGamesByKey(reducedMotion = false) {
  const page = await openHome({ reducedMotion });
  await tabTo(page, 'Games');
  await page.press('Enter');
  await page.until(isFocused('Bunk'));
  await page.settle();
  return page;
}

test('a screen reader finds Bunk beside the button that closes its folder, not in it', async () => {
  const page = await openGamesByKey();
  assert.ok(await page.run(isGamesFolderOpen));
  assert.equal(await page.run(`document.querySelectorAll('.box [role=button] a').length`), 0);
});

for (const reducedMotion of [false, true]) {
  test(`Escape gives Games the focus back${reducedMotion ? ', without the animation too' : ''}, and Enter opens the folder again`, async () => {
    const page = await openGamesByKey(reducedMotion);
    await page.press('Escape');
    await page.until(`!${isGamesFolderOpen}`);
    await page.settle();
    assert.ok(await page.run(isFocused('Games')), 'Games does not have the focus');
    await page.press('Enter');
    await page.until(isFocused('Bunk'));
  });
}

for (const [way, openContact] of [
  ['a click', async (page) => page.click(await centreOfButton(page, 'Contact'))],
  ['a key', async (page) => {
    await tabTo(page, 'Contact');
    await page.press('Enter');
  }],
]) {
  test(`Escape closes the form as soon as ${way} has opened it`, async () => {
    const page = await openHome();
    await openContact(page);
    await page.until(`document.querySelector('.box textarea')`);
    await page.settle();
    await page.press('Escape');
    await page.until(`document.querySelector('${tile('/work')}')`);
  });
}

test('the keys go on from Contact when its form is closed, by Escape or by the arrow in it', async () => {
  const page = await openHome();
  for (const wayOut of [['Escape'], ['Tab', 'Enter']]) {
    await tabTo(page, 'Contact');
    await page.press('Enter');
    await page.until(`document.querySelector('.box textarea')`);
    await page.settle();
    for (const key of wayOut) await page.press(key);
    await page.until(isFocused('Contact'));
    await page.settle();
    await page.press('Tab');
    await page.until(isFocused('Games'));
  }
});

test('a click on the arrow closes the form too, and every tile can have the focus, but none has it', async () => {
  const page = await openHome();
  await page.click(await centreOfButton(page, 'Contact'));
  await page.until(`document.querySelector('.box textarea')`);
  await page.settle();
  await page.click(await page.centreOf('.box [flt-tappable][role=button]'));
  await page.until(`document.querySelector('${tile('/work')}')`);
  await page.settle();
  const { focusable, focused } = await page.run(`(() => {
    const tiles = [...document.querySelectorAll('.box [flt-tappable]')];
    return { focusable: tiles.filter(({ tabIndex }) => tabIndex >= 0).length, focused: tiles.includes(document.activeElement) };
  })()`);
  assert.deepEqual({ focusable, focused }, { focusable: 5, focused: false });
});

test('whoever tabs out of the open folder can come back, and close it or start the game', async () => {
  const page = await openGamesByKey();
  // Past the last link of the page Tab would go on into the browser's own buttons.
  await page.run(`document.body.append(Object.assign(document.createElement('a'), { href: '#', id: 'after', textContent: 'After the phone', style: 'position: fixed; bottom: 0' }))`);
  const leaveAndComeBack = async () => {
    await page.press('Tab');
    await page.until(`document.activeElement.id === 'after'`);
    await page.settle();
    await page.pressShiftTab();
    await page.until(isFocused('Bunk'));
    await page.settle();
  };
  await leaveAndComeBack();
  await page.press('Escape');
  await page.until(`!${isGamesFolderOpen}`);
  await page.until(isFocused('Games'));
  await page.press('Enter');
  await page.until(isFocused('Bunk'));
  await page.settle();
  await leaveAndComeBack();
  await page.press('Enter');
  await page.until(`location.pathname === '/game/bunk'`);
});

test('Enter opens Bunk in the same tab after a press that was pulled off it', async () => {
  const page = await openGamesByKey();
  const { x, y } = await page.centreOf(tile('/game/bunk'));
  await page.pull({ x, y }, 0, -150);
  await page.letGo({ x, y: y - 150 });
  await page.settle();
  assert.ok(await page.run(isGamesFolderOpen), 'the press closed the folder');
  await page.press('Enter');
  await page.until(`location.pathname === '/game/bunk'`);
});
