import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/assemble.dart';
import '../../tool/release/html_site.dart';
import '../../tool/release/release_manifest.dart';
import '../helpers/apache_site.dart';
import '../helpers/sample_release.dart';

void main() {
  late Directory home;
  late Directory build;
  late Directory output;

  setUp(() async {
    home = await Directory.systemTemp.createTemp('release_');
    build = gamesIn(home);
    output = Directory('${home.path}/release');
    putSampleBuilds(home);
  });

  tearDown(() => home.delete(recursive: true));

  ReleaseManifest assemble({Directory? into, Directory? previous}) =>
      assembleSample(home: home, into: into ?? output, previous: previous);
  bool exists(String path) => File('${output.path}/$path').existsSync();
  String read(String path) => File('${output.path}/$path').readAsStringSync();
  Matcher stopsWith(String reason) => throwsA(
    isA<ReleaseException>().having(
      (e) => e.message,
      'reason',
      contains(reason),
    ),
  );

  test('each app moves into a folder named after its contents', () {
    final [phone, games] = assemble().appFolders;
    expect(phone, matches(RegExp(r'^phone-app/[0-9a-f]{12}$')));
    expect(games, matches(RegExp(r'^game-app/[0-9a-f]{12}$')));
    for (final folder in [phone, games]) {
      expect(exists('$folder/main.dart.js_1.part.js'), isTrue);
      expect(exists('$folder/assets/FontManifest.json'), isTrue);
    }
    expect(exists('main.dart.js'), isFalse);
    expect(read('index.html'), contains('data-phone-app="/$phone/"'));
    expect(read('pages/game.html'), contains('const appFolder = "/$games/";'));
  });

  test('the phone leaves behind what only the games need', () {
    final [phone, games] = assemble().appFolders;
    const sound = 'assets/assets/audio/neon_protocol/step.mp3';
    expect(exists('$games/$sound'), isTrue);
    expect(exists('$phone/$sound'), isFalse);
    expect(read('$games/assets/FontManifest.json'), contains('BunkPixel'));
    expect(
      read('$phone/assets/FontManifest.json'),
      allOf(contains('Poppins'), isNot(contains('BunkPixel'))),
    );
    expect(read('$phone/flutter_bootstrap.js'), 'the loader');
  });

  test('a phone without one of its fonts stops the release', () {
    putFiles(phoneIn(home), {'assets/FontManifest.json': '[]'});
    expect(assemble, stopsWith('The phone has no MaterialIcons'));
  });

  test('a release is named by its time and commit', () {
    expect(assemble().id, '20261229T032254Z-2817c1a');
  });

  test('the same build gives the same folder, a changed one another', () {
    final first = assemble().appFolders;
    expect(assemble().appFolders, first);
    putFiles(build, {'assets/FontManifest.json': '{"new": 1}'});
    final changed = assemble().appFolders;
    expect(changed.first, first.first, reason: 'the phone did not change');
    expect(changed.last, isNot(first.last));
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
    putFiles(build, {'main.dart.js': 'newer app'});
    final release = assemble(previous: previous);
    expect(release.carriedFolders, [old.appFolders.last]);
    expect(exists('${old.appFolders.last}/main.dart.js_1.part.js'), isTrue);

    final next = Directory('${home.path}/next');
    putFiles(build, {'main.dart.js': 'newest app'});
    expect(assemble(into: next, previous: output).carriedFolders, [
      release.appFolders.last,
    ]);
    expect(
      Directory('${next.path}/${old.appFolders.last}').existsSync(),
      isFalse,
    );
  });

  test('an app that did not change is not carried', () {
    final previous = Directory('${home.path}/previous');
    assemble(into: previous);
    expect(assemble(previous: previous).carriedFolders, isEmpty);
  });

  test('a rollback says so and carries the app it replaces', () {
    final live = Directory('${home.path}/live');
    assemble();
    putFiles(build, {'main.dart.js': 'newer app'});
    final replaced = assemble(into: live);
    final rollback = prepareRollback(
      release: output,
      replaced: live,
      live: replaced,
    );
    expect(rollback.isRollback, isTrue);
    expect(rollback.carriedFolders, [replaced.appFolders.last]);
    expect(exists('${replaced.appFolders.last}/main.dart.js'), isTrue);
    expect(
      rollback.files,
      contains('${replaced.appFolders.last}/main.dart.js'),
    );
  });

  test('HTML pages get a folder of their own, their files a year', () async {
    final release = assemble();
    expect(read('pages/blog.html'), 'the list');
    expect(read('pages/blog/a-post.html'), 'the post a-post');
    expect(release.posts.single.slug, 'a-post');

    final site = await ApacheSite.serve(output);
    addTearDown(site.stop);
    expect((await site.get('/blog/a-post')).body, 'the post a-post');
    expect((await site.get('/blog/other')).status, 404);
    expect(
      (await site.get('/_astro/style.1.css')).headers['cache-control'],
      contains('immutable'),
    );
  }, skip: skipWithoutApache);

  test('a former address of a post leads to the one it has now', () async {
    assembleSample(
      home: home,
      into: output,
      html: sampleHtml(home, redirects: {'old-name': 'a-post'}),
    );
    final site = await ApacheSite.serve(output);
    addTearDown(site.stop);
    final answer = await site.get('/blog/old-name');
    expect(answer.status, 301);
    expect(answer.location, '${site.address.origin}/blog/a-post');
  }, skip: skipWithoutApache);

  test('an open page keeps its styles for one more release', () {
    final first = Directory('${home.path}/first');
    assembleSample(home: home, into: first);
    final second = Directory('${home.path}/second');
    final carrying = assembleSample(
      home: home,
      into: second,
      previous: first,
      html: sampleHtml(home, style: 'style.2.css'),
    );
    expect(carrying.carriedAssets, ['_astro/style.1.css']);
    final third = assembleSample(
      home: home,
      into: output,
      previous: second,
      html: sampleHtml(home, style: 'style.3.css'),
    );
    expect(third.carriedAssets, ['_astro/style.2.css']);
    expect(exists('_astro/style.1.css'), isFalse);
  });

  test('a rollback that changes which posts are up has to be accepted', () {
    assembleSample(home: home, into: output, html: sampleHtml(home));
    final live = assembleSample(
      home: home,
      into: Directory('${home.path}/live'),
      html: sampleHtml(home, slugs: ['newer']),
    );
    ReleaseManifest rollBack({bool accept = false}) => prepareRollback(
      release: output,
      live: live,
      acceptPostChanges: accept,
    );
    expect(rollBack, stopsWith('Back: a-post. Gone: newer.'));
    expect(rollBack(accept: true).isRollback, isTrue);
  });

  test('a rollback has to be accepted when the live posts are unknown', () {
    assemble();
    expect(
      () => prepareRollback(release: output),
      stopsWith('not known which posts are up'),
    );
    expect(
      prepareRollback(release: output, acceptPostChanges: true).isRollback,
      isTrue,
    );
  });

  test('a rollback remembers the addresses its posts have had since', () {
    ReleaseManifest withPost(String slug, List<String> formerSlugs) =>
        assemble().copyWith(
          posts: [(id: '1', slug: slug, formerSlugs: formerSlugs)],
        );
    final live = withPost('two', ['zero', 'one']);
    withPost('one', ['zero']).writeTo(output);
    final rollback = prepareRollback(
      release: output,
      live: live,
      acceptPostChanges: true,
    );
    expect(rollback.posts.single.slug, 'one');
    expect(rollback.posts.single.formerSlugs, ['zero', 'two']);
  });

  test('an address both in the app and in HTML stops the release', () {
    final rules = File('${build.path}/.htaccess');
    rules.writeAsStringSync(
      rules.readAsStringSync().replaceFirst('^game', '^(?:blog|game)'),
    );
    expect(assemble, stopsWith('/blog is both'));
  });

  test('a post without a page stops the release', () {
    sampleHtml(home);
    File('${home.path}/dist/blog/a-post.html').deleteSync();
    expect(
      () => HtmlSite.read(
        build: Directory('${home.path}/dist'),
        snapshot: File('${home.path}/snapshot.json'),
      ),
      stopsWith('a-post has no page'),
    );
  });

  test('two files at one path stop the release', () {
    final folder = ReleaseFolder(output..createSync());
    folder.addText('about.html', 'one');
    expect(() => folder.addText('about.html', 'two'), stopsWith('about.html'));
  });

  test('a file among the blog pictures stops the release', () {
    putFiles(build, {'blog-media/cover.png': 'picture'});
    expect(assemble, stopsWith('blog-media/cover.png'));
  });

  test('a page that would install a service worker stops the release', () {
    putFiles(build, {
      'about.html': "<script>navigator.serviceWorker.register('/sw')</script>",
    });
    expect(assemble, stopsWith('about.html'));
  });

  test('a page may write about service workers', () {
    putFiles(build, {
      'about.html':
          '<script type="application/ld+json">{"headline": '
          '"serviceWorker.register"}</script>'
          "<code>navigator.serviceWorker.register('/sw')</code>",
    });
    expect(assemble, returnsNormally);
  });

  test('a page that lost its app folder setting stops the release', () {
    putFiles(build, {'index.html': '<script>load();</script>'});
    expect(assemble, stopsWith('exactly once'));
  });

  test('a release from before the split still says where its app was', () {
    final json = assemble().toJson()
      ..remove('appFolders')
      ..['appFolder'] = 'app/0123456789ab';
    expect(ReleaseManifest.fromJson(json).appFolders, ['app/0123456789ab']);
  });

  test('the tools from before the split can read a release', () {
    final json = assemble().toJson();
    expect(json['appFolder'], startsWith('game-app/'));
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
    putFiles(output, {'deploy-manifest.json': '{"id": 1}'});
    expect(() => ReleaseManifest.readFrom(output), stopsWith('broken'));
  });

  test('browsers keep the app for a year and check everything else', () async {
    final release = assemble();
    final site = await ApacheSite.serve(output);
    addTearDown(site.stop);
    Future<String?> cacheOf(String path) async =>
        (await site.get(path)).headers['cache-control'];
    for (final file in ['main.dart.js', 'assets/FontManifest.json']) {
      expect(
        await cacheOf('/${release.appFolders.last}/$file'),
        'public, max-age=31536000, immutable',
        reason: file,
      );
    }
    expect(await cacheOf('/flutter_service_worker.js'), 'no-cache');
    expect(await cacheOf('/deploy-manifest.json'), 'no-cache');
  }, skip: skipWithoutApache);
}
