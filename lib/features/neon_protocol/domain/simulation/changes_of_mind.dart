import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:vector_math/vector_math.dart';

/// Tells what the hunters let on: each one's change of mind, and what they
/// all mean for the player together.
class ChangesOfMind {
  bool _isPursuitOn = false;

  /// Whether there has been a chase with no all clear after it.
  bool get isPursuitOn => _isPursuitOn;

  /// Adds to [events] what has changed since the [hunters] were last told to
  /// remember, but for the states that one only passed through.
  void tell(
    List<Hunter> hunters, {
    required Vector2 playerPosition,
    required List<GameEvent> events,
  }) {
    for (final hunter in hunters) {
      if (_makesOutPlayer(hunter)) hunter.hasMadeOutPlayer = true;
      final change = _changeOf(hunter);
      if (change == null) continue;
      if (_endsHisSearch(change)) hunter.hasMadeOutPlayer = false;
      events.add(
        GameEvent(
          change,
          hunter.position.clone(),
          hunter: hunter.profile,
          cause: hunter.drawnBy,
        ),
      );
    }
    final change = _changeForThePlayer(hunters);
    if (change != null) events.add(GameEvent(change, playerPosition.clone()));
  }

  /// Leaves nothing to tell of a chase that somebody has put an end to.
  void forget(List<Hunter> hunters) {
    for (final hunter in hunters) {
      hunter.remember();
    }
    _isPursuitOn = false;
  }

  /// One whom a rival turned aside as he caught sight of the player does not.
  static bool _makesOutPlayer(Hunter hunter) =>
      hunter.isAlert && HunterBrain.hasSpottedPlayer(hunter);

  static bool _endsHisSearch(GameEventType change) =>
      change == GameEventType.gaveUp || change == GameEventType.foundNothing;

  static GameEventType? _changeOf(Hunter hunter) {
    if (!hunter.hasSeenThroughIt) return _changeOfState(hunter);
    hunter.hasSeenThroughIt = false;
    return GameEventType.sawThroughIt;
  }

  static GameEventType? _changeOfState(Hunter hunter) => switch ((
    hunter.stateBefore,
    hunter.state,
  )) {
    (final before, final after) when before == after => null,
    (HunterState.stunned, _) => GameEventType.cameRound,
    (_, HunterState.chasing) => GameEventType.chaseBegan,
    (_, HunterState.scolding) => GameEventType.toldOff,
    (_, HunterState.fleeing) =>
      hunter.helper == null
          ? GameEventType.sentPacking
          : GameEventType.wentForHelp,
    (_, HunterState.lookingAround)
        when hunter.drawnBy == Giveaway.missedSomething =>
      hunter.stateBefore.isAlert ? null : GameEventType.missedSomething,
    // He is there already when the noise is at his own feet.
    (
      HunterState.waiting ||
          HunterState.patrolling ||
          HunterState.scolding ||
          HunterState.chatting,
      HunterState.searching || HunterState.lookingAround,
    ) =>
      HunterBrain.hasSpottedPlayer(hunter)
          ? GameEventType.sawSomething
          : GameEventType.heardSomething,
    (HunterState.searching || HunterState.chasing, HunterState.lookingAround) =>
      hunter.hasMadeOutPlayer ? GameEventType.lostSight : null,
    (_, HunterState.checking) => GameEventType.checksHidingPlace,
    (
      HunterState.lookingAround ||
          HunterState.checking ||
          HunterState.listening,
      HunterState.waiting || HunterState.patrolling,
    ) =>
      hunter.hasMadeOutPlayer
          ? GameEventType.gaveUp
          : GameEventType.foundNothing,
    _ => null,
  };

  /// One at most, since two cues at once are only noise.
  GameEventType? _changeForThePlayer(List<Hunter> hunters) {
    final wasChased = hunters.any((hunter) => hunter.stateBefore.isChase);
    final isChased = hunters.any((hunter) => hunter.state.isChase);
    if (!wasChased && isChased) {
      _isPursuitOn = true;
      return GameEventType.chased;
    }
    final wasEngaged = hunters.any((hunter) => hunter.stateBefore.isEngaged);
    final isEngaged = hunters.any((hunter) => hunter.state.isEngaged);
    if (!wasEngaged && isEngaged) return GameEventType.noticed;
    if (wasEngaged && !isEngaged && _isPursuitOn) {
      _isPursuitOn = false;
      return GameEventType.allClear;
    }
    return null;
  }
}
