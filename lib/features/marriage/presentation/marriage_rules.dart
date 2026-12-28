/// The rules as this table plays them, in the order a newcomer needs them.
const List<({String title, String body})> marriageRules = [
  (
    title: 'The cards',
    body:
        'Three decks, 21 cards each. One card is set aside face down: the '
        'tiplu. Nobody knows it yet.',
  ),
  (
    title: 'A turn',
    body:
        'Draw from the stock or take the top discard, then throw one card. '
        'You cannot throw back the card you just took.',
  ),
  (
    title: 'Seeing the tiplu',
    body:
        'After drawing, lay down three pure sets to see the tiplu. A pure '
        'set is three cards in a row of one suit, or a tunnel: three '
        'identical cards. Seven dublees (identical pairs) also see.',
  ),
  (
    title: 'Jokers',
    body:
        'Once you have seen, these stand in for any card: the tiplu, the '
        'poplu (one above it, same suit), the jhiplu (one below), the alter '
        '(same rank, other suit of the same colour) and every other card of '
        'the tiplu rank. A seen player cannot take a joker from the discard '
        'pile.',
  ),
  (
    title: 'Finishing',
    body:
        'After drawing, if all your cards but one fit into sets of three or '
        'more, you finish and throw the last one. A set is a run in one '
        'suit, three of a rank in different suits, or a tunnel. A dublee '
        'player finishes with an eighth dublee.',
  ),
  (
    title: 'When the stock runs out',
    body:
        'The discards under the top one are shuffled into a new stock, '
        'once. If that runs out too, the round is called off: nobody wins, '
        'and only maal is paid.',
  ),
  (
    title: 'Maal',
    body:
        'Tiplu 3, poplu 2, jhiplu 2, alter 5, a tunnel shown when seeing 5. '
        'Jhiplu, tiplu and poplu together are a marriage, worth 10.',
  ),
  (
    title: 'Points',
    body:
        'Everyone collects their maal from every other player. Then each '
        'loser pays the winner 3 if they had seen, 10 if not, and 5 more '
        'when the winner finished with dublees.',
  ),
  (
    title: 'Left out for now',
    body: 'Murder, kidnap, printed joker cards and double-maal bonuses.',
  ),
];
