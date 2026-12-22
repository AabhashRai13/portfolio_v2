import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

/// The crosshair and everything that flashes over the view when something
/// happens to the player.
class ScreenEffects {
  ScreenEffects({this.reducedMotion = false});

  static const double _hitSeconds = 0.18;
  static const double _killSeconds = 0.4;
  static const double _damageSeconds = 0.55;
  static const double _arcSeconds = 1.1;
  static const double _shakeSeconds = 0.35;
  static const double _hurtShake = 0.8;
  static const double _killShake = 0.35;
  static const double _arcSweep = 0.95;

  bool reducedMotion;

  double _recoil = 0;
  double _recoilSeconds = 1;
  WeaponType _firedWeapon = WeaponType.pulseBlaster;
  double _shake = 0;
  double _damage = 0;
  ({double remaining, bool isKill}) _marker = (remaining: 0, isKill: false);
  final List<_DamageArc> _arcs = [];

  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;
  final Paint _dotPaint = Paint()..color = NeonPalette.cyanCore;
  final Paint _edgePaint = Paint();
  Gradient? _edge;
  Size? _edgeSize;

  @visibleForTesting
  Gradient? get edgeGradient => _edge;

  /// Kick of the last shot, from 1 down to 0.
  double get recoil => _recoil;

  WeaponType get firedWeapon => _firedWeapon;

  /// Strength of the camera shake, from 0 to 1.
  double get shake => reducedMotion ? 0 : _shake;

  void onEvent(GameEvent event) {
    switch (event.type) {
      case GameEventType.shotFired:
        _kick(event.weapon ?? WeaponType.pulseBlaster);
      case GameEventType.enemyHit:
        _mark(isKill: false);
      case GameEventType.enemyDestroyed:
        _mark(isKill: true);
        _shakeBy(_killShake);
      case GameEventType.playerHurt:
        _damage = 1;
        _arcs.add(_DamageArc(event.bearing));
        _shakeBy(_hurtShake);
      case GameEventType.emptyClip ||
          GameEventType.reloadStarted ||
          GameEventType.wallHit ||
          GameEventType.enemyAlerted ||
          GameEventType.boltFired ||
          GameEventType.pickupCollected ||
          GameEventType.cellCollected ||
          GameEventType.weaponCollected ||
          GameEventType.doorOpened ||
          GameEventType.chargerUsed ||
          GameEventType.extractionUnlocked:
        break;
    }
  }

  void update(double dt) {
    _recoil = math.max(0, _recoil - dt / _recoilSeconds);
    _shake = math.max(0, _shake - dt / _shakeSeconds);
    _damage = math.max(0, _damage - dt / _damageSeconds);
    _marker = (
      remaining: math.max(0, _marker.remaining - dt),
      isKill: _marker.isKill,
    );
    for (final arc in _arcs) {
      arc.age += dt;
    }
    _arcs.removeWhere((arc) => arc.age >= _arcSeconds);
  }

  void render(Canvas canvas, Size size) {
    _drawDamageEdge(canvas, size);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(math.min(1.4, math.max(1, size.shortestSide / 500)));
    _drawArcs(canvas);
    _drawCrosshair(canvas);
    _drawMarker(canvas);
    canvas.restore();
  }

  void dispose() => _releaseEdge();

  void _releaseEdge() {
    _edgePaint.shader = null;
    _edge?.dispose();
    _edge = null;
    _edgeSize = null;
  }

  void _kick(WeaponType weapon) {
    _firedWeapon = weapon;
    _recoil = 1;
    _recoilSeconds = switch (weapon) {
      WeaponType.pulseBlaster => 0.18,
      WeaponType.arcRepeater => 0.1,
      WeaponType.railLance => 0.5,
    };
    if (weapon == WeaponType.railLance) _shakeBy(0.5);
  }

  void _mark({required bool isKill}) {
    final isShowingKill = _marker.isKill && _marker.remaining > 0;
    if (isShowingKill && !isKill) return;
    _marker = (
      remaining: isKill ? _killSeconds : _hitSeconds,
      isKill: isKill,
    );
  }

  void _shakeBy(double strength) => _shake = math.max(_shake, strength);

  void _drawCrosshair(Canvas canvas) {
    final gap = 6 + _recoil * 7;
    for (var side = 0; side < 4; side++) {
      canvas
        ..save()
        ..rotate(side * math.pi / 2);
      _drawTick(canvas, gap, gap + 7, NeonPalette.cyanCore, width: 2);
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, 1.3, _dotPaint);
  }

  void _drawMarker(Canvas canvas) {
    final (:remaining, :isKill) = _marker;
    if (remaining <= 0) return;
    final fading = remaining / (isKill ? _killSeconds : _hitSeconds);
    final color = (isKill ? NeonPalette.red : NeonPalette.white).withValues(
      alpha: math.min(1, fading * 2),
    );
    final start = isKill ? 9 + (1 - fading) * 8 : 8.0;
    final length = isKill ? 15.0 : 9.0;
    for (var side = 0; side < 4; side++) {
      canvas
        ..save()
        ..rotate(math.pi / 4 + side * math.pi / 2);
      _drawTick(
        canvas,
        start,
        start + length,
        color,
        width: isKill ? 4 : 2.5,
      );
      canvas.restore();
    }
  }

  /// The dark edge keeps the tick visible on bright walls.
  void _drawTick(
    Canvas canvas,
    double from,
    double to,
    Color color, {
    required double width,
  }) {
    canvas
      ..drawLine(
        Offset(from - 1, 0),
        Offset(to + 1, 0),
        _stroke
          ..color = NeonPalette.recess.withValues(alpha: color.a * 0.6)
          ..strokeWidth = width + 2,
      )
      ..drawLine(
        Offset(from, 0),
        Offset(to, 0),
        _stroke
          ..color = color
          ..strokeWidth = width,
      );
  }

  void _drawArcs(Canvas canvas) {
    for (final arc in _arcs) {
      final fading = 1 - arc.age / _arcSeconds;
      final start = arc.bearing - math.pi / 2 - _arcSweep / 2;
      for (final (radius, width, strength) in const [
        (96.0, 12.0, 0.3),
        (92.0, 5.0, 1.0),
      ]) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: radius),
          start,
          _arcSweep,
          false,
          _stroke
            ..color = NeonPalette.red.withValues(alpha: fading * strength)
            ..strokeWidth = width,
        );
      }
    }
  }

  void _drawDamageEdge(Canvas canvas, Size size) {
    if (_damage <= 0) return;
    if (size != _edgeSize) {
      _releaseEdge();
      _edgeSize = size;
      _edgePaint.shader = _edge = _edgeGradient(size);
    }
    final strength = _damage * (reducedMotion ? 0.5 : 1);
    canvas.drawRect(
      Offset.zero & size,
      _edgePaint..color = NeonPalette.white.withValues(alpha: strength),
    );
  }

  static Gradient _edgeGradient(Size size) => Gradient.radial(
    size.center(Offset.zero),
    size.longestSide * 0.62,
    [
      NeonPalette.red.withValues(alpha: 0),
      NeonPalette.red.withValues(alpha: 0.12),
      NeonPalette.red.withValues(alpha: 0.75),
    ],
    const [0.4, 0.62, 1],
  );
}

class _DamageArc {
  _DamageArc(this.bearing);

  final double bearing;
  double age = 0;
}
