import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/playing_card_view.dart';

/// The middle of the table: the stock, the discard pile and the tiplu.
class TablePiles extends StatelessWidget {
  const TablePiles({
    required this.cardWidth,
    required this.stockCount,
    required this.discardTop,
    required this.tiplu,
    this.onDraw,
    this.onTake,
    super.key,
  });

  final double cardWidth;
  final int stockCount;
  final PlayingCard? discardTop;

  /// Null until this player has seen it.
  final PlayingCard? tiplu;

  /// Null when drawing is not this player's move.
  final VoidCallback? onDraw;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Pile(
        label: 'Stock · $stockCount',
        semantics: 'Draw from the stock',
        onTap: onDraw,
        child: CardBack(width: cardWidth),
      ),
      SizedBox(width: cardWidth * 0.4),
      _Pile(
        label: 'Discard',
        semantics: 'Take the discard',
        onTap: onTake,
        child: discardTop == null
            ? CardSlot(width: cardWidth)
            : PlayingCardView(
                card: discardTop!,
                width: cardWidth,
                role: tiplu == null ? null : Jokers(tiplu!).roleOf(discardTop!),
              ),
      ),
      SizedBox(width: cardWidth * 0.9),
      _Pile(
        label: 'Tiplu',
        child: tiplu == null
            ? CardBack(width: cardWidth, label: '?')
            : PlayingCardView(card: tiplu!, width: cardWidth),
      ),
    ],
  );
}

class _Pile extends StatelessWidget {
  const _Pile({
    required this.label,
    required this.child,
    this.semantics,
    this.onTap,
  });

  static const double _ring = 3;

  final String label;
  final String? semantics;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final canTap = onTap != null;
    final pile = Container(
      padding: const EdgeInsets.all(_ring),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: canTap ? MarriageColors.gold : Colors.transparent,
          width: 2,
        ),
      ),
      child: child,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canTap)
          Semantics(
            button: true,
            label: semantics,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: pile,
            ),
          )
        else
          pile,
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: SiteText.label(MarriageColors.onFeltMuted, size: 10),
        ),
      ],
    );
  }
}
