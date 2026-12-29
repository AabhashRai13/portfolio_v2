import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/sound_address_stub.dart'
    if (dart.library.js_interop) 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/sound_address_web.dart';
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
  static const Duration _shortestRepeatOfTheSeldom = Duration(seconds: 2);
  static const double _mostVariation = 0.25;
  static const double _mostBalance = 0.8;

  /// Closer than this, a sound draws in to the middle.
  static const double _cellsToFullBalance = 1;

  /// These tell the player how he stands, and come from nowhere in the school.
  static const Set<GameSound> _cues = {
    GameSound.noticed,
    GameSound.chased,
    GameSound.allClear,
  };

  /// Once says it: a pack that all shout as they join in is only a din.
  static const Set<GameSound> _seldom = {..._cues, GameSound.shout};

  final SoundPlayer _player;
  final math.Random _random;
  final Duration Function() _now;
  final Set<GameSound> _requested = {};
  final Set<GameSound> _loaded = {};
  final Map<_Source, _Hearing> _lastHeard = {};
  bool _isDisposed = false;

  /// From 0 to 1.
  double volume = 1;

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
    final distance = heardFrom?.distanceTo(event.position) ?? 0;
    play(
      sound,
      loudness: event.weight * _shareHeard(sound, distance),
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
    if (volume == 0 || !_loaded.contains(sound)) return;
    if (_isTooSoon(source, loudness)) return;
    _lastHeard[source] = (at: _now(), loudness: loudness);
    final variation = sound.takes > 1
        ? 1 - _random.nextDouble() * _mostVariation
        : 1;
    unawaited(
      _succeeds(
        () => _player.play(
          sound,
          volume * sound.level * loudness * variation,
          balance: balance,
        ),
      ),
    );
  }

  /// Falls away with the square of the distance, as sound does, so that what
  /// is far off stays in the background.
  static double _shareHeard(GameSound sound, double distance) {
    final relativeDistance = distance / sound.cellsToHalfVolume;
    return 1 / (1 + relativeDistance * relativeDistance);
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
  }

  /// What is seldom heard comes again sooner only when louder, so that a
  /// shout far off never holds up one close by.
  bool _isTooSoon(_Source source, double loudness) {
    final last = _lastHeard[source];
    if (last == null) return false;
    final since = _now() - last.at;
    if (since < _shortestRepeat) return true;
    return _seldom.contains(source.sound) &&
        since < _shortestRepeatOfTheSeldom &&
        loudness <= last.loudness;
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
typedef _Hearing = ({Duration at, double loudness});

/// Makes all its players while loading: each costs the browser an audio context
/// and a few milliseconds, too much to spend while playing.
class FlameSoundPlayer implements SoundPlayer {
  static const Duration _betweenPlayers = Duration(milliseconds: 20);

  /// Every player not yet released.
  final Set<AudioPlayer> _players = {};
  final Map<GameSound, _Effect> _effects = {};
  Future<void> _lastTurn = Future.value();
  bool _isDisposed = false;

  @override
  Future<void> load(GameSound sound) async {
    final files = sound.files.map(soundAddress).toList();
    await FlameAudio.audioCache.loadAll(files);
    _effects[sound] = _Effect(await _makePlayers(files));
  }

  @override
  Future<void> play(
    GameSound sound,
    double volume, {
    double balance = 0,
  }) async => _effects[sound]?.play((volume: volume, balance: balance));

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _release(_players.toList());
  }

  /// One for each file, so that the takes of a sound can also overlap.
  Future<List<AudioPlayer>> _makePlayers(List<String> files) async {
    final made = <AudioPlayer>[];
    try {
      for (final file in files) {
        await _takeTurn();
        if (_isDisposed) throw StateError('The game was left');
        final player = _newPlayer();
        made.add(player);
        await player.setReleaseMode(ReleaseMode.stop);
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

  /// The one that started longest ago comes first, which also takes the
  /// takes of a sound in turn.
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
