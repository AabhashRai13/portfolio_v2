import 'dart:async';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';

/// A browser that grants or refuses the lock as told, or answers later when
/// given an [answer].
class FakePointerLock implements PointerLock {
  FakePointerLock({this.grants = false});

  bool grants;
  Completer<bool>? answer;
  int requests = 0;
  bool isDisposed = false;

  final StreamController<double> _movement = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _presses = StreamController.broadcast(
    sync: true,
  );
  final StreamController<bool> _changes = StreamController.broadcast(
    sync: true,
  );

  bool get isHeard =>
      _movement.hasListener || _presses.hasListener || _changes.hasListener;

  void moveMouse(double pixels) => _movement.add(pixels);

  void pressMouse() => _presses.add(true);

  void releaseMouse() => _presses.add(false);

  @override
  bool isLocked = false;

  @override
  Future<bool> request() async {
    requests++;
    final isGranted = await (answer?.future ?? Future.value(grants));
    if (isGranted) _set(isLocked: true);
    return isGranted;
  }

  @override
  void release() {
    if (isLocked) _set(isLocked: false);
  }

  void _set({required bool isLocked}) {
    this.isLocked = isLocked;
    _changes.add(isLocked);
  }

  @override
  Stream<double> get horizontalMovement => _movement.stream;

  @override
  Stream<bool> get presses => _presses.stream;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void dispose() => isDisposed = true;
}
