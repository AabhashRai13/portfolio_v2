import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';

const double menuControlHeight = 48;

class MenuButton extends StatelessWidget {
  const MenuButton(
    this.label, {
    required this.onPressed,
    this.isPrimary = false,
    super.key,
  });

  static final Color _primaryHovered = Color.lerp(
    GamePalette.pencil,
    GamePalette.chalk,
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
        decoration: BoxDecoration(
          color: isPrimary
              ? (isHovered ? _primaryHovered : GamePalette.pencil)
              : (isHovered || isFocused
                    ? GamePalette.slateLight
                    : GamePalette.slate),
          border: isFocused
              ? const Border.fromBorderSide(menuFocusEdge)
              : const Border(bottom: _shadeUnderneath),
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
                style: GameText.pixel(
                  isPrimary ? GamePalette.ink : GamePalette.chalk,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

const BorderSide _shadeUnderneath = BorderSide(
  color: GamePalette.ink,
  width: 2,
);

const BorderSide menuFocusEdge = BorderSide(
  color: GamePalette.chalk,
  width: 2,
);

/// Buttons one above the other, or side by side where height is short. The
/// first of them is the primary one.
class MenuButtons extends StatelessWidget {
  const MenuButtons(this.actions, {this.areSideBySide = false, super.key});

  static const double _gap = 8;

  final Map<String, VoidCallback> actions;
  final bool areSideBySide;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final (index, MapEntry(key: label, value: onPressed))
          in actions.entries.indexed)
        MenuButton(label, onPressed: onPressed, isPrimary: index == 0),
    ];
    return areSideBySide
        ? Wrap(spacing: _gap, runSpacing: _gap, children: buttons)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: buttons,
          );
  }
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
