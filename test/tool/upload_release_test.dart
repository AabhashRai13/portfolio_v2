@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';
import '../helpers/stand_in_tools.dart';

const _script = 'tool/upload_release.sh';

/// Notes each call and fails those that send the part named in FAIL_ON.
const _standIn = r'''
#!/usr/bin/env bash
script=$2
case "$script" in
  *"mirror -R"* | *"; find"*) ;;
  *) folder=$(printf '%s' "$script" | sed -n 's#^ *cd ##p')
    if [ -n "${REFUSAL:-}" ]; then echo "$REFUSAL" >&2; exit 1; fi
    if [ "$folder" = "${MISSING:-}" ]; then
      echo "no $folder" >> "$CALLS"
      echo "cd: Access failed: 550 /$folder: No such file or directory" >&2
      exit 1
    fi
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

/// Notes every file of each part it is told to send.
const _fileNotingStandIn = r'''
#!/usr/bin/env bash
part=$(printf '%s' "$2" | sed -n 's#.*lcd \([^;]*\);.*#\1#p')
[ -z "$part" ] || (cd "$part" && find . -type f) >> "$SENT"
''';

/// Loses the server when the part named [before] is due, and is otherwise the
/// real lftp.
String _lftpThatLosesTheServer(String realLftp, {String before = 'pages'}) =>
    '''
#!/usr/bin/env bash
case "\$2" in
  */$before\\;*) echo 'mirror: Fatal error: max-retries exceeded' >&2; exit 1 ;;
esac
exec $realLftp "\$@"
''';

void main() {
  late Directory home;
  late Directory build;
  late Directory release;
  late Directory server;
  late ReleaseManifest manifest;

  setUp(() async {
    home = await Directory.systemTemp.createTemp('upload_');
    build = gamesIn(home);
    release = Directory('${home.path}/release');
    server = Directory('${home.path}/server')..createSync();
    putSampleBuilds(home);
    manifest = assembleSample(home: home, into: release);
  });

  tearDown(() => home.delete(recursive: true));

  Future<ProcessResult> upload(
    Map<String, String> environment, {
    List<String>? folders,
  }) => Process.run(
    'bash',
    [
      _script,
      release.path,
      ...folders ?? [environment['REMOTE'] ?? '.'],
    ],
    environment: {'UPLOAD_PAUSE': '0', 'KEEP_UNLISTED': '', ...environment},
  );

  group('in order', () {
    late File calls;
    late Map<String, String> environment;

    setUp(() {
      calls = File('${home.path}/calls')..createSync();
      environment = {
        'PATH': pathWith({'lftp': _standIn}, within: home),
        'CALLS': calls.path,
        'FTP_SERVER': 'stand-in',
      };
    });

    test('new files go first, the pages after them, deletions last', () async {
      expect((await upload(environment)).exitCode, 0);
      expect(calls.readAsLinesSync(), [
        'find',
        'apps',
        'files',
        'pages',
        'rules',
        'home',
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
      const oneTry = ['find', 'apps', 'files', 'pages'];
      expect(calls.readAsLinesSync(), [...oneTry, ...oneTry]);
    });

    test('of several folders, the first on the server is used', () async {
      final result = await upload(
        {...environment, 'MISSING': 'missing'},
        folders: ['missing', 'public_html', '.'],
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        calls.readAsLinesSync().take(3),
        ['no missing', 'yes public_html', 'find'],
      );
    });

    test('folders that are all missing are named', () async {
      final result = await upload(
        {...environment, 'MISSING': 'missing'},
        folders: ['missing', 'missing'],
      );
      expect(result.exitCode, 1);
      expect(result.stderr, contains('None of these folders is on the server'));
    });

    for (final refusal in [
      'cd: Login failed: 530 Login incorrect.',
      'cd: Fatal error: max-retries exceeded (Connection refused)',
    ]) {
      test('"$refusal" is not taken for a missing folder', () async {
        final result = await upload(
          {...environment, 'REFUSAL': refusal},
          folders: ['public_html', '.'],
        );
        expect(result.exitCode, 1);
        expect(result.stderr, contains(refusal));
        expect(result.stderr, isNot(contains('None of these folders')));
        expect(calls.readAsLinesSync(), isEmpty);
      });
    }

    test('files the release does not have can be left alone', () async {
      await upload({...environment, 'KEEP_UNLISTED': '1'});
      expect(calls.readAsLinesSync(), isNot(contains('delete')));
    });

    test('a first upload sends every file, and only once', () async {
      final sent = File('${home.path}/sent')..createSync();
      await upload({
        ...environment,
        'PATH': pathWith({'lftp': _fileNotingStandIn}, within: home),
        'SENT': sent.path,
        'KEEP_UNLISTED': '1',
      });
      expect(
        sent.readAsLinesSync(),
        unorderedEquals(filesIn(release).keys.map((path) => './$path')),
      );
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

    test('a first upload adds every file and leaves the old ones', () async {
      putFiles(server, {'main.dart.js': 'an old app'});
      final before = onServer();
      final result = await upload({...environment, 'KEEP_UNLISTED': '1'});
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      expect(onServer(), {...before, ...inRelease()});
    });

    test('an older file of the same size replaces a newer one', () async {
      await upload(environment);
      putFiles(server, {'robots.txt': 'User-agent: Z'});
      File('${server.path}/robots.txt').setLastModifiedSync(DateTime(2030));
      File('${release.path}/robots.txt').setLastModifiedSync(DateTime(2020));
      await upload(environment);
      expect(onServer()['robots.txt'], manifest.files['robots.txt']);
    });

    test('without the new rules, the old home page stays', () async {
      putFiles(server, {'index.html': 'the old app', '.htaccess': 'old rules'});
      final before = onServer();
      final result = await upload({
        ...environment,
        'UPLOAD_PASSES': '1',
        'PATH': pathWith({
          'lftp': _lftpThatLosesTheServer(_realLftp!, before: 'rules'),
        }, within: home),
      });
      expect(result.exitCode, 1);
      final after = onServer();
      expect(after, containsPair('index.html', before['index.html']));
      expect(after, containsPair('pages/game.html', isNotNull));
    });

    test('an upload that cannot finish leaves the old site whole', () async {
      await upload(environment);
      final before = onServer();
      putFiles(build, {'main.dart.js': 'newer app', '404.html': 'newer page'});
      final newerApp = assembleSample(
        home: home,
        into: release,
      ).appFolders.last;
      final result = await upload({
        ...environment,
        'UPLOAD_PASSES': '2',
        'PATH': pathWith({
          'lftp': _lftpThatLosesTheServer(_realLftp!),
        }, within: home),
      });
      expect(result.exitCode, 1, reason: '${result.stdout}${result.stderr}');
      final after = onServer();
      expect(after, containsPair('$newerApp/main.dart.js', isNotNull));
      before.forEach((path, hash) => expect(after, containsPair(path, hash)));
    });
  });
}

/// CI must have it: a missing lftp there would hide a broken upload.
String? get _skipWithoutLftp =>
    _realLftp != null || Platform.environment['CI'] == 'true'
    ? null
    : 'lftp is not installed';

String? get _realLftp {
  final search = Process.runSync('which', ['lftp']);
  return search.exitCode == 0 ? '${search.stdout}'.trim() : null;
}
