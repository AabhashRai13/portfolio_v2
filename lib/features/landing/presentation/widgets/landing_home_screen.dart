import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_games_folder.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';

/// The tiles, and the Games folder when it is open over them.
class LandingHomeScreen extends StatefulWidget {
  const LandingHomeScreen({
    required this.gamesOpen,
    required this.onOpen,
    required this.onCloseGames,
    required this.onFollowByKey,
    required this.focusesContact,
    super.key,
  });

  final bool gamesOpen;

  /// Opens a tile that has no page of its own.
  final ValueChanged<HomeTile> onOpen;
  final VoidCallback onCloseGames;

  /// Opens a page for a key press.
  final ValueChanged<String> onFollowByKey;
  final bool focusesContact;

  @override
  State<LandingHomeScreen> createState() => _LandingHomeScreenState();
}

/// Owns the focus that goes to the first game as the folder opens, and back to
/// the shut one when a key closes it.
class _LandingHomeScreenState extends State<LandingHomeScreen> {
  static const double _blurBehindFolder = 16;

  final _gamesFocus = FocusNode();
  final _firstGameFocus = FocusNode();

  @override
  void didUpdateWidget(LandingHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.gamesOpen && !oldWidget.gamesOpen) _giveFocus(_firstGameFocus);
  }

  @override
  void dispose() {
    _gamesFocus.dispose();
    _firstGameFocus.dispose();
    super.dispose();
  }

  void _closeGamesByKey() {
    widget.onCloseGames();
    _giveFocus(_gamesFocus);
  }

  /// After the frame that lifts its [ExcludeFocus].
  void _giveFocus(FocusNode node) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) node.requestFocus();
      });

  Widget _tiles() => LandingWidgetGrid(
    onOpen: widget.onOpen,
    onFollowByKey: widget.onFollowByKey,
    gamesFocus: _gamesFocus,
    focusesContact: widget.focusesContact,
  );

  Widget _behindFolder(Widget tiles, double opened) => ExcludeFocus(
    excluding: widget.gamesOpen,
    child: ImageFiltered(
      enabled: opened > 0,
      imageFilter: ImageFilter.blur(
        sigmaX: _blurBehindFolder * opened,
        sigmaY: _blurBehindFolder * opened,
      ),
      child: tiles,
    ),
  );

  /// While it closes only its picture is left.
  Widget _folder(double opened) => ExcludeFocus(
    excluding: !widget.gamesOpen,
    child: ExcludeSemantics(
      excluding: !widget.gamesOpen,
      child: IgnorePointer(
        ignoring: !widget.gamesOpen,
        child: BlockSemantics(
          blocking: widget.gamesOpen,
          child: LandingGamesFolder(
            opened: opened,
            onClose: widget.onCloseGames,
            onCloseByKey: _closeGamesByKey,
            onFollowByKey: widget.onFollowByKey,
            firstGameFocus: _firstGameFocus,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: widget.gamesOpen ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    child: _tiles(),
    builder: (context, opened, tiles) => Stack(
      clipBehavior: Clip.none,
      children: [
        _behindFolder(tiles!, opened),
        if (widget.gamesOpen || opened > 0)
          Positioned.fill(
            left: -LandingPhone.screenInset,
            top: -LandingPhone.screenInset,
            right: -LandingPhone.screenInset,
            bottom: -LandingPhone.screenInset,
            child: _folder(opened),
          ),
      ],
    ),
  );
}
