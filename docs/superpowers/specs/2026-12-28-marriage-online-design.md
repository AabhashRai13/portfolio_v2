# Marriage online: design

## Intent

An online Marriage table on the portfolio site at `/game/marriage`. Two people
open the same link, type a name and play as guests; bots take the empty seats.
It has to feel dependable where the store apps feel buggy, and the same Flutter
code should be able to ship later as a standalone app.

Aabhash handed over every design call. Everything below is Claude's call unless
marked otherwise. Aabhash's own: it lives on this site, it is online, guests
join from a shared link.

## Goals

- Create a table, share its link, sit down with only a name.
- 2 to 5 seats, bots in the empty ones, playable alone.
- The server deals and referees. A browser receives its own hand and nothing
  else that is hidden.
- A dropped player keeps the seat, is played for when the timer runs out, and
  returns from the same link.

## Non-goals for the first version

- Finding strangers to play with. The site has no crowd waiting.
- Money or stakes. Points only.
- Murder, kidnap, printed joker (man) cards, double and triple maal bonuses.
- Dragging cards into your own groups. The server arranges the hand.

## Rules as built

- Three 52-card decks, 156 cards. 21 cards each. One card is set aside face
  down as the tiplu. The rest is the stock. The discard pile starts empty.
- A turn: draw the top of the stock or take the top discard, then discard one.
- Pure sequence: three or more consecutive cards of one suit, no jokers. Ace
  is low or high (A-2-3, Q-K-A), never both (K-A-2).
- Tunnel: three identical cards (same rank and suit).
- Seeing: after drawing, a player who holds three pure sequences or tunnels may
  lay those nine cards down and is shown the tiplu. A player who holds seven
  dublees (pairs of identical cards) may see with those instead.
- Once seen, jokers are wild: the tiplu, poplu (one rank up, same suit),
  jhiplu (one rank down, same suit), alter (same rank, other suit of the same
  colour) and every other card of the tiplu's rank.
- A seen player may not take a joker from the discard pile.
- Finishing: after drawing, a seen player whose remaining cards split into
  sets of three or more with one card left to discard ends the round. A set is
  a sequence (jokers allowed), a triplet of one rank in different suits (jokers
  allowed) or a tunnel. A dublee player finishes with eight dublees.
- Maal: tiplu 3, poplu 2, jhiplu 2, alter 5, a tunnel shown when seeing 5.
  Jhiplu, tiplu and poplu of the tiplu's suit held together are a marriage,
  worth 10 for the three instead of 7. Everyone's maal counts, seen or not.
- Settling: every player collects their maal from every other player. Then each
  loser pays the winner 3 if seen, 10 if unseen, and 5 more if the winner
  finished with dublees. Scores sum to zero.
- If the stock runs out, the discard pile under its top card is shuffled back
  in. If there is still nothing to draw, the round ends with maal settled and
  no winner.

## Approaches

1. **Server referee on Cloud Functions, state in Firestore (chosen).** One
   callable takes every action, runs the rules in a transaction, and writes a
   public table document that browsers listen to. Nothing hidden ever reaches a
   browser. Costs a round trip per move.
2. **The table creator's browser referees.** No server code, but that browser
   holds every hand and the game dies when its tab closes.
3. **A dedicated realtime server.** Fastest moves, but it leaves the Firebase
   and Hostinger setup the site already runs on.

## How it is built

- `functions/src/marriage/`: the rules as pure TypeScript (cards, sets, the
  hand solver, maal, settling, bots, the round state machine), with a thin
  Firestore layer on top. One callable, `marriage`, with an `op` field so a
  single warm instance serves every move.
- Firestore: `marriageTables/{id}` is the public view. Anyone holding the id
  may read it; nobody may list or write. `marriageTables/{id}/private/state`
  holds the stock, the tiplu and every hand, readable only by the server.
- Guests: the browser keeps one random secret. The server stores its hash
  against the seat. No sign-in product is added. A player's hand comes
  back from the callable: from their own actions, and from a fetch when the
  public view says their hand changed.
- The server arranges each hand into sets and tells the player whether they
  can see or finish, so the client carries no rules.
- Bots move inside the same call as the human move before them. The public
  view carries the recent moves so the client can show them in order.
- A turn has a deadline. Any seated browser may ask the server to play an
  overdue turn; the server checks the clock itself.
- Client: `lib/features/marriage/`, plain Flutter widgets, cards drawn in
  code. `/game` becomes a shelf listing Bunk and Marriage.

## Testing

- Rules: unit tests plus whole rounds played by bots, checking that no card is
  ever lost or duplicated and that scores sum to zero. `npm test` in
  `functions/`.
- Client: the table controller, the table page at desktop and phone sizes, and
  the routes. `flutter test test/features/marriage test/app/router`.
- End to end: the Firebase emulators, a browser at the table, and a second
  guest joining and playing through the function.

## Running it locally

The emulators need Java; Android Studio's bundled runtime does.

```bash
cd functions && npm ci && npm run build
```

```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" npx firebase-tools emulators:start --only functions,firestore --project aabhash-portfolio-blog
```

```bash
flutter run -d chrome --dart-define=FIREBASE_EMULATORS=true
```

The function skips App Check under the emulator and enforces it when
deployed, like the newsletter function.

## Going live

```bash
firebase deploy --only functions:marriage,firestore:rules
```

Then merge to `main`; CI publishes the site. Optional: a Firestore TTL policy
on the `expiresAt` field of the `marriageTables` and `private` collection
groups clears tables a week after their last move.

## Needs Aabhash

- Sign in to Firebase and run the deploy above.
- Merge the pull request.
- His wife's verdict on the rules, and on how strong the bots are.
