import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';

/// The table said no, in words meant for the player.
class TableRefusal implements Exception {
  const TableRefusal(this.message);

  final String message;
}

/// The table could not be reached.
class TableUnreachable implements Exception {
  const TableUnreachable();
}

abstract interface class MarriageTableRepository {
  Stream<TableView> watch(String tableId);

  /// Opens a table with the guest in its first seat and returns its id.
  Future<String> open({required String name, required int seats});

  /// Takes a free seat, or the guest's own seat back.
  Future<HandView> sit(String tableId, {required String name});

  /// Gives another guest's seat back to a bot.
  Future<HandView> freeSeat(String tableId, {required int seat});

  Future<HandView> hand(String tableId);
  Future<HandView> resize(String tableId, {required int seats});
  Future<HandView> startRound(String tableId);
  Future<HandView> drawFromStock(String tableId);
  Future<HandView> takeDiscard(String tableId);
  Future<HandView> discard(String tableId, PlayingCard card);
  Future<HandView> see(String tableId);
  Future<HandView> finish(String tableId);
  Future<void> leave(String tableId);

  /// Asks the table to play a turn that has run out of time.
  Future<void> nudge(String tableId);
}
