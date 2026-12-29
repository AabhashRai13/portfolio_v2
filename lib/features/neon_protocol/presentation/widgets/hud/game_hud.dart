import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hud_areas.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/above_the_crosshair.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/pixel_icon.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/key_cap.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

/// What the player needs to know while sneaking, kept off the crosshair, the
/// hand, the map and the touch controls.
class GameHud extends StatelessWidget {
  const GameHud({required this.hud, required this.isTouched, super.key});

  @visibleForTesting
  static const Key statusKey = ValueKey('status');
  @visibleForTesting
  static const Key promptKey = ValueKey('prompt');

  static const double _margin = 12;
  static const double _gap = 8;
  static const double _radioClearance = 30;
  static const double _widestRadio = 340;
  static const double _rightOfPause =
      TouchControls.pauseLeft + TouchControls.buttonSize + _gap;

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
              Positioned.fromRect(
                rect: MinimapRenderer.frameOn(area.biggest),
                child: const HudArea(child: SizedBox.expand()),
              ),
              if (!MinimapRenderer.isNarrow(area.biggest))
                _underMap(area.biggest),
              Positioned.fill(
                child: _aboveTheCrosshair(area.biggest, isTouched: isTouched),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  /// Beside Rice's message, which is only over the middle on a narrow screen.
  Widget _aboveTheCrosshair(Size size, {required bool isTouched}) {
    final isNarrow = MinimapRenderer.isNarrow(size);
    final leftOfRadio = isTouched ? _rightOfPause : _margin;
    return AboveTheCrosshair(
      margin: _margin,
      reservedLeft: isNarrow
          ? _margin
          : leftOfRadio + _widthOfRadio(size, left: leftOfRadio) + _gap,
      reservedRight: isNarrow
          ? _margin
          : _spaceRightOf(MinimapRenderer.frameOn(size).left, size),
      prompt: _Prompt(hud: hud, isTouched: isTouched),
      plate: _News(hud: hud, isTouched: isTouched),
    );
  }

  List<Widget> _inCorners(Size size) {
    final isNarrow = MinimapRenderer.isNarrow(size);
    return [
      if (isNarrow)
        _objectiveOverDetection(size, left: _margin, top: _margin)
      else
        Positioned(
          left: _margin,
          top: _margin,
          right: _spaceRightOf(MinimapRenderer.frameOn(size).left, size),
          child: _objectiveAndRadio(size, left: _margin),
        ),
      Positioned(
        left: _margin,
        right: _margin,
        bottom: _margin,
        child: _Status(hud: hud),
      ),
      if (isNarrow)
        Positioned(
          left: _margin,
          right: _margin,
          bottom: _margin + _Status.height + _gap,
          child: _Radio(hud: hud),
        ),
    ];
  }

  /// The thumbs own the lower corners, so everything moves to the top.
  List<Widget> _besideTouchControls(Size size) {
    final leftOfMap = _spaceRightOf(MinimapRenderer.frameOn(size).left, size);
    const belowPause = TouchControls.margin + TouchControls.buttonSize + _gap;
    final status = _Status(hud: hud);
    if (MinimapRenderer.isNarrow(size)) {
      return [
        Positioned(
          left: _rightOfPause,
          top:
              TouchControls.margin +
              (TouchControls.buttonSize - _Status.height) / 2,
          right: leftOfMap,
          child: status,
        ),
        _objectiveOverDetection(
          size,
          left: TouchControls.margin,
          top: belowPause,
        ),
        Positioned(
          left: _margin,
          right: _margin,
          top: size.height / 2 + _radioClearance,
          child: _Radio(hud: hud),
        ),
      ];
    }
    return [
      Positioned(
        left: _rightOfPause,
        top: TouchControls.margin,
        right: leftOfMap,
        child: _objectiveAndRadio(size, left: _rightOfPause, status: status),
      ),
    ];
  }

  /// On a narrow screen the objective reaches in under the map, so what else
  /// belongs there starts below both.
  Widget _objectiveOverDetection(
    Size size, {
    required double left,
    required double top,
  }) {
    final map = MinimapRenderer.frameOn(size);
    return Positioned(
      left: left,
      right: _margin,
      top: top,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: _gap,
        children: [
          Container(
            constraints: BoxConstraints(minHeight: map.bottom - top),
            padding: EdgeInsets.only(right: size.width - map.left),
            alignment: Alignment.topLeft,
            child: _Objective(hud: hud),
          ),
          _Detection(hud: hud),
        ],
      ),
    );
  }

  Widget _underMap(Size size) => Positioned(
    right: _margin,
    top: MinimapRenderer.frameOn(size).bottom + _gap,
    child: _Detection(hud: hud),
  );

  /// The [status] goes beside the objective, where a message that opens does
  /// not push it down over Rice.
  Widget _objectiveAndRadio(
    Size size, {
    required double left,
    _Status? status,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: _gap,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _gap,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  MinimapRenderer.frameOn(size).left -
                  left -
                  _gap -
                  (status == null ? 0 : _Status.leastWidth + _gap),
            ),
            child: _Objective(hud: hud),
          ),
          if (status != null) Flexible(child: status),
        ],
      ),
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _widthOfRadio(size, left: left),
        ),
        child: _Radio(hud: hud),
      ),
    ],
  );

  static double _widthOfRadio(Size size, {required double left}) =>
      math.min(_widestRadio, size.width / 2 - _radioClearance - left);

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

/// A charcoal panel with a hard edge, marked down its left side in the
/// colour of what it holds.
class _Plate extends StatelessWidget {
  const _Plate({required this.child, this.accent = GamePalette.pencil});

  static const double _accentWidth = 4;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(8, 6, 10, 6);

  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) => HudArea(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GamePalette.ink.withValues(alpha: 0.86),
        border: Border(
          left: BorderSide(color: accent, width: _accentWidth),
          bottom: const BorderSide(color: GamePalette.slate, width: 2),
        ),
      ),
      child: Padding(padding: _padding, child: child),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.words, {this.color = GamePalette.chalk});

  final String words;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(words, style: GameText.pixel(color));
}

/// What to do next, and where the player is.
class _Objective extends StatelessWidget {
  const _Objective({required this.hud});

  final ValueListenable<HudState?> hud;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    widthFactor: 1,
    heightFactor: 1,
    child: _Plate(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          _HudValue(
            hud: hud,
            select: (hud) => hud.objective,
            builder: _Label.new,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Flexible(
                child: _HudValue(
                  hud: hud,
                  select: (hud) => hud.location,
                  builder: (location) => Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const PixelIcon(PixelArt.pin, scale: 2),
                      Flexible(
                        child: _Label(location, color: GamePalette.chalkDim),
                      ),
                    ],
                  ),
                ),
              ),
              _HudValue(
                hud: hud,
                select: (hud) => hud.time,
                builder: (time) => Semantics(
                  label: 'Time $time',
                  excludeSemantics: true,
                  child: _Label(time, color: GamePalette.chalkDim),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Whoever is speaking to the player, until they have finished.
class _Radio extends StatelessWidget {
  const _Radio({required this.hud});

  final ValueListenable<HudState?> hud;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) => hud.message,
    builder: (message) => Semantics(
      liveRegion: true,
      child: _Plate(
        accent: GamePalette.chalkDim,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            _Label(message.speaker, color: GamePalette.pencil),
            Text(
              message.words,
              style: GameText.pixel(GamePalette.chalk, height: 1.2),
            ),
          ],
        ),
      ),
    ),
  );
}

/// What the player carries and how loudly they move.
class _Status extends StatelessWidget {
  const _Status({required this.hud}) : super(key: GameHud.statusKey);

  static const double height = _Slot.size;

  /// The slots are still told apart when they shrink to fit this.
  static const double leastWidth = 180;

  final ValueListenable<HudState?> hud;

  /// Shrinks where a very narrow screen leaves it too little room.
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: HudArea(child: _row()),
    ),
  );

  Widget _row() => SizedBox(
    height: height,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        _HudValue(
          hud: hud,
          select: (hud) => hud.items,
          builder: (items) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              for (final (:item, :isHeld) in items)
                _Slot(
                  label: '${_nameOf(item)}: ${isHeld ? 'held' : 'not yet'}',
                  isLit: isHeld,
                  child: PixelIcon(
                    PixelArt.of(item),
                    tint: isHeld ? null : GamePalette.slateLight,
                  ),
                ),
            ],
          ),
        ),
        _HudValue(
          hud: hud,
          select: (hud) => hud.balls,
          builder: (balls) => _Slot(
            label: balls == 1 ? '1 ball' : '$balls balls',
            isLit: balls > 0,
            child: _Tally(PixelArt.ball, count: balls, outOf: Player.mostBalls),
          ),
        ),
        _HudValue(
          hud: hud,
          select: (hud) => hud.marbles == 0 ? null : hud.marbles,
          builder: (bags) => _Slot(
            label: bags == 1 ? '1 bag of marbles' : '$bags bags of marbles',
            isLit: true,
            child: _Tally(
              PixelArt.marbles,
              count: bags,
              outOf: Player.mostMarbles,
            ),
          ),
        ),
        _HudValue(
          hud: hud,
          select: (hud) => hud.dusters == 0 ? null : hud.dusters,
          builder: (dusters) => _Slot(
            label: dusters == 1 ? '1 duster' : '$dusters dusters',
            isLit: true,
            child: _Tally(
              PixelArt.duster,
              count: dusters,
              outOf: Player.mostDusters,
            ),
          ),
        ),
        _HudValue(
          hud: hud,
          select: (hud) => hud.health,
          builder: (health) => _Slot(
            label: 'Health: $health of ${HudState.healthSteps}',
            isLit: health > 0,
            child: _Tally(
              PixelArt.heart,
              count: health,
              outOf: HudState.healthSteps,
              color: GamePalette.alarm,
            ),
          ),
        ),
        _HudValue(
          hud: hud,
          select: (hud) => hud.detentions,
          builder: (detentions) => _Slot(
            label: detentions == 1 ? '1 detention' : '$detentions detentions',
            isLit: detentions > 0,
            child: _Tally(
              PixelArt.slip,
              count: detentions,
              outOf: GameWorld.detentionsAllowed,
              color: GamePalette.alarm,
            ),
          ),
        ),
        const SizedBox(width: 4),
        _HudValue(
          hud: hud,
          select: (hud) => (
            noise: hud.isHiding ? Noise.still : hud.noise,
            isOverheard: hud.isOverheard,
          ),
          builder: (feet) =>
              _NoiseMeter(feet.noise, isOverheard: feet.isOverheard),
        ),
      ],
    ),
  );

  static String _nameOf(PickupType item) => switch (item) {
    PickupType.phone => 'Phone',
    PickupType.radio => 'Radio',
    PickupType.keys => 'Key',
    PickupType.frontDoorKey => 'Door key',
    PickupType.boltCutters => 'Bolt cutters',
    PickupType.ball => 'Ball',
    PickupType.marbles => 'Marbles',
    PickupType.duster => 'Duster',
  };
}

/// One square of the inventory.
class _Slot extends StatelessWidget {
  const _Slot({required this.label, required this.isLit, required this.child});

  static const double size = 44;

  final String label;
  final bool isLit;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GamePalette.ink.withValues(alpha: 0.86),
          border: Border.all(
            color: isLit ? GamePalette.pencil : GamePalette.slate,
            width: 2,
          ),
        ),
        child: Center(child: child),
      ),
    ),
  );
}

/// A picture over a pip for each one of something that there is.
class _Tally extends StatelessWidget {
  const _Tally(
    this.picture, {
    required this.count,
    required this.outOf,
    this.color = GamePalette.pencil,
  });

  static const double _pip = 4;

  final PixelArt picture;
  final int count;
  final int outOf;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 3,
    children: [
      PixelIcon(
        picture,
        scale: 2,
        tint: count == 0 ? GamePalette.slateLight : null,
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (var one = 0; one < outOf; one++)
            ColoredBox(
              color: one < count ? color : GamePalette.slate,
              child: const SizedBox.square(dimension: _pip),
            ),
        ],
      ),
    ],
  );
}

/// A shoe and the bars of the noise it makes, red while somebody hears it.
/// Nothing shows while the player stands still.
class _NoiseMeter extends StatelessWidget {
  const _NoiseMeter(this.noise, {this.isOverheard = false});

  static const int _bars = 4;
  static const double _barWidth = 4;

  final Noise noise;
  final bool isOverheard;

  int get _loudBars => switch (noise) {
    Noise.still || Noise.crawling || Noise.creeping => 0,
    Noise.walking => 2,
    Noise.running => _bars,
  };

  String get _name => switch (noise) {
    Noise.still => 'Standing still',
    Noise.crawling => 'Crawling',
    Noise.creeping => 'Creeping',
    Noise.walking => isOverheard ? 'Walking, and heard' : 'Walking',
    Noise.running => isOverheard ? 'Running, and heard' : 'Running',
  };

  Color get _color => isOverheard || noise == Noise.running
      ? GamePalette.alarm
      : GamePalette.chalk;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: _name,
    child: AnimatedOpacity(
      opacity: noise == Noise.still ? 0 : 1,
      duration: const Duration(milliseconds: 180),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 3,
        children: [
          PixelIcon(
            PixelArt.shoe,
            tint: _loudBars == 0 ? GamePalette.chalkDim : _color,
          ),
          const SizedBox(width: 1),
          for (var bar = 0; bar < _bars; bar++)
            DecoratedBox(
              decoration: BoxDecoration(
                color: bar < _loudBars ? _color : GamePalette.ink,
                border: Border.all(color: GamePalette.ink),
              ),
              child: SizedBox(width: _barWidth, height: 8.0 + bar * 5),
            ),
        ],
      ),
    ),
  );
}

/// Whether anybody has noticed the player, and how well he is kept from
/// whoever is near. Nothing shows while nobody is.
class _Detection extends StatelessWidget {
  const _Detection({required this.hud});

  final ValueListenable<HudState?> hud;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) => (
      awareness: hud.awareness,
      suspicion: hud.suspicion,
      concealment: hud.concealment,
      isCoastClear: hud.isCoastClear,
      isListenedFor: hud.isListenedFor,
      breath: hud.breath,
      undoing: hud.undoing,
      distraction: hud.distraction,
    ),
    builder: (seen) => switch (seen.awareness) {
      Awareness.chased => _DetectionPlate(
        'Run!',
        color: GamePalette.alarm,
        eye: PixelArt.eyeOpen,
        reason: seen.undoing,
      ),
      Awareness.spotted => const _DetectionPlate(
        'Spotted!',
        color: GamePalette.alarm,
        eye: PixelArt.eyeOpen,
      ),
      _ when seen.isListenedFor => _DetectionPlate(
        'Hold your breath',
        color: GamePalette.pencil,
        eye: PixelArt.eyeShut,
        pips: (lit: seen.breath, outOf: HudState.breathSteps),
      ),
      Awareness.suspicious => _DetectionPlate(
        'Noticed?',
        color: GamePalette.pencil,
        eye: PixelArt.eyeOpen,
        pips: (lit: seen.suspicion, outOf: HudState.suspicionSteps),
      ),
      Awareness.unnoticed when seen.distraction != null => _distracted(
        seen.distraction!,
      ),
      Awareness.unnoticed when seen.isCoastClear => const _DetectionPlate(
        'Coast is clear',
        color: GamePalette.exitGreen,
        eye: PixelArt.eyeShut,
      ),
      Awareness.unnoticed => switch (seen.concealment) {
        Concealment.hidden => _DetectionPlate(
          'Hidden. Wait.',
          color: GamePalette.chalkDim,
          eye: PixelArt.eyeShut,
          pips: (lit: seen.breath, outOf: HudState.breathSteps),
        ),
        Concealment.outOfSight => const _DetectionPlate(
          'Out of sight',
          color: GamePalette.chalkDim,
          eye: PixelArt.eyeShut,
        ),
        Concealment.keepingLow => const _DetectionPlate(
          'Keeping low',
          color: GamePalette.chalk,
          eye: PixelArt.eyeOpen,
        ),
        Concealment.exposed => const _DetectionPlate(
          'In the open',
          color: GamePalette.pencil,
          eye: PixelArt.eyeOpen,
        ),
        null => const SizedBox.shrink(),
      },
    },
  );
}

_DetectionPlate _distracted(Distraction distraction) {
  final name = distraction.of.fullName;
  return switch (distraction.opening) {
    Opening.clear => _DetectionPlate(
      '$name’s busy. Go!',
      color: GamePalette.exitGreen,
      eye: PixelArt.eyeShut,
    ),
    Opening.notYet => const _DetectionPlate(
      'Not yet. Keep low.',
      color: GamePalette.pencil,
      eye: PixelArt.eyeOpen,
    ),
    Opening.inTheWay => _DetectionPlate(
      '$name’s in the way',
      color: GamePalette.pencil,
      eye: PixelArt.eyeOpen,
    ),
  };
}

class _DetectionPlate extends StatelessWidget {
  const _DetectionPlate(
    this.words, {
    required this.color,
    required this.eye,
    this.pips,
    this.reason,
  });

  static const double _widestReason = 220;

  final String words;
  final Color color;
  final PixelArt eye;

  /// How it came to this.
  final String? reason;

  /// How sure the hunters are, or how much breath is left.
  final ({int lit, int outOf})? pips;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: _Plate(
      accent: color,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              PixelIcon(eye, scale: 2),
              _Label(words, color: color),
            ],
          ),
          if (pips case (:final lit, :final outOf))
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                for (var pip = 0; pip < outOf; pip++)
                  ColoredBox(
                    color: pip < lit ? color : GamePalette.slateLight,
                    child: const SizedBox(width: 12, height: 4),
                  ),
              ],
            ),
          if (reason case final reason?)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _widestReason),
              child: Text(
                reason,
                style: GameText.pixel(GamePalette.chalk, height: 1.2),
              ),
            ),
        ],
      ),
    ),
  );
}

/// What would come of the throw that the player is aiming, or else how he has
/// just got the better of somebody.
class _News extends StatelessWidget {
  const _News({required this.hud, required this.isTouched});

  final ValueListenable<HudState?> hud;
  final bool isTouched;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) => hud.aim ?? hud.triumph,
    builder: (news) => switch (news) {
      final Forecast aim => _Aim(aim, isTouched: isTouched),
      final Triumph triumph => _Triumph(triumph),
      _ => const SizedBox.shrink(),
    },
  );
}

class _Aim extends StatelessWidget {
  const _Aim(this.aim, {required this.isTouched});

  final Forecast aim;

  /// Touch has a button that puts the ball away.
  final bool isTouched;

  @override
  Widget build(BuildContext context) => _Plate(
    accent: aim.isWarning ? GamePalette.alarm : GamePalette.exitGreen,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        _Label(
          aim.words,
          color: aim.isWarning ? GamePalette.pencil : GamePalette.chalk,
        ),
        if (aim.isWarning && !isTouched)
          const Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [KeyCap('Z'), _Label('Put it away')],
          ),
      ],
    ),
  );
}

/// Names how the player has just got the better of somebody.
class _Triumph extends StatelessWidget {
  const _Triumph(this.triumph);

  final Triumph triumph;

  @override
  Widget build(BuildContext context) => HudArea(
    child: Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GamePalette.ink.withValues(alpha: 0.86),
          border: const Border(
            bottom: BorderSide(color: GamePalette.pencil, width: 2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
          child: Text.rich(
            TextSpan(
              text: _nameOf(triumph),
              children: [
                if (triumph.inARow > 1)
                  TextSpan(
                    text: '  ×${triumph.inARow} unseen',
                    style: GameText.pixel(GamePalette.chalk),
                  ),
              ],
            ),
            style: GameText.pixel(GamePalette.pencil),
          ),
        ),
      ),
    ),
  );

  static String _nameOf(Triumph triumph) {
    final name = triumph.over?.fullName;
    return switch (triumph.feat) {
      Feat.slippedPast => 'Slipped past $name',
      Feat.fooled => 'Fooled $name',
      Feat.lifted => 'Nobody saw a thing',
      Feat.underHisNose => 'Under $name’s nose',
      Feat.closeShave => 'Close shave',
      Feat.toldOn => '$name sent packing',
    };
  }
}

/// Offers whatever the player is facing, by the control that operates it.
class _Prompt extends StatelessWidget {
  const _Prompt({required this.hud, required this.isTouched});

  final ValueListenable<HudState?> hud;
  final bool isTouched;

  @override
  Widget build(BuildContext context) => _HudValue(
    hud: hud,
    select: (hud) =>
        hud.interaction != null ||
            hud.isWorthLeaning ||
            hud.isWorthShoving ||
            hud.lesson != null
        ? (
            interaction: hud.interaction,
            isHiding: hud.isHiding,
            isWorthShoving: hud.isWorthShoving,
            lesson: hud.lesson,
          )
        : null,
    builder: (offers) => HudArea(
      child: Row(
        key: GameHud.promptKey,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (offers.isWorthShoving) ...[
            if (isTouched)
              const KeyCap.icon(TouchIcons.shove, label: 'Shove')
            else
              const KeyCap('F'),
            _words('Shove him off'),
          ] else if (offers.interaction case final interaction?) ...[
            if (isTouched)
              const KeyCap.icon(TouchIcons.use, label: 'Use')
            else
              const KeyCap('E'),
            _words(_offer(interaction)),
          ] else if (offers.lesson case final lesson?) ...[
            _capFor(lesson),
            _words(_teaching(lesson)),
          ] else ...[
            if (isTouched)
              const KeyCap.icon(TouchIcons.lean, label: 'Lean')
            else
              const KeyCap('Q'),
            _words('Back to the wall'),
          ],
          if (offers.isHiding) ...[
            if (isTouched)
              const KeyCap.picture(TouchIcons.creep, label: 'Creep')
            else
              const KeyCap('Space'),
            _words('Hold breath'),
          ],
        ],
      ),
    ),
  );

  static Widget _words(String words) =>
      Text(words, style: GameText.pixel(GamePalette.chalk, shadow: true));

  Widget _capFor(Lesson lesson) => switch (lesson) {
    Lesson.keepLow =>
      isTouched
          ? const KeyCap.picture(TouchIcons.creep, label: 'Creep')
          : const KeyCap('Space'),
    Lesson.crawlUnder =>
      isTouched
          ? const KeyCap.icon(TouchIcons.crawl, label: 'Crawl')
          : const KeyCap('X'),
    Lesson.throwBall =>
      isTouched
          ? const KeyCap.icon(TouchIcons.throwBall, label: 'Throw')
          : const KeyCap('Hold click'),
    Lesson.spillMarbles =>
      isTouched
          ? const KeyCap.icon(TouchIcons.marbles, label: 'Marbles')
          : const KeyCap('R'),
    Lesson.throwDuster =>
      isTouched
          ? const KeyCap.icon(TouchIcons.duster, label: 'Duster')
          : const KeyCap('G'),
    Lesson.run =>
      isTouched
          ? const KeyCap.icon(TouchIcons.run, label: 'Run')
          : const KeyCap('Shift'),
  };

  static String _teaching(Lesson lesson) => switch (lesson) {
    Lesson.keepLow => 'Keep low',
    Lesson.crawlUnder => 'Crawl under it',
    Lesson.throwBall => 'Aim a ball past him, and let go',
    Lesson.spillMarbles => 'Spill marbles behind you',
    Lesson.throwDuster => 'Chalk duster in his face',
    Lesson.run => 'Run',
  };

  static String _offer(Interaction interaction) => switch (interaction) {
    Interaction.openDoor => 'Open door',
    Interaction.hide => 'Hide',
    Interaction.leaveHiding => 'Come out',
    Interaction.soundAlarm => 'Set off the alarm',
    Interaction.useExtinguisher => 'Let off the extinguisher',
    Interaction.drink => 'Have a drink',
    Interaction.readRota => 'Read the rota',
  };
}
