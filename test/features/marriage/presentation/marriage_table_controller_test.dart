import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';

import '../marriage_fakes.dart';

void main() {
  late FakeMarriageTable table;

  setUp(() => table = FakeMarriageTable());

  MarriageTableController controllerAt() {
    final controller = MarriageTableController(
      repository: table,
      guest: memoryGuest(name: 'Asha'),
      tableId: 'table1',
    );
    addTearDown(controller.dispose);
    return controller;
  }

  test('a guest with a seat gets their hand on entering', () async {
    final controller = controllerAt();

    await controller.enter();

    expect(controller.isSeated, isTrue);
    expect(controller.seat, 0);
  });

  test('a guest without a seat is asked to sit, then sits', () async {
    table.held = null;
    final controller = controllerAt();
    await controller.enter();
    expect(controller.isSeated, isFalse);
    expect(controller.notice, isNull);

    table.held = handView(seat: 1);
    await controller.sit('Binod');

    expect(table.asked, contains('sit Binod'));
    expect(controller.seat, 1);
    expect(controller.guestName, 'Binod');
  });

  test('whose move it is follows the table', () async {
    final controller = controllerAt();
    await controller.enter();

    table.views.add(tableView());
    await pumpEventQueue();
    expect(controller.mustDraw, isTrue);

    table.views.add(tableView(phase: 'discard'));
    await pumpEventQueue();
    expect(controller.mustDiscard, isTrue);

    table.views.add(tableView(turn: 1));
    await pumpEventQueue();
    expect(controller.isMyTurn, isFalse);
  });

  test('the selected card is the one thrown', () async {
    final controller = controllerAt();
    await controller.enter();

    controller.select(card('KD'));
    await controller.discardSelected();

    expect(table.asked, contains('discard K of diamonds'));
    expect(controller.selected, isNull);
  });

  test('tapping the selected card again lets go of it', () async {
    final controller = controllerAt();
    await controller.enter();

    controller
      ..select(card('KD'))
      ..select(card('KD'));

    expect(controller.selected, isNull);
  });

  test('a refused move is told to the player and keeps the hand', () async {
    final controller = controllerAt();
    await controller.enter();
    final before = controller.hand;

    table.refusal = 'It is not your turn.';
    await controller.drawFromStock();

    expect(controller.notice, 'It is not your turn.');
    expect(controller.hand, same(before));
    expect(controller.isBusy, isFalse);
  });

  test('a hand the table changed is fetched again', () async {
    final controller = controllerAt();
    await controller.enter();
    table.asked.clear();

    table.held = handView(handVersion: 2, loose: '2S 5S 9H');
    table.views.add(
      tableView(seats: [seatJson('Asha', handVersion: 2), seatJson('Maili')]),
    );
    await pumpEventQueue();

    expect(table.asked, ['hand']);
    expect(controller.hand!.handVersion, 2);
  });

  test('a hand the table changed during a move is fetched after it', () async {
    final controller = controllerAt();
    await controller.enter();
    table
      ..asked.clear()
      ..heldAfter['hand'] = handView(handVersion: 2)
      ..holdUp = Completer<void>();

    final drawing = controller.drawFromStock();
    table.views.add(
      tableView(seats: [seatJson('Asha', handVersion: 2), seatJson('Maili')]),
    );
    await pumpEventQueue();
    expect(table.asked, ['draw'], reason: 'one call at a time');

    table.holdUp!.complete();
    await drawing;

    expect(table.asked, ['draw', 'hand']);
    expect(controller.hand!.handVersion, 2);
  });

  test('a hand newer than the table has shown yet is kept', () async {
    table.held = handView(handVersion: 3);
    final controller = controllerAt();
    await controller.enter();
    table.asked.clear();

    table.views.add(
      tableView(seats: [seatJson('Asha', handVersion: 2), seatJson('Maili')]),
    );
    await pumpEventQueue();

    expect(table.asked, isEmpty);
  });

  /// Runs [check] on a controller that is at the table, on a device whose
  /// clock is [deviceAhead] of the test's, which is the table's own time. The
  /// test binding counts a running clock as a leak, so the controller is
  /// stopped before the test body ends.
  Future<void> atTable(
    WidgetTester tester,
    Future<void> Function(MarriageTableController controller) check, {
    Duration deviceAhead = Duration.zero,
  }) async {
    final controller = MarriageTableController(
      repository: table,
      guest: memoryGuest(name: 'Asha'),
      tableId: 'table1',
      now: () => tester.binding.clock.now().add(deviceAhead),
    );
    await controller.enter();
    try {
      await check(controller);
    } finally {
      controller.dispose();
    }
  }

  Iterable<String> nudges() => table.asked.where((ask) => ask == 'nudge');

  testWidgets('an overdue turn is nudged, and not over and over', (
    tester,
  ) async {
    await atTable(tester, (controller) async {
      final deadline = tester.binding.clock.now().add(
        const Duration(seconds: 10),
      );
      table.views.add(tableView(turn: 1, deadline: deadline));
      await tester.pump();
      expect(controller.secondsLeft.value, 10);

      await tester.pump(const Duration(seconds: 9));
      expect(nudges(), isEmpty);

      await tester.pump(const Duration(seconds: 6));
      expect(nudges(), hasLength(1));

      await tester.pump(const Duration(seconds: 5));
      expect(nudges(), hasLength(2));
    });
  });

  for (final deviceAhead in const [
    Duration(seconds: 90),
    Duration(seconds: -90),
  ]) {
    testWidgets("the countdown keeps the table's time on a device whose "
        'clock is ${deviceAhead.inSeconds}s off', (tester) async {
      table.held = handView(serverTime: tester.binding.clock.now());
      await atTable(deviceAhead: deviceAhead, tester, (controller) async {
        final deadline = tester.binding.clock.now().add(
          const Duration(seconds: 10),
        );
        table.views.add(tableView(turn: 1, deadline: deadline));
        await tester.pump();
        expect(controller.secondsLeft.value, 10);

        await tester.pump(const Duration(seconds: 9));
        expect(controller.secondsLeft.value, 1);
        expect(nudges(), isEmpty);

        await tester.pump(const Duration(seconds: 4));
        expect(nudges(), hasLength(1));
      });
    });
  }

  testWidgets('a hand that could not be fetched is asked for again', (
    tester,
  ) async {
    await atTable(tester, (controller) async {
      table
        ..asked.clear()
        ..isUnreachable = true
        ..views.add(
          tableView(
            seats: [seatJson('Asha', handVersion: 2), seatJson('Maili')],
          ),
        );
      await tester.pump();
      expect(table.asked, ['hand']);
      expect(controller.notice, isNotNull);

      table
        ..isUnreachable = false
        ..held = handView(handVersion: 2);
      await tester.pump(const Duration(seconds: 6));

      expect(table.asked, ['hand', 'hand']);
      expect(controller.hand!.handVersion, 2);
    });
  });

  testWidgets('nobody is nudged over their own slow turn', (tester) async {
    await atTable(tester, (_) async {
      table.views.add(tableView(deadline: tester.binding.clock.now()));
      await tester.pump(const Duration(seconds: 30));

      expect(nudges(), isEmpty);
    });
  });

  testWidgets('a browser without a seat does not nudge', (tester) async {
    table.held = null;
    await atTable(tester, (_) async {
      table.views.add(
        tableView(turn: 1, deadline: tester.binding.clock.now()),
      );
      await tester.pump(const Duration(seconds: 30));

      expect(nudges(), isEmpty);
    });
  });

  testWidgets('a guest who is away leaves the nudging to others', (
    tester,
  ) async {
    await atTable(tester, (_) async {
      table.views.add(
        tableView(
          turn: 1,
          deadline: tester.binding.clock.now(),
          seats: [seatJson('Asha', away: true), seatJson('Binod')],
        ),
      );
      await tester.pump(const Duration(seconds: 30));

      expect(nudges(), isEmpty);
    });
  });

  testWidgets('a turn the table is already playing is not nudged', (
    tester,
  ) async {
    await atTable(tester, (_) async {
      table.views.add(
        tableView(
          turn: 1,
          deadline: tester.binding.clock.now(),
          seats: [seatJson('Asha'), seatJson('Binod', away: true)],
        ),
      );
      await tester.pump(const Duration(seconds: 30));

      expect(nudges(), isEmpty);
    });
  });

  test('a table that is gone says so', () async {
    final controller = controllerAt();
    await controller.enter();

    table.views.addError(Exception('lost'));
    await pumpEventQueue();

    expect(controller.isGone, isTrue);
    expect(controller.notice, isNotNull);
  });
}
