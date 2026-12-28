import assert from "node:assert/strict";
import { test } from "node:test";
import { Card, FACES } from "../../src/marriage/cards";
import { Round, RuleError } from "../../src/marriage/round";
import { Request, TableStore, serve } from "../../src/marriage/service";
import { TURN_MS, Table, publicView } from "../../src/marriage/table";
import { seededRandom } from "./hands";

const ASHA = "asha-secret-key-000001";
const BINOD = "binod-secret-key-00002";
const STRANGER = "stranger-secret-key-03";

/// Keeps tables as text, as Firestore does, so nothing survives by reference.
class MemoryStore implements TableStore {
  private readonly saved = new Map<string, string>();

  async create(table: Table): Promise<void> {
    this.saved.set(table.id, JSON.stringify(table));
  }

  async update<T>(
    id: string,
    change: (table: Table) => { answer: T; changed: boolean },
  ): Promise<T> {
    const table = this.table(id);
    const { answer, changed } = change(table);
    if (changed) this.saved.set(id, JSON.stringify(table));
    return answer;
  }

  table(id: string): Table {
    return JSON.parse(this.saved.get(id)!) as Table;
  }

  put(table: Table): void {
    this.saved.set(table.id, JSON.stringify(table));
  }
}

interface Hand {
  seat: number;
  handVersion: number;
  inRound: boolean;
  groups: { cards: number[] }[];
  loose: number[];
  drawn: number | null;
  taken: number | null;
  canTakeDiscard: boolean;
  canSee: boolean;
  canFinish: boolean;
}

class Room {
  readonly store = new MemoryStore();
  readonly clock = { now: 1_000, random: seededRandom(42) };
  id = "";

  async open(size: number): Promise<void> {
    const made = (await this.ask(ASHA, "create", { name: "Asha", size })) as {
      tableId: string;
    };
    this.id = made.tableId;
  }

  async ask(token: string, op: string, more: Request = {}): Promise<unknown> {
    const request = { op, token, tableId: this.id, ...more };
    return serve(request, this.store, this.clock);
  }

  async hand(token: string, op: string, more: Request = {}): Promise<Hand> {
    return ((await this.ask(token, op, more)) as { hand: Hand }).hand;
  }

  get table(): Table {
    return this.store.table(this.id);
  }

  /// Arranges the saved table by hand, for cases a shuffle will not deal.
  rig(arrange: (table: Table) => void): void {
    const table = this.table;
    arrange(table);
    this.store.put(table);
  }

  /// Two guests at a two-seat table with the cards dealt: the tokens of the
  /// one to play first and of the one after.
  async dealtForTwo(): Promise<[string, string]> {
    await this.open(2);
    await this.ask(BINOD, "sit", { name: "Binod" });
    await this.ask(ASHA, "start");
    return this.view.round!.turn === 0 ? [ASHA, BINOD] : [BINOD, ASHA];
  }

  get view() {
    return publicView(this.table);
  }
}

const sizeOf = (hand: Hand): number =>
  hand.groups.flatMap((group) => group.cards).length + hand.loose.length;

/// Plays Asha's turns until the round is over, the table playing the rest.
async function playRoundOut(room: Room): Promise<void> {
  for (let turns = 0; room.view.status === "playing"; turns++) {
    assert.ok(turns < 500, "the round never ended");
    let hand = await room.hand(ASHA, "draw");
    if (hand.canSee) hand = await room.hand(ASHA, "see");
    if (hand.canFinish) {
      await room.ask(ASHA, "finish");
      return;
    }
    const spare = [...hand.loose, ...hand.groups.flatMap((g) => g.cards)];
    await room.ask(ASHA, "discard", { card: spare[0] });
  }
}

/// Swaps a card into a seat's hand from wherever the deal put it.
function giveCard(round: Round, seat: number, card: Card): void {
  const hand = round.hands[seat];
  const from = [round.stock, ...round.hands].find((pile) =>
    pile.includes(card),
  )!;
  from[from.indexOf(card)] = hand[0];
  hand[0] = card;
}

const sameFaceAs = (card: Card): Card =>
  card >= FACES ? card - FACES : card + FACES;

test("a guest opens a table and a second takes a bot's seat", async () => {
  const room = new Room();
  await room.open(3);
  assert.equal(room.view.status, "lobby");
  assert.deepEqual(
    room.view.seats.map((seat) => seat.bot),
    [false, true, true],
  );
  const binod = await room.hand(BINOD, "sit", { name: "  Binod  " });
  assert.equal(binod.seat, 1);
  assert.equal(room.view.seats[1].name, "Binod");
});

test("a returning guest gets the same seat back", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(BINOD, "sit", { name: "Binod" });
  const again = await room.hand(BINOD, "sit", { name: "Binod" });
  assert.equal(again.seat, 1);
  await assert.rejects(room.ask(STRANGER, "sit", { name: "Chirag" }), RuleError);
});

test("someone without a seat cannot play or peek", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "start");
  await assert.rejects(room.ask(STRANGER, "hand"), RuleError);
  await assert.rejects(room.ask(STRANGER, "draw"), RuleError);
});

test("the public view hides every hand, the stock and the tiplu", async () => {
  const room = new Room();
  await room.open(4);
  await room.ask(ASHA, "start");
  const view = room.view;
  assert.equal(view.result, null);
  assert.equal(typeof view.round!.stock, "number");
  const text = JSON.stringify(view);
  assert.ok(!text.includes("tiplu"));
  assert.ok(!text.includes("hands"));
  assert.ok(view.seats.every((seat) => seat.cards >= 21));
});

test("reading a hand does not change the table", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "start");
  const before = room.view.version;
  const hand = await room.hand(ASHA, "hand");
  assert.ok(sizeOf(hand) >= 21);
  assert.equal(room.view.version, before);
});

test("bots move as soon as a guest's turn ends", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(ASHA, "start");
  assert.equal(room.view.round!.turn, 0, "bots ahead of Asha already played");
  const drawn = await room.hand(ASHA, "draw");
  assert.equal(sizeOf(drawn), 22);
  await assert.rejects(room.ask(ASHA, "draw"), RuleError);
  const after = await room.hand(ASHA, "discard", { card: drawn.drawn! });
  assert.equal(sizeOf(after), 21);
  assert.equal(room.view.round!.turn, 0, "both bots played in the same call");
  assert.ok(room.view.events.some((event) => event.seat === 1));
});

test("an overdue turn is played for the guest, who is marked away", async () => {
  const room = new Room();
  const [first, second] = await room.dealtForTwo();
  const waitingOn = room.view.round!.turn;
  await room.ask(second, "nudge");
  assert.equal(room.view.round!.turn, waitingOn, "too early to nudge");
  room.clock.now += TURN_MS + 1;
  await room.ask(second, "nudge");
  assert.ok(room.view.seats[waitingOn].away);
  assert.notEqual(room.view.round!.turn, waitingOn);
  await room.ask(first, "sit", { name: "Back" });
  assert.ok(!room.view.seats[waitingOn].away);
});

test("a nudge needs a seat at the table", async () => {
  const room = new Room();
  await room.dealtForTwo();
  const waitingOn = room.view.round!.turn;
  room.clock.now += TURN_MS + 1;
  const keyless = { op: "nudge", tableId: room.id };
  await assert.rejects(serve(keyless, room.store, room.clock), RuleError);
  await assert.rejects(room.ask(STRANGER, "nudge"), RuleError);
  assert.equal(room.view.round!.turn, waitingOn);
  assert.ok(!room.view.seats[waitingOn].away);
});

test("a slow turn is not played at its own player's asking", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(ASHA, "start");
  const before = room.view.version;
  room.clock.now += TURN_MS + 1;
  await room.ask(ASHA, "nudge");
  assert.equal(room.view.version, before, "nothing was written");
  assert.ok(!room.view.seats[0].away);
});

test("a guest who is away cannot have the table play on", async () => {
  const room = new Room();
  const [first, second] = await room.dealtForTwo();
  room.clock.now += TURN_MS + 1;
  await room.ask(second, "nudge");
  const before = room.view.version;
  room.clock.now += TURN_MS + 1;
  await room.ask(first, "nudge");
  assert.equal(room.view.version, before, "nothing was written");
  assert.ok(room.view.seats.some((seat) => !seat.away));
});

test("a table with nobody watching waits", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "start");
  await room.ask(ASHA, "leave");
  assert.equal(room.view.status, "playing");
  assert.ok(room.view.seats.every((seat) => seat.bot));
});

test("the turn's clock restarts for a new turn and for nothing else", async () => {
  const room = new Room();
  const [first] = await room.dealtForTwo();
  const deadline = room.view.deadline;
  room.clock.now += TURN_MS - 1_000;
  await room.ask(first, "sit", { name: "Again" });
  assert.equal(room.view.deadline, deadline, "sitting down again is no move");
  await room.ask(first, "draw");
  assert.equal(room.view.deadline, room.clock.now + TURN_MS);
});

test("dealing the next round brings an away guest back", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(ASHA, "start");
  await room.ask(STRANGER, "sit", { name: "Chirag" });
  room.clock.now += TURN_MS + 1;
  await room.ask(STRANGER, "nudge");
  assert.ok(room.view.seats[0].away);
  await room.ask(ASHA, "start");
  assert.ok(!room.view.seats[0].away);
});

test("rounds play to the end and the scores sum to zero", async () => {
  const room = new Room();
  await room.open(4);
  for (let round = 1; round <= 3; round++) {
    await room.ask(ASHA, "start");
    await playRoundOut(room);
    const view = room.view;
    assert.equal(view.status, "roundOver");
    assert.equal(view.result!.round, round);
    assert.equal(
      view.seats.reduce((sum, seat) => sum + seat.score, 0),
      0,
    );
  }
});

test("seats change only before the first deal", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "resize", { size: 5 });
  assert.equal(room.view.seats.length, 5);
  await room.ask(BINOD, "sit", { name: "Binod" });
  await room.ask(ASHA, "resize", { size: 2 });
  assert.equal(room.view.seats.length, 2);
  await room.ask(ASHA, "start");
  await assert.rejects(room.ask(ASHA, "resize", { size: 3 }), RuleError);
});

test("the seats stay as they are while a result is showing", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "start");
  await playRoundOut(room);
  assert.equal(room.view.status, "roundOver");
  await assert.rejects(room.ask(ASHA, "resize", { size: 5 }), RuleError);
  assert.equal(room.view.result!.hands.length, room.view.seats.length);
});

test("a guest is told their hand changed when the turn reaches them", async () => {
  const room = new Room();
  const [first, second] = await room.dealtForTwo();
  const held = await room.hand(second, "hand");
  assert.equal(held.canTakeDiscard, false, "it is not their turn yet");

  const drawn = await room.hand(first, "draw");
  await room.ask(first, "discard", { card: drawn.drawn! });

  assert.ok(
    room.view.seats[held.seat].handVersion > held.handVersion,
    "the public view must say the held hand is out of date",
  );
  const fresh = await room.hand(second, "hand");
  assert.equal(fresh.canTakeDiscard, true);
  assert.equal(fresh.handVersion, room.view.seats[held.seat].handVersion);
  const taken = await room.hand(second, "take");
  assert.equal(taken.taken, drawn.drawn);
});

test("a seen guest is not offered a joker the guest before them threw", async () => {
  const room = new Room();
  const [first, second] = await room.dealtForTwo();
  const held = await room.hand(second, "hand");
  const thrower = room.view.round!.turn;
  let joker = -1;
  room.rig((table) => {
    const round = table.round!;
    joker = sameFaceAs(round.tiplu);
    round.seen[held.seat] = true;
    giveCard(round, thrower, joker);
  });

  await room.ask(first, "draw");
  await room.ask(first, "discard", { card: joker });

  assert.ok(room.view.seats[held.seat].handVersion > held.handVersion);
  const fresh = await room.hand(second, "hand");
  assert.equal(fresh.canTakeDiscard, false);
  await assert.rejects(room.ask(second, "take"), RuleError);
});

test("a newcomer mid-round watches a bot play on and is dealt in next", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(ASHA, "start");

  const watching = await room.hand(STRANGER, "sit", { name: "Chirag" });

  assert.equal(watching.seat, 1);
  assert.equal(watching.inRound, false, "a bot's cards are not handed over");
  assert.deepEqual(await room.hand(STRANGER, "hand"), watching);
  assert.ok(room.view.seats[1].joining);
  assert.equal(room.view.seats[1].name, "Chirag");
  await assert.rejects(room.ask(STRANGER, "draw"), RuleError);
  const drawn = await room.hand(ASHA, "draw");
  await room.ask(ASHA, "discard", { card: drawn.drawn! });
  assert.equal(room.view.round!.turn, 0, "the table still plays seat 1");

  await playRoundOut(room);
  assert.ok(!room.view.seats[1].joining);
  await room.ask(STRANGER, "start");
  const dealt = await room.hand(STRANGER, "hand");
  assert.ok(dealt.inRound);
  assert.ok(sizeOf(dealt) >= 21);
});

test("leaving and sitting again mid-round shows no second hand", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(BINOD, "sit", { name: "Binod" });
  await room.ask(ASHA, "start");

  await room.ask(BINOD, "leave");
  const back = await room.hand(BINOD, "sit", { name: "Binod" });

  assert.equal(back.inRound, false);
  assert.ok(room.view.seats[back.seat].joining);
});

test("with only a newcomer watching, the table plays the round out", async () => {
  const room = new Room();
  await room.open(3);
  await room.ask(ASHA, "start");
  await room.ask(STRANGER, "sit", { name: "Chirag" });

  room.clock.now += TURN_MS + 1;
  await room.ask(STRANGER, "nudge");

  assert.equal(room.view.status, "roundOver");
  assert.ok(room.view.seats[0].away);
  assert.ok(!room.view.seats[1].joining);
});

test("a newcomer at a full table takes the seat of a guest who is away", async () => {
  const room = new Room();
  const [first, second] = await room.dealtForTwo();
  await assert.rejects(room.ask(STRANGER, "sit", { name: "Chirag" }), RuleError);
  room.clock.now += TURN_MS + 1;
  await room.ask(second, "nudge");
  const gone = room.view.seats.findIndex((seat) => seat.away);

  const chirag = await room.hand(STRANGER, "sit", { name: "Chirag" });

  assert.equal(chirag.seat, gone);
  assert.equal(chirag.inRound, false);
  assert.equal(room.view.seats[gone].name, "Chirag");
  assert.ok(!room.view.seats[gone].away);
  await assert.rejects(room.ask(first, "hand"), RuleError);
});

test("before the deal a seated guest can free another guest's seat", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(BINOD, "sit", { name: "Binod" });

  await room.ask(ASHA, "free", { seat: 1 });

  assert.ok(room.view.seats[1].bot);
  await assert.rejects(room.ask(BINOD, "hand"), RuleError);
  const chirag = await room.hand(STRANGER, "sit", { name: "Chirag" });
  assert.equal(chirag.seat, 1);
  await assert.rejects(room.ask(ASHA, "free", { seat: 5 }), RuleError);
});

test("during a round only an away guest's seat can be freed", async () => {
  const room = new Room();
  const [, second] = await room.dealtForTwo();
  const slow = room.view.round!.turn;
  await assert.rejects(room.ask(second, "free", { seat: slow }), RuleError);
  room.clock.now += TURN_MS + 1;
  await room.ask(second, "nudge");

  await room.ask(second, "free", { seat: slow });

  assert.ok(room.view.seats[slow].bot);
  assert.equal(room.view.status, "playing");
  assert.equal(room.view.seats[slow].cards, 21, "the bot plays the cards on");
});

test("a round nobody finishes pays maal and nothing else", async () => {
  const room = new Room();
  await room.open(2);
  await room.ask(ASHA, "start");
  room.rig((table) => {
    const round = table.round!;
    round.discards.push(...round.stock.splice(1));
    round.reshuffled = true;
  });

  const drawn = await room.hand(ASHA, "draw");
  await room.ask(ASHA, "discard", { card: drawn.drawn! });

  const view = room.view;
  assert.equal(view.status, "roundOver");
  assert.equal(view.result!.winner, null);
  const maal = view.result!.maal;
  assert.deepEqual(view.result!.changes, [maal[0] - maal[1], maal[1] - maal[0]]);
});

test("every answer carries the table's own time", async () => {
  const room = new Room();
  const made = (await serve(
    { op: "create", token: ASHA, name: "Asha", size: 2 },
    room.store,
    room.clock,
  )) as { tableId: string; now: number };
  room.id = made.tableId;
  assert.equal(made.now, room.clock.now);
  room.clock.now += 5_000;
  for (const op of ["hand", "start", "nudge"]) {
    const answer = (await room.ask(ASHA, op)) as { now: number };
    assert.equal(answer.now, room.clock.now, op);
  }
});
