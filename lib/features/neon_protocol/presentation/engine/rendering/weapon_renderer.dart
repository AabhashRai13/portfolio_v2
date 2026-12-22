import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/weapon_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';

/// Draws the weapon in the player's hand, its muzzle flash and its beam.
class WeaponRenderer {
  WeaponRenderer(this._art);

  static const double _swayAcross = 5;
  static const double _swayDown = 4;
  static const double _reloadDrop = 95;
  static const double _reloadTilt = 0.3;

  /// The flash lasts for the first part of the recoil only.
  static const double _flashEnds = 0.55;

  final GameArt _art;
  final QuadBatch _flash = QuadBatch(2);
  final Paint _beam = Paint()..blendMode = BlendMode.plus;

  /// The flash and beam are those of [firedWeapon], even when the player has
  /// already switched to another.
  void render(
    Canvas canvas,
    Size size,
    Player player, {
    required double recoil,
    required WeaponType firedWeapon,
    required bool reducedMotion,
  }) {
    final weapon = player.weapons.current;
    final aim = size.center(Offset.zero);
    final scale = _scaleFor(size);
    final kick = weapon == firedWeapon ? _kickOf(weapon) * recoil : 0;
    canvas
      ..save()
      ..translate(aim.dx, size.height - _reach * scale)
      ..scale(scale * (1 + kick * (reducedMotion ? 0.4 : 1)));
    if (!reducedMotion) _sway(canvas, player.bobPhase);
    _lowerForReload(canvas, player.weapons.reloadProgress);
    canvas.translate(-weaponAim.dx, -weaponAim.dy);
    final flash = (recoil - _flashEnds) / (1 - _flashEnds);
    if (flash > 0) _drawBeam(canvas, firedWeapon, flash);
    _drawWeapon(canvas, weapon);
    if (flash > 0) _drawFlash(canvas, firedWeapon, flash);
    canvas.restore();
  }

  /// From the crosshair down to the lower edge of the weapon's frame.
  static final double _reach = weaponFrameSize.height - weaponAim.dy;

  static double _scaleFor(Size size) => math.min(
    size.height / 2 / _reach,
    size.width / 2 / (weaponFrameSize.width * 0.5),
  );

  static double _kickOf(WeaponType weapon) => switch (weapon) {
    WeaponType.pulseBlaster => 0.12,
    WeaponType.arcRepeater => 0.06,
    WeaponType.railLance => 0.26,
  };

  /// Only ever downwards, so the cut end of the arm never shows.
  static void _sway(Canvas canvas, double bobPhase) {
    final step = bobPhase / Player.stride * math.pi;
    canvas.translate(
      math.sin(step) * _swayAcross,
      (1 - math.cos(step * 2)) / 2 * _swayDown,
    );
  }

  static void _lowerForReload(Canvas canvas, double progress) {
    if (progress <= 0) return;
    final lowered = math.min<double>(1, math.sin(progress * math.pi) * 1.6);
    canvas
      ..translate(lowered * 20, lowered * _reloadDrop)
      ..rotate(lowered * _reloadTilt);
  }

  void _drawWeapon(Canvas canvas, WeaponType weapon) {
    final frame = weaponFrame(weapon);
    // The texture repeats, so its top row would show a line of the bottom one.
    final area = Rect.fromLTRB(
      frame.left + 1,
      frame.top + 1,
      frame.right - 1,
      frame.bottom,
    );
    canvas
      ..save()
      ..translate(-frame.left, -frame.top)
      ..drawRect(area, _art.weapons)
      ..drawRect(area, _art.weaponGlow)
      ..restore();
  }

  void _drawFlash(Canvas canvas, WeaponType weapon, double strength) {
    final muzzle = weaponMuzzle(weapon);
    final color = NeonPalette.weaponLight(weapon);
    final size = _flashSize(weapon) * (0.7 + 0.3 * strength);
    _addFlash(ItemSprite.glow, muzzle, size * 3, color, strength * 0.7);
    _addFlash(
      ItemSprite.flash,
      muzzle,
      size,
      Color.lerp(color, NeonPalette.white, 0.5)!,
      strength,
    );
    _flash.draw(canvas, _art.spriteGlow(isShrunk: false));
  }

  static double _flashSize(WeaponType weapon) => switch (weapon) {
    WeaponType.pulseBlaster => 52,
    WeaponType.arcRepeater => 38,
    WeaponType.railLance => 74,
  };

  void _addFlash(
    ItemSprite item,
    Offset centre,
    double size,
    Color color,
    double strength,
  ) {
    final frame = _art.item(item);
    final area = Rect.fromCircle(center: centre, radius: size / 2);
    _flash.add(
      area.left,
      area.top,
      area.right,
      area.bottom,
      u0: frame.left,
      v0: frame.top,
      u1: frame.right,
      v1: frame.bottom,
      color: color.withValues(alpha: math.min(1, strength)).toARGB32(),
    );
  }

  void _drawBeam(Canvas canvas, WeaponType weapon, double strength) {
    final muzzle = weaponMuzzle(weapon);
    final color = NeonPalette.weaponLight(weapon);
    switch (weapon) {
      case WeaponType.pulseBlaster:
        _drawRay(canvas, muzzle, 9, color, strength * 0.7);
        _drawRay(canvas, muzzle, 3.5, NeonPalette.white, strength);
      case WeaponType.arcRepeater:
        _drawLightning(canvas, muzzle, color, strength);
      case WeaponType.railLance:
        _drawRay(canvas, muzzle, 16, color, strength * 0.5);
        _drawRay(canvas, muzzle, 8, color, strength);
        _drawRay(canvas, muzzle, 3.5, NeonPalette.white, strength);
    }
  }

  /// Narrows to a point at the crosshair, as a beam into the distance does.
  void _drawRay(
    Canvas canvas,
    Offset muzzle,
    double width,
    Color color,
    double strength,
  ) {
    final across = Offset(width / 2, width / 4);
    canvas.drawPath(
      Path()..addPolygon([muzzle - across, muzzle + across, weaponAim], true),
      _beam
        ..style = PaintingStyle.fill
        ..color = color.withValues(alpha: math.min(1, strength)),
    );
  }

  void _drawLightning(
    Canvas canvas,
    Offset muzzle,
    Color color,
    double strength,
  ) {
    const kinks = 6;
    final bolt = Path()..moveTo(muzzle.dx, muzzle.dy);
    for (var kink = 1; kink <= kinks; kink++) {
      final along = kink / kinks;
      final swing = math.sin(kink * 12.9 + strength * 40) * 5 * (1 - along);
      final point = Offset.lerp(muzzle, weaponAim, along)!;
      bolt.lineTo(point.dx + swing, point.dy + swing * 0.5);
    }
    _beam.style = PaintingStyle.stroke;
    for (final (width, light) in [(3.0, color), (1.0, NeonPalette.white)]) {
      canvas.drawPath(
        bolt,
        _beam
          ..strokeWidth = width
          ..color = light.withValues(alpha: math.min(1, strength)),
      );
    }
  }
}
