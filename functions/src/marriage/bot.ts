import {
  ACE,
  ACE_HIGH,
  Card,
  Face,
  RANKS,
  Random,
  SUITS,
  countFaces,
  faceAt,
  faceOf,
  rankOf,
} from "./cards";
import { isJoker } from "./jokers";
import {
  Round,
  discard,
  drawFromStock,
  finish,
  finishPlan,
  jokersOf,
  mayTakeDiscard,
  see,
  seePlan,
  takeDiscard,
  topDiscard,
} from "./round";
import { arrange, looseCount, pairCount, pureSets } from "./sets";

const PURE_SET = 100;
const NEAR_SET = 10;
const DUBLEE = 45;
const DUBLEES_WORTH_CHASING = 5;
const LOOSE_CARD = 100;
const WORTH_TAKING_UNSEEN = 50;

/// Plays one whole turn for a seat: a bot's, or a player's who is away.
export function playTurn(round: Round, seat: number, random: Random): void {
  if (round.phase === "draw") drawWisely(round, seat);
  if (seePlan(round, seat)) see(round, seat);
  if (finishPlan(round, seat)) {
    finish(round, seat);
    return;
  }
  discard(round, seat, leastUsefulCard(round, seat), random);
}

function drawWisely(round: Round, seat: number): void {
  const top = topDiscard(round);
  if (top !== null && mayTakeDiscard(round, seat) && wants(round, seat, top)) {
    takeDiscard(round, seat);
  } else {
    drawFromStock(round, seat);
  }
}

/// Seen, a card that fits a set is worth taking, since a loose one goes out in
/// its place. Unseen, only a card that completes a pure set is.
function wants(round: Round, seat: number, card: Card): boolean {
  const hand = round.hands[seat];
  const gain = worth(round, seat, [...hand, card]) - worth(round, seat, hand);
  return gain >= (round.seen[seat] ? 0 : WORTH_TAKING_UNSEEN);
}

function leastUsefulCard(round: Round, seat: number): Card {
  const hand = round.hands[seat];
  let choice = hand[0];
  let bestWorth = -Infinity;
  const tried = new Set<Face>();
  for (const card of throwable(round, seat)) {
    if (tried.has(faceOf(card))) continue;
    tried.add(faceOf(card));
    const kept = hand.filter((held) => held !== card);
    const keptWorth = worth(round, seat, kept);
    if (keptWorth > bestWorth) {
      bestWorth = keptWorth;
      choice = card;
    }
  }
  return choice;
}

/// A seen player knows the jokers and keeps them whenever anything else can go.
function throwable(round: Round, seat: number): Card[] {
  const allowed = round.hands[seat].filter((card) => card !== round.taken);
  if (!round.seen[seat]) return allowed;
  const jokers = jokersOf(round);
  const plain = allowed.filter((card) => !isJoker(jokers, faceOf(card)));
  return plain.length > 0 ? plain : allowed;
}

function worth(round: Round, seat: number, hand: Card[]): number {
  const faces = hand.map(faceOf);
  if (round.dublee[seat]) return pairCount(countFaces(faces)) * PURE_SET;
  return round.seen[seat] ? seenWorth(round, faces) : unseenWorth(faces);
}

function seenWorth(round: Round, faces: Face[]): number {
  const jokers = jokersOf(round);
  const most = arrange(faces, (face) => isJoker(jokers, face));
  if (!most) return -faces.length * LOOSE_CARD;
  const near = nearSets(countFaces(most.loose));
  return -looseCount(most) * LOOSE_CARD + near * NEAR_SET;
}

function unseenWorth(faces: Face[]): number {
  const counts = countFaces(faces);
  const pairs = pairCount(counts);
  const pure = pureSets(counts);
  for (const set of pure) for (const face of set.slots) counts[face]--;
  const towardSets = pure.length * PURE_SET + nearSets(counts) * NEAR_SET;
  const towardDublees = pairs >= DUBLEES_WORTH_CHASING ? pairs * DUBLEE : 0;
  return Math.max(towardSets, towardDublees) + pairs;
}

/// Pairs one card short of a set: neighbours in a suit, or two of a kind.
function nearSets(counts: number[]): number {
  let near = 0;
  for (let suit = 0; suit < SUITS; suit++) {
    near += neighboursIn(counts, suit);
  }
  for (let rank = ACE; rank <= RANKS; rank++) {
    near += Math.floor(suitsHolding(counts, rank) / 2);
  }
  return near;
}

function neighboursIn(counts: number[], suit: number): number {
  let neighbours = 0;
  let rank = ACE;
  while (rank < ACE_HIGH) {
    const next = [rank + 1, rank + 2].find(
      (other) => other <= ACE_HIGH && counts[faceAt(suit, other)] > 0,
    );
    if (counts[faceAt(suit, rank)] > 0 && next !== undefined) {
      neighbours++;
      rank = next + 1;
    } else {
      rank++;
    }
  }
  return neighbours;
}

function suitsHolding(counts: number[], rank: number): number {
  let suits = 0;
  for (let face = 0; face < counts.length; face++) {
    if (counts[face] > 0 && rankOf(face) === rank) suits++;
  }
  return suits;
}
