import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/card_cluster.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_button.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/playing_card_view.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/seat_chip.dart';

/// The reveal after a round: the tiplu, every hand face up, and the points.
class RoundResultView extends StatelessWidget {
  const RoundResultView({
    required this.table,
    required this.result,
    required this.onDeal,
    super.key,
  });

  static const double _cardWidth = 32;

  final TableView table;
  final RoundResult result;

  /// Null while a move is in flight.
  final VoidCallback? onDeal;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        _headline,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: MarriageColors.gold,
        ),
      ),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'The tiplu was',
            style: TextStyle(fontSize: 15, color: MarriageColors.onFelt),
          ),
          const SizedBox(width: 10),
          PlayingCardView(card: result.tiplu, width: 44),
        ],
      ),
      const SizedBox(height: 16),
      for (final seat in Iterable<int>.generate(table.seats.length))
        _SeatResult(
          name: table.seats[seat].name,
          isWinner: seat == result.winner,
          maal: result.maal[seat],
          change: result.changes[seat],
          total: table.seats[seat].score,
          laid: result.laid[seat],
          hand: result.hands[seat],
          jokers: Jokers(result.tiplu),
          cardWidth: _cardWidth,
        ),
      const SizedBox(height: 16),
      FeltButton(
        label: 'Deal the next round',
        isPrimary: true,
        onPressed: onDeal,
      ),
    ],
  );

  String get _headline {
    final winner = result.winner;
    if (winner == null) return 'The stock ran out. Nobody finished.';
    final how = result.wonWithDublees ? ' with dublees' : '';
    return '${table.seats[winner].name} finished round ${result.round}$how';
  }
}

class _SeatResult extends StatelessWidget {
  const _SeatResult({
    required this.name,
    required this.isWinner,
    required this.maal,
    required this.change,
    required this.total,
    required this.laid,
    required this.hand,
    required this.jokers,
    required this.cardWidth,
  });

  final String name;
  final bool isWinner;
  final int maal;
  final int change;
  final int total;
  final List<List<PlayingCard>> laid;
  final ArrangedCards hand;
  final Jokers jokers;
  final double cardWidth;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: MarriageColors.feltDeep,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isWinner ? MarriageColors.gold : MarriageColors.feltLine,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: MarriageColors.onFelt,
              ),
            ),
            _figure(
              laid.isEmpty ? 'not seen' : 'seen',
              MarriageColors.onFeltMuted,
            ),
            _figure('maal $maal', MarriageColors.onFeltMuted),
            _figure(
              '${signed(change)} this round',
              change < 0 ? MarriageColors.loss : MarriageColors.gain,
            ),
            _figure('total ${signed(total)}', MarriageColors.onFelt),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: cardWidth * 0.3,
          runSpacing: 6,
          children: [
            for (final cards in _everySet)
              CardCluster(cards: cards, cardWidth: cardWidth, jokers: jokers),
          ],
        ),
      ],
    ),
  );

  Iterable<List<PlayingCard>> get _everySet sync* {
    yield* laid;
    for (final group in hand.groups) {
      yield group.cards;
    }
    if (hand.loose.isNotEmpty) yield hand.loose;
  }

  Widget _figure(String text, Color color) => Text(
    text,
    style: TextStyle(fontSize: 14, color: color),
  );
}
