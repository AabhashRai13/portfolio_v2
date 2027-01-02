import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_folder_icon.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_icon.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/new_tab_keys.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/previews/about_tile_preview.dart';
import 'package:url_launcher/link.dart';

/// The phone's home screen: the four pages, and the Games folder below them.
class LandingWidgetGrid extends StatefulWidget {
  const LandingWidgetGrid({
    required this.onOpen,
    required this.onFollowByKey,
    required this.gamesFocus,
    required this.focusesContact,
    super.key,
  });

  /// Opens a tile that has no page of its own, inside the phone.
  final ValueChanged<HomeTile> onOpen;

  /// Opens a page for a key press. `Link` would open it in a new tab.
  final ValueChanged<String> onFollowByKey;

  /// The shut folder's, for whoever closes it.
  final FocusNode gamesFocus;

  /// The tiles arrive with the focus on Contact.
  final bool focusesContact;

  static Key keyFor(HomeTile tile) =>
      ValueKey<String>('landing-widget-${tile.name}');

  /// What the tiles show that arrives later than the app itself.
  static final List<ImageProvider> pictures = [
    AboutTilePreview.picture,
    for (final game in PhoneGame.values) LandingGameIcon.pictureOf(game),
  ];

  @override
  State<LandingWidgetGrid> createState() => _LandingWidgetGridState();
}

/// Owns the view model's lifetime and keeps it in step with the widget.
class _LandingWidgetGridState extends State<LandingWidgetGrid> {
  static const double _gap = 8;

  /// As on any link of a page. Flutter would open the tile.
  static const _spaceScrollsThePage = {
    SingleActivator(LogicalKeyboardKey.space):
        DoNothingAndStopPropagationIntent(),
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
    if (tile == HomeTile.games) return _folder(tile);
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
    autofocus: widget.focusesContact && tile == HomeTile.contact,
    onHover: (value) => _viewModel.setHovered(tile, isHovered: value),
    onFocusChange: (value) => _viewModel.setFocused(tile, isFocused: value),
    onTap: onTap,
  );

  Widget _folder(HomeTile tile) => LandingFolderIcon(
    key: LandingWidgetGrid.keyFor(tile),
    focused: _viewModel.isFocused(tile),
    focusNode: widget.gamesFocus,
    onHover: (value) => _viewModel.setHovered(tile, isHovered: value),
    onFocusChange: (value) => _viewModel.setFocused(tile, isFocused: value),
    onTap: () => _viewModel.activate(tile),
  );

  void _follow(HomeTile tile, String route, VoidCallback? followLink) {
    if (_viewModel.follow(tile) || asksForNewTab()) {
      followLink?.call();
    } else {
      widget.onFollowByKey(route);
    }
  }

  Widget _pressable(HomeTile tile) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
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

  Widget _pages(HomeTile left, HomeTile right) => Expanded(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _gap,
      children: [
        Expanded(child: _pressable(left)),
        Expanded(child: _pressable(right)),
      ],
    ),
  );

  // Nothing here scrolls: a scrollable would keep Page Down and the arrow keys,
  // which belong to the page around the phone.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: _gap,
    children: [
      _pages(HomeTile.work, HomeTile.about),
      _pages(HomeTile.writing, HomeTile.contact),
      _pressable(HomeTile.games),
    ],
  );
}
