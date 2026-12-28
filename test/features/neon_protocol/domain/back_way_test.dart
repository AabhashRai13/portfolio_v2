import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/school.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';

import '../helpers/test_levels.dart';

void main() {
  const cutters = 'These would open the side gate.';
  const takePhone = Errand(
    item: PickupType.phone,
    objective: 'Take a phone',
    reply: Message('Rice', 'Got it.'),
  );

  /// The side gate and the cutters lie west of the player, the phone, the
  /// keys and the front way out east of him.
  GameWorld withASideGate() => GameWorld(
    levelOf(
      const ['#########', 'Yc.P.pkX#', '#########'],
      errands: const [takePhone, findKeys],
      backWay: const BackWay(
        exit: 'side gate',
        opener: PickupType.boltCutters,
        insteadOf: PickupType.keys,
        reply: Message('Rice', cutters),
      ),
    ),
  );

  test('the side gate stays shut to a player without what opens it', () {
    final world = withASideGate();
    walkTo(world, x: 5.5);
    expect(world.isBackWayOpen, isFalse);
    expect(world.isOpen(TileType.sideGate), isFalse);
  });

  test('what opens it is remarked on, and is not enough without the rest of '
      'what he came for', () {
    final world = withASideGate();
    walkTo(world, x: 1.5);
    expect(world.hasTheOpener, isTrue);
    expect(world.message?.words, cutters);
    walkTo(world, x: 0.5);
    expect(world.status, WorldStatus.running);
  });

  test('with it and the phone he leaves by the side gate, the key not '
      'wanted, and has credit for it', () {
    final world = withASideGate();
    walkTo(world, x: 1.5);
    walkTo(world, x: 5.5);
    expect(world.isExitOpen, isFalse);
    expect(world.isBackWayOpen, isTrue);
    expect(world.objective, contains('side gate'));
    expect(world.objectiveTitle, contains('side gate'));
    walkTo(world, x: 0.5);
    expect(world.status, WorldStatus.escaped);
    expect(world.hasLeftByTheBackWay, isTrue);
    expect(world.report.extraCredit, contains(ExtraCredit.ownWayOut));
  });

  test('the front way out earns no such credit', () {
    final world = withASideGate();
    walkTo(world, x: 7.5);
    expect(world.status, WorldStatus.escaped);
    expect(world.report.extraCredit, isNot(contains(ExtraCredit.ownWayOut)));
  });

  group('a player who tries again', () {
    bool cuttersAreTaken(GameWorld world) => world.pickups
        .singleWhere((pickup) => pickup.type == PickupType.boltCutters)
        .collected;

    test('still has the cutters that he held when he took the phone', () {
      final world = withASideGate();
      walkTo(world, x: 1.5);
      walkTo(world, x: 5.5);
      final again = GameWorld.retrying(world);
      expect(again.hasTheOpener, isTrue);
      expect(cuttersAreTaken(again), isTrue);
      expect(again.isBackWayOpen, isTrue);
      expect(again.objective, contains('side gate'));
    });

    test('finds them where they lay, if he took them after the phone', () {
      final world = withASideGate();
      walkTo(world, x: 5.5);
      walkTo(world, x: 1.5);
      final again = GameWorld.retrying(world);
      expect(again.hasTheOpener, isFalse);
      expect(cuttersAreTaken(again), isFalse);
      expect(again.isBackWayOpen, isFalse);
    });
  });

  group('in the school', () {
    final world = GameWorld(school);

    test('the bolt cutters lie in the Head’s office', () {
      final cutters = world.pickups.singleWhere(
        (pickup) => pickup.type == school.backWay!.opener,
      );
      expect(
        school
            .areaAt(cutters.position.x.floor(), cutters.position.y.floor())
            ?.name,
        'Head’s office',
      );
    });

    test('the side gate is in the playground fence, by the shed', () {
      final gates = [
        for (var y = 0; y < world.grid.height; y++)
          for (var x = 0; x < world.grid.width; x++)
            if (world.grid.tileAt(x, y) == TileType.sideGate) (x, y),
      ];
      final (x, y) = gates.single;
      expect(x, world.grid.width - 1);
      final shed = school.areas.singleWhere(
        (area) => area.name == 'Caretaker’s shed',
      );
      expect((y - shed.bottom).abs(), lessThanOrEqualTo(3));
    });
  });
}
