import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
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
  NeonProtocolGame({required this.controller}) {
    // Flame would resume by itself when the tab returns.
    pauseWhenBackgrounded = false;
  }

  static const double _turnSpeed = 2.4;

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

  final NeonProtocolController controller;

  final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final MinimapRenderer _minimap = MinimapRenderer();
  ScreenEffects _effects = ScreenEffects();
  late ParticlePool _particles = ParticlePool(_detail.maxParticles);
  GameWorld? _world;
  Set<LogicalKeyboardKey> _held = const {};
  _Renderers? _renderers;
  double _time = 0;

  @override
  Color backgroundColor() =>
      NeonPalette.fog(controller.world?.level.theme ?? LevelTheme.facility);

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
    if (!identical(controller.world, _world)) _enterWorld();
    _applySettings();
    if (_isInterrupted) return;
    _time += dt;
    if (_isPlaying) _readHeldKeys(dt);
    controller.tick(dt).forEach(_show);
    _effects.update(dt);
    _particles.update(dt);
  }

  bool get _isPlaying => controller.screen == GameScreen.playing;

  /// Once a level has ended, its last sparks and flashes still die down.
  bool get _isInterrupted =>
      !_isPlaying && _world?.status == WorldStatus.running;

  RenderDetail get _detail => switch (controller.settings.quality) {
    GraphicsQuality.low => RenderDetail.low,
    GraphicsQuality.medium => RenderDetail.medium,
    GraphicsQuality.high || GraphicsQuality.auto => RenderDetail.high,
  };

  void _enterWorld() {
    _world = controller.world;
    _time = 0;
    _effects.dispose();
    _effects = ScreenEffects();
    _particles = ParticlePool(_detail.maxParticles);
  }

  void _applySettings() {
    _effects.reducedMotion = controller.reducedMotion;
    final capacity = _detail.maxParticles;
    if (_particles.capacity != capacity) _particles = ParticlePool(capacity);
  }

  @override
  void render(Canvas canvas) {
    if ((_world, _renderers) case (final world?, final renderers?)) {
      _renderWorld(world, renderers, canvas, canvasSize.toSize());
    }
    super.render(canvas);
  }

  void _renderWorld(
    GameWorld world,
    _Renderers renderers,
    Canvas canvas,
    Size size,
  ) {
    final (:scene, :sprites, :weapon) = renderers;
    final detail = _detail;
    final reducedMotion = _effects.reducedMotion;
    _view.update(
      size: size,
      fovDegrees: controller.settings.fieldOfView,
      player: world.player,
      horizonShift: reducedMotion ? 0 : _headMovement(world) * size.height,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    scene.render(
      canvas,
      size,
      world.grid,
      _view,
      detail,
      world.level.theme,
      _time,
      isChargerSpent: world.isChargerSpent,
    );
    sprites.render(
      canvas,
      size,
      world,
      _view,
      scene.depth,
      detail.rayCount,
      _time,
    );
    _particles.render(canvas, size, _view, scene.depth, detail.rayCount);
    weapon.render(
      canvas,
      size,
      world.player,
      recoil: _effects.recoil,
      reducedMotion: reducedMotion,
    );
    _effects.render(canvas, size);
    _minimap.render(canvas, size, world);
    canvas.restore();
  }

  /// Camera bob and shake, as a share of the screen's height.
  double _headMovement(GameWorld world) {
    final step = world.player.bobPhase / _stride * 2 * math.pi;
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
        burst(9, NeonPalette.weaponLight(_world!.player.weapons.current));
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
    controller.intent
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
