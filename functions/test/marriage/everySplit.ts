import { ACE, ACE_HIGH, Face, RANKS, SUITS, rankOf, suitOf } from "../../src/marriage/cards";

const WILD = "wild";
type Piece = Face | typeof WILD;

/// The fewest cards a hand can leave outside sets, found by trying every way
/// to split it. Slow and plain on purpose: it shares nothing with the solver
/// it is there to check.
export function fewestLoose(
  hand: Face[],
  isWild: (face: Face) => boolean,
): number {
  const jokers = hand.flatMap((face, at) => (isWild(face) ? [at] : []));
  let fewest = hand.length;
  for (const playedWild of everyChoiceOf(jokers)) {
    const pieces = hand.map((face, at) => (playedWild.includes(at) ? WILD : face));
    fewest = Math.min(fewest, fewestLooseAmong(pieces));
  }
  return fewest;
}

function fewestLooseAmong(pieces: Piece[]): number {
  if (pieces.length === 0) return 0;
  const [first, ...rest] = pieces;
  let fewest = 1 + fewestLooseAmong(rest);
  for (const partners of everyChoiceOf(rest.map((_, at) => at))) {
    const set = [first, ...partners.map((at) => rest[at])];
    if (!isSet(set)) continue;
    const others = rest.filter((_, at) => !partners.includes(at));
    fewest = Math.min(fewest, fewestLooseAmong(others));
  }
  return fewest;
}

function everyChoiceOf(items: number[]): number[][] {
  if (items.length === 0) return [[]];
  const [first, ...rest] = items;
  const without = everyChoiceOf(rest);
  return [...without, ...without.map((choice) => [first, ...choice])];
}

function isSet(pieces: Piece[]): boolean {
  if (pieces.length < 3) return false;
  const naturals = pieces.filter((piece): piece is Face => piece !== WILD);
  if (naturals.length === 0) return true;
  return (
    isTunnel(pieces, naturals) ||
    isTriplet(pieces, naturals) ||
    isRun(pieces, naturals)
  );
}

const isTunnel = (pieces: Piece[], naturals: Face[]): boolean =>
  pieces.length === 3 &&
  naturals.length === 3 &&
  naturals.every((face) => face === naturals[0]);

const isTriplet = (pieces: Piece[], naturals: Face[]): boolean =>
  pieces.length <= SUITS &&
  naturals.every((face) => rankOf(face) === rankOf(naturals[0])) &&
  allDifferent(naturals.map(suitOf));

function isRun(pieces: Piece[], naturals: Face[]): boolean {
  const ranks = naturals.map(rankOf);
  const isOneSuit = naturals.every((face) => suitOf(face) === suitOf(naturals[0]));
  if (!isOneSuit || !allDifferent(ranks) || pieces.length > RANKS) return false;
  const aceHigh = ranks.map((rank) => (rank === ACE ? ACE_HIGH : rank));
  return [ranks, aceHigh].some(
    (each) => Math.max(...each) - Math.min(...each) < pieces.length,
  );
}

const allDifferent = (values: number[]): boolean =>
  new Set(values).size === values.length;
