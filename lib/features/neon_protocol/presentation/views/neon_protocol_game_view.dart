import 'dart:async';

import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hud_areas.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_load_status.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/game_hud.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/briefing_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/caught_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/controls_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/level_complete_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/main_menu_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/pause_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/settings_overlay.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({
    this.controller,
    this.pointerLock,
    this.soundPlayer,
    this.isPlaying,
    super.key,
  });

  /// Left out, the view makes a controller of its own and disposes it.
  final NeonProtocolController? controller;

  /// Disposed with the view.
  final PointerLock? pointerLock;

  /// Disposed with the view.
  final SoundPlayer? soundPlayer;

  /// Told whether a level is being played, as opposed to a menu being up.
  final ValueNotifier<bool>? isPlaying;

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  static const String _hud = 'hud';

  late final NeonProtocolController _controller =
      widget.controller ?? _createController();
  late final GameInput _input = GameInput(
    controller: _controller,
    pointerLock: widget.pointerLock ?? PointerLock(),
  );
  late final GameAudio _audio = GameAudio(
    player: widget.soundPlayer ?? FlameSoundPlayer(),
  );
  late final _game = NeonProtocolGame(
    controller: _controller,
    input: _input,
    audio: _audio,
  );
  late final AppLifecycleListener _lifecycle;
  late final Widget _gameWidget;
  late final Map<String, OverlayWidgetBuilder<NeonProtocolGame>> _overlays = {
    _hud: (_, _) => GameHud(hud: _controller.hud, isTouched: _isTouched),
    for (final screen in GameScreen.values)
      if (screen != GameScreen.playing) screen.name: (_, _) => _menu(screen),
  };
  final FocusNode _focusNode = FocusNode(
    debugLabel: 'Neon Protocol',
    skipTraversal: true,
  );
  final ValueNotifier<bool> _isTouched = ValueNotifier(
    defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS,
  );

  @override
  void initState() {
    super.initState();
    _gameWidget = GameWidget(
      game: _game,
      focusNode: _focusNode,
      overlayBuilderMap: _overlays,
      loadingBuilder: (_) => const GameLoadProgress(),
      errorBuilder: (_, _) => const GameLoadFailure(),
    );
    _showOverlays();
    _controller.addListener(_onControllerChange);
    _focusNode.addListener(_onFocusChange);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycleChange);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _focusNode.removeListener(_onFocusChange);
    _controller
      ..removeListener(_onControllerChange)
      ..pause();
    _input.dispose();
    unawaited(_audio.dispose());
    if (widget.controller == null) _controller.dispose();
    _focusNode.dispose();
    _isTouched.dispose();
    super.dispose();
  }

  static NeonProtocolController _createController() => NeonProtocolController(
    settingsRepository: getIt<GameSettingsRepository>(),
    recordsRepository: getIt<GameRecordsRepository>(),
  );

  Widget _menu(GameScreen screen) => switch (screen) {
    GameScreen.mainMenu => MainMenuOverlay(controller: _controller),
    GameScreen.controls => ControlsOverlay(
      controller: _controller,
      isTouched: _isTouched.value,
    ),
    GameScreen.settings => SettingsOverlay(controller: _controller),
    GameScreen.briefing => BriefingOverlay(controller: _controller),
    GameScreen.paused => PauseOverlay(controller: _controller),
    GameScreen.caught => CaughtOverlay(controller: _controller),
    GameScreen.levelComplete ||
    GameScreen.campaignComplete => LevelCompleteOverlay(
      controller: _controller,
    ),
    GameScreen.playing => const SizedBox.shrink(),
  };

  void _showOverlays() {
    final screen = _controller.screen;
    final isInLevel =
        screen == GameScreen.playing || screen == GameScreen.paused;
    for (final name in _overlays.keys) {
      _game.overlays.setActive(
        name,
        active: name == screen.name || (name == _hud && isInLevel),
        priority: name == _hud ? 0 : 1,
      );
    }
  }

  void _onControllerChange() {
    widget.isPlaying?.value = _controller.screen == GameScreen.playing;
    _showOverlays();
    _updateAudio();
    if (_controller.screen != GameScreen.playing) return;
    _focusNode.requestFocus();
    if (_mayLockMouse) _input.lockMouse();
  }

  void _updateAudio() {
    final isPlaying = _controller.screen == GameScreen.playing;
    _audio
      ..volume = _controller.settings.volume
      ..setPaused(paused: !isPlaying);
    if (isPlaying) _audio.unlock();
  }

  /// Browsers do not count Esc as a request from the player.
  bool get _mayLockMouse =>
      !_isTouched.value &&
      !HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.escape);

  void _onFocusChange() {
    if (!_focusNode.hasPrimaryFocus) _controller.pause();
  }

  void _onLifecycleChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _controller.pause();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.mouse) _isTouched.value = true;
    if (_focusNode.hasPrimaryFocus) {
      _input.onPointerDown(event);
    } else if (!_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) => HudAreasScope(
    areas: _game.hudAreas,
    child: Stack(
      key: _game.hudAreas.canvasKey,
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _input.onPointerMove,
          onPointerUp: _input.onPointerUp,
          onPointerCancel: _input.onPointerUp,
          child: _gameWidget,
        ),
        ListenableBuilder(
          listenable: Listenable.merge([_controller, _isTouched]),
          builder: (context, _) =>
              _isTouched.value && _controller.screen == GameScreen.playing
              ? TouchControls(controller: _controller, input: _input)
              : const SizedBox.shrink(),
        ),
      ],
    ),
  );
}
