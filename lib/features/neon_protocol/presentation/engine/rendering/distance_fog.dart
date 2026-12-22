import 'dart:math' as math;

/// Nothing past this many cells is drawn.
const double viewDistance = 24;

const double _surfaceDensity = 0.16;
const double _spriteDensity = 0.075;
const double _lampDensity = 0.035;

// Lower than the surfaces', so neon still burns where its wall has faded.
const double _glowDensity = 0.07;

/// How much of a wall or floor still shows through the fog, from 0 to 1.
double surfaceVisibility(double distance) =>
    math.exp(-_surfaceDensity * distance);

/// Sprites fade more slowly, so robots stay readable across a hall.
double spriteVisibility(double distance) =>
    math.exp(-_spriteDensity * distance);

/// Reaches zero at [viewDistance], so far neon fades in instead of popping.
double glowVisibility(double distance) => _lightThrough(_glowDensity, distance);

/// Robots' lamps carry furthest, as they are how to tell robots apart.
double lampVisibility(double distance) => _lightThrough(_lampDensity, distance);

double _lightThrough(double density, double distance) {
  final reach = distance / viewDistance;
  if (reach >= 1) return 0;
  return math.exp(-density * distance) * (1 - reach * reach * reach);
}

/// Channels run from 0 to 1.
int packColor(double alpha, double red, double green, double blue) =>
    _channel(alpha) << 24 |
    _channel(red) << 16 |
    _channel(green) << 8 |
    _channel(blue);

int _channel(double value) => (value * 255).round().clamp(0, 255);
