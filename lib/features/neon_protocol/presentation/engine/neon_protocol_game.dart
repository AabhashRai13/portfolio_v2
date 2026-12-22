import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/particle_pool.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/weapon_renderer.dart';

class NeonProtocolGame extends FlameGame with KeyboardEvents {
  NeonProtocolGame({
    required this.controller,
    required this.input,
    required this.audio,
  }) {
    // Flame would resume by itself when the tab returns.
    pauseWhenBackgrounded = false;
  }

  /// Heights as shares of the screen's.
  static const double _bobHeight = 0.007;
  static const double _shakeHeight = 0.012;
  static const double _shakeSpeed = 75;

  final NeonProtocolController controller;
  final GameInput input;
  final GameAudio audio;

  late final GameWorld _backdrop = GameWorld(controller.firstLevel);
  final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final MinimapRenderer _minimap = MinimapRenderer();
  ScreenEffects _effects = ScreenEffects();
  late ParticlePool _particles = ParticlePool(_detail.maxParticles);
  GameWorld? _world;
  _Renderers? _renderers;
  double _time = 0;

  /// The level in play, or the first one standing still behind the menu.
  GameWorld get _worldInView => controller.world ?? _backdrop;

  @override
  Color backgroundColor() => NeonPalette.fog(_worldInView.level.theme);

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
    if (!identical(_worldInView, _world)) _enterWorld();
    _applySettings();
    // Flame also calls this while laying out, with no time passed. Listeners
    // could not rebuild then, so nothing may change.
    if (_isInterrupted || dt == 0) return;
    _time += dt;
    input.beforeStep(dt);
    final wasPlaying = controller.screen == GameScreen.playing;
    controller.tick(dt).forEach(_present);
    if (wasPlaying) _soundEnding();
    input.afterStep();
    _effects.update(dt);
    _particles.update(dt);
  }

  /// Once a level has ended, its last sparks and flashes still die down.
  bool get _isInterrupted =>
      controller.screen != GameScreen.playing &&
      _world?.status == WorldStatus.running;

  RenderDetail get _detail => switch (controller.settings.quality) {
    GraphicsQuality.low => RenderDetail.low,
    GraphicsQuality.medium => RenderDetail.medium,
    GraphicsQuality.high || GraphicsQuality.auto => RenderDetail.high,
  };

  void _enterWorld() {
    _world = _worldInView;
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
      firedWeapon: _effects.firedWeapon,
      reducedMotion: reducedMotion,
    );
    if (!identical(world, _backdrop)) {
      _effects.render(canvas, size);
      _minimap
        ..visible = input.minimapVisible.value
        ..render(canvas, size, world);
    }
    canvas.restore();
  }

  /// Camera bob and shake, as a share of the screen's height.
  double _headMovement(GameWorld world) {
    final step = world.player.bobPhase / Player.stride * 2 * math.pi;
    return math.sin(step) * _bobHeight +
        math.sin(_time * _shakeSpeed) * _effects.shake * _shakeHeight;
  }

  void _soundEnding() {
    switch (controller.screen) {
      case GameScreen.levelComplete || GameScreen.campaignComplete:
        audio.play(GameSound.missionComplete);
      case GameScreen.gameOver:
        audio.play(GameSound.gameOver);
      case _:
        break;
    }
  }

  void _present(GameEvent event) {
    _effects.onEvent(event);
    audio.onEvent(event, heardFrom: _world!.player.position);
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
  ) => input.onKeyEvent(event);
}

typedef _Renderers = ({
  SceneRenderer scene,
  SpriteRenderer sprites,
  WeaponRenderer weapon,
});
