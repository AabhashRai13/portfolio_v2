import { createHash, randomInt } from "node:crypto";
import { Random } from "./cards";
import { RuleError } from "./round";
import {
  Action,
  Clock,
  Table,
  freeSeat,
  handView,
  leave,
  nudge,
  openTable,
  play,
  resize,
  seatOf,
  sit,
  startRound,
} from "./table";

const ID_LETTERS = "abcdefghjkmnpqrstuvwxyz23456789";
const ID_LENGTH = 8;
const SHORTEST_TOKEN = 16;
const LONGEST_TOKEN = 128;
const RANDOM_STEPS = 2 ** 32;

export interface TableStore {
  create(table: Table): Promise<void>;
  /// Loads the table, lets `change` alter it, and saves it only when `change`
  /// says it did.
  update<T>(
    id: string,
    change: (table: Table) => { answer: T; changed: boolean },
  ): Promise<T>;
}

export interface Request {
  op?: unknown;
  tableId?: unknown;
  token?: unknown;
  name?: unknown;
  size?: unknown;
  card?: unknown;
  seat?: unknown;
}

export const fairRandom: Random = () => randomInt(RANDOM_STEPS) / RANDOM_STEPS;

/// Every answer says what time the table makes it, for a browser to count a
/// turn down by: its own clock may be minutes off.
export async function serve(
  request: Request,
  store: TableStore,
  clock: Clock,
): Promise<object> {
  return { ...(await answerTo(request, store, clock)), now: clock.now };
}

async function answerTo(
  request: Request,
  store: TableStore,
  clock: Clock,
): Promise<object> {
  if (request.op === "create") return create(request, store);
  const id = text(request.tableId, "tableId");
  return store.update(id, (table) => answer(request, table, clock));
}

async function create(request: Request, store: TableStore): Promise<object> {
  const table = openTable(
    newTableId(),
    text(request.name, "name"),
    hashOf(request.token),
    whole(request.size, "size"),
  );
  await store.create(table);
  return { tableId: table.id, hand: handView(table, 0) };
}

function answer(request: Request, table: Table, clock: Clock) {
  const tokenHash = hashOf(request.token);
  if (request.op === "sit") {
    const seat = sit(table, text(request.name, "name"), tokenHash, clock);
    return changedHand(table, seat);
  }
  const seat = seatOf(table, tokenHash);
  switch (request.op) {
    case "hand":
      return { answer: { hand: handView(table, seat) }, changed: false };
    case "nudge":
      return { answer: {}, changed: nudge(table, seat, clock) };
    case "leave":
      leave(table, seat, clock);
      return { answer: {}, changed: true };
    case "free":
      freeSeat(table, whole(request.seat, "seat"), clock);
      break;
    case "resize":
      resize(table, whole(request.size, "size"));
      break;
    case "start":
      startRound(table, seat, clock);
      break;
    default:
      play(table, seat, actionIn(request), clock);
  }
  return changedHand(table, seat);
}

function changedHand(table: Table, seat: number) {
  return { answer: { hand: handView(table, seat) }, changed: true };
}

function actionIn(request: Request): Action {
  switch (request.op) {
    case "draw":
    case "take":
    case "see":
    case "finish":
      return { kind: request.op };
    case "discard":
      return { kind: "discard", card: whole(request.card, "card") };
    default:
      throw new RuleError("The table does not know that move.");
  }
}

function newTableId(): string {
  return Array.from(
    { length: ID_LENGTH },
    () => ID_LETTERS[randomInt(ID_LETTERS.length)],
  ).join("");
}

function hashOf(token: unknown): string {
  const secret = text(token, "token");
  if (secret.length < SHORTEST_TOKEN || secret.length > LONGEST_TOKEN) {
    throw new RuleError("This browser has no seat key.");
  }
  return createHash("sha256").update(secret).digest("hex");
}

function text(value: unknown, field: string): string {
  if (typeof value === "string") return value;
  throw new RuleError(`Missing ${field}.`);
}

function whole(value: unknown, field: string): number {
  if (typeof value === "number" && Number.isInteger(value)) return value;
  throw new RuleError(`Missing ${field}.`);
}
