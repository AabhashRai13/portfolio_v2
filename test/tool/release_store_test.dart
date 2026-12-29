@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';

/// Keeps assets in a folder per tag, as the real one keeps them on GitHub.
const _standIn = r'''
#!/usr/bin/env bash
echo "$*" >> "$SHELF/calls"
shift; action=$1; tag=$2; shift 2
case "$action" in
  view) [ -d "$SHELF/$tag" ] || exit 1; ls "$SHELF/$tag" ;;
  create) mkdir "$SHELF/$tag" ;;
  upload) cp "$1" "$SHELF/$tag/" ;;
  download) cp "$SHELF/$tag/$2" "$4/" ;;
  delete-asset) rm "$SHELF/$tag/$1" ;;
esac
''';

void main() {
  late Directory home;
  late Directory build;
  late Directory shelf;
  late Map<String, String> environment;

  setUp(() async {
    home = await Directory.systemTemp.createTemp('store_');
    build = Directory('${home.path}/build');
    putSampleBuild(build);
    shelf = Directory('${home.path}/shelf')..createSync();
    final tools = Directory('${home.path}/tools')..createSync();
    File('${tools.path}/gh').writeAsStringSync(_standIn.trimLeft());
    Process.runSync('chmod', ['+x', '${tools.path}/gh']);
    environment = {
      'PATH': '${tools.path}:${Platform.environment['PATH']}',
      'SHELF': shelf.path,
    };
  });

  tearDown(() => home.delete(recursive: true));

  ProcessResult store(List<String> arguments) => Process.runSync('bash', [
    'tool/release_store.sh',
    ...arguments,
  ], environment: environment);

  ReleaseManifest saveOneFrom(int day) {
    final release = Directory('${home.path}/release-$day');
    final manifest = assembleSample(
      build: build,
      into: release,
      builtAt: DateTime.utc(2026, 12, day),
    );
    final result = store(['save', release.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return manifest;
  }

  List<String> stored() =>
      '${store(['list']).stdout}'.trim().split('\n')..remove('');

  test('a stored release comes back identical, hidden files included', () {
    final saved = saveOneFrom(1);
    final back = Directory('${home.path}/back');
    expect(store(['fetch', saved.id, back.path]).exitCode, 0);
    expect(ReleaseManifest.readFrom(back).id, saved.id);
    expect(
      {
        for (final MapEntry(key: path, value: file) in filesIn(back).entries)
          if (path != ReleaseManifest.fileName) path: hashOf(file),
      },
      saved.files,
    );
    expect(File('${back.path}/.htaccess').existsSync(), isTrue);
  });

  test('only the five newest are kept', () {
    final all = [for (var day = 1; day <= 7; day++) saveOneFrom(day).id];
    expect(store(['prune']).exitCode, 0);
    expect(stored(), all.reversed.take(5));
  });

  test('nothing stored yet is an empty list, not an error', () {
    expect(store(['list']).exitCode, 0);
    expect(stored(), isEmpty);
  });

  test('a release that is not stored is refused by name', () {
    saveOneFrom(1);
    const unknown = '20200101T000000Z-0000000';
    final back = Directory('${home.path}/back');
    final result = store(['fetch', unknown, back.path]);
    expect(result.exitCode, 1);
    expect(result.stderr, contains('no stored release $unknown'));
    expect(back.existsSync(), isFalse);
  });

  test('anything that is not a release id never reaches GitHub', () {
    for (final id in ['', r'$(touch oops)', '../main', 'latest']) {
      expect(store(['fetch', id, '${home.path}/back']).exitCode, isNot(0));
    }
    expect(File('${shelf.path}/calls').existsSync(), isFalse);
  });
}
