import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/hunter_voices.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hunter_lines.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  const moose = HunterProfile.moose;
  late HunterVoices voices;

  setUp(() => voices = HunterVoices(random: math.Random(1)));

  GameEvent eventOf(GameEventType type, [HunterProfile? hunter = moose]) =>
      GameEvent(type, Vector2.zero(), hunter: hunter);

  test('a hunter says a line for two and a half seconds', () {
    voices.hear(eventOf(GameEventType.heardSomething), at: 10);
    expect(
      voices.lineOf(moose, at: 10),
      isIn(HunterLines.of(moose, HunterMoment.heardSomething)),
    );
    expect(voices.lineOf(moose, at: 12.4), isNotNull);
    expect(voices.lineOf(moose, at: 12.6), isNull);
    expect(voices.lineOf(HunterProfile.slink, at: 10), isNull);
  });

  test('one who goes to look at a ball says so, and one who hears feet '
      'does not', () {
    voices.hear(
      GameEvent(
        GameEventType.heardSomething,
        Vector2.zero(),
        hunter: moose,
        cause: Giveaway.heardABall,
      ),
      at: 0,
    );
    expect(
      voices.lineOf(moose, at: 1),
      isIn(HunterLines.of(moose, HunterMoment.fellForIt)),
    );
    voices.hear(
      GameEvent(
        GameEventType.heardSomething,
        Vector2.zero(),
        hunter: moose,
        cause: Giveaway.heardHisSteps,
      ),
      at: 5,
    );
    expect(
      voices.lineOf(moose, at: 6),
      isIn(HunterLines.of(moose, HunterMoment.heardSomething)),
    );
  });

  test('nobody speaks at a moment that never comes to him', () {
    voices.hear(eventOf(GameEventType.toldOff), at: 0);
    expect(voices.lineOf(moose, at: 1), isNull);
    voices.hear(eventOf(GameEventType.toldOff, HunterProfile.stroud), at: 0);
    expect(voices.lineOf(HunterProfile.stroud, at: 1), isNotNull);
  });

  test('a newer line replaces the one he was saying', () {
    voices
      ..hear(eventOf(GameEventType.heardSomething), at: 0)
      ..hear(eventOf(GameEventType.chaseBegan), at: 1);
    expect(
      voices.lineOf(moose, at: 3),
      isIn(HunterLines.of(moose, HunterMoment.chaseBegan)),
    );
  });

  test('he never says the same line twice running', () {
    String? last;
    for (var time = 0.0; time < 60; time += 3) {
      voices.hear(eventOf(GameEventType.heardSomething), at: time);
      final line = voices.lineOf(moose, at: time);
      expect(line, isNotNull);
      expect(line, isNot(last));
      last = line;
    }
  });

  test('an event about nobody says nothing', () {
    voices.hear(eventOf(GameEventType.noticed, null), at: 0);
    for (final hunter in HunterProfile.values) {
      expect(voices.lineOf(hunter, at: 0), isNull);
    }
  });

  test('clearing silences everybody', () {
    for (final hunter in HunterProfile.values) {
      voices.hear(eventOf(GameEventType.gaveUp, hunter), at: 0);
    }
    voices.clear();
    for (final hunter in HunterProfile.values) {
      expect(voices.lineOf(hunter, at: 0), isNull);
    }
  });
}
