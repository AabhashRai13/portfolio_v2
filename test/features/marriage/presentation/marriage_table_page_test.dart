import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_table_page.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/playing_card_view.dart';

import '../../../helpers/site_test_harness.dart';
import '../marriage_fakes.dart';

void main() {
  late FakeMarriageTable table;

  late int controllersMade;

  setUp(() {
    table = FakeMarriageTable();
    controllersMade = 0;
  });

  MarriageTableController seatAt(String tableId) {
    controllersMade++;
    return MarriageTableController(
      repository: table,
      guest: memoryGuest(name: 'Asha'),
      tableId: tableId,
    );
  }

  Future<void> pumpTable(
    WidgetTester tester, {
    Size size = const Size(1200, 900),
  }) async {
    setViewSize(tester, size);
    await tester.pumpWidget(
      MaterialApp(
        theme: kLightTheme,
        home: MarriageTablePage(tableId: 'table1', controllerFor: seatAt),
      ),
    );
    await tester.pump();
  }

  Future<void> show(WidgetTester tester, TableView view) async {
    table.views.add(view);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a page the router builds again keeps its one controller', (
    tester,
  ) async {
    await pumpTable(tester);
    await show(tester, tableView(status: 'lobby'));

    await pumpTable(tester);

    expect(controllersMade, 1);
    expect(table.asked, ['hand']);
    expect(find.text('Deal the cards'), findsOneWidget);
  });

  testWidgets('a newcomer is asked for a name before sitting', (tester) async {
    table.held = null;
    await pumpTable(tester);
    await show(
      tester,
      tableView(
        status: 'lobby',
        seats: [seatJson('Binod'), seatJson('Maili', bot: true)],
      ),
    );

    expect(find.text("Binod's table"), findsOneWidget);
    table.held = handView(seat: 1);
    await tester.tap(find.text('Sit down'));
    await tester.pump();

    expect(table.asked, contains('sit Asha'));
  });

  testWidgets('a newcomer mid-round is told they are dealt in next', (
    tester,
  ) async {
    table.held = null;
    await pumpTable(tester);
    await show(tester, tableView());

    expect(find.textContaining('dealt in at the next deal'), findsOneWidget);
  });

  testWidgets('a guest who sat down mid-round watches without cards', (
    tester,
  ) async {
    table.held = seatWithoutCards(seat: 1);
    await pumpTable(tester);
    await show(
      tester,
      tableView(seats: [seatJson('Binod'), seatJson('Asha', joining: true)]),
    );

    expect(find.textContaining('plays the cards already in'), findsOneWidget);
    expect(find.textContaining('joins next deal'), findsOneWidget);
    expect(find.text('Throw'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a full table still seats a newcomer when a guest is away', (
    tester,
  ) async {
    table.held = null;
    await pumpTable(tester);
    await show(
      tester,
      tableView(seats: [seatJson('Binod'), seatJson('Chirag', away: true)]),
    );

    expect(find.text('Sit down'), findsOneWidget);
  });

  testWidgets('a full table tells a newcomer how a seat comes free', (
    tester,
  ) async {
    table.held = null;
    await pumpTable(tester);
    await show(
      tester,
      tableView(status: 'lobby', seats: [seatJson('Binod'), seatJson('Dev')]),
    );

    expect(find.text('Sit down'), findsNothing);
    expect(find.textContaining('can free one'), findsOneWidget);
  });

  testWidgets("the waiting room frees another guest's seat", (tester) async {
    await pumpTable(tester);
    await show(
      tester,
      tableView(
        status: 'lobby',
        seats: [seatJson('Asha'), seatJson('Binod'), seatJson('M', bot: true)],
      ),
    );

    expect(find.text('Free this seat'), findsOneWidget);
    await tester.tap(find.text('Free this seat'));
    await tester.pump();

    expect(table.asked, contains('free 1'));
  });

  testWidgets('the waiting room shares the link and deals', (tester) async {
    await pumpTable(tester);
    await show(tester, tableView(status: 'lobby'));

    expect(find.textContaining('/game/marriage/table1'), findsOneWidget);
    expect(find.text('Asha  ·  you'), findsOneWidget);

    await tester.tap(find.text('Deal the cards'));
    await tester.pump();
    expect(table.asked, contains('start'));
  });

  testWidgets('on my turn the stock draws a card', (tester) async {
    await pumpTable(tester);
    await show(tester, tableView());

    expect(find.textContaining('Your turn'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Draw from the stock'));
    await tester.pump();

    expect(table.asked, contains('draw'));
  });

  testWidgets('the discard can be taken once another guest has thrown', (
    tester,
  ) async {
    // The pile reads out its top card after its own label.
    final discardPile = find.bySemanticsLabel(RegExp('^Take the discard'));
    final seats = [seatJson('Asha'), seatJson('Binod')];
    await pumpTable(tester);
    await show(tester, tableView(turn: 1, seats: seats));
    expect(discardPile, findsNothing);

    table.heldAfter['hand'] = handView(handVersion: 2, canTakeDiscard: true);
    seats[0] = seatJson('Asha', handVersion: 2);
    await show(tester, tableView(seats: seats));

    expect(find.textContaining('or take the discard'), findsOneWidget);
    await tester.tap(discardPile);
    await tester.pump();
    expect(table.asked, containsAllInOrder(['hand', 'hand', 'take']));
  });

  testWidgets('a card is tapped and then thrown', (tester) async {
    table.held = handView(drawn: 'KD');
    await pumpTable(tester);
    await show(tester, tableView(phase: 'discard'));

    await tester.tap(find.bySemanticsLabel('K of diamonds'));
    await tester.pump();
    await tester.tap(find.text('Throw'));
    await tester.pump();

    expect(table.asked, contains('discard K of diamonds'));
  });

  testWidgets('while another plays, nothing of mine can be pressed', (
    tester,
  ) async {
    await pumpTable(tester);
    await show(tester, tableView(turn: 1));

    expect(find.text('Maili is playing.'), findsOneWidget);
    expect(find.bySemanticsLabel('Draw from the stock'), findsNothing);
    final throwing = find.widgetWithText(FilledButton, 'Throw');
    expect(tester.widget<FilledButton>(throwing).onPressed, isNull);
  });

  testWidgets('seeing is offered only when the table says it can be done', (
    tester,
  ) async {
    table.held = handView(canSee: true);
    await pumpTable(tester);
    await show(tester, tableView(phase: 'discard'));

    await tester.tap(find.text('See the tiplu'));
    await tester.pump();

    expect(table.asked, contains('see'));
  });

  testWidgets('a whole hand fits a phone without overflowing', (tester) async {
    table.held = handView(
      loose: '2S 5S 9S KS AH 9H JH 2D 6D 9D KD 3C 5C 8C 10C QC AC 7S',
    );
    await pumpTable(tester, size: const Size(360, 700));
    await show(tester, tableView(phase: 'discard'));

    expect(find.byType(PlayingCardView), findsAtLeastNWidgets(21));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reveal shows the winner and deals again', (tester) async {
    await pumpTable(tester);
    await show(
      tester,
      tableView(
        status: 'roundOver',
        result: {
          'round': 1,
          'winner': 1,
          'wonWithDublees': false,
          'tiplu': card('7H').id,
          'hands': [
            {
              'groups': <dynamic>[],
              'loose': ids('2S 5S'),
            },
            {'groups': <dynamic>[], 'loose': <dynamic>[]},
          ],
          'laid': [
            <dynamic>[],
            [ids('4H 5H 6H')],
          ],
          'maal': [0, 3],
          'changes': [-13, 13],
        },
      ),
    );

    expect(find.text('Maili finished round 1'), findsOneWidget);
    expect(find.text('+13 this round'), findsOneWidget);

    await tester.tap(find.text('Deal the next round'));
    await tester.pump();
    expect(table.asked, contains('start'));
  });
}
