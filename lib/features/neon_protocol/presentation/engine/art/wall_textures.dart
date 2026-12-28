import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/furniture_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hallway_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/low_furniture_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/room_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// Width and height of one wall texture, which covers one cell.
const double textureSize = 64;

/// The outdoor ones may be see-through along the very top, where only the sky
/// can show behind them.
enum WallTexture {
  brick(_paintBrick),
  paint(_paintPaintedWall),
  noticeboard(_paintNoticeboard),
  windowInBrick(_paintWindowInBrick),
  windowInPaint(_paintWindowInPaint),
  bookcase(_paintBookcase),
  curtain(_paintCurtain),
  hedge(_paintHedge),
  bush(_paintBush),
  boards(_paintBoards),
  railings(_paintRailings),
  climbingFrame(_paintClimbingFrame),
  shed(_paintShed),
  shedDoor(_paintShedDoor),
  lockersA(paintLockersA),
  lockersB(paintLockersB),
  lockersC(paintLockersC),
  lockersD(paintLockersD),
  playhouse(_paintPlayhouse),
  plinth(_paintPlinth),
  vendingMachine(paintVendingMachine),
  waterFountain(paintWaterFountain),
  fireAlarm(paintHallWall, paintAlarmPoint),
  soundedFireAlarm(paintHallWall, paintSoundedAlarm),
  fireExtinguisher(paintHallWall, paintExtinguisherPoint),
  emptyBracket(paintHallWall, paintEmptyBracket),
  door(paintSchoolDoor),
  hallDoor(paintHallDoor),
  libraryDoor(paintLibraryDoor),
  staffDoor(paintStaffDoor),
  roomOneDoor(paintRoomOneDoor),
  roomTwoDoor(paintRoomTwoDoor),
  headDoor(paintHeadDoor),
  frontDoor(_paintFrontDoor),
  gate(_paintGate),
  hallWall(paintHallWall),
  hallWindow(paintHallWall, paintSunnyWindow),
  hallRadiator(paintHallWall, paintRadiator),
  hallClock(paintHallWall, paintClock),
  hallCupPoster(paintHallWall, paintCupPoster),
  hallSportsPoster(paintHallWall, paintSportsPoster),
  hallRules(paintHallWall, paintRules),
  hallConfiscated(paintHallWall, paintConfiscated),
  hallPortrait(paintHallWall, paintPortrait),
  hallTrophies(paintHallWall, paintTrophies),
  hallNoticeboard(paintHallWall, paintNoticeboard),
  hallRota(paintHallWall, paintRota),
  hallWayToStaffRoom(paintHallWall, paintWayToStaffRoom),
  hallWayOut(paintHallWall, paintWayOut),
  assemblyRota(paintAssemblyWall, paintRota),
  hallPillar(paintBrickPillar),
  hallFirePoint(paintHallWall, paintFirePoint),
  brickDrain(_paintBrick, paintDrainpipe),
  libraryWall(paintLibraryWall),
  libraryWindow(paintLibraryWall, paintSunnyWindow),
  libraryRadiator(paintLibraryWall, paintRadiator),
  libraryClock(paintLibraryWall, paintClock),
  libraryQuiet(paintLibraryWall, paintQuietSign),
  libraryPoster(paintLibraryWall, paintReadPoster),
  libraryNoticeboard(paintLibraryWall, paintNoticeboard),
  fictionShelves(paintFictionShelves),
  historyShelves(paintHistoryShelves),
  scienceShelves(paintScienceShelves),
  staffWall(paintStaffWall),
  staffWindow(paintStaffWall, paintSunnyWindow),
  staffRadiator(paintStaffWall, paintRadiator),
  staffClock(paintStaffWall, paintClock),
  staffNoticeboard(paintStaffWall, paintNoticeboard),
  staffRota(paintStaffWall, paintRota),
  staffPigeonholes(paintStaffWall, paintPigeonholes),
  staffConfiscated(paintStaffWall, paintConfiscatedShelf),
  staffCoats(paintStaffWall, paintCoatPegs),
  staffDesk(paintDeskScreen, paintStaffDesk),
  staffDeskTurned(paintDeskScreen, paintStaffDeskTurned),
  assemblyWall(paintAssemblyWall),
  assemblyWindow(paintAssemblyWall, paintSunnyWindow),
  assemblyRadiator(paintAssemblyWall, paintRadiator),
  assemblyClock(paintAssemblyWall, paintClock),
  assemblyHonours(paintAssemblyWall, paintHonoursBoard),
  classWall(paintClassWall),
  classWindow(paintClassWall, paintSunnyWindow),
  classRadiator(paintClassWall, paintRadiator),
  classClock(paintClassWall, paintClock),
  classBlackboard(paintClassWall, paintBlackboard),
  classMap(paintClassWall, paintWorldMap),
  classTables(paintClassWall, paintTimesTable),
  classCoats(paintClassWall, paintCoatPegs),
  classNoticeboard(paintClassWall, paintNoticeboard),
  classCupboard(paintClassWall, paintClassCupboard),
  officeWall(paintOfficeWall),
  officeWindow(paintOfficeWall, paintSunnyWindow),
  officeRadiator(paintOfficeWall, paintRadiator),
  officeClock(paintOfficeWall, paintClock),
  officePortrait(paintOfficeWall, paintPortrait),
  officeCertificates(paintOfficeWall, paintCertificates),
  officeBookcase(paintOfficeBookcase),
  shedInside(paintShedInside),
  shedShelves(paintShedShelves),
  shedTools(paintShedTools),
  shedKeys(paintShedKeys),
  hallHatch(paintHallWall, paintHatch),
  assemblyHatch(paintAssemblyWall, paintHatch),
  libraryHatch(paintLibraryWall, paintHatch),
  staffHatch(paintStaffWall, paintHatch),
  classHatch(paintClassWall, paintHatch),
  officeHatch(paintOfficeWall, paintHatch),
  brickHatch(_paintBrick, paintHatch),
  classDesks(paintClassDesks),
  readingTable(paintReadingTable),
  picnicTable(paintPicnicTable),
  lowBookcase(paintLowBookcase),
  lowCupboard(paintLowCupboard),
  vaultingBox(paintVaultingBox),
  planter(paintPlanter);

  const WallTexture(this._paint, [this._hung]);

  /// Neighbouring cells differ where a wall has more than one texture, and
  /// the outer walls are plastered on the side [underRoof]. A wall that looks
  /// onto a corridor is painted and hung as corridors are.
  factory WallTexture.at(
    TileType wall,
    LevelTheme theme,
    int x,
    int y, {
    required bool underRoof,
    AreaKind? facing,
    WallDecor? decor,
  }) {
    final inItsRoom = switch (facing) {
      AreaKind.hallway => _inHallway(wall, decor),
      AreaKind.library => _inLibrary(wall, decor, x, y),
      AreaKind.staffRoom => _inStaffRoom(wall, decor, x, y),
      AreaKind.hall => _inAssemblyHall(wall, decor),
      AreaKind.classroom => _inClassroom(wall, decor),
      AreaKind.office => _inOffice(wall, decor),
      AreaKind.shed => _inShed(wall, decor),
      _ => null,
    };
    if (inItsRoom != null) return inItsRoom;
    return switch (wall) {
      TileType.paintedWall => (x * 3 + y * 5) % 7 == 0 ? noticeboard : paint,
      TileType.windowWall => underRoof ? windowInPaint : windowInBrick,
      TileType.brickWall when underRoof && theme.isOutdoors => paint,
      TileType.bookcase => bookcase,
      TileType.curtain => curtain,
      TileType.hedge => hedge,
      TileType.bush => bush,
      TileType.fence => theme == LevelTheme.frontYard ? railings : boards,
      TileType.climbingFrame => climbingFrame,
      TileType.shed => (x + y).isEven ? shedDoor : shed,
      TileType.locker => _lockerBanks[(x * 7 + y * 13) % _lockerBanks.length],
      TileType.playhouse => playhouse,
      TileType.plinth => plinth,
      TileType.vendingMachine => vendingMachine,
      TileType.waterFountain => waterFountain,
      TileType.fireAlarm => fireAlarm,
      TileType.soundedFireAlarm => soundedFireAlarm,
      TileType.fireExtinguisher => fireExtinguisher,
      TileType.emptyBracket => emptyBracket,
      TileType.door => _doorNamed(decor),
      TileType.hatch => _hatchInto(facing),
      TileType.table => _tableIn(facing),
      TileType.cabinet => _cabinetIn(facing),
      TileType.brickWall when (x * 5 + y * 3) % 6 == 0 => brickDrain,
      TileType.brickWall ||
      TileType.floor ||
      TileType.exit ||
      TileType.sideGate => brick,
    };
  }

  /// What stands just past the way out, beyond the edge of the map.
  factory WallTexture.pastExit(LevelTheme theme) => switch (theme) {
    LevelTheme.playground => door,
    LevelTheme.corridors => frontDoor,
    LevelTheme.frontYard => gate,
  };

  static const List<WallTexture> _lockerBanks = [
    lockersA,
    lockersB,
    lockersC,
    lockersD,
  ];

  static WallTexture? _inHallway(TileType wall, WallDecor? decor) =>
      switch (wall) {
        TileType.windowWall => hallWindow,
        TileType.paintedWall || TileType.brickWall => switch (decor) {
          WallDecor.radiator => hallRadiator,
          WallDecor.clock => hallClock,
          WallDecor.cupPoster => hallCupPoster,
          WallDecor.sportsPoster => hallSportsPoster,
          WallDecor.rules => hallRules,
          WallDecor.confiscated => hallConfiscated,
          WallDecor.portrait => hallPortrait,
          WallDecor.trophies => hallTrophies,
          WallDecor.noticeboard => hallNoticeboard,
          WallDecor.rota => hallRota,
          WallDecor.pillar => hallPillar,
          WallDecor.firePoint => hallFirePoint,
          WallDecor.wayToStaffRoom => hallWayToStaffRoom,
          WallDecor.wayOut => hallWayOut,
          _ => hallWall,
        },
        _ => null,
      };

  static const List<WallTexture> _libraryShelves = [
    fictionShelves,
    historyShelves,
    scienceShelves,
  ];

  static WallTexture? _inLibrary(
    TileType wall,
    WallDecor? decor,
    int x,
    int y,
  ) => switch (wall) {
    TileType.windowWall => libraryWindow,
    TileType.bookcase => _libraryShelves[(x + y * 2) % _libraryShelves.length],
    TileType.paintedWall || TileType.brickWall => switch (decor) {
      WallDecor.radiator => libraryRadiator,
      WallDecor.clock => libraryClock,
      WallDecor.quietSign => libraryQuiet,
      WallDecor.poster => libraryPoster,
      WallDecor.noticeboard => libraryNoticeboard,
      _ => libraryWall,
    },
    _ => null,
  };

  static WallTexture? _inStaffRoom(
    TileType wall,
    WallDecor? decor,
    int x,
    int y,
  ) => switch (wall) {
    TileType.windowWall => staffWindow,
    TileType.bookcase => (x + y).isEven ? staffDesk : staffDeskTurned,
    TileType.paintedWall || TileType.brickWall => switch (decor) {
      WallDecor.radiator => staffRadiator,
      WallDecor.clock => staffClock,
      WallDecor.noticeboard => staffNoticeboard,
      WallDecor.rota => staffRota,
      WallDecor.pigeonholes => staffPigeonholes,
      WallDecor.confiscatedShelf => staffConfiscated,
      WallDecor.coatPegs => staffCoats,
      _ => staffWall,
    },
    _ => null,
  };

  static WallTexture? _inAssemblyHall(TileType wall, WallDecor? decor) =>
      switch (wall) {
        TileType.windowWall => assemblyWindow,
        TileType.paintedWall || TileType.brickWall => switch (decor) {
          WallDecor.radiator => assemblyRadiator,
          WallDecor.clock => assemblyClock,
          WallDecor.honoursBoard => assemblyHonours,
          WallDecor.rota => assemblyRota,
          _ => assemblyWall,
        },
        _ => null,
      };

  static WallTexture? _inClassroom(TileType wall, WallDecor? decor) =>
      switch (wall) {
        TileType.windowWall => classWindow,
        TileType.bookcase => classCupboard,
        TileType.paintedWall || TileType.brickWall => switch (decor) {
          WallDecor.radiator => classRadiator,
          WallDecor.clock => classClock,
          WallDecor.blackboard => classBlackboard,
          WallDecor.poster => classMap,
          WallDecor.sportsPoster => classTables,
          WallDecor.coatPegs => classCoats,
          WallDecor.noticeboard => classNoticeboard,
          _ => classWall,
        },
        _ => null,
      };

  static WallTexture? _inOffice(TileType wall, WallDecor? decor) =>
      switch (wall) {
        TileType.windowWall => officeWindow,
        TileType.bookcase => officeBookcase,
        TileType.paintedWall || TileType.brickWall => switch (decor) {
          WallDecor.radiator => officeRadiator,
          WallDecor.clock => officeClock,
          WallDecor.portrait => officePortrait,
          WallDecor.certificates => officeCertificates,
          _ => officeWall,
        },
        _ => null,
      };

  static WallTexture? _inShed(TileType wall, WallDecor? decor) =>
      wall != TileType.shed
      ? null
      : switch (decor) {
          WallDecor.shedShelves => shedShelves,
          WallDecor.shedTools => shedTools,
          WallDecor.shedKeys => shedKeys,
          _ => shedInside,
        };

  static WallTexture _hatchInto(AreaKind? room) => switch (room) {
    AreaKind.hallway => hallHatch,
    AreaKind.hall => assemblyHatch,
    AreaKind.library => libraryHatch,
    AreaKind.staffRoom => staffHatch,
    AreaKind.classroom => classHatch,
    AreaKind.office => officeHatch,
    _ => brickHatch,
  };

  static WallTexture _tableIn(AreaKind? room) => switch (room) {
    AreaKind.classroom => classDesks,
    AreaKind.playground || AreaKind.yard || AreaKind.lawn => picnicTable,
    _ => readingTable,
  };

  static WallTexture _cabinetIn(AreaKind? room) => switch (room) {
    AreaKind.library => lowBookcase,
    AreaKind.hall => vaultingBox,
    AreaKind.playground || AreaKind.yard || AreaKind.lawn => planter,
    _ => lowCupboard,
  };

  static WallTexture _doorNamed(WallDecor? decor) => switch (decor) {
    WallDecor.hallDoor => hallDoor,
    WallDecor.libraryDoor => libraryDoor,
    WallDecor.staffDoor => staffDoor,
    WallDecor.roomOneDoor => roomOneDoor,
    WallDecor.roomTwoDoor => roomTwoDoor,
    WallDecor.headDoor => headDoor,
    _ => door,
  };

  final void Function(PixelPainter pixels) _paint;

  /// Painted over the first, where a wall has something hanging on it.
  final void Function(PixelPainter pixels)? _hung;

  static const int _perRow = 32;

  /// Each texture's first and last rows of pixels are spread into the gap
  /// around it, so that no neighbour shows along its edges from far away.
  static const double _gap = 8;
  static const double _rowPitch = textureSize + _gap;

  double get _left => index % _perRow * textureSize;

  /// Where the top of the texture lies in the atlas.
  double get atlasTop => _gap / 2 + index ~/ _perRow * _rowPitch;

  /// The atlas column showing the point [along] a wall, from 0 at its left end
  /// to 1 at its right. It never leaves the wall's own texture.
  double atlasU(double along) =>
      _left + (along * textureSize).clamp(0.5, textureSize - 0.5);

  void _paintAll(PixelPainter pixels) {
    _paint(pixels);
    _hung?.call(pixels);
  }
}

final Size wallAtlasSize = Size(
  WallTexture._perRow * textureSize,
  (WallTexture.values.length / WallTexture._perRow).ceil() *
      WallTexture._rowPitch,
);

Picture paintWallAtlas() {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  for (final wall in WallTexture.values) {
    final (left, top) = (wall._left, wall.atlasTop);
    const spread = WallTexture._gap / 2;
    _paintInto(
      canvas,
      wall,
      Rect.fromLTWH(left, top - spread, textureSize, spread),
      firstRow: 0,
      rowHeight: spread,
    );
    _paintInto(
      canvas,
      wall,
      Rect.fromLTWH(left, top, textureSize, textureSize),
      firstRow: 0,
      rowHeight: 1,
    );
    _paintInto(
      canvas,
      wall,
      Rect.fromLTWH(left, top + textureSize, textureSize, spread),
      firstRow: textureSize - 1,
      rowHeight: spread,
    );
  }
  return recorder.endRecording();
}

/// Paints a texture so that its [firstRow] of pixels lies at the top of
/// [area], with every row [rowHeight] tall.
void _paintInto(
  Canvas canvas,
  WallTexture wall,
  Rect area, {
  required double firstRow,
  required double rowHeight,
}) {
  canvas
    ..save()
    ..clipRect(area)
    ..translate(area.left, area.top)
    ..scale(1, rowHeight)
    ..translate(0, -firstRow);
  wall._paintAll(PixelPainter(canvas));
  canvas.restore();
}

const double _courseHeight = 4;
const double _brickLength = 8;

void _paintBrickCourses(
  PixelPainter pixels, {
  required double top,
  required double bottom,
}) {
  final random = math.Random(3);
  pixels.box(0, top, 64, bottom - top, SchoolColors.mortar);
  for (var y = top; y < bottom; y += _courseHeight) {
    final isOffset = (y / _courseHeight).floor().isOdd;
    final first = isOffset ? -_brickLength / 2 : 0.0;
    final split = _brickColor(random);
    for (var x = first; x < 64; x += _brickLength) {
      final crossesEdge = x < 0 || x + _brickLength > 64;
      final color = crossesEdge ? split : _brickColor(random);
      pixels.box(x, y, _brickLength - 1, _courseHeight - 1, color);
    }
  }
}

Color _brickColor(math.Random random) => switch (random.nextInt(7)) {
  0 => SchoolColors.brickLight,
  1 || 2 => SchoolColors.brickDark,
  _ => SchoolColors.brick,
};

void _paintBrick(PixelPainter pixels) {
  _paintBrickCourses(pixels, top: 0, bottom: 64);
  pixels
    ..box(0, 0, 64, 4, SchoolColors.stone)
    ..box(0, 4, 64, 1, SchoolColors.stoneShade)
    ..box(0, 20, 64, 7, SchoolColors.stone)
    ..box(0, 20, 64, 1, SchoolColors.white)
    ..box(0, 26, 64, 1, SchoolColors.stoneShade)
    ..box(31, 21, 1, 5, SchoolColors.stoneShade);
  _darkenFoot(pixels);
}

void _darkenFoot(PixelPainter pixels) => pixels.fade(
  0,
  54,
  64,
  10,
  SchoolColors.shadow.withValues(alpha: 0),
  SchoolColors.shadow.withValues(alpha: 0.35),
);

void _paintPaintedWall(PixelPainter pixels) => pixels
  ..box(0, 0, 64, 34, SchoolColors.wallCream)
  ..fade(0, 37, 64, 20, SchoolColors.wallSageLight, SchoolColors.wallSage)
  ..speckle(seed: 5, marks: 70, strength: 0.07)
  ..box(0, 34, 64, 3, SchoolColors.wallStripe)
  ..box(0, 34, 64, 1, SchoolColors.wallSageLight)
  ..box(0, 57, 64, 7, SchoolColors.skirting)
  ..box(0, 57, 64, 1, SchoolColors.metal);

void _paintNoticeboard(PixelPainter pixels) {
  _paintPaintedWall(pixels);
  pixels
    ..box(7, 7, 50, 25, SchoolColors.woodShade)
    ..box(9, 9, 46, 21, SchoolColors.cork)
    ..box(9, 9, 46, 1, SchoolColors.corkShade)
    ..box(12, 12, 9, 12, SchoolColors.paintWhite)
    ..box(23, 11, 11, 8, SchoolColors.playYellow)
    ..box(24, 21, 8, 7, SchoolColors.wallSageLight)
    ..box(36, 12, 8, 11, SchoolColors.paintWhite)
    ..box(46, 11, 7, 9, SchoolColors.playBlue)
    ..box(45, 22, 8, 6, SchoolColors.playRed);
  for (final (x, y) in const [(14.0, 15.0), (38.0, 15.0)]) {
    for (var line = 0; line < 3; line++) {
      pixels.box(x, y + line * 2, 5, 1, SchoolColors.metal);
    }
  }
}

void _paintWindowInBrick(PixelPainter pixels) {
  _paintBrick(pixels);
  pixels
    ..box(5, 8, 54, 3, SchoolColors.stone)
    ..box(7, 11, 50, 34, SchoolColors.glassFromOutside)
    ..box(4, 45, 56, 4, SchoolColors.stone)
    ..box(4, 49, 56, 2, SchoolColors.brickDark);
  for (final (x, height) in const [(11.0, 9.0), (27.0, 12.0), (44.0, 8.0)]) {
    for (var row = 0.0; row < height; row++) {
      pixels.box(
        x + height - row,
        13 + row,
        5,
        1,
        SchoolColors.glassReflection,
      );
    }
  }
  _paintWindowFrame(pixels);
}

void _paintWindowInPaint(PixelPainter pixels) {
  _paintPaintedWall(pixels);
  pixels
    ..box(7, 9, 50, 36, SchoolColors.glassFromInside)
    ..box(7, 33, 50, 12, SchoolColors.glassTrees)
    ..disc(17, 34, 5, SchoolColors.glassTrees)
    ..disc(35, 33, 7, SchoolColors.glassTrees)
    ..disc(50, 35, 5, SchoolColors.glassTrees)
    ..box(4, 45, 56, 4, SchoolColors.windowFrame)
    ..box(4, 48, 56, 2, SchoolColors.windowFrameShade);
  _paintWindowFrame(pixels);
}

void _paintWindowFrame(PixelPainter pixels) {
  for (final x in const [6.0, 22.0, 39.0, 55.0]) {
    pixels
      ..box(x, 9, 3, 36, SchoolColors.windowFrame)
      ..box(x + 2, 9, 1, 36, SchoolColors.windowFrameShade);
  }
  for (final y in const [9.0, 20.0, 43.0]) {
    pixels
      ..box(6, y, 52, 2, SchoolColors.windowFrame)
      ..box(9, y + 2, 46, 1, SchoolColors.windowFrameShade);
  }
}

const List<Color> _bookColors = [
  SchoolColors.playRed,
  SchoolColors.playBlue,
  SchoolColors.wallSage,
  SchoolColors.playYellow,
  SchoolColors.stone,
  SchoolColors.brickDark,
  SchoolColors.doorShade,
  SchoolColors.lockerShade,
];

void _paintBookcase(PixelPainter pixels) {
  final random = math.Random(8);
  pixels.box(0, 0, 64, 64, SchoolColors.woodShade);
  for (final shelf in const [3.0, 18.0, 33.0, 48.0]) {
    pixels.box(3, shelf, 58, 13, SchoolColors.woodGap);
    var x = 4.0;
    while (x < 57) {
      final thickness = 2.0 + random.nextInt(3);
      final height = 8.0 + random.nextInt(4);
      final color = _bookColors[random.nextInt(_bookColors.length)];
      if (random.nextInt(9) > 0) {
        pixels
          ..box(x, shelf + 13 - height, thickness, height, color)
          ..box(
            x + thickness - 1,
            shelf + 13 - height,
            1,
            height,
            SchoolColors.shadow.withValues(alpha: 0.35),
          );
      }
      x += thickness;
    }
    pixels.box(0, shelf + 13, 64, 2, SchoolColors.woodLight);
  }
  pixels
    ..box(0, 0, 64, 3, SchoolColors.wood)
    ..box(0, 0, 3, 64, SchoolColors.wood)
    ..box(61, 0, 3, 64, SchoolColors.wood)
    ..box(0, 61, 64, 3, SchoolColors.woodShade);
}

void _paintCurtain(PixelPainter pixels) {
  pixels.box(0, 0, 64, 64, SchoolColors.playRedShade);
  for (var fold = 0.0; fold < 64; fold += 8) {
    pixels
      ..box(fold, 0, 4, 64, SchoolColors.playRed)
      ..box(fold, 0, 1, 64, SchoolColors.white.withValues(alpha: 0.18))
      ..box(fold + 7, 0, 1, 64, SchoolColors.shadow.withValues(alpha: 0.4));
  }
  pixels
    ..box(0, 0, 64, 6, SchoolColors.brassShade)
    ..box(0, 5, 64, 1, SchoolColors.brassLight)
    ..box(0, 58, 64, 2, SchoolColors.brass);
  _darkenFoot(pixels);
}

/// A hedge with a hollow to crouch in.
void _paintBush(PixelPainter pixels) {
  _paintHedge(pixels);
  pixels
    ..disc(32, 46, 15, SchoolColors.leafShadow)
    ..box(17, 46, 30, 18, SchoolColors.leafShadow)
    ..disc(32, 48, 11, SchoolColors.shadow)
    ..box(21, 48, 22, 16, SchoolColors.shadow);
}

/// The foot of the founder's statue, which is too tall to see the top of.
void _paintPlinth(PixelPainter pixels) {
  pixels
    ..box(0, 0, 64, 64, SchoolColors.stone)
    ..speckle(seed: 9, marks: 90, strength: 0.1)
    ..box(0, 0, 64, 5, SchoolColors.stoneShade)
    ..box(0, 5, 64, 1, SchoolColors.white)
    ..box(0, 50, 64, 14, SchoolColors.stoneShade)
    ..box(0, 50, 64, 1, SchoolColors.white)
    ..box(14, 18, 36, 20, SchoolColors.brassShade)
    ..box(15, 19, 34, 18, SchoolColors.brass);
  for (final y in const [23.0, 27.0, 31.0]) {
    pixels.box(20, y, 24, 1, SchoolColors.brassShade);
  }
  _darkenFoot(pixels);
}

void _paintHedge(PixelPainter pixels) {
  _paintLeaves(pixels);
  const tops = [3, 2, 1, 1, 3, 4, 2, 0, 1, 2, 4, 3, 1, 0, 2, 3];
  for (final (slot, height) in tops.indexed) {
    pixels.erase(slot * 4, 0, 4, height.toDouble());
  }
}

void _paintLeaves(PixelPainter pixels) {
  final random = math.Random(14);
  pixels.fade(0, 0, 64, 64, SchoolColors.leafDark, SchoolColors.leafShadow);
  for (var clump = 0; clump < 420; clump++) {
    final (x, y) = (random.nextInt(64).toDouble(), random.nextInt(62));
    final shade = random.nextInt(64) < y ~/ 1.4
        ? SchoolColors.leafDark
        : random.nextInt(4) == 0
        ? SchoolColors.leafLight
        : SchoolColors.leaf;
    for (final wrapped in [x, x - 64]) {
      pixels
        ..box(wrapped, y.toDouble(), 3, 2, shade)
        ..box(wrapped + 1, y + 2, 2, 1, SchoolColors.leafShadow);
    }
  }
}

void _paintBoards(PixelPainter pixels) {
  const boardWidth = 8.0;
  for (var board = 0; board < 8; board++) {
    final x = board * boardWidth;
    final color = switch (board % 3) {
      0 => SchoolColors.wood,
      1 => Color.lerp(SchoolColors.wood, SchoolColors.woodLight, 0.6)!,
      _ => Color.lerp(SchoolColors.wood, SchoolColors.woodShade, 0.35)!,
    };
    pixels
      ..box(x, 0, boardWidth, 64, color)
      ..box(x, 0, 1, 64, SchoolColors.woodLight)
      ..box(x + 7, 0, 1, 64, SchoolColors.woodGap)
      ..box(x + 2 + board % 4, 8, 1, 18, SchoolColors.woodShade)
      ..box(x + 5 - board % 3, 34, 1, 22, SchoolColors.woodShade);
    if (board.isEven) pixels.box(x + 3, 28, 2, 2, SchoolColors.woodGap);
  }
  for (final y in const [13.0, 47.0]) {
    pixels
      ..box(0, y, 64, 5, SchoolColors.woodShade)
      ..box(0, y, 64, 1, SchoolColors.woodLight)
      ..box(0, y + 5, 64, 1, SchoolColors.woodGap);
  }
  for (var x = 0.0; x < 64; x += boardWidth) {
    pixels
      ..erase(x, 0, 2, 2)
      ..erase(x + 6, 0, 2, 2)
      ..erase(x, 2, 1, 1)
      ..erase(x + 7, 2, 1, 1);
  }
  _darkenFoot(pixels);
}

void _paintRailings(PixelPainter pixels) {
  _paintLeaves(pixels);
  _paintBrickCourses(pixels, top: 40, bottom: 64);
  pixels
    ..box(0, 0, 64, 40, SchoolColors.shadow.withValues(alpha: 0.25))
    ..erase(0, 0, 64, 5)
    ..box(0, 38, 64, 4, SchoolColors.stone)
    ..box(0, 42, 64, 1, SchoolColors.stoneShade)
    ..box(0, 8, 64, 2, SchoolColors.railing)
    ..box(0, 33, 64, 2, SchoolColors.railing);
  for (var x = 3.0; x < 64; x += 8) {
    pixels
      ..box(x, 2, 2, 36, SchoolColors.railing)
      ..box(x, 2, 1, 36, SchoolColors.metalDark)
      ..box(x - 1, 3, 4, 2, SchoolColors.railing);
  }
  _darkenFoot(pixels);
}

void _paintClimbingFrame(PixelPainter pixels) {
  _paintLeaves(pixels);
  pixels
    ..box(0, 0, 64, 64, SchoolColors.shadow.withValues(alpha: 0.35))
    ..erase(0, 0, 64, 6);
  for (final y in const [18.0, 32.0, 46.0]) {
    _paintBar(
      pixels,
      Rect.fromLTWH(0, y, 64, 4),
      SchoolColors.playYellow,
      SchoolColors.playYellowShade,
    );
  }
  _paintBar(
    pixels,
    const Rect.fromLTWH(0, 3, 64, 5),
    SchoolColors.playBlue,
    SchoolColors.playBlueShade,
  );
  for (final x in const [2.0, 23.0, 44.0]) {
    pixels
      ..box(x, 0, 5, 64, SchoolColors.playRed)
      ..box(x + 1, 0, 1, 64, SchoolColors.white.withValues(alpha: 0.35))
      ..box(x + 4, 0, 1, 64, SchoolColors.playRedShade);
    for (final y in const [18.0, 32.0, 46.0]) {
      pixels.box(x - 1, y - 1, 7, 6, SchoolColors.playRedShade);
    }
  }
  pixels.box(0, 61, 64, 3, SchoolColors.woodShade);
}

void _paintBar(PixelPainter pixels, Rect bar, Color color, Color shade) =>
    pixels
      ..box(bar.left, bar.top, bar.width, bar.height, color)
      ..box(
        bar.left,
        bar.top,
        bar.width,
        1,
        SchoolColors.white.withValues(alpha: 0.4),
      )
      ..box(bar.left, bar.bottom - 1, bar.width, 1, shade);

void _paintShed(PixelPainter pixels) {
  for (var y = 8.0; y < 64; y += 8) {
    pixels
      ..fade(0, y, 64, 7, SchoolColors.timberLight, SchoolColors.timber)
      ..box(0, y + 7, 64, 1, SchoolColors.woodGap)
      ..box((y * 5) % 50, y + 3, 14, 1, SchoolColors.timberShade)
      ..box((y * 11) % 56, y + 5, 8, 1, SchoolColors.timberShade);
  }
  pixels
    ..box(0, 0, 64, 8, SchoolColors.roofFelt)
    ..box(0, 0, 64, 1, SchoolColors.metal)
    ..box(0, 6, 64, 2, SchoolColors.timberShade)
    ..box(0, 8, 64, 2, SchoolColors.shadow.withValues(alpha: 0.35));
  _darkenFoot(pixels);
}

void _paintShedDoor(PixelPainter pixels) {
  _paintShed(pixels);
  pixels.box(13, 13, 38, 51, SchoolColors.woodGap);
  for (var x = 15.0; x < 49; x += 7) {
    pixels
      ..box(x, 15, 6, 49, SchoolColors.timberLight)
      ..box(x + 5, 15, 1, 49, SchoolColors.timberShade);
  }
  for (final y in const [20.0, 50.0]) {
    pixels
      ..box(15, y, 34, 5, SchoolColors.timber)
      ..box(15, y, 34, 1, SchoolColors.woodLight)
      ..box(15, y + 2, 9, 2, SchoolColors.metalDark);
  }
  pixels
    ..box(41, 35, 10, 2, SchoolColors.metalDark)
    ..box(44, 36, 5, 6, SchoolColors.brass)
    ..box(44, 41, 5, 1, SchoolColors.brassShade);
}

void _paintPlayhouse(PixelPainter pixels) {
  for (var y = 18.0; y < 64; y += 6) {
    pixels
      ..box(0, y, 64, 6, SchoolColors.playYellow)
      ..box(0, y + 5, 64, 1, SchoolColors.playYellowShade);
  }
  _paintPlayhouseRoof(pixels);
  _paintPlayhouseDoorway(pixels);
  _paintPlayhouseWindow(pixels);
  for (final x in const [0.0, 61.0]) {
    pixels
      ..box(x, 20, 3, 44, SchoolColors.windowFrame)
      ..box(x + 2, 20, 1, 44, SchoolColors.windowFrameShade);
  }
  _darkenFoot(pixels);
}

void _paintPlayhouseRoof(PixelPainter pixels) {
  pixels.box(0, 0, 64, 17, SchoolColors.playRed);
  for (var row = 0; row < 3; row++) {
    final y = 5.0 + row * 5;
    pixels.box(0, y, 64, 1, SchoolColors.playRedShade);
    for (var x = row.isOdd ? 4.0 : 0.0; x < 64; x += 8) {
      pixels.box(x, y - 4, 1, 4, SchoolColors.playRedShade);
    }
  }
  pixels
    ..box(0, 0, 64, 1, SchoolColors.white.withValues(alpha: 0.4))
    ..box(0, 17, 64, 3, SchoolColors.windowFrame)
    ..box(0, 20, 64, 2, SchoolColors.playYellowShade);
}

void _paintPlayhouseDoorway(PixelPainter pixels) => pixels
  ..box(7, 25, 24, 39, SchoolColors.playBlue)
  ..box(7, 25, 24, 1, SchoolColors.white.withValues(alpha: 0.4))
  ..box(30, 25, 1, 39, SchoolColors.playBlueShade)
  ..box(10, 28, 18, 36, SchoolColors.shadow)
  ..fade(10, 50, 18, 14, SchoolColors.shadow, SchoolColors.woodGap);

void _paintPlayhouseWindow(PixelPainter pixels) {
  pixels
    ..box(37, 27, 19, 17, SchoolColors.windowFrame)
    ..box(39, 29, 15, 13, SchoolColors.glassFromOutside)
    ..box(45, 29, 2, 13, SchoolColors.windowFrame)
    ..box(39, 35, 15, 1, SchoolColors.windowFrame)
    ..box(36, 47, 21, 5, SchoolColors.playBlue)
    ..box(36, 51, 21, 1, SchoolColors.playBlueShade);
  for (final x in const [38.0, 43.0, 48.0, 53.0]) {
    pixels
      ..box(x, 45, 2, 2, SchoolColors.leaf)
      ..box(x - 1, 43, 3, 2, SchoolColors.playRed);
  }
}

void _paintFrontDoor(PixelPainter pixels) {
  pixels.box(0, 0, 64, 64, SchoolColors.windowFrame);
  for (final x in const [3.0, 33.0]) {
    pixels
      ..box(x, 4, 28, 60, SchoolColors.signGreen)
      ..box(x + 3, 8, 22, 26, SchoolColors.outdoorLight)
      ..box(x + 3, 26, 22, 8, SchoolColors.glassTrees)
      ..box(x + 3, 42, 22, 17, SchoolColors.outdoorLight)
      ..box(x + 3, 42, 22, 4, SchoolColors.glassTrees)
      ..box(x + 2, 36, 24, 3, SchoolColors.metalLight)
      ..box(x + 2, 38, 24, 1, SchoolColors.metalDark);
  }
  pixels.box(31, 4, 2, 60, SchoolColors.shadow);
}

void _paintGate(PixelPainter pixels) {
  _paintStreet(pixels);
  for (var x = 1.0; x < 64; x += 6) {
    pixels
      ..box(x, 4, 2, 58, SchoolColors.railing)
      ..box(x, 4, 1, 58, SchoolColors.metalDark);
  }
  for (final y in const [8.0, 36.0, 58.0]) {
    pixels.box(0, y, 64, 3, SchoolColors.railing);
  }
  pixels
    ..box(30, 2, 4, 62, SchoolColors.railing)
    ..box(27, 34, 10, 7, SchoolColors.metalDark)
    ..box(29, 36, 2, 3, SchoolColors.brass)
    ..erase(0, 0, 30, 4)
    ..erase(34, 0, 30, 4);
}

void _paintStreet(PixelPainter pixels) => pixels
  ..box(0, 0, 64, 30, SchoolColors.outdoorLight)
  ..box(4, 12, 24, 20, SchoolColors.brickLight)
  ..box(2, 6, 28, 7, SchoolColors.roofFelt)
  ..box(8, 17, 5, 6, SchoolColors.windowFrame)
  ..box(18, 17, 5, 6, SchoolColors.windowFrame)
  ..disc(46, 20, 11, SchoolColors.leaf)
  ..box(44, 28, 4, 6, SchoolColors.woodShade)
  ..box(0, 32, 64, 4, SchoolColors.pavement)
  ..box(0, 36, 64, 14, SchoolColors.street)
  ..box(6, 42, 12, 1, SchoolColors.paintWhite)
  ..box(38, 42, 12, 1, SchoolColors.paintWhite)
  ..box(0, 50, 64, 14, SchoolColors.pavement);
