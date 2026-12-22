import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/door.dart';
import 'package:vector_math/vector_math.dart';

enum SpawnType {
  player,
  scout,
  guardian,
  sentinel,
  energyCell,
  health,
  ammo,
  arcRepeater,
  railLance,
}

class Spawn {
  const Spawn(this.type, this.x, this.y);

  final SpawnType type;
  final int x;
  final int y;

  Vector2 get centre => Vector2(x + 0.5, y + 0.5);
}

const Map<String, TileType> _tileLegend = {
  '.': TileType.floor,
  '#': TileType.steelWall,
  'N': TileType.neonWall,
  'R': TileType.hazardWall,
  'T': TileType.serverWall,
  'S': TileType.shieldCharger,
  'D': TileType.door,
  'X': TileType.extraction,
};

const Map<String, SpawnType> _spawnLegend = {
  'P': SpawnType.player,
  's': SpawnType.scout,
  'g': SpawnType.guardian,
  't': SpawnType.sentinel,
  'c': SpawnType.energyCell,
  'h': SpawnType.health,
  'a': SpawnType.ammo,
  'r': SpawnType.arcRepeater,
  'l': SpawnType.railLance,
};

class LevelGrid {
  LevelGrid._(this.width, this.height, this._tiles, this._doors, this.spawns);

  factory LevelGrid.parse(List<String> rows) {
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
        final spawnType = _spawnLegend[letter];
        final tile = spawnType == null ? _tileLegend[letter] : TileType.floor;
        if (tile == null) {
          throw FormatException('Unknown map letter "$letter"', rows[y], x);
        }
        if (spawnType != null) spawns.add(Spawn(spawnType, x, y));
        if (tile == TileType.door) doors[tiles.length] = Door(x, y);
        tiles.add(tile);
      }
    }
    if (spawns.where((s) => s.type == SpawnType.player).length != 1) {
      throw const FormatException('A map needs exactly one player');
    }
    return LevelGrid._(
      width,
      rows.length,
      tiles,
      doors,
      List.unmodifiable(spawns),
    );
  }

  final int width;
  final int height;
  final List<Spawn> spawns;
  final List<TileType> _tiles;
  final Map<int, Door> _doors;

  Iterable<Door> get doors => _doors.values;

  TileType tileAt(int x, int y) =>
      _contains(x, y) ? _tiles[y * width + x] : TileType.steelWall;

  Door? doorAt(int x, int y) => _contains(x, y) ? _doors[y * width + x] : null;

  bool blocks(int x, int y) {
    final door = doorAt(x, y);
    return door == null ? tileAt(x, y).isWall : !door.isPassable;
  }

  bool _contains(int x, int y) => x >= 0 && x < width && y >= 0 && y < height;
}
