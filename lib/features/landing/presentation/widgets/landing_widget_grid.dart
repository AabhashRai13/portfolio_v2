import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/new_tab_keys.dart';
import 'package:url_launcher/link.dart';

/// The phone's home screen: the four pages, and the Games folder a scroll
/// below them.
class LandingWidgetGrid extends StatefulWidget {
  const LandingWidgetGrid({
    required this.onOpen,
    required this.onFollowByKey,
    required this.gamesFocus,
    super.key,
  });

  /// Opens a tile that has no page of its own, inside the phone.
  final ValueChanged<HomeTile> onOpen;

  /// Opens a page for a key press. `Link` would open it in a new tab.
  final ValueChanged<String> onFollowByKey;

  /// The Games tile's, for whoever closes its folder.
  final FocusNode gamesFocus;

  static Key keyFor(HomeTile tile) =>
      ValueKey<String>('landing-widget-${tile.name}');

  @override
  State<LandingWidgetGrid> createState() => _LandingWidgetGridState();
}

/// Owns the view model's lifetime and keeps it in step with the widget.
class _LandingWidgetGridState extends State<LandingWidgetGrid> {
  static const double _gap = 8;

  /// How much of the Games tile shows under the pages, to say there is more.
  static const double _peek = 38;
  static const double _gamesHeight = 132;

  /// As on any link of a page. Flutter would open the tile.
  static const _spaceScrollsThePage = {
    SingleActivator(LogicalKeyboardKey.space):
        DoNothingAndStopPropagationIntent(),
  };

  /// The arrow and page keys belong to the page around the phone. The
  /// screen's own scrolling would keep them.
  static final _keysScrollThePage = <Type, Action<Intent>>{
    ScrollIntent: DoNothingAction(consumesKey: false),
  };

  final Map<HomeTile, GlobalKey> _places = {
    for (final tile in HomeTile.values) tile: GlobalKey(),
  };

  late final _viewModel = LandingGridViewModel(
    onOpen: (tile) => widget.onOpen(tile),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel.reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Widget _tileFor(HomeTile tile) {
    final route = tile.route;
    if (route == null) {
      return _tile(tile, onTap: () => _viewModel.activate(tile));
    }
    return Shortcuts(
      shortcuts: _spaceScrollsThePage,
      child: Link(
        uri: Uri.base.resolve(route),
        builder: (context, followLink) => _tile(
          tile,
          isLink: true,
          onTap: () => _follow(tile, route, followLink),
        ),
      ),
    );
  }

  Widget _tile(
    HomeTile tile, {
    required VoidCallback onTap,
    bool isLink = false,
  }) => LandingTile(
    key: LandingWidgetGrid.keyFor(tile),
    tile: tile,
    active: _viewModel.isActive(tile),
    focused: _viewModel.isFocused(tile),
    isLink: isLink,
    focusNode: tile == HomeTile.games ? widget.gamesFocus : null,
    onHover: (value) => _viewModel.setHovered(tile, isHovered: value),
    onFocusChange: (value) {
      _viewModel.setFocused(tile, isFocused: value);
      if (value && _tabIsDown) _bringIntoView(tile);
    },
    onTap: onTap,
  );

  void _follow(HomeTile tile, String route, VoidCallback? followLink) {
    if (_viewModel.follow(tile) || asksForNewTab()) {
      followLink?.call();
    } else {
      widget.onFollowByKey(route);
    }
  }

  /// Tab is what brings the focus in from the page. After a click Flutter
  /// hands the first tile the focus too, and that must not scroll.
  bool get _tabIsDown => HardwareKeyboard.instance.isLogicalKeyPressed(
    LogicalKeyboardKey.tab,
  );

  /// Scrolls no further than the tile needs, and not at all if it shows.
  /// Its place is measured, since hover and focus change the tile's own size.
  void _bringIntoView(HomeTile tile) {
    for (final edge in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      unawaited(
        Scrollable.ensureVisible(
          _places[tile]!.currentContext!,
          alignmentPolicy: edge,
          duration: _viewModel.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  Widget _pressable(HomeTile tile) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      key: _places[tile],
      listenable: _viewModel,
      builder: (context, _) {
        final pressed = _viewModel.isPressed(tile);
        return AnimatedScale(
          scale: _viewModel.hoverScaleFor(tile),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          // Sinks fast on press; springs back with a little overshoot on
          // release.
          child: AnimatedScale(
            scale: _viewModel.pressScaleFor(tile),
            duration: reduceMotion
                ? Duration.zero
                : Duration(milliseconds: pressed ? 90 : 320),
            curve: pressed ? Curves.easeOutCubic : Curves.easeOutBack,
            child: Listener(
              onPointerDown: (event) => _viewModel.pointerDown(
                tile,
                position: event.position,
                buttons: event.buttons,
              ),
              onPointerMove: (event) =>
                  _viewModel.pointerMove(tile, event.position),
              onPointerUp: (_) => _viewModel.pointerUp(tile),
              onPointerCancel: (_) => _viewModel.pointerCancel(tile),
              child: _tileFor(tile),
            ),
          ),
        );
      },
    );
  }

  Widget _pages(HomeTile left, HomeTile right, {required double height}) =>
      SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            Expanded(child: _pressable(left)),
            Expanded(child: _pressable(right)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final pageHeight = (screen.maxHeight - _peek) / 2 - _gap;
      return Actions(
        actions: _keysScrollThePage,
        child: Scrollable(
          physics: const BouncingScrollPhysics(),
          // A browser gives its scrolling keys to the scroller that was last
          // pressed, and it would find this one through its semantics.
          excludeFromSemantics: true,
          viewportBuilder: (context, scrolled) => Viewport(
            offset: scrolled,
            // The phone clips its screen, a little further out than this.
            clipBehavior: Clip.none,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    _pages(HomeTile.work, HomeTile.about, height: pageHeight),
                    _pages(
                      HomeTile.writing,
                      HomeTile.contact,
                      height: pageHeight,
                    ),
                    SizedBox(
                      height: _gamesHeight,
                      child: _pressable(HomeTile.games),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
