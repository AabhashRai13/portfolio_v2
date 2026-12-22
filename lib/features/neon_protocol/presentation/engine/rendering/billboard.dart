import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

const double _nearestDepth = 0.2;

/// Neither behind the player nor lost in the fog.
bool isDepthInSight(double depth) =>
    depth >= _nearestDepth && depth <= viewDistance;

/// A flat picture placed on the screen, either standing and facing the player
/// or lying level. Mutable, so that each frame can reuse the last one's.
class Billboard {
  Rect frame = Rect.zero;
  double depth = 0;
  double left = 0;
  double top = 0;
  double right = 0;
  double bottom = 0;
  bool isFlat = false;
  bool isMirrored = false;
  bool hasBody = true;

  /// Brightness of the light layer, from 0 to 1.
  double light = 1;
  Color lightColor = NeonPalette.white;

  /// How far the body has turned white, from 0 to 1.
  double heat = 0;

  /// Moves it this much nearer when sorting, to lie on top of its owner.
  double nudge = 0;

  double get width => right - left;
  double get height => bottom - top;

  /// Lengths and heights above the floor are in cells.
  void stand(
    CameraView camera, {
    required double screenX,
    required double width,
    required double height,
    required double foot,
  }) {
    final scale = camera.focalLength / depth;
    isFlat = false;
    left = screenX - width / 2 * scale;
    right = screenX + width / 2 * scale;
    bottom = _screenY(camera, foot, depth);
    top = bottom - height * scale;
  }

  void lie(
    CameraView camera, {
    required double screenX,
    required double width,
    required double rise,
  }) {
    final radius = width / 2;
    final nearDepth = math.max(_nearestDepth, depth - radius);
    final nearEdge = _screenY(camera, rise, nearDepth);
    final farEdge = _screenY(camera, rise, depth + radius);
    final reach = radius * camera.focalLength / depth;
    isFlat = true;
    left = screenX - reach;
    right = screenX + reach;
    top = math.min(nearEdge, farEdge);
    bottom = math.max(nearEdge, farEdge);
  }

  static double _screenY(CameraView camera, double height, double depth) =>
      camera.horizon + (0.5 - height) * camera.focalLength / depth;

  /// Farthest first, with flat ones under everything that stands.
  static int compareForDrawing(Billboard a, Billboard b) {
    if (a.isFlat != b.isFlat) return a.isFlat ? -1 : 1;
    return (b.depth - b.nudge).compareTo(a.depth - a.nudge);
  }

  /// Blended over the picture, so its alpha is how much of it is hidden.
  int bodyTint(Color fog) {
    final hidden = 1 - spriteVisibility(depth);
    final glow = heat * (1 - hidden);
    final alpha = hidden + glow;
    if (alpha == 0) return 0;
    return packColor(
      alpha,
      (fog.r * hidden + glow) / alpha,
      (fog.g * hidden + glow) / alpha,
      (fog.b * hidden + glow) / alpha,
    );
  }

  int get lightTint => packColor(
    light * lampVisibility(depth),
    lightColor.r,
    lightColor.g,
    lightColor.b,
  );
}
