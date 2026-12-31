import 'package:flutter/services.dart';

/// The visitor holds a key that asks the browser for a new tab or window.
bool asksForNewTab() {
  final keys = HardwareKeyboard.instance;
  return keys.isMetaPressed || keys.isControlPressed || keys.isShiftPressed;
}
