import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/particle_pool.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';

void main() {
  test('particles never exceed the pool', () {
    final pool = ParticlePool(20)
      ..burst(Vector2.zero(), count: 50, color: 0xFFFFFFFF);
    expect(pool.activeCount, 20);
  });

  test('particles burn out', () {
    final pool = ParticlePool(20)
      ..burst(Vector2.zero(), count: 8, color: 0xFFFFFFFF);
    expect(pool.activeCount, 8);
    pool.update(5);
    expect(pool.activeCount, 0);
  });

  test('a full pool gives its oldest particles to the next burst', () {
    final pool = ParticlePool(10)
      ..burst(Vector2.zero(), count: 10, color: 0xFFFF0000)
      ..burst(Vector2.zero(), count: 4, color: 0xFF00FF00);
    expect(pool.activeCount, 10);
    expect(
      pool.activeColors.where((color) => color == 0xFF00FF00),
      hasLength(4),
    );
  });

  testWidgets('a spark against the lens stays a small spark', (tester) async {
    const size = Size(400, 400);
    final camera = CameraView()
      ..update(
        size: size,
        fovDegrees: 70,
        player: Player(position: Vector2(1, 1)),
      );
    final pool = ParticlePool(1)
      ..burst(Vector2(1.2, 1), count: 1, color: 0xFFFFFFFF);
    final depth = Float32List(400)..fillRange(0, 400, 10);

    final pixels = await drawn(
      tester,
      size,
      (canvas) => pool.render(canvas, size, camera, depth, 400),
    );

    final litPixels = [
      for (var y = 0; y < 400; y++)
        for (var x = 0; x < 400; x++)
          if (pixels.alphaAt(x, y) > 0) (x, y),
    ];
    expect(litPixels, isNotEmpty);
    expect(litPixels.length, lessThanOrEqualTo(10 * 10));
  });
}
