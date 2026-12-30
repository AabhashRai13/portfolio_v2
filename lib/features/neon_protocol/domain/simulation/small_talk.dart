import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';

/// What the hunters have to say when none of it is about the player: to
/// themselves where they stand, and to each other where they meet.
class SmallTalk {
  SmallTalk(this._grid, this._random);

  static const double _withinAWord = 2;
  static const double _secondsBetweenChats = 40;
  static const double _secondsBeforeTheAnswer = 2.2;
  static const double _secondsBetweenMutters = 14;
  static const double _chanceToMutter = 0.35;

  /// For how long somebody who lost the player still has it to tell.
  static const double _freshNews = 30;

  final LevelGrid _grid;
  final math.Random _random;
  final Map<HunterProfile, double> _lastChatted = {};
  final Map<HunterProfile, double> _lastMuttered = {};
  final List<({Hunter by, double due})> _answers = [];
  double _clock = 0;

  void update(
    List<Hunter> hunters,
    HunterBrain brain,
    double dt, {
    required void Function(GameEventType type, Hunter hunter) tell,
  }) {
    _clock += dt;
    for (final hunter in hunters) {
      hunter.secondsSinceLost += dt;
      if (_settlesDown(hunter) && _feelsLikeMuttering(hunter)) {
        _lastMuttered[hunter.profile] = _clock;
        tell(GameEventType.muttered, hunter);
      }
    }
    _letThemMeet(hunters, brain, tell);
    _answers.removeWhere((answer) {
      if (_clock < answer.due) return false;
      if (answer.by.state == HunterState.chatting) {
        tell(GameEventType.answered, answer.by);
      }
      return true;
    });
  }

  static bool _settlesDown(Hunter hunter) =>
      hunter.state == HunterState.waiting &&
      hunter.stateBefore == HunterState.patrolling;

  bool _feelsLikeMuttering(Hunter hunter) =>
      _isDue(_lastMuttered, hunter, _secondsBetweenMutters) &&
      _random.nextDouble() < _chanceToMutter;

  bool _isDue(Map<HunterProfile, double> last, Hunter hunter, double every) =>
      _clock - (last[hunter.profile] ?? double.negativeInfinity) >= every;

  void _letThemMeet(
    List<Hunter> hunters,
    HunterBrain brain,
    void Function(GameEventType type, Hunter hunter) tell,
  ) {
    for (var i = 0; i < hunters.length; i++) {
      for (var j = i + 1; j < hunters.length; j++) {
        final (one, other) = (hunters[i], hunters[j]);
        if (!_mayChat(one, other)) continue;
        _lastChatted[one.profile] = _lastChatted[other.profile] = _clock;
        final hasNews =
            math.min(one.secondsSinceLost, other.secondsSinceLost) < _freshNews;
        if (hasNews) {
          final (
            teller,
            listener,
          ) = one.secondsSinceLost <= other.secondsSinceLost
              ? (one, other)
              : (other, one);
          tell(GameEventType.passedTheWord, teller);
          brain.takeTheWordOf(teller, listener);
        } else {
          brain.stopToChat(one, other);
          tell(GameEventType.chatted, one);
          _answers.add((by: other, due: _clock + _secondsBeforeTheAnswer));
        }
      }
    }
  }

  bool _mayChat(Hunter one, Hunter other) =>
      one.profile.isStaff == other.profile.isStaff &&
      one.isAtLeisure &&
      other.isAtLeisure &&
      one.position.distanceTo(other.position) <= _withinAWord &&
      _isDue(_lastChatted, one, _secondsBetweenChats) &&
      _isDue(_lastChatted, other, _secondsBetweenChats) &&
      hasLineOfSight(_grid, one.position, other.position);
}
