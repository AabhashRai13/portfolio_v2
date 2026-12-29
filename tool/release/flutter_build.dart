import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'release_manifest.dart';

const phoneApps = 'phone-app/';
const gameApps = 'game-app/';

/// Flutter writes these too, but CanvasKit comes from Google, and the worker is
/// replaced by our own copy.
final _leftOut = RegExp(
  r'^(canvaskit/|flutter\.js$|flutter_bootstrap\.js$|\.last_build_id$|flutter_service_worker\.js$)',
);
final _appFile = RegExp(r'^(main\.dart\.js(_\d+\.part\.js)?$|assets/)');

/// One of the two Flutter apps, in a folder named after what it holds.
class FlutterApp {
  FlutterApp._(this._files, String apps) : folder = '$apps${_nameFor(_files)}';

  factory FlutterApp.games(Map<String, File> build) => FlutterApp._({
    for (final MapEntry(key: path, value: file) in build.entries)
      if (_appFile.hasMatch(path)) path: file.readAsBytesSync(),
  }, gameApps);

  /// The home page loads this one with Flutter's own loader, so that comes too.
  /// What only the games need stays behind: Flutter would load all their fonts
  /// before drawing the phone.
  factory FlutterApp.phone(Map<String, File> build) => FlutterApp._({
    for (final MapEntry(key: path, value: file) in build.entries)
      if (path == _loader)
        path: file.readAsBytesSync()
      else if (path == _fontList)
        path: _phoneFontsOf(file)
      else if (_appFile.hasMatch(path) && !_onlyForGames.hasMatch(path))
        path: file.readAsBytesSync(),
  }, phoneApps);

  static const _loader = 'flutter_bootstrap.js';
  static const _fontList = 'assets/FontManifest.json';
  static const _phoneFonts = {
    'MaterialIcons',
    'IBMPlexMono',
    'Poppins',
    'Roboto',
    'packages/font_awesome_flutter/FontAwesomeBrands',
  };
  static final _onlyForGames = RegExp(
    '^assets/assets/(audio/|images/neon_protocol/|fonts/(Archivo|BunkPixel))',
  );

  final Map<String, List<int>> _files;

  /// Such as `game-app/0123456789ab`.
  final String folder;

  static bool isIn(String path) =>
      path.startsWith(phoneApps) || path.startsWith(gameApps);

  Iterable<MapEntry<String, List<int>>> get files => _files.entries;

  static List<int> _phoneFontsOf(File list) {
    final families = (jsonDecode(list.readAsStringSync()) as List)
        .cast<Map<String, Object?>>();
    final kept = [
      for (final family in families)
        if (_phoneFonts.contains(family['family'])) family,
    ];
    final missing = _phoneFonts.difference({
      for (final family in kept) family['family'],
    });
    if (missing.isNotEmpty) {
      throw ReleaseException('The phone has no ${missing.join(', ')} font');
    }
    return utf8.encode(jsonEncode(kept));
  }

  static String _nameFor(Map<String, List<int>> files) {
    final contents = [
      for (final MapEntry(key: path, value: bytes) in files.entries)
        '$path ${sha256.convert(bytes)}',
    ].join('\n');
    return sha256.convert(utf8.encode(contents)).toString().substring(0, 12);
  }
}

/// What a build holds besides the app: the files of `web/`.
Map<String, File> webFilesOf(Map<String, File> build) => {
  for (final MapEntry(key: path, value: file) in build.entries)
    if (!_leftOut.hasMatch(path) && !_appFile.hasMatch(path)) path: file,
};
