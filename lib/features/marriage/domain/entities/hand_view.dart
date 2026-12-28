import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';

typedef Json = Map<String, dynamic>;

List<PlayingCard> cardsFrom(Object? ids) => [
  for (final id in ids! as List<dynamic>) PlayingCard(id as int),
];

PlayingCard? cardOrNull(Object? id) =>
    id == null ? null : PlayingCard(id as int);

enum GroupKind { pure, tunnel, set, dublee }

class CardGroup {
  const CardGroup({required this.kind, required this.cards});

  factory CardGroup.fromJson(Json json) => CardGroup(
    kind: GroupKind.values.byName(json['kind'] as String),
    cards: cardsFrom(json['cards']),
  );

  final GroupKind kind;
  final List<PlayingCard> cards;
}

/// A hand as the server arranged it: the sets it found, then the rest.
class ArrangedCards {
  const ArrangedCards({required this.groups, required this.loose});

  factory ArrangedCards.fromJson(Json json) => ArrangedCards(
    groups: [
      for (final group in json['groups'] as List<dynamic>)
        CardGroup.fromJson(group as Json),
    ],
    loose: cardsFrom(json['loose']),
  );

  static const ArrangedCards empty = ArrangedCards(groups: [], loose: []);

  final List<CardGroup> groups;
  final List<PlayingCard> loose;

  int get count =>
      loose.length + groups.fold(0, (sum, group) => sum + group.cards.length);
}

/// What one seat alone is told: its cards and what it may do with them.
class HandView {
  const HandView({
    required this.seat,
    required this.handVersion,
    required this.cards,
    this.tiplu,
    this.drawn,
    this.taken,
    this.canTakeDiscard = false,
    this.canSee = false,
    this.canFinish = false,
    this.serverTime,
  });

  factory HandView.fromJson(Json json, {DateTime? serverTime}) {
    final inRound = json['inRound'] as bool;
    return HandView(
      serverTime: serverTime,
      seat: json['seat'] as int,
      handVersion: json['handVersion'] as int,
      cards: inRound ? ArrangedCards.fromJson(json) : ArrangedCards.empty,
      tiplu: cardOrNull(json['tiplu']),
      drawn: cardOrNull(json['drawn']),
      taken: cardOrNull(json['taken']),
      canTakeDiscard: json['canTakeDiscard'] as bool? ?? false,
      canSee: json['canSee'] as bool? ?? false,
      canFinish: json['canFinish'] as bool? ?? false,
    );
  }

  final int seat;
  final int handVersion;
  final ArrangedCards cards;
  final PlayingCard? tiplu;
  final PlayingCard? drawn;
  final PlayingCard? taken;
  final bool canTakeDiscard;
  final bool canSee;
  final bool canFinish;

  /// The table's own clock when it gave this answer, when it said.
  final DateTime? serverTime;

  bool get hasSeen => tiplu != null;
}
