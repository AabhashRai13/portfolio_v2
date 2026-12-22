import 'dart:convert';

import 'package:universal_html/html.dart' as html;

/// JSON values in the browser's storage. The game must run without them, so
/// blocked, full or corrupt storage reads as null and ignores writes.
class LocalJsonStore {
  const LocalJsonStore(this._key, {Map<String, String> Function()? storage})
    : _storage = storage ?? _browserStorage;

  final String _key;
  final Map<String, String> Function() _storage;

  static Map<String, String> _browserStorage() => html.window.localStorage;

  Object? read() {
    try {
      final stored = _storage()[_key];
      return stored == null ? null : jsonDecode(stored);
    } on Object {
      return null;
    }
  }

  void write(Object value) {
    try {
      _storage()[_key] = jsonEncode(value);
    } on Object {
      return;
    }
  }
}
