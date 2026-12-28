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
  /// Sat down in the middle of a round: the table plays the cards already in
  /// this seat, and the guest is dealt in at the next deal.
  joining: boolean;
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

/// Returning players get their own seat back. A newcomer takes a bot's, or
/// failing that the seat of a guest who is away. The cards in a seat in the
/// middle of a round are not handed over with it.
export function sit(
  table: Table,
  name: string,
  tokenHash: string,
  clock: Clock,
): number {
  const own = table.seats.findIndex((each) => each.tokenHash === tokenHash);
  const seat = own >= 0 ? own : seatToTake(table);
  advance(table, clock, () => {
    if (seat === own) welcomeBack(table.seats[seat], name);
    else seatGuest(table, seat, name, tokenHash);
  });
  return seat;
}

export function leave(table: Table, seat: number, clock: Clock): void {
  advance(table, clock, () => {
    table.seats[seat] = botSeat(seat, table.seats[seat].handVersion + 1);
  });
}

/// Gives a guest's seat back to a bot, for the others to do when its guest is
/// not coming back: any seat between rounds, an away one during a round.
export function freeSeat(table: Table, seat: number, clock: Clock): void {
  const guest = table.seats[seat];
  if (!guest || guest.bot) {
    throw new RuleError("Nobody is sitting in that seat.");
  }
  if (table.status === "playing" && !guest.away) {
    throw new RuleError("That player is still at the table.");
  }
  leave(table, seat, clock);
}

/// Once a round has been played its result is kept seat by seat, so the
/// seats are fixed from the first deal on.
export function resize(table: Table, size: number): void {
  if (table.status !== "lobby") {
    throw new RuleError("Seats can only change before the first deal.");
  }
  setSize(table, size);
  table.version++;
}

/// Whoever deals is at the table, whatever the last round made of them.
export function startRound(table: Table, dealtBy: number, clock: Clock): void {
  if (table.status === "playing") {
    throw new RuleError("A round is already being played.");
  }
  advance(table, clock, () => {
    table.seats[dealtBy].away = false;
    const players = table.seats.length;
    const dealer = table.roundsPlayed % players;
    table.round = deal(players, table.roundsPlayed + 1, dealer, clock.random);
    table.status = "playing";
    table.result = null;
    table.events = [];
    touchAllHands(table);
  });
}

export function play(
  table: Table,
  seat: number,
  action: Action,
  clock: Clock,
): void {
  const round = roundInPlay(table);
  if (table.seats[seat].joining) {
    throw new RuleError("You are dealt in at the next deal.");
  }
  advance(table, clock, () => {
    make(round, seat, action, clock.random);
    table.seats[seat].away = false;
    table.seats[seat].handVersion++;
  });
}

/// A guest who is at the table may ask for another's overdue turn to be
/// played. Returns whether it was.
export function nudge(table: Table, seat: number, clock: Clock): boolean {
  const round = table.round;
  if (table.status !== "playing" || !round || clock.now < table.deadline) {
    return false;
  }
  if (round.turn === seat || table.seats[seat].away) return false;
  advance(table, clock, () => {
    table.seats[round.turn].away = true;
  });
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
      joining: seat.joining,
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
  if (!round || table.seats[seat].joining) return { ...base, inRound: false };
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

function make(round: Round, seat: number, action: Action, random: Random): void {
  switch (action.kind) {
    case "draw":
      return drawFromStock(round, seat);
    case "take":
      return takeDiscard(round, seat);
    case "see":
      return see(round, seat);
    case "finish":
      return finish(round, seat);
    case "discard":
      return discard(round, seat, action.card, random);
  }
}

function seatToTake(table: Table): number {
  const bot = table.seats.findIndex((each) => each.bot);
  const seat = bot >= 0 ? bot : table.seats.findIndex((each) => each.away);
  if (seat < 0) throw new RuleError("Every seat at this table is taken.");
  return seat;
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
    joining: false,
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
    joining: table.status === "playing",
    handVersion: table.seats[seat].handVersion + 1,
  };
}

function welcomeBack(seat: Seat, name: string): void {
  seat.name = guestName(name);
  seat.away = false;
  seat.handVersion++;
}

function guestName(name: string): string {
  const trimmed = name.trim().replace(/\s+/g, " ").slice(0, LONGEST_NAME);
  if (trimmed.length === 0) throw new RuleError("Tell the table your name.");
  return trimmed;
}

function touchAllHands(table: Table): void {
  for (const seat of table.seats) seat.handVersion++;
}

/// Makes a change at the table, then everything that follows from it: the
/// turns nobody is here to play, the moves for all to read, the end of the
/// round, and word to whoever is now to move.
function advance(table: Table, clock: Clock, change: () => void): void {
  const before = awaitedMove(table);
  change();
  letOthersPlay(table, clock);
  recordMoves(table);
  if (table.round?.ending) conclude(table);
  if (awaitedMove(table) !== before) beginTurn(table, clock);
  table.version++;
}

/// Names the move the table is waiting for, so a new one can be told apart.
/// A guest back from being away is waited for afresh.
function awaitedMove(table: Table): string {
  const round = table.round;
  if (!round) return table.status;
  const isHere = isPresent(table.seats[round.turn]);
  return [round.number, round.turn, round.phase, isHere].join(" ");
}

/// Starts the clock on the move now awaited. What a seat may do on its turn
/// depends on the pile the seat before left it, so its hand is new to it even
/// when its cards are the same.
function beginTurn(table: Table, clock: Clock): void {
  table.deadline = clock.now + TURN_MS;
  const round = table.round;
  if (round) table.seats[round.turn].handVersion++;
}

/// Bots and away players move at once, and so do the cards in a seat whose
/// guest is waiting for the next deal. With nobody at the table to watch, the
/// game waits instead of playing itself out.
function letOthersPlay(table: Table, clock: Clock): void {
  const round = table.round;
  if (!round || !table.seats.some(isWatching)) return;
  while (!round.ending && !isPresent(table.seats[round.turn])) {
    const seat = round.turn;
    playTurn(round, seat, clock.random);
    table.seats[seat].handVersion++;
  }
}

const isWatching = (seat: Seat): boolean => !seat.bot && !seat.away;
const isPresent = (seat: Seat): boolean => isWatching(seat) && !seat.joining;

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
  for (const seat of table.seats) seat.joining = false;
  touchAllHands(table);
}

/// At the reveal every hand is grouped with the jokers known, seen or not.
function revealedHand(round: Round, seat: number): ArrangedHand {
  const everyoneSees = { ...round, seen: round.seen.map(() => true) };
  return arrangedHand(everyoneSees, seat);
}
