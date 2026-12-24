import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/auto_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hiding_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';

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

  late final GameWorld _backdrop = GameWorld(controller.firstLevel);
  late final Future<GameArt> _art = _paintArt();
  final CameraView _view = CameraView();
  final MinimapRenderer _minimap = MinimapRenderer();
  final ScreenEffects _effects = ScreenEffects();
  final HidingView _hidingView = HidingView();
  final AutoDetail _autoDetail = AutoDetail();
  late final Listenable _whatIsDrawn = Listenable.merge([
    controller,
    input.minimapVisible,
  ]);
  GameWorld? _world;
  _Renderers? _renderers;
  double _time = 0;

  /// The level in play, or the first one standing still behind the menu.
  GameWorld get _worldInView => controller.world ?? _backdrop;

  @override
  Color backgroundColor() => GamePalette.haze(_worldInView.level.theme);

  Future<GameArt> _paintArt() async {
    try {
      return await GameArt.paint();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Neon Protocol',
          context: ErrorDescription('while loading the art'),
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> onLoad() async {
    final art = await _art;
    _renderers = (
      scene: SceneRenderer(art),
      sprites: SpriteRenderer(art),
    );
  }

  @override
  void onMount() {
    super.onMount();
    _whatIsDrawn.addListener(_runOnlyDuringPlay);
    _runOnlyDuringPlay();
  }

  /// Nothing moves on the other screens, so each is drawn once and then
  /// again whenever what is drawn changes.
  void _runOnlyDuringPlay() {
    if (controller.screen == GameScreen.playing) return resumeEngine();
    pauseEngine();
    stepEngine();
  }

  @override
  void onRemove() {
    _whatIsDrawn.removeListener(_runOnlyDuringPlay);
    _minimap.dispose();
    _effects.dispose();
    _art.then((art) => art.dispose()).ignore();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _enterWorldInView();
    // Flame also calls this while laying out, with no time passed. Listeners
    // could not rebuild then, so nothing may change.
    if (_isInterrupted || dt == 0) return;
    if (_adaptsDetail) _autoDetail.frameTook(dt);
    _time += dt;
    input.beforeStep(dt);
    final wasPlaying = controller.screen == GameScreen.playing;
    controller.tick(dt).forEach(_present);
    if (wasPlaying) _soundEnding();
  }

  bool get _isInterrupted => controller.screen != GameScreen.playing;

  bool get _adaptsDetail => controller.settings.quality == GraphicsQuality.auto;

  RenderDetail get _detail => switch (controller.settings.quality) {
    GraphicsQuality.low => RenderDetail.low,
    GraphicsQuality.medium => RenderDetail.medium,
    GraphicsQuality.high => RenderDetail.high,
    GraphicsQuality.auto => _autoDetail.detail,
  };

  void _enterWorldInView() {
    if (identical(_worldInView, _world)) return;
    _world = _worldInView;
    _time = 0;
  }

  @override
  void render(Canvas canvas) {
    // The menu is first drawn before any update, with the loop at rest.
    _enterWorldInView();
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
    final (:scene, :sprites) = renderers;
    final detail = _detail;
    _lookAt(world, size);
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
    if (world.player.isHiding) _hidingView.render(canvas, size);
    if (!identical(world, _backdrop)) {
      _effects.render(canvas, size, world);
      _minimap
        ..visible = input.minimapVisible.value
        ..render(canvas, size, world);
    }
    canvas.restore();
  }

  /// The eye follows the player about, and looks out of his hiding place
  /// with him.
  void _lookAt(GameWorld world, Size size) {
    final fovDegrees = controller.settings.fieldOfView;
    final sway = controller.reducedMotion
        ? 0.0
        : _headMovement(world) * size.height;
    if (world.player.isHiding) {
      _view.update(
        size: size,
        fovDegrees: fovDegrees,
        player: world.player,
        horizonShift: sway,
      );
    } else {
      _view.follow(
        size: size,
        fovDegrees: fovDegrees,
        player: world.player,
        grid: world.grid,
        horizonShift: sway,
      );
    }
  }

  /// Once in a walk of two strides, because a dip with every step shakes
  /// the view at a run.
  double _headMovement(GameWorld world) =>
      math.sin(world.player.bobPhase / Player.stride * math.pi) * _bobHeight;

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
});
