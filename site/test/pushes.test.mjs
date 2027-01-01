import assert from 'node:assert/strict';
import { test } from 'node:test';

import { watchPushes } from '../src/features/story/pushes.ts';
import { dice, restingFingers, slowDrag, swipe, swipesAfterEachOther } from './gestures.mjs';

function pushesIn(events) {
  const isPush = watchPushes();
  let now = 1000;
  return events.filter(([turn, gap]) => isPush(turn, (now += gap))).length;
}

/** How many of a thousand such gestures are read wrong. */
function wrongOf(gesture, wanted) {
  return Array.from({ length: 1000 }, (_, seed) => pushesIn(gesture(dice(seed * 7919 + 1)))).filter((found) => found !== wanted).length;
}

for (const [what, gesture, wanted, allowed] of [
  ['a swipe on a trackpad', (roll) => swipe(roll), 1, 5],
  ['a hard swipe', (roll) => swipe(roll, { peak: 120 + 120 * roll() }), 1, 5],
  ['a swipe the other way', (roll) => swipe(roll, { way: -1 }), 1, 5],
  ['a slow drag', slowDrag, 1, 0],
  ['fingers that rest on the pad', restingFingers, 0, 0],
  ['two swipes in a hurry', (roll) => swipesAfterEachOther(roll, { soonest: 500, latest: 1000 }), 2, 50],
  ['two swipes', (roll) => swipesAfterEachOther(roll, { soonest: 1000, latest: 2000 }), 2, 20],
  ['a swipe there and one back', (roll) => swipesAfterEachOther(roll, { soonest: 500, latest: 1000, way: -1 }), 2, 20],
  ['quick notches of a mouse wheel', (roll) => Array.from({ length: 6 }, () => [100, 50 + 40 * roll()]), 1, 0],
]) {
  test(`${what}: ${wanted === 0 ? 'no push' : wanted === 1 ? 'one push' : `${wanted} pushes`}`, () => {
    const wrong = wrongOf(gesture, wanted);
    assert.ok(wrong <= allowed, `${wrong} of 1000 are read wrong`);
  });
}

test('one slow notch of a mouse on a Mac is a push', () => assert.equal(pushesIn([[4.000244, 1000]]), 1));

test('a wheel that keeps turning keeps pushing, and not at every notch', () => {
  const found = pushesIn(Array(30).fill([100, 100]));
  assert.ok(found >= 4 && found <= 5, `${found} pushes in 3 seconds`);
});

test('a last twitch after a silent end is no push', () => {
  const silent = Array(12).fill([0, 16]);
  assert.equal(pushesIn([...swipe(dice(5), { peak: 80 }), ...silent, [1, 16]]), 1);
});
