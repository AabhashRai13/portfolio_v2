import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

const double nearestDepth = 0.2;

/// A flat picture placed on the screen, either standing and facing the player
/// or lying level. Mutable, so that each frame can reuse the last one's.
class Billboard {
  /// Whose sheet the [frame] is cut from, or none for an item or a prop.
  HunterProfile? hunter;
  bool isProp = false;

  /// How far behind it a wall may begin without hiding it. A prop against a
  /// wall would otherwise lose the side of it that turns into the wall.
  double depthSlack = 0;
  Rect frame = Rect.zero;
  double depth = 0;
  double left = 0;
  double top = 0;
  double right = 0;
  double bottom = 0;
  bool isFlat = false;
  bool isMirrored = false;
  bool hasBody = true;

  /// How much daylight falls on it, from 0 to 1.
  double daylight = 1;

  /// How much light it gives, from 0 to 1.
  double glow = 0;
  Color glowColor = SchoolColors.white;

  /// What it fades into with distance.
  Color haze = SchoolColors.white;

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
    bottom = _floorAt(camera, depth) - foot * scale;
    top = bottom - height * scale;
  }

  void lie(
    CameraView camera, {
    required double screenX,
    required double width,
  }) {
    final radius = width / 2;
    final reach = radius * camera.focalLength / depth;
    isFlat = true;
    left = screenX - reach;
    right = screenX + reach;
    top = _floorAt(camera, depth + radius);
    bottom = _floorAt(camera, math.max(nearestDepth, depth - radius));
  }

  static double _floorAt(CameraView camera, double depth) =>
      camera.horizon + 0.5 * camera.focalLength / depth;

  /// Farthest first, with flat ones under everything that stands.
  static int compareForDrawing(Billboard a, Billboard b) {
    if (a.isFlat != b.isFlat) return a.isFlat ? -1 : 1;
    return b.depth.compareTo(a.depth);
  }

  /// Blended over the picture, so its alpha is how much of it is hidden, by
  /// darkness and by the haze in front of it.
  int bodyTint(DistanceFog fog) {
    final visible = fog.visibilityAt(depth);
    final hidden = 1 - visible * daylight;
    if (hidden <= 0) return 0;
    final hazeShare = (1 - visible) / hidden;
    return packColor(
      hidden,
      haze.r * hazeShare,
      haze.g * hazeShare,
      haze.b * hazeShare,
    );
  }

  int glowTint(DistanceFog fog) => packColor(
    glow * fog.visibilityAt(depth),
    glowColor.r,
    glowColor.g,
    glowColor.b,
  );
}
