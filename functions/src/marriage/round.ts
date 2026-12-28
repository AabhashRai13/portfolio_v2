import {
  Card,
  Face,
  Random,
  byFace,
  countFaces,
  faceOf,
  newDeck,
  shuffled,
} from "./cards";
import { Jokers, isJoker, jokersFor } from "./jokers";
import { Arrangement, arrange, dealInto, looseCount, pairCount, pureSets } from "./sets";

export const HAND_SIZE = 21;
const SETS_TO_SEE = 3;
const DUBLEES_TO_SEE = 7;
const DUBLEES_WORTH_CHASING = 5;

export class RuleError extends Error {}

export type Phase = "draw" | "discard";
export type MoveKind = "draw" | "take" | "discard" | "see" | "finish";
export type GroupKind = "pure" | "tunnel" | "set" | "dublee";

export interface Move {
  seat: number;
  kind: MoveKind;
  card?: Card;
}

export interface Ending {
  winner: number | null;
  wonWithDublees: boolean;
}

export interface Round {
  number: number;
  dealer: number;
  turn: number;
  phase: Phase;
  stock: Card[];
  discards: Card[];
  tiplu: Card;
  hands: Card[][];
  laid: Card[][][];
  seen: boolean[];
  dublee: boolean[];
  tunnelsShown: number[];
  taken: Card | null;
  drawn: Card | null;
  reshuffled: boolean;
  moves: Move[];
  ending: Ending | null;
}

export interface Group {
  kind: GroupKind;
  cards: Card[];
}

export interface SeePlan {
  groups: Group[];
  withDublees: boolean;
}

export interface FinishPlan {
  groups: Card[][];
  discard: Card;
}

export interface ArrangedHand {
  groups: Group[];
  loose: Card[];
}

export function deal(
  players: number,
  number: number,
  dealer: number,
  random: Random,
): Round {
  const deck = shuffled(newDeck(), random);
  const hands = Array.from({ length: players }, () =>
    deck.splice(0, HAND_SIZE).sort(byFace),
  );
  const tiplu = deck.pop()!;
  return {
    number,
    dealer,
    turn: (dealer + 1) % players,
    phase: "draw",
    stock: deck,
    discards: [],
    tiplu,
    hands,
    laid: hands.map(() => []),
    seen: hands.map(() => false),
    dublee: hands.map(() => false),
    tunnelsShown: hands.map(() => 0),
    taken: null,
    drawn: null,
    reshuffled: false,
    moves: [],
    ending: null,
  };
}

export const jokersOf = (round: Round): Jokers => jokersFor(faceOf(round.tiplu));

export const topDiscard = (round: Round): Card | null =>
  round.discards.at(-1) ?? null;

export function mayTakeDiscard(round: Round, seat: number): boolean {
  const top = topDiscard(round);
  if (top === null || round.turn !== seat || round.phase !== "draw") {
    return false;
  }
  return !(round.seen[seat] && isJoker(jokersOf(round), faceOf(top)));
}

export function drawFromStock(round: Round, seat: number): void {
  expectTurn(round, seat, "draw");
  pickUp(round, seat, round.stock.pop()!);
  round.moves.push({ seat, kind: "draw" });
}

export function takeDiscard(round: Round, seat: number): void {
  expectTurn(round, seat, "draw");
  if (topDiscard(round) === null) {
    throw new RuleError("There is nothing on the discard pile.");
  }
  if (!mayTakeDiscard(round, seat)) {
    throw new RuleError("A joker on the discard pile stays there.");
  }
  const card = round.discards.pop()!;
  pickUp(round, seat, card);
  round.taken = card;
  round.moves.push({ seat, kind: "take", card });
}

export function discard(
  round: Round,
  seat: number,
  card: Card,
  random: Random,
): void {
  expectTurn(round, seat, "discard");
  if (!round.hands[seat].includes(card)) {
    throw new RuleError("That card is not in your hand.");
  }
  if (card === round.taken) {
    throw new RuleError("You cannot throw back the card you just took.");
  }
  round.hands[seat] = without(round.hands[seat], [card]);
  round.discards.push(card);
  round.moves.push({ seat, kind: "discard", card });
  passTurn(round, random);
}

export function seePlan(round: Round, seat: number): SeePlan | null {
  if (round.seen[seat]) return null;
  const hand = round.hands[seat];
  const counts = countFaces(hand.map(faceOf));
  const pure = pureSets(counts);
  if (pure.length === SETS_TO_SEE) {
    const cards = dealInto(hand, asArrangement(pure)).groups;
    const groups = cards.map((group, index) => ({
      kind: pure[index].kind === "tunnel" ? "tunnel" : "pure",
      cards: group,
    })) satisfies Group[];
    return { groups, withDublees: false };
  }
  const dublees = dubleesIn(hand);
  if (dublees.length >= DUBLEES_TO_SEE) {
    return { groups: dublees.slice(0, DUBLEES_TO_SEE), withDublees: true };
  }
  return null;
}

export function see(round: Round, seat: number): void {
  expectTurn(round, seat, "discard");
  const plan = seePlan(round, seat);
  if (!plan) {
    throw new RuleError(
      "You need three pure sequences or tunnels, or seven dublees.",
    );
  }
  const shown = plan.groups.map((group) => group.cards);
  round.hands[seat] = without(round.hands[seat], shown.flat());
  round.laid[seat].push(...shown);
  round.seen[seat] = true;
  round.dublee[seat] = plan.withDublees;
  round.tunnelsShown[seat] = plan.groups.filter(
    (group) => group.kind === "tunnel",
  ).length;
  round.moves.push({ seat, kind: "see" });
}

export function finishPlan(round: Round, seat: number): FinishPlan | null {
  if (!round.seen[seat] || round.turn !== seat || round.phase !== "discard") {
    return null;
  }
  return round.dublee[seat]
    ? dubleeFinish(round, seat)
    : setsFinish(round, seat);
}

export function finish(round: Round, seat: number): void {
  expectTurn(round, seat, "discard");
  const plan = finishPlan(round, seat);
  if (!plan) throw new RuleError("Your cards do not all fit into sets yet.");
  round.laid[seat].push(...plan.groups);
  round.hands[seat] = without(round.hands[seat], [
    ...plan.groups.flat(),
    plan.discard,
  ]);
  round.discards.push(plan.discard);
  round.moves.push({ seat, kind: "finish", card: plan.discard });
  round.ending = { winner: seat, wonWithDublees: round.dublee[seat] };
}

export function arrangedHand(round: Round, seat: number): ArrangedHand {
  const hand = round.hands[seat];
  if (round.dublee[seat]) return inDublees(hand);
  if (round.seen[seat]) return inSets(hand, wildFor(round));
  return unseenHand(hand);
}

export function cardsOf(round: Round, seat: number): Card[] {
  return [...round.hands[seat], ...round.laid[seat].flat()];
}

function expectTurn(round: Round, seat: number, phase: Phase): void {
  if (round.ending) throw new RuleError("This round is over.");
  if (round.turn !== seat) throw new RuleError("It is not your turn.");
  if (round.phase === phase) return;
  throw new RuleError(
    phase === "draw" ? "You have already drawn." : "Draw a card first.",
  );
}

function pickUp(round: Round, seat: number, card: Card): void {
  round.hands[seat].push(card);
  round.drawn = card;
  round.phase = "discard";
}

function passTurn(round: Round, random: Random): void {
  round.turn = (round.turn + 1) % round.hands.length;
  round.phase = "draw";
  round.taken = null;
  round.drawn = null;
  if (round.stock.length === 0) refillStock(round, random);
  if (round.stock.length === 0) {
    round.ending = { winner: null, wonWithDublees: false };
  }
}

function refillStock(round: Round, random: Random): void {
  if (round.reshuffled) return;
  const top = round.discards.pop();
  round.stock = shuffled(round.discards, random);
  round.discards = top === undefined ? [] : [top];
  round.reshuffled = true;
}

function without(cards: Card[], gone: Card[]): Card[] {
  return cards.filter((card) => !gone.includes(card));
}

const wildFor = (round: Round) => {
  const jokers = jokersOf(round);
  return (face: Face) => isJoker(jokers, face);
};

const neverWild = () => false;

function asArrangement(sets: Arrangement["sets"]): Arrangement {
  return { sets, wildFaces: [], loose: [], looseWilds: 0 };
}

function dubleesIn(hand: Card[]): Group[] {
  const sorted = [...hand].sort(byFace);
  const dublees: Group[] = [];
  for (let index = 0; index + 1 < sorted.length; index++) {
    if (faceOf(sorted[index]) !== faceOf(sorted[index + 1])) continue;
    dublees.push({ kind: "dublee", cards: [sorted[index], sorted[index + 1]] });
    index++;
  }
  return dublees;
}

function dubleeFinish(round: Round, seat: number): FinishPlan | null {
  const hand = round.hands[seat];
  const eighth = dubleesIn(hand)[0];
  if (!eighth) return null;
  const spare = without(hand, eighth.cards).find(
    (card) => card !== round.taken,
  );
  if (spare === undefined) return null;
  return { groups: [eighth.cards], discard: spare };
}

function setsFinish(round: Round, seat: number): FinishPlan | null {
  const hand = round.hands[seat];
  const isWild = wildFor(round);
  const most = arrange(hand.map(faceOf), isWild);
  if (!most || looseCount(most) > 1) return null;
  if (looseCount(most) === 1) {
    const dealt = dealInto(hand, most);
    if (dealt.loose[0] !== round.taken) {
      return { groups: dealt.groups, discard: dealt.loose[0] };
    }
  }
  return finishByDroppingOne(hand, round.taken, isWild);
}

function finishByDroppingOne(
  hand: Card[],
  taken: Card | null,
  isWild: (face: Face) => boolean,
): FinishPlan | null {
  const tried = new Set<Face>();
  for (const card of hand) {
    if (card === taken || tried.has(faceOf(card))) continue;
    tried.add(faceOf(card));
    const rest = without(hand, [card]);
    const all = arrange(rest.map(faceOf), isWild, true);
    if (all) return { groups: dealInto(rest, all).groups, discard: card };
  }
  return null;
}

function inDublees(hand: Card[]): ArrangedHand {
  const groups = dubleesIn(hand);
  const paired = groups.flatMap((group) => group.cards);
  return { groups, loose: without(hand, paired).sort(byFace) };
}

function inSets(hand: Card[], isWild: (face: Face) => boolean): ArrangedHand {
  const most = arrange(hand.map(faceOf), isWild);
  if (!most) return { groups: [], loose: [...hand].sort(byFace) };
  const dealt = dealInto(hand, most);
  return {
    groups: dealt.groups.map((cards) => ({ kind: "set", cards })),
    loose: dealt.loose.sort(byFace),
  };
}

function unseenHand(hand: Card[]): ArrangedHand {
  const counts = countFaces(hand.map(faceOf));
  const pure = pureSets(counts);
  const isChasingDublees =
    pure.length < SETS_TO_SEE && pairCount(counts) >= DUBLEES_WORTH_CHASING;
  if (isChasingDublees) return inDublees(hand);
  const pureCards = dealInto(hand, asArrangement(pure)).groups;
  const pureGroups = pureCards.map((cards, index) => ({
    kind: pure[index].kind === "tunnel" ? "tunnel" : "pure",
    cards,
  })) satisfies Group[];
  const rest = inSets(without(hand, pureCards.flat()), neverWild);
  return { groups: [...pureGroups, ...rest.groups], loose: rest.loose };
}
