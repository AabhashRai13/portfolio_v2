import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

final Map<LogicalKeyboardKey, PhysicalKeyboardKey> _physicalKeys = {
  LogicalKeyboardKey.keyW: PhysicalKeyboardKey.keyW,
  LogicalKeyboardKey.keyA: PhysicalKeyboardKey.keyA,
  LogicalKeyboardKey.keyS: PhysicalKeyboardKey.keyS,
  LogicalKeyboardKey.keyD: PhysicalKeyboardKey.keyD,
  LogicalKeyboardKey.keyE: PhysicalKeyboardKey.keyE,
  LogicalKeyboardKey.keyM: PhysicalKeyboardKey.keyM,
  LogicalKeyboardKey.keyC: PhysicalKeyboardKey.keyC,
  LogicalKeyboardKey.keyQ: PhysicalKeyboardKey.keyQ,
  LogicalKeyboardKey.keyX: PhysicalKeyboardKey.keyX,
  LogicalKeyboardKey.keyZ: PhysicalKeyboardKey.keyZ,
  LogicalKeyboardKey.keyR: PhysicalKeyboardKey.keyR,
  LogicalKeyboardKey.keyG: PhysicalKeyboardKey.keyG,
  LogicalKeyboardKey.keyF: PhysicalKeyboardKey.keyF,
  LogicalKeyboardKey.digit1: PhysicalKeyboardKey.digit1,
  LogicalKeyboardKey.arrowUp: PhysicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown: PhysicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowLeft: PhysicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight: PhysicalKeyboardKey.arrowRight,
  LogicalKeyboardKey.shiftLeft: PhysicalKeyboardKey.shiftLeft,
  LogicalKeyboardKey.shiftRight: PhysicalKeyboardKey.shiftRight,
  LogicalKeyboardKey.escape: PhysicalKeyboardKey.escape,
  LogicalKeyboardKey.tab: PhysicalKeyboardKey.tab,
  LogicalKeyboardKey.space: PhysicalKeyboardKey.space,
};

KeyEvent keyDown(LogicalKeyboardKey key) => KeyDownEvent(
  physicalKey: _physicalKeys[key]!,
  logicalKey: key,
  timeStamp: Duration.zero,
);

KeyEvent keyRepeat(LogicalKeyboardKey key) => KeyRepeatEvent(
  physicalKey: _physicalKeys[key]!,
  logicalKey: key,
  timeStamp: Duration.zero,
);

KeyEvent keyUp(LogicalKeyboardKey key) => KeyUpEvent(
  physicalKey: _physicalKeys[key]!,
  logicalKey: key,
  timeStamp: Duration.zero,
);

PointerDownEvent press({
  int pointer = 1,
  PointerDeviceKind kind = PointerDeviceKind.mouse,
  int buttons = kPrimaryButton,
}) => PointerDownEvent(pointer: pointer, kind: kind, buttons: buttons);

PointerMoveEvent drag(
  double across, {
  double down = 0,
  int pointer = 1,
  PointerDeviceKind kind = PointerDeviceKind.mouse,
}) => PointerMoveEvent(
  pointer: pointer,
  kind: kind,
  delta: Offset(across, down),
);

PointerUpEvent lift({int pointer = 1}) => PointerUpEvent(pointer: pointer);
