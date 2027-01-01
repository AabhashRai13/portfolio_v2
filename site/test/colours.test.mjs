import assert from 'node:assert/strict';
import { test } from 'node:test';

import palettes from '../../shared/palettes.json' with { type: 'json' };
import { contrast, partsOf } from './contrast.mjs';

for (const theme of ['light', 'dark']) {
  const colours = palettes.blog[theme];
  for (const [words, behind] of [
    ['textSecondary', 'surfaceElevated'],
    ['textSecondary', 'surfaceSubtle'],
    ['tagChipForeground', 'tagChipBackground'],
  ]) {
    test(`${words} can be read on ${behind} in ${theme}`, () => {
      const found = contrast(partsOf(colours[words]), partsOf(colours[behind]));
      assert.ok(found >= 4.5, `${found.toFixed(2)}:1 is less than 4.5:1`);
    });
  }

  test(`the large tagline can be read across the first screen in ${theme}`, () => {
    const { taglineText, heroGradient } = palettes.home[theme];
    for (const behind of heroGradient.slice(0, 3)) {
      const found = contrast(partsOf(taglineText), partsOf(behind));
      assert.ok(found >= 3, `${found.toFixed(2)}:1 on ${behind} is less than 3:1`);
    }
  });
}
