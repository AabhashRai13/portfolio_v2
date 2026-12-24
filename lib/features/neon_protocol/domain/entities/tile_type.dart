enum TileType {
  floor,
  brickWall,
  paintedWall,
  windowWall,
  bookcase,
  curtain,
  hedge,
  bush,
  fence,
  climbingFrame,
  shed,
  locker,
  playhouse,
  plinth,
  door,
  exit;

  bool get isWall => switch (this) {
    floor || door || exit => false,
    _ => true,
  };

  bool get isHidingPlace => this == locker || this == playhouse || this == bush;
}
