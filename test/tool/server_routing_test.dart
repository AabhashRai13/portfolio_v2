import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/apache_site.dart';

const _home = 'the home page';
const _games = 'the games';
const _missing = 'page not found';

/// An address, then the status and either where it leads or what it shows.
const _answers = <String, (int, String)>{
  '/': (200, _home),
  '/index.html': (301, '/'),
  '/index': (404, _missing),
  '/work': (200, 'an HTML page'),
  '/work/': (301, '/work'),
  '/work/all': (301, '/work'),
  '/work/nope': (404, _missing),
  '/work.html': (301, '/work'),
  '/about': (200, 'an HTML page'),
  '/contact': (200, 'an HTML page'),
  '/newsletter': (200, 'an HTML page'),
  '/blog': (200, 'the list'),
  '/blog/': (301, '/blog'),
  '/blog/a-post': (200, 'the post'),
  '/blog/no-such-post': (404, _missing),
  '/pages/blog/a-post': (404, _missing),
  '/services': (200, 'the services'),
  '/services/': (301, '/services'),
  '/services/nope': (404, _missing),
  '/blog/a-post/?utm=x&b=1': (301, '/blog/a-post?utm=x&b=1'),
  '/blog/a-post.html': (301, '/blog/a-post'),
  '/blog/a/b': (404, _missing),
  '/game': (200, _games),
  '/game/bunk': (200, _games),
  '/game/nope': (404, _missing),
  '/content': (301, '/'),
  '/404': (404, _missing),
  '/nope': (404, _missing),
  '/robots.txt': (200, 'User-agent'),
  '/blog-media/cover.png': (200, 'picture'),
  '/game-app/0123456789ab/assets/player.html': (200, 'video player'),
  '/phone-app/0123456789ab/nope.js': (404, _missing),
};

void main() {
  group('Apache', skip: skipWithoutApache, () {
    late Directory root;
    late ApacheSite site;

    setUpAll(() async {
      root = await Directory.systemTemp.createTemp('site_');
      void write(String path, String contents) => File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(contents);
      write('.htaccess', File('web/.htaccess').readAsStringSync());
      write('index.html', _home);
      write('pages/game.html', _games);
      write('404.html', _missing);
      write('index.md', 'the profile');
      write('robots.txt', 'User-agent: *');
      write('resume.pdf', 'resume');
      write('icons/favicon-32x32.png', 'icon');
      write('blog-media/cover.png', 'picture');
      write('pages/blog.html', 'the list');
      for (final page in [
        'work',
        'about',
        'contact',
        'newsletter',
      ]) {
        write('pages/$page.html', 'an HTML page');
      }
      write('pages/services.html', 'the services');
      write('pages/blog/a-post.html', 'the post');
      write('game-app/0123456789ab/assets/player.html', 'video player');
      site = await ApacheSite.serve(root);
    });

    tearDownAll(() async {
      await site.stop();
      await root.delete(recursive: true);
    });

    for (final MapEntry(key: path, value: (status, outcome))
        in _answers.entries) {
      test('$path answers $status with $outcome', () async {
        final answer = await site.get(path);
        expect(answer.status, status);
        if (status == 301) {
          expect(answer.location, '${site.address.origin}$outcome');
        } else {
          expect(answer.body, contains(outcome));
        }
      });
    }

    for (final (path, clean) in [
      ('/', '/'),
      ('/work/', '/work'),
      ('/index.html', '/'),
      ('/blog/a-post.html', '/blog/a-post'),
      ('/blog/a-post/?utm=x', '/blog/a-post?utm=x'),
    ]) {
      test('www$path goes straight to the clean address', () async {
        final answer = await site.get(
          path,
          headers: {'Host': 'www.aabhashrai.com'},
        );
        expect(answer.status, 301);
        expect(answer.location, 'https://aabhashrai.com$clean');
      });
    }

    test('a folder is never sent back and forth over its slash', () async {
      final withSlash = await site.get('/icons/');
      expect(withSlash.status, isNot(301));
    });

    test(
      'an address cannot be used to send a visitor to another site',
      () async {
        for (final path in ['//evil.example/', '//evil.example/a.html']) {
          final location = (await site.get(path)).location;
          expect(
            location == null || location.startsWith(site.address.origin),
            isTrue,
            reason: '$path led to $location',
          );
        }
      },
    );

    test('the home page answers in Markdown to those who ask for it', () async {
      final answer = await site.get('/', headers: {'Accept': 'text/markdown'});
      expect(answer.body, 'the profile');
      expect(answer.headers['vary'], contains('Accept'));
    });

    test(
      'the home page names its guide, and its Markdown names the page',
      () async {
        final page = await site.get('/');
        expect(page.headers['link'], '</llms.txt>; rel=describedby');
        final profile = await site.get('/index.md');
        expect(
          profile.headers['link'],
          '<https://aabhashrai.com/>; rel=canonical',
        );
      },
    );

    test('files with fixed names are checked on every visit', () async {
      for (final path in [
        '/',
        '/work',
        '/robots.txt',
        '/resume.pdf',
        '/icons/favicon-32x32.png',
      ]) {
        final answer = await site.get(path);
        expect(answer.headers['cache-control'], 'no-cache', reason: path);
      }
    });

    test('blog pictures are left to the host', () async {
      final answer = await site.get('/blog-media/cover.png');
      expect(answer.headers, isNot(contains('cache-control')));
    });
  });
}
