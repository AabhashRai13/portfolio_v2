import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/assemble.dart';
import '../../tool/release/release_manifest.dart';
import '../helpers/apache_site.dart';

const _loader = 'navigator.serviceWorker.register(url)';
const _page = '<script>const appFolder = "/";\n$_loader\nload();</script>';

void main() {
  late Directory home;
  late Directory build;
  late Directory output;

  void put(Directory folder, Map<String, String> files) {
    files.forEach((path, contents) {
      File('${folder.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(contents);
    });
  }

  setUp(() async {
    home = await Directory.systemTemp.createTemp('release_');
    build = Directory('${home.path}/build');
    output = Directory('${home.path}/release');
    put(build, {
      'index.html': _page,
      '.htaccess': File('web/.htaccess').readAsStringSync(),
      'robots.txt': 'User-agent: *',
      'main.dart.js': 'app',
      'main.dart.js_1.part.js': 'game',
      'assets/fonts.json': '{}',
      'canvaskit/canvaskit.wasm': 'unused',
      'flutter.js': '$_loader\n',
      'flutter_bootstrap.js': _loader,
      'flutter_service_worker.js': 'generated',
      '.last_build_id': 'id',
    });
  });

  tearDown(() => home.delete(recursive: true));

  ReleaseManifest assemble({Directory? into, Directory? previous}) =>
      assembleSite(
        flutterBuild: build,
        output: into ?? output,
        commit: '2817c1a6457de186679b99c22b9099a366b2a2cb',
        builtAt: DateTime.utc(2026, 12, 29, 3, 22, 54, 120),
        previous: previous,
      );
  bool exists(String path) => File('${output.path}/$path').existsSync();
  String read(String path) => File('${output.path}/$path').readAsStringSync();
  Matcher stopsWith(String reason) => throwsA(
    isA<ReleaseException>().having(
      (e) => e.message,
      'reason',
      contains(reason),
    ),
  );

  test('the app moves into a folder named after its contents', () {
    final release = assemble();
    expect(release.appFolder, matches(RegExp(r'^app/[0-9a-f]{12}$')));
    expect(exists('${release.appFolder}/main.dart.js_1.part.js'), isTrue);
    expect(exists('${release.appFolder}/assets/fonts.json'), isTrue);
    expect(exists('main.dart.js'), isFalse);
    expect(
      read('index.html'),
      contains('const appFolder = "/${release.appFolder}/";'),
    );
  });

  test('a release is named by its time and commit', () {
    expect(assemble().id, '20261229T032254Z-2817c1a');
  });

  test('the same build gives the same folder, a changed one another', () {
    final first = assemble().appFolder;
    expect(assemble().appFolder, first);
    put(build, {'assets/fonts.json': '{"new": 1}'});
    expect(assemble().appFolder, isNot(first));
  });

  test('files nothing asks for are left out', () {
    assemble();
    for (final path in [
      'canvaskit/canvaskit.wasm',
      'flutter.js',
      'flutter_bootstrap.js',
      '.last_build_id',
    ]) {
      expect(exists(path), isFalse, reason: path);
    }
  });

  test('the worker that removes itself is served, not the generated one', () {
    assemble();
    expect(
      read('flutter_service_worker.js'),
      allOf(contains('unregister()'), isNot('generated')),
    );
  });

  test('an open page can still load the rest of the app it came from', () {
    final previous = Directory('${home.path}/previous');
    final old = assemble(into: previous);
    put(build, {'main.dart.js': 'newer app'});
    final release = assemble(previous: previous);
    expect(release.carriedFolders, [old.appFolder]);
    expect(exists('${old.appFolder}/main.dart.js_1.part.js'), isTrue);

    final next = Directory('${home.path}/next');
    put(build, {'main.dart.js': 'newest app'});
    expect(assemble(into: next, previous: output).carriedFolders, [
      release.appFolder,
    ]);
    expect(Directory('${next.path}/${old.appFolder}').existsSync(), isFalse);
  });

  test('an app that did not change is not carried', () {
    final previous = Directory('${home.path}/previous');
    assemble(into: previous);
    expect(assemble(previous: previous).carriedFolders, isEmpty);
  });

  test('a rollback says so and carries the app it replaces', () {
    final live = Directory('${home.path}/live');
    assemble();
    put(build, {'main.dart.js': 'newer app'});
    final replaced = assemble(into: live);
    final rollback = prepareRollback(release: output, replaced: live);
    expect(rollback.isRollback, isTrue);
    expect(rollback.carriedFolders, [replaced.appFolder]);
    expect(exists('${replaced.appFolder}/main.dart.js'), isTrue);
    expect(
      rollback.files,
      contains('${replaced.appFolder}/main.dart.js'),
    );
  });

  test('two files at one path stop the release', () {
    final folder = ReleaseFolder(output..createSync());
    folder.addText('about.html', 'one');
    expect(() => folder.addText('about.html', 'two'), stopsWith('about.html'));
  });

  test('a file among the blog pictures stops the release', () {
    put(build, {'blog-media/cover.png': 'picture'});
    expect(assemble, stopsWith('blog-media/cover.png'));
  });

  test('a page that would install a service worker stops the release', () {
    put(build, {'about.html': "navigator.serviceWorker.register('/sw.js')"});
    expect(assemble, stopsWith('about.html'));
  });

  test('a page that lost its app folder setting stops the release', () {
    put(build, {'index.html': '<script>load();</script>'});
    expect(assemble, stopsWith('exactly once'));
  });

  test('a folder that is not a web build stops the release', () {
    File('${build.path}/.htaccess').deleteSync();
    expect(assemble, stopsWith('not a finished web build'));
  });

  test('the manifest beside the site lists every file with its hash', () {
    final release = assemble();
    final served = ReleaseManifest.readFrom(output);
    expect(jsonEncode(served.toJson()), jsonEncode(release.toJson()));
    expect(
      served.files.keys,
      unorderedEquals(
        filesIn(output).keys.where((path) => path != 'deploy-manifest.json'),
      ),
    );
    expect(
      served.files['robots.txt'],
      hashOf(File('${output.path}/robots.txt')),
    );
  });

  test('a broken manifest is refused', () {
    put(output, {'deploy-manifest.json': '{"id": 1}'});
    expect(() => ReleaseManifest.readFrom(output), stopsWith('broken'));
  });

  test('browsers keep the app for a year and check everything else', () async {
    final release = assemble();
    final site = await ApacheSite.serve(output);
    addTearDown(site.stop);
    Future<String?> cacheOf(String path) async =>
        (await site.get(path)).headers['cache-control'];
    for (final file in ['main.dart.js', 'assets/fonts.json']) {
      expect(
        await cacheOf('/${release.appFolder}/$file'),
        'public, max-age=31536000, immutable',
        reason: file,
      );
    }
    expect(await cacheOf('/flutter_service_worker.js'), 'no-cache');
    expect(await cacheOf('/deploy-manifest.json'), 'no-cache');
  }, skip: skipWithoutApache);
}
