import {
  ACE,
  ACE_HIGH,
  Card,
  FACES,
  Face,
  RANKS,
  SUITS,
  countFaces,
  faceAt,
  faceOf,
  rankOf,
  suitOf,
} from "./cards";

export const WILD = -1;
export type SetKind = "run" | "tunnel" | "triplet" | "wilds";

export interface CardSet {
  kind: SetKind;
  slots: number[];
}

export interface Arrangement {
  sets: CardSet[];
  wildFaces: Face[];
  loose: Face[];
  looseWilds: number;
}

export interface ArrangedCards {
  groups: Card[][];
  loose: Card[];
}

const SET_SIZE = 3;
const LONGEST_RUN_TRIED = 5;
const LARGEST_TRIPLET = SUITS;
const NODE_BUDGET = 40000;
const MOST_WILD_SPLITS = 64;

export const looseCount = (arrangement: Arrangement): number =>
  arrangement.loose.length + arrangement.looseWilds;

export function pairCount(counts: number[]): number {
  return counts.reduce((pairs, count) => pairs + Math.floor(count / 2), 0);
}

/// Up to three sets that need no joker: tunnels and three-card runs.
export function pureSets(counts: number[]): CardSet[] {
  const candidates = [...tunnelsIn(counts), ...pureRunsIn(counts)];
  const left = [...counts];
  const chosen: CardSet[] = [];
  let best: CardSet[] = [];

  const isBetter = () =>
    chosen.length > best.length ||
    (chosen.length === best.length && tunnelCount(chosen) > tunnelCount(best));

  const choose = (from: number) => {
    if (isBetter()) best = [...chosen];
    if (chosen.length === SET_SIZE) return;
    for (let index = from; index < candidates.length; index++) {
      const candidate = candidates[index];
      if (!holds(left, candidate.slots)) continue;
      take(left, candidate.slots);
      chosen.push(candidate);
      choose(index);
      chosen.pop();
      putBack(left, candidate.slots);
    }
  };

  choose(0);
  return best;
}

const tunnelCount = (sets: CardSet[]): number =>
  sets.filter((set) => set.kind === "tunnel").length;

function tunnelsIn(counts: number[]): CardSet[] {
  const tunnels: CardSet[] = [];
  counts.forEach((count, face) => {
    if (count >= SET_SIZE) tunnels.push(tunnelOf(face));
  });
  return tunnels;
}

const tunnelOf = (face: Face): CardSet => ({
  kind: "tunnel",
  slots: [face, face, face],
});

function pureRunsIn(counts: number[]): CardSet[] {
  const runs: CardSet[] = [];
  for (let suit = 0; suit < SUITS; suit++) {
    for (let low = ACE; low + SET_SIZE - 1 <= ACE_HIGH; low++) {
      const slots = [low, low + 1, low + 2].map((rank) => faceAt(suit, rank));
      if (slots.every((face) => counts[face] > 0)) {
        runs.push({ kind: "run", slots });
      }
    }
  }
  return runs;
}

function holds(counts: number[], faces: Face[]): boolean {
  const needed = new Map<Face, number>();
  for (const face of faces) needed.set(face, (needed.get(face) ?? 0) + 1);
  return [...needed].every(([face, count]) => counts[face] >= count);
}

function take(counts: number[], slots: number[]): void {
  for (const slot of slots) if (slot !== WILD) counts[slot]--;
}

function putBack(counts: number[], slots: number[]): void {
  for (const slot of slots) if (slot !== WILD) counts[slot]++;
}

/// The grouping that leaves the fewest cards outside a set. With `mustUseAll`
/// it answers only whether every card fits, and stops at the first way.
export function arrange(
  faces: Face[],
  isWild: (face: Face) => boolean,
  mustUseAll = false,
): Arrangement | null {
  const counts = countFaces(faces);
  let best: Arrangement | null = null;
  for (const wildFaces of wildSplits(counts, isWild)) {
    const naturals = [...counts];
    for (const face of wildFaces) naturals[face]--;
    const found = new SetSearch(naturals, wildFaces.length, mustUseAll).run();
    if (!found) continue;
    if (!best || looseCount(found) < looseCount(best)) {
      best = { ...found, wildFaces };
    }
    if (looseCount(best) === 0) break;
  }
  return best;
}

/// A joker may also sit in a set as the card it is, so each way of splitting
/// the jokers between wild and natural is tried, most wild first.
function wildSplits(
  counts: number[],
  isWild: (face: Face) => boolean,
): Face[][] {
  let splits: Face[][] = [[]];
  for (let face = 0; face < FACES; face++) {
    if (counts[face] === 0 || !isWild(face)) continue;
    const grown: Face[][] = [];
    for (const split of splits) {
      for (let wild = counts[face]; wild >= 0; wild--) {
        grown.push([...split, ...new Array<Face>(wild).fill(face)]);
      }
    }
    splits = grown;
  }
  return splits
    .sort((first, second) => second.length - first.length)
    .slice(0, MOST_WILD_SPLITS);
}

interface Option {
  set: CardSet;
  wilds: number;
}

class SetSearch {
  private best: Arrangement | null = null;
  private nodes = 0;
  private readonly sets: CardSet[] = [];
  private readonly loose: Face[] = [];

  constructor(
    private readonly counts: number[],
    private wilds: number,
    private readonly mustUseAll: boolean,
  ) {}

  run(): Arrangement | null {
    this.step(0);
    return this.best;
  }

  private step(from: Face): void {
    if (this.cannotImprove()) return;
    const face = this.firstFace(from);
    if (face === FACES) {
      this.record();
      return;
    }
    for (const option of this.optionsFor(face)) {
      this.apply(option);
      this.step(face);
      this.undo(option);
    }
    if (!this.mustUseAll) this.leaveLoose(face);
  }

  private cannotImprove(): boolean {
    this.nodes++;
    if (this.nodes > NODE_BUDGET) return true;
    return this.best !== null && looseCount(this.best) <= this.loose.length;
  }

  private firstFace(from: Face): Face {
    let face = from;
    while (face < FACES && this.counts[face] === 0) face++;
    return face;
  }

  private apply(option: Option): void {
    take(this.counts, option.set.slots);
    this.wilds -= option.wilds;
    this.sets.push(option.set);
  }

  private undo(option: Option): void {
    this.sets.pop();
    this.wilds += option.wilds;
    putBack(this.counts, option.set.slots);
  }

  private leaveLoose(face: Face): void {
    this.counts[face]--;
    this.loose.push(face);
    this.step(face);
    this.loose.pop();
    this.counts[face]++;
  }

  private record(): void {
    const sets = this.sets.map((set) => ({ ...set, slots: [...set.slots] }));
    const looseWilds = spareWildsAfterGrowing(sets, this.wilds);
    if (this.mustUseAll && looseWilds > 0) return;
    const found = { sets, wildFaces: [], loose: [...this.loose], looseWilds };
    if (!this.best || looseCount(found) < looseCount(this.best)) {
      this.best = found;
    }
  }

  /// Every set here holds `face` as its lowest natural card, which is what
  /// keeps the search from finding the same grouping twice.
  private optionsFor(face: Face): Option[] {
    const options = [
      ...this.tunnelOptions(face),
      ...this.runOptions(face),
      ...this.tripletOptions(face),
    ];
    return options.sort((first, second) => first.wilds - second.wilds);
  }

  private tunnelOptions(face: Face): Option[] {
    return this.counts[face] >= SET_SIZE
      ? [{ set: tunnelOf(face), wilds: 0 }]
      : [];
  }

  private runOptions(face: Face): Option[] {
    const suit = suitOf(face);
    const rank = rankOf(face);
    const above = ranksBetween(rank + 1, Math.min(rank + 4, RANKS));
    const options = this.runsThrough(suit, rank, above);
    if (rank === ACE) {
      const below = ranksBetween(ACE_HIGH - 4, ACE_HIGH - 1);
      options.push(...this.runsThrough(suit, ACE_HIGH, below));
    }
    return options;
  }

  private runsThrough(suit: number, anchor: number, others: number[]): Option[] {
    const held = others.filter((rank) => this.counts[faceAt(suit, rank)] > 0);
    const options: Option[] = [];
    for (const chosen of subsetsOf(held)) {
      const ranks = [anchor, ...chosen];
      const low = Math.min(...ranks);
      const high = Math.max(...ranks);
      const span = high - low + 1;
      if (span > LONGEST_RUN_TRIED) continue;
      const length = Math.max(span, SET_SIZE);
      const wilds = length - ranks.length;
      if (wilds > this.wilds) continue;
      options.push({ set: runOf(suit, ranks, low, length), wilds });
    }
    return options;
  }

  private tripletOptions(face: Face): Option[] {
    const suit = suitOf(face);
    const rank = rankOf(face);
    const otherSuits = ranksBetween(0, SUITS - 1).filter(
      (other) => other !== suit && this.counts[faceAt(other, rank)] > 0,
    );
    const options: Option[] = [];
    for (const chosen of subsetsOf(otherSuits)) {
      const naturals = [suit, ...chosen].map((each) => faceAt(each, rank));
      if (naturals.length > LARGEST_TRIPLET) continue;
      if (naturals.length >= SET_SIZE) {
        options.push({ set: { kind: "triplet", slots: naturals }, wilds: 0 });
      } else if (naturals.length === SET_SIZE - 1 && this.wilds > 0) {
        const slots = [...naturals, WILD];
        options.push({ set: { kind: "triplet", slots }, wilds: 1 });
      }
    }
    return options;
  }
}

function ranksBetween(first: number, last: number): number[] {
  const ranks: number[] = [];
  for (let rank = first; rank <= last; rank++) ranks.push(rank);
  return ranks;
}

function subsetsOf(items: number[]): number[][] {
  let subsets: number[][] = [[]];
  for (const item of items) {
    subsets = [...subsets, ...subsets.map((subset) => [...subset, item])];
  }
  return subsets;
}

function runOf(
  suit: number,
  ranks: number[],
  low: number,
  length: number,
): CardSet {
  const slots: number[] = [];
  const span = Math.max(...ranks) - low + 1;
  for (let rank = low; rank < low + span; rank++) {
    slots.push(ranks.includes(rank) ? faceAt(suit, rank) : WILD);
  }
  while (slots.length < length) slots.push(WILD);
  return { kind: "run", slots };
}

/// Wilds the search had no need for join a run, widen a triplet, or make a
/// set of their own. Returns how many still have nowhere to go.
function spareWildsAfterGrowing(sets: CardSet[], spare: number): number {
  let left = spare;
  const run = sets.find((set) => set.kind === "run");
  if (run) {
    while (left > 0 && run.slots.length < RANKS) {
      run.slots.push(WILD);
      left--;
    }
  }
  for (const set of sets) {
    if (left === 0) break;
    if (set.kind === "triplet" && set.slots.length < LARGEST_TRIPLET) {
      set.slots.push(WILD);
      left--;
    }
  }
  if (left >= SET_SIZE) {
    sets.push({ kind: "wilds", slots: new Array<number>(left).fill(WILD) });
    left = 0;
  }
  return left;
}

/// Turns a grouping of faces back into the actual cards held.
export function dealInto(cards: Card[], arrangement: Arrangement): ArrangedCards {
  const held = new Map<Face, Card[]>();
  for (const card of cards) {
    const face = faceOf(card);
    held.set(face, [...(held.get(face) ?? []), card]);
  }
  const pull = (face: Face): Card => held.get(face)!.pop()!;
  const wilds = arrangement.wildFaces.map(pull);
  const groups = arrangement.sets.map((set) =>
    set.slots.map((slot) => (slot === WILD ? wilds.pop()! : pull(slot))),
  );
  const loose = [...arrangement.loose.map(pull), ...wilds];
  return { groups, loose };
}
