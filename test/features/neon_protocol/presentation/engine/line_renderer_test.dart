import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart'
    show TextDirection, TextPainter, TextSpan;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/line_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/game_font.dart';
import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _screen = Size(480, 320);
const _narrowScreen = Size(160, 320);

/// The player looks east at a wall with a room behind it.
const _walledOff = [
  '############',
  '#P...#.....#',
  '#....#.....#',
  '#....#.....#',
  '############',
];

void main() {
  setUpAll(loadGameFont);

  void addHunter(
    GameWorld world,
    HunterProfile profile, {
    required double ahead,
    double right = 0,
  }) => world.hunters.add(
    Hunter(
      profile: profile,
      position: world.player.position + Vector2(ahead, right),
      grid: world.grid,
    ),
  );

  /// The player looks east, with a hunter [ahead] of him and to his [right].
  GameWorld worldWith({
    required double ahead,
    double right = 0,
    double playerX = 5.5,
  }) {
    final world = GameWorld(levelOf(openField));
    world.player
      ..angle = 0
      ..position = Vector2(playerX, 5.5);
    addHunter(world, HunterProfile.stub, ahead: ahead, right: right);
    return world;
  }

  CameraView cameraOf(GameWorld world, Size size) =>
      CameraView()..update(size: size, fovDegrees: 70, player: world.player);

  Future<RenderedPixels> view(
    WidgetTester tester,
    GameWorld world, {
    Size size = _screen,
    bool isSpeaking = true,
    List<Rect> hud = const [],
    LineRenderer? keptRenderer,
  }) {
    final voices = HunterVoices(random: math.Random(1));
    if (isSpeaking) {
      for (final hunter in HunterProfile.values) {
        voices.hear(
          GameEvent(GameEventType.lostSight, Vector2.zero(), hunter: hunter),
          at: 0,
        );
      }
    }
    final renderer = keptRenderer ?? LineRenderer();
    if (keptRenderer == null) addTearDown(renderer.dispose);
    return drawn(
      tester,
      size,
      (canvas) => renderer.render(
        canvas,
        size,
        world,
        cameraOf(world, size),
        voices,
        0,
        keptClear: hud,
      ),
    );
  }

  /// Where the line he says is written.
  Future<Rect> lineIn(
    WidgetTester tester,
    GameWorld world, {
    Size size = _screen,
    List<Rect> hud = const [],
    LineRenderer? keptRenderer,
  }) async => _writtenPartOf(
    await view(
      tester,
      world,
      size: size,
      hud: hud,
      keptRenderer: keptRenderer,
    ),
    size,
  );

  testWidgets('a line is drawn over a hunter in view', (tester) async {
    final world = worldWith(ahead: 3, right: 0.5);
    final line = await lineIn(tester, world);

    final hunter = world.hunters.single.position;
    final camera = cameraOf(world, _screen);
    final (:depth, :screenX) = camera.project(hunter.x, hunter.y);
    final topOfHead =
        camera.floorAt(depth) - Hunter.height * camera.focalLength / depth;
    expect(line.center.dx, closeTo(screenX, 6));
    expect(line.bottom, lessThan(topOfHead));
    expect(line.bottom, greaterThan(topOfHead - 40));
  });

  testWidgets('a line over his own head carries no name, and one at the edge '
      'does', (tester) async {
    final overHead = await lineIn(tester, worldWith(ahead: 3));
    final atEdge = await lineIn(tester, worldWith(ahead: -3, right: 1));
    expect(
      atEdge.width - overHead.width,
      closeTo(_widthOf('Stub: '), 4),
    );
  });

  for (final (side, right) in const [('left', -1.0), ('right', 1.0)]) {
    testWidgets('a hunter in earshot ahead but behind a wall is quoted at the '
        '$side edge with his name', (tester) async {
      final world = GameWorld(levelOf(_walledOff));
      world.player
        ..angle = 0
        ..position = Vector2(4.5, 2.5);
      addHunter(world, HunterProfile.stub, ahead: 2, right: right);
      expect(world.isAwareOf(world.hunters.single), isTrue);

      final line = await lineIn(tester, world);
      expect(
        side == 'left' ? line.left : _screen.width - line.right,
        inInclusiveRange(4, 16),
      );
      final overHead = await lineIn(tester, worldWith(ahead: 3));
      expect(line.width, greaterThan(overHead.width + 40));
    });
  }

  testWidgets('a hunter past the side of the screen is quoted at that edge', (
    tester,
  ) async {
    final line = await lineIn(tester, worldWith(ahead: 1, right: 3));
    expect(_screen.width - line.right, inInclusiveRange(4, 16));
    expect(line.center.dy, closeTo(_screen.height / 2, 10));
  });

  testWidgets('two stacked lines both carry names', (tester) async {
    final world = worldWith(ahead: 3);
    final alone = _writtenRowsOf(await view(tester, world)).single;
    addHunter(world, HunterProfile.moose, ahead: 3);
    final stacked = _writtenRowsOf(await view(tester, world));
    final moosesNamed = _widthOf('Moose: ');
    expect(stacked, hasLength(2));
    expect(stacked.last.width, greaterThan(moosesNamed + 40));
    expect(stacked.first.width, greaterThan(alone.width + 40));
  });

  testWidgets('a line is drawn clear of the minimap and its tag', (
    tester,
  ) async {
    final world = worldWith(ahead: 0.9, right: 0.5);
    final before = await lineIn(tester, world);
    final map = MinimapRenderer.frameOn(_screen);
    final tag = Rect.fromLTRB(map.left, map.bottom + 8, map.right, 138);
    expect(before.overlaps(map), isTrue);

    final line = await lineIn(tester, world, hud: [map, tag]);
    expect(line.overlaps(map), isFalse);
    expect(line.overlaps(tag), isFalse);
    expect(line.width, greaterThan(before.width + 40), reason: 'his name');
  });

  testWidgets('a line is drawn clear of the message band', (tester) async {
    const band = Rect.fromLTRB(12, 12, 360, 150);
    final world = worldWith(ahead: 3, right: -0.5);
    expect((await lineIn(tester, world)).overlaps(band), isTrue);
    final line = await lineIn(tester, world, hud: const [band]);
    expect(line.overlaps(band), isFalse);
    expect(line.top, greaterThan(band.bottom));
  });

  testWidgets('a line with no room above or below goes beside', (tester) async {
    const column = Rect.fromLTRB(230, 0, 380, 320);
    final world = worldWith(ahead: 3);
    addHunter(world, HunterProfile.moose, ahead: 3);
    world.hunters.removeAt(0);
    final line = await lineIn(tester, world, hud: const [column]);
    expect(line.overlaps(column), isFalse);
    expect(
      (Offset.zero & _screen).expandToInclude(line),
      Offset.zero & _screen,
    );
  });

  testWidgets('a line that just touches the HUD only moves aside', (
    tester,
  ) async {
    final world = worldWith(ahead: 3);
    final before = await lineIn(tester, world);
    final plate = Rect.fromLTRB(0, 0, before.left + 6, 300);
    final line = await lineIn(tester, world, hud: [plate]);
    expect(line.overlaps(plate), isFalse);
    expect(line.top, closeTo(before.top, 1));
  });

  testWidgets('a line that fits nowhere is left out', (tester) async {
    final pixels = await view(
      tester,
      worldWith(ahead: 3),
      hud: [Offset.zero & _screen],
    );
    expect(pixels.bytes, everyElement(0));
  });

  testWidgets('nobody asks where the HUD is while nobody speaks', (
    tester,
  ) async {
    final voices = HunterVoices();
    final world = worldWith(ahead: 3);
    final renderer = LineRenderer();
    addTearDown(renderer.dispose);
    final silent = await drawn(
      tester,
      _screen,
      (canvas) => renderer.render(
        canvas,
        _screen,
        world,
        cameraOf(world, _screen),
        voices,
        0,
        keptClear: Iterable.generate(1, (_) => fail('nobody is speaking')),
      ),
    );
    expect(silent.bytes, everyElement(0));
  });

  testWidgets('nothing is drawn for a hunter the player is not aware of', (
    tester,
  ) async {
    final world = worldWith(ahead: -9, playerX: 10.5);
    expect(world.isAwareOf(world.hunters.single), isFalse);
    expect((await view(tester, world)).bytes, everyElement(0));
  });

  testWidgets('nothing is drawn while nobody speaks', (tester) async {
    final silent = await view(tester, worldWith(ahead: 3), isSpeaking: false);
    expect(silent.bytes, everyElement(0));
  });

  testWidgets('a hunter in earshot behind the player is quoted at the edge '
      'on his side', (tester) async {
    final onTheLeft = await lineIn(
      tester,
      worldWith(ahead: -3, right: -1),
    );
    expect(onTheLeft.left, inInclusiveRange(8, 16));
    expect(onTheLeft.center.dy, closeTo(_screen.height / 2, 10));

    final onTheRight = await lineIn(
      tester,
      worldWith(ahead: -3, right: 1),
    );
    expect(_screen.width - onTheRight.right, inInclusiveRange(4, 16));
    expect(onTheRight.center.dy, closeTo(_screen.height / 2, 10));
  });

  testWidgets('a hunter right behind the player keeps his side while his line '
      'shows, however the player turns', (tester) async {
    final renderer = LineRenderer();
    addTearDown(renderer.dispose);
    final world = worldWith(ahead: -3);
    double bearing() => world.player.bearingOf(
      world.hunters.single.position - world.player.position,
    );
    Future<Rect> nextFrame() => lineIn(tester, world, keptRenderer: renderer);

    world.player.angle = 0.01;
    expect(bearing(), closeTo(math.pi, 0.02));
    final onTheRight = await nextFrame();
    expect(onTheRight.center.dx, greaterThan(_screen.width / 2));

    world.player.angle = -0.01;
    expect(bearing(), closeTo(-math.pi, 0.02));
    expect(await nextFrame(), onTheRight);

    await view(tester, world, isSpeaking: false, keptRenderer: renderer);
    final nextLine = await nextFrame();
    expect(nextLine.center.dx, lessThan(_screen.width / 2));
  });

  testWidgets('a hunter out of sight to one side changes edges when the '
      'player turns round', (tester) async {
    final renderer = LineRenderer();
    addTearDown(renderer.dispose);
    final world = worldWith(ahead: 0, right: 3);
    Future<Rect> nextFrame() => lineIn(tester, world, keptRenderer: renderer);

    final onTheRight = await nextFrame();
    expect(_screen.width - onTheRight.right, inInclusiveRange(4, 16));
    world.player.angle = math.pi;
    expect((await nextFrame()).left, inInclusiveRange(8, 16));
  });

  testWidgets('a line stays on the screen, however near he is', (tester) async {
    final line = await lineIn(tester, worldWith(ahead: 0.4, right: -2));
    expect(line.left, greaterThanOrEqualTo(8));
    expect(line.top, greaterThanOrEqualTo(8));
  });

  testWidgets('a line too long for a narrow screen is broken in two', (
    tester,
  ) async {
    final world = worldWith(ahead: 3);
    final whole = await lineIn(tester, world);
    final broken = await lineIn(tester, world, size: _narrowScreen);
    expect(whole.width, greaterThan(_narrowScreen.width));
    expect(broken.left, greaterThanOrEqualTo(8));
    expect(broken.right, lessThan(_narrowScreen.width));
    expect(broken.height, greaterThan(whole.height * 1.5));
  });

  testWidgets('two hunters behind the player on one side can both be read', (
    tester,
  ) async {
    final world = worldWith(ahead: -3, right: -1);
    addHunter(world, HunterProfile.moose, ahead: -2, right: -2);
    expect(_rowsOfText(await view(tester, world)), hasLength(2));
  });

  testWidgets('two hunters in view close together can both be read', (
    tester,
  ) async {
    final world = worldWith(ahead: 3);
    addHunter(world, HunterProfile.moose, ahead: 3.1, right: 0.1);
    expect(_rowsOfText(await view(tester, world)), hasLength(2));
  });

  testWidgets('lines with no room above are stacked downwards', (tester) async {
    final world = worldWith(ahead: 0.4);
    addHunter(world, HunterProfile.moose, ahead: 0.4);
    addHunter(world, HunterProfile.slink, ahead: 0.4);
    final rows = _rowsOfText(await view(tester, world));
    expect(rows, hasLength(3));
    expect(rows.first.top, inInclusiveRange(8, 16));
  });

  testWidgets('stacked lines keep their places, whoever comes first', (
    tester,
  ) async {
    final world = worldWith(ahead: 3);
    addHunter(world, HunterProfile.moose, ahead: 3);
    final before = await view(tester, world);
    world.hunters.add(world.hunters.removeAt(0));
    expect((await view(tester, world)).bytes, before.bytes);
  });
}

/// The bands of the screen that have writing in them, from the top down, with
/// clear pixels between one and the next.
List<({int top, int bottom})> _rowsOfText(RenderedPixels pixels) {
  final rows = <({int top, int bottom})>[];
  int? top;
  for (var y = 0; y <= _screen.height; y++) {
    final isWritten =
        y < _screen.height &&
        Iterable<int>.generate(
          _screen.width.toInt(),
        ).any((x) => pixels.alphaAt(x, y) > 0);
    if (isWritten) {
      top ??= y;
    } else if (top != null) {
      rows.add((top: top, bottom: y));
      top = null;
    }
  }
  return rows;
}

List<Rect> _writtenRowsOf(RenderedPixels pixels) => [
  for (final (:top, :bottom) in _rowsOfText(pixels))
    _writtenPartOf(pixels, _screen, top: top, bottom: bottom),
];

double _widthOf(String words) {
  final painter = TextPainter(
    text: TextSpan(
      text: words,
      style: GameText.pixel(const Color(0xFFFFFFFF)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Leaves out the faint rim that smoothing gives a letter.
Rect _writtenPartOf(
  RenderedPixels pixels,
  Size size, {
  int top = 0,
  int? bottom,
}) {
  Rect? written;
  for (var y = top; y < (bottom ?? size.height); y++) {
    for (var x = 0; x < size.width; x++) {
      if (pixels.alphaAt(x, y) < 128) continue;
      final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
      written = written?.expandToInclude(pixel) ?? pixel;
    }
  }
  return written ?? fail('nothing is written');
}
