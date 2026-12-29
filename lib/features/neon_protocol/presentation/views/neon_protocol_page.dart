import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/navigation/site_navigation.dart';
import 'package:my_portfolio/app/navigation/site_section.dart';
import 'package:my_portfolio/app/navigation/site_page.dart';
import 'package:my_portfolio/app/navigation/site_text_link.dart';
import 'package:my_portfolio/app/navigation/site_top_bar.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/constants/breakpoints.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_title.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_stage.dart';

/// The game under the site's top bar, or alone in the window once expanded.
class NeonProtocolPage extends StatefulWidget {
  const NeonProtocolPage({this.gameBuilder, super.key});

  final GameBuilder? gameBuilder;

  @override
  State<NeonProtocolPage> createState() => _NeonProtocolPageState();
}

class _NeonProtocolPageState extends State<NeonProtocolPage> {
  static const double _maxWidth = 1080;
  static const double _widestShape = 16 / 9;
  static const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(24, 12, 24, 24);

  late bool _isExpanded = GameStage.needsWholeWindow(
    MediaQuery.sizeOf(context),
  );

  final ValueNotifier<bool> _isPlaying = ValueNotifier(false);

  @override
  void dispose() {
    _isPlaying.dispose();
    super.dispose();
  }

  void _toggleExpanded() => setState(() => _isExpanded = !_isExpanded);

  void _goBack() =>
      context.canPop() ? context.pop() : openHtmlPage(AppRoutes.work);

  /// Both modes build the same widgets around the game, because a new parent
  /// would restart it.
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _isExpanded
        ? HomePalette.dark.sectionBackground
        : Theme.of(context).homePalette.sectionBackground,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: _isExpanded ? double.infinity : _maxWidth,
          ),
          child: Padding(
            padding: _isExpanded ? EdgeInsets.zero : _pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_isExpanded) _header(),
                Expanded(key: const ValueKey('game'), child: _game()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  /// A browser can refuse to hold the mouse, and a stray click on a link would
  /// throw the game away.
  Widget _header() => ValueListenableBuilder<bool>(
    valueListenable: _isPlaying,
    builder: (context, isPlaying, header) =>
        IgnorePointer(ignoring: isPlaying, child: header),
    child: _PageHeader(onBack: _goBack),
  );

  Widget _game() => LayoutBuilder(
    builder: (context, area) => Center(
      child: SizedBox(
        width: _isExpanded
            ? area.maxWidth
            : math.min(area.maxWidth, area.maxHeight * _widestShape),
        height: area.maxHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            _isExpanded ? 0 : GameStage.cornerRadius,
          ),
          child: GameStage(
            gameBuilder: widget.gameBuilder,
            isPlaying: _isPlaying,
            cornerButton: GameCornerButton(
              label: _isExpanded ? 'Collapse' : 'Expand',
              icon: _isExpanded
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
              onPressed: _toggleExpanded,
              takesFocus: false,
            ),
          ),
        ),
      ),
    ),
  );
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < Breakpoints.smallTablet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SiteTopBar(current: SiteSection.work),
        const SizedBox(height: 8),
        // The link pads itself for its focus ring; this lines its text up with
        // the title.
        Transform.translate(
          offset: const Offset(-6, 0),
          child: SiteTextLink(
            label: 'Back to work',
            plain: true,
            fontSize: 16,
            onTap: onBack,
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            gameTitle.toUpperCase(),
            key: SitePage.titleKey,
            style: SiteText.display(
              Theme.of(context).homePalette.textStrong,
              size: isNarrow ? 44 : 56,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
