import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';

/// How things fade with distance: hardly at first, then steadily to nothing.
enum DistanceFog {
  outdoors(viewDistance: 36),
  indoors(viewDistance: 24);

  const DistanceFog({required this.viewDistance});

  factory DistanceFog.of(LevelTheme theme) =>
      theme.isOutdoors ? outdoors : indoors;

  static const double _clearness = 1.6;

  /// Nothing past this many cells is drawn.
  final double viewDistance;

  /// How much of a thing still shows through the fog, from 0 to 1.
  double visibilityAt(double distance) {
    if (distance >= viewDistance) return 0;
    return 1 - math.pow(distance / viewDistance, _clearness).toDouble();
  }
}

/// Channels run from 0 to 1.
int packColor(double alpha, double red, double green, double blue) =>
    _channel(alpha) << 24 |
    _channel(red) << 16 |
    _channel(green) << 8 |
    _channel(blue);

int _channel(double value) => (value * 255).round().clamp(0, 255);
