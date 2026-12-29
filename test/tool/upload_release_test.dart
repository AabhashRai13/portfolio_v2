@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';

const _script = 'tool/upload_release.sh';

/// Notes each call and fails those that send the part named in FAIL_ON.
const _standIn = r'''
#!/usr/bin/env bash
script=$2
case "$script" in
  *"mirror -R"* | *"; find"*) ;;
  *) folder=$(printf '%s' "$script" | sed -n 's#^ *cd ##p')
    if [ "$folder" = "${MISSING:-}" ]; then echo "no $folder" >> "$CALLS"; exit 1; fi
    echo "yes $folder" >> "$CALLS"; exit 0 ;;
esac
case "$script" in
  *"; find"*) echo find >> "$CALLS"; exit 0 ;;
  *--delete*) call=delete ;;
  *) call=$(printf '%s' "$script" | sed -n 's#.*lcd [^;]*/\([a-z]*\);.*#\1#p') ;;
esac
echo "$call" >> "$CALLS"
[ "$call" != "${FAIL_ON:-}" ]
''';

void main() {
  late Directory home;
  late Directory build;
  late Directory release;
  late Directory server;
  late ReleaseManifest manifest;

  setUp(() async {
    home = await Directory.systemTemp.createTemp('upload_');
    build = Directory('${home.path}/build');
    release = Directory('${home.path}/release');
    server = Directory('${home.path}/server')..createSync();
    putSampleBuild(build);
    manifest = assembleSample(build: build, into: release);
  });

  tearDown(() => home.delete(recursive: true));

  Future<ProcessResult> upload(Map<String, String> environment) => Process.run(
    'bash',
    [_script, release.path, environment['REMOTE'] ?? '.'],
    environment: {'UPLOAD_PAUSE': '0', ...environment},
  );

  group('in order', () {
    late File calls;
    late Map<String, String> environment;

    setUp(() {
      calls = File('${home.path}/calls')..createSync();
      final tools = Directory('${home.path}/tools')..createSync();
      File('${tools.path}/lftp').writeAsStringSync(_standIn.trimLeft());
      Process.runSync('chmod', ['+x', '${tools.path}/lftp']);
      environment = {
        'PATH': '${tools.path}:${Platform.environment['PATH']}',
        'CALLS': calls.path,
        'FTP_SERVER': 'stand-in',
      };
    });

    test('new files go first, the pages after them, deletions last', () async {
      expect((await upload(environment)).exitCode, 0);
      expect(calls.readAsLinesSync(), [
        'find',
        'app',
        'files',
        'pages',
        'rules',
        'manifest',
        'delete',
      ]);
    });

    test('a step that fails holds back every later one', () async {
      final result = await upload({
        ...environment,
        'FAIL_ON': 'pages',
        'UPLOAD_PASSES': '2',
      });
      expect(result.exitCode, 1);
      expect(result.stderr, contains('incomplete after 2 passes'));
      const oneTry = ['find', 'app', 'files', 'pages'];
      expect(calls.readAsLinesSync(), [...oneTry, ...oneTry]);
    });

    test('of several folders, the first on the server is used', () async {
      final result = await Process.run(
        'bash',
        [
          _script,
          release.path,
          'missing',
          'public_html',
          '.',
        ],
        environment: {...environment, 'MISSING': 'missing'},
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        calls.readAsLinesSync().take(3),
        ['no missing', 'yes public_html', 'find'],
      );
    });

    test('files the release does not have can be left alone', () async {
      await upload({...environment, 'KEEP_UNLISTED': '1'});
      expect(calls.readAsLinesSync(), isNot(contains('delete')));
    });

    test('a folder that is not a release is not sent', () async {
      File('${release.path}/deploy-manifest.json').deleteSync();
      expect((await upload(environment)).exitCode, 1);
      expect(calls.readAsLinesSync(), isEmpty);
    });
  });

  group('with the real lftp', skip: _skipWithoutLftp, () {
    late Map<String, String> environment;

    // lftp treats a local folder as a server. CI also names a real one, whose
    // files lie in UPLOAD_TEST_ROOT.
    setUp(() {
      final realServer = Platform.environment['UPLOAD_TEST_SERVER'];
      if (realServer == null) {
        environment = {'FTP_SERVER': 'file://', 'REMOTE': server.path};
        return;
      }
      server = Directory(Platform.environment['UPLOAD_TEST_ROOT']!);
      for (final entry in server.listSync()) {
        entry.deleteSync(recursive: true);
      }
      environment = {'FTP_SERVER': realServer, 'REMOTE': '.'};
    });

    Map<String, String> onServer() => {
      for (final MapEntry(key: path, value: file) in filesIn(server).entries)
        path: hashOf(file),
    };
    Map<String, String> inRelease() => {
      for (final MapEntry(key: path, value: file) in filesIn(release).entries)
        path: hashOf(file),
    };

    test('the server ends up with the release and the blog pictures', () async {
      putFiles(server, {
        'main.dart.js': 'an old app',
        'old/page.html': 'an old page',
        'blog-media/cover.png': 'picture',
        'assets/.in.fonts.json.': 'half a file',
      });
      final result = await upload(environment);
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      expect(onServer().remove('blog-media/cover.png'), isNotNull);
      expect(onServer()..remove('blog-media/cover.png'), inRelease());
    });

    test('an older file of the same size replaces a newer one', () async {
      await upload(environment);
      putFiles(server, {'robots.txt': 'User-agent: Z'});
      File('${server.path}/robots.txt').setLastModifiedSync(DateTime(2030));
      File('${release.path}/robots.txt').setLastModifiedSync(DateTime(2020));
      await upload(environment);
      expect(onServer()['robots.txt'], manifest.files['robots.txt']);
    });

    test('an upload that cannot finish leaves the old site whole', () async {
      await upload(environment);
      final before = onServer();
      putFiles(build, {'main.dart.js': 'newer app', '404.html': 'newer page'});
      assembleSample(build: build, into: release);
      // A folder in the way of a page makes that step fail each time.
      File('${server.path}/404.html').deleteSync();
      Directory(
        '${server.path}/404.html/in-the-way',
      ).createSync(recursive: true);
      final result = await upload({...environment, 'UPLOAD_PASSES': '2'});
      expect(result.exitCode, 1);
      final after = onServer();
      for (final path in before.keys) {
        if (path != '404.html') expect(after, contains(path));
      }
      expect(after['.htaccess'], before['.htaccess']);
      expect(after['deploy-manifest.json'], before['deploy-manifest.json']);
    });
  });
}

/// CI must have it: a missing lftp there would hide a broken upload.
String? get _skipWithoutLftp {
  final isInstalled = Process.runSync('which', ['lftp']).exitCode == 0;
  return isInstalled || Platform.environment['CI'] == 'true'
      ? null
      : 'lftp is not installed';
}
