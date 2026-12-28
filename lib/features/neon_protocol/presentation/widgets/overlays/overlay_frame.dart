import 'dart:async';
import 'dart:math' as math;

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
    this.actions = const {},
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

  /// Buttons that stay in view under the children, however far those scroll.
  final Map<String, VoidCallback> actions;

  @override
  State<OverlayFrame> createState() => _OverlayFrameState();
}

class _OverlayFrameState extends State<OverlayFrame> {
  static const double _scrollStep = 80;
  static const double _margin = 12;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(24, 24, 24, 28);

  /// On either side of where the page scrolls away over the actions.
  static const double _gapOverActions = 12;

  /// Lower than this, the actions go side by side on a wider panel.
  static const double _roomyHeight = 440;
  static const double _widthWhenLow = 560;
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
        child: _placedPanel(),
      ),
    ),
  );

  double get _backdropAlpha => switch (_screen) {
    GameScreen.caught => 1,
    _ when _isInLevel => 0.6,
    _ => 0.15,
  };

  bool get _hasActions => widget.actions.isNotEmpty;

  bool get _isInLevel => widget.controller.world != null;

  static EdgeInsets _besidePageButton(double width) => width < 600
      ? const EdgeInsets.only(top: GameCornerButton.reach)
      : const EdgeInsets.symmetric(horizontal: GameCornerButton.reach);

  /// Before a level starts, the panel leaves the view of the first one open.
  Widget _placedPanel() => Align(
    alignment: _isInLevel ? Alignment.center : Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.all(_margin),
      child: LayoutBuilder(
        builder: (context, area) => _panelBox(
          isLow: _hasActions && area.maxHeight < _roomyHeight,
        ),
      ),
    ),
  );

  Widget _panelBox({required bool isLow}) => SizedBox(
    width: isLow ? math.max(widget.width, _widthWhenLow) : widget.width,
    // Unlike a DecoratedBox, keeps what scrolls inside its border.
    child: Container(
      decoration: const BoxDecoration(
        color: GamePalette.ink,
        border: Border(
          top: BorderSide(color: GamePalette.pencil, width: 4),
          left: BorderSide(color: GamePalette.slate, width: 2),
          right: BorderSide(color: GamePalette.slate, width: 2),
          bottom: BorderSide(color: GamePalette.slate, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(child: _scrollingPage()),
          if (_hasActions)
            Padding(
              padding: _padding.copyWith(top: _gapOverActions),
              child: MenuButtons(widget.actions, areSideBySide: isLow),
            ),
        ],
      ),
    ),
  );

  /// The bar shows only while there is more than fits.
  Widget _scrollingPage() => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: RawScrollbar(
      controller: _scroll,
      thumbVisibility: true,
      thickness: 6,
      thumbColor: GamePalette.pencil,
      crossAxisMargin: 6,
      mainAxisMargin: 8,
      child: CustomPaint(
        foregroundPainter: _ScrollFade(_scroll),
        child: SingleChildScrollView(
          controller: _scroll,
          padding: _hasActions
              ? _padding.copyWith(bottom: _gapOverActions)
              : _padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              const SizedBox(height: 20),
              ...widget.children,
            ],
          ),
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

/// Fades a page into the panel at each edge that it goes on beyond.
class _ScrollFade extends CustomPainter {
  _ScrollFade(this.scroll) : super(repaint: scroll);

  static const double _tallest = 64;

  final ScrollController scroll;

  @override
  void paint(Canvas canvas, Size size) {
    final position = scroll.position;
    _fade(canvas, size, Alignment.topCenter, position.extentBefore);
    _fade(canvas, size, Alignment.bottomCenter, position.extentAfter);
  }

  /// Grows with what is [beyond] the edge, so that it does not jump into view.
  static void _fade(Canvas canvas, Size size, Alignment edge, double beyond) {
    if (beyond <= 0) return;
    final area = edge.inscribe(
      Size(size.width, math.min(_tallest, beyond)),
      Offset.zero & size,
    );
    final gradient = LinearGradient(
      begin: edge,
      end: -edge,
      colors: [GamePalette.ink, GamePalette.ink.withValues(alpha: 0)],
    );
    canvas.drawRect(area, Paint()..shader = gradient.createShader(area));
  }

  @override
  bool shouldRepaint(_ScrollFade old) => old.scroll != scroll;
}
