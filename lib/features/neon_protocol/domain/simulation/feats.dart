import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// A way of getting the better of somebody without his ever knowing.
enum Feat {
  /// Close by him, and gone again.
  slippedPast,

  /// Well away while he was busy with a ball.
  fooled,

  /// Took what he came for with nobody the wiser.
  lifted,

  /// Or with somebody standing right there.
  underHisNose,

  /// Nearly found, and given up.
  closeShave,

  /// Had a teacher take him off the player's heels.
  toldOn,
}

/// The latest feat, and how many there have been since he was last seen.
typedef Triumph = ({Feat feat, HunterProfile? over, int inARow});

/// Watches for feats and counts them.
class Feats {
  static const double _closeBy = 3.4;
  static const double _awayAgain = 4.5;
  static const double _leastSecondsClose = 1;

  /// A player who only stands there while somebody walks by has slipped past
  /// nobody.
  static const double _leastGround = 2.5;
  static const double _groundWhileFooled = 4;
  static const double _secondsBeforeTheSameAgain = 25;
  static const double _noseLength = 7;

  final Map<HunterProfile, _Passing> _passing = {};
  final Map<HunterProfile, double> _lastPassed = {};
  final Map<HunterProfile, double> _groundSinceFooled = {};
  Vector2? _playerWas;
  double _clock = 0;

  int inAll = 0;
  int inARow = 0;
  int mostInARow = 0;
  Triumph? latest;

  void add(Feat feat, {HunterProfile? over}) {
    inAll++;
    inARow++;
    if (inARow > mostInARow) mostInARow = inARow;
    latest = (feat: feat, over: over, inARow: inARow);
  }

  /// Somebody has seen him, which ends the row.
  void endTheRow() {
    inARow = 0;
    _passing.clear();
    _groundSinceFooled.clear();
  }

  void carryOnFrom(Feats earlier) {
    inAll = earlier.inAll;
    mostInARow = earlier.mostInARow;
  }

  /// Whoever he now gets the better of by where he has gone in the last [dt]
  /// seconds.
  List<({Feat feat, HunterProfile over})> watch(
    List<Hunter> hunters,
    Player player,
    LevelGrid grid,
    double dt,
  ) {
    _clock += dt;
    final ground = _playerWas?.distanceTo(player.position) ?? 0;
    _playerWas = player.position.clone();
    return [
      for (final hunter in hunters) ...[
        if (_hasFooled(hunter, ground))
          (feat: Feat.fooled, over: hunter.profile),
        if (_hasPassed(hunter, player, grid, ground, dt))
          (feat: Feat.slippedPast, over: hunter.profile),
      ],
    ];
  }

  /// Whose nose something was taken from under, if anybody's.
  static HunterProfile? noseOver(
    Vector2 item,
    List<Hunter> hunters,
    LevelGrid grid,
  ) => hunters
      .where(
        (hunter) =>
            !hunter.isHelpless &&
            !hunter.isFleeing &&
            hunter.position.distanceTo(item) <= _noseLength &&
            hasLineOfSight(grid, hunter.position, item),
      )
      .firstOrNull
      ?.profile;

  bool _hasFooled(Hunter hunter, double ground) {
    final profile = hunter.profile;
    if (!hunter.isDistracted) {
      _groundSinceFooled.remove(profile);
      return false;
    }
    final before = _groundSinceFooled[profile] ?? 0;
    final now = _groundSinceFooled[profile] = before + ground;
    return before < _groundWhileFooled && now >= _groundWhileFooled;
  }

  bool _hasPassed(
    Hunter hunter,
    Player player,
    LevelGrid grid,
    double ground,
    double dt,
  ) {
    final profile = hunter.profile;
    final knows =
        hunter.isChasing ||
        hunter.isHelpless ||
        hunter.isFleeing ||
        HunterBrain.hasSpottedPlayer(hunter);
    if (knows) {
      _passing.remove(profile);
      return false;
    }
    final gap = hunter.position.distanceTo(player.position);
    final isCloseBy =
        gap <= _closeBy &&
        !player.isHiding &&
        hasLineOfSight(grid, hunter.position, player.position);
    if (isCloseBy) {
      (_passing[profile] ??= _Passing())
        ..seconds += dt
        ..ground += ground;
      return false;
    }
    final passing = _passing[profile];
    final isAway =
        gap >= _awayAgain ||
        !hasLineOfSight(grid, hunter.position, player.position);
    if (passing == null || !isAway) return false;
    _passing.remove(profile);
    final isTooSoon =
        _clock - (_lastPassed[profile] ?? double.negativeInfinity) <
        _secondsBeforeTheSameAgain;
    final counts =
        !isTooSoon &&
        passing.seconds >= _leastSecondsClose &&
        passing.ground >= _leastGround;
    if (counts) _lastPassed[profile] = _clock;
    return counts;
  }
}

class _Passing {
  double seconds = 0;
  double ground = 0;
}
