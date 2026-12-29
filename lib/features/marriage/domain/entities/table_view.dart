import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';

enum TableStatus { lobby, playing, roundOver }

enum TurnPhase { draw, discard }

enum MoveKind { draw, take, discard, see, finish }

List<List<PlayingCard>> _setsFrom(Object? sets) => [
  for (final cards in sets! as List<dynamic>) cardsFrom(cards),
];

class SeatView {
  const SeatView({
    required this.name,
    required this.isBot,
    required this.isAway,
    required this.isJoining,
    required this.score,
    required this.handVersion,
    required this.cardCount,
    required this.hasSeen,
    required this.laid,
  });

  factory SeatView.fromJson(Json json) => SeatView(
    name: json['name'] as String,
    isBot: json['bot'] as bool,
    isAway: json['away'] as bool,
    isJoining: json['joining'] as bool? ?? false,
    score: json['score'] as int,
    handVersion: json['handVersion'] as int,
    cardCount: json['cards'] as int,
    hasSeen: json['seen'] as bool,
    laid: _setsFrom(json['laid']),
  );

  final String name;
  final bool isBot;
  final bool isAway;

  /// Sat down mid-round: the table plays this seat until the next deal.
  final bool isJoining;
  final int score;
  final int handVersion;
  final int cardCount;
  final bool hasSeen;
  final List<List<PlayingCard>> laid;
}

class RoundView {
  const RoundView({
    required this.number,
    required this.dealer,
    required this.turn,
    required this.phase,
    required this.stockCount,
    required this.discardTop,
  });

  factory RoundView.fromJson(Json json) => RoundView(
    number: json['number'] as int,
    dealer: json['dealer'] as int,
    turn: json['turn'] as int,
    phase: TurnPhase.values.byName(json['phase'] as String),
    stockCount: json['stock'] as int,
    discardTop: cardOrNull(json['discardTop']),
  );

  final int number;
  final int dealer;
  final int turn;
  final TurnPhase phase;
  final int stockCount;
  final PlayingCard? discardTop;
}

class TableMove {
  const TableMove({
    required this.seq,
    required this.seat,
    required this.kind,
    this.card,
  });

  factory TableMove.fromJson(Json json) => TableMove(
    seq: json['seq'] as int,
    seat: json['seat'] as int,
    kind: MoveKind.values.byName(json['kind'] as String),
    card: cardOrNull(json['card']),
  );

  final int seq;
  final int seat;
  final MoveKind kind;
  final PlayingCard? card;
}

/// Everything turned face up once a round ends.
class RoundResult {
  const RoundResult({
    required this.round,
    required this.winner,
    required this.wonWithDublees,
    required this.tiplu,
    required this.hands,
    required this.laid,
    required this.maal,
    required this.changes,
  });

  factory RoundResult.fromJson(Json json) => RoundResult(
    round: json['round'] as int,
    winner: json['winner'] as int?,
    wonWithDublees: json['wonWithDublees'] as bool,
    tiplu: PlayingCard(json['tiplu'] as int),
    hands: [
      for (final hand in json['hands'] as List<dynamic>)
        ArrangedCards.fromJson(hand as Json),
    ],
    laid: [
      for (final sets in json['laid'] as List<dynamic>) _setsFrom(sets),
    ],
    maal: (json['maal'] as List<dynamic>).cast<int>(),
    changes: (json['changes'] as List<dynamic>).cast<int>(),
  );

  final int round;
  final int? winner;
  final bool wonWithDublees;
  final PlayingCard tiplu;
  final List<ArrangedCards> hands;
  final List<List<List<PlayingCard>>> laid;
  final List<int> maal;
  final List<int> changes;
}

/// What everyone at the table may know.
class TableView {
  const TableView({
    required this.id,
    required this.status,
    required this.deadline,
    required this.seats,
    required this.round,
    required this.moves,
    required this.result,
  });

  factory TableView.fromJson(Json json) => TableView(
    id: json['id'] as String,
    status: TableStatus.values.byName(json['status'] as String),
    deadline: DateTime.fromMillisecondsSinceEpoch(json['deadline'] as int),
    seats: [
      for (final seat in json['seats'] as List<dynamic>)
        SeatView.fromJson(seat as Json),
    ],
    round: json['round'] == null
        ? null
        : RoundView.fromJson(json['round'] as Json),
    moves: [
      for (final move in json['events'] as List<dynamic>)
        TableMove.fromJson(move as Json),
    ],
    result: json['result'] == null
        ? null
        : RoundResult.fromJson(json['result'] as Json),
  );

  final String id;
  final TableStatus status;
  final DateTime deadline;
  final List<SeatView> seats;
  final RoundView? round;
  final List<TableMove> moves;
  final RoundResult? result;

  bool get isPlaying => status == TableStatus.playing;
}
