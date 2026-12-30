import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  final yard = LevelGrid.parse(
    ['#' * 14, for (var y = 0; y < 10; y++) '#${'.' * 12}#', '#' * 14]
      ..[5] = '#.....P......#',
  );

  ShoulderEye settledBehind(Player player, [LevelGrid? grid]) =>
      ShoulderEye()..settle(player, grid ?? yard);

  group('in the open, the eye', () {
    test('sits behind the player, above him and off his right shoulder', () {
      final player = Player(position: Vector2(6.5, 5.5));
      final eye = settledBehind(player);
      expect(eye.x, closeTo(6.5 - ShoulderEye.furthestBack, 1e-5));
      expect(eye.y, greaterThan(player.position.y));
      expect(eye.height, greaterThan(0.5));
      expect(eye.pitch, lessThan(0));
    });

    test('looks up and down with him', () {
      final level = settledBehind(Player(position: Vector2(6.5, 5.5)));
      final up = settledBehind(
        Player(position: Vector2(6.5, 5.5))..pitch = 0.3,
      );
      expect(up.pitch, closeTo(level.pitch + 0.3, 1e-9));
    });
  });

  group('goes down with him:', () {
    double heightAt(Pace pace) => settledBehind(
      Player(position: Vector2(6.5, 5.5))..pace = pace,
    ).height;

    test('lower for a crouch and lowest for a crawl', () {
      expect(heightAt(Pace.creep), lessThan(heightAt(Pace.walk)));
      expect(heightAt(Pace.crawl), lessThan(heightAt(Pace.creep)));
    });

    test('a crouch still shows what is beyond the desk he is behind', () {
      expect(heightAt(Pace.creep), greaterThan(TileType.lowHeight));
      expect(heightAt(Pace.crawl), lessThan(TileType.lowHeight));
    });

    test('into his own eyes round a corner', () {
      final player = Player(position: Vector2(6.5, 5.5))
        ..headOut = 1
        ..headReach = Vector2(0, 0.4);
      final eye = settledBehind(player);
      expect(eye.x, closeTo(6.5, 1e-6));
      expect(eye.y, closeTo(5.9, 1e-6));
    });
  });

  group('where walls are in its way, the eye', () {
    test('comes in from a wall at his back, but not into his head', () {
      final open = settledBehind(Player(position: Vector2(6.5, 5.5)));
      final eye = settledBehind(Player(position: Vector2(1.4, 5.5)));
      expect(eye.back, ShoulderEye.nearestBack);
      expect(eye.height, greaterThan(open.height));
    });

    test('cuts away the wall that it is then behind, and no more', () {
      final eye = settledBehind(Player(position: Vector2(1.4, 5.5)));
      expect(eye.x + eye.cut, inExclusiveRange(1, 1.1));
      final open = settledBehind(Player(position: Vector2(6.5, 5.5)));
      expect(open.cut, 0);
    });

    const doorway = [
      '#########',
      '#.......#',
      '#.......#',
      '####.####',
      '#.......#',
      '#...P...#',
      '#.......#',
      '#########',
    ];

    test('goes no further back than a doorway that he has come through', () {
      final rooms = LevelGrid.parse(doorway);
      final player = Player(
        position: Vector2(4.3, 5.2),
        angle: math.pi / 2,
      );
      final eye = settledBehind(player, rooms);
      expect(eye.y, greaterThan(3));
      expect(eye.x, inInclusiveRange(4.3, 4.7));
      expect(eye.y, lessThan(player.position.y));
    });

    test('looks through a doorway that he stands in from the room behind', () {
      final rooms = LevelGrid.parse(doorway);
      final player = Player(
        position: Vector2(4.5, 3.5),
        angle: math.pi / 2,
      );
      expect(settledBehind(player, rooms).y, lessThan(2));
    });

    test('keeps off both walls of a passage one cell wide', () {
      final passage = LevelGrid.parse(['#########', '#......P#', '#########']);
      final player = Player(position: Vector2(7.5, 1.3));
      final eye = settledBehind(player, passage);
      expect(eye.x, lessThan(6));
      expect(eye.y, inInclusiveRange(1.35, 1.65));
    });

    test(
      'never looks into the inside of a wall, wherever he stands and looks',
      () {
        final rooms = LevelGrid.parse(doorway);
        final eye = ShoulderEye();
        for (var y = 1.3; y < 7; y += 0.35) {
          for (var x = 1.3; x < 8; x += 0.35) {
            if (rooms.blocks(x.floor(), y.floor())) continue;
            for (var turn = 0; turn < 16; turn++) {
              final player = Player(
                position: Vector2(x, y),
                angle: turn * math.pi / 8,
              );
              eye.follow(player, rooms, 1 / 60);
              final fromX = eye.x + math.cos(player.angle) * eye.cut;
              final fromY = eye.y + math.sin(player.angle) * eye.cut;
              expect(
                rooms.tileAt(fromX.floor(), fromY.floor()).isWall,
                isFalse,
                reason: 'from $x, $y at turn $turn',
              );
            }
          }
        }
      },
    );

    test('goes back out slowly once there is room again', () {
      final player = Player(position: Vector2(1.4, 5.5));
      final eye = settledBehind(player);
      player.position = Vector2(6.5, 5.5);
      eye.follow(player, yard, 1 / 60);
      expect(eye.back, lessThan(ShoulderEye.nearestBack + 0.1));
      for (var i = 0; i < 120; i++) {
        eye.follow(player, yard, 1 / 60);
      }
      expect(eye.back, closeTo(ShoulderEye.furthestBack, 1e-6));
    });
  });

  group('furniture between the two of them', () {
    final hall = LevelGrid.parse(['########', '#..t.P.#', '########']);

    test('fades while it is in front of him, and not at once', () {
      final player = Player(position: Vector2(2.5, 1.5));
      final eye = settledBehind(player, hall);
      expect(eye.veil, 0);
      player.position = Vector2(4.4, 1.5);
      eye.follow(player, hall, 1 / 60);
      expect(eye.veil, inExclusiveRange(0, 0.5));
      for (var i = 0; i < 60; i++) {
        eye.follow(player, hall, 1 / 60);
      }
      expect(eye.veil, 1);
    });
  });

  group('the middle of the view rests on', () {
    final player = Player(position: Vector2(6.5, 5.5));

    Hunter hunterAt(double x, double y) => Hunter(
      profile: HunterProfile.moose,
      position: Vector2(x, y),
      grid: yard,
    );

    test('the floor well clear of the player when he looks level', () {
      final target = settledBehind(player).targetOf(player, yard, const []);
      expect(target.position.x - player.position.x, inExclusiveRange(5, 7));
      expect(target.position.y, greaterThan(5.5));
      expect(target.height, lessThan(0.1));
    });

    test('nearer floor the further down he looks, and further floor the '
        'further up', () {
      double reachAt(double pitch) {
        final looking = Player(position: Vector2(1.5, 5.5))..pitch = pitch;
        return settledBehind(
              looking,
            ).targetOf(looking, yard, const []).position.x -
            1.5;
      }

      expect(reachAt(-Player.maxPitch), inExclusiveRange(1, 2));
      expect(reachAt(-0.3), inExclusiveRange(2, 4));
      expect(reachAt(0.2), inExclusiveRange(8, 11));
    });

    test('the wall ahead when he looks up at it', () {
      final looking = Player(position: Vector2(6.5, 5.5))..pitch = 0.3;
      final target = settledBehind(looking).targetOf(looking, yard, const []);
      expect(target.position.x, closeTo(13, 1e-6));
      expect(target.height, greaterThan(0.5));
    });

    test('a hunter who stands in it, or just beside it', () {
      final eye = settledBehind(player);
      for (final hunter in [hunterAt(11.5, 5.9), hunterAt(11.5, 5.6)]) {
        final target = eye.targetOf(player, yard, [hunter]);
        expect(target.position, hunter.position);
        expect(target.height, inExclusiveRange(0.2, Hunter.height));
      }
    });

    test('the nearer of two hunters in it', () {
      final near = hunterAt(9.5, 5.9);
      final target = settledBehind(
        player,
      ).targetOf(player, yard, [hunterAt(11.5, 5.9), near]);
      expect(target.position, near.position);
    });

    test('no hunter who is off to one side or behind a wall', () {
      final eye = settledBehind(player);
      final floor = eye.targetOf(player, yard, const []);
      expect(
        eye.targetOf(player, yard, [hunterAt(11.5, 3.5)]).position,
        floor.position,
      );
      final walled = LevelGrid.parse(
        ['#' * 14, for (var y = 0; y < 10; y++) '#${'.' * 12}#', '#' * 14]
          ..[5] = '#.....P..#...#'
          ..[6] = '#........#...#',
      );
      final hidden = settledBehind(player, walled).targetOf(
        player,
        walled,
        [hunterAt(11.5, 5.9)],
      );
      expect(hidden.position.x, lessThan(9.1));
    });
  });
}
