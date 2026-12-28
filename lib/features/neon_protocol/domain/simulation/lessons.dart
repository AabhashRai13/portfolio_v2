import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';

/// Something the player can do that he has not done yet, in the order that
/// matters when more than one would help.
enum Lesson {
  spillMarbles,
  throwDuster,
  run,
  crawlUnder,
  throwBall,
  keepLow,
}

/// Offers each lesson when its moment comes, until the player has once done
/// what it teaches.
class Lessons {
  static const double _secondsThatTeachKeepingLow = 1;
  static const double _besideFurniture = Player.radius + 0.4;

  final Set<Lesson> _learned = {};
  double _secondsKeptLow = 0;

  /// What would help the player now, if he has yet to learn it.
  Lesson? suggestionFor(GameWorld world) {
    for (final lesson in Lesson.values) {
      if (!_learned.contains(lesson) && _isTheMomentFor(lesson, world)) {
        return lesson;
      }
    }
    return null;
  }

  /// Notes what the player has done in the [dt] seconds since it last
  /// looked, in which the [events] happened.
  void watch(GameWorld world, Iterable<GameEvent> events, double dt) {
    final player = world.player;
    if (player.isLow) _secondsKeptLow += dt;
    _learnIf(_secondsKeptLow >= _secondsThatTeachKeepingLow, Lesson.keepLow);
    _learnIf(player.isTuckedUnder, Lesson.crawlUnder);
    _learnIf(player.isRunning && _isChased(world), Lesson.run);
    events.map(_lessonIn).nonNulls.forEach(_learned.add);
  }

  void _learnIf(bool hasDoneIt, Lesson lesson) {
    if (hasDoneIt) _learned.add(lesson);
  }

  static Lesson? _lessonIn(GameEvent event) => switch (event.type) {
    GameEventType.ballThrown => Lesson.throwBall,
    GameEventType.marblesSpilt => Lesson.spillMarbles,
    GameEventType.dusterThrown => Lesson.throwDuster,
    _ => null,
  };

  static bool _isTheMomentFor(Lesson lesson, GameWorld world) {
    final player = world.player;
    if (player.isHiding) return false;
    return switch (lesson) {
      Lesson.spillMarbles => _isChased(world) && player.marbles > 0,
      Lesson.throwDuster => _isChased(world) && player.dusters > 0,
      Lesson.run => _isChased(world) && !player.isRunning,
      Lesson.crawlUnder =>
        player.isCrouching && _isSomebodyAbout(world) && _isByADesk(world),
      Lesson.throwBall =>
        player.balls > 0 && !_isChased(world) && _isSomebodyAbout(world),
      Lesson.keepLow =>
        !player.isLow && !_isChased(world) && _isSomebodyAbout(world),
    };
  }

  static bool _isChased(GameWorld world) => world.awareness == Awareness.chased;

  static bool _isSomebodyAbout(GameWorld world) =>
      world.hunters.any(world.isAwareOf);

  static bool _isByADesk(GameWorld world) {
    final at = world.player.position;
    return const [(1, 0), (-1, 0), (0, 1), (0, -1)].any(
      (way) => world.grid
          .tileAt(
            (at.x + way.$1 * _besideFurniture).floor(),
            (at.y + way.$2 * _besideFurniture).floor(),
          )
          .isCrawlspace,
    );
  }
}
