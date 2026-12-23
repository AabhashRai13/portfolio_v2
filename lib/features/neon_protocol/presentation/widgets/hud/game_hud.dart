import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/key_cap.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

/// What the player needs to know while sneaking, kept off the crosshair, the
/// hand, the map, the touch controls and the page's corner button.
class GameHud extends StatelessWidget {
  const GameHud({required this.hud, required this.isTouched, super.key});

  static const double _margin = 12;
  static const double _gap = 8;
  static const double _crosshairClearance = 38;
  static const double _radioClearance = 30;
  static const double _widestRadio = 340;

  final ValueListenable<HudState?> hud;
  final ValueListenable<bool> isTouched;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Material(
      type: MaterialType.transparency,
      child: ValueListenableBuilder<bool>(
        valueListenable: isTouched,
        builder: (context, isTouched, _) => LayoutBuilder(
          builder: (context, area) => Stack(
            children: [
              if (isTouched)
                ..._besideTouchControls(area.biggest)
              else
                ..._inCorners(area.biggest),
              Positioned(
                left: 0,
                right: 0,
                bottom: area.maxHeight / 2 + _crosshairClearance,
                child: Center(
                  child: _Prompt(hud: hud, isTouched: isTouched),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _inCorners(Size size) {
    const left = GameCornerButton.reach + _gap;
    final isNarrow = MinimapRenderer.isNarrow(size);
    return [
      Positioned(
        left: left,
        top: _margin,
        right: _spaceRightOf(MinimapRenderer.frameOn(size).left, size),
        child: isNarrow
            ? _Mission(hud: hud)
            : _missionAndRadio(size, left: left),
      ),
      Positioned(
        left: _margin,
        bottom: _margin,
        child: _Status(hud: hud, isSmall: isNarrow),
      ),
      if (isNarrow)
        _radioUnderCrosshair(size, left: _margin + _Status.smallWidth + _gap),
    ];
  }

  /// The thumbs own the lower corners, so everything moves to the top.
  List<Widget> _besideTouchControls(Size size) {
    final leftOfMap = _spaceRightOf(MinimapRenderer.frameOn(size).left, size);
    const rightOfButtons =
        TouchControls.pauseLeft + TouchControls.buttonSize + _gap;
    const belowButtons = TouchControls.margin + TouchControls.buttonSize + _gap;
    final status = _Status(hud: hud, isSmall: true);
    if (MinimapRenderer.isNarrow(size)) {
      return [
        Positioned(
          left: TouchControls.margin,
          top: belowButtons,
          right: leftOfMap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _gap,
            children: [
              _Mission(hud: hud),
              status,
            ],
          ),
        ),
        _radioUnderCrosshair(size, left: _margin),
      ];
    }
    return [
      Positioned(
        left: rightOfButtons,
        top: TouchControls.margin,
        right: leftOfMap,
        child: _missionAndRadio(size, left: rightOfButtons),
      ),
      Positioned(right: leftOfMap, top: TouchControls.margin, child: status),
    ];
  }

  Widget _radioUnderCrosshair(Size size, {required double left}) => Positioned(
    left: left,
    right: _margin,
    top: size.height / 2 + _radioClearance,
    child: _Radio(hud: hud, isSmall: true),
  );

  Widget _missionAndRadio(Size size, {required double left}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: _gap,
    children: [
      _Mission(hud: hud),
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: math.min(
            _widestRadio,
            size.width / 2 - _radioClearance - left,
          ),
        ),
        child: _Radio(hud: hud, isSmall: false),
      ),
    ],
  );

  static double _spaceRightOf(double x, Size size) => size.width - x + _gap;
}

/// Rebuilds only when the value that it shows has changed.
class _HudValue<T> extends StatefulWidget {
  const _HudValue({
    required this.hud,
    required this.select,
    required this.builder,
  });

  final ValueListenable<HudState?> hud;
  final T? Function(HudState hud) select;
  final Widget Function(T value) builder;

  @override
  State<_HudValue<T>> createState() => _HudValueState<T>();
}

class _HudValueState<T> extends State<_HudValue<T>> {
  late T? _shown = _select();

  T? _select() => switch (widget.hud.value) {
    final hud? => widget.select(hud),
    null => null,
  };

  void _onChange() {
    final value = _select();
    if (value != _shown) setState(() => _shown = value);
  }

  @override
  void initState() {
    super.initState();
    widget.hud.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.hud.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (_shown) {
    final value? => widget.builder(value),
    null => const SizedBox.shrink(),
  };
}

class _Plate extends StatelessWidget {
  const _Plate({required this.child});

  static const double sidePadding = 8;

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: GamePalette.ink.withValues(alpha: 0.62),
      shape: const BeveledRectangleBorder(
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(8)),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: sidePadding,
        vertical: 6,
      ),
      child: child,
    ),
  );
}

class _Mission extends StatelessWidget {
  const _Mission({required this.hud});

  final ValueListenable<HudState?> hud;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    heightFactor: 1,
    child: _Plate(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HudValue(
            hud: hud,
            select: (hud) => hud.objective,
            builder: (objective) => Text(
              objective,
              style: SiteText.tagline(GamePalette.chalk, size: 17),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Whoever is speaking to the player, until they have finished.
class _Radio extends StatelessWidget {
  const _Radio({required this.hud, required this.isSmall});

  final ValueListenable<HudState?> hud;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) => hud.message,
    builder: (message) => Semantics(
      liveRegion: true,
      child: _Plate(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              message.speaker,
              style: SiteText.tagline(GamePalette.pencil, size: 15),
            ),
            Text(
              message.words,
              style: SiteText.body(
                GamePalette.chalk,
                size: isSmall ? 13 : 15,
              ).copyWith(height: 1.35),
            ),
          ],
        ),
      ),
    ),
  );
}

/// How loudly the player moves and what there is to throw.
class _Status extends StatelessWidget {
  const _Status({required this.hud, required this.isSmall});

  static const double _smallContentWidth = 88;
  static const double smallWidth = _smallContentWidth + 2 * _Plate.sidePadding;

  final ValueListenable<HudState?> hud;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => _Plate(
    child: SizedBox(
      width: isSmall ? _smallContentWidth : 120,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          _HudValue(
            hud: hud,
            select: (hud) => hud.isHiding ? 'Hidden' : _nameOf(hud.pace),
            builder: (pace) => Text(
              pace,
              style: SiteText.tagline(
                pace == _nameOf(Pace.run)
                    ? GamePalette.pencil
                    : GamePalette.chalk,
                size: isSmall ? 18 : 24,
              ),
            ),
          ),
          _HudValue(
            hud: hud,
            select: (hud) => hud.balls,
            builder: (balls) => Text(
              balls == 1 ? '1 ball' : '$balls balls',
              style: SiteText.tagline(
                GamePalette.chalkDim,
                size: isSmall ? 14 : 16,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  static String _nameOf(Pace pace) => switch (pace) {
    Pace.creep => 'Creeping',
    Pace.walk => 'Walking',
    Pace.run => 'Running',
  };
}

/// Offers whatever the player is facing, by the control that operates it.
class _Prompt extends StatelessWidget {
  const _Prompt({required this.hud, required this.isTouched});

  final ValueListenable<HudState?> hud;
  final bool isTouched;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) => hud.interaction,
    builder: (interaction) => _Plate(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isTouched)
            const KeyCap.icon(TouchIcons.use, label: 'Use')
          else
            const KeyCap('E'),
          const SizedBox(width: 8),
          Text(
            _offer(interaction),
            style: SiteText.tagline(GamePalette.chalk, size: 16),
          ),
        ],
      ),
    ),
  );

  static String _offer(Interaction interaction) => switch (interaction) {
    Interaction.openDoor => 'Open door',
    Interaction.hide => 'Hide',
    Interaction.leaveHiding => 'Come out',
  };
}
