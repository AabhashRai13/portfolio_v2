import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/live_check.dart';
import '../../tool/release/release_manifest.dart';
import '../helpers/apache_site.dart';
import '../helpers/sample_release.dart';
import '../helpers/unsteady_server.dart';

void main() {
  group('a site that is up', skip: skipWithoutApache, () {
    late Directory home;
    late Directory release;
    late Directory live;
    late ReleaseManifest manifest;

    setUp(() async {
      home = await Directory.systemTemp.createTemp('live_');
      putSampleBuilds(home);
      release = Directory('${home.path}/release');
      live = Directory('${home.path}/live');
      manifest = assembleSample(home: home, into: release);
      assembleSample(home: home, into: live);
    });

    tearDown(() => home.delete(recursive: true));

    Future<LiveReport> check({
      void Function(UnsteadyServer server)? trouble,
    }) async {
      final site = await ApacheSite.serve(live);
      final server = await UnsteadyServer.before(site);
      trouble?.call(server);
      try {
        return await LiveCheck(
          site: server.address,
          release: release,
          client: realHttpClient(),
          patience: const Duration(seconds: 1),
          pause: const Duration(milliseconds: 10),
        ).run();
      } finally {
        await server.stop();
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
        '${live.path}/${manifest.appFolders.last}/main.dart.js_1.part.js',
      ).deleteSync();
      expect((await check()).problems, [
        '/${manifest.appFolders.last}/main.dart.js_1.part.js answered 404, not 200.',
      ]);
    });

    test('is caught with an empty file of the app', () async {
      final part = '${manifest.appFolders.last}/main.dart.js_1.part.js';
      putFiles(live, {part: ''});
      expect((await check()).problems, [
        '/$part is not the $part that was sent.',
      ]);
    });

    test('is caught with any other file missing', () async {
      for (final path in ['icons/favicon-32x32.png', 'resume.pdf']) {
        final file = File('${live.path}/$path');
        final contents = file.readAsBytesSync();
        file.deleteSync();
        expect((await check()).problems, ['/$path answered 404, not 200.']);
        file.writeAsBytesSync(contents);
      }
    });

    test('may answer with a passing error', () async {
      final report = await check(
        trouble: (server) => server.refuseOnce('/robots.txt'),
      );
      expect(report.problems, isEmpty);
    });

    test('may turn a request away once for being one too many', () async {
      final report = await check(
        trouble: (server) => server.limitOnce('/robots.txt'),
      );
      expect(report.problems, isEmpty);
    });

    test('may leave a request without an answer once', () async {
      final report = await check(
        trouble: (server) => server.ignoreOnce('/robots.txt'),
      );
      expect(report.problems, isEmpty);
    });

    test('is caught when an error stays', () async {
      final report = await check(
        trouble: (server) => server.refuseAlways('/robots.txt'),
      );
      expect(report.problems, ['/robots.txt answered 503, not 200.']);
    });

    test('is caught when it never answers', () async {
      final report = await check(
        trouble: (server) => server.ignoreAlways('/robots.txt'),
      );
      expect(report.problems, ['/robots.txt did not answer.']);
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
        home: home,
        into: live,
        builtAt: DateTime.utc(2026),
      );
      expect((await check()).problems, [
        'The site says it is 20260101T000000Z-2817c1a, not ${manifest.id}.',
      ]);
    });

    test('is noted when browsers would not keep the app', () async {
      File('${live.path}/${manifest.appFolders.last}/.htaccess').deleteSync();
      final report = await check();
      expect(report.problems, isEmpty);
      expect(report.notes.single, contains('is not kept for a year'));
    });

    test('is noted when browsers would not keep the styles', () async {
      File('${live.path}/_astro/.htaccess').deleteSync();
      final report = await check();
      expect(report.problems, isEmpty);
      expect(report.notes, [
        '/_astro/style.1.css is not kept for a year: no rule.',
      ]);
    });
  });
}
