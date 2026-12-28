import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';

const room = ['#####', '#P..#', '#...#', '#..kG', '#####'];

const openField = [
  '############',
  '#P.........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '#..........#',
  '############',
];

const findKeys = Errand(
  item: PickupType.keys,
  objective: 'Find the keys',
  reply: Message('Mrs Kaur', 'You have them.'),
);

LevelDefinition levelOf(
  List<String> rows, {
  LevelTheme theme = LevelTheme.playground,
  List<Errand> errands = const [findKeys],
  String briefing = '',
  String debriefing = '',
  Map<HunterProfile, List<Round>> rounds = const {},
  Cell? detention,
  List<LevelArea> areas = const [],
  LevelDressing dressing = LevelDressing.none,
  Map<HunterProfile, Round> firstStops = const {},
  Message? opening,
  BackWay? backWay,
}) => LevelDefinition(
  name: 'Test level',
  briefing: briefing,
  debriefing: debriefing,
  exit: 'back door',
  errands: errands,
  theme: theme,
  rows: rows,
  rounds: rounds,
  detention: detention,
  areas: areas,
  dressing: dressing,
  firstStops: firstStops,
  opening: opening,
  backWay: backWay,
);

/// Walks along the player's row, stopping early only if the level ends.
void walkTo(GameWorld world, {required double x}) {
  const step = 1 / 60;
  const tolerance = 0.05;
  final intent = PlayerIntent()..forward = 1;
  for (var i = 0; i < 1200; i++) {
    final offset = x - world.player.position.x;
    if (world.status != WorldStatus.running || offset.abs() < tolerance) return;
    world.player.angle = offset > 0 ? 0 : math.pi;
    world.step(step, intent);
  }
  fail('The player never reached x = $x');
}
