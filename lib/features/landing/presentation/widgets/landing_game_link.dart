import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/services/tap_feedback.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_icon.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/new_tab_keys.dart';
import 'package:url_launcher/link.dart';

/// A game in the open folder: its icon over its name, and a link to its page.
class LandingGameLink extends StatefulWidget {
  const LandingGameLink({
    required this.game,
    required this.onFollowByKey,
    this.focusNode,
    super.key,
  });

  final PhoneGame game;

  /// Opens the game for a key press. `Link` would open it in a new tab.
  final ValueChanged<String> onFollowByKey;
  final FocusNode? focusNode;

  static const double iconSize = 52;

  @override
  State<LandingGameLink> createState() => _LandingGameLinkState();
}

class _LandingGameLinkState extends State<LandingGameLink> {
  /// The note above Work's on the tiles' scale.
  static final double _note = math.pow(2, 9 / 12).toDouble();

  bool _pointerPress = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_redrawFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_redrawFocus);
    super.dispose();
  }

  void _redrawFocus(FocusHighlightMode _) => setState(() {});

  void _follow(VoidCallback? followLink) {
    tapFeedback(pitch: _note);
    if (_pointerPress || asksForNewTab()) {
      followLink?.call();
    } else {
      widget.onFollowByKey(widget.game.route);
    }
    _pointerPress = false;
  }

  /// A mouse that opened the folder left the focus here too, without asking.
  bool get _showsFocus =>
      _focused &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  Widget build(BuildContext context) {
    final words = Theme.of(context).homePalette.mediaForeground;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Link(
      uri: Uri.base.resolve(widget.game.route),
      builder: (context, followLink) => Semantics(
        container: true,
        label: 'Open ${widget.game.label}',
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: reduceMotion
              ? Duration.zero
              : Duration(milliseconds: _pressed ? 90 : 320),
          curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
          child: InkWell(
            focusNode: widget.focusNode,
            onTapDown: (_) => _pointerPress = true,
            onTapCancel: () => _pointerPress = false,
            onTap: () => _follow(followLink),
            onHighlightChanged: (value) => setState(() => _pressed = value),
            onFocusChange: (value) => setState(() => _focused = value),
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Container(
                    width: LandingGameLink.iconSize,
                    height: LandingGameLink.iconSize,
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _showsFocus ? words : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: LandingGameIcon(game: widget.game),
                    ),
                  ),
                  Text(
                    widget.game.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                      color: words,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
