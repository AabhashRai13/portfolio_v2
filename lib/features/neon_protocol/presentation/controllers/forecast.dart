import 'package:my_portfolio/features/neon_protocol/domain/simulation/aimed_throw.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';

/// What would come of a throw, and whether that is what the player wants.
typedef Forecast = ({String words, bool isWarning});

/// The first that fits, the worst of them first.
Forecast foretell(AimedThrow aimed) {
  if (aimed.hits case final hunter?) return _onAHit(hunter);
  final AimedThrow(:bringsPast, :blocksTheWay, :whoWould) = aimed;
  if (whoWould(BallAnswer.comesForTheThrower) case [final hunter, ...]) {
    return _warning('No good: ${_nameOf(hunter)} would come for you');
  }
  if (bringsPast != null) {
    return _warning('Too near: ${_nameOf(bringsPast)} would come past you');
  }
  if (blocksTheWay != null) {
    return _warning('Bad spot: ${_nameOf(blocksTheWay)} would block your way');
  }
  if (whoWould(BallAnswer.goesToLook) case final those when those.isNotEmpty) {
    return _promise('${_namesOf(those)} will go and look');
  }
  if (whoWould(BallAnswer.onlyLooks) case final those when those.isNotEmpty) {
    return _promise('${_namesOf(those)} will only turn to look');
  }
  if (whoWould(BallAnswer.keepsHisEyesOnThePlayer) case [final hunter, ...]) {
    return _warning('${_nameOf(hunter)} is looking at you');
  }
  return _warning('Nobody will hear it there');
}

/// A teacher who is hit counts against the mark for conduct.
Forecast _onAHit(Hunter hunter) => hunter.profile.isStaff
    ? _warning('Right at ${_nameOf(hunter)}: bad conduct')
    : _promise('Right at ${_nameOf(hunter)}');

Forecast _warning(String words) => (words: words, isWarning: true);

Forecast _promise(String words) => (words: words, isWarning: false);

String _nameOf(Hunter hunter) => hunter.profile.fullName;

String _namesOf(List<Hunter> hunters) =>
    switch (hunters.map(_nameOf).toList()) {
      [...final others, final last] when others.isNotEmpty =>
        '${others.join(', ')} and $last',
      final names => names.single,
    };
