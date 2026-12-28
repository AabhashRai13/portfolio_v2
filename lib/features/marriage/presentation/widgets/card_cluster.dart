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

  /// The least of a card that shows when it is there to be tapped, so a
  /// finger can find it on a phone.
  static const double _leastToTap = 24;
  static const double _lift = 10;
  static const double _labelHeight = 14;

  final List<PlayingCard> cards;
  final double cardWidth;
  final String? label;
  final Jokers? jokers;
  final PlayingCard? selected;
  final PlayingCard? justDrawn;
  final ValueChanged<PlayingCard>? onTap;

  double get _step {
    final overlapped = cardWidth * _shownPerCard;
    if (onTap == null || overlapped >= _leastToTap) return overlapped;
    return _leastToTap;
  }

  @override
  Widget build(BuildContext context) {
    final step = _step;
    final canLift = onTap != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: cardWidth + (cards.length - 1) * step,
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
    return _CardToPick(
      isSelected: card == selected,
      isJustDrawn: card == justDrawn,
      corner: PlayingCardView.cornerFor(cardWidth),
      onTap: () => onTap!(card),
      child: view,
    );
  }
}

/// A card in the hand that can be picked: by pointer, or from the keyboard
/// once it has focus. It tells a screen reader what its gold ring tells the
/// eye.
class _CardToPick extends StatefulWidget {
  const _CardToPick({
    required this.isSelected,
    required this.isJustDrawn,
    required this.corner,
    required this.onTap,
    required this.child,
  });

  final bool isSelected;
  final bool isJustDrawn;
  final double corner;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_CardToPick> createState() => _CardToPickState();
}

class _CardToPickState extends State<_CardToPick> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.isSelected,
    value: widget.isJustDrawn ? 'just drawn' : null,
    child: InkWell(
      onTap: widget.onTap,
      onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
      borderRadius: BorderRadius.circular(widget.corner),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.corner),
          border: _hasFocus
              ? Border.all(color: MarriageColors.cardFocus, width: 3)
              : null,
        ),
        child: widget.child,
      ),
    ),
  );
}
