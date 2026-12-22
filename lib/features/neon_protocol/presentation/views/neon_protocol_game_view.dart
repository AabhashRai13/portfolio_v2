import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/high_score_repository.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({this.controller, this.pointerLock, super.key});

  /// Left out, the view makes a controller of its own and disposes it.
  final NeonProtocolController? controller;

  /// Disposed with the view.
  final PointerLock? pointerLock;

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  late final NeonProtocolController _controller =
      widget.controller ?? _createController();
  late final GameInput _input = GameInput(
    controller: _controller,
    pointerLock: widget.pointerLock ?? PointerLock(),
  );
  late final _game = NeonProtocolGame(controller: _controller, input: _input);
  late final AppLifecycleListener _lifecycle;
  final FocusNode _focusNode = FocusNode(debugLabel: 'Neon Protocol');
  bool _isTouched =
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChange);
    _focusNode.addListener(_onFocusChange);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycleChange);
    if (_controller.screen == GameScreen.mainMenu) _controller.startNewGame();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _focusNode.removeListener(_onFocusChange);
    _controller
      ..removeListener(_onControllerChange)
      ..pause();
    _input.dispose();
    if (widget.controller == null) _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  static NeonProtocolController _createController() => NeonProtocolController(
    settingsRepository: getIt<GameSettingsRepository>(),
    highScoreRepository: getIt<HighScoreRepository>(),
  );

  void _onControllerChange() {
    if (_controller.screen == GameScreen.playing) _focusNode.requestFocus();
  }

  void _onFocusChange() {
    if (!_focusNode.hasPrimaryFocus) _controller.pause();
  }

  void _onLifecycleChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _controller.pause();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.mouse && !_isTouched) {
      setState(() => _isTouched = true);
    }
    if (_controller.screen == GameScreen.paused) {
      _controller.resume();
    } else if (_focusNode.hasPrimaryFocus) {
      _input.onPointerDown(event);
    } else if (_controller.screen == GameScreen.playing) {
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _input.onPointerMove,
        onPointerUp: _input.onPointerUp,
        onPointerCancel: _input.onPointerUp,
        child: GameWidget(game: _game, focusNode: _focusNode),
      ),
      if (_isTouched)
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => _controller.screen == GameScreen.playing
              ? TouchControls(controller: _controller, input: _input)
              : const SizedBox.shrink(),
        ),
    ],
  );
}
