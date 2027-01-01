import 'dart:convert';
import 'dart:io';

import 'flutter_build.dart';
import 'html_site.dart';
import 'release_manifest.dart';

/// A release being put together. It refuses anything that would overwrite
/// another file or reach the folder of hand-uploaded blog pictures.
class ReleaseFolder {
  ReleaseFolder(this.directory);

  static const String blogPictures = 'blog-media/';

  final Directory directory;

  void add(File source, String path) => _place(path, source.copySync);

  void addText(String path, String contents) =>
      addBytes(path, utf8.encode(contents));

  void addBytes(String path, List<int> contents) =>
      _place(path, (target) => File(target).writeAsBytesSync(contents));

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
const _loadsGamesFrom = 'const appFolder = "/";';
const _loadsPhoneFrom = 'data-phone-app="/"';

const _keepForAYear = '''
<IfModule mod_headers.c>
  <FilesMatch ".">
    Header set Cache-Control "public, max-age=31536000, immutable"
  </FilesMatch>
</IfModule>
''';

ReleaseManifest assembleSite({
  required Directory gamesBuild,
  required Directory phoneBuild,
  required HtmlSite html,
  required Directory output,
  required String commit,
  required DateTime builtAt,
  Directory? previous,
}) {
  _startAfresh(output);
  final release = ReleaseFolder(output);
  final games = _finishedBuild(gamesBuild);
  final gameApp = FlutterApp.games(games);
  final phoneApp = FlutterApp.phone(_finishedBuild(phoneBuild));
  for (final app in [gameApp, phoneApp]) {
    for (final MapEntry(key: path, value: bytes) in app.files) {
      release.addBytes('${app.folder}/$path', bytes);
    }
    release.addText('${app.folder}/$_serverRules', _keepForAYear);
  }

  webFilesOf(games).forEach((path, file) {
    switch (path) {
      case _page:
        release.addText(
          HtmlSite.gamesPage,
          _pointedAt(gameApp, _loadsGamesFrom, file.readAsStringSync()),
        );
      case _serverRules:
        release.addText(path, html.rulesWithRedirects(file.readAsStringSync()));
      default:
        release.add(file, path);
    }
  });
  release.add(File('tool/release/$_worker'), _worker);
  html.addTo(
    release,
    assetRules: _keepForAYear,
    finishHome: (home) => _pointedAt(phoneApp, _loadsPhoneFrom, home),
  );
  _refuseServiceWorkers(output, gamesBuild);

  final id = '${_stamp(builtAt)}-${commit.substring(0, 7)}';
  final manifest = ReleaseManifest(
    id: id,
    commit: commit,
    builtAt: builtAt,
    appFolders: [phoneApp.folder, gameApp.folder],
    posts: html.posts,
    postsHash: html.postsHash,
    files: const {},
  );
  return _finish(output, manifest, previous: previous);
}

Map<String, File> _finishedBuild(Directory folder) {
  final build = filesIn(folder);
  if (!build.containsKey(_serverRules) || !build.containsKey(_page)) {
    throw ReleaseException('${folder.path} is not a finished web build');
  }
  return build;
}

/// Marks a stored release as a rollback and carries what pages already open
/// still need from the release it replaces.
///
/// The posts go back too, so one that was unpublished since would return. That
/// takes [acceptPostChanges]. [live] is what the site says it is now, which is
/// known even when the release itself, [replaced], is no longer stored.
ReleaseManifest prepareRollback({
  required Directory release,
  Directory? replaced,
  ReleaseManifest? live,
  bool acceptPostChanges = false,
}) {
  final stored = ReleaseManifest.readFrom(release);
  if (!acceptPostChanges) _refusePostChanges(stored, live);
  return _finish(
    release,
    stored.copyWith(
      isRollback: true,
      posts: _withAddressesSince(stored.posts, live?.posts ?? []),
    ),
    previous: replaced,
  );
}

/// The next deploy redirects from every address a post has ever had, and knows
/// them only from the manifest that is live by then.
List<LivePost> _withAddressesSince(List<LivePost> posts, List<LivePost> live) {
  final now = {for (final post in live) post.id: post};
  return [
    for (final (:id, :slug, :formerSlugs) in posts)
      (
        id: id,
        slug: slug,
        formerSlugs: {
          ...formerSlugs,
          ...?now[id]?.formerSlugs,
          ?now[id]?.slug,
        }.where((former) => former != slug).toList(),
      ),
  ];
}

void _refusePostChanges(ReleaseManifest stored, ReleaseManifest? live) {
  if (live == null) {
    throw const ReleaseException(
      'It is not known which posts are up, so this rollback may change them. '
      'If that is right, run it again and accept the post changes.',
    );
  }
  final before = {for (final post in stored.posts) post.slug};
  final now = {for (final post in live.posts) post.slug};
  final returning = before.difference(now);
  final leaving = now.difference(before);
  if (returning.isEmpty && leaving.isEmpty) return;
  throw ReleaseException(
    'This rollback changes which posts are up. '
    'Back: ${returning.isEmpty ? 'none' : returning.join(', ')}. '
    'Gone: ${leaving.isEmpty ? 'none' : leaving.join(', ')}. '
    'If that is right, run it again and accept the post changes.',
  );
}

ReleaseManifest _finish(
  Directory output,
  ReleaseManifest draft, {
  Directory? previous,
}) {
  final carriedFolders = {...draft.carriedFolders};
  final carriedAssets = {...draft.carriedAssets};
  if (previous != null) {
    final before = ReleaseManifest.readFrom(previous);
    final release = ReleaseFolder(output);
    for (final folder in before.appFolders) {
      if (draft.appFolders.contains(folder) || !carriedFolders.add(folder)) {
        continue;
      }
      filesIn(
        Directory('${previous.path}/$folder'),
      ).forEach((path, file) => release.add(file, '$folder/$path'));
    }
    for (final path in before.files.keys) {
      final isOwnAsset =
          HtmlSite.isAsset(path) && !before.carriedAssets.contains(path);
      if (!isOwnAsset || File('${output.path}/$path').existsSync()) continue;
      release.add(File('${previous.path}/$path'), path);
      carriedAssets.add(path);
    }
  }
  return draft.copyWith(
    carriedFolders: carriedFolders.toList(),
    carriedAssets: carriedAssets.toList(),
    files: {
      for (final MapEntry(key: path, value: file) in filesIn(output).entries)
        if (path != ReleaseManifest.fileName) path: hashOf(file),
    },
  )..writeTo(output);
}

void _startAfresh(Directory output) {
  if (output.existsSync()) output.deleteSync(recursive: true);
  output.createSync(recursive: true);
}

/// The page loads its app from the root until told where this release has it.
String _pointedAt(FlutterApp app, String setting, String page) {
  if (setting.allMatches(page).length != 1) {
    throw ReleaseException('A page must hold $setting exactly once');
  }
  return page.replaceFirst(
    setting,
    setting.replaceFirst('"/"', '"/${app.folder}/"'),
  );
}

/// Code only: a post may well explain service workers.
final _scripts = RegExp(
  r'<script\b(?![^>]*application/ld\+json)[^>]*>(.*?)</script>',
  dotAll: true,
);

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
    final code = _scripts.allMatches(page).map((script) => script[1]).join();
    if (code.contains(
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
