import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:vector_math/vector_math.dart';

/// Which picture of somebody to show whoever looks at him from one place.
class WalkerLook {
  const WalkerLook(
    this.view,
    this.frame, {
    required this.isMirrored,
    this.footRoom = hunterFootRoom,
  });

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
    frame: switch (postureOf(player)) {
      Posture.standing =>
        player.isMoving
            ? _walkingFrame(player.bobPhase, Player.stride)
            : _standingFrame(time),
      Posture.crouching => _lowFrame(crouchFrames, player, time, from: 0),
      Posture.crawling => _lowFrame(crawlFrames, player, time, from: 1),
    },
    footRoom: postureOf(player) == Posture.crawling
        ? crawlFrames.footRoom
        : hunterFootRoom,
  );

  factory WalkerLook._seen({
    required Vector2 at,
    required double facing,
    required double eyeX,
    required double eyeY,
    required Rect frame,
    double footRoom = hunterFootRoom,
  }) {
    final toEye = math.atan2(eyeY - at.y, eyeX - at.x);
    final turnedFromEye = _betweenHalfTurns(facing - toEye);
    final view = _viewTurned(turnedFromEye.abs());
    return WalkerLook(
      view,
      frame,
      isMirrored: view.facesSideways && turnedFromEye > 0,
      footRoom: footRoom,
    );
  }

  /// The views are an eighth of a turn apart.
  static const double _betweenViews = math.pi / 4;

  final WalkerView view;
  final Rect frame;

  /// How many pixels of the frame are below the floor where he is.
  final double footRoom;

  /// Whether he faces left instead of right.
  final bool isMirrored;

  /// Whose sheet has his picture, which also shows him getting that far down.
  static Posture postureOf(Player player) => switch (player.lowness) {
    0 => Posture.standing,
    <= 1 => Posture.crouching,
    _ => Posture.crawling,
  };

  static Rect _lowFrame(
    LowFrames frames,
    Player player,
    double time, {
    required double from,
  }) {
    final wayDown = player.lowness - from;
    if (wayDown < 1) return frames.onTheWayDown(wayDown);
    if (!player.isMoving) {
      return frames.keepingStill((time * standingFramesPerSecond).floor());
    }
    return frames.onTheMove(
      _frameOfWalk(player.bobPhase, Player.stride, LowFrames.moving),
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
