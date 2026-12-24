import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

const _folder = 'assets/audio/neon_protocol';
const _headerBytes = 44;
const _fullScale = 32767;

void main() {
  final files = {
    for (final sound in GameSound.values)
      sound: File('$_folder/${sound.file}').readAsBytesSync(),
  };

  test('there is one file for every sound, together under 900 KB', () {
    final onDisk = Directory(_folder)
        .listSync()
        .map((entry) => entry.uri.pathSegments.last)
        .where((name) => name.endsWith('.wav'));
    expect(
      onDisk,
      unorderedEquals(GameSound.values.map((sound) => sound.file)),
    );
    final total = files.values.fold(0, (sum, bytes) => sum + bytes.length);
    expect(total, lessThan(900 * 1000));
  });

  test('every recording is credited to whoever made it', () {
    final credits = File('$_folder/CREDITS.md').readAsStringSync();
    expect(credits, contains('CC0'));
    for (final sound in GameSound.values) {
      final line = credits
          .split('\n')
          .singleWhere((line) => line.startsWith('| `${sound.file}`'));
      expect(line, contains('https://'), reason: sound.file);
    }
  });

  for (final MapEntry(key: sound, value: bytes) in files.entries) {
    group(sound.name, () {
      final samples = _samplesOf(bytes);

      test('is 16-bit mono at 22,050 Hz', () {
        final header = ByteData.sublistView(bytes, 0, _headerBytes);
        String tag(int at) => String.fromCharCodes(bytes, at, at + 4);
        int word(int at) => header.getUint16(at, Endian.little);
        int long(int at) => header.getUint32(at, Endian.little);
        expect(
          [tag(0), tag(8), tag(12), tag(36)],
          ['RIFF', 'WAVE', 'fmt ', 'data'],
        );
        expect(long(16), 16, reason: 'format size');
        expect(word(20), 1, reason: 'PCM');
        expect(word(22), 1, reason: 'channels');
        expect(long(24), 22050, reason: 'rate');
        expect(word(34), 16, reason: 'bits');
      });

      test('is audible and never clips', () {
        final peak = samples.map((sample) => sample.abs()).reduce(math.max);
        expect(peak, inInclusiveRange(_fullScale * 0.1, _fullScale * 0.9));
      });
    });
  }

  test('all but the ambience start and end in silence', () {
    for (final MapEntry(key: sound, value: bytes) in files.entries) {
      if (sound == GameSound.ambience) continue;
      final samples = _samplesOf(bytes);
      expect(samples.first.abs(), lessThan(_fullScale * 0.01));
      expect(samples.last.abs(), lessThan(_fullScale * 0.01));
    }
  });

  test('the ambience lasts 8 s and joins without a jump', () {
    final samples = _samplesOf(files[GameSound.ambience]!);
    expect(samples, hasLength(8 * 22050));
    var largestStep = 0;
    for (var i = 1; i < samples.length; i++) {
      largestStep = math.max(largestStep, (samples[i] - samples[i - 1]).abs());
    }
    expect(
      (samples.first - samples.last).abs(),
      lessThanOrEqualTo(largestStep),
    );
  });
}

Int16List _samplesOf(Uint8List bytes) =>
    Int16List.sublistView(bytes, _headerBytes);
