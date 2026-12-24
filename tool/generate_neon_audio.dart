import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

/// Synthesises the sounds of the game. Run from the project's root:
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
  GameSound.footstep => _once(0.22, 0.5, _footstep()),
  GameSound.cane => _once(0.2, 0.55, _cane()),
  GameSound.ballThrow => _once(0.25, 0.35, _ballThrow()),
  GameSound.ballBounce => _once(0.3, 0.6, _ballBounce()),
  GameSound.ballTaken => _once(0.18, 0.35, _ballTaken()),
  GameSound.itemTaken => _once(0.4, 0.4, _itemTaken()),
  GameSound.exitOpened => _once(0.6, 0.45, _exitOpened()),
  GameSound.door => _once(0.6, 0.5, _door()),
  GameSound.hide => _once(0.4, 0.45, _hide()),
  GameSound.suspicion => _once(0.7, 0.5, _suspicion()),
  GameSound.whistle => _once(0.7, 0.45, _whistle()),
  GameSound.shout => _once(0.5, 0.5, _shout()),
  GameSound.caught => _once(0.95, 0.6, _caught()),
  GameSound.escaped => _once(1.2, 0.5, _escaped()),
  GameSound.ambience => (
    seconds: _ambienceSeconds,
    peak: 0.12,
    loops: true,
    wave: _ambience(),
  ),
};

_Recipe _once(double seconds, double peak, _Wave wave) =>
    (seconds: seconds, peak: peak, loops: false, wave: wave);

// Movement

_Wave _footstep() {
  final heel =
      _sine(_glide(from: 130, to: 62, settle: 0.02)) * _fading(0.035) +
      _noise(seed: 1, centre: _level(900)) * _fading(0.012) * _level(0.5);
  final sole = _noise(seed: 2, centre: _level(1700)) * _swelling(0.01, 0.025);
  return heel + sole.after(0.055) * _level(0.35);
}

/// Wood on a hard floor, a moment after the foot.
_Wave _cane() =>
    (_bell(1180, 0.018) * _level(0.7) +
            _noise(seed: 14, centre: _level(2600), sharpness: 2) *
                _fading(0.006))
        .after(0.07);

_Wave _door() {
  final latch =
      _noise(seed: 3, centre: _level(2300), sharpness: 3) * _fading(0.012);
  final creak =
      _softSquare(_warbling(_glide(from: 210, to: 340, settle: 0.2), hz: 13)) *
      _swelling(0.08, 0.14);
  final swing = _noise(seed: 4, centre: _level(420)) * _swelling(0.1, 0.16);
  return latch + creak.after(0.06) * _level(0.22) + swing.after(0.04);
}

_Wave _hide() =>
    _bell(310, 0.05) * _level(0.4) +
    _noise(seed: 5, centre: _level(1200)) * _fading(0.03) +
    _sine(_glide(from: 120, to: 70, settle: 0.03)).after(0.16) *
        _fading(0.12) *
        _level(0.8);

// Things

_Wave _ballThrow() =>
    _noise(seed: 6, centre: _falling(from: 1500, to: 500, settle: 0.09)) *
    _swelling(0.03, 0.06);

_Wave _ballBounce() =>
    _sine(_glide(from: 260, to: 118, settle: 0.025)) * _fading(0.07) +
    _bell(610, 0.03) * _level(0.18) +
    _noise(seed: 7, centre: _level(1400)) * _fading(0.01) * _level(0.4);

_Wave _ballTaken() =>
    _sine(_glide(from: 170, to: 210, settle: 0.03)) * _swelling(0.005, 0.04) +
    _noise(seed: 8, centre: _level(800)) * _fading(0.02) * _level(0.5);

const double _d4 = 293.66;
const double _g4 = 392;
const double _a4 = 440;
const double _d5 = 587.33;
const double _fSharp5 = 739.99;

_Wave _itemTaken() => _arpeggio([_a4, _d5], every: 0.09, ringing: 0.1);

_Wave _exitOpened() => _arpeggio([_d4, _a4, _d5], every: 0.11, ringing: 0.15);

// Voices

/// A pea whistle, which trills.
_Wave _whistle() =>
    _sine(_warbling(_steady(2850), hz: 38)) * _swelling(0.01, 0.45) +
    _noise(seed: 12, centre: _level(3200)) * _swelling(0.01, 0.3) * _level(0.3);

_Wave _shout() =>
    _softSquare(_glide(from: 360, to: 230, settle: 0.12)) *
        _swelling(0.02, 0.16) +
    _noise(seed: 13, centre: _falling(from: 1400, to: 800, settle: 0.1)) *
        _swelling(0.02, 0.1) *
        _level(0.6);

// Endings

_Wave _suspicion() =>
    (_sine(_steady(_d4 / 2)) + _sine(_steady(_d4 / 2 * 1.059)) * _level(0.8)) *
    _swelling(0.09, 0.2);

_Wave _caught() =>
    (_sine(_glide(from: 98, to: 55, settle: 0.25)) +
            _sine(_glide(from: 104, to: 58, settle: 0.25)) * _level(0.8)) *
        _swelling(0.01, 0.3) +
    _noise(seed: 9, centre: _level(240)) * _swelling(0.01, 0.15) * _level(0.5);

_Wave _escaped() =>
    _arpeggio([_d4, _g4, _a4, _d5, _fSharp5], every: 0.14, ringing: 0.24);

// Surroundings

const double _ambienceSeconds = 6;

/// Fades to nothing at both ends of the loop, so that they meet unheard.
_Wave _ambience() {
  double gust(double t) =>
      (1 - math.cos(2 * math.pi * t / _ambienceSeconds)) / 2;
  final wind = _noise(seed: 10, centre: _level(420));
  final leaves = _noise(seed: 11, centre: _level(2600)) * _level(0.25);
  return (wind + leaves) * gust;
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
