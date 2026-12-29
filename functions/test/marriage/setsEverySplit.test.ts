import assert from "node:assert/strict";
import { test } from "node:test";
import { FACES, Face, RANKS, Random, SUITS, faceAt } from "../../src/marriage/cards";
import { isJoker, jokersFor } from "../../src/marriage/jokers";
import { arrange, looseCount } from "../../src/marriage/sets";
import { fewestLoose } from "./everySplit";
import { seededRandom } from "./hands";

const HANDS = 240;
const COPIES_OF_A_CARD = 3;
const NEIGHBOURING_RANKS = 7;

const pick = (random: Random, below: number): number =>
  Math.floor(random() * below);

/// Cards crowded into two suits and a few ranks, with jokers among them, so
/// that most hands hold sets that compete for the same cards.
function crowdedHand(random: Random, size: number) {
  const jokers = jokersFor(pick(random, FACES));
  const isWild = (face: Face) => isJoker(jokers, face);
  const lowest = pick(random, RANKS - NEIGHBOURING_RANKS) + 1;
  const pool: Face[] = [];
  for (let suit = 0; suit < SUITS / 2; suit++) {
    for (let step = 0; step < NEIGHBOURING_RANKS; step++) {
      pool.push(faceAt(suit, lowest + step));
    }
  }
  for (let face = 0; face < FACES; face++) {
    if (isWild(face) && random() < 0.5) pool.push(face);
  }
  const hand: Face[] = [];
  while (hand.length < size) {
    const face = pool[pick(random, pool.length)];
    const held = hand.filter((each) => each === face).length;
    if (held < COPIES_OF_A_CARD) hand.push(face);
  }
  return { hand, isWild, tiplu: jokers.tiplu };
}

test("the solver leaves as few cards loose as trying every split does", () => {
  const random = seededRandom(2026);
  for (let deal = 0; deal < HANDS; deal++) {
    const { hand, isWild, tiplu } = crowdedHand(random, deal % 3 === 0 ? 9 : 7);
    const dealt = `hand ${hand.join(" ")} with tiplu ${tiplu}`;
    const fewest = fewestLoose(hand, isWild);

    const most = arrange(hand, isWild);
    assert.ok(most, dealt);
    assert.equal(looseCount(most), fewest, dealt);
    assert.equal(arrange(hand, isWild, true) !== null, fewest === 0, dealt);
  }
});
