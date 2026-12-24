import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_title.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/game_hud.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/key_cap.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/fake_pointer_lock.dart';
import '../helpers/game_font.dart';
import '../helpers/loaded_game.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

const _resultGuard = Duration(milliseconds: 600);
const _sizes = [Size(375, 400), Size(768, 432), Size(1080, 608)];
final _onDesktop = TargetPlatformVariant.only(TargetPlatform.macOS);
const _onPhoneAndDesktop = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.macOS,
});

final LevelDefinition _doorAhead = levelOf(['######', '#PDkX#', '######']);

void main() {
  late Map<String, String> storage;
  late NeonProtocolController controller;
  late FakePointerLock lock;

  Future<void> show(
    WidgetTester tester, {
    List<LevelDefinition>? levels,
    Size size = const Size(1080, 608),
    bool systemReducesMotion = false,
    Widget Function(Widget game)? around,
  }) async {
    setViewSize(tester, size);
    controller = sessionOf(
      levels ?? [quickLevel, quickLevel],
      storage: storage,
      systemReducesMotion: systemReducesMotion,
    );
    addTearDown(controller.dispose);
    lock = FakePointerLock();
    final game = NeonProtocolGameView(
      controller: controller,
      pointerLock: lock,
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: around?.call(game) ?? game)),
    );
    await letGameLoad(tester);
    await tester.pump();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.text(label), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    await tester.pump();
  }

  /// The label of the control that the keyboard would now work.
  String? focusedLabel() {
    String? label;
    void visit(Element element) {
      if (label != null) return;
      if (element.widget case final Text text) label = text.data;
      element.visitChildren(visit);
    }

    primaryFocus?.context?.visitChildElements(visit);
    return label;
  }

  setUpAll(loadGameFont);
  setUp(() => storage = {});

  testWidgets('Play leads to the HUD', (tester) async {
    await show(tester);
    expect(find.byType(GameHud), findsNothing);
    expect(find.text(gameTitle), findsOneWidget);

    await choose(tester, 'Play');
    expect(controller.screen, GameScreen.playing);
    expect(find.byType(OverlayFrame), findsNothing);
    expect(find.text('Find the keys'), findsOneWidget);
    expect(find.bySemanticsLabel('Key: not yet'), findsOneWidget);
    expect(find.bySemanticsLabel('0 balls'), findsOneWidget);
  });

  group('the story', () {
    final told = levelOf(
      quickLevel.rows,
      briefing: 'Can you hear me?',
      debriefing: 'You are out.',
    );

    testWidgets('opens each level with its briefing', (tester) async {
      await show(tester, levels: [told]);
      await choose(tester, 'Play');
      expect(find.text('Test level'), findsOneWidget);
      expect(find.text('Can you hear me?'), findsOneWidget);
      expect(find.byType(GameHud), findsNothing);
      expect(focusedLabel(), 'Begin');
      await press(tester, LogicalKeyboardKey.enter);
      expect(controller.screen, GameScreen.playing);
    });

    testWidgets('goes on over the radio and ends with the level', (
      tester,
    ) async {
      await show(tester, levels: [told]);
      controller
        ..startNewGame()
        ..beginLevel();
      await tester.pump();
      expect(find.text('You have them.'), findsNothing);
      controller.world!.player.angle = 0;
      controller.intent.forward = 1;
      while (controller.world!.message == null) {
        controller.tick(frame);
      }
      await tester.pump();
      expect(find.text('Mrs Kaur'), findsOneWidget);
      expect(find.text('You have them.'), findsOneWidget);

      winLevel(controller);
      await tester.pump();
      expect(find.text('You are out.'), findsOneWidget);
    });
  });

  testWidgets('settings opened from pause lead back to the game', (
    tester,
  ) async {
    await show(tester);
    await choose(tester, 'Play');
    controller.pause();
    await tester.pump();
    expect(find.byType(GameHud), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);

    await choose(tester, 'Settings');
    expect(find.text('Paused'), findsNothing);
    expect(find.text('Volume'), findsOneWidget);
    await choose(tester, 'Back');
    expect(find.text('Paused'), findsOneWidget);
    await choose(tester, 'Resume');
    expect(controller.screen, GameScreen.playing);
    expect(find.byType(OverlayFrame), findsNothing);
  });

  group('settings', () {
    Finder slider(int index) => find.byType(Slider).at(index);

    testWidgets('dragging the volume saves it at once', (tester) async {
      await show(tester);
      await choose(tester, 'Settings');
      expect(find.text('70%'), findsOneWidget);
      await tester.drag(slider(1), const Offset(-500, 0));
      await tester.pump();
      expect(controller.settings.volume, 0);
      expect(find.text('0%'), findsOneWidget);
      expect(sessionOf([quickLevel], storage: storage).settings.volume, 0);
    });

    testWidgets('a graphics quality can be chosen', (tester) async {
      await show(tester);
      await choose(tester, 'Settings');
      await choose(tester, 'Medium');
      expect(controller.settings.quality, GraphicsQuality.medium);
      expect(
        tester.getSemantics(find.text('Medium')),
        isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
    });

    testWidgets('reduced motion shows the system value until it is set', (
      tester,
    ) async {
      await show(tester, systemReducesMotion: true);
      await choose(tester, 'Settings');
      final reducedMotion = find.text('Reduced motion');
      expect(tester.getSemantics(reducedMotion), isSemantics(isToggled: true));
      expect(controller.settings.reducedMotion, isNull);
      await choose(tester, 'Reduced motion');
      expect(tester.getSemantics(reducedMotion), isSemantics(isToggled: false));
      expect(controller.settings.reducedMotion, isFalse);
    });
  });

  group('results', () {
    testWidgets('a level leads on to the next', (tester) async {
      await show(tester);
      controller.startNewGame();
      winLevel(controller);
      await tester.pump();
      expect(find.text('Not seen'), findsOneWidget);

      await tester.pump(_resultGuard);
      await choose(tester, 'Keep going');
      expect(controller.levelIndex, 1);
      expect(controller.screen, GameScreen.playing);
    });

    testWidgets('the last level has an ending of its own', (tester) async {
      await show(tester, levels: [quickLevel]);
      controller.startNewGame();
      winLevel(controller);
      await tester.pump();
      expect(find.text('You got out'), findsOneWidget);
      expect(find.text('Keep going'), findsNothing);
      await tester.pump(_resultGuard);
      await choose(tester, 'Quit to menu');
      expect(find.text(gameTitle), findsOneWidget);
    });

    testWidgets('being caught can be tried again', (tester) async {
      await show(tester);
      controller.startNewGame();
      loseLevel(controller);
      await tester.pump();
      expect(find.text('Detention'), findsOneWidget);
      await tester.pump(_resultGuard);
      await choose(tester, 'Try again');
      expect(controller.screen, GameScreen.playing);
    });

    testWidgets('being caught after an errand goes on from there, or not', (
      tester,
    ) async {
      await show(tester, levels: [twoErrands]);
      controller.startNewGame();
      loseLevel(controller);
      await tester.pump();
      expect(find.text('Start over'), findsNothing);

      controller.restartLevel();
      takeKeys(controller);
      loseLevel(controller);
      await tester.pump();
      expect(find.textContaining('You still have what you took'), findsOne);
      await tester.pump(_resultGuard);
      await choose(tester, 'Try again');
      expect(controller.world!.objective, 'Take a phone');

      loseLevel(controller);
      await tester.pump();
      await tester.pump(_resultGuard);
      await choose(tester, 'Start over');
      expect(controller.screen, GameScreen.playing);
      expect(controller.world!.objective, findKeys.objective);
    });

    testWidgets('a finished level is marked, and the best mark is kept', (
      tester,
    ) async {
      await show(tester, levels: [quickLevel]);
      expect(find.textContaining('Your best'), findsNothing);
      controller
        ..startNewGame()
        ..world!.elapsed = 65;
      winLevel(controller);
      await tester.pump();
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('1:05'), findsOneWidget);
      expect(find.text('Grade'), findsOneWidget);
      expect(find.text('A+'), findsOneWidget);
      expect(find.text('Your first time out.'), findsOneWidget);

      controller
        ..startNewGame()
        ..world!.elapsed = 500;
      winLevel(controller);
      await tester.pump();
      expect(find.text('Your best is still A+ in 1:05.'), findsOneWidget);

      await tester.pump(_resultGuard);
      await choose(tester, 'Quit to menu');
      expect(find.text('Your best: A+ in 1:05'), findsOneWidget);
    });

    testWidgets('each of them ends it in his own way', (tester) async {
      await show(tester);
      for (final (catcher, title, ending) in const [
        (HunterProfile.stroud, 'Detention', 'Mr Stroud has you by the collar'),
        (HunterProfile.grimsby, 'Expelled', 'Dr Grimsby does not raise'),
        (HunterProfile.moose, 'They got you', 'Moose and his cricket bat'),
        (HunterProfile.stub, 'They got you', 'Stub has settled the score'),
      ]) {
        controller.startNewGame();
        loseLevel(controller, to: catcher);
        await tester.pump();
        expect(find.text(title), findsOneWidget, reason: catcher.fullName);
        expect(find.textContaining(ending), findsOneWidget);
      }
    });

    for (final MapEntry(key: action, value: (levels, end)) in {
      'Try again': (2, loseLevel),
      'Keep going': (2, winLevel),
      'Play again': (1, winLevel),
    }.entries) {
      testWidgets('"$action" ignores a click made as the level ends', (
        tester,
      ) async {
        await show(tester, levels: List.filled(levels, quickLevel));
        controller.startNewGame();
        end(controller);
        await tester.pump();
        await tester.pump();
        final result = controller.screen;
        expect(focusedLabel(), action);

        await choose(tester, action);
        expect(controller.screen, result);
        for (final key in [
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.numpadEnter,
          LogicalKeyboardKey.space,
        ]) {
          await press(tester, key);
          expect(controller.screen, result, reason: key.keyLabel);
        }

        await tester.pump(_resultGuard - const Duration(milliseconds: 10));
        final lateClick = await tester.startGesture(
          tester.getCenter(find.text(action)),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump(const Duration(milliseconds: 10));
        await lateClick.up();
        expect(controller.screen, result);

        await press(tester, LogicalKeyboardKey.enter);
        expect(controller.screen, GameScreen.playing);
      });
    }
  });

  group('the HUD', () {
    for (final (name, size, isTouched) in [
      ('on a desktop', const Size(1080, 608), false),
      ('on a narrow desktop', const Size(375, 400), false),
      ('on a phone', const Size(375, 400), true),
    ]) {
      testWidgets('keeps the status the same size $name', (tester) async {
        setViewSize(tester, size);
        final hud = ValueNotifier<HudState?>(null);
        final touched = ValueNotifier(isTouched);
        addTearDown(hud.dispose);
        addTearDown(touched.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GameHud(hud: hud, isTouched: touched),
            ),
          ),
        );

        final statusSizes = <Size>{};
        for (final noise in Noise.values) {
          for (final isHiding in [false, true]) {
            hud.value = _sneaking(noise, isHiding: isHiding);
            await tester.pump();
            expect(tester.takeException(), isNull);
            statusSizes.add(tester.getSize(find.byKey(GameHud.statusKey)));
          }
        }
        expect(statusSizes, hasLength(1));
      });
    }

    testWidgets('says whether anybody has noticed the player', (
      tester,
    ) async {
      final hud = ValueNotifier<HudState?>(null);
      final touched = ValueNotifier(false);
      addTearDown(hud.dispose);
      addTearDown(touched.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameHud(hud: hud, isTouched: touched),
          ),
        ),
      );
      for (final (awareness, isHiding, isInCover, shown) in [
        (Awareness.unnoticed, false, false, null),
        (Awareness.unnoticed, true, false, 'Hidden'),
        (Awareness.unnoticed, false, true, 'In cover'),
        (Awareness.suspicious, false, false, 'Noticed?'),
        (Awareness.suspicious, true, false, 'Noticed?'),
        (Awareness.suspicious, false, true, 'Noticed?'),
        (Awareness.spotted, false, false, 'Spotted!'),
        (Awareness.chased, false, false, 'Run!'),
      ]) {
        hud.value = HudState(
          objective: 'Reach the back door',
          location: 'Main corridor',
          noise: Noise.walking,
          isHiding: isHiding,
          isInCover: isInCover,
          balls: 0,
          awareness: awareness,
          suspicion: 3,
          interaction: null,
        );
        await tester.pump();
        for (final words in const [
          'Hidden',
          'In cover',
          'Noticed?',
          'Spotted!',
          'Run!',
        ]) {
          expect(
            find.text(words),
            words == shown ? findsOneWidget : findsNothing,
            reason: '$awareness, hiding: $isHiding',
          );
        }
        expect(find.text('Main corridor'), findsOneWidget);
      }
    });

    testWidgets('counts the health left and the detentions given', (
      tester,
    ) async {
      final hud = ValueNotifier<HudState?>(null);
      final touched = ValueNotifier(false);
      addTearDown(hud.dispose);
      addTearDown(touched.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameHud(hud: hud, isTouched: touched),
          ),
        ),
      );
      HudState state({required int health, int? detentions}) => HudState(
        objective: 'Reach the back door',
        noise: Noise.still,
        isHiding: false,
        balls: 0,
        health: health,
        detentions: detentions,
        interaction: Interaction.drink,
      );
      hud.value = state(health: 3);
      await tester.pump();
      expect(find.bySemanticsLabel('Health: 3 of 5'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('detention')), findsNothing);
      expect(find.text('Have a drink'), findsOneWidget);
      hud.value = state(health: 5, detentions: 1);
      await tester.pump();
      expect(find.bySemanticsLabel('1 detention'), findsOneWidget);
    });

    testWidgets('offers the fire points by what they do', (tester) async {
      final hud = ValueNotifier<HudState?>(null);
      final touched = ValueNotifier(false);
      addTearDown(hud.dispose);
      addTearDown(touched.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameHud(hud: hud, isTouched: touched),
          ),
        ),
      );
      for (final (interaction, offer) in const [
        (Interaction.soundAlarm, 'Set off the alarm'),
        (Interaction.useExtinguisher, 'Let off the extinguisher'),
      ]) {
        hud.value = HudState(
          objective: 'Reach the back door',
          noise: Noise.still,
          isHiding: false,
          balls: 0,
          interaction: interaction,
        );
        await tester.pump();
        expect(find.text(offer), findsOneWidget);
      }
    });

    testWidgets('rebuilds only what has changed', (tester) async {
      await show(tester);
      await choose(tester, 'Play');
      final balls = tester.widget(find.bySemanticsLabel('0 balls'));
      controller.intent.forward = 1;
      controller.tick(frame);
      await tester.pump();
      expect(find.bySemanticsLabel('Walking'), findsOneWidget);
      expect(tester.widget(find.bySemanticsLabel('0 balls')), same(balls));
    });

    testWidgets('offers a hiding place, then the way out of it', (
      tester,
    ) async {
      await show(
        tester,
        levels: [
          levelOf(['#####', '#PT.#', '#k.X#', '#####']),
        ],
      );
      await choose(tester, 'Play');
      controller.world!.player.angle = 0;
      controller.tick(frame);
      await tester.pump();
      expect(find.text('Hide'), findsOneWidget);
      controller.intent.interact = true;
      controller.tick(frame);
      await tester.pump();
      expect(find.text('Hidden'), findsOneWidget);
      expect(find.text('Come out'), findsOneWidget);
    });

    testWidgets('names the control that the player has', (tester) async {
      await show(tester, levels: [_doorAhead]);
      await choose(tester, 'Play');
      expect(find.text('Open door'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);

      final finger = await tester.startGesture(const Offset(300, 200));
      await finger.up();
      await tester.pump();
      expect(find.text('Open door'), findsOneWidget);
      expect(find.text('E'), findsNothing);
      expect(find.bySemanticsLabel('Use'), findsWidgets);
    }, variant: _onDesktop);

    for (final size in [
      ..._sizes,
      const Size(327, 640),
      const Size(764, 260),
    ]) {
      for (final platform in [TargetPlatform.macOS, TargetPlatform.iOS]) {
        testWidgets(
          'covers nothing at $size',
          (tester) async {
            await show(tester, levels: [_doorAhead], size: size);
            controller
              ..startNewGame()
              ..tick(frame);
            await tester.pump();
            expect(tester.takeException(), isNull);
            final parts = {
              'the objective': _plateAround(tester, 'Find the keys'),
              'the status': tester.getRect(find.byKey(GameHud.statusKey)),
              'the prompt': tester.getRect(find.byKey(GameHud.promptKey)),
            };
            final obstacles = {
              'crosshair': Rect.fromCircle(
                center: size.center(Offset.zero),
                radius: 32,
              ),
              'map': MinimapRenderer.frameOn(size),
              if (platform == TargetPlatform.iOS)
                for (final label in _touchLabels)
                  label: tester.getRect(find.bySemanticsLabel(label).last),
            };
            for (final MapEntry(key: name, value: part) in parts.entries) {
              final screen = Offset.zero & size;
              expect(screen.expandToInclude(part), screen, reason: name);
              for (final MapEntry(key: other, value: area) in {
                ...parts,
                ...obstacles,
              }.entries) {
                if (other == name) continue;
                expect(part.overlaps(area), isFalse, reason: '$name, $other');
              }
            }
          },
          variant: TargetPlatformVariant.only(platform),
        );
      }
    }
  });

  group('by keyboard', () {
    testWidgets('arrows and Tab move, Enter and Space activate', (
      tester,
    ) async {
      await show(tester);
      expect(focusedLabel(), 'Play');
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusedLabel(), 'Controls');
      await press(tester, LogicalKeyboardKey.tab);
      expect(focusedLabel(), 'Settings');
      await press(tester, LogicalKeyboardKey.enter);
      expect(controller.screen, GameScreen.settings);
      expect(focusedLabel(), 'Back');
      await press(tester, LogicalKeyboardKey.space);
      expect(controller.screen, GameScreen.mainMenu);
      expect(focusedLabel(), 'Play');
      await press(tester, LogicalKeyboardKey.enter);
      expect(controller.screen, GameScreen.playing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      expect(controller.intent.forward, 1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    });

    testWidgets('sliders change sideways and are passed up and down', (
      tester,
    ) async {
      await show(tester);
      await choose(tester, 'Settings');
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(controller.settings.sensitivity, greaterThan(1));
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(controller.settings.volume, lessThan(0.7));
      expect(controller.settings.fieldOfView, 70);
    });

    testWidgets('Esc goes back, then resumes, and holding it does no more', (
      tester,
    ) async {
      await show(tester);
      controller
        ..startNewGame()
        ..pause()
        ..open(GameScreen.settings);
      await tester.pump();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump();
      expect(controller.screen, GameScreen.paused);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
      expect(controller.screen, GameScreen.paused);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);

      await press(tester, LogicalKeyboardKey.escape);
      expect(controller.screen, GameScreen.playing);
      await press(tester, LogicalKeyboardKey.escape);
      expect(controller.screen, GameScreen.paused);
    });

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
      LogicalKeyboardKey.space,
    ]) {
      testWidgets('holding ${key.keyLabel} activates only once', (
        tester,
      ) async {
        await show(tester);
        controller
          ..startNewGame()
          ..pause();
        await tester.pump();
        await tester.pump();
        await press(tester, LogicalKeyboardKey.arrowUp);
        for (var i = 0; i < 4; i++) {
          await press(tester, LogicalKeyboardKey.arrowDown);
        }
        expect(focusedLabel(), 'Quit to menu');

        await tester.sendKeyDownEvent(key);
        await tester.pump();
        await tester.pump();
        expect(controller.screen, GameScreen.mainMenu);
        expect(focusedLabel(), 'Play');
        expect(await tester.sendKeyRepeatEvent(key), isTrue);
        expect(controller.screen, GameScreen.mainMenu);
        await tester.sendKeyUpEvent(key);
        await press(tester, key);
        expect(controller.screen, GameScreen.playing);
      });
    }

    testWidgets('game keys do nothing in a menu', (tester) async {
      await show(tester);
      controller
        ..startNewGame()
        ..pause();
      await tester.pump();
      await tester.pump();
      for (final key in [LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyE]) {
        expect(await tester.sendKeyEvent(key), isFalse);
      }
      expect(controller.intent.forward, 0);
      expect(controller.intent.interact, isFalse);
    });

    testWidgets('a list too long for the screen scrolls', (tester) async {
      await show(tester, size: const Size(375, 400));
      controller.open(GameScreen.controls);
      await tester.pump();
      await tester.pump();
      final before = tester.getTopLeft(find.text('Pause')).dy;
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(tester.getTopLeft(find.text('Pause')).dy, lessThan(before));
      expect(focusedLabel(), 'Back');
    });
  });

  group('in the page', () {
    testWidgets('a menu leaves the focus where the player put it', (
      tester,
    ) async {
      await show(
        tester,
        around: (game) => Column(
          children: [
            const TextField(),
            Expanded(child: game),
          ],
        ),
      );
      controller.startNewGame();
      await tester.pump();
      await tester.showKeyboard(find.byType(TextField));
      await tester.pump();
      await tester.pump();
      expect(controller.screen, GameScreen.paused);
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);
    });

    testWidgets('Tab leads out of the menu to the page', (tester) async {
      await show(
        tester,
        around: (game) => Column(
          children: [
            TextButton(onPressed: () {}, child: const Text('A link')),
            Expanded(child: game),
          ],
        ),
      );
      final seen = <String?>[];
      for (var i = 0; i < 4; i++) {
        seen.add(focusedLabel());
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(seen, ['Play', 'Controls', 'Settings', 'A link']);
      expect(focusedLabel(), 'Play');
    });

    group('with the focus on a link, pressing the menu', () {
      Future<void> pauseWithTab(WidgetTester tester) async {
        await show(
          tester,
          around: (game) => Column(
            children: [
              TextButton(onPressed: () {}, child: const Text('A link')),
              Expanded(child: game),
            ],
          ),
        );
        controller.startNewGame();
        await tester.pump();
        await press(tester, LogicalKeyboardKey.tab);
        expect(controller.screen, GameScreen.paused);
        expect(focusedLabel(), 'A link');
      }

      Future<TestGesture> pressAt(WidgetTester tester, Offset position) async {
        final mouse = await tester.startGesture(
          position,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await tester.pump();
        return mouse;
      }

      testWidgets('works a button and brings the keys along', (tester) async {
        await pauseWithTab(tester);
        final mouse = await pressAt(
          tester,
          tester.getCenter(find.text('Settings')),
        );
        await mouse.up();
        await tester.pump();
        await tester.pump();
        expect(controller.screen, GameScreen.settings);
        expect(focusedLabel(), 'Back');
        await press(tester, LogicalKeyboardKey.escape);
        expect(controller.screen, GameScreen.paused);
      });

      testWidgets('resumes and keeps playing', (tester) async {
        await pauseWithTab(tester);
        await choose(tester, 'Resume');
        expect(controller.screen, GameScreen.playing);
        expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyE), isTrue);
      });

      testWidgets('drags a slider and brings the keys along', (tester) async {
        await pauseWithTab(tester);
        controller.open(GameScreen.settings);
        await tester.pump();
        await tester.pump();
        expect(focusedLabel(), 'A link');
        final mouse = await pressAt(
          tester,
          tester.getCenter(find.byType(Slider).at(1)),
        );
        await mouse.moveBy(const Offset(-500, 0));
        await tester.pump();
        await mouse.up();
        await tester.pump();
        expect(controller.settings.volume, 0);
        await press(tester, LogicalKeyboardKey.escape);
        expect(controller.screen, GameScreen.paused);
      });

      testWidgets('beside its controls focuses the first', (tester) async {
        await pauseWithTab(tester);
        final mouse = await pressAt(tester, const Offset(40, 300));
        await mouse.up();
        expect(controller.screen, GameScreen.paused);
        expect(focusedLabel(), 'Resume');
      });
    });

    testWidgets('coming back from another page shows the pause menu', (
      tester,
    ) async {
      await show(tester);
      controller.startNewGame();
      await tester.pump();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator
          .push(
            MaterialPageRoute<void>(builder: (_) => const Text('About')),
          )
          .ignore();
      Future<void> finishTransition() async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }

      await finishTransition();
      expect(find.text('Resume'), findsNothing);
      expect(controller.screen, GameScreen.paused);
      navigator.pop();
      await finishTransition();
      expect(find.text('Resume'), findsOneWidget);
      expect(focusedLabel(), 'Resume');
      await press(tester, LogicalKeyboardKey.enter);
      expect(controller.screen, GameScreen.playing);
    });

    testWidgets('the wheel still scrolls the page over a menu', (
      tester,
    ) async {
      final page = ScrollController();
      addTearDown(page.dispose);
      await show(
        tester,
        around: (game) => ListView(
          controller: page,
          children: [
            SizedBox(height: 560, child: game),
            const SizedBox(height: 900),
          ],
        ),
      );
      final wheel = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        wheel.hover(tester.getCenter(find.text('Play'))),
      );
      await tester.sendEventToBinding(wheel.scroll(const Offset(0, 100)));
      await tester.pump();
      expect(page.offset, 100);
    });
  });

  group('the mouse', () {
    testWidgets('is locked by the buttons that start play', (tester) async {
      await show(tester);
      lock.grants = true;
      await choose(tester, 'Play');
      expect(lock.isLocked, isTrue);
      expect(controller.screen, GameScreen.playing);
      expect(controller.intent.throwBall, isFalse);

      lock.release();
      await tester.pump();
      await tester.pump();
      expect(controller.screen, GameScreen.paused);
      await choose(tester, 'Resume');
      expect(lock.isLocked, isTrue);
      expect(lock.requests, 2);
    }, variant: _onDesktop);

    testWidgets('is not asked for again right after a refusal', (
      tester,
    ) async {
      await show(tester);
      await choose(tester, 'Play');
      await tester.tapAt(const Offset(300, 200), kind: PointerDeviceKind.mouse);
      expect(lock.requests, 1);
      expect(controller.screen, GameScreen.playing);
    }, variant: _onDesktop);

    testWidgets('is left alone by Esc and by touch', (tester) async {
      await show(tester);
      controller
        ..startNewGame()
        ..pause();
      await tester.pump();
      await tester.pump();
      final before = lock.requests;
      await press(tester, LogicalKeyboardKey.escape);
      expect(controller.screen, GameScreen.playing);
      expect(lock.requests, before);

      controller.pause();
      await tester.pump();
      await tester.tap(find.text('Resume'));
      expect(controller.screen, GameScreen.playing);
      expect(lock.requests, before);
    }, variant: _onDesktop);
  });

  testWidgets('keys are drawn in chalk, leaving colour to the main action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            KeyCap('E'),
            KeyCap.icon(Icons.abc, label: 'Use'),
          ],
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('E')).style!.color,
      GamePalette.chalkDim,
    );
    expect(tester.widget<Icon>(find.byType(Icon)).color, GamePalette.chalkDim);
  });

  final screens = <String, void Function(NeonProtocolController)>{
    'main menu': (_) {},
    'controls': (controller) => controller.open(GameScreen.controls),
    'settings': (controller) => controller.open(GameScreen.settings),
    'pause': (controller) => controller
      ..startNewGame()
      ..pause(),
    'being caught': (controller) {
      controller.startNewGame();
      loseLevel(controller);
    },
    'being caught after an errand': (controller) {
      controller.startNewGame();
      takeKeys(controller);
      loseLevel(controller);
    },
    'the end of a level': (controller) {
      controller.startNewGame();
      winLevel(controller);
    },
    'the ending': (controller) {
      for (final play in [controller.startNewGame, controller.nextLevel]) {
        play();
        winLevel(controller);
      }
    },
  };
  final storyOnly = [
    for (final level in campaign)
      levelOf(
        quickLevel.rows,
        briefing: level.briefing,
        debriefing: level.debriefing,
      ),
  ];
  for (final size in _sizes) {
    testWidgets('the whole story can be read and played at $size', (
      tester,
    ) async {
      await show(tester, size: size, levels: storyOnly);
      controller.startNewGame();
      for (final level in campaign) {
        await tester.pump();
        expect(find.text(level.briefing), findsOneWidget);
        await tester.ensureVisible(find.text('Begin'));
        await choose(tester, 'Begin');
        expect(controller.screen, GameScreen.playing);
        winLevel(controller);
        await tester.pump();
        expect(find.text(level.debriefing), findsOneWidget);
        expect(tester.takeException(), isNull);
        controller.nextLevel();
      }
    }, variant: _onPhoneAndDesktop);

    testWidgets('the longest message leaves the way ahead in view at $size', (
      tester,
    ) async {
      final longest = campaign
          .expand((level) => level.errands)
          .map((errand) => errand.reply)
          .reduce((a, b) => a.words.length > b.words.length ? a : b);
      await show(tester, size: size, levels: [_answeredWith(longest)]);
      controller.startNewGame();
      controller.world!.player.angle = 0;
      controller.intent.forward = 1;
      while (controller.world!.message == null) {
        controller.tick(frame);
      }
      await tester.pump();
      final message = _plateAround(tester, longest.words);
      final crosshair = Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: 20,
      );
      expect(message.overlaps(crosshair), isFalse, reason: '$message');
      expect(message.overlaps(MinimapRenderer.frameOn(size)), isFalse);
      expect(
        message.overlaps(tester.getRect(find.byKey(GameHud.statusKey))),
        isFalse,
      );
      expect((Offset.zero & size).contains(message.bottomRight), isTrue);
    }, variant: _onPhoneAndDesktop);
  }
  for (final MapEntry(key: name, value: reach) in screens.entries) {
    for (final size in _sizes) {
      testWidgets('$name fits at $size', (tester) async {
        await show(tester, size: size);
        reach(controller);
        await tester.pump();
        expect(find.byType(OverlayFrame), findsOneWidget);
        expect(tester.takeException(), isNull);
        final menu = tester.getRect(find.byType(SingleChildScrollView));
        expect(menu.overlaps(_pageButton), isFalse);
      }, variant: _onPhoneAndDesktop);
    }
  }
}

final Rect _pageButton =
    const Offset(GameCornerButton.margin, GameCornerButton.margin) &
    const Size.square(GameCornerButton.size);

const _touchLabels = ['Move', 'Creep', 'Run', 'Use', 'Pause'];

LevelDefinition _answeredWith(Message reply) => levelOf(
  ['######', '#Pk.X#', '######'],
  errands: [
    Errand(
      item: PickupType.keys,
      objective: 'Find the keys',
      reply: reply,
    ),
  ],
);

HudState _sneaking(Noise noise, {required bool isHiding}) => HudState(
  objective: 'Reach the back door',
  noise: noise,
  isHiding: isHiding,
  balls: Player.mostBalls,
  items: const [(item: PickupType.keys, isHeld: true)],
  interaction: null,
);

Rect _plateAround(WidgetTester tester, String text) => tester.getRect(
  find.ancestor(of: find.text(text), matching: find.byType(DecoratedBox)).first,
);
