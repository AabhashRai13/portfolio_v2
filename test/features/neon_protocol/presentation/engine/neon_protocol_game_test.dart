import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/input/game_input.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/fake_pointer_lock.dart';
import '../../helpers/fake_sound_player.dart';
import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_input.dart';
import '../../helpers/test_levels.dart';
import '../../helpers/test_session.dart';

const _size = Size(240, 160);
const double _towardsSideWallInView = 0.4;

final LevelDefinition _neonHall = levelOf([
  '#' * 24,
  '#PcX${'.' * 19}#',
  '#${'.' * 22}#',
  '${'N' * 23}#',
]);

final LevelDefinition _hazardHall = levelOf([
  '#' * 24,
  '#P${'.' * 21}#',
  '#${'.' * 20}cX#',
  '${'R' * 23}#',
]);

void main() {
  final levels = [_neonHall, _hazardHall];

  Future<NeonProtocolGame> openGame(
    WidgetTester tester, {
    bool systemReducesMotion = false,
    FakeSoundPlayer? soundPlayer,
  }) async {
    final controller = sessionOf(
      levels,
      systemReducesMotion: systemReducesMotion,
    );
    addTearDown(controller.dispose);
    final input = GameInput(
      controller: controller,
      pointerLock: FakePointerLock(),
    );
    addTearDown(input.dispose);
    final audio = GameAudio(player: soundPlayer ?? FakeSoundPlayer())..unlock();
    final game = NeonProtocolGame(
      controller: controller,
      input: input,
      audio: audio,
    )..onGameResize(Vector2(_size.width, _size.height));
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

  /// Leaves sparks in the air, a red screen edge and a map explored far away.
  void leaveTraces(NeonProtocolGame game) {
    final world = game.controller.world!;
    final start = world.player.position;
    world.player.position = Vector2(18.5, 1.5);
    game.update(frame);
    world.player.position = start;
    _strikePlayer(world);
    world.player.angle = _towardsSideWallInView;
    game.controller.intent.fire = true;
    playFor(game, seconds: 0.2);
    game.controller.intent.fire = false;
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

  testWidgets('a paused game stands still, and a lost one settles', (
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
    game.controller.world!.player.takeDamage(1000);
    game.update(frame);
    expect(game.controller.screen, GameScreen.gameOver);
    final whenLost = await view(tester, game);
    playFor(game, seconds: 1);
    expect(await view(tester, game), isNot(whenLost));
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

  testWidgets('reduced motion comes from the system or the settings', (
    tester,
  ) async {
    Future<int> damageEdge(NeonProtocolGame game) async {
      game.controller.startNewGame();
      game.update(frame);
      _strikePlayer(game.controller.world!);
      playFor(game, seconds: 0.1);
      return (await drawn(tester, _size, game.render)).redAt(2, 157);
    }

    final full = await damageEdge(await openGame(tester));
    final reducing = await openGame(tester, systemReducesMotion: true);
    expect(await damageEdge(reducing), lessThan(full));
    reducing.controller.updateSettings(
      const GameSettings(reducedMotion: false),
    );
    expect(await damageEdge(reducing), full);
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
    game.controller.intent.fire = true;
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
    game.controller.intent.fire = true;
    game.update(frame);
    expect(sounds.playedSounds, [GameSound.pulseShot, GameSound.wallHit]);
    final [shot, hit] = sounds.played;
    expect(hit.volume, lessThan(shot.volume / 2));
  });

  testWidgets('a level that ends says so once, after its last events', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final game = await openGame(tester, soundPlayer: sounds);
    game.controller.startNewGame();
    _finishLevel(game);
    game.controller
      ..open(GameScreen.highScores)
      ..back();
    playFor(game, seconds: 0.5);
    expect(sounds.playedSounds, [
      GameSound.cell,
      GameSound.unlocked,
      GameSound.missionComplete,
    ]);

    sounds.played.clear();
    game.controller.nextLevel();
    final world = game.controller.world!;
    world.player.takeDamage(Player.maxShield + Player.maxHealth - 1);
    _strikePlayer(world);
    playFor(game, seconds: 1);
    expect(sounds.playedSounds, [GameSound.playerHurt, GameSound.gameOver]);
  });

  testWidgets('it never resumes by itself when the tab returns', (
    tester,
  ) async {
    expect((await openGame(tester)).pauseWhenBackgrounded, isFalse);
  });
}

void _strikePlayer(GameWorld world) {
  final target = world.player.position;
  world.bolts.add(
    EnergyBolt.aimed(from: target + Vector2(0.4, 0), at: target, damage: 12),
  );
}

void _finishLevel(NeonProtocolGame game) {
  final world = game.controller.world!;
  world.player.position = Vector2(2.5, 1.5);
  game.update(frame);
  world.player.position = Vector2(3.5, 1.5);
  game.update(frame);
}
