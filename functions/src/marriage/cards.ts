export type Card = number;
export type Face = number;
export type Random = () => number;

export const DECKS = 3;
export const RANKS = 13;
export const SUITS = 4;
export const FACES = RANKS * SUITS;
export const ACE = 1;
export const ACE_HIGH = 14;

export const faceOf = (card: Card): Face => card % FACES;
export const suitOf = (face: Face): number => Math.floor(face / RANKS);
export const rankOf = (face: Face): number => (face % RANKS) + 1;
export const faceAt = (suit: number, rank: number): Face =>
  suit * RANKS + (rank === ACE_HIGH ? ACE : rank) - 1;

// Suits run spades, hearts, diamonds, clubs, so the same-colour partner of a
// suit is its mirror.
export const sameColourSuit = (suit: number): number => SUITS - 1 - suit;

export function newDeck(): Card[] {
  return Array.from({ length: DECKS * FACES }, (_, card) => card);
}

export function shuffled(cards: Card[], random: Random): Card[] {
  const deck = [...cards];
  for (let last = deck.length - 1; last > 0; last--) {
    const pick = Math.floor(random() * (last + 1));
    [deck[last], deck[pick]] = [deck[pick], deck[last]];
  }
  return deck;
}

export function countFaces(faces: Face[]): number[] {
  const counts = new Array<number>(FACES).fill(0);
  for (const face of faces) counts[face]++;
  return counts;
}

export function byFace(first: Card, second: Card): number {
  return faceOf(first) - faceOf(second) || first - second;
}
