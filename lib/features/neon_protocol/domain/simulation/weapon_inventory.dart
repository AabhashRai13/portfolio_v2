import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';

enum FireOutcome { fired, empty, notReady }

class WeaponInventory {
  WeaponInventory()
    : _current = WeaponType.pulseBlaster,
      _held = {WeaponType.pulseBlaster: _Held.full(WeaponType.pulseBlaster)};

  WeaponInventory._(this._current, this._held, this._reloadElapsed);

  WeaponType _current;
  final Map<WeaponType, _Held> _held;
  double? _reloadElapsed;

  WeaponType get current => _current;
  int get clip => _currentHeld.clip;
  int? get reserve => _currentHeld.reserve;
  bool get isReloading => _reloadElapsed != null;
  double get reloadProgress => (_reloadElapsed ?? 0) / _current.reloadSeconds;

  bool get hasRoomForAmmo => _held.keys.any(_hasRoomInReserve);

  _Held get _currentHeld => _held[_current]!;

  bool owns(WeaponType type) => _held.containsKey(type);

  bool canCollect(WeaponType type) => !owns(type) || _hasRoomInReserve(type);

  void collect(WeaponType type) {
    if (owns(type)) {
      _addClipToReserve(type);
    } else {
      _held[type] = _Held.full(type);
    }
  }

  bool select(WeaponType type) {
    if (type == _current || !owns(type)) return false;
    _current = type;
    _reloadElapsed = null;
    return true;
  }

  FireOutcome tryFire() {
    final held = _currentHeld;
    if (isReloading || held.cooldown > 0) return FireOutcome.notReady;
    if (held.clip == 0) return FireOutcome.empty;
    held
      ..clip -= 1
      ..cooldown = _current.interval;
    return FireOutcome.fired;
  }

  bool startReload() {
    final isClipFull = clip == _current.clipSize;
    if (isReloading || isClipFull || reserve == 0) return false;
    _reloadElapsed = 0;
    return true;
  }

  void addAmmo() => _held.keys.forEach(_addClipToReserve);

  void update(double dt) {
    for (final held in _held.values) {
      held.cooldown = math.max(0, held.cooldown - dt);
    }
    final elapsed = _reloadElapsed;
    if (elapsed == null) return;
    _reloadElapsed = elapsed + dt;
    if (_reloadElapsed! >= _current.reloadSeconds) _finishReload();
  }

  WeaponInventory copy() => WeaponInventory._(
    _current,
    _held.map((type, held) => MapEntry(type, held.copy())),
    _reloadElapsed,
  );

  bool _hasRoomInReserve(WeaponType type) {
    final reserve = _held[type]?.reserve;
    return reserve != null && reserve < type.maxReserve!;
  }

  void _addClipToReserve(WeaponType type) {
    if (!_hasRoomInReserve(type)) return;
    final held = _held[type]!;
    held.reserve = math.min(held.reserve! + type.clipSize, type.maxReserve!);
  }

  void _finishReload() {
    final held = _currentHeld;
    final missing = _current.clipSize - held.clip;
    final loaded = math.min(missing, held.reserve ?? missing);
    held.clip += loaded;
    if (held.reserve != null) held.reserve = held.reserve! - loaded;
    _reloadElapsed = null;
  }
}

class _Held {
  _Held({required this.clip, required this.reserve, this.cooldown = 0});

  _Held.full(WeaponType type)
    : this(clip: type.clipSize, reserve: type.startReserve);

  int clip;
  int? reserve;
  double cooldown;

  _Held copy() => _Held(clip: clip, reserve: reserve, cooldown: cooldown);
}
