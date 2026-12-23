import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hand_sprite.dart';

/// Draws the player's hand, with a football in it if he carries one.
class HandRenderer {
  HandRenderer(this._art);

  /// As shares of the screen's height and width.
  static const double _height = 0.42;
  static const double _widest = 0.4;
  static const double _centreAcross = 0.76;

  /// In texels.
  static const double _bobAcross = 3;
  static const double _bobDown = 4;

  final GameArt _art;

  void render(
    Canvas canvas,
    Size size,
    Player player, {
    required bool reducedMotion,
  }) {
    if (player.isHiding) return;
    final frame =
        (player.balls > 0 ? HandPose.holdingBall : HandPose.empty).frame;
    final scale = math.min(
      size.height * _height / handFrameSize.height,
      size.width * _widest / handFrameSize.width,
    );
    canvas
      ..save()
      ..translate(
        size.width * _centreAcross - handFrameSize.width * scale / 2,
        size.height - handFrameSize.height * scale,
      )
      ..scale(scale)
      ..translate(-frame.left, 0);
    if (!reducedMotion) _bob(canvas, player.bobPhase);
    canvas
      ..drawRect(frame, _art.hand)
      ..restore();
  }

  /// Only ever downwards, so the cut end of the arm never shows.
  static void _bob(Canvas canvas, double bobPhase) {
    final step = bobPhase / Player.stride * math.pi;
    canvas.translate(
      math.sin(step) * _bobAcross,
      (1 - math.cos(step * 2)) / 2 * _bobDown,
    );
  }
}
