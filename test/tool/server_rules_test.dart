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
}
