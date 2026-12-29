import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hud_areas.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/game_hud.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/game_font.dart';

/// There is no room on it for a prompt between the longest plates.
const Size _smallestSideways = Size(667, 375);

const Forecast _bad = (
  words: 'Too near: Mr Stroud would come past you',
  isWarning: true,
);
const Forecast _good = (
  words: 'Mr Stroud and Stub will go and look',
  isWarning: false,
);
const Triumph _triumph = (
  feat: Feat.slippedPast,
  over: HunterProfile.grimsby,
  inARow: 3,
);

HudState _hudWith({
  Forecast? aim,
  Triumph? triumph,
  Interaction? interaction,
  Lesson? lesson,
  String objective = 'Get your phone',
}) => HudState(
  objective: objective,
  location: 'Assembly hall',
  time: '0:08',
  detentions: 0,
  noise: Noise.still,
  isHiding: false,
  balls: 1,
  interaction: interaction,
  lesson: lesson,
  aim: aim,
  triumph: triumph,
  distraction: (of: HunterProfile.stroud, opening: Opening.inTheWay),
  message: rotaRemark(stroudsRound: 1, grimsbysRound: 1),
);

void main() {
  setUpAll(loadGameFont);

  Future<void> show(
    WidgetTester tester,
    HudState hud, {
    required Size size,
    required bool isTouched,
  }) async {
    setViewSize(tester, size);
    await tester.pumpWidget(
      MaterialApp(
        home: GameHud(
          key: UniqueKey(),
          hud: ValueNotifier(hud),
          isTouched: ValueNotifier(isTouched),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  }

  List<Rect> plates(WidgetTester tester) => [
    for (final element in find.byType(HudArea).evaluate())
      if (tester.getRect(find.byWidget(element.widget)) case final rect
          when !rect.isEmpty)
        rect,
  ];

  for (final (size, isTouched) in const [
    (Size(910, 512), false),
    (Size(1080, 608), false),
    (Size(1600, 900), false),
    (Size(390, 700), false),
    (Size(844, 390), true),
    (_smallestSideways, true),
    (Size(390, 844), true),
    (Size(327, 660), true),
  ]) {
    for (final (name, hud) in [
      ('a warning', _hudWith(aim: _bad)),
      ('a promise', _hudWith(aim: _good)),
      ('a triumph', _hudWith(triumph: _triumph)),
      if (size != _smallestSideways)
        ('a lesson', _hudWith(lesson: Lesson.throwBall)),
      if (size != _smallestSideways)
        ('a door', _hudWith(aim: _bad, interaction: Interaction.openDoor)),
      (
        'two ways out',
        _hudWith(objective: 'Find the gate key, or the side gate'),
      ),
    ]) {
      testWidgets('no plate covers another at $size, with $name'
          '${isTouched ? ' and touch' : ''}', (tester) async {
        await show(tester, hud, size: size, isTouched: isTouched);
        final all = plates(tester);
        final screen = Offset.zero & size;
        for (final (index, plate) in all.indexed) {
          expect(screen.expandToInclude(plate), screen, reason: '$plate');
          for (final other in all.skip(index + 1)) {
            expect(plate.overlaps(other), isFalse, reason: '$plate, $other');
          }
        }
      });
    }
  }

  testWidgets('a warning comes with the key that puts the ball away', (
    tester,
  ) async {
    Future<void> aim(Forecast forecast, {bool isTouched = false}) => show(
      tester,
      _hudWith(aim: forecast),
      size: const Size(910, 512),
      isTouched: isTouched,
    );

    await aim(_bad);
    expect(find.text(_bad.words), findsOneWidget);
    expect(find.text('Z'), findsOneWidget);
    expect(find.text('Put it away'), findsOneWidget);
    await aim(_good);
    expect(find.text(_good.words), findsOneWidget);
    expect(find.text('Z'), findsNothing);
    await aim(_bad, isTouched: true);
    expect(find.text('Z'), findsNothing, reason: 'there is a button for it');
  });

  testWidgets('a feat and what became of a ball are told in words', (
    tester,
  ) async {
    await show(
      tester,
      _hudWith(triumph: _triumph),
      size: const Size(910, 512),
      isTouched: false,
    );
    expect(find.text('Slipped past Dr Grimsby  ×3 unseen'), findsOneWidget);
    expect(find.text('Mr Stroud’s in the way'), findsOneWidget);
  });
}
