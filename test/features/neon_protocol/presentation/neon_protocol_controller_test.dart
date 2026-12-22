import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';

import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

void main() {
  late Map<String, String> storage;
  late NeonProtocolController controller;

  NeonProtocolController createController({bool systemReducesMotion = false}) {
    final created = sessionOf(
      [quickLevel, quickLevel],
      storage: storage,
      systemReducesMotion: systemReducesMotion,
    );
    addTearDown(created.dispose);
    return created;
  }

  int Function() countNotifications() {
    var count = 0;
    controller.addListener(() => count++);
    return () => count;
  }

  setUp(() {
    storage = {};
    controller = createController();
  });

  group('playing', () {
    test('starts from the menu, on the first level', () {
      expect(controller.screen, GameScreen.mainMenu);
      expect(controller.world, isNull);
      expect(controller.hud.value, isNull);
      expect(controller.tick(frame), isEmpty);

      controller.startNewGame();
      expect(controller.screen, GameScreen.playing);
      expect(controller.levelIndex, 0);
      expect(controller.world!.score, 0);
    });

    test('a tick steps the world and hands over its events', () {
      controller
        ..startNewGame()
        ..intent.fire = true;
      final events = controller.tick(frame);
      expect(events.first.type, GameEventType.shotFired);
      expect(controller.world!.elapsed, frame);
      expect(controller.world!.takeEvents(), isEmpty);
    });

    test('pausing stops time and drops held input', () {
      controller
        ..startNewGame()
        ..intent.forward = 1
        ..pause();
      final elapsed = controller.world!.elapsed;
      controller.tick(1);
      expect(controller.world!.elapsed, elapsed);
      expect(controller.intent.forward, 0);

      controller
        ..resume()
        ..tick(frame);
      expect(controller.world!.elapsed, elapsed + frame);
    });

    test('pause and resume do nothing on other screens', () {
      controller
        ..pause()
        ..resume();
      expect(controller.screen, GameScreen.mainMenu);
      controller
        ..startNewGame()
        ..pause()
        ..pause();
      expect(controller.screen, GameScreen.paused);
    });

    test('quitting leaves the level behind, unrecorded', () {
      controller
        ..startNewGame()
        ..world!.score = 100
        ..pause()
        ..quitToMenu();
      expect(controller.screen, GameScreen.mainMenu);
      expect(controller.world, isNull);
      expect(controller.hud.value, isNull);
      expect(controller.highScores, isEmpty);
    });
  });

  group('side screens', () {
    test('settings opened from pause returns to pause', () {
      controller
        ..startNewGame()
        ..pause()
        ..open(GameScreen.settings);
      expect(controller.screen, GameScreen.settings);
      controller.back();
      expect(controller.screen, GameScreen.paused);
    });

    test('opened from the menu return to the menu', () {
      for (final screen in [
        GameScreen.controls,
        GameScreen.settings,
        GameScreen.highScores,
      ]) {
        controller.open(screen);
        expect(controller.screen, screen);
        controller.back();
        expect(controller.screen, GameScreen.mainMenu);
      }
    });

    test('opened from one another still return to where they began', () {
      controller
        ..startNewGame()
        ..pause()
        ..open(GameScreen.settings)
        ..open(GameScreen.controls)
        ..back();
      expect(controller.screen, GameScreen.paused);
    });

    test('high scores opened after a lost run return to its result', () {
      controller.startNewGame();
      loseLevel(controller);
      controller
        ..open(GameScreen.highScores)
        ..back();
      expect(controller.screen, GameScreen.gameOver);
    });

    test('nothing else can be opened, and nothing during play', () {
      controller
        ..open(GameScreen.playing)
        ..open(GameScreen.campaignComplete)
        ..back();
      expect(controller.screen, GameScreen.mainMenu);
      controller
        ..startNewGame()
        ..open(GameScreen.settings)
        ..back();
      expect(controller.screen, GameScreen.playing);
    });
  });

  group('the campaign', () {
    test('a finished level leads to the next, then to the end', () {
      controller.startNewGame();
      winLevel(controller);
      expect(controller.screen, GameScreen.levelComplete);
      expect(controller.highScores, isEmpty);
      final scoreAfterOne = controller.world!.score;
      expect(scoreAfterOne, greaterThan(0));

      controller.nextLevel();
      expect(controller.screen, GameScreen.playing);
      expect(controller.levelIndex, 1);
      expect(controller.world!.score, scoreAfterOne);
      expect(controller.intent.forward, 0);

      winLevel(controller);
      expect(controller.screen, GameScreen.campaignComplete);
      controller
        ..tick(frame)
        ..nextLevel()
        ..restartLevel();
      expect(controller.screen, GameScreen.campaignComplete);
      expect(controller.highScores, [
        HighScore(
          score: controller.world!.score,
          levelReached: 2,
          completed: true,
          achievedAt: sessionTime,
        ),
      ]);
      expect(controller.world!.score, greaterThan(scoreAfterOne));
    });

    test('weapons carry into the next level', () {
      controller
        ..startNewGame()
        ..world!.player.weapons.collect(WeaponType.railLance)
        ..world!.player.weapons.select(WeaponType.railLance)
        ..world!.player.weapons.tryFire();
      winLevel(controller);
      controller.nextLevel();
      final weapons = controller.world!.player.weapons;
      expect(weapons.current, WeaponType.railLance);
      expect(weapons.clip, 3);
    });

    test('restarting restores the score and weapons from level start', () {
      controller
        ..startNewGame()
        ..world!.player.weapons.collect(WeaponType.arcRepeater);
      winLevel(controller);
      controller.nextLevel();
      final (world, score) = (controller.world!, controller.world!.score);
      world
        ..score += 500
        ..player.weapons.collect(WeaponType.railLance)
        ..player.weapons.tryFire();
      for (var attempt = 0; attempt < 2; attempt++) {
        controller
          ..pause()
          ..restartLevel();
        expect(controller.screen, GameScreen.playing);
        expect(controller.levelIndex, 1);
        expect(controller.world, isNot(same(world)));
        expect(controller.world!.score, score);
        final weapons = controller.world!.player.weapons..tryFire();
        expect(weapons.clip, WeaponType.pulseBlaster.clipSize - 1);
        expect(weapons.owns(WeaponType.arcRepeater), isTrue);
        expect(weapons.owns(WeaponType.railLance), isFalse);
      }
    });

    test('a new game forgets the last one', () {
      controller.startNewGame();
      winLevel(controller);
      controller
        ..nextLevel()
        ..world!.player.weapons.collect(WeaponType.railLance)
        ..startNewGame();
      expect(controller.levelIndex, 0);
      expect(controller.world!.score, 0);
      final weapons = controller.world!.player.weapons;
      expect(weapons.owns(WeaponType.railLance), isFalse);
    });

    test('a lost run is recorded once, and can be tried again', () {
      controller
        ..startNewGame()
        ..world!.score = 250;
      loseLevel(controller);
      expect(controller.screen, GameScreen.gameOver);
      controller.tick(frame);
      final expected = HighScore(
        score: 250,
        levelReached: 1,
        completed: false,
        achievedAt: sessionTime,
      );
      expect(controller.highScores, [expected]);
      expect(createController().highScores, [expected]);

      controller.restartLevel();
      expect(controller.screen, GameScreen.playing);
      expect(controller.world!.score, 0);
    });

    test('a score of zero is not recorded', () {
      controller.startNewGame();
      loseLevel(controller);
      expect(controller.screen, GameScreen.gameOver);
      expect(controller.highScores, isEmpty);
    });
  });

  group('settings', () {
    test('are clamped, announced and saved', () {
      final notifications = countNotifications();
      controller.updateSettings(
        const GameSettings(sensitivity: 9, volume: 0.2, fieldOfView: 200),
      );
      const expected = GameSettings(
        sensitivity: 2.5,
        volume: 0.2,
        fieldOfView: 95,
      );
      expect(controller.settings, expected);
      expect(createController().settings, expected);
      expect(notifications(), 1);
      controller.updateSettings(expected);
      expect(notifications(), 1);
    });

    test('reduced motion follows the system until it is chosen', () {
      expect(controller.reducedMotion, isFalse);
      final reduced = createController(systemReducesMotion: true);
      expect(reduced.reducedMotion, isTrue);
      reduced.updateSettings(
        reduced.settings.copyWith(reducedMotion: () => false),
      );
      expect(reduced.reducedMotion, isFalse);
      reduced.updateSettings(
        reduced.settings.copyWith(reducedMotion: () => null),
      );
      expect(reduced.reducedMotion, isTrue);
    });
  });

  group('notifications', () {
    test('come with a change of screen, never with a tick', () {
      final notifications = countNotifications();
      controller.startNewGame();
      expect(notifications(), 1);
      controller.intent.fire = true;
      for (var i = 0; i < 10; i++) {
        controller.tick(frame);
      }
      expect(notifications(), 1);
      controller.pause();
      expect(notifications(), 2);
    });

    test('the HUD notifies only when a value changes', () {
      controller
        ..startNewGame()
        ..tick(frame);
      var changes = 0;
      controller.hud.addListener(() => changes++);
      for (var i = 0; i < 10; i++) {
        controller.tick(frame);
      }
      expect(changes, 0);
      controller.intent.fire = true;
      controller.tick(frame);
      expect(changes, 1);
    });
  });

  group('the HUD', () {
    test('shows the state of the world', () {
      final world = GameWorld(levelOf(['#####', '#PDc#', '#####']))..score = 40;
      world.player
        ..angle = 0
        ..takeDamage(70.4)
        ..weapons.collect(WeaponType.arcRepeater)
        ..weapons.select(WeaponType.arcRepeater)
        ..weapons.tryFire()
        ..weapons.startReload();
      expect(
        HudState.of(world),
        const HudState(
          health: 80,
          shield: 0,
          clip: 39,
          reserve: 120,
          weapon: WeaponType.arcRepeater,
          isReloading: true,
          score: 40,
          objective: 'Collect energy cells: 0 / 1',
          interaction: Interaction.door,
        ),
      );
    });

    test('never shows zero health while the player lives', () {
      final world = GameWorld(levelOf(room))..player.takeDamage(149.8);
      expect(HudState.of(world).health, 1);
      world.player.takeDamage(1);
      expect(HudState.of(world).health, 0);
    });
  });
}
