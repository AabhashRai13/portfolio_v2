import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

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
  LiveCheck({required this.site, required this.release, HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 20);
  }

  static const int _atOnce = 6;
  static const int _attempts = 3;
  static const _pages = ['.html', '.md', '.txt', '.xml'];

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
  final HttpClient _client;

  Future<LiveReport> run() async {
    final manifest = ReleaseManifest.readFrom(release);
    final problems = <String>[];
    final notes = <String>[];

    await _checkManifest(manifest, problems);
    await _forEach(
      manifest.files.keys.where(_isPage),
      (path) => _checkPage(path, manifest.files[path]!, problems),
    );
    await _forEach(
      manifest.files.keys.where(
        (path) =>
            path.startsWith('${manifest.appFolder}/') &&
            !path.endsWith('.htaccess'),
      ),
      (path) => _checkPresent(path, problems),
    );
    await _checkAddresses(problems);
    await _checkCaching(manifest, notes);
    _client.close();
    return (problems: problems, notes: notes);
  }

  bool _isPage(String path) =>
      !path.startsWith('app/') && _pages.any(path.endsWith);

  Future<void> _checkManifest(
    ReleaseManifest manifest,
    List<String> problems,
  ) async {
    final answer = await _ask('/${ReleaseManifest.fileName}');
    try {
      final live = ReleaseManifest.fromJson(
        jsonDecode(utf8.decode(answer.body)) as Map<String, Object?>,
      );
      if (live.id != manifest.id) {
        problems.add('The site says it is ${live.id}, not ${manifest.id}.');
      }
    } on Object {
      problems.add('The site has no readable ${ReleaseManifest.fileName}.');
    }
  }

  Future<void> _checkPage(
    String path,
    String hash,
    List<String> problems,
  ) async {
    final address = switch (path) {
      'index.html' => '/',
      '404.html' => _missingAddress,
      _ when path.endsWith('.html') =>
        '/${path.substring(0, path.length - '.html'.length)}',
      _ => '/$path',
    };
    final expected = path == '404.html' ? 404 : 200;
    final answer = await _ask(address);
    if (answer.status != expected) {
      problems.add('$address answered ${answer.status}, not $expected.');
    } else if (sha256.convert(answer.body).toString() != hash) {
      problems.add('$address is not the $path that was sent.');
    }
  }

  Future<void> _checkPresent(String path, List<String> problems) async {
    final answer = await _ask('/$path', method: 'HEAD');
    if (answer.status != 200) {
      problems.add('/$path answered ${answer.status}.');
    }
  }

  Future<void> _checkAddresses(List<String> problems) async {
    for (final MapEntry(key: from, value: to) in _redirects.entries) {
      final answer = await _ask(from);
      if (answer.status != 301 || answer.location != '${site.origin}$to') {
        problems.add('$from does not redirect to $to.');
      }
    }
  }

  Future<void> _checkCaching(
    ReleaseManifest manifest,
    List<String> notes,
  ) async {
    final path = '/${manifest.appFolder}/main.dart.js';
    final cache = (await _ask(path, method: 'HEAD')).cache;
    if (cache == null || !cache.contains('immutable')) {
      notes.add('$path is not kept for a year: ${cache ?? 'no rule'}.');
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

  Future<_Answer> _ask(String path, {String method = 'GET'}) async {
    for (var attempt = 1; ; attempt++) {
      try {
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
      } on IOException catch (error) {
        if (attempt == _attempts) {
          stderr.writeln('$path: $error');
          return (status: 0, location: null, cache: null, body: const <int>[]);
        }
        await Future<void>.delayed(Duration(seconds: attempt * 2));
      }
    }
  }
}
