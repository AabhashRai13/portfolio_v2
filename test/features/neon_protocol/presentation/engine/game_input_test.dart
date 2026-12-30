import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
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
    now = DateTime.utc(2026, 12, 23);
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
        input.onKeyEvent(keyDown(LogicalKeyboardKey.digit1)),
        KeyEventResult.ignored,
      );
      controller.pause();
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.keyW)),
        KeyEventResult.ignored,
      );
      expect(intent().forward, 0);
    });

    testWidgets('letters and arrows walk, Shift runs, Space creeps', (
      tester,
    ) async {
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
      expect(intent().run, isTrue);
      hold(LogicalKeyboardKey.space);
      expect((intent().creep, intent().holdBreath), (true, true));
      letGo(LogicalKeyboardKey.space);
      expect((intent().creep, intent().holdBreath), (false, false));
    });

    testWidgets('C and X keep him down until they are pressed again', (
      tester,
    ) async {
      controller.startNewGame();
      void press(LogicalKeyboardKey key) {
        hold(key);
        letGo(key);
      }

      (bool, bool) stance() => (intent().creep, intent().crawl);

      press(LogicalKeyboardKey.keyC);
      expect(stance(), (true, false));
      expect(intent().holdBreath, isFalse);
      press(LogicalKeyboardKey.keyX);
      expect(stance(), (false, true));
      press(LogicalKeyboardKey.keyX);
      expect(stance(), (false, false));

      press(LogicalKeyboardKey.keyC);
      press(LogicalKeyboardKey.shiftLeft);
      expect(stance(), (false, false), reason: 'nobody runs bent double');
    });

    for (final (key, stance) in [
      (LogicalKeyboardKey.keyC, (creep: true, crawl: false)),
      (LogicalKeyboardKey.keyX, (creep: false, crawl: true)),
    ]) {
      testWidgets('${key.keyLabel} keeps him down through a pause, while held '
          'keys are let go', (tester) async {
        controller.startNewGame();
        hold(key);
        hold(LogicalKeyboardKey.keyW);
        controller
          ..pause()
          ..resume();
        expect((creep: intent().creep, crawl: intent().crawl), stance);
        expect(intent().forward, 0);
      });
    }

    testWidgets('he starts every attempt on his feet', (tester) async {
      void expectToStandAfter(VoidCallback startAgain) {
        hold(LogicalKeyboardKey.keyC);
        expect(intent().creep, isTrue);
        startAgain();
        hold(LogicalKeyboardKey.keyW);
        expect((intent().forward, intent().creep), (1, false));
        letGo(LogicalKeyboardKey.keyW);
      }

      controller.startNewGame();
      expectToStandAfter(() {
        controller
          ..pause()
          ..restartLevel();
      });
      expectToStandAfter(() {
        loseLevel(controller);
        controller.retry();
      });
      expectToStandAfter(() {
        controller
          ..pause()
          ..quitToMenu()
          ..startNewGame();
      });
    });

    testWidgets('Q leans once for each press', (tester) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyQ);
      expect(intent().lean, isTrue);
      controller.tick(1 / 60);
      expect(intent().lean, isFalse);
    });

    testWidgets('R spills marbles, G throws a duster and F shoves, once for '
        'each press', (tester) async {
      controller.startNewGame();
      (bool, bool, bool) asked() =>
          (intent().spillMarbles, intent().throwDuster, intent().shove);
      hold(LogicalKeyboardKey.keyR);
      expect(asked(), (true, false, false));
      hold(LogicalKeyboardKey.keyG);
      hold(LogicalKeyboardKey.keyF);
      expect(asked(), (true, true, true));
      controller.tick(1 / 60);
      expect(asked(), (false, false, false));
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
      expect(intent().run, isTrue);
      letGo(LogicalKeyboardKey.shiftRight);
      expect(intent().run, isFalse);
    });

    testWidgets('held side arrows turn at 2.4 radians per second', (
      tester,
    ) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.arrowRight);
      input.beforeStep(0.05);
      expect(intent().turn, closeTo(0.12, 1e-9));
      hold(LogicalKeyboardKey.arrowLeft);
      input.beforeStep(0.05);
      expect(intent().turn, closeTo(0.12, 1e-9));
      letGo(LogicalKeyboardKey.arrowRight);
      input.beforeStep(0.025);
      expect(intent().turn, closeTo(0.06, 1e-9));
    });

    testWidgets('a stall turns no further than the longest frame', (
      tester,
    ) async {
      double turnedIn(double seconds) {
        intent().clearOneShots();
        input.beforeStep(seconds);
        return intent().turn;
      }

      controller.startNewGame();
      hold(LogicalKeyboardKey.arrowRight);
      expect(turnedIn(1), turnedIn(NeonProtocolController.longestFrame));
    });

    testWidgets('the use key acts once per press', (tester) async {
      controller.startNewGame();
      hold(LogicalKeyboardKey.keyE);
      expect(intent().interact, isTrue);
      controller.tick(frame);
      expect(
        input.onKeyEvent(keyRepeat(LogicalKeyboardKey.keyE)),
        KeyEventResult.handled,
      );
      expect(intent().interact, isFalse);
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
          input.onKeyEvent(keyDown(LogicalKeyboardKey.keyE)),
          KeyEventResult.ignored,
        );
        expect(intent().interact, isFalse);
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
      expect(intent().aim, isTrue);

      input
        ..onPointerMove(drag(100))
        ..onPointerMove(drag(20));
      expect(intent().turn, closeTo(0.3, 1e-9));
      expect(intent().lift, 0);
      input.onPointerMove(drag(0, down: 40));
      expect(intent().lift, closeTo(-0.1, 1e-9));
      input.onPointerUp(lift());
      expect((intent().aim, intent().throwBall), (false, true));
      controller.tick(frame);
      expect(intent().throwBall, isFalse);
      input.onPointerMove(drag(100));
      expect(intent().turn, 0);

      input.onPointerDown(press(pointer: 2));
      expect(intent().aim, isTrue);
    });

    testWidgets('a pause while he takes aim throws nothing', (tester) async {
      controller.startNewGame();
      input.onPointerDown(press());
      controller.pause();
      expect(intent().aim, isFalse);
      controller.resume();
      input.onPointerUp(lift());
      expect(intent().throwBall, isFalse);
    });

    testWidgets('Z puts the ball away again, and letting go then throws '
        'nothing', (tester) async {
      controller.startNewGame();
      input.onPointerDown(press());
      expect(intent().aim, isTrue);
      expect(
        input.onKeyEvent(keyDown(LogicalKeyboardKey.keyZ)),
        KeyEventResult.handled,
      );
      expect(intent().aim, isFalse);
      input.onPointerUp(lift());
      expect(intent().throwBall, isFalse);

      input
        ..onPointerDown(press(pointer: 2))
        ..onPointerUp(lift(pointer: 2));
      expect(intent().throwBall, isTrue, reason: 'the next press is a new one');
    });

    testWidgets('a press that is taken away throws nothing', (tester) async {
      controller.startNewGame();
      input
        ..onPointerDown(press())
        ..onPointerCancel(const PointerCancelEvent(pointer: 1));
      expect((intent().aim, intent().throwBall), (false, false));
      input.onPointerMove(drag(100));
      expect(intent().turn, 0);
      input.onPointerDown(press(pointer: 2));
      expect(intent().aim, isTrue);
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

    testWidgets('the click that takes the lock throws only once', (
      tester,
    ) async {
      controller.startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      expect(lock.isLocked, isTrue);
      controller.tick(frame);
      lock
        ..pressMouse()
        ..releaseMouse();
      expect(intent().throwBall, isTrue);
      controller.tick(frame);
      input.onPointerUp(lift());
      expect(intent().throwBall, isFalse, reason: 'it is the same press');

      lock
        ..pressMouse()
        ..releaseMouse();
      expect(intent().throwBall, isTrue);
    });

    testWidgets('a click can end before its lock is reported', (tester) async {
      controller.startNewGame();
      lock.answer = Completer();
      input.onPointerDown(press());
      lock.releaseMouse();
      lock.answer!.complete(true);
      await tester.pump();
      expect(lock.isLocked, isTrue);
      controller.tick(frame);

      lock.pressMouse();
      expect(intent().aim, isTrue);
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

    testWidgets('a locked mouse looks and throws', (tester) async {
      controller
        ..updateSettings(const GameSettings(sensitivity: 2))
        ..startNewGame();
      lock.grants = true;
      input.onPointerDown(press());
      await tester.pump();
      expect(lock.isLocked, isTrue);
      controller.tick(frame);

      input.onPointerMove(drag(50));
      expect(intent().turn, 0, reason: 'Flutter has no useful delta now');
      lock.releaseMouse();
      expect(intent().throwBall, isTrue);
      controller.tick(frame);

      lock.moveMouse(-40);
      expect(intent().turn, closeTo(-0.2, 1e-9));
      lock.moveMouse(0, -40);
      expect(intent().lift, closeTo(0.2, 1e-9));
      lock.pressMouse();
      expect(intent().aim, isTrue);
    });

    testWidgets('a jump as the lock starts is dropped', (tester) async {
      controller.startNewGame();
      lock
        ..moveMouse(301)
        ..moveMouse(-900)
        ..moveMouse(0, 900);
      expect((intent().turn, intent().lift), (0, 0));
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
      expect(intent().throwBall, isFalse);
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
      expect(intent().throwBall, isFalse);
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

    testWidgets('only the left button throws', (tester) async {
      controller.startNewGame();
      input.onPointerDown(press(buttons: kSecondaryButton));
      expect(intent().throwBall, isFalse);
      expect(lock.requests, 0);
    });

    testWidgets('a click shorter than a frame still throws', (tester) async {
      controller.startNewGame();
      controller.world!.player.balls = 1;
      input
        ..onPointerDown(press())
        ..onPointerUp(lift())
        ..beforeStep(frame);
      controller.tick(frame);
      expect(controller.world!.balls, hasLength(1));
      expect(intent().throwBall, isFalse);
    });
  });

  group('touch', () {
    const touch = PointerDeviceKind.touch;

    testWidgets('a finger on the view looks without throwing or locking', (
      tester,
    ) async {
      controller.startNewGame();
      input
        ..onPointerDown(press(kind: touch))
        ..onPointerMove(drag(100, kind: touch));
      expect(intent().turn, closeTo(0.25, 1e-9));
      expect(intent().throwBall, isFalse);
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

    testWidgets('the stick walks as fast as it is pushed, and never runs', (
      tester,
    ) async {
      controller.startNewGame();
      input.moveStick(const Offset(0.3, -0.5));
      expect((intent().forward, intent().strafe), (0.5, 0.3));
      input.moveStick(const Offset(0, -1));
      expect((intent().forward, intent().run), (1, false));
      input.moveStick(Offset.zero);
      expect(intent().forward, 0);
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
    expect((intent().throwBall, intent().turn), (false, 0));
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
