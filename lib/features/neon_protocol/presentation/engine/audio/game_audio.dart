import 'dart:async';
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
  final Set<GameSound> _loaded = {};
  final Map<GameSound, Duration> _lastPlayed = {};
  double _volume = 1;
  bool _isUnlocked = false;
  bool _isPaused = false;
  bool _isDisposed = false;

  double get volume => _volume;

  /// From 0 to 1.
  set volume(double volume) {
    if (volume == _volume) return;
    _volume = volume;
    _updateAmbience();
  }

  /// Browsers allow sound only once the player has pressed something.
  void unlock() {
    if (_isUnlocked) return;
    _isUnlocked = true;
    for (final sound in GameSound.values) {
      unawaited(_load(sound));
    }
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
    if (!isLoaded || _isDisposed) return;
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

class FlameSoundPlayer implements SoundPlayer {
  static const Duration _betweenPlayers = Duration(milliseconds: 20);

  final Map<GameSound, _Effect> _effects = {};
  Future<void> _lastTurn = Future.value();
  AudioPlayer? _loop;
  bool _isLooping = false;
  bool _isDisposed = false;

  @override
  Future<void> load(GameSound sound) async {
    final file = 'neon_protocol/${sound.file}';
    // A player whose file fails to load cannot be released, so a blocked file
    // has to fail here, before it has one.
    await FlameAudio.audioCache.load(file);
    await _takeTurn();
    if (_isDisposed) return;
    await (sound == GameSound.ambience
        ? _loadLoop(file)
        : _loadEffect(sound, file));
  }

  @override
  Future<void> play(GameSound sound, double volume) async =>
      _effects[sound]?.play(volume);

  @override
  Future<void> startLoop(GameSound sound, double volume) async {
    final loop = _loop;
    if (loop == null) return;
    if (_isLooping) return loop.setVolume(volume);
    _isLooping = true;
    await Future.wait([loop.setVolume(volume), loop.resume()]);
  }

  @override
  Future<void> stopLoop() async {
    _isLooping = false;
    await _loop?.pause();
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await Future.wait([
      ?_loop?.dispose(),
      for (final effect in _effects.values) effect.dispose(),
    ]);
  }

  /// Browsers are slow to make a player: all at once would drop frames.
  Future<void> _takeTurn() =>
      _lastTurn = _lastTurn.then((_) => Future.delayed(_betweenPlayers));

  /// Not `FlameAudio.loop`, which gives no hold on a player that the browser
  /// refuses to start, so that it could never be released.
  Future<void> _loadLoop(String file) async {
    final loop = _loop = AudioPlayer()
      ..audioCache = FlameAudio.audioCache
      ..positionUpdater = null;
    await loop.setReleaseMode(ReleaseMode.loop);
    await loop.setSource(AssetSource(file));
  }

  Future<void> _loadEffect(GameSound sound, String file) async {
    final pool = await FlameAudio.createPool(
      file,
      maxPlayers: _Effect.mostPlayers,
    );
    if (_isDisposed) return pool.dispose();
    _effects[sound] = _Effect(pool);
  }
}

class _Effect {
  _Effect(this._pool);

  static const int mostPlayers = 4;

  final AudioPool _pool;
  bool _isStarting = false;
  bool _isDisposed = false;

  /// Beyond its limit the pool would make players that it never releases.
  bool get _isBusy =>
      _isStarting ||
      // The pool has no public count of its busy players.
      // ignore: invalid_use_of_visible_for_testing_member
      _pool.currentPlayers.length >= mostPlayers;

  Future<void> play(double volume) async {
    if (_isBusy) return;
    _isStarting = true;
    try {
      await _pool.start(volume: volume);
    } finally {
      _isStarting = false;
      if (_isDisposed) await _pool.dispose();
    }
  }

  Future<void> dispose() {
    _isDisposed = true;
    return _pool.dispose();
  }
}
