import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult, MediaQuery;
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
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/auto_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hiding_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/line_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_finish.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_look.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hud_areas.dart';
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
  static const double _bobAtARun = 2;

  /// Degrees that the view widens by while the player is chased, and how
  /// much of that it gains or loses in a second.
  static const double _widerWhenChased = 9;
  static const double _wideningPerSecond = 2.5;

  final NeonProtocolController controller;
  final GameInput input;
  final GameAudio audio;
  final HudAreas hudAreas = HudAreas();

  late final GameWorld _backdrop = _backdropOf(controller.firstLevel);
  late final Future<GameArt> _art = GameArt.paint();
  final CameraView _view = CameraView();
  final HunterVoices _voices = HunterVoices();
  final LineRenderer _lines = LineRenderer();
  final MinimapRenderer _minimap = MinimapRenderer();
  final ScreenEffects _effects = ScreenEffects();
  final HidingView _hidingView = HidingView();
  final ViewFinish _finish = ViewFinish();
  final AutoDetail _autoDetail = AutoDetail();
  late final Listenable _whatIsDrawn = Listenable.merge([
    controller,
    input.minimapVisible,
  ]);
  GameWorld? _world;
  SceneDressing _dressing = const SceneDressing.none();
  _Renderers? _renderers;
  double _time = 0;

  /// From 0 to 1.
  double _widening = 0;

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
    _lines.dispose();
    _minimap.dispose();
    _effects.dispose();
    _finish.dispose();
    _renderers?.scene.dispose();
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
    _finish.easeTowards(ViewLook.around(_worldInView), dt);
    _widenWhileChased(dt);
    input.beforeStep(dt);
    final wasPlaying = controller.screen == GameScreen.playing;
    controller.tick(dt).forEach(_present);
    if (wasPlaying) _soundEnding();
  }

  void _widenWhileChased(double dt) {
    final isChased = controller.world?.awareness == Awareness.chased;
    final change = _wideningPerSecond * dt * (isChased ? 1 : -1);
    _widening = (_widening + change).clamp(0, 1);
  }

  bool get _isInterrupted => controller.screen != GameScreen.playing;

  double get _pixelsPerPoint {
    final context = buildContext;
    return context == null ? 1 : MediaQuery.devicePixelRatioOf(context);
  }

  bool get _adaptsDetail => controller.settings.quality == GraphicsQuality.auto;

  RenderDetail get _detail => switch (controller.settings.quality) {
    GraphicsQuality.low => RenderDetail.low,
    GraphicsQuality.medium => RenderDetail.medium,
    GraphicsQuality.high => RenderDetail.finest,
    GraphicsQuality.auto => _autoDetail.detail,
  };

  void _enterWorldInView() {
    if (identical(_worldInView, _world)) return;
    final world = _world = _worldInView;
    _dressing = SceneDressing.of(world.level, world.grid);
    _time = 0;
    _widening = 0;
    _finish.settleOn(ViewLook.around(world));
    _voices.clear();
    _minimap.forgetNoises();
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
    _finish.render(
      canvas,
      size,
      detail: detail,
      pixelsPerPoint: _pixelsPerPoint,
      time: controller.reducedMotion ? 0 : _time,
      paintWorld: (canvas) {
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
          furniture: scene.furniture,
        );
      },
    );
    if (world.player.isHiding) _hidingView.render(canvas, size);
    if (world.player.isTuckedUnder) _hidingView.renderUnderneath(canvas, size);
    if (!identical(world, _backdrop)) {
      _effects.render(
        canvas,
        size,
        world,
        isStill: controller.reducedMotion,
      );
      if (!ScreenEffects.isDark(world)) {
        _lines.render(
          canvas,
          size,
          world,
          _view,
          _voices,
          world.elapsed,
          keptClear: hudAreas.all,
        );
      }
      _minimap
        ..visible = input.minimapVisible.value
        ..render(canvas, size, world, isStill: controller.reducedMotion);
    }
    canvas.restore();
  }

  /// The eye follows the player about. It looks through his own eyes out of
  /// a hiding place, and at the view that was picked for the menu.
  void _lookAt(GameWorld world, Size size) {
    final isStill = controller.reducedMotion;
    final fovDegrees =
        controller.settings.fieldOfView +
        (isStill ? 0 : _widerWhenChased * _widening);
    final sway = isStill ? 0.0 : _headMovement(world) * size.height;
    final isThroughHisEyes =
        world.player.isHiding || identical(world, _backdrop);
    if (isThroughHisEyes) {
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
        eye: world.eye,
        horizonShift: sway,
      );
    }
  }

  /// Once in a walk of two strides, because a dip with every step shakes
  /// the view at a run.
  double _headMovement(GameWorld world) =>
      math.sin(world.player.bobPhase / Player.stride * math.pi) *
      _bobHeight *
      (world.player.isRunning ? _bobAtARun : 1);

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

  void _present(GameEvent event) {
    final world = _world!;
    final player = world.player;
    audio.onEvent(
      event,
      heardFrom: player.position,
      bearing: player.bearingOf(event.position - player.position),
    );
    _voices.hear(event, at: world.elapsed);
    _minimap.hear(event, at: world.elapsed);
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
});
