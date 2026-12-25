import 'dart:async';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

typedef PlayedSound = ({
  GameSound sound,
  double volume,
  double balance,
});

class FakeSoundPlayer implements SoundPlayer {
  /// Loads wait for this when given.
  Completer<void>? download;
  final Set<GameSound> missing = {};

  final List<GameSound> loads = [];
  final List<PlayedSound> played = [];

  /// Null while no loop plays.
  double? loopVolume;
  int disposals = 0;

  List<GameSound> get playedSounds => [
    for (final sound in played) sound.sound,
  ];

  @override
  Future<void> load(GameSound sound) async {
    loads.add(sound);
    await download?.future;
    if (missing.contains(sound)) throw StateError('No such file');
  }

  @override
  Future<void> play(
    GameSound sound,
    double volume, {
    double balance = 0,
  }) async => played.add(
    (sound: sound, volume: volume, balance: balance),
  );

  @override
  Future<void> startLoop(GameSound sound, double volume) async =>
      loopVolume = volume;

  @override
  Future<void> stopLoop() async => loopVolume = null;

  @override
  Future<void> dispose() async {
    disposals++;
    loopVolume = null;
  }
}

/// Fails either at once or through the future, as browsers do both.
class BrokenSoundPlayer implements SoundPlayer {
  BrokenSoundPlayer({required this.failsAtOnce});

  final bool failsAtOnce;
  int calls = 0;

  Future<void> _fail() {
    calls++;
    final error = StateError('No sound here');
    return failsAtOnce ? throw error : Future.error(error);
  }

  @override
  Future<void> load(GameSound sound) => _fail();

  @override
  Future<void> play(
    GameSound sound,
    double volume, {
    double balance = 0,
  }) => _fail();

  @override
  Future<void> startLoop(GameSound sound, double volume) => _fail();

  @override
  Future<void> stopLoop() => _fail();

  @override
  Future<void> dispose() => _fail();
}

/// Loads well, then refuses to make a sound, like a browser that blocks play.
class RefusingSoundPlayer extends BrokenSoundPlayer {
  RefusingSoundPlayer({required super.failsAtOnce});

  @override
  Future<void> load(GameSound sound) async {}
}
