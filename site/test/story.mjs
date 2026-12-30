// Pushes the pages that tell a story on a stage, in Chrome. Run with test/browser.mjs.
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { builtFile } from './built_site.mjs';
import { openChrome } from './chrome.mjs';
import { contrast } from './contrast.mjs';
import { dice, swipe as trackpad, swipesAfterEachOther } from './gestures.mjs';
import { handsOn } from './hands.mjs';

const live = 'https://aabhashrai.com';
const apps = ['Selected work', 'Babe, Get This', 'Sadaqa', 'Public IDPoor'];
const wait = (milliseconds) => new Promise((resume) => setTimeout(resume, milliseconds));

let picturesCome = Promise.resolve();
let chrome;
before(async () => {
  chrome = await openChrome(async ({ url }) => {
    const { host, pathname } = new URL(url);
    if (host !== 'aabhashrai.com') return undefined;
    if (pathname.endsWith('.webp')) await picturesCome;
    return builtFile(pathname);
  });
});
after(() => chrome.close());

const shown = `document.querySelector('.step.on :is(h1, h2)').textContent.trim().replace(/\\s+/g, ' ')`;
const isBelow = `document.querySelector('.story').getBoundingClientRect().bottom <= 1`;

async function emptyPage(t, { width = 1440, height = 900, touch = false, prepare = async () => {} } = {}) {
  const page = await chrome.openPage({ width, height });
  t.after(page.close);
  if (touch) await page.command('Emulation.setTouchEmulationEnabled', { enabled: true });
  await prepare(page);
  const hands = handsOn(page);
  const wheel = (turn) => hands.scroll({ x: 300, y: 450 }, 0, turn);
  return {
    ...page,
    ...hands,
    wheel,
    /** Sends the events of test/gestures.mjs when a trackpad would. */
    async perform(events) {
      let due = performance.now();
      for (const [turn, gap] of events) {
        due += gap;
        const early = due - performance.now();
        if (early > 1) await wait(early);
        void wheel(turn);
      }
    },
    shows: async (title) => assert.equal(await page.run(shown), title),
  };
}

async function open(t, { route = '/work', ...kind } = {}) {
  const page = await emptyPage(t, kind);
  await page.open(live + route);
  await page.until(`document.querySelector('.rooms .on') || !document.documentElement.classList.contains('staged')`);
  return page;
}

/** Until the last picture is there, the browser makes its own jumps to the address. */
async function openWithLatePictures(t, { route, ...kind }) {
  const page = await emptyPage(t, kind);
  const sendPictures = holdPictures(t);
  await page.command('Page.navigate', { url: live + route });
  await page.until(`document.readyState === 'interactive'`);
  await wait(400);
  return {
    ...page,
    async finishLoading() {
      sendPictures();
      await page.until(`document.readyState === 'complete'`);
      await wait(300);
    },
  };
}

function holdPictures(t) {
  const { promise, resolve } = Promise.withResolvers();
  picturesCome = promise;
  t.after(resolve);
  return resolve;
}

for (const [kind, peak] of [['soft', 9], ['usual', 45], ['hard', 220]]) {
  test(`a ${kind} swipe on a trackpad moves one app, down and up, and one after the last leaves the stage`, async (t) => {
    const page = await open(t);
    const roll = dice(peak);
    const swipe = async (way) => {
      await page.perform(trackpad(roll, { peak, way }));
      await wait(250);
    };
    for (const title of apps.slice(1)) {
      await swipe(1);
      await page.shows(title);
    }
    await swipe(1);
    await wait(500);
    assert.ok(await page.run(isBelow));
    await swipe(-1);
    await wait(500);
    await page.shows('Public IDPoor');
    for (const title of apps.slice(0, 3).reverse()) {
      await swipe(-1);
      await page.shows(title);
    }
  });
}

test('a second swipe does not wait for the first app to open', async (t) => {
  const page = await open(t);
  await page.perform(swipesAfterEachOther(dice(2), { soonest: 550, latest: 600 }));
  await page.shows('Sadaqa');
});

test('a swipe back turns round a page that is leaving the stage', async (t) => {
  const page = await open(t);
  await page.run(`location.hash = '#idpoor'`);
  await wait(300);
  await page.perform(Array(6).fill([40, 16]));
  await wait(120);
  await page.perform(Array(6).fill([-40, 16]));
  await wait(1000);
  assert.ok(!(await page.run(isBelow)));
  await page.shows('Public IDPoor');
});

test('the first swipe below the stage already scrolls the page', async (t) => {
  const page = await open(t, { height: 600 });
  await page.run(`location.hash = '#idpoor'`);
  await wait(300);
  await page.perform(trackpad(dice(8), { peak: 60 }));
  await page.until(isBelow);
  const from = await page.run('scrollY');
  await wait(200);
  await page.perform(trackpad(dice(9), { peak: 30 }));
  await wait(300);
  assert.ok((await page.run('scrollY')) > from + 100, 'the page did not move');
});

test('a notch of a mouse wheel moves one app, and several quick ones do not run past it', async (t) => {
  const page = await open(t);
  await page.wheel(100);
  await page.shows('Babe, Get This');
  await wait(1000);
  for (let notch = 0; notch < 6; notch++) {
    await page.wheel(100);
    await wait(40);
  }
  await wait(900);
  await page.shows('Sadaqa');
});

test('below the stage the page scrolls as usual', async (t) => {
  const page = await open(t, { height: 600 });
  await page.run(`scrollTo({ top: 1e6, behavior: 'instant' })`);
  await page.until(isBelow);
  const from = await page.run('scrollY');
  await page.wheel(-60);
  await page.until(`scrollY < ${from}`);
  await wait(400);
  assert.ok(await page.run(isBelow), 'it was taken back to the stage');
});

test('a finger moves one app at a time, and comes back from below', async (t) => {
  const page = await open(t, { width: 390, height: 844, touch: true });
  const swipe = async (way) => {
    await page.swipe({ x: 200, y: 450 - way * 200 }, 0, way * 400);
    await wait(1000);
  };
  for (const title of apps.slice(1)) {
    await swipe(-1);
    await page.shows(title);
  }
  await swipe(-1);
  assert.ok(await page.run(isBelow));
  await swipe(1);
  assert.ok(!(await page.run(isBelow)));
  await page.shows('Public IDPoor');
});

test('the keys move too, and the scroll bar shows where it stops', async (t) => {
  const page = await open(t);
  for (const [key, title] of [['ArrowDown', apps[1]], [' ', apps[2]], ['PageUp', apps[1]]]) {
    await page.press(key);
    await wait(900);
    await page.shows(title);
  }
  await page.run(`scrollTo({ top: innerHeight * 3, behavior: 'instant' })`);
  await page.until(`${shown} === 'Public IDPoor'`);
});

test('whoever tabs to a store sees its app, from below the stage too', async (t) => {
  const page = await open(t);
  await page.run(`document.querySelector('#sadaqa .stores a').focus({ preventScroll: true })`);
  await page.shows('Sadaqa');
  await page.run(`document.querySelector('.after-story a').focus()`);
  await page.until(isBelow);
  await page.press('Tab', 8);
  await wait(1000);
  assert.equal(await page.run('document.activeElement.closest(".step").id'), 'sadaqa');
  await page.shows('Sadaqa');
});

test('Home goes to the top from below the stage', async (t) => {
  const page = await open(t);
  await page.run(`scrollTo({ top: 1e6, behavior: 'instant' })`);
  await page.until(isBelow);
  await page.press('Home');
  await page.until(`scrollY === 0 && ${shown} === 'Selected work'`);
});

test('a key that is held down stops at each app', async (t) => {
  const page = await open(t);
  const hold = (autoRepeat) => page.command('Input.dispatchKeyEvent', { type: 'rawKeyDown', key: 'ArrowDown', code: 'ArrowDown', windowsVirtualKeyCode: 40, autoRepeat });
  await hold(false);
  for (let times = 0; times < 12; times++) {
    await hold(true);
    await wait(33);
  }
  await page.shows('Babe, Get This');
});

test('a new size of the window keeps the step, and keeps whoever is below there', async (t) => {
  const page = await open(t);
  await page.run(`location.hash = '#idpoor'`);
  await page.until(`${shown} === 'Public IDPoor'`);
  const topOfStage = `Math.round(document.querySelector('.stage').getBoundingClientRect().top)`;
  for (const size of [{ width: 1440, height: 600 }, { width: 390, height: 844 }, { width: 844, height: 390 }]) {
    await page.resize(size);
    await wait(500);
    await page.shows('Public IDPoor');
    assert.equal(await page.run(topOfStage), 0, `the stage left at ${size.width} × ${size.height}`);
  }
  await page.run(`scrollTo({ top: 1e6, behavior: 'instant' })`);
  await page.resize({ width: 844, height: 700 });
  await wait(900);
  assert.ok(await page.run(isBelow));
});

test('a new size that comes with a scroll does not take anyone back to the stage', async (t) => {
  const page = await open(t);
  await page.run(`scrollTo({ top: 1e6, behavior: 'instant' }), dispatchEvent(new Event('resize'))`);
  await wait(300);
  assert.ok(await page.run(isBelow));
});

test('zoomed in, a finger moves around the page instead of the story', async (t) => {
  const page = await open(t, { width: 390, height: 844, touch: true });
  await page.command('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 1, mobile: true });
  await page.command('Emulation.setPageScaleFactor', { pageScaleFactor: 2.5 });
  await page.until('visualViewport.scale > 2');
  await page.swipe({ x: 200, y: 600 }, 0, -300);
  await wait(500);
  await page.shows('Selected work');
  assert.ok((await page.run('visualViewport.offsetTop')) > 50);
});

test('the menu scrolls by itself on a phone held sideways', async (t) => {
  const page = await open(t, { width: 568, height: 320, touch: true });
  await page.run(`document.querySelector('.menu summary').click()`);
  const menu = await page.centreOf('.menu nav');
  await page.swipe({ x: menu.x, y: 260 }, 0, -180);
  await page.until(`document.querySelector('.menu nav').scrollTop > 40`);
  await page.shows('Selected work');
});

test('an icon on the phone opens its app, and the address of an app shows it', async (t) => {
  const page = await open(t);
  await page.click(await page.centreOf('.home a[href="#sadaqa"] img'));
  await page.until(`${shown} === 'Sadaqa'`);
  const other = await open(t, { route: '/work#idpoor' });
  await other.until(`${shown} === 'Public IDPoor'`);
});

const withMotion = (value) => (page) => page.command('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value }] });

for (const [motion, value] of [['less', 'reduce'], ['all the', 'no-preference']]) {
  const toSadaqa = { route: '/work#sadaqa', prepare: withMotion(value) };

  test(`the address of an app shows it when its pictures come late, with ${motion} motion`, async (t) => {
    const page = await openWithLatePictures(t, toSadaqa);
    await page.finishLoading();
    await page.shows('Sadaqa');
    assert.equal(await page.run('scrollY'), 1800);
  });

  for (const [way, move] of [
    ['a key', (page) => page.press('Home')],
    ['the wheel', (page) => page.wheel(-1000)],
    ['a finger', (page) => page.swipe({ x: 200, y: 250 }, 0, 400)],
  ]) {
    test(`whoever moves on with ${way} before the pictures come is not taken back, with ${motion} motion`, async (t) => {
      const page = await openWithLatePictures(t, { ...toSadaqa, touch: way === 'a finger' });
      await move(page);
      await wait(1000);
      const place = await page.run('scrollY');
      assert.notEqual(place, 1800);
      await page.finishLoading();
      assert.equal(await page.run('scrollY'), place);
    });
  }
}

test('an app opens out of its icon and fills the screen of the phone', async (t) => {
  const page = await open(t);
  const boxOf = (selector) => page.run(`document.querySelector('${selector}').getBoundingClientRect().toJSON()`);
  await page.until('document.querySelector(".swinging").style.transform');
  await wait(900);
  const [icon, closed] = [await boxOf('.home a img'), await boxOf('.app')];
  assert.ok(Math.abs(icon.x + icon.width / 2 - closed.x - closed.width / 2) < 3, 'it is not over its icon');
  await page.wheel(100);
  await wait(1200);
  const [screen, opened] = [await boxOf('.screen'), await boxOf('.app')];
  assert.ok(Math.abs(screen.width - opened.width) < 2 && Math.abs(screen.height - opened.height) < 2);
});

test('for less motion the page scrolls by itself, and nothing moves on the stage', async (t) => {
  const page = await open(t, { prepare: withMotion('reduce') });
  await page.wheel(300);
  await page.until('scrollY >= 250');
  await page.run(`scrollTo({ top: innerHeight * 2, behavior: 'instant' })`);
  await page.until(`${shown} === 'Sadaqa'`);
  assert.equal(await page.run('document.getAnimations().length'), 0);
  assert.equal(await page.run(`document.querySelector('.swinging').style.transform`), '');
});

const withoutJavaScript = (page) => page.command('Emulation.setScriptExecutionDisabled', { value: true });
const withoutItsScripts = (page) => page.command('Network.enable').then(() => page.command('Network.setBlockedURLs', { urls: ['*.js'] }));

for (const [route, way, prepare] of [
  ['/work', 'without JavaScript', withoutJavaScript],
  ['/services', 'without JavaScript', withoutJavaScript],
  ['/work', 'when its script never comes', withoutItsScripts],
]) {
  test(`${route} can be read ${way}`, async (t) => {
    const page = await open(t, { route, prepare });
    const tops = await page.run(`[...document.querySelectorAll('.step')].map((step) => step.checkVisibility({ opacityProperty: true }) && step.getBoundingClientRect().top)`);
    assert.ok(tops.every((top, index) => top !== false && (!index || top > tops[index - 1])), tops.join());
    assert.ok(await page.run(`document.querySelector('.place .phone-frame').checkVisibility({ opacityProperty: true })`));
  });
}

for (const route of ['/work', '/services']) {
  test(`the words on ${route} can be read in every room and theme`, async (t) => {
    const page = await open(t, { route });
    for (const theme of ['light', 'dark']) {
      await page.run(`document.documentElement.dataset.theme = '${theme}'`);
      const rooms = await page.run(`[...document.querySelectorAll('.step')].map((step, index) => ({
        title: step.querySelector('h1, h2').textContent,
        words: getComputedStyle(step).color,
        behind: getComputedStyle(document.querySelectorAll('.rooms i')[index]).backgroundColor,
      }))`);
      for (const { title, words, behind } of rooms) {
        const found = contrast(...[words, behind].map((colour) => colour.match(/\d+/g).map(Number)));
        assert.ok(found >= 4.5, `${title} in ${theme} is ${found.toFixed(2)}:1`);
      }
    }
  });

  for (const [width, height] of [[360, 640], [390, 844], [568, 320], [768, 1024], [820, 1180], [844, 390], [800, 600], [1000, 700], [1440, 900], [1920, 1080]]) {
    test(`on ${route} no words touch the drawings at ${width} × ${height}`, async (t) => {
      const page = await open(t, { route, width, height });
      const count = await page.run(`document.querySelectorAll('.step').length`);
      for (let step = 0; step < count; step++) {
        await page.run(`scrollTo({ top: ${step} * innerHeight, behavior: 'instant' })`);
        await wait(300);
        // The page skips to how each step ends. The phone swings again in the next frame, so it is measured in this one.
        const { drawings, words, bar } = await page.run(`(() => {
          document.getAnimations().forEach((one) => one.finish());
          document.querySelector('.swinging').style.transform = '';
          const boxOf = (part) => { const { left, right, top, bottom } = part.getBoundingClientRect(); return { left, right, top, bottom }; };
          const range = document.createRange();
          const inkOf = (part) => (range.selectNodeContents(part), boxOf(range));
          const isShown = (part) => part.checkVisibility({ opacityProperty: true });
          return {
            drawings: [...document.querySelectorAll('.place :is(.phone-frame, .browser, .layer)')].filter(isShown).map(boxOf),
            words: [...document.querySelectorAll('.step.on :is(h1, h2, p)')].map((part) => ({ said: part.textContent, ...inkOf(part) })),
            bar: boxOf(document.querySelector('.top-bar .name')).bottom,
          };
        })()`);
        assert.ok(drawings.length > 0);
        for (const { said, left, right, top, bottom } of words) {
          assert.ok(left >= 0 && right <= width && top >= bar - 2 && bottom <= height, `"${said}" is cut off, or on the menu`);
          for (const drawing of drawings) {
            const isApart = right <= drawing.left || bottom <= drawing.top + 2;
            assert.ok(isApart, `"${said}" is on a drawing`);
          }
        }
        for (const { left, right, top, bottom } of drawings) {
          assert.ok(left >= 0 && right <= width && top >= 0 && bottom <= height, `a drawing of step ${step} is cut off: ${[left, right, top, bottom].map(Math.round)}`);
        }
      }
      assert.ok(await page.run('document.documentElement.scrollWidth <= innerWidth'));
    });
  }
}
