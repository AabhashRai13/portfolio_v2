import { Card, countFaces, faceOf } from "./cards";
import { Jokers } from "./jokers";

const TIPLU = 3;
const POPLU = 2;
const JHIPLU = 2;
const ALTER = 5;
const SHOWN_TUNNEL = 5;
const MARRIAGE = 10;
const MARRIAGE_BONUS = MARRIAGE - (TIPLU + POPLU + JHIPLU);

const SEEN_LOSS = 3;
const UNSEEN_LOSS = 10;
const DUBLEE_WIN_BONUS = 5;

export function maalOf(
  cards: Card[],
  jokers: Jokers,
  tunnelsShown: number,
): number {
  const counts = countFaces(cards.map(faceOf));
  const tiplus = counts[jokers.tiplu];
  const poplus = counts[jokers.poplu];
  const jhiplus = counts[jokers.jhiplu];
  const marriages = Math.min(tiplus, poplus, jhiplus);
  return (
    tiplus * TIPLU +
    poplus * POPLU +
    jhiplus * JHIPLU +
    counts[jokers.alter] * ALTER +
    marriages * MARRIAGE_BONUS +
    tunnelsShown * SHOWN_TUNNEL
  );
}

export interface Standing {
  maal: number[];
  seen: boolean[];
  winner: number | null;
  wonWithDublees: boolean;
}

/// Everyone collects their maal from everyone else, then each loser pays the
/// winner. The changes always sum to zero.
export function settle(standing: Standing): number[] {
  const players = standing.maal.length;
  const allMaal = standing.maal.reduce((sum, maal) => sum + maal, 0);
  const changes = standing.maal.map((maal) => maal * players - allMaal);
  const winner = standing.winner;
  if (winner === null) return changes;
  for (let seat = 0; seat < players; seat++) {
    if (seat === winner) continue;
    const loss =
      (standing.seen[seat] ? SEEN_LOSS : UNSEEN_LOSS) +
      (standing.wonWithDublees ? DUBLEE_WIN_BONUS : 0);
    changes[seat] -= loss;
    changes[winner] += loss;
  }
  return changes;
}
