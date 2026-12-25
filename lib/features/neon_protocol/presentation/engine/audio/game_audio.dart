import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:vector_math/vector_math.dart';

/// Every method may fail: browsers block sound for many reasons.
abstract interface class SoundPlayer {
  Future<void> load(GameSound sound);

  /// The [balance] runs from -1, all on the left, to 1, all on the right.
  Future<void> play(
    GameSound sound,
    double volume, {
    double balance = 0,
  });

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
  static const Duration _shortestCueRepeat = Duration(seconds: 2);
  static const double _cellsToHalfVolume = 6;
  static const double _mostVariation = 0.25;
  static const double _mostBalance = 0.8;
  static const double _ownFootstepLoudness = 0.5;

  /// Closer than this, a sound draws in to the middle.
  static const double _cellsToFullBalance = 1;

  static const Set<GameSound> _varied = {
    GameSound.footstep,
    GameSound.footstepLow,
    GameSound.footstepStub,
    GameSound.footstepSlink,
    GameSound.ballBounce,
  };

  /// These tell the player how he stands, and come from nowhere in the school.
  static const Set<GameSound> _cues = {
    GameSound.noticed,
    GameSound.chased,
    GameSound.allClear,
  };

  final SoundPlayer _player;
  final math.Random _random;
  final Duration Function() _now;
  final Set<GameSound> _requested = {};
  final Set<GameSound> _loaded = {};
  final Map<_Source, Duration> _lastPlayed = {};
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

  /// The [bearing] is in radians clockwise from where the listener looks.
  void onEvent(GameEvent event, {Vector2? heardFrom, double bearing = 0}) {
    final sound = soundFor(event);
    if (sound == null) return;
    if (_cues.contains(sound)) return play(sound);
    if (event.type == GameEventType.ownFootstep) {
      return play(sound, loudness: _ownFootstepLoudness);
    }
    final distance = heardFrom?.distanceTo(event.position) ?? 0;
    play(
      sound,
      loudness: 1 / (1 + distance / _cellsToHalfVolume),
      balance:
          math.sin(bearing) *
          _mostBalance *
          math.min(1, distance / _cellsToFullBalance),
      walker: event.type == GameEventType.footstep ? event.hunter : null,
    );
  }

  /// The steps of one [walker] never hold up those of another.
  void play(
    GameSound sound, {
    double loudness = 1,
    double balance = 0,
    HunterProfile? walker,
  }) {
    final source = (sound: sound, walker: walker);
    if (_volume == 0 || !_loaded.contains(sound) || _isTooSoon(source)) return;
    _lastPlayed[source] = _now();
    final variation = _varied.contains(sound)
        ? 1 - _random.nextDouble() * _mostVariation
        : 1;
    unawaited(
      _succeeds(
        () => _player.play(
          sound,
          _volume * loudness * variation,
          balance: balance,
        ),
      ),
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

  bool _isTooSoon(_Source source) {
    final lastPlayed = _lastPlayed[source];
    final shortest = _cues.contains(source.sound)
        ? _shortestCueRepeat
        : _shortestRepeat;
    return lastPlayed != null && _now() - lastPlayed < shortest;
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

typedef _Source = ({GameSound sound, HunterProfile? walker});

/// Makes all its players while loading: each costs the browser an audio context
/// and a few milliseconds, too much to spend while playing.
class FlameSoundPlayer implements SoundPlayer {
  static const Duration _betweenPlayers = Duration(milliseconds: 20);

  /// The player and Mr Stroud share a footstep, and a ball can bounce again
  /// before its last bounce has died away.
  static const Map<GameSound, int> _overlapping = {
    GameSound.footstep: 2,
    GameSound.ballBounce: 2,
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
      final count = _overlapping[sound] ?? 1;
      _effects[sound] = _Effect(
        await _makePlayers(file, count, ReleaseMode.stop),
      );
    }
  }

  @override
  Future<void> play(
    GameSound sound,
    double volume, {
    double balance = 0,
  }) async => _effects[sound]?.play((volume: volume, balance: balance));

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

typedef _Mix = ({double volume, double balance});

class _Effect {
  _Effect(List<AudioPlayer> players)
    : _voices = Queue.of(players.map(_Voice.new));

  /// The one that started longest ago comes first.
  final Queue<_Voice> _voices;

  Future<void> play(_Mix mix) {
    final voice = _voices.removeFirst();
    _voices.add(voice);
    return voice.play(mix);
  }
}

class _Voice {
  _Voice(this._player);

  /// Safari leaves a start without a recent press unanswered for ever.
  static const Duration _patience = Duration(seconds: 1);

  final AudioPlayer _player;
  bool _isStarting = false;

  Future<void> play(_Mix mix) async {
    if (_isStarting) return;
    _isStarting = true;
    try {
      await _startOver(mix).timeout(_patience, onTimeout: _mute);
    } finally {
      _isStarting = false;
    }
  }

  /// The start may still go ahead, long after what it was for.
  Future<void> _mute() => _player.setVolume(0);

  /// Some browsers refuse a balance, and play all the same.
  Future<void> _startOver(_Mix mix) async {
    await _player.stop();
    await _player.setVolume(mix.volume);
    await GameAudio._succeeds(() => _player.setBalance(mix.balance));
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
