import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

enum Pace {
  creep(speed: 1.3, loudness: 0, visibility: 0.55),
  walk(speed: 2.5, loudness: 2.5, visibility: 1),
  run(speed: 4.4, loudness: 7, visibility: 1.5);

  const Pace({
    required this.speed,
    required this.loudness,
    required this.visibility,
  });

  /// In cells per second.
  final double speed;

  /// How many cells away footsteps are heard.
  final double loudness;

  /// How much faster or slower than normal the hunters recognise the player.
  final double visibility;
}

class Player {
  Player({required this.position, this.angle = 0}) : heading = angle;

  static const double radius = 0.2;
  static const double maxPitch = 0.6;
  static const int mostBalls = 3;
  static const double fullHealth = 100;

  /// Cells walked per step.
  static const double stride = 0.6;
  static const double _widestLookFromHiding = 0.6;
  static const double _bodyTurnPerSecond = 14;

  Vector2 position;

  /// The way he looks.
  double angle;

  /// The way his body is turned, which follows the way he walks.
  double heading;

  /// Radians above level.
  double pitch = 0;
  double bobPhase = 0;
  int balls = 0;

  /// Long enough ago at first that no throw shows.
  double secondsSinceThrow = double.infinity;

  /// What the rivals' blows take away, down to nothing.
  double health = fullHealth;
  double secondsSinceHurt = double.infinity;
  Pace pace = Pace.walk;
  bool _isMoving = false;
  _HidingPlace? _hidingPlace;

  bool get isHiding => _hidingPlace != null;

  /// Creeping is done bent double, whether he moves or holds still.
  bool get isCrouching => pace == Pace.creep && !isHiding;

  /// Where the player stood before hiding.
  Vector2? get hidingEntrance => _hidingPlace?.entrance;

  bool get isMoving => _isMoving;

  bool get isRunning => _isMoving && pace == Pace.run;

  /// How many cells away the player can be heard right now.
  double get loudness => _isMoving ? pace.loudness : 0;

  void move(PlayerIntent intent, LevelGrid grid, double dt) {
    secondsSinceThrow += dt;
    secondsSinceHurt += dt;
    pitch = (pitch + intent.lift).clamp(-maxPitch, maxPitch);
    _turn(intent.turn);
    if (isHiding) {
      _isMoving = false;
      return;
    }
    pace = _paceOf(intent);
    final end = moveCircle(
      grid,
      position,
      _heading(intent) * (pace.speed * dt),
      radius: Player.radius,
    );
    final step = end - position;
    position = end;
    bobPhase += step.length;
    _isMoving = step.length > 0;
    if (_isMoving) turnBodyTowards(math.atan2(step.y, step.x), dt);
  }

  /// Steps into the wall cell at ([x], [y]) and looks [outwards] from it.
  void hideIn(int x, int y, {required Vector2 outwards}) {
    _hidingPlace = (
      entrance: position,
      outlook: math.atan2(outwards.y, outwards.x),
    );
    position = Vector2(x + 0.5, y + 0.5) + outwards * 0.4;
    angle = _hidingPlace!.outlook;
    pitch = 0;
  }

  void leaveHiding() {
    final place = _hidingPlace;
    if (place == null) return;
    position = place.entrance;
    _hidingPlace = null;
  }

  void hurt(double damage) {
    health = math.max(0, health - damage);
    secondsSinceHurt = 0;
  }

  void recover() => health = fullHealth;

  /// A throw goes the way he looks, so his body has to turn there.
  void throwBall() {
    balls -= 1;
    heading = angle;
    secondsSinceThrow = 0;
  }

  /// Radians clockwise from the view, from -π to π.
  double bearingOf(Vector2 direction) =>
      math.atan2(direction.dot(_right), direction.dot(_forward));

  Vector2 get _forward => Vector2(math.cos(angle), math.sin(angle));

  Vector2 get _right => Vector2(-math.sin(angle), math.cos(angle));

  void _turn(double radians) {
    angle += radians;
    final place = _hidingPlace;
    if (place == null) return;
    angle = angle.clamp(
      place.outlook - _widestLookFromHiding,
      place.outlook + _widestLookFromHiding,
    );
  }

  void turnBodyTowards(double direction, double dt) {
    final turn = (direction - heading + math.pi) % (2 * math.pi) - math.pi;
    final atMost = _bodyTurnPerSecond * dt;
    heading += turn.clamp(-atMost, atMost);
  }

  static Pace _paceOf(PlayerIntent intent) {
    if (intent.creep) return Pace.creep;
    return intent.run && intent.forward > 0 ? Pace.run : Pace.walk;
  }

  Vector2 _heading(PlayerIntent intent) {
    final heading = _forward * intent.forward + _right * intent.strafe;
    if (heading.length > 1) heading.normalize();
    return heading;
  }
}

typedef _HidingPlace = ({Vector2 entrance, double outlook});
