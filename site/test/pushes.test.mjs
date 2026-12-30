import assert from 'node:assert/strict';
import { test } from 'node:test';

import { watchPushes } from '../src/scripts/pushes.ts';

const frame = 16;

/** A flick on a trackpad: the finger speeds up, and the tail dies out without it. */
function flick(strength) {
  const turns = [0.15, 0.5, 0.9, 1].map((part) => part * strength);
  for (let force = strength * 0.93; force >= 1; force *= 0.93) turns.push(Math.round(force));
  return turns;
}

/** How often someone began to push, and how often they were still at it. */
function reading(turns, gap = frame) {
  const read = watchPushes();
  return turns.map((turn, index) => read(turn, index * gap));
}
const count = (readings, kind) => readings.filter((one) => one === kind).length;

for (const strength of [20, 60, 300, 900]) {
  test(`a flick of ${strength} is one push, and its tail is none`, () => {
    const readings = reading(flick(strength));
    assert.equal(count(readings, 'new'), 1);
    assert.equal(readings[0], 'new');
    assert.ok(!readings.slice(12).includes('held'), 'the tail counts as pushing');
  });
}

test('a flick the other way reads the same', () => {
  assert.deepEqual(reading(flick(300).map((turn) => -turn)), reading(flick(300)));
});

test('a second flick into the tail of the first is a push of its own', () => {
  const first = flick(100).slice(0, 25);
  const readings = reading([...first, ...flick(120)]);
  assert.equal(count(readings.slice(0, first.length), 'new'), 1);
  assert.ok(count(readings.slice(first.length), 'new') >= 1);
});

test('a flick after a rest is a push, however soft', () => {
  const read = watchPushes();
  flick(300).forEach((turn, index) => read(turn, index * frame));
  assert.equal(read(3, 5000), 'new');
});

test('a last twitch after a silent end of a flick is no push', () => {
  const readings = reading([...flick(300), ...Array(12).fill(0), 1]);
  assert.equal(readings.at(-1), undefined);
});

test('a mouse wheel that keeps turning keeps pushing', () => {
  const readings = reading(Array(20).fill(100), 50);
  assert.equal(readings[0], 'new');
  assert.ok(readings.slice(1).every((one) => one === 'held'));
});
