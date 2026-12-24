@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _sounds = 'assets/audio/neon_protocol';

/// Saves a page instead of the sound when the address has `gone` in it, and
/// fails for it only when told to with `-f`, as the real one does.
const _curl = r'''
for last; do :; done
while [ $# -gt 0 ]; do
  case "$1" in
    -o) file=$2 ;;
    -f*) fails_on_error=yes ;;
  esac
  shift
done
case "$last" in
  *$GONE*) [ -z "${fails_on_error:-}" ] || exit 22; echo '<html>' > "$file" ;;
  *) echo sound > "$file" ;;
esac
''';

const _unzip = r'''
mkdir -p "$4/OGG"
for name in footstep05 doorOpen_1 cloth1 handleSmallLeather handleCoins; do
  echo sound > "$4/OGG/$name.ogg"
done
''';

/// Refuses a page, reports a loudness, and otherwise writes its last argument.
const _ffmpeg = r'''
for last; do :; done
while [ $# -gt 0 ]; do
  case "$1" in
    -i) ! grep -q '<html>' "$2" || exit 1 ;;
    volumedetect) echo 'max_volume: -3.0 dB' >&2; exit 0 ;;
  esac
  shift
done
echo wav > "$last"
''';

void main() {
  late Directory sandbox;
  late Directory sounds;
  late Directory temporary;

  void install(String tool, String script) {
    final file = File('${sandbox.path}/bin/$tool')
      ..createSync(recursive: true)
      ..writeAsStringSync('#!/bin/sh\n$script');
    Process.runSync('chmod', ['+x', file.path]);
  }

  setUp(() {
    sandbox = Directory.systemTemp.createTempSync('fetch_game_audio');
    sounds = Directory('${sandbox.path}/$_sounds')..createSync(recursive: true);
    temporary = Directory('${sandbox.path}/tmp')..createSync();
    Directory('${sandbox.path}/tool').createSync();
    File(
      'tool/fetch_game_audio.sh',
    ).copySync('${sandbox.path}/tool/fetch_game_audio.sh');
    File('${sounds.path}/door.wav').writeAsStringSync('committed');
    install('curl', _curl);
    install('unzip', _unzip);
    install('ffmpeg', _ffmpeg);
    install('bc', 'echo 0');
  });

  tearDown(() => sandbox.deleteSync(recursive: true));

  ProcessResult fetch({required String gone}) => Process.runSync(
    '/bin/sh',
    ['${sandbox.path}/tool/fetch_game_audio.sh'],
    environment: {
      'PATH': '${sandbox.path}/bin:/usr/bin:/bin',
      'TMPDIR': temporary.path,
      'GONE': gone,
    },
  );

  Iterable<String> namesIn(Directory folder) =>
      folder.listSync().map((entry) => entry.uri.pathSegments.last);

  test('a sound that is gone leaves the old ones alone, and no litter', () {
    final result = fetch(gone: '153092');
    expect(result.exitCode, isNot(0));
    expect(File('${sounds.path}/door.wav').readAsStringSync(), 'committed');
    expect(namesIn(sounds), ['door.wav']);
    expect(namesIn(temporary), isEmpty);
  });

  test('new sounds take the place of the old ones', () {
    File('${sounds.path}/dropped.wav').writeAsStringSync('committed');
    final result = fetch(gone: 'nothing');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(namesIn(sounds), hasLength(13));
    expect(namesIn(sounds), isNot(contains('dropped.wav')));
    expect(File('${sounds.path}/door.wav').readAsStringSync(), 'wav\n');
    expect(namesIn(temporary), isEmpty);
  });
}
