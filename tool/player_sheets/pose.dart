import 'dart:math' as math;

const double _thigh = 95;
const double _shin = 87;
const double _upperArm = 67;
const double _forearm = 58;
const double _ankleOffTheFloor = 31;

/// A place in or on him, measured from the floor under the middle of him.
class Joint {
  const Joint(this.right, this.up, this.ahead);

  final double right;
  final double up;
  final double ahead;

  Joint operator +(Joint other) =>
      Joint(right + other.right, up + other.up, ahead + other.ahead);

  Joint operator -(Joint other) => this + other * -1;

  Joint operator *(double factor) =>
      Joint(right * factor, up * factor, ahead * factor);

  double dot(Joint other) =>
      right * other.right + up * other.up + ahead * other.ahead;

  double get length => math.sqrt(dot(this));
}

/// An arm or a leg. The [tip] is how many degrees a foot has its heel up.
class Limb {
  const Limb(this.root, this.middle, this.end, {this.tip = 0});

  /// Finds the elbow or the knee, which gives way [towards] one side.
  factory Limb.reaching(
    Joint root,
    Joint end, {
    required double upper,
    required double lower,
    required Joint towards,
    double tip = 0,
  }) {
    final way = end - root;
    final reach = math.min(way.length, (upper + lower) * 0.999);
    final along = way * (1 / way.length);
    final toFoldOver =
        (upper * upper - lower * lower + reach * reach) / (2 * reach);
    final outwards = towards - along * towards.dot(along);
    final fold = math.sqrt(
      math.max(0, upper * upper - toFoldOver * toFoldOver),
    );
    return Limb(
      root,
      root + along * toFoldOver + outwards * (fold / outwards.length),
      root + along * reach,
      tip: tip,
    );
  }

  final Joint root;
  final Joint middle;
  final Joint end;
  final double tip;
}

typedef Foot = ({double ahead, double up, double tip});
typedef Hand = ({double right, double up, double ahead});

/// How he holds himself. Everything about it can be blended with another.
class Pose {
  const Pose({
    required this.hipHeight,
    required this.hipsAhead,
    required this.lean,
    required this.rightFoot,
    required this.leftFoot,
    required this.rightHand,
    required this.leftHand,
    this.hipsAside = 0,
    this.footApart = 19,
    this.kneesOut = 0,
    this.flatness = 0,
    this.nod = 0,
    this.glance = 0,
    this.blinks = false,
  });

  /// Balanced on the balls of his feet, and never quite still.
  factory Pose.waiting(double share) {
    final breath = math.sin(share * 2 * math.pi);
    return Pose(
      hipHeight: crouching.hipHeight + 2.5 * breath,
      hipsAhead: crouching.hipsAhead,
      lean: crouching.lean - 1.5 * breath,
      footApart: crouching.footApart,
      kneesOut: crouching.kneesOut,
      rightFoot: crouching.rightFoot,
      leftFoot: crouching.leftFoot,
      rightHand: crouching.rightHand,
      leftHand: crouching.leftHand,
      glance: 3.5 * math.cos(share * 2 * math.pi),
      blinks: share == 0.75,
    );
  }

  /// Two long, careful steps. Each foot is picked up high, reaches out and is
  /// put down toe first, and he sinks onto it.
  factory Pose.creeping(double share) {
    final rightFoot = _stepAt(share);
    final leftFoot = _stepAt((share + 0.5) % 1);
    final passing = math.cos(share * 4 * math.pi);
    final swing = math.cos(share * 2 * math.pi);
    return Pose(
      hipHeight: 108 - 6 * passing,
      hipsAhead: -14,
      hipsAside: 8 * math.sin(share * 2 * math.pi),
      lean: 43 + 2.5 * passing,
      footApart: 27,
      kneesOut: 0.4,
      nod: -2 * passing,
      rightFoot: rightFoot,
      leftFoot: leftFoot,
      rightHand: (right: 2, up: -80 - 10 * swing, ahead: 44 - 30 * swing),
      leftHand: (right: 2, up: -80 + 10 * swing, ahead: 44 + 30 * swing),
    );
  }

  /// Partway from standing to crouching, or a little past it.
  factory Pose.gettingDown(double share) =>
      standing._blendedWith(crouching, share);

  /// Flat on his front with his head up, looking one way and the other.
  factory Pose.lying(double share) {
    final breath = math.sin(share * 2 * math.pi);
    return Pose(
      hipHeight: flat.hipHeight,
      hipsAhead: flat.hipsAhead,
      lean: flat.lean - breath,
      footApart: flat.footApart,
      kneesOut: flat.kneesOut,
      flatness: flat.flatness,
      rightFoot: flat.rightFoot,
      leftFoot: flat.leftFoot,
      rightHand: flat.rightHand,
      leftHand: flat.leftHand,
      glance: 5 * math.cos(share * 2 * math.pi),
      blinks: share == 0.75,
    );
  }

  /// Pulls himself along on one elbow and pushes with the leg across from it,
  /// which he draws up beside him first.
  factory Pose.crawling(double share) {
    final pull = math.cos(share * 2 * math.pi);
    Hand handOf(double pull) => (
      right: -6,
      up: -62 + 12 * math.max(0, _liftOf(pull, share)),
      ahead: 58 + 36 * pull,
    );
    Foot footOf(double pull) => (ahead: -208 - 20 * pull, up: 16, tip: 62);
    return Pose(
      hipHeight: flat.hipHeight + 3 * math.cos(share * 4 * math.pi),
      hipsAhead: flat.hipsAhead,
      hipsAside: 9 * math.sin(share * 2 * math.pi),
      lean: flat.lean,
      footApart: flat.footApart,
      kneesOut: flat.kneesOut,
      flatness: flat.flatness,
      nod: 3 * math.cos(share * 4 * math.pi),
      rightFoot: footOf(pull),
      leftFoot: footOf(-pull),
      rightHand: handOf(pull),
      leftHand: handOf(-pull),
    );
  }

  /// Partway from crouching to lying flat.
  factory Pose.lyingDown(double share) => crouching._blendedWith(flat, share);

  static double _liftOf(double pull, double share) =>
      pull.sign * math.sin(share * 2 * math.pi);

  static const Pose standing = Pose(
    hipHeight: 219,
    hipsAhead: 0,
    lean: 2,
    rightFoot: (ahead: 0, up: 0, tip: 0),
    leftFoot: (ahead: 0, up: 0, tip: 0),
    rightHand: (right: 8, up: -118, ahead: 12),
    leftHand: (right: 8, up: -112, ahead: 38),
  );

  static const Pose crouching = Pose(
    hipHeight: 104,
    hipsAhead: -22,
    lean: 42,
    footApart: 30,
    kneesOut: 0.45,
    rightFoot: (ahead: -42, up: 8, tip: 24),
    leftFoot: (ahead: 34, up: 0, tip: 0),
    rightHand: (right: 10, up: -88, ahead: 34),
    leftHand: (right: 6, up: -84, ahead: 26),
  );

  static const Pose flat = Pose(
    hipHeight: 54,
    hipsAhead: -52,
    lean: 80,
    footApart: 38,
    kneesOut: 1,
    flatness: 1,
    rightFoot: (ahead: -228, up: 16, tip: 62),
    leftFoot: (ahead: -212, up: 16, tip: 62),
    rightHand: (right: -10, up: -62, ahead: 62),
    leftHand: (right: -10, up: -62, ahead: 84),
  );

  static const double _longestReach = 56;
  static const double _shareOnTheFloor = 0.56;

  static Foot _stepAt(double share) {
    if (share < _shareOnTheFloor) {
      final pushed = share / _shareOnTheFloor;
      final heelUp = math.max<double>(0, (pushed - 0.6) / 0.4);
      return (
        ahead: _longestReach * (1 - 2 * pushed),
        up: 9 * heelUp,
        tip: 30 * heelUp,
      );
    }
    final swung = (share - _shareOnTheFloor) / (1 - _shareOnTheFloor);
    final eased = (1 - math.cos(swung * math.pi)) / 2;
    return (
      ahead: _longestReach * (2 * eased - 1),
      up: 9 * (1 - swung) + 30 * math.sin(swung * math.pi),
      tip: 30 * (1 - swung) + 12 * math.sin(swung * math.pi),
    );
  }

  final double hipHeight;
  final double hipsAhead;

  /// Towards the foot that carries him.
  final double hipsAside;

  /// Degrees that he bends forward.
  final double lean;
  final double footApart;

  /// How far aside the knees give way, for each length that they go ahead.
  final double kneesOut;

  /// From 0 on his feet to 1 on his front.
  final double flatness;
  final Foot rightFoot;
  final Foot leftFoot;

  /// Measured from the shoulder, and out from the middle of him.
  final Hand rightHand;
  final Hand leftHand;

  /// Degrees that the head tips, and how far it turns aside.
  final double nod;
  final double glance;
  final bool blinks;

  Joint get hips => Joint(hipsAside, hipHeight, hipsAhead);

  List<Limb> get legs => [_leg(1, rightFoot), _leg(-1, leftFoot)];

  List<Limb> get arms => [_arm(1, rightHand), _arm(-1, leftHand)];

  Limb _leg(double side, Foot foot) => Limb.reaching(
    hips + Joint(side * 19, 0, 0),
    Joint(side * footApart, _ankleOffTheFloor + foot.up, foot.ahead),
    upper: _thigh,
    lower: _shin,
    towards: Joint(
      side * kneesOut,
      0.25 * (1 - flatness),
      1 - flatness,
    ),
    tip: foot.tip,
  );

  Limb _arm(double side, Hand hand) {
    final bend = lean * math.pi / 180;
    final shoulder =
        hips + Joint(side * 48, 136 * math.cos(bend), 136 * math.sin(bend));
    return Limb.reaching(
      shoulder,
      shoulder + Joint(side * hand.right, hand.up, hand.ahead),
      upper: _upperArm,
      lower: _forearm,
      towards: Joint(side * (0.7 + flatness), -0.5, -1),
    );
  }

  Pose _blendedWith(Pose other, double share) {
    double mix(double from, double to) => from + (to - from) * share;
    Foot mixFeet(Foot from, Foot to) => (
      ahead: mix(from.ahead, to.ahead),
      up: mix(from.up, to.up),
      tip: mix(from.tip, to.tip),
    );
    Hand mixHands(Hand from, Hand to) => (
      right: mix(from.right, to.right),
      up: mix(from.up, to.up),
      ahead: mix(from.ahead, to.ahead),
    );
    return Pose(
      hipHeight: mix(hipHeight, other.hipHeight),
      hipsAhead: mix(hipsAhead, other.hipsAhead),
      lean: mix(lean, other.lean),
      footApart: mix(footApart, other.footApart),
      kneesOut: mix(kneesOut, other.kneesOut),
      flatness: mix(flatness, other.flatness),
      rightFoot: mixFeet(rightFoot, other.rightFoot),
      leftFoot: mixFeet(leftFoot, other.leftFoot),
      rightHand: mixHands(rightHand, other.rightHand),
      leftHand: mixHands(leftHand, other.leftHand),
    );
  }
}
