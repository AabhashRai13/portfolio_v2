import { Card, FACES, Face, faceAt } from "../../src/marriage/cards";

const SUITS = "SHDC";
const RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"];

/// Reads "7H" or "10S" as a face.
export function face(name: string): Face {
  const suit = SUITS.indexOf(name.slice(-1));
  const rank = RANKS.indexOf(name.slice(0, -1)) + 1;
  if (suit < 0 || rank < 1) throw new Error(`No such card: ${name}`);
  return faceAt(suit, rank);
}

export const faces = (names: string): Face[] =>
  names.split(" ").filter(Boolean).map(face);

/// Hands out distinct cards for the named faces, a fresh deck per repeat.
export function cards(names: string): Card[] {
  const used = new Map<Face, number>();
  return faces(names).map((each) => {
    const deck = used.get(each) ?? 0;
    used.set(each, deck + 1);
    return deck * FACES + each;
  });
}

export function seededRandom(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let mixed = state;
    mixed = Math.imul(mixed ^ (mixed >>> 15), mixed | 1);
    mixed ^= mixed + Math.imul(mixed ^ (mixed >>> 7), mixed | 61);
    return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
  };
}
