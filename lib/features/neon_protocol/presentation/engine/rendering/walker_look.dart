import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:vector_math/vector_math.dart';

/// Which picture of somebody to show whoever looks at him from one place.
class WalkerLook {
  const WalkerLook(this.view, this.frame, {required this.isMirrored});

  factory WalkerLook.ofHunter(
    Hunter hunter, {
    required double eyeX,
    required double eyeY,
    required double time,
  }) => WalkerLook._seen(
    at: hunter.position,
    facing: hunter.facing,
    eyeX: eyeX,
    eyeY: eyeY,
    frame: hunter.isWalking
        ? _walkingFrame(hunter.walked, Hunter.stride)
        : _standingFrame(time),
  );

  factory WalkerLook.ofPlayer(
    Player player, {
    required double eyeX,
    required double eyeY,
    required double time,
  }) => WalkerLook._seen(
    at: player.position,
    facing: player.heading,
    eyeX: eyeX,
    eyeY: eyeY,
    frame: isCrouched(player)
        ? _crouchedFrame(player, time)
        : player.isMoving
        ? _walkingFrame(player.bobPhase, Player.stride)
        : _standingFrame(time),
  );

  factory WalkerLook._seen({
    required Vector2 at,
    required double facing,
    required double eyeX,
    required double eyeY,
    required Rect frame,
  }) {
    final toEye = math.atan2(eyeY - at.y, eyeX - at.x);
    final turnedFromEye = _betweenHalfTurns(facing - toEye);
    final view = _viewTurned(turnedFromEye.abs());
    return WalkerLook(
      view,
      frame,
      isMirrored: view.facesSideways && turnedFromEye > 0,
    );
  }

  /// The views are an eighth of a turn apart.
  static const double _betweenViews = math.pi / 4;

  final WalkerView view;
  final Rect frame;

  /// Whether he faces left instead of right.
  final bool isMirrored;

  /// Whether his picture is on the crouching sheets, where he also gets down
  /// and up again.
  static bool isCrouched(Player player) =>
      player.crouch > 0 && !player.isCrawling;

  static Rect _crouchedFrame(Player player, double time) {
    if (player.crouch < 1) return gettingDownFrame(player.crouch);
    if (!player.isMoving) {
      return crouchingFrame((time * standingFramesPerSecond).floor());
    }
    return creepingFrame(
      _frameOfWalk(player.bobPhase, Player.stride, creepingFrames),
    );
  }

  /// Each view is shown to whoever stands nearest to where it was drawn from.
  static WalkerView _viewTurned(double radiansFromEye) =>
      WalkerView.values[(radiansFromEye / _betweenViews).round()];

  static double _betweenHalfTurns(double radians) =>
      (radians + math.pi) % (2 * math.pi) - math.pi;

  /// The walk takes two strides, one with each foot.
  static int _frameOfWalk(double walked, double stride, int frames) =>
      (walked / (stride * 2) * frames).floor();

  static Rect _walkingFrame(double walked, double stride) =>
      walkingFrame(_frameOfWalk(walked, stride, walkingFrames));

  static Rect _standingFrame(double time) =>
      standingFrame((time * standingFramesPerSecond).floor());
}
