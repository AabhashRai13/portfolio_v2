import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

void main() {
  /// Moose stands four cells along with his back to the player, beside a
  /// desk.
  GameWorld besideMoose() => GameWorld(
    levelOf(const ['########', '#P...3.#', '#t.....#', '########']),
    random: math.Random(7),
  )..hunters.single.facing = 0;

  void play(
    GameWorld world,
    Lessons lessons, {
    required double seconds,
    PlayerIntent? intent,
  }) {
    for (var time = 0.0; time < seconds; time += _step) {
      world.step(_step, intent ?? PlayerIntent());
      lessons.watch(world, _step);
    }
  }

  test('nothing is taught while nobody is about', () {
    final world = besideMoose()..hunters.clear();
    expect(Lessons().suggestionFor(world), isNull);
  });

  test('keeping low is taught with somebody about, until the player has '
      'done it for a moment', () {
    final world = besideMoose();
    final lessons = Lessons();
    expect(lessons.suggestionFor(world), Lesson.keepLow);
    play(world, lessons, seconds: 1.2, intent: PlayerIntent()..creep = true);
    play(world, lessons, seconds: 0.5);
    expect(lessons.suggestionFor(world), isNot(Lesson.keepLow));
  });

  test('crawling under is taught to a player who crouches by a desk', () {
    final world = besideMoose();
    final lessons = Lessons();
    play(world, lessons, seconds: 0.5, intent: PlayerIntent()..creep = true);
    expect(lessons.suggestionFor(world), Lesson.crawlUnder);
  });

  test('a throw is taught once he has a ball, and not again after one', () {
    final world = besideMoose();
    final lessons = Lessons();
    world.player.balls = 1;
    play(world, lessons, seconds: _step);
    expect(lessons.suggestionFor(world), Lesson.throwBall);
    world.player.angle = math.pi / 2;
    play(
      world,
      lessons,
      seconds: _step,
      intent: PlayerIntent()..throwBall = true,
    );
    world.player.balls = 1;
    expect(lessons.suggestionFor(world), isNot(Lesson.throwBall));
  });

  test('in a chase the marbles come first, then the duster, then running', () {
    final world = besideMoose();
    world.hunters.single
      ..suspicion = 1
      ..enter(HunterState.chasing);
    final lessons = Lessons();
    world.player
      ..marbles = 1
      ..dusters = 1;
    expect(lessons.suggestionFor(world), Lesson.spillMarbles);
    world.player.marbles = 0;
    expect(lessons.suggestionFor(world), Lesson.throwDuster);
    world.player.dusters = 0;
    expect(lessons.suggestionFor(world), Lesson.run);
  });

  test('nothing is taught to a player in a hiding place', () {
    final world = besideMoose();
    world.player.hideIn(
      1,
      0,
      outwards: world.player.position.clone()..setValues(0, 1),
    );
    expect(Lessons().suggestionFor(world), isNull);
  });
}
