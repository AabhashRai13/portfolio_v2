import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves the project's assets as the test binding does until the test ends,
/// apart from those that are [missing], and tells [onRequest] of each one
/// asked for.
void serveAssets({
  bool Function(String asset) missing = _none,
  void Function(String asset)? onRequest,
}) {
  _serve(missing, onRequest);
  addTearDown(() => _serve(_none, null));
}

void _serve(
  bool Function(String asset) missing,
  void Function(String asset)? onRequest,
) {
  final folder = Platform.environment['UNIT_TEST_ASSETS']!;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) {
        final asset = Uri.decodeFull(
          utf8.decode(message!.buffer.asUint8List()),
        );
        onRequest?.call(asset);
        final file = File('$folder/$asset');
        return SynchronousFuture(
          missing(asset) || !file.existsSync()
              ? null
              : ByteData.sublistView(file.readAsBytesSync()),
        );
      });
}

bool _none(String asset) => false;

bool isWalkSheet(String asset) =>
    asset.startsWith('assets/images/neon_protocol/') && asset.endsWith('.png');
