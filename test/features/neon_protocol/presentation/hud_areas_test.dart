import 'dart:math' as math;

import 'package:flame/game.dart' hide Matrix4, Vector2;
import 'package:flutter/material.dart' hide Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/line_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/game_hud.dart';
import 'package:vector_math/vector_math.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/fake_pointer_lock.dart';
import '../helpers/game_font.dart';
import '../helpers/loaded_game.dart';
import '../helpers/rendered_pixels.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

const _sidewaysPhone = Size(667, 375);
const _touchLabels = ['Move', 'Creep', 'Run', 'Crawl', 'Pause'];

void main() {
  setUpAll(loadGameFont);

  late NeonProtocolController controller;

  /// A level in play with Rice speaking, on a phone unless told otherwise.
  Future<NeonProtocolGame> play(
    WidgetTester tester, {
    required Message message,
    Size size = _sidewaysPhone,
    EdgeInsets around = EdgeInsets.zero,
  }) async {
    setViewSize(tester, around.inflateSize(size));
    controller = sessionOf([_answeredWith(message)]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Padding(
          padding: around,
          child: NeonProtocolGameView(
            controller: controller,
            pointerLock: FakePointerLock(),
          ),
        ),
      ),
    );
    controller.startNewGame();
    await letGameLoad(tester);
    takeKeys(controller);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    expect(find.text(message.words), findsOneWidget);
    return tester
        .widget<GameWidget<NeonProtocolGame>>(
          find.byType(GameWidget<NeonProtocolGame>),
        )
        .game!;
  }

  Rect plateAround(WidgetTester tester, String words) => tester.getRect(
    find
        .ancestor(of: find.text(words), matching: find.byType(DecoratedBox))
        .first,
  );

  testWidgets('every part of the HUD and each touch control is an area of '
      'the canvas, wherever the game is on the page', (tester) async {
    const around = EdgeInsets.only(left: 40, top: 30);
    final message = remarkOnSeeing(HunterProfile.stub);
    final game = await play(tester, message: message, around: around);
    final areas = game.hudAreas.all.toList();
    final parts = {
      'map': MinimapRenderer.frameOn(_sidewaysPhone),
      for (final (name, rect) in [
        ('objective', plateAround(tester, 'Get to the back door')),
        ('message', plateAround(tester, message.words)),
        for (final label in _touchLabels)
          (label, tester.getRect(find.bySemanticsLabel(label))),
      ])
        name: rect.shift(-around.topLeft),
    };
    for (final MapEntry(key: name, value: part) in parts.entries) {
      expect(
        areas.where((area) => _isNearly(area, part)),
        hasLength(1),
        reason: '$name at $part, among $areas',
      );
    }
    final status = tester
        .getRect(find.byKey(GameHud.statusKey))
        .shift(-around.topLeft);
    expect(
      areas.where(
        (area) => status.inflate(1).expandToInclude(area) == status.inflate(1),
      ),
      isNotEmpty,
    );
  });

  testWidgets('controls that go away leave no area behind', (tester) async {
    final game = await play(
      tester,
      message: remarkOnSeeing(HunterProfile.stub),
    );
    final before = game.hudAreas.all.length;
    controller.pause();
    await tester.pump();
    expect(game.hudAreas.all.length, before - _touchLabels.length);
  });

  for (final (name, message) in [
    ('a remark', remarkOnSeeing(HunterProfile.stub)),
    ('the rota', rotaRemark(stroudsRound: 1, grimsbysRound: 0)),
  ]) {
    testWidgets('on a sideways phone long lines are whole and clear of '
        'everything during $name', (tester) async {
      final game = await play(tester, message: message);
      final areas = game.hudAreas.all.toList();
      final world = controller.world!;
      world.player
        ..angle = 0
        ..position = Vector2(5.5, 5.5);
      final renderer = LineRenderer();
      addTearDown(renderer.dispose);
      for (final (ahead, right) in const [
        (3.0, -1.5),
        (3.0, 0.0),
        (3.0, 1.5),
        (1.0, 0.6),
        (-2.0, -1.0),
        (-2.0, 1.0),
      ]) {
        world.hunters
          ..clear()
          ..add(
            Hunter(
              profile: HunterProfile.grimsby,
              position: world.player.position + Vector2(ahead, right),
              grid: world.grid,
            ),
          );
        final voices = HunterVoices(random: math.Random(1))
          ..hear(
            GameEvent(
              GameEventType.cameRound,
              Vector2.zero(),
              hunter: HunterProfile.grimsby,
            ),
            at: 0,
          );
        final camera = CameraView()
          ..update(size: _sidewaysPhone, fovDegrees: 70, player: world.player);
        final pixels = await drawn(
          tester,
          _sidewaysPhone,
          (canvas) => renderer.render(
            canvas,
            _sidewaysPhone,
            world,
            camera,
            voices,
            0,
            keptClear: areas,
          ),
        );
        final line = _writtenPartOf(pixels);
        final reason = 'hunter at $ahead, $right: $line';
        expect(line.left, greaterThanOrEqualTo(8), reason: reason);
        expect(line.right, lessThanOrEqualTo(659), reason: reason);
        expect(line.width, greaterThan(200), reason: reason);
        for (final area in areas) {
          expect(line.overlaps(area), isFalse, reason: '$reason, $area');
        }
      }
    });
  }
}

/// An open field with the keys beside the player.
LevelDefinition _answeredWith(Message reply) => levelOf(
  [openField.first, '#Pk........#', ...openField.skip(2)],
  errands: [
    Errand(
      item: PickupType.keys,
      objective: 'Find the keys',
      reply: reply,
    ),
  ],
);

bool _isNearly(Rect one, Rect other) =>
    (one.topLeft - other.topLeft).distance < 0.5 &&
    (one.bottomRight - other.bottomRight).distance < 0.5;

Rect _writtenPartOf(RenderedPixels pixels) {
  Rect? written;
  for (var y = 0; y < _sidewaysPhone.height; y++) {
    for (var x = 0; x < _sidewaysPhone.width; x++) {
      if (pixels.alphaAt(x, y) < 128) continue;
      final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
      written = written?.expandToInclude(pixel) ?? pixel;
    }
  }
  return written ?? fail('nothing is written');
}
