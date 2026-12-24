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
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hand_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hiding_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/load_error.dart';

class NeonProtocolGame extends FlameGame with KeyboardEvents {
  NeonProtocolGame({
    required this.controller,
    required this.input,
    required this.audio,
  }) {
    // Flame would resume by itself when the tab returns.
    pauseWhenBackgrounded = false;
  }

  /// As a share of the screen's height.
  static const double _bobHeight = 0.007;

  final NeonProtocolController controller;
  final GameInput input;
  final GameAudio audio;

  late final GameWorld _backdrop = _backdropOf(controller.firstLevel);
  late final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final MinimapRenderer _minimap = MinimapRenderer();
  final ScreenEffects _effects = ScreenEffects();
  final HidingView _hidingView = HidingView();
  GameWorld? _world;
  SceneDressing _dressing = const SceneDressing.none();
  _Renderers? _renderers;
  double _time = 0;

  static GameWorld _backdropOf(LevelDefinition level) {
    final world = GameWorld(level);
    final view = level.dressing.menuView;
    if (view == null) return world;
    world.player
      ..position.setValues(view.x, view.y)
      ..angle = view.angle;
    return world;
  }

  /// The level in play, or the first one standing still behind the menu.
  GameWorld get _worldInView => controller.world ?? _backdrop;

  @override
  Color backgroundColor() => GamePalette.haze(_worldInView.level.theme);

  @override
  Future<void> onLoad() async {
    final art = await reportingErrors(
      () => _art,
      during: 'while loading the art',
    );
    _renderers = (
      scene: SceneRenderer(art),
      sprites: SpriteRenderer(art),
      hand: HandRenderer(art),
    );
  }

  @override
  void onRemove() {
    _minimap.dispose();
    _effects.dispose();
    _renderers?.scene.dispose();
    _art.then((art) => art.dispose()).ignore();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!identical(_worldInView, _world)) _enterWorld();
    // Flame also calls this while laying out, with no time passed. Listeners
    // could not rebuild then, so nothing may change.
    if (_isInterrupted || dt == 0) return;
    _time += dt;
    input.beforeStep(dt);
    final wasPlaying = controller.screen == GameScreen.playing;
    controller.tick(dt).forEach(_present);
    if (wasPlaying) _soundEnding();
  }

  bool get _isInterrupted => controller.screen != GameScreen.playing;

  RenderDetail get _detail => switch (controller.settings.quality) {
    GraphicsQuality.low => RenderDetail.low,
    GraphicsQuality.medium => RenderDetail.medium,
    GraphicsQuality.high || GraphicsQuality.auto => RenderDetail.high,
  };

  void _enterWorld() {
    final world = _world = _worldInView;
    _dressing = SceneDressing.of(world.level, world.grid);
    _time = 0;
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
    final (:scene, :sprites, :hand) = renderers;
    final detail = _detail;
    final reducedMotion = controller.reducedMotion;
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
      dressing: _dressing,
    );
    sprites.render(
      canvas,
      size,
      world,
      _view,
      scene.depth,
      scene.wallsUnderRoof,
      detail.rayCount,
      _time,
    );
    hand.render(canvas, size, world.player, reducedMotion: reducedMotion);
    if (world.player.isHiding) _hidingView.render(canvas, size);
    if (!identical(world, _backdrop)) {
      _effects.render(canvas, size, world);
      _minimap
        ..visible = input.minimapVisible.value
        ..render(canvas, size, world);
    }
    canvas.restore();
  }

  double _headMovement(GameWorld world) =>
      math.sin(world.player.bobPhase / Player.stride * 2 * math.pi) *
      _bobHeight;

  void _soundEnding() {
    switch (controller.screen) {
      case GameScreen.levelComplete || GameScreen.campaignComplete:
        audio.play(GameSound.escaped);
      case GameScreen.caught:
        audio.play(GameSound.caught);
      case _:
        break;
    }
  }

  void _present(GameEvent event) =>
      audio.onEvent(event, heardFrom: _world!.player.position);

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) => input.onKeyEvent(event);
}

typedef _Renderers = ({
  SceneRenderer scene,
  SpriteRenderer sprites,
  HandRenderer hand,
});
