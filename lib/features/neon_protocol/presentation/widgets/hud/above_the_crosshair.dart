import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Keeps the [prompt] right above the crosshair and the [plate] higher up,
/// both in the middle for as long as that is clear of [reservedLeft] and
/// [reservedRight].
class AboveTheCrosshair extends StatelessWidget {
  const AboveTheCrosshair({
    required this.prompt,
    required this.plate,
    required this.reservedLeft,
    required this.reservedRight,
    required this.margin,
    super.key,
  });

  final Widget prompt;
  final Widget plate;

  /// How much of each side of the screen is taken by something else.
  final double reservedLeft;
  final double reservedRight;
  final double margin;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
    delegate: _Layout(
      reservedLeft: reservedLeft,
      reservedRight: reservedRight,
      margin: margin,
    ),
    children: [
      LayoutId(id: _Part.prompt, child: prompt),
      LayoutId(id: _Part.plate, child: plate),
    ],
  );
}

enum _Part { prompt, plate }

class _Layout extends MultiChildLayoutDelegate {
  _Layout({
    required this.reservedLeft,
    required this.reservedRight,
    required this.margin,
  });

  static const double _promptClearance = 38;

  /// Over the prompt and beside the map. A low screen has room for less.
  static const double _plateClearance = 88;
  static const double _mostOfTheHeight = 0.18;

  final double reservedLeft;
  final double reservedRight;
  final double margin;

  @override
  void performLayout(Size size) {
    final middle = size.height / 2;
    _place(
      _Part.prompt,
      size,
      bottom: middle - _promptClearance,
      right: size.width - margin,
    );
    _place(
      _Part.plate,
      size,
      bottom:
          middle - math.min(_plateClearance, size.height * _mostOfTheHeight),
      right: size.width - reservedRight,
    );
  }

  void _place(
    _Part part,
    Size size, {
    required double bottom,
    required double right,
  }) {
    final room = math.max(0, right - reservedLeft).toDouble();
    final own = layoutChild(part, BoxConstraints(maxWidth: room));
    final left = ((size.width - own.width) / 2).clamp(
      reservedLeft,
      math.max(reservedLeft, right - own.width),
    );
    positionChild(
      part,
      Offset(left.toDouble(), math.max(margin, bottom - own.height)),
    );
  }

  @override
  bool shouldRelayout(_Layout old) =>
      old.reservedLeft != reservedLeft ||
      old.reservedRight != reservedRight ||
      old.margin != margin;
}
