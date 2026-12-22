import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

import '../../tool/generate_neon_audio.dart';

const _headerBytes = 44;
const _fullScale = 32767;

void main() {
  final files = {
    for (final sound in GameSound.values)
      sound: File('assets/audio/neon_protocol/${sound.file}').readAsBytesSync(),
  };

  test('there are 19 files, together under 600 KB', () {
    final onDisk = Directory(
      'assets/audio/neon_protocol',
    ).listSync().where((entry) => entry.path.endsWith('.wav'));
    expect(onDisk, hasLength(19));
    expect(files, hasLength(19));
    final total = files.values.fold(0, (sum, bytes) => sum + bytes.length);
    expect(total, lessThan(600 * 1000));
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
          [
            'RIFF',
            'WAVE',
            'fmt ',
            'data',
          ],
        );
        expect(long(4), bytes.length - 8);
        expect(long(16), 16, reason: 'format size');
        expect(word(20), 1, reason: 'PCM');
        expect(word(22), 1, reason: 'channels');
        expect(long(24), 22050, reason: 'rate');
        expect(long(28), 22050 * 2, reason: 'bytes per second');
        expect(word(32), 2, reason: 'bytes per sample');
        expect(word(34), 16, reason: 'bits');
        expect(long(40), bytes.length - _headerBytes);
      });

      test('is audible, never clips, and starts and ends near zero', () {
        final peak = samples.map((sample) => sample.abs()).reduce(math.max);
        expect(peak, inInclusiveRange(_fullScale * 0.1, _fullScale * 0.9));
        expect(samples.first.abs(), lessThan(_fullScale * 0.01));
        expect(samples.last.abs(), lessThan(_fullScale * 0.01));
      });

      test('is what the tool makes, every time', () {
        final wav = renderSound(sound);
        expect(renderSound(sound), wav);
        final made = _samplesOf(wav);
        expect(made, hasLength(samples.length));
        // Other machines may round a sine differently.
        for (var i = 0; i < made.length; i++) {
          if ((made[i] - samples[i]).abs() > 1) fail('Sample $i is stale');
        }
      });
    });
  }

  test('the ambience lasts 6 s and joins without a jump', () {
    final samples = _samplesOf(files[GameSound.ambience]!);
    expect(samples, hasLength(6 * 22050));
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
