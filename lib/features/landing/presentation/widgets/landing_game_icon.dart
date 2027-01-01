import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';

/// A game's picture, square and as large as its box. The HTML phone draws
/// the same in `site/src/features/home/GameIcon.astro`.
class LandingGameIcon extends StatelessWidget {
  const LandingGameIcon({required this.game, super.key});

  final PhoneGame game;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: switch (game) {
      PhoneGame.bunk => const _BunkIcon(),
    },
    child: const SizedBox.expand(),
  );
}

/// Someone slipping out through a lit door, in the game's own colours.
class _BunkIcon extends CustomPainter {
  const _BunkIcon();

  static const double _drawnOn = 48;
  static const _wall = Color(0xFFE2A94B);
  static const _dark = Color(0xFF1D1E22);
  static const _doorway = Color(0xFFF3E9CF);
  static const _lightOnFloor = Color(0xFFB9B09A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _drawnOn, size.height / _drawnOn);
    final lightOnFloor = Path()
      ..moveTo(16, 38)
      ..lineTo(32, 38)
      ..lineTo(40, 48)
      ..lineTo(8, 48)
      ..close();
    canvas
      ..drawRect(const Rect.fromLTWH(0, 0, 48, 38), Paint()..color = _wall)
      ..drawRect(const Rect.fromLTWH(0, 38, 48, 10), Paint()..color = _dark)
      ..drawRect(const Rect.fromLTWH(16, 9, 16, 29), Paint()..color = _doorway)
      ..drawPath(lightOnFloor, Paint()..color = _lightOnFloor)
      ..drawCircle(const Offset(24, 21), 4, Paint()..color = _dark)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(19, 26, 10, 12),
          const Radius.circular(4),
        ),
        Paint()..color = _dark,
      );
  }

  @override
  bool shouldRepaint(_BunkIcon oldDelegate) => false;
}
