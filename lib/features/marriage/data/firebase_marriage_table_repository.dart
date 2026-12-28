import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';

/// Moves go to the `marriage` function, which referees them. What everyone
/// may see comes back through the table's Firestore document.
class FirebaseMarriageTableRepository implements MarriageTableRepository {
  FirebaseMarriageTableRepository({
    required FirebaseFunctions Function() functions,
    required FirebaseFirestore Function() firestore,
    required Future<void> Function() ready,
    required GuestStore guest,
  }) : _functions = functions,
       _firestore = firestore,
       _ready = ready,
       _guest = guest;

  static const String _function = 'marriage';
  static const String _tables = 'marriageTables';
  static const String _refusedCode = 'failed-precondition';

  // Resolved per call: Firebase may not be up when this is created.
  final FirebaseFunctions Function() _functions;
  final FirebaseFirestore Function() _firestore;
  final Future<void> Function() _ready;
  final GuestStore _guest;

  @override
  Stream<TableView> watch(String tableId) async* {
    await _ready();
    final snapshots = _firestore().collection(_tables).doc(tableId).snapshots();
    await for (final snapshot in snapshots) {
      final view = snapshot.data()?['view'] as String?;
      if (view == null) throw const TableRefusal('This table does not exist.');
      yield TableView.fromJson(jsonDecode(view) as Json);
    }
  }

  @override
  Future<String> open({required String name, required int seats}) async {
    final answer = await _ask('create', {'name': name, 'size': seats});
    return answer['tableId'] as String;
  }

  @override
  Future<HandView> sit(String tableId, {required String name}) =>
      _hand('sit', tableId, {'name': name});

  @override
  Future<HandView> freeSeat(String tableId, {required int seat}) =>
      _hand('free', tableId, {'seat': seat});

  @override
  Future<HandView> hand(String tableId) => _hand('hand', tableId);

  @override
  Future<HandView> resize(String tableId, {required int seats}) =>
      _hand('resize', tableId, {'size': seats});

  @override
  Future<HandView> startRound(String tableId) => _hand('start', tableId);

  @override
  Future<HandView> drawFromStock(String tableId) => _hand('draw', tableId);

  @override
  Future<HandView> takeDiscard(String tableId) => _hand('take', tableId);

  @override
  Future<HandView> discard(String tableId, PlayingCard card) =>
      _hand('discard', tableId, {'card': card.id});

  @override
  Future<HandView> see(String tableId) => _hand('see', tableId);

  @override
  Future<HandView> finish(String tableId) => _hand('finish', tableId);

  @override
  Future<void> leave(String tableId) => _ask('leave', {'tableId': tableId});

  @override
  Future<void> nudge(String tableId) => _ask('nudge', {'tableId': tableId});

  Future<HandView> _hand(
    String op,
    String tableId, [
    Json more = const {},
  ]) async {
    final answer = await _ask(op, {'tableId': tableId, ...more});
    return HandView.fromJson(
      _asJson(answer['hand']),
      serverTime: _timeOrNull(answer['now']),
    );
  }

  static DateTime? _timeOrNull(Object? millis) =>
      millis is int ? DateTime.fromMillisecondsSinceEpoch(millis) : null;

  Future<Json> _ask(String op, Json request) async {
    try {
      await _ready();
      final response = await _functions()
          .httpsCallable(_function)
          .call<Object?>({'op': op, 'token': _guest.key, ...request});
      return _asJson(response.data);
    } on FirebaseFunctionsException catch (error) {
      if (error.code == _refusedCode) {
        throw TableRefusal(error.message ?? 'The table refused that.');
      }
      throw const TableUnreachable();
    } on TableRefusal {
      rethrow;
    } on Object {
      throw const TableUnreachable();
    }
  }

  // The web plugin hands maps back loosely typed, however deep.
  static Json _asJson(Object? data) => jsonDecode(jsonEncode(data)) as Json;
}
