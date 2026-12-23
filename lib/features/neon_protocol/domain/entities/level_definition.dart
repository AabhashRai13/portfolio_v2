import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';

enum LevelTheme {
  playground,
  corridors,
  frontYard;

  bool get isOutdoors => this != corridors;
}

/// Something to find before the way out opens.
class Errand {
  const Errand({
    required this.item,
    required this.objective,
    required this.reply,
  });

  final PickupType item;
  final String objective;

  /// Shown once the item is taken.
  final Message reply;
}

class LevelDefinition {
  const LevelDefinition({
    required this.name,
    required this.briefing,
    required this.errands,
    required this.debriefing,
    required this.exit,
    required this.theme,
    required this.rows,
  });

  final String name;
  final String briefing;
  final List<Errand> errands;
  final String debriefing;

  /// What the way out is called here.
  final String exit;
  final LevelTheme theme;
  final List<String> rows;
}
