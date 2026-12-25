import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// The slats of the hiding place that the player is looking out between, or
/// the underside of what he lies under.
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

  static const double _undersideShare = 0.17;
  static const double _legShare = 0.045;

  /// Looks out from the floor, with an edge overhead and a leg to each side.
  void renderUnderneath(Canvas canvas, Size size) {
    final edge = size.height * _undersideShare;
    final leg = size.width * _legShare;
    canvas
      ..drawRect(Offset.zero & size, _dimness)
      ..drawRect(Rect.fromLTWH(0, 0, size.width, edge), _slat)
      ..drawRect(Rect.fromLTWH(0, edge, size.width, edge * 0.05), _litEdge)
      ..drawRect(Rect.fromLTWH(0, edge, leg, size.height), _slat)
      ..drawRect(
        Rect.fromLTWH(size.width - leg, edge, leg, size.height),
        _slat,
      );
  }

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
