import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';

/// One guest's side of a table: what everyone sees, this guest's own hand,
/// and the moves they send.
class MarriageTableController extends ChangeNotifier {
  MarriageTableController({
    required MarriageTableRepository repository,
    required GuestStore guest,
    required this.tableId,
    DateTime Function() now = DateTime.now,
  }) : _repository = repository,
       _guest = guest,
       _now = now;

  static const Duration _tick = Duration(seconds: 1);
  static const Duration _graceBeforeNudging = Duration(seconds: 2);
  static const Duration _betweenRetries = Duration(seconds: 5);
  static const String _unreachable =
      'The table could not be reached. Check your connection.';

  final MarriageTableRepository _repository;
  final GuestStore _guest;
  final DateTime Function() _now;
  final String tableId;

  /// Whole seconds left of the current turn.
  final ValueNotifier<int> secondsLeft = ValueNotifier(0);

  TableView? table;
  HandView? hand;
  PlayingCard? selected;
  String? notice;
  bool isBusy = false;
  bool isGone = false;
  bool hasLookedForSeat = false;

  StreamSubscription<TableView>? _watching;
  Timer? _clock;
  DateTime? _lastNudge;
  DateTime? _lastHandFetch;
  bool _isDisposed = false;

  /// How far the table's clock is ahead of this device's, as of the table's
  /// last answer. The turn's deadline is in the table's time.
  Duration _tableAhead = Duration.zero;

  String get guestName => _guest.name;
  bool get isSeated => hand != null;
  int? get seat => hand?.seat;

  bool get isMyTurn {
    final round = table?.round;
    return round != null && round.turn == seat;
  }

  bool get mustDraw => isMyTurn && table!.round!.phase == TurnPhase.draw;
  bool get mustDiscard => isMyTurn && table!.round!.phase == TurnPhase.discard;
  bool get isAway => seat != null && (table?.seats[seat!].isAway ?? false);

  Jokers? get jokers {
    final tiplu = hand?.tiplu ?? table?.result?.tiplu;
    return tiplu == null ? null : Jokers(tiplu);
  }

  Future<void> enter() async {
    _watching = _repository.watch(tableId).listen(_onTable, onError: _onLost);
    _clock = Timer.periodic(_tick, (_) => _onTick());
    try {
      _hold(await _repository.hand(tableId));
    } on TableRefusal {
      hand = null;
    } on TableUnreachable {
      notice = _unreachable;
    }
    hasLookedForSeat = true;
    _changed();
  }

  Future<void> sit(String name) {
    _guest.name = name.trim();
    return _send(() => _repository.sit(tableId, name: name));
  }

  Future<void> comeBack() => sit(_guest.name);

  Future<void> freeSeat(int seat) =>
      _send(() => _repository.freeSeat(tableId, seat: seat));

  Future<void> resize(int seats) =>
      _send(() => _repository.resize(tableId, seats: seats));

  Future<void> startRound() => _send(() => _repository.startRound(tableId));

  Future<void> drawFromStock() =>
      _send(() => _repository.drawFromStock(tableId));

  Future<void> takeDiscard() => _send(() => _repository.takeDiscard(tableId));

  Future<void> see() => _send(() => _repository.see(tableId));

  Future<void> finish() => _send(() => _repository.finish(tableId));

  Future<void> discardSelected() async {
    final card = selected;
    if (card == null) return;
    await _send(() => _repository.discard(tableId, card));
  }

  Future<void> leave() async {
    await _send(() async {
      await _repository.leave(tableId);
      return null;
    });
  }

  void select(PlayingCard card) {
    selected = selected == card ? null : card;
    _changed();
  }

  void dismissNotice() {
    notice = null;
    _changed();
  }

  /// A table snapshot that lands while a move is in flight is not acted on
  /// then, so the hand is checked against it once the move is back.
  Future<void> _send(Future<HandView?> Function() move) async {
    await _ask(move);
    await _fetchHandIfStale();
  }

  Future<void> _ask(Future<HandView?> Function() move) async {
    if (isBusy) return;
    isBusy = true;
    notice = null;
    _changed();
    try {
      _hold(await move());
      selected = null;
    } on TableRefusal catch (refusal) {
      notice = refusal.message;
    } on TableUnreachable {
      notice = _unreachable;
    }
    isBusy = false;
    _changed();
  }

  void _hold(HandView? answer) {
    hand = answer;
    final tableTime = answer?.serverTime;
    if (tableTime != null) _tableAhead = tableTime.difference(_now());
  }

  void _onTable(TableView view) {
    if (_isDisposed) return;
    table = view;
    _onTick();
    _changed();
    unawaited(_fetchHandIfStale());
  }

  void _onLost(Object error) {
    isGone = true;
    notice = error is TableRefusal ? error.message : _unreachable;
    _changed();
  }

  /// The hand changes without this guest doing anything when cards are dealt,
  /// when the turn comes round to them, and when the table plays an overdue
  /// turn for them.
  Future<void> _fetchHandIfStale() async {
    if (!_isHandStale || isBusy) return;
    _lastHandFetch = _now();
    await _ask(() => _repository.hand(tableId));
  }

  /// An answer to a move can be ahead of the table as last shown, so only a
  /// table that is ahead of the hand makes the hand stale.
  bool get _isHandStale {
    final mine = seat;
    final view = table;
    if (mine == null || view == null || mine >= view.seats.length) return false;
    return view.seats[mine].handVersion > hand!.handVersion;
  }

  void _onTick() {
    if (_isHandStale && _isTimeToRetry(_lastHandFetch)) {
      unawaited(_fetchHandIfStale());
    }
    final view = table;
    if (view == null || !view.isPlaying) {
      secondsLeft.value = 0;
      return;
    }
    final left = view.deadline.difference(_now().add(_tableAhead));
    secondsLeft.value = left.isNegative
        ? 0
        : (left.inMilliseconds / Duration.millisecondsPerSecond).ceil();
    final isOverdue = left < -_graceBeforeNudging;
    if (isOverdue && _mayNudge(view)) unawaited(_nudge());
  }

  /// The table plays an overdue turn only when a guest who is here asks on
  /// another's behalf, so a slow turn of one's own is left alone.
  bool _mayNudge(TableView view) {
    final round = view.round;
    if (round == null || !isSeated || isMyTurn || isAway) return false;
    return !view.seats[round.turn].isAway;
  }

  bool _isTimeToRetry(DateTime? last) =>
      last == null || _now().difference(last) >= _betweenRetries;

  Future<void> _nudge() async {
    if (!_isTimeToRetry(_lastNudge)) return;
    _lastNudge = _now();
    try {
      await _repository.nudge(tableId);
    } on Exception {
      // Another browser at the table will ask, or this one asks again.
    }
  }

  void _changed() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_watching?.cancel());
    _clock?.cancel();
    secondsLeft.dispose();
    super.dispose();
  }
}
