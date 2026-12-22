enum TileType {
  floor,
  steelWall,
  neonWall,
  hazardWall,
  serverWall,
  shieldCharger,
  door,
  extraction;

  bool get isWall => switch (this) {
    steelWall || neonWall || hazardWall || serverWall || shieldCharger => true,
    floor || door || extraction => false,
  };
}
