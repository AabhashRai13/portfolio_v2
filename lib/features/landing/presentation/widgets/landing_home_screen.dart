import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_games_folder.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';

/// The tiles, and the Games folder when it is open over them.
class LandingHomeScreen extends StatelessWidget {
  const LandingHomeScreen({
    required this.gamesOpen,
    required this.onOpen,
    required this.onCloseGames,
    required this.onFollowByKey,
    super.key,
  });

  final bool gamesOpen;

  /// Opens a tile that has no page of its own.
  final ValueChanged<HomeTile> onOpen;
  final VoidCallback onCloseGames;

  /// Opens a page for a key press.
  final ValueChanged<String> onFollowByKey;

  static const double _blurBehindFolder = 9;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: gamesOpen ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    child: LandingWidgetGrid(onOpen: onOpen, onFollowByKey: onFollowByKey),
    builder: (context, opened, tiles) => Stack(
      clipBehavior: Clip.none,
      children: [
        ImageFiltered(
          enabled: opened > 0,
          imageFilter: ImageFilter.blur(
            sigmaX: _blurBehindFolder * opened,
            sigmaY: _blurBehindFolder * opened,
          ),
          child: tiles,
        ),
        if (opened > 0)
          Positioned.fill(
            left: -LandingPhone.screenInset,
            top: -LandingPhone.screenInset,
            right: -LandingPhone.screenInset,
            bottom: -LandingPhone.screenInset,
            child: IgnorePointer(
              ignoring: !gamesOpen,
              child: LandingGamesFolder(
                opened: opened,
                onClose: onCloseGames,
                onFollowByKey: onFollowByKey,
              ),
            ),
          ),
      ],
    ),
  );
}
