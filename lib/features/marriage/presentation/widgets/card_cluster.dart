import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/playing_card_view.dart';

/// A few cards overlapping left to right, as held in a hand or laid in a set.
class CardCluster extends StatelessWidget {
  const CardCluster({
    required this.cards,
    required this.cardWidth,
    this.label,
    this.jokers,
    this.selected,
    this.justDrawn,
    this.onTap,
    super.key,
  });

  static const double _shownPerCard = 0.46;
  static const double _lift = 10;
  static const double _labelHeight = 14;

  final List<PlayingCard> cards;
  final double cardWidth;
  final String? label;
  final Jokers? jokers;
  final PlayingCard? selected;
  final PlayingCard? justDrawn;
  final ValueChanged<PlayingCard>? onTap;

  static double widthFor(int cards, double cardWidth) =>
      cardWidth + (cards - 1) * cardWidth * _shownPerCard;

  @override
  Widget build(BuildContext context) {
    final step = cardWidth * _shownPerCard;
    final canLift = onTap != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: widthFor(cards.length, cardWidth),
          height: PlayingCardView.heightFor(cardWidth) + (canLift ? _lift : 0),
          child: Stack(
            children: [
              for (final (index, card) in cards.indexed)
                AnimatedPositioned(
                  key: ValueKey(card.id),
                  duration: const Duration(milliseconds: 120),
                  left: index * step,
                  top: canLift && card != selected ? _lift : 0,
                  child: _card(card),
                ),
            ],
          ),
        ),
        if (label != null)
          SizedBox(
            height: _labelHeight,
            child: Text(
              label!.toUpperCase(),
              style: SiteText.label(MarriageColors.onFeltMuted, size: 9),
            ),
          ),
      ],
    );
  }

  Widget _card(PlayingCard card) {
    final view = PlayingCardView(
      card: card,
      width: cardWidth,
      role: jokers?.roleOf(card),
      isMarked: card == selected || card == justDrawn,
    );
    if (onTap == null) return view;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap!(card),
      child: MouseRegion(cursor: SystemMouseCursors.click, child: view),
    );
  }
}
