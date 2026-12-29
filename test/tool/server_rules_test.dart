import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/app/router/app_routes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('deploys wait for each other, and none is dropped or cut short', () {
    final deploy = File('.github/workflows/deploy.yml').readAsStringSync();
    expect(deploy, contains('cancel-in-progress: false'));
    expect(deploy, contains('queue: max'));
    expect(deploy, isNot(contains('FilesMatch')));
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

final List<RegExp> _appRoutesRules =
    RegExp(
          r'RewriteRule (\S+) /index\.html \[L\]',
        )
        .allMatches(File('web/.htaccess').readAsStringSync())
        .map((rule) => RegExp(rule[1]!))
        .toList();

// As the server does: a rewrite rule sees the address without its leading
// slash, and the home page is index.html with no rewrite at all.
bool _loadsTheApp(String path) =>
    path == AppRoutes.home ||
    _appRoutesRules.any((rule) => rule.hasMatch(path.substring(1)));
