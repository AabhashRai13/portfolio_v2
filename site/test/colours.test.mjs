import assert from 'node:assert/strict';
import { test } from 'node:test';

import palettes from '../../shared/palettes.json' with { type: 'json' };

function brightnessOf(colour) {
  const [red, green, blue] = [1, 3, 5]
    .map((start) => parseInt(colour.slice(start, start + 2), 16) / 255)
    .map((part) => (part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055) ** 2.4));
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

function contrast(one, other) {
  const [darker, lighter] = [brightnessOf(one), brightnessOf(other)].sort((a, b) => a - b);
  return (lighter + 0.05) / (darker + 0.05);
}

for (const theme of ['light', 'dark']) {
  const colours = palettes.blog[theme];
  for (const [words, behind] of [
    ['textSecondary', 'surfaceElevated'],
    ['textSecondary', 'surfaceSubtle'],
    ['tagChipForeground', 'tagChipBackground'],
  ]) {
    test(`${words} can be read on ${behind} in ${theme}`, () => {
      const found = contrast(colours[words], colours[behind]);
      assert.ok(found >= 4.5, `${found.toFixed(2)}:1 is less than 4.5:1`);
    });
  }
}
