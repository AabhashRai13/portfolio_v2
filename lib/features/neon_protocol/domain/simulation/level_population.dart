import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// Everyone and everything a map's spawns put into the world. A hunter who
/// has not been given one of his rounds yet draws one.
class LevelPopulation {
  LevelPopulation(
    LevelGrid grid, {
    Map<HunterProfile, List<Round>> rounds = const {},
    Map<HunterProfile, int> roundsGiven = const {},
    Map<HunterProfile, Round> firstStops = const {},
    math.Random? random,
  }) {
    final chance = random ?? math.Random();
    for (final spawn in grid.spawns) {
      final position = spawn.centre;
      switch (spawn) {
        case PlayerSpawn():
          player = Player(
            position: position,
            angle: _mostOpenAngle(grid, position),
          );
        case HunterSpawn(:final profile):
          final choices = rounds[profile] ?? const [];
          final index = roundsGiven[profile] ?? _anyIndexOf(choices, chance);
          hunters.add(
            Hunter(
              profile: profile,
              position: position,
              grid: grid,
              round: index == null ? const [] : choices[index],
              roundIndex: index,
              firstStops: firstStops[profile] ?? const [],
            ),
          );
        case PickupSpawn(:final type):
          pickups.add(Pickup(type: type, position: position));
      }
    }
  }

  late final Player player;
  final List<Hunter> hunters = [];
  final List<Pickup> pickups = [];
}

int? _anyIndexOf(List<Round> rounds, math.Random random) =>
    rounds.isEmpty ? null : random.nextInt(rounds.length);

double _mostOpenAngle(LevelGrid grid, Vector2 from) {
  final hit = RayHit();
  var openAngle = 0.0;
  var openDistance = 0.0;
  for (var quarter = 0; quarter < 4; quarter++) {
    final angle = quarter * math.pi / 2;
    castRay(
      grid,
      from.x,
      from.y,
      math.cos(angle),
      math.sin(angle),
      hit,
      maxDistance: double.maxFinite,
    );
    if (hit.distance <= openDistance) continue;
    openAngle = angle;
    openDistance = hit.distance;
  }
  return openAngle;
}
