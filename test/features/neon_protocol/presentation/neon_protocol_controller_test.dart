import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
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
    });

    test('a tick steps the world and hands over its events', () {
      controller
        ..startNewGame()
        ..world!.player.balls = 1
        ..intent.throwBall = true;
      final events = controller.tick(frame);
      expect(events.first.type, GameEventType.ballThrown);
      expect(controller.world!.elapsed, frame);
      expect(controller.world!.takeEvents(), isEmpty);
    });

    test('a throw is still to be learned by one who lost his ball to a '
        'retry, and is learned by throwing', () {
      final session = sessionOf([
        levelOf(const ['########', '#P...3.#', '########']),
      ]);
      addTearDown(session.dispose);
      session.startNewGame();
      session.world!.player.balls = 1;
      session.tick(frame);
      expect(session.hud.value!.lesson, Lesson.throwBall);

      loseLevel(session);
      session
        ..retry()
        ..tick(frame);
      session.world!.player.balls = 1;
      session.tick(frame);
      expect(session.hud.value!.lesson, Lesson.throwBall);

      session
        ..intent.throwBall = true
        ..tick(frame);
      session.world!.player.balls = 1;
      session.tick(frame);
      expect(session.hud.value!.lesson, isNot(Lesson.throwBall));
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

    test('quitting leaves the level behind', () {
      controller
        ..startNewGame()
        ..pause()
        ..quitToMenu();
      expect(controller.screen, GameScreen.mainMenu);
      expect(controller.world, isNull);
      expect(controller.hud.value, isNull);
    });
  });

  group('a slow device', () {
    double playedAt(int framesPerSecond) {
      final controller = sessionOf([twoErrands])
        ..startNewGame()
        ..beginLevel();
      addTearDown(controller.dispose);
      for (var frame = 0; frame < 2 * framesPerSecond; frame++) {
        controller.tick(1 / framesPerSecond);
      }
      return controller.world!.elapsed;
    }

    test('keeps the same time as a fast one', () {
      expect(playedAt(60), closeTo(2, 0.01));
      expect(playedAt(12), closeTo(2, 0.01));
      expect(playedAt(5), closeTo(2, 0.01));
    });

    test('walks the player as far', () {
      double walkedAt(int framesPerSecond) {
        final controller = sessionOf([twoErrands])
          ..startNewGame()
          ..beginLevel();
        addTearDown(controller.dispose);
        final player = controller.world!.player..angle = 0;
        final start = player.position.x;
        controller.intent.forward = 1;
        for (var frame = 0; frame < framesPerSecond; frame++) {
          controller.tick(1 / framesPerSecond);
        }
        return player.position.x - start;
      }

      expect(walkedAt(8), closeTo(walkedAt(60), 0.05));
    });

    test('does not lose the player seconds to a hitch', () {
      final controller = sessionOf([twoErrands])
        ..startNewGame()
        ..beginLevel();
      addTearDown(controller.dispose);
      controller.tick(10);
      expect(
        controller.world!.elapsed,
        closeTo(NeonProtocolController.longestFrame, 0.001),
      );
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
      for (final screen in [GameScreen.controls, GameScreen.settings]) {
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

      controller.nextLevel();
      expect(controller.screen, GameScreen.playing);
      expect(controller.levelIndex, 1);
      expect(controller.intent.forward, 0);

      winLevel(controller);
      expect(controller.screen, GameScreen.campaignComplete);
      controller
        ..tick(frame)
        ..nextLevel()
        ..restartLevel();
      expect(controller.screen, GameScreen.campaignComplete);
    });

    test('a level with a briefing waits for the player to begin', () {
      final briefed = sessionOf(
        List.filled(2, levelOf(quickLevel.rows, briefing: 'Wake up.')),
      );
      addTearDown(briefed.dispose);
      briefed.startNewGame();
      expect(briefed.screen, GameScreen.briefing);
      expect(briefed.world, isNotNull);
      expect(briefed.tick(frame), isEmpty);
      expect(briefed.world!.elapsed, 0);

      briefed
        ..open(GameScreen.controls)
        ..back();
      expect(briefed.screen, GameScreen.briefing);
      briefed.beginLevel();
      expect(briefed.screen, GameScreen.playing);

      winLevel(briefed);
      briefed.nextLevel();
      expect(briefed.screen, GameScreen.briefing);
      expect(briefed.levelIndex, 1);
    });

    test('trying again skips the briefing', () {
      final briefed = sessionOf([
        levelOf(quickLevel.rows, briefing: 'Wake up.'),
      ]);
      addTearDown(briefed.dispose);
      briefed
        ..startNewGame()
        ..beginLevel();
      loseLevel(briefed);
      briefed
        ..beginLevel()
        ..restartLevel();
      expect(briefed.screen, GameScreen.playing);
    });

    test('being caught starts the same level over', () {
      controller.startNewGame();
      winLevel(controller);
      controller.nextLevel();
      final lost = controller.world!..player.balls = 2;
      loseLevel(controller);
      expect(controller.screen, GameScreen.caught);
      controller
        ..tick(frame)
        ..restartLevel();
      expect(controller.screen, GameScreen.playing);
      expect(controller.levelIndex, 1);
      expect(controller.world, isNot(same(lost)));
      expect(controller.world!.player.balls, 0);
    });

    test('trying again goes on from the last errand that was done', () {
      final session = sessionOf([twoErrands]);
      addTearDown(session.dispose);
      session.startNewGame();
      expect(session.hasCheckpoint, isFalse);
      takeKeys(session);
      expect(session.hasCheckpoint, isTrue);
      final lost = session.world!;
      loseLevel(session);
      session.retry();
      expect(session.screen, GameScreen.playing);
      expect(session.world, isNot(same(lost)));
      expect(session.world!.player.position, lost.checkpoint!.position);
      expect(session.world!.objective, 'Take a phone');
      expect(session.world!.timesCaught, 1);
      expect(session.hud.value!.objective, 'Take a phone');
    });

    test('starting over forgets the errands, the clock and the catches', () {
      final session = sessionOf([twoErrands]);
      addTearDown(session.dispose);
      session.startNewGame();
      takeKeys(session);
      loseLevel(session);
      session.restartLevel();
      expect(session.hasCheckpoint, isFalse);
      expect(session.world!.elapsed, 0);
      expect(session.world!.timesCaught, 0);
      expect(session.world!.objective, findKeys.objective);
    });

    test('there is nothing to try again while a level is being played', () {
      controller.startNewGame();
      final world = controller.world;
      controller.retry();
      expect(controller.world, same(world));
    });

    test('a new game starts from the first level', () {
      controller.startNewGame();
      winLevel(controller);
      controller
        ..nextLevel()
        ..startNewGame();
      expect(controller.levelIndex, 0);
    });
  });

  group('the best report card', () {
    void finishIn(double seconds) {
      controller
        ..startNewGame()
        ..world!.elapsed = seconds;
      winLevel(controller);
    }

    test('is kept from the first time a level is finished', () {
      expect(controller.bestOfFirstLevel, isNull);
      finishIn(200);
      expect(controller.bestBefore, isNull);
      expect(controller.bestOfFirstLevel!.seconds, closeTo(200, 2));
    });

    test('gives way only to a better one', () {
      finishIn(200);
      finishIn(400);
      expect(controller.bestBefore!.seconds, closeTo(200, 2));
      expect(controller.bestOfFirstLevel!.seconds, closeTo(200, 2));
      finishIn(100);
      expect(controller.bestBefore!.seconds, closeTo(200, 2));
      expect(controller.bestOfFirstLevel!.seconds, closeTo(100, 2));
    });

    test('is still there on the next visit', () {
      finishIn(200);
      final nextVisit = createController();
      expect(nextVisit.bestOfFirstLevel!.seconds, closeTo(200, 2));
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
      controller.intent.throwBall = true;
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
      controller.intent.forward = 1;
      controller.tick(frame);
      expect(changes, 1);
    });
  });

  test('the HUD shows the state of the world', () {
    final world = GameWorld(levelOf(['#####', '#PDk#', '#####']));
    world.player
      ..angle = 0
      ..balls = 2
      ..pace = Pace.creep;
    expect(
      HudState.of(world),
      const HudState(
        objective: 'Find the keys',
        noise: Noise.still,
        isHiding: false,
        balls: 2,
        items: [(item: PickupType.keys, isHeld: false)],
        interaction: Interaction.openDoor,
      ),
    );
  });
}
