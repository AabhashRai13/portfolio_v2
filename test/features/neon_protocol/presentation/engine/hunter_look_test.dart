import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hunter_look.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  Hunter createHunter({
    double facing = 0,
    HunterState state = HunterState.patrolling,
  }) =>
      Hunter(
          profile: HunterProfile.moose,
          position: Vector2(5.5, 1.5),
          grid: LevelGrid.parse(const [
            '##########',
            '#P.......#',
            '##########',
          ]),
        )
        ..facing = facing
        ..state = state;

  /// The eye is to the west of the hunter and looks east.
  HunterLook seenFromWest(Hunter hunter, {double time = 0}) =>
      HunterLook.of(hunter, eyeX: 1.5, eyeY: 1.5, time: time);

  test('he faces the way he is walking on the screen', () {
    final towardsRight = createHunter(facing: math.pi / 2);
    final towardsLeft = createHunter(facing: -math.pi / 2);
    expect(seenFromWest(towardsRight).isMirrored, isFalse);
    expect(seenFromWest(towardsLeft).isMirrored, isTrue);
  });

  test('his walk goes through all its frames in two strides', () {
    final hunter = createHunter();
    final frames = {
      for (var eighth = 0; eighth < walkingFrames; eighth++)
        seenFromWest(
          hunter..walked = (eighth + 0.5) / walkingFrames * Hunter.stride * 2,
        ).frame,
    };
    expect(frames, hasLength(walkingFrames));
    expect(
      seenFromWest(hunter..walked = Hunter.stride * 2).frame,
      walkingFrame(0),
    );
  });

  test('he stands still while he waits, and only blinks', () {
    final hunter = createHunter(state: HunterState.lookingAround)
      ..walked = Hunter.stride;
    final frames = {
      for (var third = 0; third < 12; third++)
        seenFromWest(hunter, time: third / 3 + 0.01).frame,
    };
    expect(frames, {
      for (var frame = 0; frame < standingFrames; frame++) standingFrame(frame),
    });
  });
}
