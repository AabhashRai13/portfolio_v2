@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';
import '../helpers/stand_in_tools.dart';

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
    environment = {
      'PATH': pathWith({'gh': githubStandIn}, within: home),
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
    expect(result.exitCode, 3);
    expect(result.stderr, contains('no stored release $unknown'));
    expect(back.existsSync(), isFalse);
  });

  test('before anything is stored, a release is refused the same way', () {
    const id = '20200101T000000Z-0000000';
    expect(store(['fetch', id, '${home.path}/back']).exitCode, 3);
  });

  test('an outage at GitHub is never taken for an empty store', () {
    final saved = saveOneFrom(1);
    environment['OUTAGE'] = 'HTTP 502: Bad Gateway';
    for (final command in [
      ['list'],
      ['fetch', saved.id, '${home.path}/back'],
      ['save', '${home.path}/release-1'],
      ['prune'],
    ]) {
      final result = store(command);
      expect(result.exitCode, 1, reason: command.first);
      expect(result.stderr, contains('HTTP 502: Bad Gateway'));
      expect(result.stderr, isNot(contains('no stored release')));
    }
  });

  test('anything that is not a release id never reaches GitHub', () {
    for (final id in ['', r'$(touch oops)', '../main', 'latest']) {
      expect(store(['fetch', id, '${home.path}/back']).exitCode, isNot(0));
    }
    expect(File('${shelf.path}/calls').existsSync(), isFalse);
  });
}
