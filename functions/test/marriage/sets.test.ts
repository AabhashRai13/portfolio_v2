import assert from "node:assert/strict";
import { test } from "node:test";
import { countFaces } from "../../src/marriage/cards";
import { isJoker, jokersFor } from "../../src/marriage/jokers";
import { arrange, looseCount, pairCount, pureSets } from "../../src/marriage/sets";
import { face, faces } from "./hands";

const noJokers = () => false;
const wildWith = (tiplu: string) => {
  const jokers = jokersFor(face(tiplu));
  return (each: number) => isJoker(jokers, each);
};

test("the jokers follow from the tiplu", () => {
  const jokers = jokersFor(face("7H"));
  assert.equal(jokers.poplu, face("8H"));
  assert.equal(jokers.jhiplu, face("6H"));
  assert.equal(jokers.alter, face("7D"));
  assert.ok(isJoker(jokers, face("7S")));
  assert.ok(!isJoker(jokers, face("8D")));
});

test("poplu and jhiplu wrap around the ace and king", () => {
  assert.equal(jokersFor(face("KS")).poplu, face("AS"));
  assert.equal(jokersFor(face("AS")).jhiplu, face("KS"));
  assert.equal(jokersFor(face("AS")).alter, face("AC"));
});

test("three pure sets are found among other cards", () => {
  const hand = faces("2S 3S 4S 9H 10H JH 5D 5D 5D KC 2C 8S");
  const pure = pureSets(countFaces(hand));
  assert.equal(pure.length, 3);
  assert.equal(pure.filter((set) => set.kind === "tunnel").length, 1);
});

test("the ace runs low and high but not round the corner", () => {
  assert.equal(pureSets(countFaces(faces("AS 2S 3S"))).length, 1);
  assert.equal(pureSets(countFaces(faces("QS KS AS"))).length, 1);
  assert.equal(pureSets(countFaces(faces("KS AS 2S"))).length, 0);
});

test("a run shared by two pure sets is counted once per card held", () => {
  assert.equal(pureSets(countFaces(faces("2S 3S 4S 5S"))).length, 1);
  assert.equal(pureSets(countFaces(faces("2S 3S 4S 2S 3S 4S"))).length, 2);
  assert.equal(pureSets(countFaces(faces("2S 3S 4S 5S 6S 7S"))).length, 2);
});

test("three of a rank in one suit twice is not a triplet", () => {
  const found = arrange(faces("9S 9S 9H"), noJokers, true);
  assert.equal(found, null);
});

test("a joker fills the gap in a run", () => {
  const found = arrange(faces("4S 6S 7H"), wildWith("7D"), true);
  assert.ok(found);
  assert.equal(found.sets.length, 1);
});

test("a joker can sit in a run as the card it is", () => {
  const found = arrange(faces("6H 7H 8H"), wildWith("7H"), true);
  assert.ok(found);
  assert.equal(looseCount(found), 0);
});

test("twelve cards that all fit are fully arranged", () => {
  const fitting = faces("2S 3S 4S 9H 9D 9C JD QD KD 4C 5C 7S");
  assert.ok(arrange(fitting, wildWith("7H"), true), "the joker joins 4C 5C");
  assert.equal(arrange(fitting, wildWith("AH"), true), null);
});

test("the best grouping leaves the fewest cards loose", () => {
  const hand = faces("2S 3S 4S 4H 4D 9C KC");
  const found = arrange(hand, noJokers);
  assert.ok(found);
  assert.equal(looseCount(found), 2 + 2);
  const better = arrange([...hand, face("4C")], noJokers);
  assert.ok(better);
  assert.equal(looseCount(better), 2);
});

test("spare jokers still count as arranged", () => {
  const found = arrange(faces("2S 3S 4S 7S 7C"), wildWith("7H"), true);
  assert.ok(found);
});

test("pairs are counted per identical card", () => {
  assert.equal(pairCount(countFaces(faces("2S 2S 2S 5H 5H 9C"))), 2);
});
