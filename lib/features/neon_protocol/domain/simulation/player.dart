import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

class Player {
  Player({required this.position, this.angle = 0});

  static const double walkSpeed = 3;
  static const double sprintSpeed = 4.8;

  Vector2 position;
  double angle;
  double bobPhase = 0;
  double speed = 0;

  void move(PlayerIntent intent, LevelGrid grid, double dt) {
    angle += intent.turn;
    final end = moveCircle(grid, position, _velocity(intent) * dt);
    final walked = end.distanceTo(position);
    position = end;
    bobPhase += walked;
    speed = dt > 0 ? walked / dt : 0;
  }

  Vector2 _velocity(PlayerIntent intent) {
    final forward = Vector2(math.cos(angle), math.sin(angle));
    final right = Vector2(-forward.y, forward.x);
    final heading = forward * intent.forward + right * intent.strafe;
    if (heading.length > 1) heading.normalize();
    final isSprinting = intent.sprint && intent.forward > 0;
    return heading * (isSprinting ? sprintSpeed : walkSpeed);
  }
}
