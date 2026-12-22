import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';

const room = ['#####', '#P..#', '#...#', '#..cN', '#####'];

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

LevelDefinition levelOf(
  List<String> rows, {
  double difficulty = 1,
  int parSeconds = 60,
}) => LevelDefinition(
  name: 'Test level',
  briefing: '',
  theme: LevelTheme.facility,
  difficulty: difficulty,
  parSeconds: parSeconds,
  rows: rows,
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
