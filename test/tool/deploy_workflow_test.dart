@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/release/release_manifest.dart';
import '../helpers/sample_release.dart';
import '../helpers/stand_in_tools.dart';

/// Answers as the live site does for its manifest, or not at all.
const _curlStandIn = r'''
#!/usr/bin/env bash
echo "$LIVE_MANIFEST" > live-manifest.json
printf '%s' "$LIVE_STATUS"
[ "$LIVE_STATUS" != 000 ]
''';

/// Notes what it is asked, and fails at anything with the words of FAILING:
/// always, or as many times as FAILURES says.
const _notingStandIn = r'''
#!/usr/bin/env bash
asked="$(basename "$0") $*"
echo "$asked" >> "$CALLS"
[[ -n ${FAILING:-} && $asked == *"$FAILING"* ]] || exit 0
[ -n "${FAILURES:-}" ] && [ "$(grep -cF "$FAILING" "$CALLS")" -gt "$FAILURES" ]
''';

/// Runs a command without the limit. A Mac has no `timeout` of its own.
const _timeoutStandIn = r'''
#!/usr/bin/env bash
"${@:2}"
''';

/// The steps of the deploy, run as GitHub runs them but with stand-ins for
/// everything outside this repository.
void main() {
  late Directory home;
  late Directory shelf;
  late File exported;
  late File calls;
  late Map<String, String> environment;
  late ReleaseManifest manifest;
  final steps = _stepsOf('.github/workflows/deploy.yml');
  const lookInSafari = "Look at the HTML pages in Safari's engine";

  setUp(() async {
    home = await Directory.systemTemp.createTemp('deploy_');
    shelf = Directory('${home.path}/shelf')..createSync();
    exported = File('${home.path}/exported')..createSync();
    calls = File('${home.path}/calls')..createSync();
    Link('${home.path}/tool').createSync(Directory('tool').absolute.path);
    Directory('${home.path}/lib').createSync();
    Directory('${home.path}/site').createSync();
    putSampleBuilds(home);
    manifest = assembleSample(
      home: home,
      into: Directory('${home.path}/build/release'),
    );
    environment = {
      'PATH': pathWith({
        'gh': githubStandIn,
        'curl': _curlStandIn,
        'timeout': _timeoutStandIn,
        for (final tool in [
          'dart',
          'flutter',
          'git',
          'lftp',
          'node',
          'npm',
          'npx',
          'sudo',
        ])
          tool: _notingStandIn,
      }, within: home),
      'SHELF': shelf.path,
      'CALLS': calls.path,
      'GITHUB_ENV': exported.path,
      'SITE': 'https://site.test',
      'ROLLBACK_TO': '',
      'FTP_SERVER': 'stand-in',
      'LIVE_STATUS': '200',
      'LIVE_MANIFEST': '{"id": "${manifest.id}"}',
    };
  });

  tearDown(() => home.delete(recursive: true));

  File outputsOf(String? id) => File('${home.path}/outputs of $id');

  /// A step sees what the ones before it exported, the outputs it names, and
  /// nothing of the computer this runs on.
  ProcessResult run(String name) {
    final step = steps[name]!;
    final own = step['env'] as YamlMap? ?? YamlMap();
    return Process.runSync(
      'bash',
      ['-e', '-c', (step['run'] as String).replaceAll(_secret, 'secret')],
      environment: {
        ...environment,
        ..._assignmentsIn(exported),
        for (final MapEntry(key: variable, :value) in own.entries)
          if (_output.firstMatch('$value') case final output?)
            '$variable': _assignmentsIn(outputsOf(output[1]))[output[2]] ?? '',
        'GITHUB_OUTPUT': outputsOf(step['id'] as String?).path,
      },
      includeParentEnvironment: false,
      workingDirectory: '${home.path}/${step['working-directory'] ?? ''}',
    );
  }

  bool isDue(String name) => switch (steps[name]!['if']) {
    null => true,
    "env.ROLLBACK_TO == ''" => environment['ROLLBACK_TO']!.isEmpty,
    "env.ROLLBACK_TO != ''" => environment['ROLLBACK_TO']!.isNotEmpty,
    final condition => throw UnsupportedError('$condition'),
  };

  /// Goes through the steps that are due and names the one it ends with, which
  /// is the first to fail.
  String runAll() {
    late String last;
    for (final name in steps.keys.where(isDue)) {
      last = name;
      if (run(name).exitCode != 0) break;
    }
    return last;
  }

  String asked() => calls.readAsStringSync();

  Iterable<String> stored() => shelf
      .listSync(recursive: true)
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith('.tar.gz'));

  /// Asks for the release at hand to be put back, as if it were an old one.
  void goBack() {
    run('Keep the release for rolling back');
    Directory('${home.path}/build/release').deleteSync(recursive: true);
    environment['ROLLBACK_TO'] = manifest.id;
  }

  group('from beginning to end', () {
    const endOfDeploy = 'Remove the oldest stored releases';
    const endOfRollback = 'Check the live site';

    test('a first deploy leaves the files it does not have', () {
      environment['LIVE_STATUS'] = '404';
      expect(runAll(), endOfDeploy);
      expect(asked(), isNot(contains('--delete')));
      expect(stored(), ['${manifest.id}.tar.gz']);
    });

    test('what a first deploy finds out does not reach its tests', () {
      environment['LIVE_STATUS'] = '404';
      run('See what is live');
      expect(exported.readAsStringSync(), isEmpty);
    });

    test('a later deploy deletes the files it does not have', () {
      expect(runAll(), endOfDeploy);
      expect(asked(), contains('--delete'));
    });

    for (final (check, step) in [
      ('test:browser', 'Write the HTML pages'),
      ('test:safari', lookInSafari),
      ('test:phone', 'Use the real phone on the home page'),
    ]) {
      test('a release that fails $check is neither stored nor sent', () {
        environment['FAILING'] = 'npm run $check';
        expect(runAll(), step);
        expect(stored(), isEmpty);
        expect(asked(), isNot(contains('lftp -c')));
      });

      test('a release that fails $check only once goes on', () {
        environment
          ..['FAILING'] = 'npm run $check'
          ..['FAILURES'] = '1';
        expect(runAll(), endOfDeploy);
      });
    }

    test("a deploy goes on without Safari's engine, and says so", () {
      environment['FAILING'] = 'npx playwright-core install';
      expect(runAll(), endOfDeploy);
      expect(asked(), isNot(contains('npm run test:safari')));
      expect(run(lookInSafari).stdout, contains('::warning::'));
    });

    test('a rollback builds and tests nothing', () {
      goBack();
      expect(runAll(), endOfRollback);
      expect(
        asked(),
        allOf([
          for (final tool in ['flutter build', 'npm', 'npx'])
            isNot(contains(tool)),
        ]),
      );
    });

    for (final (trouble, status, shown) in [
      ('answers with an error', '500', 'Internal Server Error'),
      ('does not answer', '000', ''),
      ('shows a page for every address', '200', '<html></html>'),
    ]) {
      group('while the site $trouble', () {
        setUp(() {
          environment
            ..['LIVE_STATUS'] = status
            ..['LIVE_MANIFEST'] = shown;
        });

        test('a deploy stops before it builds anything', () {
          expect(runAll(), 'See what is live');
          expect(asked(), isNot(contains('flutter build')));
          expect(run('See what is live').stdout, contains('::error::'));
        });

        test('a stored release can be put back', () {
          goBack();
          expect(run('See what is live').stdout, contains('::warning::'));
          expect(runAll(), endOfRollback);
          expect(
            asked(),
            allOf(isNot(contains('--live')), contains('--delete')),
          );
        });
      });
    }
  });

  group('a release that goes live and fails its check', () {
    test('is stored, so it can be put back', () {
      environment['FAILING'] = 'verify_live';
      expect(runAll(), 'Check the live site');
      expect(stored(), ['${manifest.id}.tar.gz']);
    });

    test('is stored before the site is touched', () {
      environment['FAILING'] = 'lftp -c';
      environment['UPLOAD_PAUSE'] = '0';
      expect(runAll(), 'Upload');
      expect(stored(), ['${manifest.id}.tar.gz']);
    });
  });

  test('no step that waits for others can hold up later deploys for hours', () {
    for (final name in [
      'Write the HTML pages',
      lookInSafari,
      'Use the real phone on the home page',
      'Upload',
      'Check the live site',
    ]) {
      expect(steps[name]!['timeout-minutes'], isNotNull, reason: name);
    }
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
      goBack();
      environment['LIVE_MANIFEST'] = '{"id": "20261230T000000Z-0000000"}';
      expect(run(step).exitCode, 0);
      expect(run('Fetch the release to put back').exitCode, 0);
      expect(
        asked(),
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

final _secret = RegExp(r'\$\{\{ secrets\.\w+ \}\}');
final _output = RegExp(r'^\$\{\{ steps\.(\w+)\.outputs\.(\w+) \}\}$');

/// What a step wrote for later ones, a `name=value` on each line.
Map<String, String> _assignmentsIn(File file) => {
  if (file.existsSync())
    for (final [name, ...value] in file.readAsLinesSync().map(
      (line) => line.split('='),
    ))
      name: value.join('='),
};
