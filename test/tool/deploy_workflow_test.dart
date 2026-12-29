@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';
import '../helpers/stand_in_tools.dart';

/// Accepts every upload.
const _lftpStandIn = '#!/usr/bin/env bash\nexit 0\n';

/// Answers as the live site does for its manifest.
const _curlStandIn = r'''
#!/usr/bin/env bash
echo "$LIVE_MANIFEST" > live-manifest.json
printf '%s' "$LIVE_STATUS"
''';

/// Notes what it is asked, and fails the check of the live site when told to.
const _dartStandIn = r'''
#!/usr/bin/env bash
echo "$*" >> asked-of-dart
[ -z "${CHECK_FAILS:-}" ]
''';

/// The steps of the deploy, run as GitHub runs them but with stand-ins for
/// everything outside this repository.
void main() {
  late Directory home;
  late Directory shelf;
  late File exported;
  late Map<String, String> environment;
  late ReleaseManifest manifest;
  final steps = _stepsOf('.github/workflows/deploy.yml');

  setUp(() async {
    home = await Directory.systemTemp.createTemp('deploy_');
    shelf = Directory('${home.path}/shelf')..createSync();
    exported = File('${home.path}/exported')..createSync();
    Link('${home.path}/tool').createSync(Directory('tool').absolute.path);
    final build = Directory('${home.path}/build/web');
    putSampleBuild(build);
    manifest = assembleSample(
      build: build,
      into: Directory('${home.path}/build/release'),
    );
    environment = {
      'PATH': pathWith({
        'gh': githubStandIn,
        'curl': _curlStandIn,
        'dart': _dartStandIn,
        'lftp': _lftpStandIn,
      }, within: home),
      'SHELF': shelf.path,
      'GITHUB_ENV': exported.path,
      'SITE': 'https://site.test',
      'FTP_SERVER': 'stand-in',
      'LIVE_STATUS': '200',
      'LIVE_MANIFEST': '{"id": "${manifest.id}"}',
    };
  });

  tearDown(() => home.delete(recursive: true));

  ProcessResult run(String step) => Process.runSync(
    'bash',
    ['-e', '-c', steps[step]!['run'] as String],
    environment: environment,
    workingDirectory: home.path,
  );

  Iterable<String> stored() => shelf
      .listSync(recursive: true)
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith('.tar.gz'));

  group('a release that goes live and fails its check', () {
    test('is stored, so it can be put back', () {
      environment['CHECK_FAILS'] = 'yes';
      final names = steps.keys.toList();
      for (final step in names.skip(names.indexOf('Build the release') + 1)) {
        if (run(step).exitCode != 0) break;
      }
      expect(stored(), ['${manifest.id}.tar.gz']);
    });

    test('is stored before the site is touched', () {
      final names = steps.keys.toList();
      final before = names.sublist(
        names.indexOf('Build the release') + 1,
        names.indexOf('Upload'),
      );
      for (final step in before) {
        expect(run(step).exitCode, 0);
      }
      expect(stored(), ['${manifest.id}.tar.gz']);
    });
  });

  test('the check of the live site cannot hold up later deploys', () {
    expect(steps['Check the live site']!['timeout-minutes'], isNotNull);
  });

  group('the release that is live', () {
    const step = 'See what is live';

    test('is fetched, for the pages people have open', () {
      run('Keep the release for rolling back');
      expect(run(step).exitCode, 0);
      expect(Directory('${home.path}/build/live').existsSync(), isTrue);
    });

    test('may be missing from the store', () {
      final result = run(step);
      expect(result.exitCode, 0);
      expect(
        result.stdout,
        contains('::warning::${manifest.id} is not stored'),
      );
    });

    test('is compared with a rollback even when it is not stored', () {
      run('Keep the release for rolling back');
      final stored = manifest.id;
      const live = '20261230T000000Z-0000000';
      environment
        ..['LIVE_MANIFEST'] = '{"id": "$live"}'
        ..['LIVE'] = live
        ..['ROLLBACK_TO'] = stored;
      Directory('${home.path}/build/release').deleteSync(recursive: true);
      expect(run(step).exitCode, 0);
      expect(run('Fetch the release to put back').exitCode, 0);
      expect(
        File('${home.path}/asked-of-dart').readAsStringSync(),
        allOf(contains('--live live-manifest.json'), isNot(contains('--prev'))),
      );
    });

    test('is not given up when GitHub has an outage', () {
      run('Keep the release for rolling back');
      environment['OUTAGE'] = 'HTTP 502: Bad Gateway';
      final result = run(step);
      expect(result.exitCode, isNot(0));
      expect(result.stdout, isNot(contains('is not stored')));
    });

    test('is absent only when the site says so', () {
      environment['LIVE_STATUS'] = '404';
      expect(run(step).exitCode, 0);
      expect(exported.readAsStringSync(), contains('KEEP_UNLISTED=1'));

      environment['LIVE_STATUS'] = '503';
      expect(run(step).exitCode, 1);
    });
  });
}

/// The steps by name, leaving out those without one.
Map<String, YamlMap> _stepsOf(String path) {
  final workflow = loadYaml(File(path).readAsStringSync()) as YamlMap;
  final jobs = workflow['jobs'] as YamlMap;
  final steps = (jobs['deploy'] as YamlMap)['steps'] as YamlList;
  return {
    for (final step in steps.cast<YamlMap>())
      if (step['name'] != null) step['name'] as String: step,
  };
}
