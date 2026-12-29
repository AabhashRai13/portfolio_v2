import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/fake_sound_player.dart';

final _here = Vector2(3.5, 3.5);

GameEvent _event(
  GameEventType type, {
  Vector2? at,
  HunterProfile? hunter,
  double weight = 1,
}) => GameEvent(type, at ?? _here, hunter: hunter, weight: weight);

void main() {
  late FakeSoundPlayer player;
  late GameAudio audio;
  late Duration time;

  setUp(() {
    time = Duration.zero;
    player = FakeSoundPlayer();
    audio = GameAudio(
      player: player,
      random: math.Random(7),
      now: () => time,
    )..volume = 0.8;
  });

  Future<void> unlock() async {
    audio.unlock();
    await pumpEventQueue();
  }

  void waitALittle() => time += const Duration(milliseconds: 100);

  double loudnessOf(
    GameEventType type, {
    double distance = 0,
    HunterProfile? hunter,
    double weight = 1,
  }) {
    waitALittle();
    audio.onEvent(
      _event(
        type,
        at: _here + Vector2(distance, 0),
        hunter: hunter,
        weight: weight,
      ),
      heardFrom: _here,
    );
    return player.played.last.volume;
  }

  PlayedSound heardAt(
    double bearing, {
    double distance = 3,
    GameEventType type = GameEventType.doorOpened,
  }) {
    waitALittle();
    audio.onEvent(
      _event(type, at: _here + Vector2(distance, 0)),
      heardFrom: _here,
      bearing: bearing,
    );
    return player.played.last;
  }

  group('sounds', () {
    test('every event has one, but for those that are only seen', () {
      const silent = {
        GameEventType.caught,
        GameEventType.exitOpened,
        GameEventType.heardSomething,
        GameEventType.sawSomething,
        GameEventType.lostSight,
        GameEventType.checksHidingPlace,
        GameEventType.gaveUp,
        GameEventType.foundNothing,
        GameEventType.sawThroughIt,
        GameEventType.muttered,
        GameEventType.chatted,
        GameEventType.answered,
        GameEventType.passedTheWord,
        GameEventType.missedSomething,
        GameEventType.cameRound,
        GameEventType.toldOff,
        GameEventType.sentPacking,
        GameEventType.noiseMade,
        GameEventType.outsmarted,
      };
      for (final type in GameEventType.values) {
        expect(
          soundFor(_event(type)),
          silent.contains(type) ? isNull : isNotNull,
          reason: type.name,
        );
      }
    });

    test('only the rivals shout as they give chase', () {
      for (final hunter in HunterProfile.values) {
        expect(
          soundFor(_event(GameEventType.chaseBegan, hunter: hunter)),
          hunter.isStaff ? isNull : GameSound.shout,
          reason: hunter.fullName,
        );
      }
    });

    test('each take has a file of its own on disk', () {
      final files = [for (final sound in GameSound.values) ...sound.files];
      expect(files.toSet(), hasLength(files.length));
      for (final file in files) {
        expect(
          File('assets/audio/neon_protocol/$file').existsSync(),
          isTrue,
          reason: file,
        );
      }
    });
  });

  group('loading', () {
    test('waits for unlock, then takes each sound once', () async {
      audio.onEvent(_event(GameEventType.doorOpened));
      await pumpEventQueue();
      expect(player.loads, isEmpty);

      await unlock();
      await unlock();
      expect(player.loads, unorderedEquals(GameSound.values));
    });

    test('a later unlock retries only what failed', () async {
      player.missing.addAll([GameSound.door, GameSound.spray]);
      await unlock();
      player
        ..loads.clear()
        ..missing.clear();
      await unlock();
      expect(player.loads, [GameSound.door, GameSound.spray]);
      audio.onEvent(_event(GameEventType.doorOpened));
      expect(player.playedSounds, [GameSound.door]);
    });

    test('a sound asked for too early is skipped, not queued', () async {
      player.download = Completer();
      await unlock();
      audio.onEvent(_event(GameEventType.doorOpened));
      player.download!.complete();
      await pumpEventQueue();
      expect(player.played, isEmpty);

      audio.onEvent(_event(GameEventType.doorOpened));
      expect(player.playedSounds, [GameSound.door]);
    });
  });

  group('effects', () {
    test('follow the volume, and stay silent at 0', () async {
      await unlock();
      expect(loudnessOf(GameEventType.doorOpened), 0.8 * GameSound.door.level);
      audio.volume = 0.4;
      expect(loudnessOf(GameEventType.doorOpened), 0.4 * GameSound.door.level);

      player.played.clear();
      audio.volume = 0;
      waitALittle();
      GameEventType.values.map(_event).forEach(audio.onEvent);
      expect(player.played, isEmpty);
    });

    test('repeat after 40 ms at the soonest, each on its own', () async {
      await unlock();
      void openDoor() => audio.onEvent(_event(GameEventType.doorOpened));
      openDoor();
      time += const Duration(milliseconds: 39);
      openDoor();
      audio.onEvent(_event(GameEventType.ballTaken));
      time += const Duration(milliseconds: 1);
      openDoor();
      expect(player.playedSounds, [
        GameSound.door,
        GameSound.ballTaken,
        GameSound.door,
      ]);
    });

    test('none is as loud as the volume allows', () {
      for (final sound in GameSound.values) {
        expect(sound.level, inExclusiveRange(0, 1), reason: sound.name);
      }
    });

    test('fade with the square of the distance', () async {
      await unlock();
      const type = GameEventType.doorOpened;
      final near = loudnessOf(type);
      expect(near, 0.8 * GameSound.door.level);
      expect(loudnessOf(type, distance: 4), closeTo(near / 2, 1e-9));
      expect(loudnessOf(type, distance: 12), closeTo(near / 10, 1e-9));
    });

    test('a whistle, a shout and the bell carry farther', () async {
      await unlock();
      for (final type in [
        GameEventType.whistleBlown,
        GameEventType.shouted,
        GameEventType.alarmRang,
      ]) {
        final near = loudnessOf(type);
        time += const Duration(seconds: 2);
        final far = loudnessOf(type, distance: 10);
        time += const Duration(seconds: 2);
        expect(far, closeTo(near / 2, 1e-9), reason: type.name);
      }
    });

    test('footsteps vary, and never exceed their level', () async {
      await unlock();
      for (final hunter in HunterProfile.values) {
        final loudest =
            0.8 *
            soundFor(_event(GameEventType.footstep, hunter: hunter))!.level;
        final steps = [
          for (var i = 0; i < 20; i++)
            loudnessOf(GameEventType.footstep, hunter: hunter),
        ];
        expect(steps.toSet().length, greaterThan(10), reason: hunter.fullName);
        expect(steps, everyElement(inInclusiveRange(loudest * 0.7, loudest)));
      }
    });

    test('a step at a walk is softer than one at a run', () async {
      await unlock();
      audio = GameAudio(player: player, random: _NoVariation(), now: () => time)
        ..volume = 0.8;
      await unlock();
      for (final type in [GameEventType.footstep, GameEventType.ownFootstep]) {
        final running = loudnessOf(type);
        final walking = loudnessOf(type, weight: 0.5);
        expect(walking, closeTo(running / 2, 1e-9), reason: type.name);
      }
    });

    test('a sound to the right is heard on the right', () async {
      await unlock();
      expect(heardAt(math.pi / 2).balance, closeTo(0.8, 1e-9));
      expect(heardAt(-math.pi / 2).balance, closeTo(-0.8, 1e-9));
      expect(heardAt(0).balance, closeTo(0, 1e-9));
      expect(heardAt(math.pi).balance, closeTo(0, 1e-9));
    });

    test('a sound where the listener stands is in the middle', () async {
      await unlock();
      expect(heardAt(math.pi / 2, distance: 0).balance, 0);
      expect(heardAt(math.pi / 2, distance: 1).balance, closeTo(0.8, 1e-9));
    });

    test('a sound half a cell to the right is half as far to the '
        'right', () async {
      await unlock();
      expect(heardAt(math.pi / 2, distance: 0.5).balance, closeTo(0.4, 1e-9));
    });

    test('a cue is in the middle, wherever it comes from', () async {
      await unlock();
      final cue = heardAt(math.pi / 2, type: GameEventType.chased);
      expect(cue.balance, 0);
    });

    test('the staff step in hard shoes and the rivals in trainers', () async {
      await unlock();
      for (final hunter in HunterProfile.values) {
        waitALittle();
        audio.onEvent(_event(GameEventType.footstep, hunter: hunter));
        expect(
          player.playedSounds.last,
          hunter.isStaff ? GameSound.staffStep : GameSound.rivalStep,
          reason: hunter.fullName,
        );
      }
    });

    test('the player’s own step is the softest, and in the middle', () async {
      await unlock();
      final step = heardAt(
        math.pi / 2,
        distance: 0,
        type: GameEventType.ownFootstep,
      );
      expect(step.sound, GameSound.ownStep);
      expect(step.balance, 0);
      expect(
        GameSound.ownStep.level,
        lessThan(
          math.min(GameSound.staffStep.level, GameSound.rivalStep.level),
        ),
      );
    });

    test('nobody’s step drowns out another’s at the same moment', () async {
      await unlock();
      void allStep() {
        audio.onEvent(_event(GameEventType.ownFootstep));
        for (final hunter in [HunterProfile.stroud, HunterProfile.slink]) {
          audio.onEvent(_event(GameEventType.footstep, hunter: hunter));
        }
      }

      allStep();
      allStep();
      expect(player.playedSounds, [
        GameSound.ownStep,
        GameSound.staffStep,
        GameSound.rivalStep,
      ]);
    });

    test('being noticed, chased and in the clear each have a sound', () async {
      await unlock();
      [
        GameEventType.noticed,
        GameEventType.chased,
        GameEventType.allClear,
      ].map(_event).forEach(audio.onEvent);
      expect(player.playedSounds, [
        GameSound.noticed,
        GameSound.chased,
        GameSound.allClear,
      ]);
    });

    test('a cue is as loud far off as close by', () async {
      await unlock();
      expect(
        loudnessOf(GameEventType.noticed, distance: 40),
        0.8 * GameSound.noticed.level,
      );
    });

    test('a pack giving chase shouts once in two seconds', () async {
      await unlock();
      void shout(HunterProfile rival) =>
          audio.onEvent(_event(GameEventType.chaseBegan, hunter: rival));
      shout(HunterProfile.moose);
      time += const Duration(seconds: 1);
      shout(HunterProfile.stub);
      expect(player.playedSounds, [GameSound.shout]);

      time += const Duration(seconds: 2);
      shout(HunterProfile.slink);
      expect(player.playedSounds, [GameSound.shout, GameSound.shout]);
    });

    test('a shout close by is heard over one far off', () async {
      await unlock();
      void shout(HunterProfile rival, {required double cellsAway}) =>
          audio.onEvent(
            _event(
              GameEventType.chaseBegan,
              at: _here + Vector2(cellsAway, 0),
              hunter: rival,
            ),
            heardFrom: _here,
          );
      shout(HunterProfile.slink, cellsAway: 15);
      time += const Duration(seconds: 1);
      shout(HunterProfile.moose, cellsAway: 1);
      time += const Duration(milliseconds: 500);
      shout(HunterProfile.stub, cellsAway: 7);
      expect(player.playedSounds, [GameSound.shout, GameSound.shout]);
      expect(
        player.played.last.volume,
        greaterThan(3 * player.played.first.volume),
      );
    });

    test('a detention is whistled, a second after the whistle that saw '
        'him', () async {
      await unlock();
      audio.onEvent(_event(GameEventType.whistleBlown));
      time += const Duration(seconds: 1);
      audio.onEvent(_event(GameEventType.detentionGiven));
      expect(player.playedSounds, [GameSound.whistle, GameSound.whistle]);
    });

    test('a cue does not repeat within two seconds', () async {
      await unlock();
      void notice() => audio.onEvent(_event(GameEventType.noticed));
      notice();
      time += const Duration(seconds: 1);
      notice();
      expect(player.playedSounds, [GameSound.noticed]);

      time += const Duration(seconds: 2);
      notice();
      expect(player.playedSounds, [GameSound.noticed, GameSound.noticed]);
    });

    test('nothing plays behind them', () async {
      await unlock();
      expect(player.played, isEmpty);
    });
  });

  test('once disposed, nothing sounds any more', () async {
    player.download = Completer();
    await unlock();
    await audio.dispose();
    expect(player.disposals, 1);
    player.download!.complete();
    await pumpEventQueue();
    audio
      ..unlock()
      ..onEvent(_event(GameEventType.doorOpened));
    expect(player.played, isEmpty);
    expect(player.loads, hasLength(GameSound.values.length));
  });

  for (final failsAtOnce in [true, false]) {
    final manner = failsAtOnce ? 'at once' : 'later';
    for (final broken in [
      BrokenSoundPlayer(failsAtOnce: failsAtOnce),
      RefusingSoundPlayer(failsAtOnce: failsAtOnce),
    ]) {
      test('a ${broken.runtimeType} failing $manner does no harm', () async {
        final audio = GameAudio(player: broken, now: () => time)
          ..volume = 0.5
          ..unlock();
        await pumpEventQueue();
        for (final type in GameEventType.values) {
          audio.onEvent(_event(type));
        }
        await pumpEventQueue();
        await expectLater(audio.dispose(), completes);
        expect(broken.calls, greaterThan(0));
      });
    }
  }
}

class _NoVariation implements math.Random {
  @override
  double nextDouble() => 0;

  @override
  bool nextBool() => false;

  @override
  int nextInt(int max) => 0;
}
