import assert from "node:assert/strict";
import { test } from "node:test";
import { jokersFor } from "../../src/marriage/jokers";
import { maalOf, settle } from "../../src/marriage/maal";
import { cards, face } from "./hands";

const jokers = jokersFor(face("7H"));

test("each maal card carries its points", () => {
  assert.equal(maalOf(cards("7H"), jokers, 0), 3);
  assert.equal(maalOf(cards("8H 6H"), jokers, 0), 4);
  assert.equal(maalOf(cards("7D"), jokers, 0), 5);
  assert.equal(maalOf(cards("7S 7C 2H"), jokers, 0), 0);
});

test("a marriage is worth ten for its three cards", () => {
  assert.equal(maalOf(cards("6H 7H 8H"), jokers, 0), 10);
  assert.equal(maalOf(cards("6H 7H 8H 7H"), jokers, 0), 13);
});

test("a tunnel shown when seeing adds five", () => {
  assert.equal(maalOf(cards("2S 2S 2S"), jokers, 1), 5);
});

test("settling always sums to zero", () => {
  const changes = settle({
    maal: [10, 0, 3, 5],
    seen: [true, false, true, true],
    winner: 2,
    wonWithDublees: false,
  });
  assert.equal(changes.reduce((sum, change) => sum + change, 0), 0);
  assert.deepEqual(changes, [40 - 18 - 3, -18 - 10, 12 - 18 + 16, 20 - 18 - 3]);
});

test("a dublee win costs every loser five more", () => {
  const changes = settle({
    maal: [0, 0],
    seen: [true, false],
    winner: 0,
    wonWithDublees: true,
  });
  assert.deepEqual(changes, [15, -15]);
});

test("a round with no winner settles maal alone", () => {
  const changes = settle({
    maal: [4, 0],
    seen: [true, true],
    winner: null,
    wonWithDublees: false,
  });
  assert.deepEqual(changes, [4, -4]);
});
