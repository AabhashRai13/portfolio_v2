import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sky_panorama.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';

/// Draws the sky as a band that is wrapped once around the player.
class SkyRenderer {
  SkyRenderer(this._art);

  static const int _slices = 48;
  static const int _untinted = 0xFFFFFFFF;

  final GameArt _art;
  final QuadBatch _batch = QuadBatch(_slices);

  void render(Canvas canvas, Size size, CameraView camera, LevelTheme theme) {
    if (camera.horizon <= 0) return;
    final heading = math.atan2(camera.forwardY, camera.forwardX);
    final height = camera.horizon / camera.focalLength * skyTexelsPerRadian;
    double texelAt(int slice) {
      final across = camera.planeHalfWidth * (2 * slice / _slices - 1);
      return (heading + math.atan(across)) * skyTexelsPerRadian;
    }

    for (var slice = 0; slice < _slices; slice++) {
      _batch.add(
        size.width * slice / _slices,
        0,
        size.width * (slice + 1) / _slices,
        camera.horizon,
        u0: texelAt(slice),
        v0: skySize.height - height,
        u1: texelAt(slice + 1),
        v1: skySize.height,
        color: _untinted,
      );
    }
    _batch.draw(canvas, _art.sky(theme));
  }
}
