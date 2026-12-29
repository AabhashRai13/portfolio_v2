import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/app/router/app_routes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('every page of the app, opened or refreshed at its own address, '
      'loads the app', () {
    for (final path in _appPaths()) {
      expect(_loadsTheApp(path), isTrue, reason: path);
    }
  });

  test('an address the app does not have is left to answer 404', () {
    for (final path in ['/nope', '/work/nope', '/blog/a-post/nope', '/llms']) {
      expect(_loadsTheApp(path), isFalse, reason: path);
    }
  });

  test('the sitemap lists only pages the app has', () {
    final pages = [
      for (final path in _pagePaths()) 'https://aabhashrai.com$path',
    ];
    expect(_sitemapAddresses(), isNotEmpty);
    expect(_sitemapAddresses(), everyElement(isIn(pages)));
  });

  // Every address answers with this one HTML file, so a canonical address in it
  // would tell search engines that each blog post is the home page.
  test('the page every address shares names no canonical address', () {
    expect(
      File('web/index.html').readAsStringSync(),
      isNot(contains('rel="canonical"')),
    );
  });

  test('the sitemap lists only the home page while pages share its HTML', () {
    expect(_sitemapAddresses(), ['https://aabhashrai.com/']);
  });
}

typedef _AppRoute = ({String path, bool redirects});

final RegExp _parameter = RegExp(':[A-Za-z]+');

List<String> _appPaths() => [
  for (final route in _appRoutes())
    route.path.replaceAll(_parameter, 'any-post'),
];

List<String> _pagePaths() => [
  for (final route in _appRoutes())
    if (!route.redirects && !route.path.contains(_parameter)) route.path,
];

List<_AppRoute> _appRoutes() {
  final router = AppRouter.createRouter();
  addTearDown(router.dispose);
  return [..._routesIn(router.configuration.routes)];
}

// A shell route has no path of its own, so its routes sit under its parent's.
Iterable<_AppRoute> _routesIn(
  List<RouteBase> routes, [
  String parent = '',
]) sync* {
  for (final route in routes) {
    var path = parent;
    if (route is GoRoute) {
      path = route.path.startsWith('/') ? route.path : '$parent/${route.path}';
      yield (path: path, redirects: route.redirect != null);
    }
    yield* _routesIn(route.routes, path);
  }
}

Iterable<String> _sitemapAddresses() => RegExp(
  '<loc>(.*?)</loc>',
).allMatches(File('web/sitemap.xml').readAsStringSync()).map((m) => m[1]!);

final RegExp _appRoutesRule = RegExp(
  RegExp(
    r'RewriteRule (\S+) /index\.html \[L\]',
  ).firstMatch(File('web/.htaccess').readAsStringSync())![1]!,
);

// As the server does: a rewrite rule sees the address without its leading
// slash, and the home page is index.html with no rewrite at all.
bool _loadsTheApp(String path) =>
    path == AppRoutes.home || _appRoutesRule.hasMatch(path.substring(1));

final List<String> _gameFiles = [
  ..._namesIn('assets/images/neon_protocol'),
  ..._namesIn('assets/audio/neon_protocol'),
  'BunkPixel.ttf',
]..remove('CREDITS.md');

final List<String> _iconFonts = [
  'MaterialIcons-Regular.otf',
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
