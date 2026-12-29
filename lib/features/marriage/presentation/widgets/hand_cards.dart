import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/hand_view.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/card_cluster.dart';

/// A whole hand: the sets the table found in it, then the rest suit by suit.
class HandCards extends StatelessWidget {
  const HandCards({
    required this.cards,
    required this.cardWidth,
    this.jokers,
    this.selected,
    this.justDrawn,
    this.onTap,
    super.key,
  });

  final ArrangedCards cards;
  final double cardWidth;
  final Jokers? jokers;
  final PlayingCard? selected;
  final PlayingCard? justDrawn;
  final ValueChanged<PlayingCard>? onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: cardWidth * 0.3,
    runSpacing: 6,
    children: [
      for (final group in cards.groups)
        _cluster(group.cards, _labels[group.kind]!),
      for (final suit in _looseBySuit) _cluster(suit, ''),
    ],
  );

  static const Map<GroupKind, String> _labels = {
    GroupKind.pure: 'Pure',
    GroupKind.tunnel: 'Tunnel',
    GroupKind.set: 'Set',
    GroupKind.dublee: 'Dublee',
  };

  Iterable<List<PlayingCard>> get _looseBySuit sync* {
    for (final suit in Suit.values) {
      final ofSuit = [
        for (final card in cards.loose)
          if (card.suit == suit) card,
      ];
      if (ofSuit.isNotEmpty) yield ofSuit;
    }
  }

  Widget _cluster(List<PlayingCard> cards, String label) => CardCluster(
    cards: cards,
    cardWidth: cardWidth,
    label: label,
    jokers: jokers,
    selected: selected,
    justDrawn: justDrawn,
    onTap: onTap,
  );
}
