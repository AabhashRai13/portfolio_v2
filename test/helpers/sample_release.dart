import 'dart:io';

import '../../tool/release/assemble.dart';
import '../../tool/release/release_manifest.dart';

const loaderCode = 'navigator.serviceWorker.register(url)';

void putFiles(Directory folder, Map<String, String> files) {
  files.forEach((path, contents) {
    File('${folder.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(contents);
  });
}

/// A small web build with one of everything a real one has.
void putSampleBuild(Directory build) => putFiles(build, {
  'index.html': '<script>const appFolder = "/";\n$loaderCode\nload();</script>',
  '404.html': 'page not found',
  'index.md': 'the profile',
  '.htaccess': File('web/.htaccess').readAsStringSync(),
  'robots.txt': 'User-agent: *',
  'icons/favicon-32x32.png': 'icon',
  'resume.pdf': 'resume',
  'main.dart.js': 'app',
  'main.dart.js_1.part.js': 'game',
  'assets/fonts.json': '{}',
  'canvaskit/canvaskit.wasm': 'unused',
  'flutter.js': '$loaderCode\n',
  'flutter_bootstrap.js': loaderCode,
  'flutter_service_worker.js': 'generated',
  '.last_build_id': 'id',
});

ReleaseManifest assembleSample({
  required Directory build,
  required Directory into,
  DateTime? builtAt,
  Directory? previous,
}) => assembleSite(
  flutterBuild: build,
  output: into,
  commit: '2817c1a6457de186679b99c22b9099a366b2a2cb',
  builtAt: builtAt ?? DateTime.utc(2026, 12, 29, 3, 22, 54, 120),
  previous: previous,
);
