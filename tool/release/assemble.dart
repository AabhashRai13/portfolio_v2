import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'release_manifest.dart';

/// A release being put together. It refuses anything that would overwrite
/// another file or reach the folder of hand-uploaded blog pictures.
class ReleaseFolder {
  ReleaseFolder(this.directory);

  static const String blogPictures = 'blog-media/';

  final Directory directory;

  void add(File source, String path) => _place(path, source.copySync);

  void addText(String path, String contents) =>
      _place(path, (target) => File(target).writeAsStringSync(contents));

  void _place(String path, void Function(String target) write) {
    if (path.startsWith(blogPictures)) {
      throw ReleaseException('$path: blog pictures are uploaded by hand');
    }
    final target = File('${directory.path}/$path');
    if (target.existsSync()) {
      throw ReleaseException('Two files want to be $path');
    }
    target.parent.createSync(recursive: true);
    write(target.path);
  }
}

const _serverRules = '.htaccess';
const _page = 'index.html';
const _worker = 'flutter_service_worker.js';
const _appFolderSetting = 'const appFolder = "/";';

/// Flutter writes these too, but the page already holds the loader, CanvasKit
/// comes from Google, and the worker is replaced by our own copy.
final _leftOut = RegExp(
  r'^(canvaskit/|flutter\.js$|flutter_bootstrap\.js$|\.last_build_id$|flutter_service_worker\.js$)',
);
final _appFile = RegExp(r'^(main\.dart\.js(_\d+\.part\.js)?$|assets/)');

const _keepForAYear = '''
<IfModule mod_headers.c>
  <FilesMatch ".">
    Header set Cache-Control "public, max-age=31536000, immutable"
  </FilesMatch>
</IfModule>
''';

ReleaseManifest assembleSite({
  required Directory flutterBuild,
  required Directory output,
  required String commit,
  required DateTime builtAt,
  Directory? previous,
}) {
  _startAfresh(output);
  final release = ReleaseFolder(output);
  final built = filesIn(flutterBuild)
    ..removeWhere((path, _) => _leftOut.hasMatch(path));
  if (!built.containsKey(_serverRules) || !built.containsKey(_page)) {
    throw ReleaseException('${flutterBuild.path} is not a finished web build');
  }

  final app = {
    for (final MapEntry(key: path, value: file) in built.entries)
      if (_appFile.hasMatch(path)) path: file,
  };
  final appFolder = 'app/${_nameFor(app)}';
  app.forEach((path, file) => release.add(file, '$appFolder/$path'));
  release.addText('$appFolder/$_serverRules', _keepForAYear);

  for (final MapEntry(key: path, value: file) in built.entries) {
    if (app.containsKey(path)) continue;
    if (path == _page) {
      release.addText(path, _pointedAt(appFolder, file.readAsStringSync()));
    } else {
      release.add(file, path);
    }
  }
  release.add(File('tool/release/$_worker'), _worker);
  _refuseServiceWorkers(output, flutterBuild);

  final id = '${_stamp(builtAt)}-${commit.substring(0, 7)}';
  final manifest = ReleaseManifest(
    id: id,
    commit: commit,
    builtAt: builtAt,
    appFolder: appFolder,
    files: const {},
  );
  return _finish(output, manifest, previous: previous);
}

/// Marks a stored release as a rollback and carries the app of the release it
/// replaces, so pages already open keep working.
ReleaseManifest prepareRollback({
  required Directory release,
  required Directory replaced,
}) {
  final stored = ReleaseManifest.readFrom(release);
  return _finish(
    release,
    ReleaseManifest(
      id: stored.id,
      commit: stored.commit,
      builtAt: stored.builtAt,
      appFolder: stored.appFolder,
      carriedFolders: stored.carriedFolders,
      files: const {},
      isRollback: true,
    ),
    previous: replaced,
  );
}

ReleaseManifest _finish(
  Directory output,
  ReleaseManifest draft, {
  Directory? previous,
}) {
  final carried = {...draft.carriedFolders};
  if (previous != null) {
    final folder = ReleaseManifest.readFrom(previous).appFolder;
    if (folder != draft.appFolder && carried.add(folder)) {
      final release = ReleaseFolder(output);
      filesIn(
        Directory('${previous.path}/$folder'),
      ).forEach((path, file) => release.add(file, '$folder/$path'));
    }
  }
  final manifest = ReleaseManifest(
    id: draft.id,
    commit: draft.commit,
    builtAt: draft.builtAt,
    appFolder: draft.appFolder,
    carriedFolders: carried.toList(),
    isRollback: draft.isRollback,
    files: {
      for (final MapEntry(key: path, value: file) in filesIn(output).entries)
        if (path != ReleaseManifest.fileName) path: hashOf(file),
    },
  )..writeTo(output);
  return manifest;
}

void _startAfresh(Directory output) {
  if (output.existsSync()) output.deleteSync(recursive: true);
  output.createSync(recursive: true);
}

String _nameFor(Map<String, File> app) {
  final contents = [
    for (final MapEntry(key: path, value: file) in app.entries)
      '$path ${hashOf(file)}',
  ].join('\n');
  return sha256.convert(utf8.encode(contents)).toString().substring(0, 12);
}

String _pointedAt(String appFolder, String page) {
  if (_appFolderSetting.allMatches(page).length != 1) {
    throw const ReleaseException(
      '$_page must hold "$_appFolderSetting" exactly once',
    );
  }
  return page.replaceFirst(
    _appFolderSetting,
    'const appFolder = "/$appFolder/";',
  );
}

/// A worker would take over every page of the site, HTML ones included.
/// Flutter's own loader knows how to register one, so its code is set aside.
void _refuseServiceWorkers(Directory output, Directory flutterBuild) {
  final loader = File('${flutterBuild.path}/flutter.js');
  final loaderCode = loader.existsSync()
      ? loader.readAsStringSync().trim()
      : '';
  for (final MapEntry(key: path, value: file) in filesIn(output).entries) {
    if (!path.endsWith('.html')) continue;
    var page = file.readAsStringSync();
    if (loaderCode.isNotEmpty) page = page.replaceAll(loaderCode, '');
    if (page.contains(
      RegExp(r'serviceWorker\.register|serviceWorkerSettings'),
    )) {
      throw ReleaseException('$path would install a service worker');
    }
  }
}

String _stamp(DateTime time) => time
    .toUtc()
    .toIso8601String()
    .replaceAll(RegExp(r'\.\d+'), '')
    .replaceAll(RegExp('[-:]'), '');
