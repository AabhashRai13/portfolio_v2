import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock.dart';

PointerLock createPointerLock() => const _NoPointerLock();

/// Only browsers lock the pointer.
class _NoPointerLock implements PointerLock {
  const _NoPointerLock();

  @override
  bool get isLocked => false;

  @override
  Future<bool> request() async => false;

  @override
  void release() {}

  @override
  Stream<Offset> get movement => const Stream.empty();

  @override
  Stream<bool> get presses => const Stream.empty();

  @override
  Stream<bool> get changes => const Stream.empty();

  @override
  void dispose() {}
}
