import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A [ScrollBehavior] that enables mouse-drag scrolling on web and uses
/// clamping physics (no overscroll bounce) across all platforms.
///
/// Trackpad is intentionally excluded from [dragDevices] — trackpad scroll
/// events are handled via [PointerScrollEvent] only. Including trackpad in
/// both drag and pointer-scroll paths causes double-processing and bounce.
class PortfolioScrollBehavior extends MaterialScrollBehavior {
  const PortfolioScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}
