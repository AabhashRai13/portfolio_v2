import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

enum Pace {
  crawl(speed: 0.8, loudness: 0, visibility: 0.35),
  sidle(speed: 1.3, loudness: 0, visibility: 1),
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

  /// Bags of them.
  static const int mostMarbles = 2;
  static const int mostDusters = 2;
  static const double fullHealth = 100;

  /// Cells walked per step.
  static const double stride = 0.6;

  /// Cells between the steps that are heard: one foot's, since both make a
  /// patter at a run.
  static const double heardStride = stride * 2;
  static const double _widestLookFromHiding = 0.6;
  static const double _bodyTurnPerSecond = 14;
  static const double _secondsToGetDown = 0.2;
  static const double secondsOfBreath = 5;
  static const double secondsBetweenShoves = 3;
  static const double _secondsToGetItBack = 4;

  /// How much of it he needs back once he has run out.
  static const double _enoughToHoldAgain = 0.5;

  Vector2 position;

  /// The way he looks.
  double angle;

  /// The way his body is turned, which follows the way he walks.
  double heading;

  /// Radians above level.
  double pitch = 0;
  double bobPhase = 0;
  int balls = 0;
  int marbles = 0;
  int dusters = 0;

  /// Long enough ago at first that no throw shows.
  double secondsSinceThrow = double.infinity;
  double secondsSinceShove = double.infinity;

  /// What the rivals' blows take away, down to nothing.
  double health = fullHealth;
  double secondsSinceHurt = double.infinity;
  Pace pace = Pace.walk;

  /// How far down he has got, from 0 on his feet through 1 in a crouch to 2
  /// flat on the floor.
  double lowness = 0;

  /// The way out from the wall that he has his back to, if he has.
  Vector2? leaningFrom;

  /// How far he has put his head round a corner, from 0 to 1, and where that
  /// takes it from the rest of him.
  double headOut = 0;
  Vector2 headReach = Vector2.zero();

  /// From 1 down to nothing. Only somebody in a hiding place needs to hold it.
  double breath = 1;
  bool isHoldingBreath = false;
  bool _isWinded = false;
  bool _isMoving = false;
  bool _isTuckedUnder = false;
  _HidingPlace? _hidingPlace;

  bool get isHiding => _hidingPlace != null;

  /// Creeping is done bent double, whether he moves or holds still.
  bool get isCrouching => pace == Pace.creep && !isHiding;

  bool get isCrawling => pace == Pace.crawl && !isHiding;

  /// Whether he keeps low enough for the furniture to hide him.
  bool get isLow => isCrouching || isCrawling;

  /// Under a desk or in a hatch, where there is no room to get up.
  bool get isTuckedUnder => _isTuckedUnder && !isHiding;

  bool get isLeaning => leaningFrom != null;

  /// On his feet or bent double, with his breath back from the last one.
  bool get canShove =>
      secondsSinceShove >= secondsBetweenShoves &&
      !isHiding &&
      !isTuckedUnder &&
      !isCrawling;

  /// Where his head is, while he has it round a corner.
  Vector2? get headRoundCorner =>
      headOut > 0.5 ? position + headReach * headOut : null;

  /// Where the player stood before hiding.
  Vector2? get hidingEntrance => _hidingPlace?.entrance;

  bool get isMoving => _isMoving;

  bool get isRunning => _isMoving && pace == Pace.run;

  /// How many cells away the player can be heard right now.
  double get loudness => _isMoving ? pace.loudness : 0;

  /// He goes [guidedAlong] where something other than his own feet decides,
  /// and stays down where he [mustCrouch].
  void move(
    PlayerIntent intent,
    LevelGrid grid,
    double dt, {
    Vector2? guidedAlong,
    bool mustCrouch = false,
  }) {
    secondsSinceThrow += dt;
    secondsSinceShove += dt;
    secondsSinceHurt += dt;
    pitch = (pitch + intent.lift).clamp(-maxPitch, maxPitch);
    _turn(intent.turn);
    _breathe(dt, holdsIt: isHiding && intent.holdBreath);
    if (isHiding) {
      _isMoving = false;
      return;
    }
    pace = _paceOf(intent, mustCrouch: mustCrouch);
    _getDownOrUp(dt);
    final end = moveCircle(
      grid,
      position,
      (guidedAlong ?? directionOf(intent)) * (pace.speed * dt),
      radius: Player.radius,
      isCrawling: isCrawling,
    );
    final step = end - position;
    position = end;
    _isTuckedUnder = grid.tileAt(end.x.floor(), end.y.floor()).isCrawlspace;
    bobPhase += step.length;
    _isMoving = step.length > 0;
    final facing = leaningFrom ?? (_isMoving ? step : null);
    if (facing != null) turnBodyTowards(math.atan2(facing.y, facing.x), dt);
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

  /// Sets him down somewhere on his feet.
  void standAt(Vector2 place) {
    leaveHiding();
    position = place;
    pace = Pace.walk;
    lowness = 0;
    leaningFrom = null;
    headOut = 0;
    _isTuckedUnder = false;
  }

  void _getDownOrUp(double dt) {
    final target = isCrawling ? 2 : (isCrouching ? 1 : 0);
    final change = dt / _secondsToGetDown;
    lowness += (target - lowness).clamp(-change, change);
  }

  void _breathe(double dt, {required bool holdsIt}) {
    isHoldingBreath = holdsIt && !_isWinded;
    final change = isHoldingBreath
        ? -dt / secondsOfBreath
        : dt / _secondsToGetItBack;
    breath = (breath + change).clamp(0, 1);
    if (breath == 0) _isWinded = true;
    if (breath >= _enoughToHoldAgain) _isWinded = false;
  }

  void hurt(double damage) {
    health = math.max(0, health - damage);
    secondsSinceHurt = 0;
  }

  void recover() => health = fullHealth;

  bool hasRoomFor(PickupType thing) => switch (thing) {
    PickupType.ball => balls < mostBalls,
    PickupType.marbles => marbles < mostMarbles,
    PickupType.duster => dusters < mostDusters,
    _ => true,
  };

  void pocket(PickupType thing) {
    if (thing == PickupType.ball) balls++;
    if (thing == PickupType.marbles) marbles++;
    if (thing == PickupType.duster) dusters++;
  }

  void shove() => secondsSinceShove = 0;

  void throwBall() {
    balls -= 1;
    _throw();
  }

  void throwDuster() {
    dusters -= 1;
    _throw();
  }

  /// A throw goes the way he looks, so his body has to turn there.
  void _throw() {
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

  Pace _paceOf(PlayerIntent intent, {required bool mustCrouch}) {
    if (_isTuckedUnder || intent.crawl && !isLeaning) return Pace.crawl;
    if (intent.creep || mustCrouch) return Pace.creep;
    if (isLeaning) return Pace.sidle;
    return intent.run && intent.forward > 0 ? Pace.run : Pace.walk;
  }

  /// The way he means to go, at most 1 long.
  Vector2 directionOf(PlayerIntent intent) {
    final heading = _forward * intent.forward + _right * intent.strafe;
    if (heading.length > 1) heading.normalize();
    return heading;
  }
}

typedef _HidingPlace = ({Vector2 entrance, double outlook});
