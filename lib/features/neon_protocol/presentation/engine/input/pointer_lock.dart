import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock_stub.dart'
    if (dart.library.js_interop) 'package:my_portfolio/features/neon_protocol/presentation/engine/input/pointer_lock_web.dart';

/// The browser's pointer lock, which hides the mouse and reports its movement
/// without end. While locked, Flutter hears of no presses and no movement, so
/// both come from here.
abstract interface class PointerLock {
  factory PointerLock() => createPointerLock();

  bool get isLocked;

  /// Whether the browser granted the lock. It only does so after a click.
  Future<bool> request();

  void release();

  /// In pixels, to the right.
  Stream<double> get horizontalMovement;

  /// The left button going down (true) and up (false).
  Stream<bool> get presses;

  /// Whether the pointer is now locked. The browser may end the lock itself.
  Stream<bool> get changes;

  void dispose();
}
