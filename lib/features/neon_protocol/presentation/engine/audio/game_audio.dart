import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:vector_math/vector_math.dart';

/// Every method may fail: browsers block sound for many reasons.
abstract interface class SoundPlayer {
  Future<void> load(GameSound sound);

  Future<void> play(GameSound sound, double volume);

  /// Only changes the volume if the loop is playing already.
  Future<void> startLoop(GameSound sound, double volume);

  Future<void> stopLoop();

  Future<void> dispose();
}

/// Decides what is heard and how loud. The game never notices sound that is
/// blocked, missing or failing.
class GameAudio {
  GameAudio({
    required SoundPlayer player,
    math.Random? random,
    Duration Function()? now,
  }) : _player = player,
       _random = random ?? math.Random(),
       _now = now ?? _runningClock();

  static const Duration _shortestRepeat = Duration(milliseconds: 40);
  static const double _cellsToHalfVolume = 6;
  static const double _mostVariation = 0.25;
  static const Set<GameSound> _varied = {
    GameSound.pulseShot,
    GameSound.repeaterShot,
    GameSound.wallHit,
    GameSound.enemyHit,
    GameSound.boltShot,
  };

  final SoundPlayer _player;
  final math.Random _random;
  final Duration Function() _now;
  final Set<GameSound> _requested = {};
  final Set<GameSound> _loaded = {};
  final Map<GameSound, Duration> _lastPlayed = {};
  double _volume = 1;
  bool _isPaused = false;
  bool _isDisposed = false;

  double get volume => _volume;

  /// From 0 to 1.
  set volume(double volume) {
    if (volume == _volume) return;
    _volume = volume;
    _updateAmbience();
  }

  /// Browsers allow sound only once the player has pressed something. Later
  /// calls retry what failed to load.
  void unlock() {
    if (_isDisposed) return;
    GameSound.values.where(_requested.add).forEach(_load);
  }

  void onEvent(GameEvent event, {Vector2? heardFrom}) {
    final sound = soundFor(event);
    if (sound == null) return;
    final distance = heardFrom?.distanceTo(event.position) ?? 0;
    play(sound, loudness: 1 / (1 + distance / _cellsToHalfVolume));
  }

  void play(GameSound sound, {double loudness = 1}) {
    if (_volume == 0 || !_loaded.contains(sound) || _isTooSoon(sound)) return;
    _lastPlayed[sound] = _now();
    final variation = _varied.contains(sound)
        ? 1 - _random.nextDouble() * _mostVariation
        : 1;
    unawaited(
      _succeeds(() => _player.play(sound, _volume * loudness * variation)),
    );
  }

  /// Quiets the ambience only: the last effects still ring out.
  void setPaused({required bool paused}) {
    if (paused == _isPaused) return;
    _isPaused = paused;
    _updateAmbience();
  }

  Future<void> dispose() async {
    _isDisposed = true;
    _loaded.clear();
    await _succeeds(_player.dispose);
  }

  Future<void> _load(GameSound sound) async {
    final isLoaded = await _succeeds(() => _player.load(sound));
    if (_isDisposed) return;
    if (!isLoaded) {
      _requested.remove(sound);
      return;
    }
    _loaded.add(sound);
    if (sound == GameSound.ambience) _updateAmbience();
  }

  bool _isTooSoon(GameSound sound) {
    final lastPlayed = _lastPlayed[sound];
    return lastPlayed != null && _now() - lastPlayed < _shortestRepeat;
  }

  void _updateAmbience() {
    if (!_loaded.contains(GameSound.ambience)) return;
    final isHeard = !_isPaused && _volume > 0;
    unawaited(
      _succeeds(
        isHeard
            ? () => _player.startLoop(GameSound.ambience, _volume)
            : _player.stopLoop,
      ),
    );
  }

  static Future<bool> _succeeds(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Object {
      return false;
    }
  }

  static Duration Function() _runningClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }
}

/// Makes all its players while loading: each costs the browser an audio context
/// and a few milliseconds, too much to spend in the middle of a fight.
class FlameSoundPlayer implements SoundPlayer {
  static const Duration _betweenPlayers = Duration(milliseconds: 20);
  static const Set<GameSound> _overlapping = {
    GameSound.pulseShot,
    GameSound.repeaterShot,
    GameSound.wallHit,
    GameSound.enemyHit,
  };

  /// Every player not yet released.
  final Set<AudioPlayer> _players = {};
  final Map<GameSound, _Effect> _effects = {};
  _Loop? _loop;
  Future<void> _lastTurn = Future.value();
  bool _isDisposed = false;

  @override
  Future<void> load(GameSound sound) async {
    final file = 'neon_protocol/${sound.file}';
    await FlameAudio.audioCache.load(file);
    if (sound == GameSound.ambience) {
      final [player] = await _makePlayers(file, 1, ReleaseMode.loop);
      _loop = _Loop(player);
    } else {
      final count = _overlapping.contains(sound) ? 2 : 1;
      _effects[sound] = _Effect(
        await _makePlayers(file, count, ReleaseMode.stop),
      );
    }
  }

  @override
  Future<void> play(GameSound sound, double volume) async =>
      _effects[sound]?.play(volume);

  @override
  Future<void> startLoop(GameSound sound, double volume) async =>
      _loop?.start(volume);

  @override
  Future<void> stopLoop() async => _loop?.stop();

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _release(_players.toList());
  }

  Future<List<AudioPlayer>> _makePlayers(
    String file,
    int count,
    ReleaseMode releaseMode,
  ) async {
    final made = <AudioPlayer>[];
    try {
      for (var i = 0; i < count; i++) {
        await _takeTurn();
        if (_isDisposed) throw StateError('The game was left');
        final player = _newPlayer();
        made.add(player);
        await player.setReleaseMode(releaseMode);
        await player.setSource(AssetSource(file));
      }
      return made;
    } on Object {
      await _release(made);
      rethrow;
    }
  }

  /// Made all at once, players would drop frames.
  Future<void> _takeTurn() =>
      _lastTurn = _lastTurn.then((_) => Future.delayed(_betweenPlayers));

  AudioPlayer _newPlayer() {
    final player = AudioPlayer()
      ..audioCache = FlameAudio.audioCache
      // The default one reads the position on every frame.
      ..positionUpdater = null;
    _players.add(player);
    return player;
  }

  Future<void> _release(List<AudioPlayer> players) => Future.wait([
    for (final player in players)
      if (_players.remove(player)) player.dispose(),
  ]);
}

class _Effect {
  _Effect(List<AudioPlayer> players)
    : _voices = Queue.of(players.map(_Voice.new));

  /// The one that started longest ago comes first.
  final Queue<_Voice> _voices;

  Future<void> play(double volume) {
    final voice = _voices.removeFirst();
    _voices.add(voice);
    return voice.play(volume);
  }
}

class _Voice {
  _Voice(this._player);

  /// Safari leaves a start without a recent press unanswered for ever.
  static const Duration _patience = Duration(seconds: 1);

  final AudioPlayer _player;
  bool _isStarting = false;

  Future<void> play(double volume) async {
    if (_isStarting) return;
    _isStarting = true;
    try {
      await _startOver(volume).timeout(_patience, onTimeout: _mute);
    } finally {
      _isStarting = false;
    }
  }

  /// The start may still go ahead, long after what it was for.
  Future<void> _mute() => _player.setVolume(0);

  Future<void> _startOver(double volume) async {
    await _player.stop();
    await _player.setVolume(volume);
    await _player.resume();
  }
}

class _Loop {
  _Loop(this._player);

  final AudioPlayer _player;
  bool _isWanted = false;

  Future<void> start(double volume) async {
    if (_isWanted) return _player.setVolume(volume);
    _isWanted = true;
    await Future.wait([_player.setVolume(volume), _player.resume()]);
    if (!_isWanted) await _player.pause();
  }

  /// Muted as well, since a start still pending can go ahead after the pause.
  Future<void> stop() async {
    _isWanted = false;
    await Future.wait([_player.setVolume(0), _player.pause()]);
  }
}
