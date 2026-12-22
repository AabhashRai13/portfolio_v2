import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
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
  sprint,
  fire,
}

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
      pointerLock.horizontalMovement.listen(_onLockedMovement),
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

  static const Object _leftMouseButton = #leftMouseButton;

  static final Map<LogicalKeyboardKey, HeldAction> _heldKeys = {
    LogicalKeyboardKey.keyW: HeldAction.walkForward,
    LogicalKeyboardKey.arrowUp: HeldAction.walkForward,
    LogicalKeyboardKey.keyS: HeldAction.walkBack,
    LogicalKeyboardKey.arrowDown: HeldAction.walkBack,
    LogicalKeyboardKey.keyA: HeldAction.stepLeft,
    LogicalKeyboardKey.keyD: HeldAction.stepRight,
    LogicalKeyboardKey.arrowLeft: HeldAction.turnLeft,
    LogicalKeyboardKey.arrowRight: HeldAction.turnRight,
    LogicalKeyboardKey.shiftLeft: HeldAction.sprint,
    LogicalKeyboardKey.shiftRight: HeldAction.sprint,
  };

  final NeonProtocolController controller;
  final PointerLock pointerLock;
  final DateTime Function() _clock;

  late final Map<LogicalKeyboardKey, VoidCallback> _pressedKeys = {
    LogicalKeyboardKey.keyR: reload,
    LogicalKeyboardKey.keyE: interact,
    LogicalKeyboardKey.keyM: toggleMinimap,
    LogicalKeyboardKey.escape: controller.pause,
    LogicalKeyboardKey.digit1: () => _intent.weaponSlot = 1,
    LogicalKeyboardKey.digit2: () => _intent.weaponSlot = 2,
    LogicalKeyboardKey.digit3: () => _intent.weaponSlot = 3,
  };

  late final List<StreamSubscription<void>> _lockEvents;

  final ValueNotifier<bool> _minimapVisible = ValueNotifier(true);

  /// Every key, button and finger that is down, by what it does.
  final Map<Object, HeldAction> _held = {};
  Offset _stick = Offset.zero;
  int? _lookPointer;
  int? _mousePointer;
  bool _hasUnspentShot = false;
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
      hold(_leftMouseButton, HeldAction.fire);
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
    _look(event.delta.dx);
  }

  void onPointerUp(PointerEvent event) {
    if (event.pointer == _mousePointer) _releaseMouse();
    if (event.pointer == _lookPointer) _lookPointer = null;
  }

  /// Keeps [action] going until [control], the key, button or finger behind
  /// it, is released.
  void hold(Object control, HeldAction action) {
    if (!_isPlaying) return;
    _held[control] = action;
    if (action == HeldAction.fire) _hasUnspentShot = true;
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

  void reload() {
    if (_isPlaying) _intent.reload = true;
  }

  void interact() {
    if (_isPlaying) _intent.interact = true;
  }

  void swapWeapon() {
    final weapons = controller.world?.player.weapons;
    if (!_isPlaying || weapons == null) return;
    final owned = WeaponType.values.where(weapons.owns).toList();
    final next = owned[(owned.indexOf(weapons.current) + 1) % owned.length];
    _intent.weaponSlot = next.index + 1;
  }

  void toggleMinimap() => _minimapVisible.value = !_minimapVisible.value;

  void beforeStep(double dt) {
    final direction = _axis(HeldAction.turnRight, HeldAction.turnLeft);
    _intent.turn += direction * _keyTurnPerSecond * dt;
  }

  /// A click can start and end between two steps, so its shot is kept until
  /// one has passed.
  void afterStep() {
    if (!_hasUnspentShot) return;
    _hasUnspentShot = false;
    _applyHeld();
  }

  void releaseAll() {
    _held.clear();
    _stick = Offset.zero;
    _lookPointer = null;
    _mousePointer = null;
    _hasUnspentShot = false;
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
    if (_isPlaying) return;
    _lockTries = 0;
    releaseAll();
    pointerLock.release();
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

  void _onLockedMovement(double pixels) {
    if (_isPlaying && pixels.abs() <= _longestMovement) _look(pixels);
  }

  void _onPress(bool isDown) =>
      isDown ? hold(_leftMouseButton, HeldAction.fire) : _releaseMouse();

  /// Flutter and the browser both report the same button, and either may miss
  /// its release as the lock starts.
  void _releaseMouse() {
    if (_lookPointer == _mousePointer) _lookPointer = null;
    _mousePointer = null;
    release(_leftMouseButton);
  }

  /// The browser keeps the Esc key that ends the lock to itself.
  void _onLockChange(bool isLocked) {
    if (!isLocked) controller.pause();
  }

  void _look(double pixels) => _intent.turn +=
      pixels * _radiansPerPixel * controller.settings.sensitivity;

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
      ..sprint = _isHeld(HeldAction.sprint) || _isStickAtFullPush
      ..fire = _isHeld(HeldAction.fire) || _hasUnspentShot;
  }

  bool get _isStickAtFullPush => _stick.distance > 0.99;

  bool _isHeld(HeldAction action) => _held.containsValue(action);

  double _axis(HeldAction positive, HeldAction negative) =>
      (_isHeld(positive) ? 1 : 0) - (_isHeld(negative) ? 1 : 0);
}
