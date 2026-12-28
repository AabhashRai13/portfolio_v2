import 'package:flutter/foundation.dart';

enum Suit {
  spades,
  hearts,
  diamonds,
  clubs;

  bool get isRed => this == hearts || this == diamonds;

  Suit get sameColourPartner => Suit.values[Suit.values.length - 1 - index];
}

/// One of the 156 cards of three decks. The server numbers them, and the
/// number alone says which card it is.
@immutable
class PlayingCard {
  const PlayingCard(this.id);

  static const int ranks = 13;
  static const int faces = 52;
  static const List<String> _rankLabels = [
    'A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', //
  ];

  final int id;

  int get face => id % faces;
  Suit get suit => Suit.values[face ~/ ranks];
  int get rank => face % ranks + 1;
  String get rankLabel => _rankLabels[rank - 1];
  String get name => '$rankLabel of ${suit.name}';

  @override
  bool operator ==(Object other) => other is PlayingCard && other.id == id;

  @override
  int get hashCode => id;
}

enum JokerRole {
  tiplu('Tiplu', 'T'),
  poplu('Poplu', 'P'),
  jhiplu('Jhiplu', 'Jh'),
  alter('Alter', 'A'),
  joker('Joker', 'Jk');

  const JokerRole(this.label, this.tag);

  final String label;

  /// Short enough for a card's corner.
  final String tag;
}

/// What the tiplu makes of every other card, for showing a seen player
/// which of their cards are jokers.
@immutable
class Jokers {
  const Jokers(this.tiplu);

  final PlayingCard tiplu;

  JokerRole? roleOf(PlayingCard card) {
    final isTipluSuit = card.suit == tiplu.suit;
    if (card.rank == tiplu.rank) {
      if (isTipluSuit) return JokerRole.tiplu;
      return card.suit == tiplu.suit.sameColourPartner
          ? JokerRole.alter
          : JokerRole.joker;
    }
    if (!isTipluSuit) return null;
    if (card.rank == _wrapped(tiplu.rank + 1)) return JokerRole.poplu;
    if (card.rank == _wrapped(tiplu.rank - 1)) return JokerRole.jhiplu;
    return null;
  }

  static int _wrapped(int rank) => (rank - 1) % PlayingCard.ranks + 1;
}
