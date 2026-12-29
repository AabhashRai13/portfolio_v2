import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/door.dart';
import 'package:vector_math/vector_math.dart';

sealed class Spawn {
  const Spawn(this.x, this.y);

  final int x;
  final int y;

  Vector2 get centre => Vector2(x + 0.5, y + 0.5);
}

class PlayerSpawn extends Spawn {
  const PlayerSpawn(super.x, super.y);
}

class HunterSpawn extends Spawn {
  const HunterSpawn(this.profile, super.x, super.y);

  final HunterProfile profile;
}

class PickupSpawn extends Spawn {
  const PickupSpawn(this.type, super.x, super.y);

  final PickupType type;
}

const String _roofedFloor = ',';

const Map<String, TileType> _tileLegend = {
  '.': TileType.floor,
  _roofedFloor: TileType.floor,
  '#': TileType.brickWall,
  'W': TileType.paintedWall,
  'G': TileType.windowWall,
  'K': TileType.bookcase,
  'U': TileType.curtain,
  'H': TileType.hedge,
  'B': TileType.bush,
  'F': TileType.fence,
  'C': TileType.climbingFrame,
  'S': TileType.shed,
  'L': TileType.locker,
  'T': TileType.playhouse,
  'O': TileType.plinth,
  'V': TileType.vendingMachine,
  'N': TileType.waterFountain,
  'A': TileType.fireAlarm,
  'E': TileType.fireExtinguisher,
  'h': TileType.hatch,
  't': TileType.table,
  'm': TileType.cabinet,
  'D': TileType.door,
  'X': TileType.exit,
  'Y': TileType.sideGate,
};

const Map<String, HunterProfile> _hunterLegend = {
  '1': HunterProfile.grimsby,
  '2': HunterProfile.stroud,
  '3': HunterProfile.moose,
  '4': HunterProfile.slink,
  '5': HunterProfile.stub,
};

const Map<String, PickupType> _pickupLegend = {
  'r': PickupType.radio,
  'k': PickupType.keys,
  'p': PickupType.phone,
  'd': PickupType.frontDoorKey,
  'c': PickupType.boltCutters,
  'b': PickupType.ball,
  'o': PickupType.marbles,
  'e': PickupType.duster,
};

Spawn? _spawnFor(String letter, int x, int y) {
  if (letter == 'P') return PlayerSpawn(x, y);
  if (_hunterLegend[letter] case final profile?) {
    return HunterSpawn(profile, x, y);
  }
  if (_pickupLegend[letter] case final type?) return PickupSpawn(type, x, y);
  return null;
}

class LevelGrid {
  LevelGrid._(
    this.width,
    this.height,
    this._tiles,
    this._roofed,
    this._doors,
    this.spawns,
  );

  /// A level that [isIndoors] has a roof over all of it. Any other has one
  /// only over the floor drawn as roofed, and over the walls, doors and
  /// people next to that floor.
  factory LevelGrid.parse(List<String> rows, {bool isIndoors = false}) {
    if (rows.isEmpty || rows.any((row) => row.length != rows.first.length)) {
      throw const FormatException('A map needs rows of one length');
    }
    final width = rows.first.length;
    final tiles = <TileType>[];
    final doors = <int, Door>{};
    final spawns = <Spawn>[];
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < width; x++) {
        final letter = rows[y][x];
        final spawn = _spawnFor(letter, x, y);
        final tile = spawn == null ? _tileLegend[letter] : TileType.floor;
        if (tile == null) {
          throw FormatException('Unknown map letter "$letter"', rows[y], x);
        }
        if (spawn != null) spawns.add(spawn);
        if (tile == TileType.door) doors[tiles.length] = Door(x, y);
        tiles.add(tile);
      }
    }
    if (spawns.whereType<PlayerSpawn>().length != 1) {
      throw const FormatException('A map needs exactly one player');
    }
    return LevelGrid._(
      width,
      rows.length,
      tiles,
      [
        for (var y = 0; y < rows.length; y++)
          for (var x = 0; x < width; x++) isIndoors || _isUnderRoof(rows, x, y),
      ],
      doors,
      List.unmodifiable(spawns),
    );
  }

  static bool _isUnderRoof(List<String> rows, int x, int y) {
    bool isRoofedFloor(int x, int y) =>
        y >= 0 &&
        y < rows.length &&
        x >= 0 &&
        x < rows[y].length &&
        rows[y][x] == _roofedFloor;
    if (isRoofedFloor(x, y)) return true;
    return rows[y][x] != '.' &&
        (isRoofedFloor(x - 1, y) ||
            isRoofedFloor(x + 1, y) ||
            isRoofedFloor(x, y - 1) ||
            isRoofedFloor(x, y + 1));
  }

  final int width;
  final int height;
  final List<Spawn> spawns;
  final List<TileType> _tiles;
  final List<bool> _roofed;
  final Map<int, Door> _doors;

  Iterable<Door> get doors => _doors.values;

  late final bool hasLowTiles = _tiles.any((tile) => tile.isLow);

  Iterable<({int x, int y})> cellsOf(TileType tile) sync* {
    for (var cell = 0; cell < _tiles.length; cell++) {
      if (_tiles[cell] == tile) yield (x: cell % width, y: cell ~/ width);
    }
  }

  TileType tileAt(int x, int y) =>
      _contains(x, y) ? _tiles[y * width + x] : TileType.brickWall;

  /// For what is used up: one kind of wall becomes another.
  void replace(int x, int y, TileType tile) {
    assert(tileAt(x, y).isWall && tile.isWall, 'Only walls change their look');
    _tiles[y * width + x] = tile;
  }

  /// Whether there is a ceiling here instead of the sky.
  bool isRoofed(int x, int y) => _contains(x, y) && _roofed[y * width + x];

  Door? doorAt(int x, int y) => _contains(x, y) ? _doors[y * width + x] : null;

  /// Whether nobody can walk here, nor crawl where he [isCrawling].
  bool blocks(int x, int y, {bool isCrawling = false}) {
    final tile = tileAt(x, y);
    if (isCrawling && tile.isCrawlspace) return false;
    return tile.isLow || blocksFlight(x, y);
  }

  /// Whether what flies over the low things is stopped here too.
  bool blocksFlight(int x, int y) {
    final door = doorAt(x, y);
    return door == null ? tileAt(x, y).isWall : !door.isPassable;
  }

  bool _contains(int x, int y) => x >= 0 && x < width && y >= 0 && y < height;
}
