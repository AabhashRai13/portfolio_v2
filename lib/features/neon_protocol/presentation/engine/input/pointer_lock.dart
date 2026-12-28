import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock_stub.dart'
    if (dart.library.js_interop) 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock_web.dart';

/// The browser's pointer lock, which hides the mouse and reports its movement
/// without end. While locked, Flutter misses presses, gets no useful movement
/// and may miss a release, so all three come from here.
abstract interface class PointerLock {
  factory PointerLock() => createPointerLock();

  bool get isLocked;

  /// Whether the browser granted the lock. It only does so after a click.
  Future<bool> request();

  void release();

  /// In pixels, to the right and down.
  Stream<Offset> get movement;

  /// The left button going down (true) while locked, and up (false) at any
  /// time, as a click can end before its lock is reported.
  Stream<bool> get presses;

  /// Whether the pointer is now locked. The browser may end the lock itself.
  Stream<bool> get changes;

  void dispose();
}
