import 'dart:convert';
import 'dart:io';

import '../../tool/release/assemble.dart';
import '../../tool/release/html_site.dart';
import '../../tool/release/release_manifest.dart';

const loaderCode = 'navigator.serviceWorker.register(url)';

void putFiles(Directory folder, Map<String, String> files) {
  files.forEach((path, contents) {
    File('${folder.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(contents);
  });
}

/// Small builds of the games and of the phone, side by side in [home], with
/// one of everything a real one has.
void putSampleBuilds(Directory home) {
  putFiles(gamesIn(home), _sampleBuild);
  putFiles(phoneIn(home), _sampleBuild);
}

Directory gamesIn(Directory home) => Directory('${home.path}/games');
Directory phoneIn(Directory home) => Directory('${home.path}/phone');

final Map<String, String> _sampleBuild = {
  'index.html': '<script>const appFolder = "/";\n$loaderCode\nload();</script>',
  '404.html': 'page not found',
  'index.md': 'the profile',
  '.htaccess': File('web/.htaccess').readAsStringSync(),
  'robots.txt': 'User-agent: *',
  'icons/favicon-32x32.png': 'icon',
  'resume.pdf': 'resume',
  'main.dart.js': 'app',
  'main.dart.js_1.part.js': 'game',
  'assets/FontManifest.json': jsonEncode([
    for (final family in [
      'MaterialIcons',
      'IBMPlexMono',
      'Poppins',
      'Roboto',
      'packages/font_awesome_flutter/FontAwesomeBrands',
      'BunkPixel',
    ])
      {'family': family, 'fonts': <Object>[]},
  ]),
  'assets/assets/audio/neon_protocol/step.mp3': 'a step',
  'canvaskit/canvaskit.wasm': 'unused',
  'flutter.js': '$loaderCode\n',
  'flutter_bootstrap.js': 'the loader',
  'flutter_service_worker.js': 'generated',
  '.last_build_id': 'id',
};

/// The HTML pages for [slugs], and the snapshot they came from.
HtmlSite sampleHtml(
  Directory home, {
  List<String> slugs = const ['a-post'],
  Map<String, String> redirects = const {},
  String style = 'style.1.css',
}) {
  final build = Directory('${home.path}/dist');
  if (build.existsSync()) build.deleteSync(recursive: true);
  putFiles(build, {
    'index.html': '<section data-phone-app="/">the home page</section>',
    'blog.html': 'the list',
    'sitemap.xml': '<urlset/>',
    '_astro/$style': 'css',
    for (final slug in slugs) 'blog/$slug.html': 'the post $slug',
  });
  final snapshot = File('${home.path}/snapshot.json')
    ..writeAsStringSync(
      jsonEncode({
        'hash': slugs.join(),
        'posts': [
          for (final slug in slugs)
            {'id': 'id of $slug', 'slug': slug, 'formerSlugs': <String>[]},
        ],
        'redirects': [
          for (final MapEntry(key: from, value: to) in redirects.entries)
            {'from': from, 'to': to},
        ],
      }),
    );
  return HtmlSite.read(build: build, snapshot: snapshot);
}

ReleaseManifest assembleSample({
  required Directory home,
  required Directory into,
  DateTime? builtAt,
  Directory? previous,
  HtmlSite? html,
}) => assembleSite(
  gamesBuild: gamesIn(home),
  phoneBuild: phoneIn(home),
  output: into,
  commit: '2817c1a6457de186679b99c22b9099a366b2a2cb',
  builtAt: builtAt ?? DateTime.utc(2026, 12, 29, 3, 22, 54, 120),
  previous: previous,
  html: html ?? sampleHtml(home),
);
