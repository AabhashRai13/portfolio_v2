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
  Player({required this.position, this.angle = 0});

  static const double radius = 0.25;
  static const double maxPitch = 0.6;
  static const int mostBalls = 3;

  /// Cells walked per step.
  static const double stride = 1.4;
  static const double _widestLookFromHiding = 0.6;

  Vector2 position;
  double angle;

  /// Radians above level.
  double pitch = 0;
  double bobPhase = 0;
  int balls = 0;
  Pace pace = Pace.walk;
  bool _isMoving = false;
  _HidingPlace? _hidingPlace;

  bool get isHiding => _hidingPlace != null;

  /// Where the player stood before hiding.
  Vector2? get hidingEntrance => _hidingPlace?.entrance;

  bool get isMoving => _isMoving;

  /// How many cells away the player can be heard right now.
  double get loudness => _isMoving ? pace.loudness : 0;

  void move(PlayerIntent intent, LevelGrid grid, double dt) {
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
    final walked = end.distanceTo(position);
    position = end;
    bobPhase += walked;
    _isMoving = walked > 0;
  }

  /// Steps into the wall cell at ([x], [y]) and looks out of it.
  void hideIn(int x, int y) {
    final centre = Vector2(x + 0.5, y + 0.5);
    final outwards = _alongOneAxis(position - centre);
    _hidingPlace = (
      entrance: position,
      outlook: math.atan2(outwards.y, outwards.x),
    );
    position = centre + outwards * 0.4;
    angle = _hidingPlace!.outlook;
    pitch = 0;
  }

  void leaveHiding() {
    final place = _hidingPlace;
    if (place == null) return;
    position = place.entrance;
    _hidingPlace = null;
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

  static Pace _paceOf(PlayerIntent intent) {
    if (intent.creep) return Pace.creep;
    return intent.run && intent.forward > 0 ? Pace.run : Pace.walk;
  }

  Vector2 _heading(PlayerIntent intent) {
    final heading = _forward * intent.forward + _right * intent.strafe;
    if (heading.length > 1) heading.normalize();
    return heading;
  }

  static Vector2 _alongOneAxis(Vector2 direction) =>
      direction.x.abs() > direction.y.abs()
      ? Vector2(direction.x.sign, 0)
      : Vector2(0, direction.y.sign);
}

typedef _HidingPlace = ({Vector2 entrance, double outlook});
