import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';

/// Another player as seen across the table: who, how many cards, the score.
class SeatChip extends StatelessWidget {
  const SeatChip({
    required this.seat,
    required this.isTurn,
    required this.isDealer,
    this.onTap,
    super.key,
  });

  final SeatView seat;
  final bool isTurn;
  final bool isDealer;

  /// Opens the sets this player has laid down, once there are any.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: MarriageColors.feltDeep,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: isTurn ? MarriageColors.gold : MarriageColors.feltLine,
        width: isTurn ? 2 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              seat.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: MarriageColors.onFelt,
              ),
            ),
            Text(
              _details,
              style: const TextStyle(
                fontSize: 12,
                color: MarriageColors.onFeltMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String get _details => [
    '${seat.cardCount} cards',
    if (seat.hasSeen) 'seen',
    if (isDealer) 'dealer',
    if (seat.isAway) 'away',
    if (seat.isJoining) 'joins next deal',
    if (seat.isBot) 'bot',
    signed(seat.score),
  ].join(' · ');
}

String signed(int points) => points > 0 ? '+$points' : '$points';
