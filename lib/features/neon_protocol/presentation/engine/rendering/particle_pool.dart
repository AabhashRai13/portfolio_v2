import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:vector_math/vector_math.dart';

/// Sparks that fly through the level. All of them are allocated once.
class ParticlePool {
  ParticlePool(this.capacity)
    : _sparks = List.generate(capacity, (_) => _Spark()),
      _quads = QuadBatch(capacity);

  static const double _gravity = 3.2;
  static const double _bounce = 0.45;
  static const double _nearestDepth = 0.15;

  /// Half a spark's largest width, as a share of the screen's height.
  static const double _longestReach = 0.01;

  /// Sparks start on the wall they were struck from, which must not hide them.
  static const double _wallTolerance = 0.12;

  final int capacity;
  final List<_Spark> _sparks;
  final QuadBatch _quads;
  final math.Random _random = math.Random();
  final Paint _paint = Paint()
    ..color = NeonPalette.white
    ..blendMode = BlendMode.plus;
  int _launched = 0;

  int get activeCount => _sparks.where((spark) => spark.isAlive).length;

  @visibleForTesting
  Iterable<int> get activeColors =>
      _sparks.where((spark) => spark.isAlive).map((spark) => spark.color);

  void burst(Vector2 position, {required int count, required int color}) {
    for (var i = 0; i < count; i++) {
      _freeOrOldest()
        ..order = _launched++
        ..launch(position, color, _random);
    }
  }

  void update(double dt) {
    for (final spark in _sparks) {
      if (spark.isAlive) spark.fly(dt);
    }
  }

  void render(
    Canvas canvas,
    Size size,
    CameraView camera,
    Float32List depth,
    int columns,
  ) {
    for (final spark in _sparks) {
      if (!spark.isAlive) continue;
      final (depth: distance, :screenX) = camera.project(spark.x, spark.y);
      if (distance < _nearestDepth || distance > viewDistance) continue;
      final column = (screenX / size.width * columns).floor();
      if (column < 0 || column >= columns) continue;
      if (depth[column] + _wallTolerance < distance) continue;
      _addQuad(spark, camera, distance, screenX, size.height * _longestReach);
    }
    _quads.draw(canvas, _paint);
  }

  void _addQuad(
    _Spark spark,
    CameraView camera,
    double distance,
    double screenX,
    double longestReach,
  ) {
    final scale = camera.focalLength / distance;
    final screenY = camera.horizon + (0.5 - spark.z) * scale;
    final reach = (spark.size * spark.fading * scale / 2).clamp(
      1.0,
      math.max(1, longestReach).toDouble(),
    );
    _quads.add(
      screenX - reach,
      screenY - reach,
      screenX + reach,
      screenY + reach,
      u0: 0,
      v0: 0,
      u1: 0,
      v1: 0,
      color: spark.glowAt(glowVisibility(distance)),
    );
  }

  _Spark _freeOrOldest() {
    var oldest = _sparks.first;
    for (final spark in _sparks) {
      if (!spark.isAlive) return spark;
      if (spark.order < oldest.order) oldest = spark;
    }
    return oldest;
  }
}

class _Spark {
  double x = 0;
  double y = 0;
  double z = 0;
  double velocityX = 0;
  double velocityY = 0;
  double velocityZ = 0;
  double size = 0;
  double lifetime = 0;
  double remaining = 0;
  int color = 0;
  int order = 0;

  bool get isAlive => remaining > 0;

  double get fading => remaining / lifetime;

  void launch(Vector2 from, int sparkColor, math.Random random) {
    final heading = random.nextDouble() * 2 * math.pi;
    final speed = 0.3 + random.nextDouble() * 1.7;
    x = from.x;
    y = from.y;
    z = 0.36 + random.nextDouble() * 0.18;
    velocityX = math.cos(heading) * speed;
    velocityY = math.sin(heading) * speed;
    velocityZ = random.nextDouble() * 2.2 - 0.5;
    size = 0.014 + random.nextDouble() * 0.028;
    lifetime = remaining = 0.25 + random.nextDouble() * 0.55;
    color = sparkColor;
  }

  void fly(double dt) {
    remaining -= dt;
    velocityZ -= ParticlePool._gravity * dt;
    x += velocityX * dt;
    y += velocityY * dt;
    z += velocityZ * dt;
    if (z > 0) return;
    z = 0;
    velocityZ = -velocityZ * ParticlePool._bounce;
  }

  /// White-hot at first, then cooling to its own colour.
  int glowAt(double visibility) {
    final heat = math.max<double>(0, fading * 2 - 1);
    double channel(int shift) {
      final own = (color >> shift & 0xFF) / 255;
      return own + (1 - own) * heat;
    }

    final alpha = visibility * math.min(1, fading * 2);
    return packColor(alpha, channel(16), channel(8), channel(0));
  }
}
