import 'dart:async';
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';

class NeonProtocolGame extends FlameGame with KeyboardEvents {
  NeonProtocolGame({required this.grid, required this.player});

  static const double _fovDegrees = 70;
  static const double _turnSpeed = 2.4;
  static const LevelTheme _theme = LevelTheme.facility;

  static final Set<LogicalKeyboardKey> _controls = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  final LevelGrid grid;
  final Player player;

  final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final PlayerIntent _intent = PlayerIntent();
  Set<LogicalKeyboardKey> _held = const {};
  SceneRenderer? _scene;
  double _time = 0;

  @override
  Color backgroundColor() => NeonPalette.fog(_theme);

  @override
  Future<void> onLoad() async {
    _scene = SceneRenderer(await _art);
  }

  @override
  void onRemove() {
    unawaited(_art.then((art) => art.dispose()));
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    _readHeldKeys(dt);
    player.move(_intent, grid, dt);
  }

  @override
  void render(Canvas canvas) {
    final size = canvasSize.toSize();
    _view.update(size: size, fovDegrees: _fovDegrees, player: player);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _scene?.render(
      canvas,
      size,
      grid,
      _view,
      RenderDetail.high,
      _theme,
      _time,
    );
    canvas.restore();
    super.render(canvas);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _held = keysPressed.intersection(_controls);
    return _controls.contains(event.logicalKey)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  void _readHeldKeys(double dt) {
    _intent
      ..forward = _axis(LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyS)
      ..strafe = _axis(LogicalKeyboardKey.keyD, LogicalKeyboardKey.keyA)
      ..turn =
          _axis(LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft) *
          _turnSpeed *
          dt;
  }

  double _axis(LogicalKeyboardKey positive, LogicalKeyboardKey negative) =>
      (_held.contains(positive) ? 1 : 0) - (_held.contains(negative) ? 1 : 0);
}
