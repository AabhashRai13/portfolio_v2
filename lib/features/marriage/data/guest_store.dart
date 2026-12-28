import 'dart:math';

import 'package:my_portfolio/features/neon_protocol/data/repositories/local_json_store.dart';

/// Who this browser is at a Marriage table: a name the guest typed, and a
/// secret only this browser holds, which is what the table knows a seat by.
class GuestStore {
  GuestStore({LocalJsonStore? store, Random? random})
    : _store = store ?? LocalJsonStore('marriage.guest'),
      _random = random ?? Random.secure();

  static const int _keyBytes = 24;

  final LocalJsonStore _store;
  final Random _random;

  String get name => _saved['name'] as String? ?? '';

  set name(String name) => _store.write({..._saved, 'name': name});

  String get key {
    final saved = _saved['key'] as String?;
    if (saved != null) return saved;
    final fresh = _newKey();
    _store.write({..._saved, 'key': fresh});
    return fresh;
  }

  Map<String, dynamic> get _saved {
    final saved = _store.read();
    return saved is Map<String, dynamic> ? saved : const {};
  }

  String _newKey() => [
    for (var byte = 0; byte < _keyBytes; byte++)
      _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
