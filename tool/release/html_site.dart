import 'dart:convert';
import 'dart:io';

import 'assemble.dart';
import 'release_manifest.dart';

/// The pages Astro wrote, and the posts they were written from.
class HtmlSite {
  HtmlSite._(this._files, this.posts, this.postsHash, this._redirects);

  factory HtmlSite.read({required Directory build, required File snapshot}) {
    final taken =
        jsonDecode(snapshot.readAsStringSync()) as Map<String, Object?>;
    final files = filesIn(build);
    final posts = [
      for (final post in (taken['posts']! as List).cast<Map<String, Object?>>())
        (
          id: post['id']! as String,
          slug: post['slug']! as String,
          formerSlugs: (post['formerSlugs']! as List).cast<String>(),
        ),
    ];
    for (final (id: _, :slug, formerSlugs: _) in posts) {
      if (!files.containsKey('blog/$slug.html')) {
        throw ReleaseException('The post $slug has no page in ${build.path}');
      }
    }
    return HtmlSite._(files, posts, taken['hash']! as String, [
      for (final redirect
          in (taken['redirects']! as List).cast<Map<String, Object?>>())
        (from: redirect['from']! as String, to: redirect['to']! as String),
    ]);
  }

  /// Pages have a folder of their own on the server. A page beside a folder of
  /// the same name, such as /blog and /blog/a-post, would confuse it.
  static const String pagesFolder = 'pages/';
  static const String assetsFolder = '_astro/';
  static const String _redirectsGoHere = '  # Former blog addresses go here.\n';
  static final RegExp _appRoutes = RegExp(
    r'RewriteRule (\S+) /index\.html \[L\]',
  );

  final Map<String, File> _files;
  final List<LivePost> posts;
  final String postsHash;
  final List<({String from, String to})> _redirects;

  static bool isAsset(String path) =>
      path.startsWith(assetsFolder) && !path.endsWith('.htaccess');

  static String addressOf(String path) =>
      '/${path.substring(pagesFolder.length, path.length - '.html'.length)}';

  void addTo(ReleaseFolder release, {required String assetRules}) {
    _files.forEach(
      (path, file) => release.add(
        file,
        path.endsWith('.html') ? '$pagesFolder$path' : path,
      ),
    );
    release.addText('$assetsFolder.htaccess', assetRules);
  }

  /// The server's rules with a redirect for every address a post used to have.
  String rulesWithRedirects(String rules) {
    _refuseSharedAddresses(rules);
    if (_redirectsGoHere.allMatches(rules).length != 1) {
      throw const ReleaseException('.htaccess has no place for redirects');
    }
    return rules.replaceFirst(
      _redirectsGoHere,
      [
        for (final (:from, :to) in _redirects)
          '  RewriteRule ^blog/$from\$ /blog/$to [R=301,L]\n',
      ].join(),
    );
  }

  void _refuseSharedAddresses(String rules) {
    final routes = [
      for (final rule in _appRoutes.allMatches(rules)) RegExp(rule[1]!),
    ];
    for (final path in _files.keys.where((path) => path.endsWith('.html'))) {
      final address = addressOf('$pagesFolder$path');
      if (routes.any((route) => route.hasMatch(address.substring(1)))) {
        throw ReleaseException('$address is both an HTML page and in the app');
      }
    }
  }
}
