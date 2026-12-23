/// How a level is furnished. None of it changes how the level plays.
class LevelDressing {
  const LevelDressing({
    this.rows = const [],
    this.lamps = const [],
    this.menuView,
  });

  static const none = LevelDressing();

  /// As large as the level's own rows. A [WallDecor] letter on a wall
  /// decorates it and a [PropKind] letter on the floor stands a prop there.
  final List<String> rows;
  final List<CeilingLamp> lamps;

  /// Where the level is looked at from behind the menu, and which way, in
  /// radians. Left out, that is where the player starts.
  final ({double x, double y, double angle})? menuView;
}

/// A strip light, by the middle of it.
class CeilingLamp {
  const CeilingLamp(this.x, this.y, {this.runsNorth = false});

  static const double length = 1.25;
  static const double width = 0.3;

  final double x;
  final double y;

  /// Along the rows of the map, unless it [runsNorth].
  final bool runsNorth;
}

/// What hangs on a wall or names a door, by its letter in the dressing.
enum WallDecor {
  radiator('r'),
  clock('c'),
  cupPoster('t'),
  sportsPoster('e'),
  rules('n'),
  confiscated('m'),
  portrait('g'),
  trophies('h'),
  noticeboard('b'),
  pillar('p'),
  firePoint('f'),
  hallDoor('A'),
  libraryDoor('L'),
  staffDoor('S'),
  roomOneDoor('1'),
  roomTwoDoor('2'),
  headDoor('H');

  const WallDecor(this.letter);

  final String letter;
}

/// What stands on the floor, by its letter in the dressing.
enum PropKind {
  bench('B'),
  bin('i'),
  backpack('k'),
  books('x'),
  wetFloorSign('w');

  const PropKind(this.letter);

  final String letter;
}
