import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';

/// What a noise is the noise of, to whoever hears it.
enum NoiseKind {
  steps,
  running,
  door,
  ball,
  marbles,
  fall,
  call,
  alarm,
  powder,
}

/// What put a hunter on to the player, in the words that finish a sentence
/// about him.
enum Giveaway {
  sawHimRunning('saw you running'),
  sawHimInTheOpen('saw you out in the open'),
  sawHimKeepingLow('made you out, low as you kept'),
  sawHisHead('saw your head round the corner'),
  sawHimUnderADesk('bent down and saw you under there'),
  sawHimHide('watched you get in'),
  heardHimRunning('heard you running'),
  heardHisSteps('heard your footsteps'),
  heardADoor('heard the door'),
  heardABall('came to see about the ball'),
  sawThroughIt('worked out where the ball came from'),
  heardMarbles('heard the marbles'),
  heardAFall('heard somebody go over'),
  missedSomething('found something of his gone'),
  heardTheAlarm('came to the fire alarm'),
  heardPowder('heard the extinguisher go off'),
  heardHimBreathe('heard you breathing'),
  wasCalled('was called over'),
  metHim('walked right into you'),
  wasShoved('felt who shoved him');

  const Giveaway(this.words);

  factory Giveaway.heard(NoiseKind noise) => switch (noise) {
    NoiseKind.steps => heardHisSteps,
    NoiseKind.running => heardHimRunning,
    NoiseKind.door => heardADoor,
    NoiseKind.ball => heardABall,
    NoiseKind.marbles => heardMarbles,
    NoiseKind.fall => heardAFall,
    NoiseKind.call => wasCalled,
    NoiseKind.alarm => heardTheAlarm,
    NoiseKind.powder => heardPowder,
  };

  final String words;

  /// Whether it was a noise that the player made somewhere else to draw him
  /// there. Marbles are spilt at his own feet.
  bool get isADecoy => this == heardABall;
}

/// How a chase came about: who began it, what brought him over and what he
/// then went by.
typedef Undoing = ({HunterProfile by, Giveaway? drawnBy, Giveaway? sureBy});

/// The undoing in a sentence or two.
String tellOf(Undoing undoing) {
  final (:by, :drawnBy, :sureBy) = undoing;
  final name = by.fullName;
  if (drawnBy == null || drawnBy == sureBy) {
    return '$name ${(sureBy ?? Giveaway.sawHimInTheOpen).words}.';
  }
  if (sureBy == null) return '$name ${drawnBy.words}.';
  return '$name ${drawnBy.words}, and then ${sureBy.words}.';
}
