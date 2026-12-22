import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// Width and height of one item frame.
const double itemFrameSize = 48;

const double _centre = itemFrameSize / 2;

/// The effects from [flash] on are white, for the renderer to colour.
enum ItemSprite {
  energyCell,
  health,
  ammo,
  arcRepeater,
  railLance,
  bolt,
  shadow,
  flash,
  glow,
  beam,
  hoop,
}

/// Where a sprite sits in the item row, which starts at [top].
Rect itemFrame(ItemSprite item, {required double top}) => Rect.fromLTWH(
  item.index * itemFrameSize,
  top,
  itemFrameSize,
  itemFrameSize,
);

ItemSprite pickupSprite(PickupType type) => switch (type) {
  PickupType.energyCell => ItemSprite.energyCell,
  PickupType.health => ItemSprite.health,
  PickupType.ammo => ItemSprite.ammo,
  PickupType.arcRepeater => ItemSprite.arcRepeater,
  PickupType.railLance => ItemSprite.railLance,
};

void paintItems(SpriteSheet sheet, {required double top}) {
  for (final type in PickupType.values) {
    final item = pickupSprite(type);
    sheet.add(
      itemFrame(item, top: top),
      (brush) => _paintPickup(brush, type),
      rimLight: NeonPalette.pickupLight(type).withValues(alpha: 0.6),
    );
  }
  final effects = <ItemSprite, void Function(SpriteBrush brush)>{
    ItemSprite.bolt: _paintBolt,
    ItemSprite.shadow: _paintShadow,
    ItemSprite.flash: _paintFlash,
    ItemSprite.glow: _paintGlow,
    ItemSprite.beam: _paintBeam,
    ItemSprite.hoop: _paintHoop,
  };
  for (final MapEntry(key: item, value: paint) in effects.entries) {
    sheet.add(itemFrame(item, top: top), paint, isOutlined: false);
  }
}

void _paintPickup(SpriteBrush brush, PickupType type) => switch (type) {
  PickupType.energyCell => _paintEnergyCell(brush),
  PickupType.health => _paintHealth(brush),
  PickupType.ammo => _paintAmmo(brush),
  PickupType.arcRepeater => _paintArcRepeater(brush),
  PickupType.railLance => _paintRailLance(brush),
};

void _paintEnergyCell(SpriteBrush brush) {
  brush
    ..plate([
      (15, 12),
      (33, 12),
      (36, 24),
      (33, 36),
      (15, 36),
      (12, 24),
    ], NeonPalette.recess)
    ..halo((_centre, 24), 23, NeonPalette.cyan, strength: 0.7)
    ..lampPlate([
      (18, 13),
      (30, 13),
      (33, 24),
      (30, 35),
      (18, 35),
      (15, 24),
    ], NeonPalette.cyan)
    ..lamp(21, 13, 5, 22, NeonPalette.cyanCore);
  for (final y in const [5.0, 34.0]) {
    brush
      ..box(13, y, 22, 9, NeonPalette.steel)
      ..box(13, y, 22, 2, NeonPalette.steelEdge)
      ..box(16, y + 4, 16, 2, NeonPalette.steelShadow);
  }
  brush
    ..box(13, 13, 2, 22, NeonPalette.steelLight)
    ..box(33, 13, 2, 22, NeonPalette.steelDark);
}

void _paintHealth(SpriteBrush brush) => brush
  ..plate([
    (10, 11),
    (38, 11),
    (43, 16),
    (43, 38),
    (5, 38),
    (5, 16),
  ], NeonPalette.ceramic)
  ..box(5, 32, 38, 6, NeonPalette.ceramicShade)
  ..box(17, 6, 14, 3, NeonPalette.steelDark)
  ..box(17, 6, 3, 6, NeonPalette.steelDark)
  ..box(28, 6, 3, 6, NeonPalette.steelDark)
  ..box(13, 14, 22, 21, NeonPalette.steelShadow)
  ..halo((_centre, 24), 20, NeonPalette.green, strength: 0.5)
  ..lamp(21, 16, 6, 17, NeonPalette.green)
  ..lamp(16, 21, 16, 6, NeonPalette.green);

void _paintAmmo(SpriteBrush brush) {
  brush
    ..plate([(8, 15), (40, 15), (43, 40), (5, 40)], NeonPalette.graphite)
    ..plate([(8, 15), (40, 15), (41, 20), (7, 20)], NeonPalette.graphiteLight)
    ..box(6, 35, 36, 3, NeonPalette.steelShadow)
    ..halo((_centre, 22), 20, NeonPalette.amber, strength: 0.45);
  for (final x in const [11.0, 21.0, 31.0]) {
    brush
      ..box(x - 1, 7, 8, 25, NeonPalette.recess)
      ..lamp(x, 11, 6, 19, NeonPalette.amber)
      ..lamp(x + 1, 11, 2, 19, NeonPalette.amberCore)
      ..box(x - 1, 6, 8, 5, NeonPalette.steelEdge);
  }
}

void _paintArcRepeater(SpriteBrush brush) {
  brush
    ..plate([(4, 19), (25, 17), (25, 30), (4, 32)], NeonPalette.graphiteLight)
    ..box(4, 19, 21, 3, NeonPalette.ceramic)
    ..plate([(10, 30), (17, 30), (15, 41), (8, 41)], NeonPalette.graphite)
    ..box(24, 21, 20, 6, NeonPalette.steelDark)
    ..halo((34, 24), 14, NeonPalette.violet);
  for (final x in const [26.0, 32.0, 38.0]) {
    brush
      ..lamp(x, 18, 3, 12, NeonPalette.violet)
      ..box(x + 3, 16, 2, 16, NeonPalette.ceramicShade);
  }
  brush.lamp(8, 25, 12, 2, NeonPalette.violet);
}

void _paintRailLance(SpriteBrush brush) => brush
  ..plate([(2, 17), (17, 15), (19, 32), (2, 31)], NeonPalette.sandShade)
  ..box(3, 17, 14, 3, NeonPalette.sand)
  ..plate([(8, 31), (15, 31), (13, 41), (6, 41)], NeonPalette.graphite)
  ..box(17, 17, 29, 4, NeonPalette.steelLight)
  ..box(17, 26, 29, 4, NeonPalette.steel)
  ..halo((32, 23.5), 16, NeonPalette.ember)
  ..lamp(17, 22, 28, 3, NeonPalette.ember)
  ..lamp(17, 23, 28, 1, NeonPalette.amberCore)
  ..lamp(5, 24, 8, 3, NeonPalette.ember);

void _paintBolt(SpriteBrush brush) => brush
  ..halo((_centre, _centre), 24, NeonPalette.amber, strength: 0.9)
  ..lampPlate([(24, 9), (30, 24), (24, 39), (18, 24)], NeonPalette.amber)
  ..lampPlate([(9, 24), (24, 18), (39, 24), (24, 30)], NeonPalette.amber)
  ..lampDisc((_centre, _centre), 7, NeonPalette.amberCore);

void _paintShadow(SpriteBrush brush) {
  for (var radius = 23.0; radius > 4; radius -= 2) {
    brush.disc(
      (_centre, _centre),
      radius,
      NeonPalette.recess.withValues(alpha: 0.13),
    );
  }
}

void _paintFlash(SpriteBrush brush) {
  brush.halo((_centre, _centre), 24, NeonPalette.white, strength: 0.7);
  for (var ray = 0; ray < 7; ray++) {
    final isLong = ray.isEven;
    brush.moved(
      0,
      0,
      () => brush.lampPlate([
        (_centre - 4, _centre),
        (_centre, isLong ? 1 : 10),
        (_centre + 4, _centre),
      ], NeonPalette.white.withValues(alpha: 0.75)),
      turn: ray * 0.9,
      pivot: (_centre, _centre),
    );
  }
  brush.lampDisc((_centre, _centre), 7, NeonPalette.white);
}

void _paintGlow(SpriteBrush brush) =>
    brush.halo((_centre, _centre), 24, NeonPalette.white, strength: 0.9);

void _paintBeam(SpriteBrush brush) {
  for (var x = 0.0; x < itemFrameSize; x++) {
    final offAxis = (x + 0.5 - _centre).abs() / _centre;
    final falloff = 1 - offAxis;
    final isEdge = offAxis > 0.55 && offAxis < 0.63;
    brush.lamp(
      x,
      0,
      1,
      itemFrameSize,
      NeonPalette.white.withValues(
        alpha: isEdge ? 0.65 : 0.55 * falloff * falloff,
      ),
    );
  }
}

void _paintHoop(SpriteBrush brush) => brush
  ..halo((_centre, _centre), 24, NeonPalette.white, strength: 0.3)
  ..lampRing((_centre, _centre), 22, 18, NeonPalette.white);
