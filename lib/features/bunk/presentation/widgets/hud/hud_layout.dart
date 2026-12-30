import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Lays the plates out from the corners, and then puts the [prompt] right
/// above the crosshair and the [news] higher up. Those two stay in the middle
/// for as long as nothing else is there, and make room for what is.
class HudLayout extends StatelessWidget {
  const HudLayout({
    required this.map,
    required this.left,
    required this.top,
    required this.margin,
    required this.widestMessage,
    required this.prompt,
    required this.news,
    this.objective = const SizedBox.shrink(),
    this.message = const SizedBox.shrink(),
    this.detection = const SizedBox.shrink(),
    super.key,
  });

  /// Where the map is drawn. The [detection] goes below it, and below the
  /// [objective] where that reaches in under the map.
  final Rect map;

  /// Where the [objective] starts, which has the [message] below it.
  final double left;
  final double top;
  final double margin;
  final double widestMessage;

  final Widget objective;
  final Widget message;
  final Widget detection;
  final Widget prompt;
  final Widget news;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
    delegate: _Layout(
      map: map,
      left: left,
      top: top,
      margin: margin,
      widestMessage: widestMessage,
    ),
    children: [
      LayoutId(id: _Part.objective, child: objective),
      LayoutId(id: _Part.message, child: message),
      LayoutId(id: _Part.detection, child: detection),
      LayoutId(id: _Part.prompt, child: prompt),
      LayoutId(id: _Part.news, child: news),
    ],
  );
}

enum _Part { objective, message, detection, prompt, news }

class _Layout extends MultiChildLayoutDelegate {
  _Layout({
    required this.map,
    required this.left,
    required this.top,
    required this.margin,
    required this.widestMessage,
  });

  static const double _gap = 8;
  static const double _promptClearance = 38;

  /// Over the prompt and beside the map. A low screen has room for less.
  static const double _newsClearance = 88;
  static const double _mostOfTheHeight = 0.18;

  /// Two lines of either, which decides what they have to keep clear of.
  static const double _usualHeight = 50;

  /// With less than this between the others, one of them has to be covered.
  static const double _leastRoom = 140;

  final Rect map;
  final double left;
  final double top;
  final double margin;
  final double widestMessage;

  @override
  void performLayout(Size size) {
    final objective = _putDown(
      _Part.objective,
      widest: map.left - left - _gap,
      at: (_) => Offset(left, top),
    );
    final message = _putDown(
      _Part.message,
      widest: widestMessage,
      at: (_) => Offset(left, objective.bottom + _gap),
    );
    final detection = _putDown(
      _Part.detection,
      widest: size.width - 2 * margin,
      at: (own) => Offset(
        map.right - own.width,
        math.max(map.bottom, objective.bottom) + _gap,
      ),
    );
    final others = [objective, message, detection, map];
    final middle = size.height / 2;
    _putInTheMiddle(
      _Part.prompt,
      size,
      bottom: middle - _promptClearance,
      others: others,
    );
    _putInTheMiddle(
      _Part.news,
      size,
      bottom: middle - math.min(_newsClearance, size.height * _mostOfTheHeight),
      others: others,
    );
  }

  Rect _putDown(
    _Part part, {
    required double widest,
    required Offset Function(Size own) at,
  }) {
    final own = layoutChild(part, BoxConstraints(maxWidth: widest));
    final place = at(own);
    positionChild(part, place);
    return place & own;
  }

  void _putInTheMiddle(
    _Part part,
    Size size, {
    required double bottom,
    required List<Rect> others,
  }) {
    final (from, to) = _roomAt(bottom, size, others);
    final own = layoutChild(part, BoxConstraints(maxWidth: to - from));
    final x = ((size.width - own.width) / 2).clamp(from, to - own.width);
    positionChild(part, Offset(x, math.max(margin, bottom - own.height)));
  }

  (double, double) _roomAt(double bottom, Size size, List<Rect> others) {
    var (from, to) = (margin, size.width - margin);
    for (final other in others) {
      final isBeside =
          !other.isEmpty &&
          other.top < bottom &&
          other.bottom > bottom - _usualHeight;
      if (!isBeside) continue;
      if (other.center.dx < size.width / 2) {
        from = math.max(from, other.right + _gap);
      } else {
        to = math.min(to, other.left - _gap);
      }
    }
    return to - from < _leastRoom ? (from, size.width - margin) : (from, to);
  }

  @override
  bool shouldRelayout(_Layout old) =>
      old.map != map ||
      old.left != left ||
      old.top != top ||
      old.margin != margin ||
      old.widestMessage != widestMessage;
}
