import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hud_areas.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/pixel_icon.dart';

/// What the buttons show, for the prompts and help that name them.
abstract final class TouchIcons {
  static const IconData pause = Icons.pause_sharp;
  static const IconData throwBall = Icons.sports_soccer_sharp;
  static const IconData putAway = Icons.close_sharp;
  static const IconData marbles = Icons.scatter_plot_sharp;
  static const IconData duster = Icons.cloud_sharp;
  static const IconData shove = Icons.back_hand_sharp;
  static const IconData run = Icons.directions_run_sharp;
  static const PixelArt creep = PixelArt.creeper;
  static const IconData crawl = Icons.airline_seat_flat_sharp;
  static const IconData lean = Icons.align_horizontal_left_sharp;
  static const IconData use = Icons.touch_app_sharp;
}

/// A stick and buttons over the game. Touches that miss them fall through to
/// the view below, where they look around.
class TouchControls extends StatelessWidget {
  const TouchControls({
    required this.controller,
    required this.input,
    super.key,
  });

  static const double margin = GameCornerButton.margin;
  static const double buttonSize = GameCornerButton.size;
  static const double _gap = 10;

  /// The page's own button is away while the game is played.
  static const double pauseLeft = margin;

  final NeonProtocolController controller;
  final GameInput input;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.all(margin),
    child: Stack(
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: _TouchButton(
            label: 'Pause',
            face: const _Glyph(TouchIcons.pause),
            onPress: (_) => controller.pause(),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _leftThumb(),
              const SizedBox(width: _gap),
              Expanded(child: _buttons()),
            ],
          ),
        ),
      ],
    ),
  );

  /// The other thumb puts the ball away, since the one that takes aim goes
  /// all over the view. Off to the right it leaves room for Pause on a very
  /// low screen.
  Widget _leftThumb() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: _gap,
    children: [
      ValueListenableBuilder<HudState?>(
        valueListenable: controller.hud,
        builder: (context, hud, _) => hud?.aim == null
            ? const SizedBox.shrink()
            : _TouchButton(
                label: 'Put it away',
                face: const _Glyph(TouchIcons.putAway),
                onPress: (_) => input.stopAiming(),
              ),
      ),
      _Stick(onPush: input.moveStick),
    ],
  );

  Widget _buttons() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      _pressedButtons(),
      const SizedBox(height: _gap),
      _fromTheRight([
        _heldButton(
          'Creep',
          PixelIcon(TouchIcons.creep, scale: 2, tint: _ink),
          HeldAction.creep,
          size: 72,
        ),
        _heldButton('Run', const _Glyph(TouchIcons.run), HeldAction.run),
        _TouchButton(
          label: 'Crawl',
          face: const _Glyph(TouchIcons.crawl),
          onPress: (_) => input.toggleCrawl(),
        ),
      ]),
    ],
  );

  Widget _pressedButtons() => ValueListenableBuilder<HudState?>(
    valueListenable: controller.hud,
    builder: (context, hud, _) => _fromTheRight([
      if ((hud?.balls ?? 0) > 0)
        _TouchButton(
          label: 'Throw',
          face: const _Glyph(TouchIcons.throwBall),
          onPress: (_) => input.aim(),
          onRelease: (_) => input.throwBall(),
          onDrag: input.lookBy,
          onTakenAway: (_) => input.stopAiming(),
        ),
      if ((hud?.marbles ?? 0) > 0)
        _TouchButton(
          label: 'Marbles',
          face: const _Glyph(TouchIcons.marbles),
          onPress: (_) => input.spillMarbles(),
        ),
      if ((hud?.dusters ?? 0) > 0)
        _TouchButton(
          label: 'Duster',
          face: const _Glyph(TouchIcons.duster),
          onPress: (_) => input.throwDuster(),
        ),
      if (hud?.isWorthLeaning ?? false)
        _TouchButton(
          label: 'Lean',
          face: const _Glyph(TouchIcons.lean),
          onPress: (_) => input.lean(),
        ),
      if (hud?.interaction != null)
        _TouchButton(
          label: 'Use',
          face: const _Glyph(TouchIcons.use),
          onPress: (_) => input.interact(),
        ),
      if (hud?.isWorthShoving ?? false)
        _TouchButton(
          label: 'Shove',
          face: const _Glyph(TouchIcons.shove),
          onPress: (_) => input.shove(),
        ),
    ]),
  );

  /// Buttons without room go above the others, which keep their places.
  Widget _fromTheRight(List<Widget> buttons) => Wrap(
    spacing: _gap,
    runSpacing: _gap,
    textDirection: TextDirection.rtl,
    verticalDirection: VerticalDirection.up,
    children: buttons,
  );

  Widget _heldButton(
    String label,
    Widget face,
    HeldAction action, {
    double size = buttonSize,
  }) => _TouchButton(
    label: label,
    face: face,
    size: size,
    onPress: (pointer) => input.hold(pointer, action),
    onRelease: input.release,
  );
}

class _Glyph extends StatelessWidget {
  const _Glyph(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: TouchControls.buttonSize * 0.46, color: _ink);
}

class _TouchButton extends StatefulWidget {
  const _TouchButton({
    required this.label,
    required this.face,
    required this.onPress,
    this.onRelease,
    this.onDrag,
    this.onTakenAway,
    this.size = TouchControls.buttonSize,
  });

  final String label;
  final Widget face;
  final double size;
  final ValueChanged<int> onPress;
  final ValueChanged<int>? onRelease;

  /// For a finger that may go anywhere once it is down. It lets go of any
  /// other button by sliding off it.
  final ValueChanged<Offset>? onDrag;

  /// For a touch that is cancelled, where that is not the same as letting go.
  final ValueChanged<int>? onTakenAway;

  @override
  State<_TouchButton> createState() => _TouchButtonState();
}

class _TouchButtonState extends State<_TouchButton> {
  int? _pointer;

  void _press(PointerDownEvent event) {
    if (_pointer != null) return;
    setState(() => _pointer = event.pointer);
    widget.onPress(event.pointer);
  }

  void _follow(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if (widget.onDrag case final onDrag?) return onDrag(event.delta);
    final area = Offset.zero & Size.square(widget.size);
    if (!area.contains(event.localPosition)) _release(event);
  }

  void _takeAway(PointerEvent event) =>
      _letGo(event, tell: widget.onTakenAway ?? widget.onRelease);

  void _release(PointerEvent event) => _letGo(event, tell: widget.onRelease);

  void _letGo(PointerEvent event, {required ValueChanged<int>? tell}) {
    if (event.pointer != _pointer) return;
    tell?.call(event.pointer);
    _pointer = null;
    // Pausing removes the buttons from under the fingers that hold them.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => HudArea(
    child: Semantics(
      button: true,
      label: widget.label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _press,
        onPointerMove: _follow,
        onPointerUp: _release,
        onPointerCancel: _takeAway,
        child: DecoratedBox(
          decoration: _plate(
            shape: BeveledRectangleBorder(
              side: _edge,
              borderRadius: const BorderRadius.all(Radius.circular(9)),
            ),
            isPressed: _pointer != null,
          ),
          child: SizedBox.square(
            dimension: widget.size,
            child: Center(child: widget.face),
          ),
        ),
      ),
    ),
  );
}

class _Stick extends StatefulWidget {
  const _Stick({required this.onPush});

  /// Told how far the stick is from its centre, at most 1 in any direction.
  final ValueChanged<Offset> onPush;

  @override
  State<_Stick> createState() => _StickState();
}

class _StickState extends State<_Stick> {
  static const double _radius = 56;
  static const double _thumbRadius = 24;

  int? _pointer;
  Offset _push = Offset.zero;

  void _grab(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _follow(event);
  }

  void _follow(PointerEvent event) {
    if (event.pointer != _pointer) return;
    final reach =
        (event.localPosition - const Offset(_radius, _radius)) / _radius;
    _moveTo(reach.distance > 1 ? reach / reach.distance : reach);
  }

  void _letGo(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _moveTo(Offset.zero);
  }

  void _moveTo(Offset push) {
    // Pausing removes the stick from under the finger that holds it.
    if (!mounted) return;
    setState(() => _push = push);
    widget.onPush(push);
  }

  @override
  Widget build(BuildContext context) => HudArea(
    child: Semantics(
      label: 'Move',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _grab,
        onPointerMove: _follow,
        onPointerUp: _letGo,
        onPointerCancel: _letGo,
        child: DecoratedBox(
          decoration: _plate(shape: CircleBorder(side: _edge)),
          child: SizedBox.square(
            dimension: _radius * 2,
            child: Center(
              child: Transform.translate(
                offset: _push * (_radius - _thumbRadius),
                child: DecoratedBox(
                  decoration: _plate(
                    shape: CircleBorder(side: _edge),
                    isPressed: true,
                  ),
                  child: const SizedBox.square(dimension: _thumbRadius * 2),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final Color _ink = GamePalette.chalk.withValues(alpha: 0.85);

final BorderSide _edge = BorderSide(
  color: GamePalette.pencil.withValues(alpha: 0.55),
  width: 1.5,
);

ShapeDecoration _plate({required ShapeBorder shape, bool isPressed = false}) =>
    ShapeDecoration(
      shape: shape,
      color: isPressed
          ? GamePalette.pencil.withValues(alpha: 0.35)
          : GamePalette.ink.withValues(alpha: 0.45),
    );
