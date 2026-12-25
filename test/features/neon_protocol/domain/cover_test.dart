import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

void main() {
  final yard = LevelGrid.parse([
    '#########',
    '#P......#',
    '#.......#',
    '#.......#',
    '#########',
  ]);

  Player playerAt(double x, double y, {required bool crouching}) {
    final player = Player(position: Vector2(x, y));
    if (crouching) player.pace = Pace.creep;
    return player;
  }

  group('a bin in the middle of the yard', () {
    final cover = Cover(yard, const [(kind: PropKind.bin, x: 4.5, y: 2.5)]);

    test('hides a player who crouches behind it from the far side', () {
      final player = playerAt(3.9, 2.5, crouching: true);
      expect(cover.propBeside(player), Vector2(4.5, 2.5));
      expect(cover.isUsedBy(player), isTrue);
      expect(cover.hides(player, Vector2(7.5, 2.5)), isTrue);
      expect(cover.hides(player, Vector2(7.5, 3.2)), isTrue);
    });

    test('hides nobody from his own side of it, or from right beside it', () {
      final player = playerAt(3.9, 2.5, crouching: true);
      expect(cover.hides(player, Vector2(1.5, 2.5)), isFalse);
      expect(cover.hides(player, Vector2(3.9, 1.2)), isFalse);
      expect(cover.hides(player, Vector2(4.9, 2.5)), isFalse);
    });

    test('hides nobody who stands up or is too far from it', () {
      final standing = playerAt(3.9, 2.5, crouching: false);
      expect(cover.hides(standing, Vector2(7.5, 2.5)), isFalse);
      expect(cover.isUsedBy(standing), isFalse);
      final far = playerAt(2.5, 2.5, crouching: true);
      expect(cover.hides(far, Vector2(7.5, 2.5)), isFalse);
      expect(cover.isUsedBy(far), isFalse);
    });
  });

  test('a backpack is too small to crouch behind', () {
    final cover = Cover(yard, const [
      (kind: PropKind.backpack, x: 4.5, y: 2.5),
    ]);
    final player = playerAt(3.9, 2.5, crouching: true);
    expect(cover.hides(player, Vector2(7.5, 2.5)), isFalse);
  });

  group('a row of desks', () {
    final room = LevelGrid.parse([
      '#########',
      '#P......#',
      '#...t...#',
      '#...t...#',
      '#########',
    ]);
    final cover = Cover(room, const []);
    final beyond = Vector2(7.5, 2.5);

    Player at(double x, Pace pace) =>
        Player(position: Vector2(x, 2.5))..pace = pace;

    test('hides whoever keeps low behind it, and nobody who stands', () {
      expect(cover.hides(at(3.7, Pace.creep), beyond), isTrue);
      expect(cover.hides(at(3.7, Pace.crawl), beyond), isTrue);
      expect(cover.hides(at(3.7, Pace.walk), beyond), isFalse);
      expect(cover.isUsedBy(at(3.7, Pace.creep)), isTrue);
      expect(cover.isUsedBy(at(3.7, Pace.walk)), isFalse);
    });

    test('hides nobody from his own side of it', () {
      expect(cover.hides(at(3.7, Pace.creep), Vector2(1.5, 2.5)), isFalse);
    });

    test('hides one who lies flat from further back than one who crouches', () {
      expect(cover.hides(at(1.3, Pace.creep), beyond), isFalse);
      expect(cover.hides(at(1.3, Pace.crawl), beyond), isTrue);
    });

    test('is looked over by a hunter right up against it', () {
      expect(cover.hides(at(2.5, Pace.creep), Vector2(5.2, 2.5)), isFalse);
    });
  });

  test('a player with his back to a wall is harder to make out', () {
    final cover = Cover(yard, const []);
    final player = playerAt(1.25, 2.5, crouching: false);
    expect(cover.visibilityShare(player), 1);
    expect(cover.isUsedBy(player), isFalse);
    player.leaningFrom = Vector2(1, 0);
    expect(cover.visibilityShare(player), lessThan(1));
    expect(cover.isUsedBy(player), isTrue);
  });

  group('in a level', () {
    const corridor = LevelDefinition(
      name: 'Corridor',
      briefing: '',
      debriefing: '',
      exit: 'door',
      errands: [findKeys],
      theme: LevelTheme.playground,
      rows: [
        '############',
        '#..........#',
        '#P........4#',
        '#..........#',
        '############',
      ],
      dressing: LevelDressing(
        rows: [
          '............',
          '............',
          '..i.........',
          '............',
          '............',
        ],
      ),
    );

    bool isSeen({required bool creeping}) {
      final world = GameWorld(corridor)
        ..hunters.single.facing = math.pi
        ..player.position = Vector2(1.9, 2.5);
      final intent = PlayerIntent()..creep = creeping;
      for (var i = 0; i < 30; i++) {
        world.step(_step, intent);
      }
      return world.hunters.single.seesPlayer;
    }

    test('a hunter sees over the bin until the player gets down', () {
      expect(isSeen(creeping: false), isTrue);
      expect(isSeen(creeping: true), isFalse);
    });
  });
}
