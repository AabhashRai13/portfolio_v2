import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// The slats of the hiding place that the player is looking out between.
class HidingView {
  /// Odd, to leave a gap at eye level, and few, to leave it tall enough to show
  /// which way a hunter across the room is facing.
  static const int _gaps = 3;
  static const double _slatShare = 0.28;
  static const double _sideShare = 0.06;

  final Paint _slat = Paint()..color = const Color(0xF20D1013);
  final Paint _litEdge = Paint()
    ..color = SchoolColors.metal.withValues(alpha: 0.45);
  final Paint _dimness = Paint()
    ..color = SchoolColors.shadow.withValues(alpha: 0.1);

  void render(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _dimness);
    final pitch = size.height / (_gaps + _slatShare);
    final slatHeight = pitch * _slatShare;
    final edgeHeight = slatHeight * 0.08;
    for (var slat = 0; slat <= _gaps; slat++) {
      final top = slat * pitch;
      canvas
        ..drawRect(Rect.fromLTWH(0, top, size.width, slatHeight), _slat)
        ..drawRect(
          Rect.fromLTWH(0, top + slatHeight, size.width, edgeHeight),
          _litEdge,
        );
    }
    final sideWidth = size.width * _sideShare;
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, sideWidth, size.height), _slat)
      ..drawRect(
        Rect.fromLTWH(size.width - sideWidth, 0, sideWidth, size.height),
        _slat,
      );
  }
}
