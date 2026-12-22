import 'package:flutter/widgets.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';

class HighScoresOverlay extends StatelessWidget {
  const HighScoresOverlay({required this.controller, super.key});

  static const int _dateColumn = 3;
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'High scores',
    children: [
      if (controller.highScores.isEmpty)
        Text(
          'No scores yet. Finish a run to set one.',
          style: SiteText.body(NeonPalette.ceramic, size: 16),
        )
      else
        _table(controller.highScores),
    ],
  );

  Widget _table(List<HighScore> scores) => Table(
    columnWidths: const {_dateColumn: IntrinsicColumnWidth()},
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    children: [
      TableRow(
        children: [
          for (final heading in const ['Rank', 'Score', 'Level', 'Date'])
            _cell(heading, NeonPalette.steelEdge, size: 15),
        ],
      ),
      for (final (index, score) in scores.indexed) _row(index + 1, score),
    ],
  );

  TableRow _row(int rank, HighScore score) {
    final isLastRun = score == controller.lastRun;
    final color = isLastRun ? NeonPalette.recess : NeonPalette.white;
    return TableRow(
      decoration: BoxDecoration(
        color: isLastRun ? NeonPalette.cyanCore : null,
        border: Border(
          top: BorderSide(color: NeonPalette.steel.withValues(alpha: 0.4)),
        ),
      ),
      children: [
        _cell(
          '$rank',
          color,
          semanticsLabel: isLastRun ? '$rank, your last run' : null,
        ),
        _cell('${score.score}', color),
        _cell('${score.levelReached}', color),
        _cell(_shortDate(score.achievedAt.toLocal()), color),
      ],
    );
  }

  static Widget _cell(
    String text,
    Color color, {
    double size = 16,
    String? semanticsLabel,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    child: Text(
      text,
      semanticsLabel: semanticsLabel,
      style: SiteText.tagline(color, size: size),
    ),
  );

  static String _shortDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';
}
