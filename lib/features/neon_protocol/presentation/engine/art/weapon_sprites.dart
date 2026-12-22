import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// One weapon as the player holds it.
const Size weaponFrameSize = Size(192, 128);

/// Where a weapon points: the crosshair, just above its frame.
const Offset weaponAim = Offset(48, -14);

const double _focalLength = 200;

Rect weaponFrame(WeaponType weapon) => Rect.fromLTWH(
  weapon.index * weaponFrameSize.width,
  0,
  weaponFrameSize.width,
  weaponFrameSize.height,
);

/// The muzzle within the weapon's frame.
Offset weaponMuzzle(WeaponType weapon) {
  final (x, y) = switch (weapon) {
    WeaponType.pulseBlaster => _project((_gunX, -0.255), 1.16),
    WeaponType.arcRepeater => _project((_gunX, -0.26), 1.66),
    WeaponType.railLance => _project((_gunX, -0.25), 2.15),
  };
  return Offset(x, y);
}

void paintWeapons(SpriteSheet sheet) {
  for (final weapon in WeaponType.values) {
    sheet.add(
      weaponFrame(weapon),
      (brush) => _paintWeapon(_Solids(brush), weapon),
      rimLight: NeonPalette.weaponLight(weapon).withValues(alpha: 0.35),
    );
  }
}

const double _gunX = 0.2;

void _paintWeapon(_Solids solids, WeaponType weapon) => switch (weapon) {
  WeaponType.pulseBlaster => _paintPulseBlaster(solids),
  WeaponType.arcRepeater => _paintArcRepeater(solids),
  WeaponType.railLance => _paintRailLance(solids),
};

/// A blunt sidearm with its charge showing through a window on top.
void _paintPulseBlaster(_Solids solids) {
  const light = NeonPalette.cyan;
  const barrel = (_gunX, -0.255);
  solids
    ..tube(barrel, 0.058, NeonPalette.steelLight, from: 1.06, to: 1.16)
    ..tube(barrel, 0.05, light, from: 0.98, to: 1.05, isLamp: true)
    ..tube(barrel, 0.042, NeonPalette.steelDark, from: 0.86, to: 0.98)
    ..glove((_gunX, -0.4), from: 0.6, to: 0.76)
    ..block((_gunX, -0.27), 0.12, 0.1, NeonPalette.ceramic, from: 0.6, to: 0.88)
    ..side(0.12, -0.255, -0.285, NeonPalette.steelDark, from: 0.66, to: 0.86)
    ..top(-0.219, 0.06, NeonPalette.recess, from: 0.66, to: 0.86)
    ..topLamp(-0.219, 0.044, light, from: 0.67, to: 0.85)
    ..topLamp(-0.219, 0.014, NeonPalette.cyanCore, from: 0.67, to: 0.85)
    ..sights(-0.212, 0.03, at: 0.61)
    ..cap((_gunX, -0.275), 0.075, 0.05, NeonPalette.steelShadow, at: 0.6)
    ..capLamp((_gunX, -0.268), 0.05, 0.012, light, at: 0.6);
}

/// A wide body behind a stack of charged hoops.
void _paintArcRepeater(_Solids solids) {
  const light = NeonPalette.violet;
  const barrel = (_gunX, -0.26);
  solids.tube(barrel, 0.035, NeonPalette.steelLight, from: 1.55, to: 1.66);
  for (final z in const [1.4, 1.17, 0.98]) {
    solids
      ..tube(barrel, 0.064, light, from: z + 0.05, to: z + 0.16, isLamp: true)
      ..tube(barrel, 0.074, NeonPalette.ceramic, from: z, to: z + 0.05);
  }
  solids
    ..glove((_gunX, -0.42), from: 0.6, to: 0.76)
    ..block(
      (_gunX, -0.285),
      0.2,
      0.12,
      NeonPalette.graphiteLight,
      from: 0.58,
      to: 0.94,
    )
    ..block(
      (_gunX - 0.125, -0.29),
      0.07,
      0.09,
      NeonPalette.ceramicShade,
      from: 0.62,
      to: 0.84,
    )
    ..topLamp(-0.244, 0.028, light, from: 0.65, to: 0.81, offset: -0.125);
  for (final z in const [0.84, 0.76, 0.68]) {
    solids.block(
      (_gunX, -0.216),
      0.13,
      0.03,
      NeonPalette.ceramic,
      from: z,
      to: z + 0.035,
    );
  }
  solids.cap((_gunX, -0.285), 0.14, 0.07, NeonPalette.steelShadow, at: 0.58);
  for (final offset in const [-0.045, 0.0, 0.045]) {
    solids.capLamp((_gunX + offset, -0.28), 0.028, 0.034, light, at: 0.58);
  }
}

/// Two long rails with the charge burning between them.
void _paintRailLance(_Solids solids) {
  const light = NeonPalette.ember;
  for (final z in const [1.9, 1.5, 1.15]) {
    solids.block(
      (_gunX, -0.285),
      0.2,
      0.04,
      NeonPalette.graphite,
      from: z,
      to: z + 0.1,
    );
  }
  solids
    ..topLamp(-0.268, 0.09, light, from: 0.86, to: 2.1)
    ..topLamp(-0.268, 0.034, NeonPalette.amberCore, from: 0.86, to: 2.1);
  for (final offset in const [0.062, -0.062]) {
    solids.block(
      (_gunX + offset, -0.25),
      0.036,
      0.075,
      NeonPalette.steelEdge,
      from: 0.86,
      to: 2.15,
    );
  }
  solids
    ..glove((_gunX, -0.42), from: 0.6, to: 0.76)
    ..block(
      (_gunX, -0.28),
      0.17,
      0.14,
      NeonPalette.sand,
      from: 0.56,
      to: 0.88,
    )
    ..side(0.17, -0.27, -0.31, NeonPalette.sandShade, from: 0.6, to: 0.86)
    ..top(-0.209, 0.1, NeonPalette.recess, from: 0.6, to: 0.85);
  for (final z in const [0.78, 0.7, 0.62]) {
    solids.topLamp(-0.209, 0.08, light, from: z, to: z + 0.05);
  }
  solids
    ..cap((_gunX, -0.28), 0.11, 0.08, NeonPalette.steelShadow, at: 0.56)
    ..capLamp((_gunX, -0.265), 0.07, 0.014, light, at: 0.56)
    ..capLamp((_gunX, -0.295), 0.07, 0.014, light, at: 0.56);
}

Corner _project(Corner point, double z) => (
  weaponAim.dx + point.$1 / z * _focalLength,
  weaponAim.dy - point.$2 / z * _focalLength,
);

/// Solid shapes running straight away from the eye. Lengths are in arm's
/// reaches, with x to the right, y up and z ahead; paint far shapes first.
class _Solids {
  _Solids(this._brush);

  static const int _tubeSides = 10;
  static const double _bevel = 0.22;

  final SpriteBrush _brush;

  void block(
    Corner centre,
    double width,
    double height,
    Color color, {
    required double from,
    required double to,
  }) => _extrude(_bevelledBox(centre, width, height), color, from, to);

  void tube(
    Corner centre,
    double radius,
    Color color, {
    required double from,
    required double to,
    bool isLamp = false,
  }) => _extrude(
    [
      for (var side = 0; side < _tubeSides; side++)
        (
          centre.$1 + radius * math.cos(side * 2 * math.pi / _tubeSides),
          centre.$2 + radius * math.sin(side * 2 * math.pi / _tubeSides),
        ),
    ],
    color,
    from,
    to,
    isLamp: isLamp,
  );

  /// A painted band along the top of a block.
  void top(
    double y,
    double width,
    Color color, {
    required double from,
    required double to,
  }) => _brush.plate(_topBand(_gunX, y, width, from, to), color);

  void topLamp(
    double y,
    double width,
    Color color, {
    required double from,
    required double to,
    double offset = 0,
  }) => _brush.lampPlate(_topBand(_gunX + offset, y, width, from, to), color);

  /// A painted band along the left flank, the one the player can see.
  void side(
    double width,
    double upper,
    double lower,
    Color color, {
    required double from,
    required double to,
  }) {
    final flank = _gunX - width / 2;
    _brush.plate([
      _project((flank, upper), from),
      _project((flank, upper), to),
      _project((flank, lower), to),
      _project((flank, lower), from),
    ], color);
  }

  void sights(double y, double gap, {required double at}) {
    for (final offset in [-gap, gap]) {
      block(
        (_gunX + offset, y),
        0.016,
        0.024,
        NeonPalette.steelDark,
        from: at,
        to: at + 0.03,
      );
    }
  }

  /// A panel on the end that faces the player.
  void cap(
    Corner centre,
    double width,
    double height,
    Color color, {
    required double at,
  }) => _brush.plate(_capPanel(centre, width, height, at), color);

  void capLamp(
    Corner centre,
    double width,
    double height,
    Color color, {
    required double at,
  }) => _brush.lampPlate(_capPanel(centre, width, height, at), color);

  void glove(Corner centre, {required double from, required double to}) {
    final (x, y) = centre;
    block(
      (x + 0.06, y - 0.07),
      0.2,
      0.15,
      NeonPalette.steelDark,
      from: from - 0.1,
      to: to - 0.04,
    );
    for (var finger = 2; finger >= 0; finger--) {
      block(
        (x - 0.05, y + 0.07 - finger * 0.044),
        0.09,
        0.038,
        NeonPalette.graphiteLight,
        from: from + 0.03 - finger * 0.012,
        to: to,
      );
    }
  }

  static List<Corner> _topBand(
    double x,
    double y,
    double width,
    double from,
    double to,
  ) => [
    _project((x - width / 2, y), from),
    _project((x + width / 2, y), from),
    _project((x + width / 2, y), to),
    _project((x - width / 2, y), to),
  ];

  static List<Corner> _capPanel(
    Corner centre,
    double width,
    double height,
    double at,
  ) => [
    for (final corner in _bevelledBox(centre, width, height))
      _project(corner, at),
  ];

  void _extrude(
    List<Corner> profile,
    Color color,
    double from,
    double to, {
    bool isLamp = false,
  }) {
    for (var side = 0; side < profile.length; side++) {
      final start = profile[side];
      final end = profile[(side + 1) % profile.length];
      final face = [
        _project(start, from),
        _project(end, from),
        _project(end, to),
        _project(start, to),
      ];
      if (!_facesEye(face)) continue;
      _brush.plate(face, _lit(color, _brightness(start, end)));
      if (isLamp) _brush.lampPlate(face, color);
    }
    if (isLamp) return;
    _brush.plate(
      [for (final corner in profile) _project(corner, from)],
      _lit(color, 0.4),
    );
  }

  static List<Corner> _bevelledBox(
    Corner centre,
    double width,
    double height,
  ) {
    final (x, y) = centre;
    final right = width / 2;
    final top = height / 2;
    final bevel = math.min(width, height) * _bevel;
    return [
      (x + right, y - top + bevel),
      (x + right, y + top - bevel),
      (x + right - bevel, y + top),
      (x - right + bevel, y + top),
      (x - right, y + top - bevel),
      (x - right, y - top + bevel),
      (x - right + bevel, y - top),
      (x + right - bevel, y - top),
    ];
  }

  static bool _facesEye(List<Corner> face) {
    var doubleArea = 0.0;
    for (var i = 0; i < face.length; i++) {
      final (x0, y0) = face[i];
      final (x1, y1) = face[(i + 1) % face.length];
      doubleArea += x0 * y1 - x1 * y0;
    }
    return doubleArea > 0;
  }

  /// Light falls from above and slightly from the left.
  static double _brightness(Corner start, Corner end) {
    final alongX = end.$1 - start.$1;
    final alongY = end.$2 - start.$2;
    final length = math.sqrt(alongX * alongX + alongY * alongY);
    final outwardX = alongY / length;
    final outwardY = -alongX / length;
    return 0.34 + 0.52 * math.max(0, outwardY * 0.92 - outwardX * 0.4);
  }

  static Color _lit(Color color, double brightness) =>
      Color.lerp(NeonPalette.recess, color, brightness)!;
}
