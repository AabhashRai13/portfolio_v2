import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';

import '../helpers/fake_pointer_lock.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

void main() {
  late NeonProtocolController controller;
  late FakePointerLock lock;
  late FocusNode link;

  setUp(() {
    link = FocusNode();
    controller = sessionOf([levelOf(openField)]);
    lock = FakePointerLock();
  });

  tearDown(() {
    controller.dispose();
    link.dispose();
  });

  Future<void> showInPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const TextField(),
              Focus(focusNode: link, child: const Text('A link')),
              Expanded(
                child: NeonProtocolGameView(
                  controller: controller,
                  pointerLock: lock,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder game() => find.byType(NeonProtocolGameView);

  Future<TestGesture> pressGame(WidgetTester tester) => tester.startGesture(
    tester.getCenter(game()),
    kind: PointerDeviceKind.mouse,
  );

  Future<void> clickGame(WidgetTester tester) async {
    final click = await pressGame(tester);
    await click.up();
    await tester.pump();
  }

  testWidgets('losing focus with W held pauses, and resuming stands still', (
    tester,
  ) async {
    await showInPage(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    expect(controller.intent.forward, 1);

    await tester.showKeyboard(find.byType(TextField));
    await tester.pump();
    expect(controller.screen, GameScreen.paused);
    expect(controller.intent.forward, 0);

    controller.resume();
    await tester.pump();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyW);
    expect(controller.screen, GameScreen.playing);
    expect(controller.intent.forward, 0);

    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    expect(controller.intent.forward, 1, reason: 'the game has focus again');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
  });

  testWidgets('while paused, keys belong to the page', (tester) async {
    await showInPage(tester);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyR), isTrue);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.escape), isTrue);
    expect(controller.screen, GameScreen.paused);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyR), isFalse);
  });

  testWidgets('leaving the tab pauses and gives the mouse back', (
    tester,
  ) async {
    lock.grants = true;
    await showInPage(tester);
    await clickGame(tester);
    expect(lock.isLocked, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(controller.screen, GameScreen.paused);
    expect(lock.isLocked, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(controller.screen, GameScreen.paused);
  });

  testWidgets('the click that resumes does not fire', (tester) async {
    await showInPage(tester);
    controller.pause();
    await tester.pump();
    final click = await pressGame(tester);
    await click.moveBy(const Offset(40, 0));
    expect(controller.screen, GameScreen.playing);
    expect(controller.intent.fire, isFalse);
    expect(controller.intent.turn, 0);
    await click.up();

    final shot = await pressGame(tester);
    expect(controller.intent.fire, isTrue);
    await shot.up();
  });

  testWidgets('the click that focuses the game does not fire', (tester) async {
    await showInPage(tester);
    link.requestFocus();
    await tester.pump();
    controller.resume();
    link.requestFocus();
    await tester.pump();
    expect(controller.screen, GameScreen.playing);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyR), isFalse);

    final click = await pressGame(tester);
    expect(controller.intent.fire, isFalse);
    await click.up();
    await tester.pump();
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyR), isTrue);
  });

  testWidgets('leaving the page pauses and lets go of the mouse', (
    tester,
  ) async {
    lock.grants = true;
    await showInPage(tester);
    await clickGame(tester);
    await tester.pumpWidget(const SizedBox());
    expect(controller.screen, GameScreen.paused);
    expect(lock.isLocked, isFalse);
    expect(lock.isHeard, isFalse);
    expect(lock.isDisposed, isTrue);
  });
}
