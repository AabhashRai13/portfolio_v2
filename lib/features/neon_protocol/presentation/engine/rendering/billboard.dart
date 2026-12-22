import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

const double _nearestDepth = 0.2;

/// A flat picture standing in the level and always facing the player, or lying
/// level when [isFlat]. Lengths are in cells.
class Billboard {
  const Billboard({
    required this.x,
    required this.y,
    required this.frame,
    required this.width,
    this.height = 0,
    this.bottom = 0,
    this.isFlat = false,
    this.isMirrored = false,
    this.hasBody = true,
    this.light = 1,
    this.lightColor = NeonPalette.white,
    this.heat = 0,
    this.nudge = 0,
  });

  final double x;
  final double y;
  final Rect frame;
  final double width;
  final double height;

  /// Height of the lower edge above the floor.
  final double bottom;
  final bool isFlat;
  final bool isMirrored;
  final bool hasBody;

  /// Brightness of the light layer, from 0 to 1.
  final double light;
  final Color lightColor;

  /// How far the body has turned white, from 0 to 1.
  final double heat;

  /// Moves it this much nearer when sorting, to lie on top of its owner.
  final double nudge;

  /// Null when it is behind the player or lost in the fog.
  PlacedBillboard? placeIn(CameraView camera) {
    final (:depth, :screenX) = camera.project(x, y);
    if (depth < _nearestDepth || depth > viewDistance) return null;
    final scale = camera.focalLength / depth;
    final halfWidth = width / 2 * scale;
    if (isFlat) {
      final radius = width / 2;
      final nearEdge = _screenY(
        camera,
        bottom,
        math.max(_nearestDepth, depth - radius),
      );
      final farEdge = _screenY(camera, bottom, depth + radius);
      return PlacedBillboard(
        this,
        depth,
        Rect.fromLTRB(
          screenX - halfWidth,
          math.min(nearEdge, farEdge),
          screenX + halfWidth,
          math.max(nearEdge, farEdge),
        ),
      );
    }
    final foot = _screenY(camera, bottom, depth);
    return PlacedBillboard(
      this,
      depth,
      Rect.fromLTRB(
        screenX - halfWidth,
        foot - height * scale,
        screenX + halfWidth,
        foot,
      ),
    );
  }

  static double _screenY(CameraView camera, double height, double depth) =>
      camera.horizon + (0.5 - height) * camera.focalLength / depth;
}

class PlacedBillboard {
  const PlacedBillboard(this.billboard, this.depth, this.area);

  final Billboard billboard;
  final double depth;
  final Rect area;

  /// Flat ones lie under everything that stands.
  int compareTo(PlacedBillboard other) {
    if (billboard.isFlat != other.billboard.isFlat) {
      return billboard.isFlat ? -1 : 1;
    }
    return (other.depth - other.billboard.nudge).compareTo(
      depth - billboard.nudge,
    );
  }

  /// Blended over the picture, so its alpha is how much of it is hidden.
  int bodyTint(Color fog) {
    final hidden = 1 - spriteVisibility(depth);
    final heat = billboard.heat * (1 - hidden);
    final alpha = hidden + heat;
    if (alpha == 0) return 0;
    double channel(double fogChannel) => (fogChannel * hidden + heat) / alpha;
    return packColor(alpha, channel(fog.r), channel(fog.g), channel(fog.b));
  }

  int get lightTint {
    final Color(:r, :g, :b) = billboard.lightColor;
    return packColor(billboard.light * lampVisibility(depth), r, g, b);
  }
}
