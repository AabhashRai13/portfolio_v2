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

  /// How many cells he has to put between himself and one who is busy.
  static const double _groundGained = 4;
  static const double _secondsBeforeTheSameAgain = 25;
  static const double _noseLength = 7;

  final Map<HunterProfile, _Passing> _passing = {};
  final Map<HunterProfile, _Escape> _escapes = {};
  final Map<HunterProfile, double> _lastOutdone = {};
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
    _escapes.clear();
    _playerWas = null;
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
    final before = _playerWas ?? player.position;
    final ground = before.distanceTo(player.position);
    _playerWas = player.position.clone();
    return [
      for (final hunter in hunters) ...[
        if (_hasFooled(hunter, player, before))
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

  /// By his own steps from where he was [before], and not because the other
  /// has gone off to look.
  bool _hasFooled(Hunter hunter, Player player, Vector2 before) {
    final profile = hunter.profile;
    if (!hunter.isDistracted) {
      _escapes.remove(profile);
      return false;
    }
    final gap = hunter.position.distanceTo(player.position);
    final escape = _escapes[profile] ??= _Escape();
    escape.gain(gap - hunter.position.distanceTo(before));
    if (escape.sinceNearest < _groundGained || gap < _awayAgain) return false;
    _escapes.remove(profile);
    return _outdoes(profile);
  }

  /// Nobody is outdone twice in a short while, in whatever way.
  bool _outdoes(HunterProfile profile) {
    final last = _lastOutdone[profile] ?? double.negativeInfinity;
    if (_clock - last < _secondsBeforeTheSameAgain) return false;
    _lastOutdone[profile] = _clock;
    return true;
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
    return passing.seconds >= _leastSecondsClose &&
        passing.ground >= _leastGround &&
        _outdoes(profile);
  }
}

class _Passing {
  double seconds = 0;
  double ground = 0;
}

class _Escape {
  double _away = 0;
  double _nearest = 0;

  double get sinceNearest => _away - _nearest;

  void gain(double cells) {
    _away += cells;
    if (_away < _nearest) _nearest = _away;
  }
}
