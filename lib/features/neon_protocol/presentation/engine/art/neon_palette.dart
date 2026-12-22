import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';

/// Every colour drawn inside the game.
abstract final class NeonPalette {
  static const cyan = Color(0xFF19E3FF);
  static const cyanDim = Color(0xFF0E8FA8);
  static const cyanCore = Color(0xFFD9FBFF);
  static const red = Color(0xFFFF2B3D);
  static const redDim = Color(0xFF8C1422);
  static const redCore = Color(0xFFFFC9C4);
  static const amber = Color(0xFFFFB13B);
  static const amberCore = Color(0xFFFFF0C9);
  static const violet = Color(0xFF9A7BFF);
  static const ember = Color(0xFFFF6A2B);
  static const green = Color(0xFF45F29A);
  static const white = Color(0xFFFFFFFF);

  static const steelLight = Color(0xFF7C8896);
  static const steel = Color(0xFF58636F);
  static const steelDark = Color(0xFF343C46);
  static const steelShadow = Color(0xFF1B2027);
  static const steelEdge = Color(0xFFA3AFBC);
  static const recess = Color(0xFF0B0E12);

  static const rackLight = Color(0xFF2E353E);
  static const rack = Color(0xFF20262D);
  static const doorLight = Color(0xFF6D7F93);
  static const doorDark = Color(0xFF2C3744);

  static const ceramic = Color(0xFFB9C6CF);
  static const ceramicShade = Color(0xFF7E8D99);
  static const oxide = Color(0xFF8E3A34);
  static const oxideLight = Color(0xFFC05A4C);
  static const oxideShade = Color(0xFF552322);
  static const sand = Color(0xFFC7A876);
  static const sandShade = Color(0xFF86704D);
  static const graphite = Color(0xFF3A3F49);
  static const graphiteLight = Color(0xFF5C6472);

  static Color robotLight(EnemyType type) => switch (type) {
    EnemyType.scout => cyan,
    EnemyType.guardian => red,
    EnemyType.sentinel => amber,
  };

  static Color weaponLight(WeaponType weapon) => switch (weapon) {
    WeaponType.pulseBlaster => cyan,
    WeaponType.arcRepeater => violet,
    WeaponType.railLance => ember,
  };

  static Color pickupLight(PickupType type) => switch (type) {
    PickupType.energyCell => cyan,
    PickupType.health => green,
    PickupType.ammo => amber,
    PickupType.arcRepeater => weaponLight(WeaponType.arcRepeater),
    PickupType.railLance => weaponLight(WeaponType.railLance),
  };

  static Color fog(LevelTheme theme) => switch (theme) {
    LevelTheme.facility => const Color(0xFF101E28),
    LevelTheme.reactor => const Color(0xFF241011),
    LevelTheme.command => const Color(0xFF18132A),
  };

  static SurfaceColors floor(LevelTheme theme) => switch (theme) {
    LevelTheme.facility => const (
      plate: Color(0xFF3E4852),
      worn: Color(0xFF353E47),
      seam: Color(0xFF161B20),
      edge: Color(0xFF55616C),
      inlay: Color(0xFF1D5560),
    ),
    LevelTheme.reactor => const (
      plate: Color(0xFF4A403D),
      worn: Color(0xFF3E3533),
      seam: Color(0xFF1B1312),
      edge: Color(0xFF65554F),
      inlay: Color(0xFF6E2226),
    ),
    LevelTheme.command => const (
      plate: Color(0xFF3C3B51),
      worn: Color(0xFF333246),
      seam: Color(0xFF151422),
      edge: Color(0xFF545270),
      inlay: Color(0xFF2B6C80),
    ),
  };

  static SurfaceColors ceiling(LevelTheme theme) => switch (theme) {
    LevelTheme.facility => const (
      plate: Color(0xFF29313A),
      worn: Color(0xFF232A32),
      seam: Color(0xFF0D1115),
      edge: Color(0xFF3A444F),
      inlay: Color(0xFF5E8C98),
    ),
    LevelTheme.reactor => const (
      plate: Color(0xFF332B2A),
      worn: Color(0xFF2A2423),
      seam: Color(0xFF120C0C),
      edge: Color(0xFF483B38),
      inlay: Color(0xFF9A4038),
    ),
    LevelTheme.command => const (
      plate: Color(0xFF292839),
      worn: Color(0xFF222130),
      seam: Color(0xFF0E0D17),
      edge: Color(0xFF3B3A52),
      inlay: Color(0xFF6A5EA8),
    ),
  };
}

typedef SurfaceColors = ({
  Color plate,
  Color worn,
  Color seam,
  Color edge,
  Color inlay,
});
