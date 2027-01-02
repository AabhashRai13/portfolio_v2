import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';

/// The pane that the Games folder is made of, shut and open.
class LandingFolderGlass extends StatelessWidget {
  const LandingFolderGlass({
    required this.width,
    required this.radius,
    required this.padding,
    required this.child,
    this.height,
    this.focused = false,
    super.key,
  });

  final double width;
  final double? height;
  final double radius;
  final double padding;
  final bool focused;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).homePalette.mediaForeground;
    final shape = BorderRadius.circular(radius);

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: light.withValues(alpha: 0.18),
        borderRadius: shape,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(
          color: focused ? light : light.withValues(alpha: 0.2),
          width: focused ? 2 : 1,
        ),
      ),
      child: child,
    );
  }
}
