import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';

/// A suit drawn as a shape, so no symbol font has to be fetched for it.
class SuitMark extends StatelessWidget {
  const SuitMark({required this.suit, required this.size, super.key});

  final Suit suit;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _SuitPainter(suit),
  );
}

class _SuitPainter extends CustomPainter {
  const _SuitPainter(this.suit);

  final Suit suit;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = suit.isRed ? MarriageColors.redSuit : MarriageColors.blackSuit;
    canvas
      ..scale(size.width, size.height)
      ..drawPath(_shape, paint);
  }

  Path get _shape => switch (suit) {
    Suit.hearts => _heart,
    Suit.diamonds => _diamond,
    Suit.spades => _spade,
    Suit.clubs => _club,
  };

  static final Path _heart = Path()
    ..moveTo(0.5, 0.95)
    ..cubicTo(0.15, 0.65, 0, 0.45, 0, 0.28)
    ..cubicTo(0, 0.12, 0.12, 0.02, 0.26, 0.02)
    ..cubicTo(0.38, 0.02, 0.46, 0.1, 0.5, 0.2)
    ..cubicTo(0.54, 0.1, 0.62, 0.02, 0.74, 0.02)
    ..cubicTo(0.88, 0.02, 1, 0.12, 1, 0.28)
    ..cubicTo(1, 0.45, 0.85, 0.65, 0.5, 0.95)
    ..close();

  static final Path _diamond = Path()
    ..moveTo(0.5, 0)
    ..lineTo(0.9, 0.5)
    ..lineTo(0.5, 1)
    ..lineTo(0.1, 0.5)
    ..close();

  static final Path _spade = Path()
    ..moveTo(0.5, 0.02)
    ..cubicTo(0.85, 0.3, 1, 0.45, 1, 0.6)
    ..cubicTo(1, 0.74, 0.9, 0.82, 0.77, 0.82)
    ..cubicTo(0.67, 0.82, 0.6, 0.78, 0.55, 0.7)
    ..lineTo(0.62, 0.98)
    ..lineTo(0.38, 0.98)
    ..lineTo(0.45, 0.7)
    ..cubicTo(0.4, 0.78, 0.33, 0.82, 0.23, 0.82)
    ..cubicTo(0.1, 0.82, 0, 0.74, 0, 0.6)
    ..cubicTo(0, 0.45, 0.15, 0.3, 0.5, 0.02)
    ..close();

  static final Path _club = Path()
    ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.26), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.24, 0.58), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.76, 0.58), radius: 0.23))
    ..addRect(const Rect.fromLTWH(0.4, 0.4, 0.2, 0.3))
    ..moveTo(0.5, 0.55)
    ..lineTo(0.63, 0.98)
    ..lineTo(0.37, 0.98)
    ..close();

  @override
  bool shouldRepaint(_SuitPainter oldDelegate) => oldDelegate.suit != suit;
}
