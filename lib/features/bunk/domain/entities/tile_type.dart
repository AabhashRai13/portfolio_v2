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
  exit,
  sideGate;

  bool get isWall => switch (this) {
    floor || door || exit || sideGate || table || cabinet => false,
    _ => true,
  };

  /// Leads off the map, once it is open.
  bool get isWayOut => this == exit || this == sideGate;

  /// How high the tiles that [isLow] stand, where a wall is 1.
  static const double lowHeight = 0.5;

  /// Stops whoever walks into it, but is seen over by whoever stands.
  bool get isLow => this == table || this == cabinet;

  /// Lets through only somebody flat on the floor.
  bool get isCrawlspace => this == table || this == hatch;

  bool get isHidingPlace => this == locker || this == playhouse || this == bush;
}
