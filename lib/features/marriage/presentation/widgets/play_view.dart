import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/card_cluster.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_button.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/hand_cards.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/moves_strip.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/seat_chip.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/table_piles.dart';

/// A round in play, from one seat: the others across the top, the piles in
/// the middle, this player's own cards and moves at the bottom.
class PlayView extends StatelessWidget {
  const PlayView({
    required this.controller,
    required this.table,
    required this.round,
    required this.hand,
    required this.width,
    super.key,
  });

  static const double _laidCardWidth = 30;

  final MarriageTableController controller;
  final TableView table;
  final RoundView round;
  final HandView hand;
  final double width;

  double get _cardWidth => switch (width) {
    < 420 => 42,
    < 760 => 50,
    _ => 60,
  };

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _others(context),
      const SizedBox(height: 10),
      MovesStrip(table: table, viewer: hand.seat),
      const SizedBox(height: 10),
      TablePiles(
        cardWidth: _cardWidth,
        stockCount: round.stockCount,
        discardTop: round.discardTop,
        tiplu: hand.tiplu,
        onDraw: _whenFree(controller.mustDraw, controller.drawFromStock),
        onTake: _whenFree(hand.canTakeDiscard, controller.takeDiscard),
      ),
      const SizedBox(height: 12),
      _status(),
      Text(
        'Your score ${signed(table.seats[hand.seat].score)}',
        style: const TextStyle(fontSize: 13, color: MarriageColors.onFeltMuted),
      ),
      const SizedBox(height: 12),
      if (table.seats[hand.seat].laid.isNotEmpty) ...[
        _LaidSets(
          sets: table.seats[hand.seat].laid,
          cardWidth: _laidCardWidth,
          jokers: controller.jokers,
        ),
        const SizedBox(height: 8),
      ],
      HandCards(
        cards: hand.cards,
        cardWidth: _cardWidth,
        jokers: controller.jokers,
        selected: controller.selected,
        justDrawn: hand.drawn,
        onTap: controller.select,
      ),
      const SizedBox(height: 8),
      _moves(),
    ],
  );

  VoidCallback? _whenFree(bool isAllowed, VoidCallback move) =>
      isAllowed && !controller.isBusy ? move : null;

  Widget _others(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final seat in _seatsAfterMine)
        SeatChip(
          seat: table.seats[seat],
          isTurn: round.turn == seat,
          isDealer: round.dealer == seat,
          onTap: table.seats[seat].laid.isEmpty
              ? null
              : () => _showLaid(context, table.seats[seat]),
        ),
    ],
  );

  Iterable<int> get _seatsAfterMine sync* {
    for (var step = 1; step < table.seats.length; step++) {
      yield (hand.seat + step) % table.seats.length;
    }
  }

  Future<void> _showLaid(BuildContext context, SeatView seat) =>
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: MarriageColors.feltDeep,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${seat.name} laid down',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MarriageColors.onFelt,
                  ),
                ),
                const SizedBox(height: 12),
                _LaidSets(
                  sets: seat.laid,
                  cardWidth: 40,
                  jokers: controller.jokers,
                ),
              ],
            ),
          ),
        ),
      );

  Widget _status() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: Text(
          _statusText,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: controller.isMyTurn
                ? MarriageColors.gold
                : MarriageColors.onFelt,
          ),
        ),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: controller.secondsLeft,
        builder: (context, seconds, _) => Text(
          '${seconds}s',
          style: const TextStyle(
            fontSize: 14,
            color: MarriageColors.onFeltMuted,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );

  String get _statusText {
    if (controller.isAway) return 'You were away, so the table played for you.';
    if (controller.mustDraw) {
      return hand.canTakeDiscard
          ? 'Your turn: draw from the stock or take the discard.'
          : 'Your turn: draw from the stock.';
    }
    if (controller.mustDiscard) {
      if (hand.canFinish) return 'Every card fits. You can finish.';
      if (hand.canSee) return 'You can see the tiplu, or throw a card.';
      return 'Tap a card, then throw it.';
    }
    return '${table.seats[round.turn].name} is playing.';
  }

  Widget _moves() {
    if (controller.isAway) {
      return FeltButton(
        label: "I'm back",
        isPrimary: true,
        onPressed: controller.isBusy ? null : controller.comeBack,
      );
    }
    final canThrow = controller.mustDiscard && controller.selected != null;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        if (hand.canSee)
          FeltButton(
            label: 'See the tiplu',
            isPrimary: true,
            onPressed: _whenFree(true, controller.see),
          ),
        if (hand.canFinish)
          FeltButton(
            label: 'Finish',
            isPrimary: true,
            onPressed: _whenFree(true, controller.finish),
          ),
        FeltButton(
          label: 'Throw',
          isPrimary: !hand.canSee && !hand.canFinish,
          onPressed: _whenFree(canThrow, controller.discardSelected),
        ),
      ],
    );
  }
}

class _LaidSets extends StatelessWidget {
  const _LaidSets({
    required this.sets,
    required this.cardWidth,
    required this.jokers,
  });

  final List<List<PlayingCard>> sets;
  final double cardWidth;
  final Jokers? jokers;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: cardWidth * 0.3,
    runSpacing: 6,
    children: [
      for (final cards in sets)
        CardCluster(cards: cards, cardWidth: cardWidth, jokers: jokers),
    ],
  );
}
