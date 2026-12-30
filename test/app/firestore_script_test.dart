import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Holds Firestore ready without using it.
const _locator = 'lib/app/di/service_locator.dart';

final _import = RegExp('package:cloud_firestore/');
final _lookup = RegExp('get(It)?<FirebaseFirestore>');

void main() {
  test('the browser loads Firestore exactly when the app uses it', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && _usesFirestore(file)) file.path,
    ];
    final isLeftOut = File('web/index.html').readAsStringSync().contains(
      "flutterfire_ignore_scripts = ['firestore']",
    );
    expect(
      isLeftOut,
      users.isEmpty,
      reason:
          'web/index.html leaves the Firestore script out, which breaks '
          'every use of it. Used by: ${users.join(', ')}',
    );
  });
}

bool _usesFirestore(File file) {
  final code = file.readAsStringSync();
  return code.contains(_lookup) ||
      (file.path != _locator && code.contains(_import));
}
