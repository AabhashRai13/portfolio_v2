import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/card_cluster.dart';

import '../marriage_fakes.dart';

void main() {
  const phoneCardWidth = 42.0;
  final hand = [card('2S'), card('5S'), card('9S'), card('KD')];

  Future<void> pumpCluster(
    WidgetTester tester, {
    ValueChanged<PlayingCard>? onTap,
    PlayingCard? selected,
    PlayingCard? justDrawn,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: CardCluster(
          cards: hand,
          cardWidth: phoneCardWidth,
          selected: selected,
          justDrawn: justDrawn,
          onTap: onTap,
        ),
      ),
    ),
  );

  double leftOf(WidgetTester tester, String name) =>
      tester.getTopLeft(find.bySemanticsLabel(name)).dx;

  testWidgets('a card to pick is a button that says when it is selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpCluster(
      tester,
      onTap: (_) {},
      selected: card('KD'),
      justDrawn: card('9S'),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('K of diamonds')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('9 of spades')),
      isSemantics(
        isButton: true,
        isSelected: false,
        value: 'just drawn',
      ),
    );
    handle.dispose();
  });

  testWidgets('a card is picked from the keyboard', (tester) async {
    final picked = <PlayingCard>[];
    await pumpCluster(tester, onTap: picked.add);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(picked, [card('5S')]);
  });

  testWidgets('on a phone every card to pick shows 24 px to tap', (
    tester,
  ) async {
    await pumpCluster(tester, onTap: (_) {});

    final shown = leftOf(tester, '5 of spades') - leftOf(tester, '2 of spades');
    expect(shown, greaterThanOrEqualTo(24));
  });

  testWidgets('cards laid down for show stay tightly overlapped', (
    tester,
  ) async {
    await pumpCluster(tester);

    final shown = leftOf(tester, '5 of spades') - leftOf(tester, '2 of spades');
    expect(shown, lessThan(24));
  });
}
