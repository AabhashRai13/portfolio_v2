import 'dart:async';
import 'dart:js_interop';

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
  external int get button;
  external void preventDefault();
}

PointerLock createPointerLock() => _BrowserPointerLock();

class _BrowserPointerLock implements PointerLock {
  _BrowserPointerLock() {
    for (final MapEntry(key: type, value: listener) in _listeners.entries) {
      _document.addEventListener(type, listener);
    }
  }

  static const int _leftButton = 0;

  final StreamController<double> _movement = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _presses = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _changes = StreamController.broadcast(
    sync: true,
  );
  final StreamController<void> _answers = StreamController.broadcast();

  late final Map<String, JSFunction> _listeners = {
    'pointerlockchange': _onChange.toJS,
    'pointerlockerror': _onError.toJS,
    'mousemove': _onMouseMove.toJS,
    'mousedown': _onMouseDown.toJS,
    'mouseup': _onMouseUp.toJS,
  };

  @override
  bool get isLocked => _document.pointerLockElement != null;

  @override
  Future<bool> request() async {
    try {
      final promise = _document.documentElement.requestPointerLock();
      // Older Safari versions return nothing and only send an event.
      await (promise?.toDart ?? _answers.stream.first);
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
  Stream<double> get horizontalMovement => _movement.stream;

  @override
  Stream<bool> get presses => _presses.stream;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void dispose() {
    for (final MapEntry(key: type, value: listener) in _listeners.entries) {
      _document.removeEventListener(type, listener);
    }
    unawaited(_movement.close());
    unawaited(_presses.close());
    unawaited(_changes.close());
    unawaited(_answers.close());
  }

  void _onChange(JSObject _) {
    _answers.add(null);
    _changes.add(isLocked);
  }

  void _onError(JSObject _) => _answers.add(null);

  void _onMouseMove(_MouseEvent event) {
    if (isLocked) _movement.add(event.movementX);
  }

  void _onMouseDown(_MouseEvent event) {
    if (!isLocked) return;
    // The press lands outside Flutter's element and would take its focus.
    event.preventDefault();
    if (event.button == _leftButton) _presses.add(true);
  }

  void _onMouseUp(_MouseEvent event) {
    if (isLocked && event.button == _leftButton) _presses.add(false);
  }
}
