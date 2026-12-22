import 'package:flutter/widgets.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

/// How a level went: the score and, where it matters, the time it took.
class RunResult extends StatelessWidget {
  const RunResult(this.world, {this.showsTime = false, super.key});

  final GameWorld world;
  final bool showsTime;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _line('Score', '${world.score}'),
      if (showsTime) _line('Time', _minutesAndSeconds(world.elapsed)),
    ],
  );

  static Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: MergeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: SiteText.tagline(NeonPalette.steelEdge, size: 20)),
          Text(value, style: SiteText.tagline(NeonPalette.white, size: 30)),
        ],
      ),
    ),
  );

  static String _minutesAndSeconds(double elapsed) {
    final seconds = elapsed.floor();
    return '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
  }
}
