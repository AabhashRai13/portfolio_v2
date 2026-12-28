import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';

/// The green baize everything at the table sits on. It fills the space it
/// is given and scrolls when the cards need more.
class FeltTable extends StatelessWidget {
  const FeltTable({required this.builder, super.key});

  static const EdgeInsets _padding = EdgeInsets.all(14);

  /// Built with the width left for content.
  final Widget Function(BuildContext context, double width) builder;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: const RadialGradient(
        radius: 1.1,
        colors: [MarriageColors.felt, MarriageColors.feltDeep],
      ),
    ),
    child: LayoutBuilder(
      builder: (context, area) => SingleChildScrollView(
        padding: _padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: area.maxHeight - _padding.vertical,
            minWidth: area.maxWidth - _padding.horizontal,
          ),
          child: builder(context, area.maxWidth - _padding.horizontal),
        ),
      ),
    ),
  );
}
