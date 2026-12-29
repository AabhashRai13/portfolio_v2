import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/suit_mark.dart';

/// One card, face up. Its rank and suit sit in the top-left corner so they
/// stay readable when the next card overlaps it.
class PlayingCardView extends StatelessWidget {
  const PlayingCardView({
    required this.card,
    required this.width,
    this.role,
    this.isMarked = false,
    super.key,
  });

  static const double heightPerWidth = 1.4;

  final PlayingCard card;
  final double width;

  /// Set for a joker the viewer is allowed to know about.
  final JokerRole? role;

  /// Rings the card: the one selected, or the one just drawn.
  final bool isMarked;

  static double heightFor(double width) => width * heightPerWidth;

  static double cornerFor(double width) => width * 0.1;

  @override
  Widget build(BuildContext context) {
    final ink = card.suit.isRed
        ? MarriageColors.redSuit
        : MarriageColors.blackSuit;
    return Semantics(
      label: role == null ? card.name : '${card.name}, ${role!.label}',
      excludeSemantics: true,
      child: CardShape(
        width: width,
        color: MarriageColors.cardFace,
        edge: isMarked ? MarriageColors.gold : MarriageColors.cardEdge,
        edgeWidth: isMarked ? 2.5 : 1,
        child: Stack(
          children: [
            Positioned(
              left: width * 0.08,
              top: width * 0.04,
              child: Column(
                children: [
                  Text(
                    card.rankLabel,
                    style: TextStyle(
                      fontSize: width * 0.34,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -width * 0.02,
                      color: ink,
                    ),
                  ),
                  SuitMark(suit: card.suit, size: width * 0.24),
                ],
              ),
            ),
            Positioned(
              right: width * 0.1,
              bottom: width * 0.1,
              child: SuitMark(suit: card.suit, size: width * 0.46),
            ),
            if (role != null) Positioned(top: 0, right: 0, child: _roleTag()),
          ],
        ),
      ),
    );
  }

  Widget _roleTag() => Container(
    padding: EdgeInsets.symmetric(horizontal: width * 0.07, vertical: 1),
    decoration: BoxDecoration(
      color: MarriageColors.gold,
      borderRadius: BorderRadius.only(
        topRight: Radius.circular(width * 0.1),
        bottomLeft: Radius.circular(width * 0.1),
      ),
    ),
    child: Text(
      role!.tag,
      style: TextStyle(
        fontSize: width * 0.2,
        fontWeight: FontWeight.w900,
        color: MarriageColors.onGold,
      ),
    ),
  );
}

/// A face-down card: the stock, or a tiplu not yet seen.
class CardBack extends StatelessWidget {
  const CardBack({required this.width, this.label, super.key});

  final double width;
  final String? label;

  @override
  Widget build(BuildContext context) => CardShape(
    width: width,
    color: MarriageColors.cardBack,
    edge: MarriageColors.cardEdge,
    child: Padding(
      padding: EdgeInsets.all(width * 0.1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: MarriageColors.cardBackLine),
          borderRadius: BorderRadius.circular(width * 0.06),
        ),
        child: Center(
          child: Text(
            label ?? '',
            style: TextStyle(
              fontSize: width * 0.3,
              fontWeight: FontWeight.w800,
              color: MarriageColors.cardBackLine,
            ),
          ),
        ),
      ),
    ),
  );
}

/// An empty place on the table where a card will lie.
class CardSlot extends StatelessWidget {
  const CardSlot({required this.width, super.key});

  final double width;

  @override
  Widget build(BuildContext context) => CardShape(
    width: width,
    color: Colors.transparent,
    edge: MarriageColors.feltLine,
    hasShadow: false,
    child: const SizedBox.expand(),
  );
}

class CardShape extends StatelessWidget {
  const CardShape({
    required this.width,
    required this.color,
    required this.edge,
    required this.child,
    this.edgeWidth = 1,
    this.hasShadow = true,
    super.key,
  });

  final double width;
  final Color color;
  final Color edge;
  final double edgeWidth;
  final bool hasShadow;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: PlayingCardView.heightFor(width),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(PlayingCardView.cornerFor(width)),
      border: Border.all(color: edge, width: edgeWidth),
      boxShadow: [
        if (hasShadow)
          const BoxShadow(
            color: Color(0x33000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
      ],
    ),
    child: child,
  );
}
