import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';

typedef Cell = ({int x, int y});

/// The stops of a patrol, in order and then from the first again.
typedef Round = List<Cell>;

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
    this.title,
  });

  final PickupType item;
  final String objective;

  /// The objective in a few words, where there is no room for all of it.
  final String? title;

  /// Shown once the item is taken.
  final Message reply;
}

/// A second way out, for whoever finds what opens it. It spares him one of
/// the errands.
class BackWay {
  const BackWay({
    required this.exit,
    required this.opener,
    required this.insteadOf,
    required this.reply,
  });

  /// What it is called.
  final String exit;
  final PickupType opener;

  /// The errand's item that is not needed to leave by it.
  final PickupType insteadOf;

  /// Shown once the opener is taken.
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
    this.areas = const [],
    this.dressing = LevelDressing.none,
    this.parSeconds = 240,
    this.detention,
    this.rounds = const {},
    this.firstStops = const {},
    this.opening,
    this.backWay,
    this.keepers = const {},
  });

  final String name;
  final String briefing;
  final List<Errand> errands;
  final String debriefing;

  /// What the way out is called here.
  final String exit;
  final LevelTheme theme;
  final List<String> rows;

  /// Where they overlap, the first one counts.
  final List<LevelArea> areas;
  final LevelDressing dressing;

  /// The slowest time that still earns an A.
  final double parSeconds;

  /// The cell that a teacher marches the player to. Where a level has none,
  /// being caught by one ends it.
  final Cell? detention;

  /// Each hunter walks one of his, picked anew for every attempt. One who has
  /// none wanders about.
  final Map<HunterProfile, List<Round>> rounds;

  /// Where a hunter goes once, as the level starts, before his round.
  final Map<HunterProfile, Round> firstStops;

  /// What the player is told as he starts.
  final Message? opening;

  /// Where the map has a side gate, this is what it takes.
  final BackWay? backWay;

  /// Whoever notices when one of these is gone from its place.
  final Map<PickupType, HunterProfile> keepers;

  LevelArea? areaAt(int x, int y) {
    for (final area in areas) {
      if (area.contains(x, y)) return area;
    }
    return null;
  }
}
