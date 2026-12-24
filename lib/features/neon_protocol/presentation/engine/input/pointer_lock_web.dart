import 'dart:async';
import 'dart:js_interop';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external _Element get documentElement;
  external JSObject? get pointerLockElement;
  external void exitPointerLock();
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

extension type _Element._(JSObject _) implements JSObject {
  external JSPromise<JSAny?>? requestPointerLock();
}

extension type _MouseEvent._(JSObject _) implements JSObject {
  external double get movementX;
  external double get movementY;
  external int get button;
  external void preventDefault();
}

PointerLock createPointerLock() => _BrowserPointerLock();

class _BrowserPointerLock implements PointerLock {
  _BrowserPointerLock() {
    _listen(_lockListeners);
    _listen(_mouseListeners);
  }

  static const int _leftButton = 0;
  static const Duration _longestWait = Duration(seconds: 5);

  final StreamController<Offset> _movement = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _presses = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _changes = StreamController.broadcast(
    sync: true,
  );
  final StreamController<void> _answers = StreamController.broadcast();

  Future<bool>? _lastRequest;

  late final Map<String, JSFunction> _lockListeners = {
    'pointerlockchange': _onChange.toJS,
    'pointerlockerror': _onError.toJS,
  };
  late final Map<String, JSFunction> _mouseListeners = {
    'mousemove': _onMouseMove.toJS,
    'mousedown': _onMouseDown.toJS,
    'mouseup': _onMouseUp.toJS,
  };

  @override
  bool get isLocked => _document.pointerLockElement != null;

  @override
  Future<bool> request() => _lastRequest = _ask();

  Future<bool> _ask() async {
    try {
      final promise = _document.documentElement.requestPointerLock();
      // Older Safari versions return nothing and only send an event.
      final answer = promise?.toDart ?? _answers.stream.first;
      await answer.timeout(_longestWait);
      return isLocked;
    } on Object {
      return false;
    }
  }

  @override
  void release() {
    if (isLocked) _document.exitPointerLock();
  }

  @override
  Stream<Offset> get movement => _movement.stream;

  @override
  Stream<bool> get presses => _presses.stream;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void dispose() {
    _stopListening(_mouseListeners);
    unawaited(_movement.close());
    unawaited(_presses.close());
    unawaited(_giveBackLastLock());
  }

  /// A lock asked for just before the game was left can still be granted.
  Future<void> _giveBackLastLock() async {
    if (_lastRequest case final request?) {
      await request;
      release();
    }
    _stopListening(_lockListeners);
    await _changes.close();
    await _answers.close();
  }

  static void _listen(Map<String, JSFunction> listeners) {
    for (final MapEntry(key: type, value: listener) in listeners.entries) {
      _document.addEventListener(type, listener);
    }
  }

  static void _stopListening(Map<String, JSFunction> listeners) {
    for (final MapEntry(key: type, value: listener) in listeners.entries) {
      _document.removeEventListener(type, listener);
    }
  }

  void _onChange(JSObject _) {
    _answers.add(null);
    _changes.add(isLocked);
  }

  void _onError(JSObject _) => _answers.add(null);

  void _onMouseMove(_MouseEvent event) {
    if (isLocked) _movement.add(Offset(event.movementX, event.movementY));
  }

  void _onMouseDown(_MouseEvent event) {
    if (!isLocked) return;
    // The press lands outside Flutter's element and would take its focus.
    event.preventDefault();
    if (event.button == _leftButton) _presses.add(true);
  }

  void _onMouseUp(_MouseEvent event) {
    if (event.button == _leftButton) _presses.add(false);
  }
}
