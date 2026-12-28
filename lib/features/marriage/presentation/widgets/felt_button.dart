import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';

/// A button for the card table: gold when it is the move to make, outlined
/// otherwise. Null [onPressed] greys it out.
class FeltButton extends StatelessWidget {
  const FeltButton({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    const size = Size(96, 48);
    const text = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    if (isPrimary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: MarriageColors.gold,
          foregroundColor: MarriageColors.onGold,
          disabledBackgroundColor: MarriageColors.feltLine,
          disabledForegroundColor: MarriageColors.onFeltMuted,
          minimumSize: size,
          shape: shape,
          textStyle: text,
        ),
        child: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: MarriageColors.onFelt,
        disabledForegroundColor: MarriageColors.onFeltMuted,
        side: const BorderSide(color: MarriageColors.feltLine, width: 1.5),
        minimumSize: size,
        shape: shape,
        textStyle: text,
      ),
      child: Text(label),
    );
  }
}
