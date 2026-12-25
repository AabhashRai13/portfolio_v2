import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

const _folder = 'assets/audio/neon_protocol';
const _headerBytes = 44;
const _fullScale = 32767;
const _rate = 22050;

void main() {
  final files = {
    for (final sound in GameSound.values)
      for (final file in sound.files)
        file: File('$_folder/$file').readAsBytesSync(),
  };

  test('there is one file for every take, together under 800 KB', () {
    final onDisk = Directory(_folder)
        .listSync()
        .map((entry) => entry.uri.pathSegments.last)
        .where((name) => name.endsWith('.wav'));
    expect(onDisk, unorderedEquals(files.keys));
    final total = files.values.fold(0, (sum, bytes) => sum + bytes.length);
    expect(total, lessThan(800 * 1000));
  });

  test('every recording is credited to whoever made it', () {
    final credits = File('$_folder/CREDITS.md').readAsStringSync();
    expect(credits, contains('CC0'));
    for (final file in files.keys) {
      final line = credits
          .split('\n')
          .singleWhere((line) => line.startsWith('| `$file`'));
      expect(line, contains('https://freesound.org/s/'), reason: file);
    }
  });

  for (final MapEntry(key: file, value: bytes) in files.entries) {
    group(file, () {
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
        expect(long(24), _rate, reason: 'rate');
        expect(word(34), 16, reason: 'bits');
      });

      test('is audible and never clips', () {
        final peak = samples.map((sample) => sample.abs()).reduce(math.max);
        expect(peak, inInclusiveRange(_fullScale * 0.1, _fullScale * 0.9));
      });
    });
  }

  test('a step lands as it starts, whoever takes it', () {
    const steps = [GameSound.ownStep, GameSound.staffStep, GameSound.rivalStep];
    for (final file in steps.expand((step) => step.files)) {
      final samples = _samplesOf(files[file]!);
      final loudest = samples.map((sample) => sample.abs()).reduce(math.max);
      final landsAt = samples.indexWhere((sample) => sample.abs() == loudest);
      expect(landsAt / _rate, lessThan(0.05), reason: file);
    }
  });

  test('all start and end in silence', () {
    for (final bytes in files.values) {
      final samples = _samplesOf(bytes);
      expect(samples.first.abs(), lessThan(_fullScale * 0.01));
      expect(samples.last.abs(), lessThan(_fullScale * 0.01));
    }
  });
}

Int16List _samplesOf(Uint8List bytes) =>
    Int16List.sublistView(bytes, _headerBytes);
