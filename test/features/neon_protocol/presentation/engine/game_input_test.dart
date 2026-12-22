import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';

import '../../helpers/fake_pointer_lock.dart';
import '../../helpers/test_input.dart';
import '../../helpers/test_levels.dart';
import '../../helpers/test_session.dart';

void main() {
  late NeonProtocolController controller;
  late FakePointerLock lock;
  late GameInput input;
  late DateTime now;

  PlayerIntent intent() => controller.intent;

  void hold(LogicalKeyboardKey key) => input.onKeyEvent(keyDown(key));

  void letGo(LogicalKeyboardKey key) => input.onKeyEvent(keyUp(key));

  setUp(() {
    controller = sessionOf([levelOf(openField)]);
    lock = FakePointerLock();
    now = sessionTime;
    input = GameInput(
      controller: controller,
      pointerLock: lock,
      clock: () => now,
    );
  });

  tearDown(() {
    input.dispose();
    controller.dispose();
  });

  group('keyboard', () {
    testWidgets('keys only reach the game while it is playing', (tester) async {
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
        KeyEventResult.ignored,
      );
      controller.startNewGame();
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
        KeyEventResult.handled,
      );
      expect(intent().forward, 1);
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.tab)),
        KeyEventResult.ignored,
      );
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.space)),
        KeyEventResult.ignored,
      );
      controller.pause();
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
        KeyEventResult.ignored,
      );
      expect(intent().forward, 0);
    });

    testWidgets('letters and arrows walk, Shift sprints', (tester) async {
      controller.startNewGame();
      for (final (key, forward, strafe) in [
        (LogicalKeyboardKey.keyW, 1, 0),
        (LogicalKeyboardKey.arrowUp, 1, 0),
        (LogicalKeyboardKey.keyS, -1, 0),
        (LogicalKeyboardKey.arrowDown, -1, 0),
        (LogicalKeyboardKey.keyA, 0, -1),
        (LogicalKeyboardKey.keyD, 0, 1),
      ]) {
        hold(key);
        expect((intent().forward, intent().strafe), (forward, strafe));
        letGo(key);
        expect((intent().forward, intent().strafe), (0, 0));
      }
      hold(LogicalKeyboardKey.shiftLeft);
      expect(intent().sprint, isTrue);
    });

    testWidgets('two keys for one action are let go one by one', (
      tester,
    ) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyW);
      hold(LogicalKeyboardKey.arrowUp);
      letGo(LogicalKeyboardKey.arrowUp);
      expect(intent().forward, 1);
      letGo(LogicalKeyboardKey.keyW);
      expect(intent().forward, 0);

      hold(LogicalKeyboardKey.shiftLeft);
      hold(LogicalKeyboardKey.shiftRight);
      letGo(LogicalKeyboardKey.shiftLeft);
      expect(intent().sprint, isTrue);
      letGo(LogicalKeyboardKey.shiftRight);
      expect(intent().sprint, isFalse);
    });

    testWidgets('held side arrows turn at 2.4 radians per second', (
      tester,
    ) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.arrowRight);
      input.beforeStep(0.5);
      expect(intent().turn, closeTo(1.2, 1e-9));
      hold(LogicalKeyboardKey.arrowLeft);
      input.beforeStep(0.5);
      expect(intent().turn, closeTo(1.2, 1e-9));
      letGo(LogicalKeyboardKey.arrowRight);
      input.beforeStep(0.25);
      expect(intent().turn, closeTo(0.6, 1e-9));
    });

    testWidgets('reload, use and weapon keys act once per press', (
      tester,
    ) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyR);
      hold(LogicalKeyboardKey.keyE);
      hold(LogicalKeyboardKey.digit3);
      expect(intent().reload, isTrue);
      expect(intent().interact, isTrue);
      expect(intent().weaponSlot, 3);

      controller.tick(frame);
      for (final key in [
        LogicalKeyboardKey.keyR,
        LogicalKeyboardKey.keyE,
        LogicalKeyboardKey.digit3,
      ]) {
        expect(input.onKeyEvent(keyRepeat(key)), KeyEventResult.handled);
      }
      expect(intent().reload, isFalse);
      expect(intent().interact, isFalse);
      expect(intent().weaponSlot, isNull);
    });

    testWidgets('M hides and shows the map, Esc pauses', (tester) async {
      controller.startNewGame();
      expect(input.minimapVisible.value, isTrue);
      hold(LogicalKeyboardKey.keyM);
      expect(input.minimapVisible.value, isFalse);
      input.toggleMinimap();
      expect(input.minimapVisible.value, isTrue);

      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.escape)),
        KeyEventResult.handled,
      );
      expect(controller.screen, GameScreen.paused);
    });

    for (final modifier in [
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.altLeft,
    ]) {
      testWidgets('${modifier.keyLabel} keeps its shortcuts', (tester) async {
        controller.startNewGame();
        await tester.sendKeyDownEvent(modifier);
        expect(
          input.onKeyEvent(keyDown(LogicalKeyboardKey.keyR)),
          KeyEventResult.ignored,
        );
        expect(intent().reload, isFalse);
        await tester.sendKeyUpEvent(modifier);
      });
    }

    testWidgets('a key let go during a shortcut stops walking', (tester) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyW);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      letGo(LogicalKeyboardKey.keyW);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(intent().forward, 0);
    });

    testWidgets('Cmd stops walking, as macOS hides later key releases', (
      tester,
    ) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyW);
      input.onKeyEvent(
        const KeyDownEvent(
          physicalKey: PhysicalKeyboardKey.metaLeft,
          logicalKey: LogicalKeyboardKey.metaLeft,
          timeStamp: Duration.zero,
        ),
      );
      expect(intent().forward, 0);
    });
  });

  group('mouse', () {
    testWidgets('dragging still looks around when pointer lock is refused', (
      tester,
    ) async {
      controller.startNewGame();
      input.onPointerDown(press());
      await tester.pump();
      expect(lock.requests, 1);
      expect(intent().fire, isTrue);

      input
        ..onPointerMove(drag(100))
        ..onPointerMove(drag(20));
      expect(intent().turn, closeTo(0.3, 1e-9));
      input.onPointerUp(lift());
      controller.tick(frame);
      input.afterStep();
      expect(intent().fire, isFalse);
      input.onPointerMove(drag(100));
      expect(intent().turn, 0);

      input.onPointerDown(press(pointer: 2));
      expect(intent().fire, isTrue);
    });

    testWidgets('a refused lock is asked for once more, 2 seconds later', (
      tester,
    ) async {
      var pointer = 0;
      Future<int> requestsAfterClick({required int milliseconds}) async {
        now = now.add(Duration(milliseconds: milliseconds));
        pointer++;
        input
          ..onPointerDown(press(pointer: pointer))
          ..onPointerUp(lift(pointer: pointer));
        await tester.pump();
        return lock.requests;
      }

      controller.startNewGame();
      expect(await requestsAfterClick(milliseconds: 0), 1);
      expect(await requestsAfterClick(milliseconds: 1999), 1);
      expect(await requestsAfterClick(milliseconds: 1), 2);
      expect(await requestsAfterClick(milliseconds: 60000), 2);

      controller
        ..pause()
        ..resume();
      expect(await requestsAfterClick(milliseconds: 0), 3);
      expect(await requestsAfterClick(milliseconds: 2000), 4);
      expect(await requestsAfterClick(milliseconds: 60000), 4);
    });

    testWidgets('the click that takes the lock ends without Flutter hearing', (
      tester,
    ) async {
      controller.startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      expect(lock.isLocked, isTrue);
      input.afterStep();
      expect(intent().fire, isTrue, reason: 'the button is still down');

      lock.releaseMouse();
      expect(intent().fire, isFalse);
      controller.pause();
      expect(lock.isLocked, isFalse);
      controller.resume();
      input.onPointerMove(drag(100));
      expect(intent().turn, 0);
    });

    testWidgets('a click can end before its lock is reported', (tester) async {
      controller.startNewGame();
      lock.answer = Completer();
      input.onPointerDown(press());
      lock.releaseMouse();
      lock.answer!.complete(true);
      await tester.pump();
      expect(lock.isLocked, isTrue);
      input.afterStep();
      expect(intent().fire, isFalse);

      lock.pressMouse();
      expect(intent().fire, isTrue);
    });

    testWidgets('letting go of the mouse leaves a looking finger alone', (
      tester,
    ) async {
      const touch = PointerDeviceKind.touch;
      controller.startNewGame();
      input
        ..onPointerDown(press(kind: touch))
        ..onPointerDown(press(pointer: 2));
      lock.releaseMouse();
      input.onPointerMove(drag(100, kind: touch));
      expect(intent().turn, closeTo(0.25, 1e-9));
    });

    testWidgets('a mouse let go no longer looks', (tester) async {
      controller.startNewGame();
      input.onPointerDown(press());
      lock.releaseMouse();
      input.onPointerMove(drag(100));
      expect(intent().turn, 0);
    });

    testWidgets('a locked mouse looks and fires', (tester) async {
      controller
        ..updateSettings(const GameSettings(sensitivity: 2))
        ..startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      expect(lock.isLocked, isTrue);

      input
        ..onPointerMove(drag(50))
        ..afterStep();
      expect(intent().turn, 0, reason: 'Flutter has no useful delta now');
      lock.releaseMouse();
      expect(intent().fire, isFalse);

      lock.moveMouse(-40);
      expect(intent().turn, closeTo(-0.2, 1e-9));
      lock.pressMouse();
      expect(intent().fire, isTrue);
      lock.releaseMouse();
      input.afterStep();
      expect(intent().fire, isFalse);
    });

    testWidgets('a jump as the lock starts is dropped', (tester) async {
      controller.startNewGame();
      lock
        ..moveMouse(301)
        ..moveMouse(-900);
      expect(intent().turn, 0);
      lock.moveMouse(300);
      expect(intent().turn, closeTo(0.75, 1e-9));
    });

    testWidgets('losing the lock pauses', (tester) async {
      controller.startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      expect(controller.screen, GameScreen.playing);
      lock.release();
      expect(controller.screen, GameScreen.paused);
      expect(intent().fire, isFalse);
    });

    testWidgets('pausing gives the mouse back', (tester) async {
      controller.startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      controller.pause();
      expect(lock.isLocked, isFalse);
      lock
        ..moveMouse(50)
        ..pressMouse();
      expect(intent().turn, 0);
      expect(intent().fire, isFalse);
    });

    testWidgets('a lock granted after a pause is given back', (tester) async {
      controller.startNewGame();
      lock.answer = Completer();
      input.onPointerDown(press());
      controller.pause();
      lock.answer!.complete(true);
      await tester.pump();
      expect(lock.isLocked, isFalse);
    });

    testWidgets('only the left button fires', (tester) async {
      controller.startNewGame();
      input.onPointerDown(press(buttons: kSecondaryButton));
      expect(intent().fire, isFalse);
      expect(lock.requests, 0);
    });

    testWidgets('a click shorter than a frame still fires', (tester) async {
      controller.startNewGame();
      final clip = controller.hud.value!.clip;
      input
        ..onPointerDown(press())
        ..onPointerUp(lift())
        ..beforeStep(frame);
      controller.tick(frame);
      input.afterStep();
      expect(controller.hud.value!.clip, clip - 1);
      expect(intent().fire, isFalse);
    });
  });

  group('touch', () {
    const touch = PointerDeviceKind.touch;

    testWidgets('a finger on the view looks without firing or locking', (
      tester,
    ) async {
      controller.startNewGame();
      input
        ..onPointerDown(press(kind: touch))
        ..onPointerMove(drag(100, kind: touch));
      expect(intent().turn, closeTo(0.25, 1e-9));
      expect(intent().fire, isFalse);
      expect(lock.requests, 0);
    });

    testWidgets('a second finger does not look twice as fast', (tester) async {
      controller.startNewGame();
      input
        ..onPointerDown(press(kind: touch))
        ..onPointerDown(press(pointer: 2, kind: touch))
        ..onPointerMove(drag(100, kind: touch))
        ..onPointerMove(drag(100, pointer: 2, kind: touch));
      expect(intent().turn, closeTo(0.25, 1e-9));
    });

    testWidgets('the stick walks at its own pace and sprints at full push', (
      tester,
    ) async {
      controller.startNewGame();
      input.moveStick(const Offset(0.3, -0.5));
      expect(intent().forward, 0.5);
      expect(intent().strafe, 0.3);
      expect(intent().sprint, isFalse);
      input.moveStick(const Offset(0, -1));
      expect(intent().sprint, isTrue);
      input.moveStick(Offset.zero);
      expect((intent().forward, intent().sprint), (0, false));
    });

    testWidgets('swapping goes round the weapons in hand', (tester) async {
      controller.startNewGame();
      final weapons = controller.world!.player.weapons;
      void swap() {
        input.swapWeapon();
        controller.tick(frame);
      }

      swap();
      expect(weapons.current, WeaponType.pulseBlaster);
      weapons.collect(WeaponType.railLance);
      swap();
      expect(weapons.current, WeaponType.railLance);
      swap();
      expect(weapons.current, WeaponType.pulseBlaster);
    });
  });

  testWidgets('releasing everything stands still', (tester) async {
    controller.startNewGame();
    hold(LogicalKeyboardKey.keyW);
    input
      ..moveStick(const Offset(1, 0))
      ..onPointerDown(press())
      ..releaseAll()
      ..onPointerMove(drag(100))
      ..beforeStep(frame);
    expect((intent().forward, intent().strafe), (0, 0));
    expect((intent().fire, intent().turn), (false, 0));
  });

  testWidgets('disposing leaves nothing listening and unlocks', (tester) async {
    final other = FakePointerLock(grants: true);
    final brief = GameInput(controller: controller, pointerLock: other);
    controller.startNewGame();
    brief.onPointerDown(press());
    await tester.pump();
    expect(other.isHeard, isTrue);

    brief.dispose();
    expect(other.isHeard, isFalse);
    expect(other.isLocked, isFalse);
    expect(other.isDisposed, isTrue);
    controller
      ..pause()
      ..resume();
    expect(other.requests, 1);
  });

  testWidgets('a lock granted after disposal is given back', (tester) async {
    final other = FakePointerLock()..answer = Completer();
    controller.startNewGame();
    GameInput(controller: controller, pointerLock: other)
      ..onPointerDown(press())
      ..dispose();
    other.answer!.complete(true);
    await tester.pump();
    expect(other.isLocked, isFalse);
  });
}
