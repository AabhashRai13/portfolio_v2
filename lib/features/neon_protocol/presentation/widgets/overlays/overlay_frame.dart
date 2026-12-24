import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';

/// The panel that every menu is drawn in, worked by mouse, touch or keyboard.
class OverlayFrame extends StatefulWidget {
  const OverlayFrame({
    required this.controller,
    required this.title,
    required this.children,
    this.titleScale = 4,
    this.width = 400,
    this.ignoresFirstPresses = false,
    super.key,
  });

  final NeonProtocolController controller;
  final String title;

  /// How many pixels wide each pixel of the title is.
  final int titleScale;
  final double width;

  /// Keeps what was pressed as the level ended from pressing a button.
  final bool ignoresFirstPresses;
  final List<Widget> children;

  @override
  State<OverlayFrame> createState() => _OverlayFrameState();
}

class _OverlayFrameState extends State<OverlayFrame> {
  static const double _scrollStep = 80;
  static const Duration _ignoredTime = Duration(milliseconds: 600);

  // On the web, Flutter lets Enter press buttons but no other controls.
  static const List<LogicalKeyboardKey> _activationKeys = [
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
  ];

  static const Map<ShortcutActivator, Intent> _arrowKeys = {
    SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
      TraversalDirection.up,
    ),
    SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
      TraversalDirection.down,
    ),
    SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
      TraversalDirection.left,
    ),
    SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(
      TraversalDirection.right,
    ),
  };

  final FocusNode _panel = FocusNode(
    debugLabel: 'Menu',
    canRequestFocus: false,
    skipTraversal: true,
  );
  final ScrollController _scroll = ScrollController();
  FocusScopeNode? _gameScope;
  late bool _isIgnoringPresses = widget.ignoresFirstPresses;
  Timer? _ignoring;

  GameScreen get _screen => widget.controller.screen;

  Map<ShortcutActivator, Intent> get _keys => {
    ..._arrowKeys,
    for (final key in _activationKeys) ...{
      if (!_isIgnoringPresses)
        SingleActivator(key, includeRepeats: false): const ActivateIntent(),
      // Left alone, repeats would reach the app's own shortcuts and activate.
      SingleActivator(key): const DoNothingIntent(),
    },
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
    if (_isIgnoringPresses) _ignoring = Timer(_ignoredTime, _acceptPresses);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _gameScope?.removeListener(_takeFocus);
    _gameScope = FocusScope.of(context)
      ..addListener(_takeFocus)
      // Tab goes on to the page after the last control.
      ..traversalEdgeBehavior = TraversalEdgeBehavior.parentScope;
  }

  @override
  void dispose() {
    _ignoring?.cancel();
    _gameScope?.removeListener(_takeFocus);
    _panel.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _acceptPresses() => setState(() => _isIgnoringPresses = false);

  /// Focuses the first control once the game has the focus, and never takes it
  /// from the rest of the page.
  void _takeFocus() {
    if (!mounted || _screen == GameScreen.playing) return;
    if (!_gameScope!.hasFocus || _panel.hasFocus) return;
    _panel.traversalDescendants.firstOrNull?.requestFocus();
  }

  void _onEscape() => _screen == GameScreen.paused
      ? widget.controller.resume()
      : widget.controller.back();

  void _moveFocusOrScroll(DirectionalFocusIntent intent) {
    final direction = intent.direction;
    if (primaryFocus?.focusInDirection(direction) ?? false) return;
    final step = switch (direction) {
      TraversalDirection.up => -_scrollStep,
      TraversalDirection.down => _scrollStep,
      TraversalDirection.left || TraversalDirection.right => 0,
    };
    final position = _scroll.position;
    _scroll.jumpTo(
      (position.pixels + step).clamp(0, position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
          _onEscape,
    },
    child: Shortcuts(
      shortcuts: _keys,
      child: Actions(
        actions: {
          DirectionalFocusIntent: CallbackAction<DirectionalFocusIntent>(
            onInvoke: _moveFocusOrScroll,
          ),
        },
        // Leaves up and down to move past a slider instead of changing it.
        child: MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(navigationMode: NavigationMode.directional),
          child: Focus(
            focusNode: _panel,
            child: AbsorbPointer(
              absorbing: _isIgnoringPresses,
              child: _overGame(),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _overGame() => Material(
    color: GamePalette.ink.withValues(alpha: _backdropAlpha),
    child: LayoutBuilder(
      builder: (context, area) => Padding(
        padding: _besidePageButton(area.maxWidth),
        child: _scrollingPanel(),
      ),
    ),
  );

  double get _backdropAlpha => switch (_screen) {
    GameScreen.caught => 1,
    _ when _isInLevel => 0.6,
    _ => 0.15,
  };

  bool get _isInLevel => widget.controller.world != null;

  static EdgeInsets _besidePageButton(double width) => width < 600
      ? const EdgeInsets.only(top: GameCornerButton.reach)
      : const EdgeInsets.symmetric(horizontal: GameCornerButton.reach);

  /// Before a level starts, the panel leaves the view of the first one open.
  Widget _scrollingPanel() => LayoutBuilder(
    builder: (context, area) => SingleChildScrollView(
      controller: _scroll,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: area.maxHeight,
          minWidth: area.maxWidth,
        ),
        child: Align(
          alignment: _isInLevel ? Alignment.center : Alignment.centerLeft,
          child: Padding(padding: const EdgeInsets.all(12), child: _panelBox()),
        ),
      ),
    ),
  );

  Widget _panelBox() => SizedBox(
    width: widget.width,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: GamePalette.ink,
        border: Border(
          top: BorderSide(color: GamePalette.pencil, width: 4),
          left: BorderSide(color: GamePalette.slate, width: 2),
          right: BorderSide(color: GamePalette.slate, width: 2),
          bottom: BorderSide(color: GamePalette.slate, width: 2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_header(), const SizedBox(height: 20), ...widget.children],
        ),
      ),
    ),
  );

  Widget _header() => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Semantics(
            header: true,
            child: Text(
              widget.title,
              style: GameText.pixel(
                GamePalette.chalk,
                scale: widget.titleScale,
              ),
            ),
          ),
        ),
      ),
      if (_screen.isSideScreen) ...[
        const SizedBox(width: 12),
        MenuButton('Back', onPressed: widget.controller.back),
      ],
    ],
  );
}
