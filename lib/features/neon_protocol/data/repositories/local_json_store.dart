import 'dart:convert';

import 'package:universal_html/html.dart' as html;

/// JSON values in the browser's storage. The game must run without it, so
/// what cannot be read is null, and what cannot be saved is kept in memory
/// until the page closes.
class LocalJsonStore {
  LocalJsonStore(this._key, {Map<String, String> Function()? storage})
    : _storage = storage ?? _browserStorage;

  final String _key;
  final Map<String, String> Function() _storage;
  String? _unsaved;

  static Map<String, String> _browserStorage() => html.window.localStorage;

  Object? read() {
    try {
      final stored = _unsaved ?? _storage()[_key];
      return stored == null ? null : jsonDecode(stored);
    } on Object {
      return null;
    }
  }

  void write(Object value) {
    final encoded = jsonEncode(value);
    try {
      _storage()[_key] = encoded;
      _unsaved = null;
    } on Object {
      _unsaved = encoded;
    }
  }
}
