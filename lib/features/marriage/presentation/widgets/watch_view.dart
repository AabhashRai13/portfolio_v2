import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/moves_strip.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/seat_chip.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/table_piles.dart';

/// A round as seen by a guest who sat down in the middle of it: the table as
/// everyone sees it, and no hand, because the cards in the seat are not theirs.
class WatchView extends StatelessWidget {
  const WatchView({
    required this.table,
    required this.round,
    required this.seat,
    super.key,
  });

  static const double _cardWidth = 50;

  final TableView table;
  final RoundView round;
  final int seat;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, each) in table.seats.indexed)
            SeatChip(
              seat: each,
              isTurn: round.turn == index,
              isDealer: round.dealer == index,
            ),
        ],
      ),
      const SizedBox(height: 10),
      MovesStrip(table: table, viewer: seat),
      const SizedBox(height: 10),
      TablePiles(
        cardWidth: _cardWidth,
        stockCount: round.stockCount,
        discardTop: round.discardTop,
        tiplu: null,
      ),
      const SizedBox(height: 16),
      const Text(
        'You have a seat. The table plays the cards already in it, and you '
        'are dealt in at the next deal.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, color: MarriageColors.onFelt),
      ),
    ],
  );
}
