import assert from "node:assert/strict";
import { test } from "node:test";
import { playTurn } from "../../src/marriage/bot";
import { DECKS, FACES } from "../../src/marriage/cards";
import {
  HAND_SIZE,
  Round,
  RuleError,
  deal,
  discard,
  drawFromStock,
  finish,
  see,
  takeDiscard,
} from "../../src/marriage/round";
import { cards, seededRandom } from "./hands";

const ALL_CARDS = DECKS * FACES;

function everyCardOnce(round: Round): boolean {
  const held = [
    ...round.stock,
    ...round.discards,
    round.tiplu,
    ...round.hands.flat(),
    ...round.laid.flat(2),
  ];
  return held.length === ALL_CARDS && new Set(held).size === ALL_CARDS;
}

test("a deal gives everyone 21 cards and sets the tiplu aside", () => {
  const round = deal(4, 1, 0, seededRandom(1));
  assert.ok(round.hands.every((hand) => hand.length === HAND_SIZE));
  assert.equal(round.stock.length, ALL_CARDS - 4 * HAND_SIZE - 1);
  assert.equal(round.turn, 1);
  assert.ok(everyCardOnce(round));
});

test("a turn is a draw and then a discard", () => {
  const random = seededRandom(2);
  const round = deal(2, 1, 0, random);
  assert.throws(() => discard(round, 1, round.hands[1][0], random), RuleError);
  assert.throws(() => drawFromStock(round, 0), RuleError);
  drawFromStock(round, 1);
  assert.throws(() => drawFromStock(round, 1), RuleError);
  discard(round, 1, round.hands[1][0], random);
  assert.equal(round.turn, 0);
  assert.equal(round.hands[1].length, HAND_SIZE);
});

test("the card just taken cannot go straight back", () => {
  const random = seededRandom(3);
  const round = deal(2, 1, 0, random);
  drawFromStock(round, 1);
  discard(round, 1, round.hands[1][0], random);
  takeDiscard(round, 0);
  assert.throws(() => discard(round, 0, round.taken!, random), RuleError);
});

test("seeing lays nine cards down and needs three pure sets", () => {
  const random = seededRandom(4);
  const round = deal(2, 1, 0, random);
  round.hands[1] = cards(
    "2S 3S 4S 9H 10H JH 5D 5D 5D KC 2C 8S AD 3D 6C 9C JS QD 4H 7C 8D",
  );
  assert.throws(() => see(round, 1), RuleError, "not before drawing");
  drawFromStock(round, 1);
  see(round, 1);
  assert.ok(round.seen[1]);
  assert.equal(round.laid[1].length, 3);
  assert.equal(round.hands[1].length, HAND_SIZE + 1 - 9);
  assert.equal(round.tunnelsShown[1], 1);
});

test("seven dublees also see, and the eighth finishes", () => {
  const random = seededRandom(5);
  const round = deal(2, 1, 0, random);
  round.hands[1] = cards(
    "2S 2S 5H 5H 9C 9C KD KD AS AS 7H 7H 3D 3D 4C 8S JD QH 6S 10C 2H",
  );
  drawFromStock(round, 1);
  see(round, 1);
  assert.ok(round.dublee[1]);
  assert.equal(round.laid[1].length, 7);
  round.hands[1] = cards("4C 4C 8S JD QH 6S 10C 2H");
  finish(round, 1);
  assert.deepEqual(round.ending, { winner: 1, wonWithDublees: true });
});

test("a seen player may not take a joker from the discard pile", () => {
  const random = seededRandom(6);
  const round = deal(2, 1, 0, random);
  round.seen[1] = true;
  round.discards.push(round.tiplu + FACES >= ALL_CARDS ? round.tiplu - FACES : round.tiplu + FACES);
  assert.throws(() => takeDiscard(round, 1), RuleError);
});

test("the discards go back into the stock once, then the round is called off", () => {
  const random = seededRandom(7);
  const round = deal(5, 1, 0, random);
  const dealtStock = round.stock.length;
  let turns = 0;
  while (!round.ending) {
    const seat = round.turn;
    drawFromStock(round, seat);
    discard(round, seat, round.drawn!, random);
    turns++;
    assert.ok(everyCardOnce(round), `cards went missing on turn ${turns}`);
    assert.ok(turns < 1000, "the round never ended");
  }
  const leftUnderTheTopDiscard = dealtStock - 1;
  assert.equal(turns, dealtStock + leftUnderTheTopDiscard);
  assert.deepEqual(round.ending, { winner: null, wonWithDublees: false });
});

test("bots play whole rounds without losing a card", () => {
  const endings = { won: 0, stockOut: 0, turns: 0 };
  const ROUNDS = 60;
  for (let seed = 1; seed <= ROUNDS; seed++) {
    const random = seededRandom(seed * 7919);
    const players = 2 + (seed % 4);
    const round = deal(players, 1, seed % players, random);
    while (!round.ending) {
      playTurn(round, round.turn, random);
      endings.turns++;
      assert.ok(everyCardOnce(round), `cards went missing in game ${seed}`);
      assert.ok(endings.turns < ROUNDS * 2000, "a round never ended");
    }
    if (round.ending.winner === null) endings.stockOut++;
    else endings.won++;
  }
  assert.ok(endings.won > endings.stockOut, "bots should usually finish");
});
