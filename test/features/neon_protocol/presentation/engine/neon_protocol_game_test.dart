import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/fake_pointer_lock.dart';
import '../../helpers/fake_sound_player.dart';
import '../../helpers/rendered_pixels.dart';
import '../../helpers/served_assets.dart';
import '../../helpers/test_input.dart';
import '../../helpers/test_levels.dart';
import '../../helpers/test_session.dart';

const _size = Size(240, 160);
final LevelDefinition _yard = levelOf([
  '#' * 24,
  '#PkX${'.' * 19}#',
  '#${'.' * 22}#',
  '${'H' * 23}#',
]);

/// Nothing in it moves while the player stands still.
final LevelDefinition _quietYard = levelOf(
  errands: const [],
  ['#' * 14, '#P${'.' * 11}#', '#' * 14],
);

/// How long the player takes to go through the pictures of him standing.
const double _secondsOfStanding = 4 / 3;

final LevelDefinition _corridor = levelOf(theme: LevelTheme.corridors, [
  '#' * 24,
  '#PkX${'.' * 19}#',
  '#${'.' * 22}#',
  '${'L' * 23}#',
]);

void main() {
  final levels = [_yard, _corridor];

  NeonProtocolGame createGame({
    bool systemReducesMotion = false,
    FakeSoundPlayer? soundPlayer,
    List<LevelDefinition>? ofLevels,
  }) {
    final controller = sessionOf(
      ofLevels ?? levels,
      systemReducesMotion: systemReducesMotion,
    );
    addTearDown(controller.dispose);
    final input = GameInput(
      controller: controller,
      pointerLock: FakePointerLock(),
    );
    addTearDown(input.dispose);
    final audio = GameAudio(player: soundPlayer ?? FakeSoundPlayer())..unlock();
    return NeonProtocolGame(
      controller: controller,
      input: input,
      audio: audio,
    )..onGameResize(Vector2(_size.width, _size.height));
  }

  Future<NeonProtocolGame> openGame(
    WidgetTester tester, {
    bool systemReducesMotion = false,
    FakeSoundPlayer? soundPlayer,
    List<LevelDefinition>? ofLevels,
  }) async {
    final game = createGame(
      systemReducesMotion: systemReducesMotion,
      soundPlayer: soundPlayer,
      ofLevels: ofLevels,
    );
    await tester.runAsync(game.onLoad);
    addTearDown(game.onRemove);
    return game;
  }

  Future<Uint8List> view(WidgetTester tester, NeonProtocolGame game) async =>
      (await drawn(tester, _size, game.render)).bytes;

  Future<Uint8List> nextView(WidgetTester tester, NeonProtocolGame game) {
    game.update(frame);
    return view(tester, game);
  }

  void playFor(NeonProtocolGame game, {required double seconds}) {
    for (var i = 0; i < (seconds / frame).round(); i++) {
      game.update(frame);
    }
  }

  /// Leaves a ball in the air, a wary hunter and a map explored far away.
  void leaveTraces(NeonProtocolGame game) {
    final world = game.controller.world!;
    final start = world.player.position;
    world.player.position = Vector2(18.5, 1.5);
    game.update(frame);
    world.player
      ..position = start
      ..angle = 0.4
      ..balls = 1;
    _addWaryMan(world);
    game.controller.intent.throwBall = true;
    playFor(game, seconds: 0.1);
  }

  testWidgets('a restarted level looks as it did at first', (tester) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    final first = await nextView(tester, game);
    expect(first.toSet().length, greaterThan(10), reason: 'it is drawn');

    leaveTraces(game);
    expect(await view(tester, game), isNot(first));

    game.controller.restartLevel();
    expect(await nextView(tester, game), first);
    game.controller.startNewGame();
    expect(await nextView(tester, game), first);
  });

  testWidgets('the next level shows nothing of the one before', (tester) async {
    final veteran = await openGame(tester);
    veteran.controller.startNewGame();
    await nextView(tester, veteran);
    leaveTraces(veteran);
    _finishLevel(veteran);
    veteran.controller.nextLevel();
    final afterFirstLevel = await nextView(tester, veteran);

    final newcomer = await openGame(tester);
    newcomer.controller.startNewGame();
    _finishLevel(newcomer);
    newcomer.controller.nextLevel();
    expect(afterFirstLevel, await nextView(tester, newcomer));
  });

  testWidgets('a paused game stands still, and so does a lost one', (
    tester,
  ) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    leaveTraces(game);
    final beforePause = await view(tester, game);
    game.controller.pause();
    playFor(game, seconds: 1);
    expect(await view(tester, game), beforePause);

    game.controller.resume();
    loseLevel(game.controller);
    expect(game.controller.screen, GameScreen.caught);
    final whenCaught = await view(tester, game);
    playFor(game, seconds: 1);
    expect(await view(tester, game), whenCaught);
  });

  testWidgets('quality and field of view apply at once', (tester) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    final first = await nextView(tester, game);
    game.controller.pause();
    for (final settings in const [
      GameSettings(quality: GraphicsQuality.low),
      GameSettings(quality: GraphicsQuality.medium),
      GameSettings(fieldOfView: 90),
    ]) {
      game.controller.updateSettings(settings);
      expect(await nextView(tester, game), isNot(first), reason: '$settings');
    }
    for (final quality in [GraphicsQuality.high, GraphicsQuality.auto]) {
      game.controller.updateSettings(GameSettings(quality: quality));
      expect(await nextView(tester, game), first, reason: '$quality');
    }
  });

  testWidgets('auto gives up the glow, and then detail, when frames keep '
      'coming late', (tester) async {
    Future<Uint8List> viewAfterLateFrames(
      GraphicsQuality quality, {
      int frames = 50,
    }) async {
      final game = await openGame(tester);
      game.controller
        ..updateSettings(GameSettings(quality: quality))
        ..startNewGame();
      for (var i = 0; i < frames; i++) {
        game.update(1 / 30);
      }
      return view(tester, game);
    }

    final withoutGlow = await viewAfterLateFrames(GraphicsQuality.auto);
    expect(
      withoutGlow,
      isNot(await viewAfterLateFrames(GraphicsQuality.high)),
    );
    expect(
      withoutGlow,
      isNot(await viewAfterLateFrames(GraphicsQuality.medium)),
    );
    expect(
      await viewAfterLateFrames(GraphicsQuality.auto, frames: 100),
      await viewAfterLateFrames(GraphicsQuality.medium, frames: 100),
    );
  });

  group('while the player stands still', () {
    Future<NeonProtocolGame> standingStill(
      WidgetTester tester, {
      bool systemReducesMotion = false,
    }) async {
      final game = await openGame(
        tester,
        systemReducesMotion: systemReducesMotion,
        ofLevels: [_quietYard],
      );
      game.controller.startNewGame();
      game.update(frame);
      return game;
    }

    Future<Uint8List> oneStandLater(
      WidgetTester tester,
      NeonProtocolGame game,
    ) {
      playFor(game, seconds: _secondsOfStanding);
      return view(tester, game);
    }

    testWidgets('the grain stirs, unless motion is reduced', (tester) async {
      final game = await standingStill(tester);
      final first = await view(tester, game);
      expect(await oneStandLater(tester, game), isNot(first));

      final reducing = await standingStill(tester, systemReducesMotion: true);
      final still = await view(tester, reducing);
      expect(await oneStandLater(tester, reducing), still);
    });
  });

  testWidgets('reduced motion, from the system or the settings, stills the '
      'head', (tester) async {
    Future<Uint8List> midStride(NeonProtocolGame game) async {
      game.controller.startNewGame();
      game.controller.world!.player.bobPhase = Player.stride / 2;
      return nextView(tester, game);
    }

    final moving = await midStride(await openGame(tester));
    final reducing = await openGame(tester, systemReducesMotion: true);
    expect(await midStride(reducing), isNot(moving));
    reducing.controller.updateSettings(
      const GameSettings(reducedMotion: false),
    );
    expect(await midStride(reducing), moving);
  });

  testWidgets('M takes the map off the screen', (tester) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    final withMap = await nextView(tester, game);
    game.onKeyEvent(keyDown(LogicalKeyboardKey.keyM), const {});
    expect(await view(tester, game), isNot(withMap));
    game.onKeyEvent(keyDown(LogicalKeyboardKey.keyM), const {});
    expect(await view(tester, game), withMap);
  });

  testWidgets('a held arrow key turns while time passes', (tester) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    game.onKeyEvent(keyDown(LogicalKeyboardKey.arrowRight), const {});
    playFor(game, seconds: 0.5);
    expect(game.controller.world!.player.angle, closeTo(1.2, 1e-6));
  });

  testWidgets('a layout pass, which takes no time, tells no listener', (
    tester,
  ) async {
    final game = await openGame(tester);
    game.controller.startNewGame();
    game.update(frame);
    var changes = 0;
    game.controller.hud.addListener(() => changes++);
    game.controller.intent.forward = 1;
    game.update(0);
    expect(changes, 0);
    game.update(frame);
    expect(changes, 1);
  });

  testWidgets('behind the menu the first level stands still', (tester) async {
    final game = await openGame(tester);
    final first = await nextView(tester, game);
    expect(first.toSet().length, greaterThan(10), reason: 'it is drawn');
    playFor(game, seconds: 0.5);
    expect(await view(tester, game), first);

    game.controller.startNewGame();
    await nextView(tester, game);
    game.controller
      ..pause()
      ..quitToMenu();
    expect(await nextView(tester, game), first);
  });

  testWidgets('what happens in the level is heard, farther away softer', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final game = await openGame(tester, soundPlayer: sounds);
    game.controller.startNewGame();
    game.controller.world!.player
      ..angle = 0
      ..balls = 1;
    game.controller.intent.throwBall = true;
    playFor(game, seconds: 3);
    expect(sounds.playedSounds.first, GameSound.ballThrow);
    expect(sounds.playedSounds, contains(GameSound.ballBounce));
    final bounce = sounds.played.firstWhere(
      (played) => played.sound == GameSound.ballBounce,
    );
    expect(bounce.volume, lessThan(sounds.played.first.volume * 0.75));
  });

  testWidgets('steps to the player’s right are heard on the right', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final game = await openGame(tester, soundPlayer: sounds);
    game.controller.startNewGame();
    final world = game.controller.world!;
    world.player
      ..position = Vector2(12.5, 2.5)
      ..angle = math.pi / 2;
    world.hunters.add(_manAt(Vector2(7.5, 1.5), world)..facing = math.pi);
    playFor(game, seconds: 3);
    final steps = sounds.played.where(
      (played) => played.sound == GameSound.staffStep,
    );
    expect(steps.first.balance, greaterThan(0.5));
  });

  testWidgets('what a hunter says is written up, until the level restarts', (
    tester,
  ) async {
    final game = await openGame(tester);
    Hunter addManBehindOnTheLeft() {
      final world = game.controller.world!;
      world.player
        ..position = Vector2(12.5, 2.5)
        ..angle = 0;
      final man = _manAt(Vector2(7.5, 1.5), world)..facing = math.pi;
      world.hunters.add(man);
      return man;
    }

    Future<bool> isQuoted() async =>
        _isWrittenAtTheLeft(await drawn(tester, _size, game.render));

    game.controller.startNewGame();
    final man = addManBehindOnTheLeft();
    game.update(frame);
    expect(await isQuoted(), isFalse);

    man
      ..enter(HunterState.stunned)
      ..stateTime = HunterBrain.stunSeconds;
    game.update(frame);
    expect(await isQuoted(), isTrue);

    game.controller.restartLevel();
    addManBehindOnTheLeft();
    game.update(frame);
    expect(await isQuoted(), isFalse);
  });

  group('while a hunter to the left is heard to speak', () {
    Future<(NeonProtocolGame, Hunter)> listen(WidgetTester tester) async {
      final game = await openGame(tester);
      game.controller.startNewGame();
      final world = game.controller.world!;
      world.player
        ..position = Vector2(12.5, 2.5)
        ..angle = math.pi / 2;
      final man = _manAt(Vector2(16.5, 2.5), world)
        ..facing = 0
        ..enter(HunterState.stunned)
        ..stateTime = HunterBrain.stunSeconds;
      world.hunters.add(man);
      game.update(frame);
      return (game, man);
    }

    testWidgets('no arc cuts through his words', (tester) async {
      final (game, man) = await listen(tester);
      man.suspicion = 0;
      final clear = await drawn(tester, _size, game.render);
      final written = _chalkAtTheLeft(clear);
      expect(written, isNotEmpty);

      man.suspicion = 1;
      final crossed = await drawn(tester, _size, game.render);
      expect(_chalkAtTheLeft(crossed), written);
      expect(
        [for (var y = 40; y < 120; y++) crossed.redAt(28, y)],
        contains(greaterThan(200)),
        reason: 'the arc runs through the line',
      );
    });

    testWidgets('nothing is written in the dark of a detention', (
      tester,
    ) async {
      final (game, _) = await listen(tester);
      final world = game.controller.world!..secondsSinceDetention = 0.8;
      final whileHeSpeaks = await view(tester, game);
      world.elapsed += HunterVoices.secondsShown;
      expect(whileHeSpeaks, await view(tester, game));
    });
  });

  testWidgets('a level that ends says so once, after its last events', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final game = await openGame(tester, soundPlayer: sounds);
    game.controller.startNewGame();
    _finishLevel(game);
    game.controller
      ..open(GameScreen.settings)
      ..back();
    playFor(game, seconds: 0.5);
    expect(sounds.playedSounds, [
      GameSound.itemTaken,
      GameSound.allClear,
      GameSound.escaped,
    ]);

    sounds.played.clear();
    game.controller.nextLevel();
    final world = game.controller.world!;
    world.hunters.add(_manAt(world.player.position.clone(), world));
    playFor(game, seconds: 2);
    expect(sounds.playedSounds.last, GameSound.caught);
    expect(
      sounds.playedSounds.where((sound) => sound == GameSound.caught),
      hasLength(1),
    );
  });

  testWidgets('art that cannot load is reported once, and not again when '
      'the game goes', (tester) async {
    serveAssets(missing: (asset) => asset.endsWith('rice_side.png'));
    final game = createGame();
    await tester.runAsync(
      () => expectLater(game.onLoad(), throwsFlutterError),
    );
    expect(tester.takeException(), isFlutterError);

    game.onRemove();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(tester.takeException(), isNull);
  });

  testWidgets('it never resumes by itself when the tab returns', (
    tester,
  ) async {
    expect((await openGame(tester)).pauseWhenBackgrounded, isFalse);
  });
}

bool _isWrittenAtTheLeft(RenderedPixels pixels) =>
    _chalkAtTheLeft(pixels).isNotEmpty;

Set<(int, int)> _chalkAtTheLeft(RenderedPixels pixels) {
  final chalk = GamePalette.chalk.toARGB32() << 8 & 0xFFFFFFFF | 0xFF;
  return {
    for (var y = 40; y < 120; y++)
      for (var x = 8; x < 60; x++)
        if (pixels.at(x, y) == chalk) (x, y),
  };
}

void _addWaryMan(GameWorld world) => world.hunters.add(
  _manAt(Vector2(14.5, 2.5), world)..suspicion = 0.5,
);

Hunter _manAt(Vector2 position, GameWorld world) =>
    Hunter(profile: HunterProfile.stroud, position: position, grid: world.grid);

void _finishLevel(NeonProtocolGame game) {
  final world = game.controller.world!;
  world.player.position = Vector2(2.5, 1.5);
  game.update(frame);
  world.player.position = Vector2(3.5, 1.5);
  game.update(frame);
}
