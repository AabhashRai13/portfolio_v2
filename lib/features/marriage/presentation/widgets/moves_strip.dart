import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/playing_card_view.dart';

/// What the others did since this player last moved, oldest first.
class MovesStrip extends StatelessWidget {
  const MovesStrip({required this.table, required this.viewer, super.key});

  static const double _cardWidth = 24;

  final TableView table;
  final int viewer;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 14,
    runSpacing: 4,
    children: [for (final move in _sinceViewerMoved) _line(move)],
  );

  /// Plain draws are left out: the card count already tells them.
  Iterable<TableMove> get _sinceViewerMoved {
    final lastOwn = table.moves.lastIndexWhere((move) => move.seat == viewer);
    return table.moves
        .skip(lastOwn + 1)
        .where((move) => move.kind != MoveKind.draw);
  }

  Widget _line(TableMove move) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '${table.seats[move.seat].name} ${_verbs[move.kind]}',
        style: const TextStyle(fontSize: 13, color: MarriageColors.onFeltMuted),
      ),
      if (move.card case final PlayingCard card) ...[
        const SizedBox(width: 6),
        PlayingCardView(card: card, width: _cardWidth),
      ],
    ],
  );

  static const Map<MoveKind, String> _verbs = {
    MoveKind.draw: 'drew',
    MoveKind.take: 'took',
    MoveKind.discard: 'threw',
    MoveKind.see: 'saw the tiplu',
    MoveKind.finish: 'finished, throwing',
  };
}
