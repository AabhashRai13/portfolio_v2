import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';

/// The panel that every menu is drawn in, worked by mouse, touch or keyboard.
class OverlayFrame extends StatefulWidget {
  const OverlayFrame({
    required this.controller,
    required this.title,
    required this.children,
    this.titleColor = NeonPalette.white,
    this.titleSize = 44,
    this.width = 400,
    super.key,
  });

  final NeonProtocolController controller;
  final String title;
  final Color titleColor;
  final double titleSize;
  final double width;
  final List<Widget> children;

  @override
  State<OverlayFrame> createState() => _OverlayFrameState();
}

class _OverlayFrameState extends State<OverlayFrame> {
  static const double _scrollStep = 80;

  static const Map<ShortcutActivator, Intent> _keys = {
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
    // On the web, Flutter lets Enter press buttons but no other controls.
    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  };

  final FocusNode _panel = FocusNode(
    debugLabel: 'Menu',
    canRequestFocus: false,
    skipTraversal: true,
  );
  final ScrollController _scroll = ScrollController();
  FocusScopeNode? _gameScope;

  GameScreen get _screen => widget.controller.screen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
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
    _gameScope?.removeListener(_takeFocus);
    _panel.dispose();
    _scroll.dispose();
    super.dispose();
  }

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
          child: Focus(focusNode: _panel, child: _overGame()),
        ),
      ),
    ),
  );

  /// Before a level starts, the panel leaves the view of the first one open.
  Widget _overGame() {
    final isInLevel = widget.controller.world != null;
    return Material(
      color: NeonPalette.recess.withValues(alpha: isInLevel ? 0.6 : 0.3),
      child: LayoutBuilder(
        builder: (context, area) => SingleChildScrollView(
          controller: _scroll,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: area.maxHeight,
              minWidth: area.maxWidth,
            ),
            child: Align(
              alignment: isInLevel ? Alignment.center : Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: area.maxWidth < 600 ? 12 : 40,
                  vertical: 12,
                ),
                child: _panelBox(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panelBox() => SizedBox(
    width: widget.width,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: NeonPalette.recess,
        shape: BeveledRectangleBorder(
          side: BorderSide(color: NeonPalette.steelEdge.withValues(alpha: 0.4)),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(24),
          ),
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
              style: SiteText.display(
                widget.titleColor,
                size: widget.titleSize,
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
