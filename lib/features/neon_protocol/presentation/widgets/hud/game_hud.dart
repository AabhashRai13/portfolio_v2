import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/key_cap.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

/// What the player needs to know while fighting, kept off the crosshair, the
/// weapon, the map and the touch controls.
class GameHud extends StatelessWidget {
  const GameHud({required this.hud, required this.isTouched, super.key});

  static const double _margin = 12;
  static const double _gap = 8;
  static const double _crosshairClearance = 38;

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

  List<Widget> _inCorners(Size size) => [
    Positioned(
      left: _margin,
      top: _margin,
      right: _spaceRightOf(MinimapRenderer.frameOn(size).left, size),
      child: _Mission(hud: hud),
    ),
    Positioned(
      left: _margin,
      bottom: _margin,
      child: _Status(hud: hud, isSmall: MinimapRenderer.isNarrow(size)),
    ),
  ];

  /// The thumbs own the lower corners, so everything moves to the top.
  List<Widget> _besideTouchControls(Size size) {
    final leftOfMap = _spaceRightOf(MinimapRenderer.frameOn(size).left, size);
    final isNarrow = MinimapRenderer.isNarrow(size);
    final status = _Status(hud: hud, isSmall: true);
    return [
      Positioned(
        left: TouchControls.margin,
        top: TouchControls.margin,
        right: leftOfMap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            _besidePauseButton(_Mission(hud: hud)),
            if (isNarrow) status,
          ],
        ),
      ),
      if (!isNarrow)
        Positioned(right: leftOfMap, top: TouchControls.margin, child: status),
    ];
  }

  static Widget _besidePauseButton(Widget child) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: TouchControls.buttonSize),
    child: Padding(
      padding: const EdgeInsets.only(left: TouchControls.buttonSize + _gap),
      child: child,
    ),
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

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: NeonPalette.recess.withValues(alpha: 0.62),
      shape: const BeveledRectangleBorder(
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(8)),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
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
              style: SiteText.tagline(NeonPalette.white, size: 17),
            ),
          ),
          const SizedBox(height: 4),
          _HudValue(
            hud: hud,
            select: (hud) => hud.score,
            builder: (score) => Text(
              'Score $score',
              style: SiteText.tagline(NeonPalette.steelEdge, size: 15),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The player's weapon, ammunition, health and shield.
class _Status extends StatelessWidget {
  const _Status({required this.hud, required this.isSmall});

  static const int _lowHealth = 30;

  final ValueListenable<HudState?> hud;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => _Plate(
    child: SizedBox(
      width: isSmall ? 80 : 168,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HudValue(
            hud: hud,
            select: (hud) => hud.weapon,
            builder: (weapon) => Text(
              weapon.label,
              style: SiteText.tagline(
                NeonPalette.steelEdge,
                size: isSmall ? 14 : 16,
              ),
            ),
          ),
          const SizedBox(height: 2),
          _HudValue(
            hud: hud,
            select: (hud) => (hud.clip, hud.reserve, hud.isReloading),
            builder: (ammo) {
              final (clip, reserve, isReloading) = ammo;
              return Text(
                isReloading ? 'Reloading' : '$clip / ${reserve ?? '∞'}',
                semanticsLabel: isReloading
                    ? null
                    : 'Ammunition $clip, reserve ${reserve ?? 'unlimited'}',
                style: SiteText.tagline(
                  isReloading ? NeonPalette.amber : NeonPalette.white,
                  size: isSmall ? 20 : 30,
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          _HudValue(
            hud: hud,
            select: (hud) => hud.health,
            builder: (health) => _Bar(
              label: 'Health',
              icon: Icons.add_sharp,
              value: health,
              max: Player.maxHealth,
              color: health <= _lowHealth ? NeonPalette.red : NeonPalette.green,
              isSmall: isSmall,
            ),
          ),
          const SizedBox(height: 4),
          _HudValue(
            hud: hud,
            select: (hud) => hud.shield,
            builder: (shield) => _Bar(
              label: 'Shield',
              icon: Icons.shield_sharp,
              value: shield,
              max: Player.maxShield,
              color: NeonPalette.cyan,
              isSmall: isSmall,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.icon,
    required this.value,
    required this.max,
    required this.color,
    required this.isSmall,
  });

  final String label;
  final IconData icon;
  final int value;
  final double max;
  final Color color;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: '$value of ${max.round()}',
    excludeSemantics: true,
    child: Row(
      children: [
        Icon(icon, size: isSmall ? 13 : 16, color: color),
        const SizedBox(width: 5),
        Expanded(
          child: ColoredBox(
            color: NeonPalette.steelDark,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (value / max).clamp(0, 1),
              child: SizedBox(
                height: isSmall ? 6 : 9,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        ),
        SizedBox(
          width: isSmall ? 28 : 34,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: SiteText.tagline(
              NeonPalette.white,
              size: isSmall ? 14 : 18,
            ),
          ),
        ),
      ],
    ),
  );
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
            style: SiteText.tagline(NeonPalette.white, size: 16),
          ),
        ],
      ),
    ),
  );

  static String _offer(Interaction interaction) => switch (interaction) {
    Interaction.door => 'Open door',
    Interaction.charger => 'Recharge shield',
  };
}
