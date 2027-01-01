import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'flutter_build.dart';
import 'html_site.dart';
import 'release_manifest.dart';

typedef LiveReport = ({List<String> problems, List<String> notes});

typedef _Answer = ({
  int status,
  String? location,
  String? cache,
  List<int> body,
});

/// Compares a site that is up with the release that was sent to it.
class LiveCheck {
  LiveCheck({
    required this.site,
    required this.release,
    this.patience = const Duration(seconds: 30),
    this.pause = const Duration(seconds: 3),
    HttpClient? client,
  }) : _client = client ?? HttpClient();

  static const int _atOnce = 6;
  static const int _attempts = 3;

  /// Addresses that must lead somewhere else, and where.
  static const _redirects = {
    '/index.html': '/',
    '/work/': '/work',
    '/blog/': '/blog',
    '/content': '/',
  };
  static const _missingAddress = '/no-such-page';

  final Uri site;
  final Directory release;

  /// How long one answer may take.
  final Duration patience;

  /// How long to wait before asking again.
  final Duration pause;
  final HttpClient _client;

  Future<LiveReport> run() async {
    final manifest = ReleaseManifest.readFrom(release);
    final problems = <String>[];
    final notes = <String>[];

    await _checkManifest(manifest, problems);
    await _forEach(
      manifest.files.keys.where((path) => !path.endsWith('.htaccess')),
      (path) => _checkFile(path, manifest.files[path]!, problems),
    );
    await _checkAddresses(problems);
    await _checkCaching(manifest, notes);
    _client.close(force: true);
    return (problems: problems, notes: notes);
  }

  Future<void> _checkManifest(
    ReleaseManifest manifest,
    List<String> problems,
  ) async {
    final answer = await _ask('/${ReleaseManifest.fileName}');
    try {
      final live = ReleaseManifest.fromJson(
        jsonDecode(utf8.decode(answer!.body)) as Map<String, Object?>,
      );
      if (live.id != manifest.id) {
        problems.add('The site says it is ${live.id}, not ${manifest.id}.');
      }
    } on Object {
      problems.add('The site has no readable ${ReleaseManifest.fileName}.');
    }
  }

  Future<void> _checkFile(
    String path,
    String hash,
    List<String> problems,
  ) async {
    final address = _addressOf(path);
    final expected = address == _missingAddress ? 404 : 200;
    final answer = await _ask(address);
    if (answer == null) {
      problems.add('$address did not answer.');
    } else if (answer.status != expected) {
      problems.add('$address answered ${answer.status}, not $expected.');
    } else if (sha256.convert(answer.body).toString() != hash) {
      problems.add('$address is not the $path that was sent.');
    }
  }

  /// Pages are served without their ending, but the app's own files, which may
  /// also end in `.html`, are not pages.
  String _addressOf(String path) => switch (path) {
    'index.html' => '/',
    '404.html' => _missingAddress,
    _ when path.startsWith(HtmlSite.pagesFolder) => HtmlSite.addressOf(path),
    _ when path.endsWith('.html') && !FlutterApp.isIn(path) =>
      '/${path.substring(0, path.length - '.html'.length)}',
    _ => '/$path',
  };

  Future<void> _checkAddresses(List<String> problems) async {
    for (final MapEntry(key: from, value: to) in _redirects.entries) {
      final answer = await _ask(from);
      if (answer?.status != 301 || answer?.location != '${site.origin}$to') {
        problems.add('$from does not redirect to $to.');
      }
    }
  }

  Future<void> _checkCaching(
    ReleaseManifest manifest,
    List<String> notes,
  ) async {
    final oneOfEachFolder = [
      for (final folder in manifest.appFolders) '$folder/main.dart.js',
      ?manifest.files.keys.where(HtmlSite.isAsset).firstOrNull,
    ];
    for (final path in oneOfEachFolder) {
      final cache = (await _ask('/$path', method: 'HEAD'))?.cache;
      if (cache == null || !cache.contains('immutable')) {
        notes.add('/$path is not kept for a year: ${cache ?? 'no rule'}.');
      }
    }
  }

  Future<void> _forEach(
    Iterable<String> paths,
    Future<void> Function(String path) check,
  ) async {
    final waiting = paths.toList();
    await Future.wait([
      for (var worker = 0; worker < _atOnce; worker++)
        () async {
          while (waiting.isNotEmpty) {
            await check(waiting.removeLast());
          }
        }(),
    ]);
  }

  /// Shared hosting fails or turns a request away now and then, so that counts
  /// only once it stays.
  Future<_Answer?> _ask(String path, {String method = 'GET'}) async {
    for (var attempt = 1; ; attempt++) {
      final answer = await _askOnce(path, method);
      final isSettled = answer != null && !_mayPass(answer.status);
      if (isSettled || attempt == _attempts) return answer;
      await Future<void>.delayed(pause * attempt);
    }
  }

  static bool _mayPass(int status) =>
      status >= 500 || status == HttpStatus.tooManyRequests;

  Future<_Answer?> _askOnce(String path, String method) async {
    try {
      return await _request(path, method).timeout(patience);
    } on Exception catch (error) {
      stderr.writeln('$path: $error');
      return null;
    }
  }

  Future<_Answer> _request(String path, String method) async {
    final request =
        await _client.openUrl(
            method,
            Uri.parse('${site.origin}$path'),
          )
          ..followRedirects = false;
    final response = await request.close();
    return (
      status: response.statusCode,
      location: response.headers.value(HttpHeaders.locationHeader),
      cache: response.headers.value(HttpHeaders.cacheControlHeader),
      body: [await for (final part in response) ...part],
    );
  }
}
