import { Card, Random } from "./cards";
import { playTurn } from "./bot";
import { maalOf, settle } from "./maal";
import {
  ArrangedHand,
  Move,
  Round,
  RuleError,
  arrangedHand,
  cardsOf,
  deal,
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

export const SMALLEST_TABLE = 2;
export const LARGEST_TABLE = 5;
export const TURN_MS = 60_000;
const EVENTS_KEPT = 20;
const LONGEST_NAME = 16;
const BOT_NAMES = ["Jetha", "Maili", "Saila", "Kanchha", "Thuli"];

export type Status = "lobby" | "playing" | "roundOver";

export interface Clock {
  now: number;
  random: Random;
}

export interface Seat {
  name: string;
  bot: boolean;
  tokenHash: string | null;
  away: boolean;
  handVersion: number;
}

export interface TableEvent extends Move {
  seq: number;
}

export interface Result {
  round: number;
  winner: number | null;
  wonWithDublees: boolean;
  tiplu: Card;
  hands: ArrangedHand[];
  laid: Card[][][];
  maal: number[];
  changes: number[];
}

export interface Table {
  id: string;
  seats: Seat[];
  scores: number[];
  status: Status;
  round: Round | null;
  result: Result | null;
  events: TableEvent[];
  nextSeq: number;
  version: number;
  deadline: number;
  roundsPlayed: number;
}

export type Action =
  | { kind: "draw" | "take" | "see" | "finish" }
  | { kind: "discard"; card: Card };

export function openTable(
  id: string,
  name: string,
  tokenHash: string,
  size: number,
): Table {
  const table: Table = {
    id,
    seats: [],
    scores: [],
    status: "lobby",
    round: null,
    result: null,
    events: [],
    nextSeq: 1,
    version: 1,
    deadline: 0,
    roundsPlayed: 0,
  };
  setSize(table, size);
  seatGuest(table, 0, name, tokenHash);
  return table;
}

export function seatOf(table: Table, tokenHash: string): number {
  const seat = table.seats.findIndex((each) => each.tokenHash === tokenHash);
  if (seat < 0) throw new RuleError("You are not sitting at this table.");
  return seat;
}

/// Returning players get their own seat back; a newcomer takes over a bot's,
/// cards and all, even in the middle of a round.
export function sit(
  table: Table,
  name: string,
  tokenHash: string,
  clock: Clock,
): number {
  const own = table.seats.findIndex((each) => each.tokenHash === tokenHash);
  const seat = own >= 0 ? own : table.seats.findIndex((each) => each.bot);
  if (seat < 0) throw new RuleError("Every seat at this table is taken.");
  seatGuest(table, seat, name, tokenHash);
  advance(table, clock);
  return seat;
}

export function leave(table: Table, seat: number, clock: Clock): void {
  table.seats[seat] = botSeat(seat, table.seats[seat].handVersion + 1);
  advance(table, clock);
}

export function resize(table: Table, size: number): void {
  if (table.status === "playing") {
    throw new RuleError("Seats cannot change in the middle of a round.");
  }
  setSize(table, size);
  table.version++;
}

export function startRound(table: Table, clock: Clock): void {
  if (table.status === "playing") {
    throw new RuleError("A round is already being played.");
  }
  const players = table.seats.length;
  const dealer = table.roundsPlayed % players;
  table.round = deal(players, table.roundsPlayed + 1, dealer, clock.random);
  table.status = "playing";
  table.result = null;
  table.events = [];
  touchAllHands(table);
  advance(table, clock);
}

export function play(
  table: Table,
  seat: number,
  action: Action,
  clock: Clock,
): void {
  const round = roundInPlay(table);
  switch (action.kind) {
    case "draw":
      drawFromStock(round, seat);
      break;
    case "take":
      takeDiscard(round, seat);
      break;
    case "see":
      see(round, seat);
      break;
    case "finish":
      finish(round, seat);
      break;
    case "discard":
      discard(round, seat, action.card, clock.random);
      break;
  }
  table.seats[seat].away = false;
  table.seats[seat].handVersion++;
  advance(table, clock);
}

/// Anyone may ask for an overdue turn to be played. Returns whether it was.
export function nudge(table: Table, clock: Clock): boolean {
  const round = table.round;
  if (table.status !== "playing" || !round || clock.now < table.deadline) {
    return false;
  }
  table.seats[round.turn].away = true;
  advance(table, clock);
  return true;
}

export function publicView(table: Table) {
  const round = table.round;
  return {
    id: table.id,
    status: table.status,
    version: table.version,
    deadline: table.deadline,
    seats: table.seats.map((seat, index) => ({
      name: seat.name,
      bot: seat.bot,
      away: seat.away,
      score: table.scores[index],
      handVersion: seat.handVersion,
      cards: round ? round.hands[index].length : 0,
      seen: round ? round.seen[index] : false,
      dublee: round ? round.dublee[index] : false,
      laid: round ? round.laid[index] : [],
    })),
    round: round && {
      number: round.number,
      dealer: round.dealer,
      turn: round.turn,
      phase: round.phase,
      stock: round.stock.length,
      discardTop: topDiscard(round),
      discards: round.discards.length,
    },
    events: table.events,
    result: table.result,
  };
}

export function handView(table: Table, seat: number) {
  const round = table.round;
  const base = { seat, handVersion: table.seats[seat].handVersion };
  if (!round) return { ...base, inRound: false };
  const isMyDiscard = round.turn === seat && round.phase === "discard";
  return {
    ...base,
    inRound: true,
    ...arrangedHand(round, seat),
    tiplu: round.seen[seat] ? round.tiplu : null,
    drawn: round.turn === seat ? round.drawn : null,
    taken: round.turn === seat ? round.taken : null,
    canTakeDiscard: mayTakeDiscard(round, seat),
    canSee: isMyDiscard && seePlan(round, seat) !== null,
    canFinish: finishPlan(round, seat) !== null,
  };
}

function roundInPlay(table: Table): Round {
  if (table.status !== "playing" || !table.round) {
    throw new RuleError("No round is being played.");
  }
  return table.round;
}

function setSize(table: Table, size: number): void {
  if (
    !Number.isInteger(size) ||
    size < SMALLEST_TABLE ||
    size > LARGEST_TABLE
  ) {
    throw new RuleError("A table seats two to five players.");
  }
  if (table.seats.slice(size).some((seat) => !seat.bot)) {
    throw new RuleError("Someone is sitting in a seat that would go.");
  }
  table.seats.length = Math.min(table.seats.length, size);
  table.scores.length = table.seats.length;
  while (table.seats.length < size) {
    table.seats.push(botSeat(table.seats.length, 0));
    table.scores.push(0);
  }
}

function botSeat(seat: number, handVersion: number): Seat {
  return {
    name: BOT_NAMES[seat],
    bot: true,
    tokenHash: null,
    away: false,
    handVersion,
  };
}

function seatGuest(
  table: Table,
  seat: number,
  name: string,
  tokenHash: string,
): void {
  table.seats[seat] = {
    name: guestName(name),
    bot: false,
    tokenHash,
    away: false,
    handVersion: table.seats[seat].handVersion + 1,
  };
}

function guestName(name: string): string {
  const trimmed = name.trim().replace(/\s+/g, " ").slice(0, LONGEST_NAME);
  if (trimmed.length === 0) throw new RuleError("Tell the table your name.");
  return trimmed;
}

function touchAllHands(table: Table): void {
  for (const seat of table.seats) seat.handVersion++;
}

function advance(table: Table, clock: Clock): void {
  letOthersPlay(table, clock);
  recordMoves(table);
  if (table.round?.ending) conclude(table);
  table.deadline = clock.now + TURN_MS;
  table.version++;
}

/// Bots and away players move at once. With nobody at the table to watch, the
/// game waits instead of playing itself out.
function letOthersPlay(table: Table, clock: Clock): void {
  const round = table.round;
  if (!round || !table.seats.some(isPresent)) return;
  while (!round.ending && !isPresent(table.seats[round.turn])) {
    const seat = round.turn;
    playTurn(round, seat, clock.random);
    table.seats[seat].handVersion++;
  }
}

const isPresent = (seat: Seat): boolean => !seat.bot && !seat.away;

function recordMoves(table: Table): void {
  const round = table.round;
  if (!round) return;
  for (const move of round.moves) {
    table.events.push({ ...move, seq: table.nextSeq++ });
  }
  round.moves = [];
  table.events = table.events.slice(-EVENTS_KEPT);
}

function conclude(table: Table): void {
  const round = table.round!;
  const ending = round.ending!;
  const jokers = jokersOf(round);
  const maal = table.seats.map((_, seat) =>
    maalOf(cardsOf(round, seat), jokers, round.tunnelsShown[seat]),
  );
  const changes = settle({
    maal,
    seen: round.seen,
    winner: ending.winner,
    wonWithDublees: ending.wonWithDublees,
  });
  table.result = {
    round: round.number,
    winner: ending.winner,
    wonWithDublees: ending.wonWithDublees,
    tiplu: round.tiplu,
    hands: table.seats.map((_, seat) => revealedHand(round, seat)),
    laid: round.laid,
    maal,
    changes,
  };
  table.scores = table.scores.map((score, seat) => score + changes[seat]);
  table.status = "roundOver";
  table.roundsPlayed++;
  table.round = null;
  touchAllHands(table);
}

/// At the reveal every hand is grouped with the jokers known, seen or not.
function revealedHand(round: Round, seat: number): ArrangedHand {
  const everyoneSees = { ...round, seen: round.seen.map(() => true) };
  return arrangedHand(everyoneSees, seat);
}
