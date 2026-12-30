import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

const double nearestDepth = 0.2;

/// A flat picture placed on the screen, either standing and facing the player
/// or lying level. Mutable, so that each frame can reuse the last one's.
class Billboard {
  /// The sheet that the [frame] is cut from, or none for an item or a prop.
  Paint? sheet;
  bool isProp = false;

  /// How far behind it a wall may begin without hiding it. A prop against a
  /// wall would otherwise lose the side of it that turns into the wall.
  double depthSlack = 0;

  /// The player shows whatever wall the eye sees him past.
  bool isNeverHidden = false;
  Rect frame = Rect.zero;
  double depth = 0;
  double left = 0;
  double top = 0;
  double right = 0;
  double bottom = 0;
  bool isFlat = false;
  bool isMirrored = false;

  bool hasBody = true;

  /// How much of it is left, from 0 to 1, where it stands in the way.
  double opacity = 1;

  /// The light that falls on it.
  LightColor light = Daylight.fullLight;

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
    bottom = camera.floorAt(depth) - foot * scale;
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
    top = camera.floorAt(depth + radius);
    bottom = camera.floorAt(math.max(nearestDepth, depth - radius));
  }

  /// Farthest first, with flat ones under everything that stands.
  static int compareForDrawing(Billboard a, Billboard b) {
    if (a.isFlat != b.isFlat) return a.isFlat ? -1 : 1;
    return b.depth.compareTo(a.depth);
  }

  /// What its picture is multiplied by.
  int get bodyLight => packColor(opacity, light.red, light.green, light.blue);

  /// Laid over its picture: as much of the haze as is in front of it.
  int bodyHaze(DistanceFog fog) => packColor(
    opacity * (1 - fog.visibilityAt(depth)),
    haze.r,
    haze.g,
    haze.b,
  );

  int glowTint(DistanceFog fog) => packColor(
    glow * fog.visibilityAt(depth),
    glowColor.r,
    glowColor.g,
    glowColor.b,
  );
}
