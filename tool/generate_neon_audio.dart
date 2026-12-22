import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

/// Synthesises the sounds of Neon Protocol. Run from the project's root:
/// `dart run tool/generate_neon_audio.dart`
void main() {
  final folder = Directory('assets/audio/neon_protocol')
    ..createSync(recursive: true);
  var total = 0;
  for (final sound in GameSound.values) {
    final wav = renderSound(sound);
    File('${folder.path}/${sound.file}').writeAsBytesSync(wav);
    total += wav.length;
  }
  stdout.writeln('${GameSound.values.length} files, $total bytes');
}

Uint8List renderSound(GameSound sound) {
  final recipe = _recipeFor(sound);
  final samples = _sample(recipe);
  if (!recipe.loops) _smoothEnds(samples);
  _setPeak(samples, recipe.peak);
  return _encodeWav(samples);
}

typedef _Recipe = ({double seconds, double peak, bool loops, _Wave wave});

_Recipe _recipeFor(GameSound sound) => switch (sound) {
  GameSound.pulseShot => _once(0.22, 0.55, _pulseShot()),
  GameSound.repeaterShot => _once(0.1, 0.45, _repeaterShot()),
  GameSound.lanceShot => _once(0.55, 0.8, _lanceShot()),
  GameSound.emptyClip => _once(0.1, 0.4, _emptyClip()),
  GameSound.reload => _once(0.4, 0.45, _reload()),
  GameSound.wallHit => _once(0.14, 0.3, _wallHit()),
  GameSound.enemyHit => _once(0.2, 0.5, _enemyHit()),
  GameSound.enemyDestroyed => _once(0.7, 0.8, _enemyDestroyed()),
  GameSound.enemyAlert => _once(0.32, 0.45, _enemyAlert()),
  GameSound.boltShot => _once(0.25, 0.45, _boltShot()),
  GameSound.playerHurt => _once(0.3, 0.7, _playerHurt()),
  GameSound.pickup => _once(0.25, 0.45, _pickup()),
  GameSound.cell => _once(0.35, 0.5, _cell()),
  GameSound.door => _once(0.45, 0.5, _door()),
  GameSound.charger => _once(0.5, 0.45, _charger()),
  GameSound.unlocked => _once(0.6, 0.55, _unlocked()),
  GameSound.missionComplete => _once(0.95, 0.6, _missionComplete()),
  GameSound.gameOver => _once(0.95, 0.6, _gameOver()),
  GameSound.ambience => (
    seconds: _ambienceSeconds,
    peak: 0.15,
    loops: true,
    wave: _ambience(),
  ),
};

_Recipe _once(double seconds, double peak, _Wave wave) =>
    (seconds: seconds, peak: peak, loops: false, wave: wave);

// Weapons

_Wave _pulseShot() =>
    _sine(_glide(from: 880, to: 230, settle: 0.05)) * _fading(0.07) +
    _sine(_steady(115)) * _swelling(0.006, 0.05) * _level(0.5) +
    _noise(seed: 1, centre: _level(1400)) * _fading(0.02) * _level(0.25);

_Wave _repeaterShot() =>
    _softSquare(_glide(from: 1500, to: 420, settle: 0.018)) * _fading(0.03) +
    _noise(seed: 2, centre: _level(4200)) * _fading(0.006) * _level(0.35);

_Wave _lanceShot() =>
    _sine(_glide(from: 340, to: 48, settle: 0.08)) * _fading(0.2) +
    _sine(_glide(from: 2400, to: 260, settle: 0.07)) *
        _fading(0.08) *
        _level(0.45) +
    _noise(seed: 3, centre: _falling(from: 3600, to: 300, settle: 0.12)) *
        _fading(0.13) *
        _level(0.6);

_Wave _emptyClip() {
  _Wave tick(int seed, double hz) =>
      _noise(seed: seed, centre: _level(hz), sharpness: 4) * _fading(0.005) +
      _sine(_steady(hz / 2)) * _fading(0.006) * _level(0.4);
  return tick(4, 2600) + tick(5, 1900).after(0.04) * _level(0.7);
}

_Wave _reload() {
  _Wave clack(int seed, double hz) =>
      _noise(seed: seed, centre: _level(hz), sharpness: 3) * _fading(0.012) +
      _sine(_steady(hz / 6)) * _fading(0.02) * _level(0.7);
  final slide =
      _noise(seed: 6, centre: _falling(from: 900, to: 2600, settle: 0.08)) *
      _swelling(0.05, 0.05);
  final recharge =
      _sine(_glide(from: 220, to: 660, settle: 0.12)) * _swelling(0.06, 0.09);
  return clack(7, 1500) +
      slide.after(0.05) * _level(0.7) +
      recharge.after(0.08) * _level(0.6) +
      clack(8, 2100).after(0.29);
}

// Hits

_Wave _wallHit() =>
    _noise(seed: 9, centre: _level(3400)) * _fading(0.018) +
    _bell(1850, 0.03) * _level(0.35);

_Wave _enemyHit() =>
    _bell(540, 0.06) +
    _noise(seed: 10, centre: _level(2400)) * _fading(0.012) * _level(0.6);

_Wave _enemyDestroyed() {
  final blast =
      _noise(seed: 11, centre: _falling(from: 3000, to: 180, settle: 0.12)) *
      _fading(0.2);
  final thump = _sine(_glide(from: 170, to: 42, settle: 0.06)) * _fading(0.16);
  final debris =
      _bell(920, 0.05).after(0.11) +
      _bell(1310, 0.04).after(0.2) +
      _bell(760, 0.05).after(0.29) +
      _bell(1120, 0.04).after(0.41);
  return blast + thump + debris * _level(0.22);
}

_Wave _playerHurt() =>
    _sine(_glide(from: 190, to: 62, settle: 0.05)) * _fading(0.1) +
    _softSquare(_steady(98)) * _swelling(0.004, 0.07) * _level(0.3) +
    _noise(seed: 12, centre: _level(700)) * _fading(0.04) * _level(0.6);

// Robots

_Wave _enemyAlert() {
  _Wave beep(double hz) =>
      _softSquare(_steady(hz)) * _swelling(0.006, 0.07) * _level(0.8) +
      _sine(_steady(hz * 2)) * _swelling(0.006, 0.05) * _level(0.2);
  return beep(494) + beep(698).after(0.13);
}

_Wave _boltShot() =>
    _sine(_warbling(_glide(from: 740, to: 250, settle: 0.09), hz: 38)) *
    _swelling(0.004, 0.08);

// Rewards

const double _a3 = 220;
const double _d4 = 293.66;
const double _f4 = 349.23;
const double _a4 = 440;
const double _cSharp5 = 554.37;
const double _e5 = 659.26;
const double _a5 = 880;
const double _cSharp6 = 1108.73;
const double _e6 = 1318.51;

_Wave _pickup() => _arpeggio([_e5, _a5], every: 0.07, ringing: 0.07);

_Wave _cell() => _arpeggio([_a5, _cSharp6, _e6], every: 0.055, ringing: 0.09);

_Wave _unlocked() =>
    _arpeggio([_a4, _cSharp5, _e5, _a5], every: 0.09, ringing: 0.14);

_Wave _missionComplete() =>
    _arpeggio([_a4, _cSharp5, _e5], every: 0.11, ringing: 0.13) +
    (_note(_a3, 0.26) +
                _note(_a4, 0.24) +
                _note(_cSharp5, 0.24) +
                _note(_a5, 0.22))
            .after(0.33) *
        _level(0.7);

_Wave _gameOver() =>
    _arpeggio([_a4, _f4, _d4], every: 0.18, ringing: 0.17) +
    (_note(_a3, 0.17) + _sine(_steady(_a3 / 2)) * _swelling(0.02, 0.17)).after(
      0.54,
    );

// Surroundings

_Wave _door() =>
    _noise(seed: 13, centre: _falling(from: 350, to: 1300, settle: 0.15)) *
        _swelling(0.06, 0.13) +
    _softSquare(_glide(from: 70, to: 130, settle: 0.12)) *
        _swelling(0.04, 0.12) *
        _level(0.35);

_Wave _charger() =>
    _sine(_warbling(_glide(from: 180, to: 880, settle: 0.25), hz: 18)) *
        _swelling(0.05, 0.22) +
    _sine(_glide(from: 360, to: 1760, settle: 0.25)) *
        _swelling(0.1, 0.16) *
        _level(0.25);

const double _ambienceSeconds = 6;

/// Each tone fits a whole number of cycles in the loop, so that its end meets
/// its start.
_Wave _ambience() {
  double fitted(int cycles) => cycles / _ambienceSeconds;
  double breath(double t) =>
      (1 - math.cos(2 * math.pi * t / _ambienceSeconds)) / 2;
  final hum =
      _sine(_steady(fitted(330))) * _level(0.7) +
      _sine(_steady(fitted(331))) * _level(0.4) +
      _sine(_steady(fitted(660))) * _level(0.5) +
      _sine(_steady(fitted(991))) * _level(0.35) +
      _sine(_steady(fitted(1320))) * _level(0.2);
  final air = _noise(seed: 14, centre: _level(520)) * breath * _level(0.35);
  return hum + air;
}

// Notes

_Wave _arpeggio(
  List<double> notes, {
  required double every,
  required double ringing,
}) => [
  for (final (index, hz) in notes.indexed)
    _note(hz, ringing).after(index * every),
].reduce((melody, note) => melody + note);

_Wave _note(double hz, double ringing) =>
    _sine(_steady(hz)) * _swelling(0.005, ringing) +
    _sine(_steady(hz * 2)) * _swelling(0.004, ringing / 2) * _level(0.3) +
    _sine(_steady(hz * 3)) * _swelling(0.003, ringing / 3) * _level(0.12);

/// Metal rings at frequencies that share no root.
_Wave _bell(double hz, double ringing) =>
    _sine(_steady(hz)) * _fading(ringing) +
    _sine(_steady(hz * 2.76)) * _fading(ringing * 0.7) * _level(0.6) +
    _sine(_steady(hz * 4.07)) * _fading(ringing * 0.45) * _level(0.35);

// Building blocks: a wave gives a value for a time in seconds.

typedef _Wave = double Function(double t);

extension on _Wave {
  _Wave operator +(_Wave other) =>
      (t) => this(t) + other(t);

  _Wave operator *(_Wave other) =>
      (t) => this(t) * other(t);

  _Wave after(double delay) =>
      (t) => t < delay ? 0 : this(t - delay);
}

_Wave _level(double value) =>
    (_) => value;

_Wave _fading(double seconds) =>
    (t) => math.exp(-t / seconds);

_Wave _swelling(double rise, double fade) =>
    (t) => (1 - math.exp(-t / rise)) * math.exp(-t / fade);

_Wave _falling({
  required double from,
  required double to,
  required double settle,
}) =>
    (t) => to + (from - to) * math.exp(-t / settle);

_Wave _sine(_Wave cycles) =>
    (t) => math.sin(2 * math.pi * cycles(t));

/// Without the high overtones that make a true square wave harsh.
_Wave _softSquare(_Wave cycles) => (t) {
  final angle = 2 * math.pi * cycles(t);
  return math.sin(angle) +
      math.sin(3 * angle) * 0.25 +
      math.sin(5 * angle) * 0.08;
};

_Wave _steady(double hz) =>
    (t) => hz * t;

/// The cycles completed while the pitch moves from one frequency to another.
_Wave _glide({
  required double from,
  required double to,
  required double settle,
}) =>
    (t) => to * t + (from - to) * settle * (1 - math.exp(-t / settle));

_Wave _warbling(_Wave cycles, {required double hz}) =>
    (t) => cycles(t) + 0.35 * math.sin(2 * math.pi * hz * t);

/// White noise through a band-pass filter. Each call moves the filter on by
/// one sample, so a wave made from it can be sampled once, in order.
_Wave _noise({
  required int seed,
  required _Wave centre,
  double sharpness = 1,
}) {
  final random = math.Random(seed);
  var low = 0.0;
  var band = 0.0;
  return (t) {
    final step = 2 * math.sin(math.pi * centre(t) / _sampleRate);
    final white = random.nextDouble() * 2 - 1;
    low += step * band;
    return band += step * (white - low - band / sharpness);
  };
}

// Samples

const int _sampleRate = 22050;

Float64List _sample(_Recipe recipe) {
  final samples = Float64List((recipe.seconds * _sampleRate).round());
  for (var i = 0; i < samples.length; i++) {
    samples[i] = recipe.wave(i / _sampleRate);
  }
  return samples;
}

/// A sound that starts or stops away from zero clicks.
void _smoothEnds(Float64List samples) {
  const fadeIn = _sampleRate ~/ 1000;
  const fadeOut = _sampleRate ~/ 50;
  for (var i = 0; i < fadeIn; i++) {
    samples[i] *= _easing(i / fadeIn);
  }
  for (var i = 0; i < fadeOut; i++) {
    samples[samples.length - 1 - i] *= _easing(i / fadeOut);
  }
}

double _easing(double progress) => (1 - math.cos(math.pi * progress)) / 2;

void _setPeak(Float64List samples, double peak) {
  final loudest = samples.fold<double>(
    0,
    (loudest, sample) => math.max(loudest, sample.abs()),
  );
  for (var i = 0; i < samples.length; i++) {
    samples[i] *= peak / loudest;
  }
}

Uint8List _encodeWav(Float64List samples) {
  const headerBytes = 44;
  const bytesPerSample = 2;
  final dataBytes = samples.length * bytesPerSample;
  final wav = ByteData(headerBytes + dataBytes);
  void tag(int at, String text) {
    for (final (index, unit) in text.codeUnits.indexed) {
      wav.setUint8(at + index, unit);
    }
  }

  void word(int at, int value) => wav.setUint16(at, value, Endian.little);
  void long(int at, int value) => wav.setUint32(at, value, Endian.little);

  tag(0, 'RIFF');
  long(4, headerBytes - 8 + dataBytes);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  long(16, 16);
  word(20, 1); // PCM
  word(22, 1); // Mono
  long(24, _sampleRate);
  long(28, _sampleRate * bytesPerSample);
  word(32, bytesPerSample);
  word(34, bytesPerSample * 8);
  tag(36, 'data');
  long(40, dataBytes);
  for (final (index, sample) in samples.indexed) {
    wav.setInt16(
      headerBytes + index * bytesPerSample,
      (sample * 32767).round(),
      Endian.little,
    );
  }
  return wav.buffer.asUint8List();
}
