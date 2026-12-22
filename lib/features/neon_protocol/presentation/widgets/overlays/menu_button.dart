import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

const double menuControlHeight = 48;

const _cutCorners = BorderRadius.only(
  topRight: Radius.circular(10),
  bottomLeft: Radius.circular(10),
);

class MenuButton extends StatelessWidget {
  const MenuButton(
    this.label, {
    required this.onPressed,
    this.isPrimary = false,
    super.key,
  });

  static final Color _primaryHovered = Color.lerp(
    NeonPalette.cyan,
    NeonPalette.white,
    0.4,
  )!;

  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: MenuPressable(
      onPressed: onPressed,
      builder: ({required isHovered, required isFocused}) => DecoratedBox(
        decoration: ShapeDecoration(
          color: isPrimary
              ? (isHovered ? _primaryHovered : NeonPalette.cyan)
              : (isHovered || isFocused
                    ? NeonPalette.steelDark
                    : NeonPalette.steelShadow),
          shape: BeveledRectangleBorder(
            side: isFocused ? menuFocusEdge : BorderSide.none,
            borderRadius: _cutCorners,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: menuControlHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: SiteText.tagline(
                  isPrimary ? NeonPalette.recess : NeonPalette.white,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

const BorderSide menuFocusEdge = BorderSide(
  color: NeonPalette.white,
  width: 2,
);

/// Buttons one above the other, the first of them the primary one.
class MenuButtons extends StatelessWidget {
  const MenuButtons(this.actions, {super.key});

  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      for (final (index, MapEntry(key: label, value: onPressed))
          in actions.entries.indexed)
        MenuButton(label, onPressed: onPressed, isPrimary: index == 0),
    ],
  );
}

/// Something in a menu that a click, a tap, Enter or Space activates.
class MenuPressable extends StatefulWidget {
  const MenuPressable({
    required this.onPressed,
    required this.builder,
    super.key,
  });

  final VoidCallback onPressed;
  final Widget Function({required bool isHovered, required bool isFocused})
  builder;

  @override
  State<MenuPressable> createState() => _MenuPressableState();
}

class _MenuPressableState extends State<MenuPressable> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    mouseCursor: SystemMouseCursors.click,
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => widget.onPressed(),
      ),
    },
    onShowHoverHighlight: (isShown) => setState(() => _isHovered = isShown),
    onShowFocusHighlight: (isShown) => setState(() => _isFocused = isShown),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onPressed,
      child: widget.builder(isHovered: _isHovered, isFocused: _isFocused),
    ),
  );
}
