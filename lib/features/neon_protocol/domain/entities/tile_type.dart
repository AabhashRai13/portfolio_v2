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
  vendingMachine,
  waterFountain,
  fireAlarm,
  soundedFireAlarm,
  fireExtinguisher,
  emptyBracket,
  hatch,
  table,
  cabinet,
  door,
  exit;

  bool get isWall => switch (this) {
    floor || door || exit || table || cabinet => false,
    _ => true,
  };

  /// How high the tiles that [isLow] stand, where a wall is 1.
  static const double lowHeight = 0.5;

  /// Stops whoever walks into it, but is seen over by whoever stands.
  bool get isLow => this == table || this == cabinet;

  /// Lets through only somebody flat on the floor.
  bool get isCrawlspace => this == table || this == hatch;

  bool get isHidingPlace => this == locker || this == playhouse || this == bush;
}
