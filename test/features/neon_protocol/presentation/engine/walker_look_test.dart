import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/walker_look.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/test_levels.dart';

void main() {
  const east = 0.0;
  const south = math.pi / 2;
  const west = math.pi;
  const north = -math.pi / 2;

  Hunter createHunter({
    double facing = east,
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

  /// The eye is to the west of the hunter and looks east, so that south is
  /// to its right.
  WalkerLook seenFromWest(Hunter hunter, {double time = 0}) =>
      WalkerLook.ofHunter(hunter, eyeX: 1.5, eyeY: 1.5, time: time);

  test('he shows the side of him that is turned to the eye', () {
    WalkerView viewFacing(double facing) =>
        seenFromWest(createHunter(facing: facing)).view;

    expect(viewFacing(west), WalkerView.front);
    expect(viewFacing(west - math.pi / 4), WalkerView.frontDiagonal);
    expect(viewFacing(south), WalkerView.side);
    expect(viewFacing(math.pi / 4), WalkerView.backDiagonal);
    expect(viewFacing(east), WalkerView.back);
  });

  test('each view is shown for an eighth of a turn', () {
    WalkerView viewFacing(double facing) =>
        seenFromWest(createHunter(facing: facing)).view;
    const nearlyHalfway = math.pi / 8 - 0.01;

    expect(viewFacing(south - nearlyHalfway), WalkerView.side);
    expect(viewFacing(south + nearlyHalfway), WalkerView.side);
    expect(viewFacing(east + nearlyHalfway), WalkerView.back);
    expect(viewFacing(east - nearlyHalfway), WalkerView.back);
  });

  test('he faces the way he is walking on the screen', () {
    for (final lean in [-math.pi / 4, 0.0, math.pi / 4]) {
      final towardsRight = createHunter(facing: south + lean);
      final towardsLeft = createHunter(facing: north - lean);
      expect(seenFromWest(towardsRight).isMirrored, isFalse);
      expect(seenFromWest(towardsLeft).isMirrored, isTrue);
    }
  });

  test('his face and his back are shown as they were drawn', () {
    for (final facing in [west - 0.2, west + 0.2, east - 0.2, east + 0.2]) {
      expect(seenFromWest(createHunter(facing: facing)).isMirrored, isFalse);
    }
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

  group('the player, seen from behind his shoulder,', () {
    final field = LevelGrid.parse(openField);

    WalkerLook lookAfter(PlayerIntent intent) {
      final player = Player(position: Vector2(5.5, 5.5));
      for (var frame = 0; frame < 30; frame++) {
        player.move(intent, field, 1 / 60);
      }
      return WalkerLook.ofPlayer(
        player,
        eyeX: player.position.x - 2,
        eyeY: player.position.y,
        time: 0,
      );
    }

    test('takes a step for each stride of his own', () {
      final player = Player(position: Vector2(5.5, 5.5))
        ..move(PlayerIntent()..forward = 1, field, 1 / 60);
      Rect frameAfter(double walked) => WalkerLook.ofPlayer(
        player..bobPhase = walked,
        eyeX: 3.5,
        eyeY: 5.5,
        time: 0,
      ).frame;

      expect(
        frameAfter(Player.stride * 2 - 0.01),
        walkingFrame(walkingFrames - 1),
      );
      expect(frameAfter(Player.stride * 2), walkingFrame(0));
    });

    test('gets down in a few pictures, moves, and gets up again', () {
      final player = Player(position: Vector2(2.5, 5.5));
      Rect frameAfter(PlayerIntent intent, {double seconds = 1 / 60}) {
        for (var frame = 0; frame < seconds * 60; frame++) {
          player.move(intent, field, 1 / 60);
        }
        return WalkerLook.ofPlayer(player, eyeX: 0, eyeY: 5.5, time: 0).frame;
      }

      void expectEveryMove(LowFrames frames, PlayerIntent onwards) {
        expect(
          {for (var step = 0; step < 100; step++) frameAfter(onwards)},
          {
            for (var frame = 0; frame < LowFrames.moving; frame++)
              frames.onTheMove(frame),
          },
        );
      }

      final creep = PlayerIntent()..creep = true;
      expect(frameAfter(creep), crouchFrames.onTheWayDown(0));
      expect(frameAfter(creep, seconds: 0.1), crouchFrames.onTheWayDown(0.6));
      expect(frameAfter(creep, seconds: 1), crouchFrames.keepingStill(0));
      expectEveryMove(crouchFrames, creep..forward = 1);

      final crawl = PlayerIntent()..crawl = true;
      expect(frameAfter(crawl), crawlFrames.onTheWayDown(0));
      expect(frameAfter(crawl, seconds: 1), crawlFrames.keepingStill(0));
      expectEveryMove(crawlFrames, crawl..forward = 1);

      expect(frameAfter(PlayerIntent()), crawlFrames.onTheWayDown(0.9));
      expect(frameAfter(PlayerIntent(), seconds: 1), standingFrame(0));
    });

    test('shows his back while he walks ahead', () {
      expect(lookAfter(PlayerIntent()..forward = 1).view, WalkerView.back);
    });

    test('turns his face to the eye when he walks back', () {
      expect(lookAfter(PlayerIntent()..forward = -1).view, WalkerView.front);
    });

    test('turns the way he steps aside', () {
      final toTheRight = lookAfter(PlayerIntent()..strafe = 1);
      final toTheLeft = lookAfter(PlayerIntent()..strafe = -1);
      expect(toTheRight.view, WalkerView.side);
      expect(toTheRight.isMirrored, isFalse);
      expect(toTheLeft.view, WalkerView.side);
      expect(toTheLeft.isMirrored, isTrue);
    });

    test('walks diagonally when he steps ahead and aside', () {
      final look = lookAfter(
        PlayerIntent()
          ..forward = 1
          ..strafe = 1,
      );
      expect(look.view, WalkerView.backDiagonal);
      expect(look.isMirrored, isFalse);
    });
  });
}
