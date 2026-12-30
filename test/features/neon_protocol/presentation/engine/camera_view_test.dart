import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  CameraView viewFrom(
    Player player, {
    Size size = const Size(800, 450),
    double horizonShift = 0,
  }) => CameraView()
    ..update(
      size: size,
      fovDegrees: 70,
      player: player,
      horizonShift: horizonShift,
    );

  group('following the player', () {
    const size = Size(800, 450);
    final yard = LevelGrid.parse(
      ['#' * 12, for (var y = 0; y < 8; y++) '#${'.' * 10}#', '#' * 12]
        ..[4] = '#....P.....#',
    );

    CameraView following(Player player) => CameraView()
      ..follow(
        size: size,
        fovDegrees: 70,
        player: player,
        eye: ShoulderEye()..settle(player, yard),
      );

    test('the eye is behind him, above him and looks down a little', () {
      final player = Player(position: Vector2(6.5, 4.5));
      final camera = following(player);
      final ahead = camera.project(player.position.x, player.position.y);
      expect(ahead.depth, inInclusiveRange(1.5, 3));
      expect(ahead.screenX, lessThan(size.width / 2));
      expect(camera.eyeHeight, greaterThan(0.5));
      expect(camera.horizon, lessThan(size.height / 2));
      expect(camera.floorAt(ahead.depth), lessThan(size.height));
    });

    test('it turns with him', () {
      final player = Player(position: Vector2(6.5, 4.5), angle: math.pi / 2);
      final camera = following(player);
      expect(camera.y, lessThan(player.position.y));
      expect(camera.forwardY, closeTo(1, 1e-9));
    });

    test('a wall at his back brings the eye in and up over his head', () {
      final player = Player(position: Vector2(1.4, 4.5));
      final camera = following(player);
      expect(camera.playerDepth, closeTo(ShoulderEye.nearestBack, 1e-6));
      expect(camera.x + camera.cut, inExclusiveRange(1, player.position.x));
      expect(
        camera.eyeHeight,
        greaterThan(following(Player(position: Vector2(6.5, 4.5))).eyeHeight),
      );
    });
  });

  test('a point straight ahead lands mid-screen at its depth', () {
    final camera = viewFrom(Player(position: Vector2(1.5, 1.5)));
    final p = camera.project(4.5, 1.5);
    expect(p.depth, closeTo(3, 1e-4));
    expect(p.screenX, closeTo(400, 1e-2));
    expect(camera.project(4.5, 2.5).screenX, greaterThan(400));
  });

  test('projection follows the player turning', () {
    final camera = viewFrom(
      Player(position: Vector2(1.5, 1.5), angle: math.pi / 2),
    );
    final p = camera.project(1.5, 4.5);
    expect(p.depth, closeTo(3, 1e-4));
    expect(p.screenX, closeTo(400, 1e-2));
    expect(camera.project(2.5, 4.5).screenX, lessThan(400));
  });

  test('the field of view spans the screen on a wide window', () {
    final camera = viewFrom(Player(position: Vector2(1.5, 1.5)));
    final edge = math.tan(35 * math.pi / 180);
    expect(camera.planeHalfWidth, closeTo(edge, 1e-6));
    expect(camera.project(2.5, 1.5 + edge).screenX, closeTo(800, 1e-2));
  });

  test('a portrait screen narrows the view instead of shrinking walls', () {
    final camera = viewFrom(
      Player(position: Vector2(1.5, 1.5)),
      size: const Size(375, 812),
    );
    expect(camera.focalLength, closeTo(0.6 * 812, 1e-6));
    expect(camera.planeHalfWidth, closeTo(375 / (2 * 0.6 * 812), 1e-6));
  });

  test('the horizon sits mid-screen plus its shift', () {
    final player = Player(position: Vector2(1.5, 1.5));
    expect(viewFrom(player).horizon, 225);
    expect(viewFrom(player, horizonShift: 12).horizon, 237);
  });

  test('looking up lowers the horizon and keeps the aim mid-screen', () {
    const pitch = 0.3;
    final camera = viewFrom(
      Player(position: Vector2(1.5, 1.5))..pitch = pitch,
    );
    expect(camera.horizon, greaterThan(225));
    const distance = 3.0;
    final heightAimedAt = 0.5 + distance * math.tan(pitch);
    final screenY =
        camera.horizon + (0.5 - heightAimedAt) * camera.focalLength / distance;
    expect(screenY, closeTo(225, 1e-6));
  });
}
