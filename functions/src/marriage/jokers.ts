import { Face, RANKS, faceAt, rankOf, sameColourSuit, suitOf } from "./cards";

export interface Jokers {
  tiplu: Face;
  poplu: Face;
  jhiplu: Face;
  alter: Face;
  rank: number;
}

export function jokersFor(tiplu: Face): Jokers {
  const suit = suitOf(tiplu);
  const rank = rankOf(tiplu);
  return {
    tiplu,
    poplu: faceAt(suit, (rank % RANKS) + 1),
    jhiplu: faceAt(suit, ((rank + RANKS - 2) % RANKS) + 1),
    alter: faceAt(sameColourSuit(suit), rank),
    rank,
  };
}

export function isJoker(jokers: Jokers, face: Face): boolean {
  return (
    rankOf(face) === jokers.rank ||
    face === jokers.poplu ||
    face === jokers.jhiplu
  );
}
