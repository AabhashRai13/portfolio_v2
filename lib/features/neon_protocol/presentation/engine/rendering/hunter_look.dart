import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';

/// Which picture of a hunter to show whoever looks at him from one place.
class HunterLook {
  const HunterLook(this.frame, {required this.isMirrored});

  factory HunterLook.of(
    Hunter hunter, {
    required double eyeX,
    required double eyeY,
    required double time,
  }) {
    final toEye = math.atan2(
      eyeY - hunter.position.y,
      eyeX - hunter.position.x,
    );
    return HunterLook(
      hunter.isWalking
          ? walkingFrame(_stepOf(hunter))
          : standingFrame((time * _standingFramesPerSecond).floor()),
      isMirrored: math.sin(hunter.facing - toEye) > 0,
    );
  }

  static const double _standingFramesPerSecond = 3;

  final Rect frame;

  /// Whether he faces left instead of right.
  final bool isMirrored;

  /// The walk takes two strides, one with each foot.
  static int _stepOf(Hunter hunter) =>
      (hunter.walked / (Hunter.stride * 2) * walkingFrames).floor();
}
