import 'dart:math' as math;
import 'dart:ui';

enum RenderDetail {
  low(rayCount: 240, floorRows: 90, mostPixels: 480 * 270, hasGrain: false),
  medium(rayCount: 360, floorRows: 140, mostPixels: 960 * 540, hasGrain: false),
  high(rayCount: 640, floorRows: 220),
  finest(rayCount: 640, floorRows: 220, glows: true);

  const RenderDetail({
    required this.rayCount,
    required this.floorRows,
    this.mostPixels,
    this.hasGrain = true,
    this.glows = false,
  });

  final int rayCount;
  final int floorRows;

  /// How many pixels the world is drawn with before it is blown up to fill
  /// the view, or none where it is drawn with as many as the view has.
  final int? mostPixels;
  final bool hasGrain;

  /// Whether what is bright glows, which takes drawing the world twice.
  final bool glows;

  /// The length of a view of [size] to draw the world at, as a share of its
  /// own, on a screen with so many [pixelsPerPoint].
  double shareOf(Size size, {required double pixelsPerPoint}) {
    final mostPixels = this.mostPixels;
    if (mostPixels == null || size.isEmpty) return 1;
    final pixels = size.width * size.height * pixelsPerPoint * pixelsPerPoint;
    return math.min(1, math.sqrt(mostPixels / pixels));
  }
}
