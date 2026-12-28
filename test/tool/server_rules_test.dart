import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the deploy ships web/.htaccess and keeps no rules of its own', () {
    final deploy = File('.github/workflows/main.yml').readAsStringSync();
    expect(deploy, contains('cp web/.htaccess build/web/.htaccess'));
    expect(deploy, isNot(contains('FilesMatch')));
  });

  test('deferred parts, which have no hash in their URL, are revalidated', () {
    final rules = File('web/.htaccess').readAsStringSync();
    expect(
      rules,
      contains(
        '<FilesMatch "\\.part\\.js\$">\n    Header set Cache-Control "no-cache"',
      ),
    );
  });

  test("the game's sheets, sounds and font, which keep their names from "
      'deploy to deploy, are revalidated', () {
    for (final name in _gameFiles) {
      expect(_cacheControlFor(name), 'no-cache', reason: name);
    }
  });

  test('icon fonts, which every build cuts down to the icons in use under the '
      'same names, are revalidated', () {
    expect(_iconFonts, hasLength(greaterThan(2)));
    for (final name in _iconFonts) {
      expect(_cacheControlFor(name), 'no-cache', reason: name);
    }
  });

  test("the rest of the site's pictures and fonts are left to the host", () {
    for (final name in _otherPicturesAndFonts) {
      expect(_cacheControlFor(name), isNull, reason: name);
    }
  });
}

final List<String> _gameFiles = [
  ..._namesIn('assets/images/neon_protocol'),
  ..._namesIn('assets/audio/neon_protocol'),
  'BunkPixel.ttf',
]..remove('CREDITS.md');

final List<String> _iconFonts = [
  'MaterialIcons-Regular.otf',
  ..._fontsOf('cupertino_icons'),
  ..._fontsOf('font_awesome_flutter'),
];

final Iterable<String> _otherPicturesAndFonts =
    [..._namesIn('assets'), ..._namesIn('web')]
        .where((name) => RegExp(r'\.(png|jpg|ico|ttf|otf)$').hasMatch(name))
        .where((name) => !_gameFiles.contains(name));

final List<RegExpMatch> _cacheRules = RegExp(
  r'<FilesMatch "(.+)">\s+Header set Cache-Control "(.+)"',
).allMatches(File('web/.htaccess').readAsStringSync()).toList();

// As the server does: FilesMatch sees a file's name without its folders, and
// a later rule's header replaces an earlier one's.
String? _cacheControlFor(String fileName) {
  String? cacheControl;
  for (final rule in _cacheRules) {
    if (RegExp(rule[1]!).hasMatch(fileName)) cacheControl = rule[2];
  }
  return cacheControl;
}

List<String> _namesIn(String directory) => Directory(directory)
    .listSync(recursive: true)
    .whereType<File>()
    .map((file) => file.uri.pathSegments.last)
    .toList();

List<String> _fontsOf(String packageName) {
  final config = File('.dart_tool/package_config.json');
  final contents =
      jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
  final package = (contents['packages'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .singleWhere((package) => package['name'] == packageName);
  final root = config.absolute.uri.resolve(package['rootUri'] as String);
  return _namesIn(
    Directory.fromUri(root).path,
  ).where((name) => RegExp(r'\.(ttf|otf)$').hasMatch(name)).toList();
}
