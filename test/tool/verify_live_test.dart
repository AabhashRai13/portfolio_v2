import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/live_check.dart';
import '../../tool/release/release_manifest.dart';
import '../helpers/apache_site.dart';
import '../helpers/sample_release.dart';

void main() {
  group('a site that is up', skip: skipWithoutApache, () {
    late Directory home;
    late Directory release;
    late Directory live;
    late ReleaseManifest manifest;

    setUp(() async {
      home = await Directory.systemTemp.createTemp('live_');
      final build = Directory('${home.path}/build');
      putSampleBuild(build);
      release = Directory('${home.path}/release');
      live = Directory('${home.path}/live');
      manifest = assembleSample(build: build, into: release);
      assembleSample(build: build, into: live);
    });

    tearDown(() => home.delete(recursive: true));

    Future<LiveReport> check() async {
      final site = await ApacheSite.serve(live);
      try {
        return await LiveCheck(
          site: site.address,
          release: release,
          client: realHttpClient(),
        ).run();
      } finally {
        await site.stop();
      }
    }

    test('matches the release it was sent', () async {
      final report = await check();
      expect(report.problems, isEmpty);
      expect(report.notes, isEmpty);
    });

    test('is caught with an old page', () async {
      putFiles(live, {'index.html': 'an older page'});
      expect((await check()).problems, [
        '/ is not the index.html that was sent.',
      ]);
    });

    test('is caught with a file of the app missing', () async {
      File(
        '${live.path}/${manifest.appFolder}/main.dart.js_1.part.js',
      ).deleteSync();
      expect((await check()).problems, [
        '/${manifest.appFolder}/main.dart.js_1.part.js answered 404.',
      ]);
    });

    test('is caught showing the app for an address it does not have', () async {
      final rules = File('${live.path}/.htaccess');
      rules.writeAsStringSync(
        rules.readAsStringSync().replaceFirst(
          r'^game(/bunk)?$',
          r'^no-such-page$',
        ),
      );
      expect(
        (await check()).problems,
        contains('/no-such-page answered 200, not 404.'),
      );
    });

    test('is caught without its redirects', () async {
      File('${live.path}/.htaccess').writeAsStringSync(
        'ErrorDocument 404 /404.html\n',
      );
      expect(
        (await check()).problems,
        containsAll([
          '/index.html does not redirect to /.',
          '/work/ does not redirect to /work.',
        ]),
      );
    });

    test('is caught still being another release', () async {
      assembleSample(
        build: Directory('${home.path}/build'),
        into: live,
        builtAt: DateTime.utc(2026),
      );
      expect((await check()).problems, [
        'The site says it is 20260101T000000Z-2817c1a, not ${manifest.id}.',
      ]);
    });

    test('is noted when browsers would not keep the app', () async {
      File('${live.path}/${manifest.appFolder}/.htaccess').deleteSync();
      final report = await check();
      expect(report.problems, isEmpty);
      expect(report.notes.single, contains('is not kept for a year'));
    });
  });
}
