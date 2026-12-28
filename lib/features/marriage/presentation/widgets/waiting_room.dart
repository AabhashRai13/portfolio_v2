import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_button.dart';

/// Before the first deal: who is here, how many seats, and the link to share.
class WaitingRoom extends StatelessWidget {
  const WaitingRoom({
    required this.table,
    required this.mySeat,
    required this.link,
    required this.onCopyLink,
    required this.onResize,
    required this.onFreeSeat,
    required this.onDeal,
    super.key,
  });

  static const List<int> _sizes = [2, 3, 4, 5];

  final TableView table;
  final int mySeat;
  final String link;
  final VoidCallback onCopyLink;

  /// Null while a move is in flight, as are [onFreeSeat] and [onDeal].
  final ValueChanged<int>? onResize;

  /// Hands the seat of a guest who is not coming back to a bot.
  final ValueChanged<int>? onFreeSeat;
  final VoidCallback? onDeal;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Text(
        'Share this link. Whoever opens it sits down at your table.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, color: MarriageColors.onFelt),
      ),
      const SizedBox(height: 10),
      SelectableText(
        link,
        textAlign: TextAlign.center,
        style: SiteText.label(MarriageColors.gold),
      ),
      const SizedBox(height: 10),
      FeltButton(label: 'Copy the link', onPressed: onCopyLink),
      const SizedBox(height: 28),
      Text('SEATS', style: SiteText.label(MarriageColors.onFeltMuted)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final size in _sizes)
            ChoiceChip(
              label: Text('$size'),
              selected: table.seats.length == size,
              onSelected: onResize == null ? null : (_) => onResize!(size),
            ),
        ],
      ),
      const SizedBox(height: 16),
      for (final (index, seat) in table.seats.indexed) _seatLine(index, seat),
      const SizedBox(height: 24),
      FeltButton(label: 'Deal the cards', isPrimary: true, onPressed: onDeal),
      const SizedBox(height: 8),
      const Text(
        'Bots play the seats nobody takes.',
        style: TextStyle(fontSize: 13, color: MarriageColors.onFeltMuted),
      ),
    ],
  );

  Widget _seatLine(int index, SeatView seat) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(
            '${seat.name}  ·  ${_kind(index, seat)}',
            style: TextStyle(
              fontSize: 16,
              color: seat.isBot
                  ? MarriageColors.onFeltMuted
                  : MarriageColors.onFelt,
            ),
          ),
        ),
      ),
      if (!seat.isBot && index != mySeat)
        TextButton(
          onPressed: onFreeSeat == null ? null : () => onFreeSeat!(index),
          style: TextButton.styleFrom(foregroundColor: MarriageColors.gold),
          child: const Text('Free this seat'),
        ),
    ],
  );

  String _kind(int index, SeatView seat) {
    if (index == mySeat) return 'you';
    return seat.isBot ? 'bot, until someone sits here' : 'guest';
  }
}
