import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/particle_pool.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/weapon_renderer.dart';

class NeonProtocolGame extends FlameGame with KeyboardEvents {
  NeonProtocolGame({required this.gameWorld});

  static const double _fovDegrees = 70;
  static const double _turnSpeed = 2.4;
  static const RenderDetail _detail = RenderDetail.high;

  /// Cells walked per bob, and heights as shares of the screen's.
  static const double _stride = 1.4;
  static const double _bobHeight = 0.007;
  static const double _shakeHeight = 0.012;
  static const double _shakeSpeed = 75;

  static final Set<LogicalKeyboardKey> _controls = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyE,
    LogicalKeyboardKey.keyR,
    LogicalKeyboardKey.keyM,
    LogicalKeyboardKey.space,
    ..._weaponKeys,
  };

  static const List<LogicalKeyboardKey> _weaponKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
  ];

  final GameWorld gameWorld;

  /// Turns off camera bob, weapon sway and shake, and softens flashes.
  bool get reducedMotion => _effects.reducedMotion;
  set reducedMotion(bool value) => _effects.reducedMotion = value;

  final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final PlayerIntent _intent = PlayerIntent();
  final ScreenEffects _effects = ScreenEffects();
  final ParticlePool _particles = ParticlePool(_detail.maxParticles);
  final MinimapRenderer _minimap = MinimapRenderer();
  Set<LogicalKeyboardKey> _held = const {};
  _Renderers? _renderers;
  double _time = 0;

  @override
  Color backgroundColor() => NeonPalette.fog(gameWorld.level.theme);

  @override
  Future<void> onLoad() async {
    final art = await _art;
    _renderers = (
      scene: SceneRenderer(art),
      sprites: SpriteRenderer(art),
      weapon: WeaponRenderer(art),
    );
  }

  @override
  void onRemove() {
    _minimap.dispose();
    _effects.dispose();
    unawaited(_art.then((art) => art.dispose()));
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    _readHeldKeys(dt);
    gameWorld.step(dt, _intent);
    gameWorld.takeEvents().forEach(_show);
    _effects.update(dt);
    _particles.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final size = canvasSize.toSize();
    _view.update(
      size: size,
      fovDegrees: _fovDegrees,
      player: gameWorld.player,
      horizonShift: _headMovement * size.height,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    if (_renderers case final renderers?) _renderWith(renderers, canvas, size);
    canvas.restore();
    super.render(canvas);
  }

  void _renderWith(_Renderers renderers, Canvas canvas, Size size) {
    final (:scene, :sprites, :weapon) = renderers;
    scene.render(
      canvas,
      size,
      gameWorld.grid,
      _view,
      _detail,
      gameWorld.level.theme,
      _time,
      isChargerSpent: gameWorld.isChargerSpent,
    );
    sprites.render(
      canvas,
      size,
      gameWorld,
      _view,
      scene.depth,
      _detail.rayCount,
      _time,
    );
    _particles.render(canvas, size, _view, scene.depth, _detail.rayCount);
    weapon.render(
      canvas,
      size,
      gameWorld.player,
      recoil: _effects.recoil,
      reducedMotion: reducedMotion,
    );
    _effects.render(canvas, size);
    _minimap.render(canvas, size, gameWorld);
  }

  /// Camera bob and shake, as a share of the screen's height.
  double get _headMovement {
    if (reducedMotion) return 0;
    final step = gameWorld.player.bobPhase / _stride * 2 * math.pi;
    return math.sin(step) * _bobHeight +
        math.sin(_time * _shakeSpeed) * _effects.shake * _shakeHeight;
  }

  void _show(GameEvent event) {
    _effects.onEvent(event);
    void burst(int count, Color color) => _particles.burst(
      event.position,
      count: count,
      color: color.toARGB32(),
    );
    switch (event.type) {
      case GameEventType.wallHit:
        burst(9, NeonPalette.weaponLight(gameWorld.player.weapons.current));
      case GameEventType.enemyHit:
        burst(12, NeonPalette.amber);
      case GameEventType.enemyDestroyed:
        burst(44, NeonPalette.ember);
        burst(16, NeonPalette.steelEdge);
      case GameEventType.boltFired:
        burst(6, NeonPalette.amber);
      case _:
        break;
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _held = keysPressed.intersection(_controls);
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyM) {
      _minimap.visible = !_minimap.visible;
    }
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
          dt
      ..interact = _held.contains(LogicalKeyboardKey.keyE)
      ..reload = _held.contains(LogicalKeyboardKey.keyR)
      ..fire = _held.contains(LogicalKeyboardKey.space)
      ..weaponSlot = _heldWeaponSlot;
  }

  int? get _heldWeaponSlot {
    final index = _weaponKeys.indexWhere(_held.contains);
    return index < 0 ? null : index + 1;
  }

  double _axis(LogicalKeyboardKey positive, LogicalKeyboardKey negative) =>
      (_held.contains(positive) ? 1 : 0) - (_held.contains(negative) ? 1 : 0);
}

typedef _Renderers = ({
  SceneRenderer scene,
  SpriteRenderer sprites,
  WeaponRenderer weapon,
});
