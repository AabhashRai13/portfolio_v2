// Looks at a finished build in Safari's engine, which every browser on an iPhone uses:
//
//   npx playwright-core install webkit
//   npm run build && npm run test:safari
//
// Nothing can leave this computer.
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { webkit } from 'playwright-core';

import { builtFile } from './built_site.mjs';
import { openChrome } from './chrome.mjs';

const live = 'https://aabhashrai.com';
const routes = ['/', '/about', '/work', '/services', '/blog', '/contact', '/newsletter'];
/**
 * An iPhone upright and on its side, and an iPad, each less the bars of its
 * browser. What is right on the whole screen can be wrong in the rest of it.
 */
const windows = [[390, 664], [844, 340], [768, 954]];
/** A line of text can be a little higher in one browser than in the other. */
const tolerance = 6;

let chrome;
let safari;

const answer = ({ url }) => (url.startsWith(live) ? builtFile(new URL(url).pathname) : undefined);

before(async () => {
  safari = await webkit.launch();
  chrome = await openChrome(answer);
});
after(async () => {
  await chrome?.close();
  await safari?.close();
});

/** Runs in the page. Whatever holds a select is left out, since each browser draws its own. */
async function measureParts() {
  await document.fonts.ready;
  return [...document.querySelectorAll('main :not(select, option, br, :has(select))')]
    .filter((part) => part instanceof HTMLElement && part.checkVisibility())
    .map((part) => ({ name: [part.localName, ...part.classList].join('.'), width: part.offsetWidth, height: part.offsetHeight }));
}

async function partsInChrome(t, route, size) {
  const page = await chrome.openPage(size);
  t.after(page.close);
  // A phone lays its scrollbar over the page, and a desktop can take the width from it.
  await page.resize({ ...size, mobile: true });
  await page.open(live + route);
  return page.run(`(${measureParts})()`);
}

async function partsInSafari(t, route, size) {
  const page = await safari.newPage({ viewport: size });
  t.after(() => page.close());
  await page.route('**', (call) => {
    const file = answer({ url: call.request().url() });
    return file ? call.fulfill({ status: file.status, contentType: file.type, body: file.body }) : call.abort();
  });
  await page.goto(live + route);
  return page.evaluate(measureParts);
}

const isSameSize = (one, other) =>
  Math.abs(one.width - other.width) <= tolerance && Math.abs(one.height - other.height) <= tolerance;
const inWords = ({ width, height }) => `${width} × ${height}`;

for (const route of routes) {
  for (const [width, height] of windows) {
    test(`Safari lays out ${route} as Chrome does in a window of ${width} × ${height} px`, async (t) => {
      const expected = await partsInChrome(t, route, { width, height });
      const parts = await partsInSafari(t, route, { width, height });
      assert.equal(parts.length, expected.length);
      const wrong = parts.flatMap((part, index) =>
        isSameSize(part, expected[index]) ? [] : [`${part.name} is ${inWords(part)}, in Chrome ${inWords(expected[index])}`],
      );
      assert.deepEqual(wrong, []);
    });
  }
}
