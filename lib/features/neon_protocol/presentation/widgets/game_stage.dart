import 'package:flutter/material.dart';
import 'package:my_portfolio/constants/breakpoints.dart';
import 'package:my_portfolio/core/resources/styles/dark_theme.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_loader.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';

typedef GameBuilder =
    Widget Function(BuildContext context, ValueNotifier<bool> isPlaying);

/// The game on a dark panel, with a button of the page's in its corner
/// whenever a menu is up. While a level is played the view is the game's own.
///
/// Pages stay alive under the ones opened over them, so several stages can
/// exist. The one shown last takes the game from the others.
class GameStage extends StatefulWidget {
  const GameStage({
    required this.cornerButton,
    required this.isPlaying,
    this.gameBuilder,
    super.key,
  });

  static const double cornerRadius = 20;
  static const double _shortestEmbeddingWindow = 480;

  final GameCornerButton cornerButton;

  /// Set by the game to whether a level is being played.
  final ValueNotifier<bool> isPlaying;
  final GameBuilder? gameBuilder;

  /// Phones, held either way, have no room for the game inside a page.
  static bool needsWholeWindow(Size window) =>
      window.width < Breakpoints.tablet ||
      window.height < _shortestEmbeddingWindow;

  @override
  State<GameStage> createState() => _GameStageState();
}

class _GameStageState extends State<GameStage> {
  static _GameStageState? _holder;

  bool get _hasGame => _holder == this;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Off under a page that covers this one.
    if (!TickerMode.valuesOf(context).enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeGame());
  }

  @override
  void dispose() {
    if (_hasGame) _holder = null;
    super.dispose();
  }

  void _takeGame() {
    if (!mounted || _hasGame) return;
    final previous = _holder;
    setState(() => _holder = this);
    previous?._showWithoutGame();
  }

  void _showWithoutGame() => setState(() {});

  @override
  Widget build(BuildContext context) => Theme(
    data: kDarkTheme,
    child: ColoredBox(
      color: HomePalette.dark.sectionBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_hasGame)
            widget.gameBuilder?.call(context, widget.isPlaying) ??
                NeonProtocolLoader(isPlaying: widget.isPlaying)
          else
            const SizedBox.shrink(),
          Positioned(
            left: GameCornerButton.margin,
            top: GameCornerButton.margin,
            child: ValueListenableBuilder<bool>(
              valueListenable: widget.isPlaying,
              builder: (context, isPlaying, button) =>
                  Offstage(offstage: isPlaying, child: button),
              child: widget.cornerButton,
            ),
          ),
        ],
      ),
    ),
  );
}
