/// How a level is furnished. Only the props that a crouching player can get
/// down behind change how the level plays.
class LevelDressing {
  const LevelDressing({
    this.rows = const [],
    this.lamps = const [],
    this.menuView,
  });

  static const none = LevelDressing();

  /// As large as the level's own rows. A [WallDecor] letter on a wall
  /// decorates it and a [PropKind] letter stands a prop there, on the floor
  /// unless it grows from a wall.
  final List<String> rows;
  final List<CeilingLamp> lamps;

  /// Where the level is looked at from behind the menu, and which way, in
  /// radians. Left out, that is where the player starts.
  final ({double x, double y, double angle})? menuView;

  Set<({int x, int y})> cellsWith(WallDecor decor) => {
    for (final (y, row) in rows.indexed)
      for (var x = 0; x < row.length; x++)
        if (row[x] == decor.letter) (x: x, y: y),
  };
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
  rota('U'),
  pillar('p'),
  firePoint('f'),

  /// To the staff room and the playground, which lie to the left of
  /// whoever reads it, and to the way out, which lies to his right.
  wayToStaffRoom('<'),
  wayOut('>'),
  quietSign('q'),
  poster('a'),
  pigeonholes('u'),
  confiscatedShelf('l'),
  coatPegs('v'),
  blackboard('d'),
  honoursBoard('y'),
  certificates('z'),
  shedShelves('s'),
  shedTools('o'),
  shedKeys('j'),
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
  bench('B', givesCover: true),
  bin('i', givesCover: true),
  backpack('k'),
  books('x'),
  wetFloorSign('w'),
  mopBucket('M', givesCover: true),
  swivelChair('C', givesCover: true),
  readingTable('R', givesCover: true),
  pupilDesk('D', givesCover: true),
  plant('P', givesCover: true),
  tree('T', growsFromWall: true);

  const PropKind(
    this.letter, {
    this.growsFromWall = false,
    this.givesCover = false,
  });

  final String letter;

  /// Marked on a hedge or a fence, which it rises out of, where the others
  /// are marked on the floor that they stand on.
  final bool growsFromWall;

  /// Whether it is large enough to crouch out of sight behind.
  final bool givesCover;
}
