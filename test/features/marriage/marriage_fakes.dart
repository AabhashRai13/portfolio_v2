import 'dart:async';

import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_json_store.dart';

GuestStore memoryGuest({String name = ''}) {
  final storage = <String, String>{};
  return GuestStore(store: LocalJsonStore('guest', storage: () => storage))
    ..name = name;
}

/// Reads "7H" or "10S" as a first-deck card.
PlayingCard card(String name) {
  const ranks = [
    'A',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    'J',
    'Q',
    'K',
  ];
  final suit = 'SHDC'.indexOf(name[name.length - 1]);
  final rank = ranks.indexOf(name.substring(0, name.length - 1));
  return PlayingCard(suit * PlayingCard.ranks + rank);
}

List<int> ids(String names) => [
  for (final name in names.split(' ')) card(name).id,
];

Json seatJson(
  String name, {
  bool bot = false,
  bool away = false,
  bool joining = false,
  int handVersion = 1,
  int cards = 21,
  bool seen = false,
}) => {
  'name': name,
  'bot': bot,
  'away': away,
  'joining': joining,
  'score': 0,
  'handVersion': handVersion,
  'cards': cards,
  'seen': seen,
  'dublee': false,
  'laid': <dynamic>[],
};

TableView tableView({
  String status = 'playing',
  int turn = 0,
  String phase = 'draw',
  List<Json>? seats,
  List<Json> events = const [],
  DateTime? deadline,
  Json? result,
}) => TableView.fromJson({
  'id': 'table1',
  'status': status,
  'deadline': (deadline ?? DateTime(2030)).millisecondsSinceEpoch,
  'seats': seats ?? [seatJson('Asha'), seatJson('Maili', bot: true)],
  'round': status == 'playing'
      ? {
          'number': 1,
          'dealer': 1,
          'turn': turn,
          'phase': phase,
          'stock': 90,
          'discardTop': card('9C').id,
          'discards': 3,
        }
      : null,
  'events': events,
  'result': result,
});

HandView handView({
  int seat = 0,
  int handVersion = 1,
  String loose = '2S 5S 9H KD',
  String? drawn,
  bool canTakeDiscard = false,
  bool canSee = false,
  bool canFinish = false,
  DateTime? serverTime,
}) => HandView.fromJson(serverTime: serverTime, {
  'seat': seat,
  'handVersion': handVersion,
  'inRound': true,
  'groups': [
    {'kind': 'pure', 'cards': ids('4H 5H 6H')},
  ],
  'loose': ids(loose),
  'tiplu': null,
  'drawn': drawn == null ? null : card(drawn).id,
  'taken': null,
  'canTakeDiscard': canTakeDiscard,
  'canSee': canSee,
  'canFinish': canFinish,
});

/// What a guest holds who sat down mid-round: a seat and no cards.
HandView seatWithoutCards({int seat = 0, int handVersion = 1}) =>
    HandView.fromJson({
      'seat': seat,
      'handVersion': handVersion,
      'inRound': false,
    });

/// A table that answers from what the test set, and remembers what it was
/// asked.
class FakeMarriageTable implements MarriageTableRepository {
  final StreamController<TableView> views = StreamController<TableView>();
  final List<String> asked = [];

  /// Null means this guest has no seat.
  HandView? held = handView();

  /// Answers to particular requests, where they differ from [held].
  final Map<String, HandView> heldAfter = {};
  String? refusal;
  bool isUnreachable = false;

  /// Set to keep every answer back until it completes.
  Completer<void>? holdUp;
  String openedId = 'table1';

  @override
  Stream<TableView> watch(String tableId) => views.stream;

  @override
  Future<String> open({required String name, required int seats}) async {
    asked.add('open $name $seats');
    await holdUp?.future;
    return openedId;
  }

  @override
  Future<HandView> sit(String tableId, {required String name}) =>
      _answer('sit $name');

  @override
  Future<HandView> hand(String tableId) => _answer('hand');

  @override
  Future<HandView> resize(String tableId, {required int seats}) =>
      _answer('resize $seats');

  @override
  Future<HandView> freeSeat(String tableId, {required int seat}) =>
      _answer('free $seat');

  @override
  Future<HandView> startRound(String tableId) => _answer('start');

  @override
  Future<HandView> drawFromStock(String tableId) => _answer('draw');

  @override
  Future<HandView> takeDiscard(String tableId) => _answer('take');

  @override
  Future<HandView> discard(String tableId, PlayingCard card) =>
      _answer('discard ${card.name}');

  @override
  Future<HandView> see(String tableId) => _answer('see');

  @override
  Future<HandView> finish(String tableId) => _answer('finish');

  @override
  Future<void> leave(String tableId) async => asked.add('leave');

  @override
  Future<void> nudge(String tableId) async => asked.add('nudge');

  Future<HandView> _answer(String request) async {
    asked.add(request);
    await holdUp?.future;
    if (isUnreachable) throw const TableUnreachable();
    if (refusal case final String message) throw TableRefusal(message);
    final answer = heldAfter[request] ?? held;
    if (answer == null) {
      throw const TableRefusal('You are not sitting at this table.');
    }
    return answer;
  }
}
