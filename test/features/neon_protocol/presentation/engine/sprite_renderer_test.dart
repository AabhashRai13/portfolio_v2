import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _size = Size(120, 80);
const _columns = 60;

double _noWalls(int column) => double.infinity;

void main() {
  group('VisibleRuns', () {
    final runs = VisibleRuns();

    List<(int, int)> runsBefore(
      List<double> walls, {
      required int first,
      required int last,
    }) {
      runs.find(
        depth: Float32List.fromList(walls),
        first: first,
        last: last,
        spriteDepth: 3,
      );
      return [
        for (var run = 0; run < runs.count; run++)
          (runs.startOf(run), runs.endOf(run)),
      ];
    }

    test('a sprite is cut where a wall is nearer', () {
      expect(runsBefore([5, 5, 2, 2, 5], first: 0, last: 5), [(0, 2), (4, 5)]);
    });

    test('a sprite wholly behind a wall has no runs', () {
      expect(runsBefore([2, 2, 2], first: 0, last: 3), isEmpty);
    });

    test('only the columns the sprite covers count', () {
      expect(runsBefore([9, 9, 9, 9], first: 1, last: 3), [(1, 3)]);
    });

    test('the runs of one sprite are forgotten for the next', () {
      runsBefore([5, 2, 5, 2, 5], first: 0, last: 5);
      expect(runsBefore([2, 5, 2], first: 0, last: 3), [(1, 2)]);
    });

    test('every other column of the widest screen fits', () {
      final columns = RenderDetail.high.rayCount;
      final striped = [
        for (var column = 0; column < columns; column++)
          if (column.isEven) 5.0 else 2.0,
      ];
      expect(
        runsBefore(striped, first: 0, last: columns),
        hasLength(columns ~/ 2),
      );
    });
  });

  group('SpriteRenderer', () {
    /// [walls] is the distance to the wall in each column.
    Future<RenderedPixels> drawWorld(
      WidgetTester tester,
      GameArt art,
      GameWorld world, {
      double Function(int column) walls = _noWalls,
      bool isFollowed = false,
    }) {
      final camera = CameraView();
      if (isFollowed) {
        camera.follow(
          size: _size,
          fovDegrees: 70,
          player: world.player,
          eye: world.eye..settle(world.player, world.grid),
        );
      } else {
        camera.update(size: _size, fovDegrees: 70, player: world.player);
      }
      return drawn(
        tester,
        _size,
        (canvas) => SpriteRenderer(art).render(
          canvas,
          _size,
          world,
          camera,
          Float32List.fromList(List.generate(_columns, walls)),
          List.filled(_columns, false),
          _columns,
          0,
        ),
      );
    }

    testWidgets('no wall hides the player, as one hides a hunter', (
      tester,
    ) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      final world = GameWorld(levelOf(openField))
        ..player.angle = 0
        ..player.position = Vector2(5.5, 5.5);
      double nearWall(int _) => 0.5;
      final alone = await drawWorld(
        tester,
        art,
        world,
        walls: nearWall,
        isFollowed: true,
      );
      expect(alone.bytes, contains(greaterThan(0)));
      world.hunters.add(
        Hunter(
          profile: HunterProfile.moose,
          position: Vector2(7.5, 5.5),
          grid: world.grid,
        ),
      );
      final withMoose = await drawWorld(
        tester,
        art,
        world,
        walls: nearWall,
        isFollowed: true,
      );
      expect(withMoose.bytes, alone.bytes);
    });

    testWidgets('a tree shows over a nearer wall, and a bin does not', (
      tester,
    ) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      Future<RenderedPixels> drawBehindWall(
        String prop,
        String onRow, {
        required double wallAt,
      }) {
        final world = GameWorld(
          LevelDefinition(
            name: 'Dressed',
            briefing: '',
            debriefing: '',
            exit: 'gate',
            errands: const [findKeys],
            theme: LevelTheme.frontYard,
            rows: const ['FFFFFFF', 'FP....F', 'FFFFFFF'],
            dressing: LevelDressing(rows: ['.......', onRow, '.......']),
          ),
        )..player.angle = 0;
        expect(world.level.dressing.rows[1], contains(prop));
        return drawWorld(tester, art, world, walls: (_) => wallAt);
      }

      const aboveTheWall = 20;
      const onTheWall = 34;
      final tree = await drawBehindWall('T', '......T', wallAt: 4);
      expect(tree.alphaAt(60, aboveTheWall), greaterThan(0));
      expect(tree.alphaAt(60, onTheWall), 0);
      final bin = await drawBehindWall('i', '.....i.', wallAt: 3);
      expect(bin.bytes, everyElement(0));
    });

    testWidgets('a tree behind a wall shows in the open, not over a ceiling', (
      tester,
    ) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      Future<RenderedPixels> drawTreeBehindWall({required String floor}) {
        final world = GameWorld(
          LevelDefinition(
            name: 'Dressed',
            briefing: '',
            debriefing: '',
            exit: 'gate',
            errands: const [findKeys],
            theme: LevelTheme.frontYard,
            rows: ['########', '#P$floor$floor#..#', '########'],
            dressing: const LevelDressing(
              rows: ['........', '......T.', '........'],
            ),
          ),
        )..player.angle = 0;
        final camera = CameraView()
          ..update(size: _size, fovDegrees: 70, player: world.player);
        final scene = SceneRenderer(art);
        addTearDown(scene.dispose);
        scene.render(
          Canvas(PictureRecorder()),
          _size,
          world.grid,
          camera,
          RenderDetail.low,
          world.level.theme,
        );
        return drawn(
          tester,
          _size,
          (canvas) => SpriteRenderer(art).render(
            canvas,
            _size,
            world,
            camera,
            scene.depth,
            scene.wallsUnderRoof,
            RenderDetail.low.rayCount,
            0,
          ),
        );
      }

      final outdoors = await drawTreeBehindWall(floor: '.');
      expect(outdoors.bytes, contains(isPositive));
      final indoors = await drawTreeBehindWall(floor: ',');
      expect(indoors.bytes, everyElement(0));
    });

    /// Draws a hunter [ahead] of the player.
    Future<RenderedPixels> drawMan(
      WidgetTester tester, {
      required double ahead,
      required double Function(int column) walls,
    }) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      final world = GameWorld(levelOf(openField));
      world.player.angle = 0;
      world.hunters.add(
        Hunter(
          profile: HunterProfile.moose,
          position: world.player.position + Vector2(ahead, 0),
          grid: world.grid,
        ),
      );
      return drawWorld(tester, art, world, walls: walls);
    }

    bool isPainted(RenderedPixels pixels, int x) => [
      for (var y = 0; y < _size.height; y++) pixels.alphaAt(x, y),
    ].any((alpha) => alpha > 200);

    testWidgets('a hunter in the open is drawn whole', (tester) async {
      final pixels = await drawMan(tester, ahead: 2, walls: (_) => 9);
      expect(isPainted(pixels, 57), isTrue);
      expect(isPainted(pixels, 63), isTrue);
    });

    testWidgets('a corner hides the part of a hunter behind it', (
      tester,
    ) async {
      final pixels = await drawMan(
        tester,
        ahead: 2,
        walls: (column) => column < _columns / 2 ? 1 : 9,
      );
      expect(isPainted(pixels, 57), isFalse);
      expect(isPainted(pixels, 63), isTrue);
    });

    testWidgets('a hunter takes the colour of the light where he stands', (
      tester,
    ) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      Future<double> bluenessOfManOn(String floor) async {
        final world = GameWorld(
          levelOf(
            [
              for (final row in openField)
                row.replaceAll('.', floor).replaceAll('P', floor),
            ]..[1] = '#P${floor * 9}#',
            theme: LevelTheme.frontYard,
          ),
        )..player.angle = 0;
        world.hunters.add(
          Hunter(
            profile: HunterProfile.moose,
            position: world.player.position + Vector2(2, 0),
            grid: world.grid,
          ),
        );
        final pixels = await drawWorld(tester, art, world, walls: (_) => 9);
        var (red, blue) = (0, 0);
        for (var y = 0; y < _size.height; y++) {
          for (var x = 0; x < _size.width; x++) {
            if (pixels.alphaAt(x, y) < 200) continue;
            red += pixels.redAt(x, y);
            blue += pixels.blueAt(x, y);
          }
        }
        return blue / red;
      }

      final inTheSun = await bluenessOfManOn('.');
      final underARoof = await bluenessOfManOn(',');
      expect(underARoof, greaterThan(inTheSun * 1.3));
    });

    testWidgets('a hunter behind the player or past the haze is skipped', (
      tester,
    ) async {
      for (final ahead in [-2.0, 40.0]) {
        final pixels = await drawMan(tester, ahead: ahead, walls: _noWalls);
        expect(pixels.bytes, everyElement(0));
      }
    });
  });
}
