import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';

/// What the player does for as long as a key, button or finger stays down.
enum HeldAction {
  walkForward,
  walkBack,
  stepLeft,
  stepRight,
  turnLeft,
  turnRight,
  run,
  creep,
}

/// How the player has been told to stay until he is told otherwise.
enum _Down { no, crouching, crawling }

/// Turns keys, mouse and touch into the controller's [PlayerIntent] while a
/// level is being played, and does nothing on any other screen.
class GameInput {
  GameInput({
    required this.controller,
    required this.pointerLock,
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock {
    _wasPlaying = _isPlaying;
    controller.addListener(_onControllerChange);
    _lockEvents = [
      pointerLock.movement.listen(_onLockedMovement),
      pointerLock.presses.listen(_onPress),
      pointerLock.changes.listen(_onLockChange),
    ];
  }

  static const double _radiansPerPixel = 0.0025;
  static const double _keyTurnPerSecond = 2.4;

  /// Some browsers report one huge movement as the lock starts.
  static const double _longestMovement = 300;

  /// Browsers refuse the lock for a short time after Esc, so a refused one is
  /// worth asking for once more.
  static const int _lockTriesPerResume = 2;
  static const Duration _lockRetryDelay = Duration(seconds: 2);

  static final Map<LogicalKeyboardKey, HeldAction> _heldKeys = {
    LogicalKeyboardKey.keyW: HeldAction.walkForward,
    LogicalKeyboardKey.arrowUp: HeldAction.walkForward,
    LogicalKeyboardKey.keyS: HeldAction.walkBack,
    LogicalKeyboardKey.arrowDown: HeldAction.walkBack,
    LogicalKeyboardKey.keyA: HeldAction.stepLeft,
    LogicalKeyboardKey.keyD: HeldAction.stepRight,
    LogicalKeyboardKey.arrowLeft: HeldAction.turnLeft,
    LogicalKeyboardKey.arrowRight: HeldAction.turnRight,
    LogicalKeyboardKey.shiftLeft: HeldAction.run,
    LogicalKeyboardKey.shiftRight: HeldAction.run,
    LogicalKeyboardKey.space: HeldAction.creep,
  };

  final NeonProtocolController controller;
  final PointerLock pointerLock;
  final DateTime Function() _clock;

  late final Map<LogicalKeyboardKey, VoidCallback> _pressedKeys = {
    LogicalKeyboardKey.keyE: interact,
    LogicalKeyboardKey.keyC: toggleCrouch,
    LogicalKeyboardKey.keyX: toggleCrawl,
    LogicalKeyboardKey.keyQ: lean,
    LogicalKeyboardKey.keyR: spillMarbles,
    LogicalKeyboardKey.keyG: throwDuster,
    LogicalKeyboardKey.keyF: shove,
    LogicalKeyboardKey.keyZ: stopAiming,
    LogicalKeyboardKey.keyM: toggleMinimap,
    LogicalKeyboardKey.escape: controller.pause,
  };

  late final List<StreamSubscription<void>> _lockEvents;

  final ValueNotifier<bool> _minimapVisible = ValueNotifier(true);

  /// Every key, button and finger that is down, by what it does.
  final Map<Object, HeldAction> _held = {};
  Offset _stick = Offset.zero;
  _Down _down = _Down.no;
  GameWorld? _worldPlayed;
  int? _lookPointer;
  int? _mousePointer;
  bool _isMouseDown = false;
  late bool _wasPlaying;
  int _lockTries = 0;
  late DateTime _lastLockTry;
  bool _isDisposed = false;

  ValueListenable<bool> get minimapVisible => _minimapVisible;

  PlayerIntent get _intent => controller.intent;

  bool get _isPlaying =>
      !_isDisposed && controller.screen == GameScreen.playing;

  KeyEventResult onKeyEvent(KeyEvent event) {
    if (event is KeyUpEvent) release(event.physicalKey);
    if (_isCommandKey(event.logicalKey)) _releaseKeys();
    if (!_isPlaying || _isShortcut) return KeyEventResult.ignored;
    final heldAction = _heldKeys[event.logicalKey];
    final pressedAction = _pressedKeys[event.logicalKey];
    if (heldAction == null && pressedAction == null) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      if (heldAction != null) hold(event.physicalKey, heldAction);
      pressedAction?.call();
    }
    return KeyEventResult.handled;
  }

  void onPointerDown(PointerDownEvent event) {
    if (!_isPlaying) return;
    if (event.kind == PointerDeviceKind.mouse) {
      if (event.buttons & kPrimaryButton == 0) return;
      _mousePointer = event.pointer;
      _aimOnce();
      lockMouse();
    }
    _lookPointer ??= event.pointer;
  }

  /// For a press that starts or resumes play. A refused lock is asked for once
  /// more on a later one.
  void lockMouse() {
    if (_isPlaying && _mayRequestLock) unawaited(_requestLock());
  }

  void onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _lookPointer || pointerLock.isLocked) return;
    _look(event.delta);
  }

  void onPointerUp(PointerEvent event) {
    if (event.pointer == _mousePointer) _letFly();
    if (event.pointer == _lookPointer) _lookPointer = null;
  }

  /// A press that was taken away is not one that he let go of.
  void onPointerCancel(PointerCancelEvent event) {
    if (event.pointer == _mousePointer) stopAiming();
    onPointerUp(event);
  }

  /// Keeps [action] going until [control], the key, button or finger behind
  /// it, is released.
  void hold(Object control, HeldAction action) {
    if (!_isPlaying) return;
    if (action == HeldAction.run) _down = _Down.no;
    _held[control] = action;
    _applyHeld();
  }

  void release(Object control) {
    if (_held.remove(control) != null) _applyHeld();
  }

  /// [push] reaches from the stick's centre, at most 1 long, with y downwards.
  void moveStick(Offset push) {
    if (!_isPlaying) return;
    _stick = push;
    _applyHeld();
  }

  /// Shows where a throw would go until [throwBall] or [stopAiming].
  void aim() {
    if (_isPlaying) _intent.aim = true;
  }

  /// Puts the ball away again.
  void stopAiming() => _intent.aim = false;

  /// For a finger that holds something else and turns the view meanwhile.
  void lookBy(Offset pixels) {
    if (_isPlaying) _look(pixels);
  }

  /// Throws what he has taken aim with.
  void throwBall() {
    if (_isPlaying && _intent.aim) _intent.throwBall = true;
    stopAiming();
  }

  void spillMarbles() {
    if (_isPlaying) _intent.spillMarbles = true;
  }

  void throwDuster() {
    if (_isPlaying) _intent.throwDuster = true;
  }

  void shove() {
    if (_isPlaying) _intent.shove = true;
  }

  void interact() {
    if (_isPlaying) _intent.interact = true;
  }

  void lean() {
    if (_isPlaying) _intent.lean = true;
  }

  void toggleCrouch() => _toggle(_Down.crouching);

  void toggleCrawl() => _toggle(_Down.crawling);

  void _toggle(_Down down) {
    if (!_isPlaying) return;
    _down = _down == down ? _Down.no : down;
    _applyHeld();
  }

  void toggleMinimap() => _minimapVisible.value = !_minimapVisible.value;

  void beforeStep(double dt) {
    final direction = _axis(HeldAction.turnRight, HeldAction.turnLeft);
    final time = math.min(dt, NeonProtocolController.longestFrame);
    _intent.turn += direction * _keyTurnPerSecond * time;
  }

  void releaseAll() {
    _held.clear();
    _stick = Offset.zero;
    _lookPointer = null;
    _mousePointer = null;
    _isMouseDown = false;
    _intent.clear();
  }

  void dispose() {
    _isDisposed = true;
    controller.removeListener(_onControllerChange);
    for (final events in _lockEvents) {
      unawaited(events.cancel());
    }
    releaseAll();
    pointerLock
      ..release()
      ..dispose();
    _minimapVisible.dispose();
  }

  void _onControllerChange() {
    if (_isPlaying == _wasPlaying) return;
    _wasPlaying = _isPlaying;
    if (_isPlaying) return _getBackDown();
    _lockTries = 0;
    releaseAll();
    pointerLock.release();
  }

  /// As he was before a pause, but every attempt begins on his feet.
  void _getBackDown() {
    if (!identical(controller.world, _worldPlayed)) _down = _Down.no;
    _worldPlayed = controller.world;
    _applyHeld();
  }

  bool get _mayRequestLock {
    if (_lockTries == 0) return true;
    return _lockTries < _lockTriesPerResume &&
        _clock().difference(_lastLockTry) >= _lockRetryDelay;
  }

  Future<void> _requestLock() async {
    _lockTries++;
    _lastLockTry = _clock();
    await pointerLock.request();
    if (!_isPlaying) pointerLock.release();
  }

  void _onLockedMovement(Offset pixels) {
    if (_isPlaying && pixels.distance <= _longestMovement) _look(pixels);
  }

  void _onPress(bool isDown) => isDown ? _aimOnce() : _letFly();

  /// Flutter and the browser both report the same press as the lock starts.
  void _aimOnce() {
    if (_isMouseDown) return;
    _isMouseDown = true;
    aim();
  }

  /// Either may also miss the release.
  void _letFly() {
    if (_isMouseDown) throwBall();
    if (_lookPointer == _mousePointer) _lookPointer = null;
    _mousePointer = null;
    _isMouseDown = false;
  }

  /// The browser keeps the Esc key that ends the lock to itself.
  void _onLockChange(bool isLocked) {
    if (!isLocked) controller.pause();
  }

  void _look(Offset pixels) {
    final radians = pixels * _radiansPerPixel * controller.settings.sensitivity;
    _intent
      ..turn += radians.dx
      ..lift -= radians.dy;
  }

  static bool _isCommandKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.metaLeft || key == LogicalKeyboardKey.metaRight;

  /// macOS never reports a key let go while Cmd is down.
  void _releaseKeys() {
    _held.removeWhere((control, _) => control is PhysicalKeyboardKey);
    _applyHeld();
  }

  static bool get _isShortcut {
    final keyboard = HardwareKeyboard.instance;
    return keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed;
  }

  void _applyHeld() {
    final forward = _axis(HeldAction.walkForward, HeldAction.walkBack);
    final strafe = _axis(HeldAction.stepRight, HeldAction.stepLeft);
    _intent
      ..forward = (forward - _stick.dy).clamp(-1, 1)
      ..strafe = (strafe + _stick.dx).clamp(-1, 1)
      ..run = _isHeld(HeldAction.run)
      ..creep = _isHeld(HeldAction.creep) || _down == _Down.crouching
      ..crawl = _down == _Down.crawling
      ..holdBreath = _isHeld(HeldAction.creep);
  }

  bool _isHeld(HeldAction action) => _held.containsValue(action);

  double _axis(HeldAction positive, HeldAction negative) =>
      (_isHeld(positive) ? 1 : 0) - (_isHeld(negative) ? 1 : 0);
}
