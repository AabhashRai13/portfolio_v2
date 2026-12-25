import 'dart:math' as math;

import 'art.dart';
import 'pose.dart';

/// The sides he is drawn from. Along with where the front of him points on
/// the page: [ahead] to the right, and [towards] whoever looks at it.
enum View {
  front('front', ahead: 0, towards: 1),
  frontDiagonal('front_diag', ahead: 0.75, towards: 0.66),
  side('side', ahead: 0.94, towards: 0.34),
  backDiagonal('back_diag', ahead: 0.75, towards: -0.66),
  back('back', ahead: 0, towards: -1);

  const View(this.assetName, {required this.ahead, required this.towards});

  final String assetName;
  final double ahead;
  final double towards;

  bool get isFromBehind => towards < 0;

  bool get isStraight => ahead == 0;

  Point flatten(Joint joint) =>
      Point(-towards * joint.right + ahead * joint.ahead, -joint.up);

  double nearnessOf(Joint joint) => ahead * joint.right + towards * joint.ahead;
}

/// Draws him in a [Pose] from one side, with the floor under him at 0. He
/// moves back as he bends forward, which keeps the middle of him in place.
String drawFigure(View view, Pose pose) => placed(
  _Figure(view, pose).draw(),
  Point(-_backForEachDegree * pose.lean * view.ahead, 0),
);

const double _backForEachDegree = 0.7;

class _Figure {
  _Figure(this._view, this._pose)
    : _hips = _view.flatten(_pose.hips),
      _leanOnPage = _pose.lean * math.pi / 180;

  static const double _seatShowsFrom = 12;

  final View _view;
  final Pose _pose;
  final Point _hips;
  final double _leanOnPage;

  String draw() {
    final [farLeg, nearLeg] = _farthestFirst([
      for (final leg in _pose.legs) (nearness: _nearnessOf(leg), limb: leg),
    ]);
    final [farArm, nearArm] = _farthestFirst([
      for (final arm in _pose.arms) (nearness: _nearnessOf(arm), limb: arm),
    ]);
    if (_view == View.back) {
      return [
        _head(),
        _arm(farArm, isFar: false),
        _arm(nearArm, isFar: false),
        for (final leg in _pose.legs)
          if (!_trails(leg)) _leg(leg, isFar: false),
        _seat(),
        for (final leg in _pose.legs)
          if (_trails(leg)) _leg(leg, isFar: false),
        _torso(),
      ].join();
    }
    if (_view == View.front) {
      return [
        _pack(),
        _torso(),
        _leg(farLeg, isFar: false),
        _leg(nearLeg, isFar: false),
        _head(),
        _arm(farArm, isFar: false),
        _arm(nearArm, isFar: false),
      ].join();
    }
    if (_view == View.backDiagonal) {
      return [
        _head(),
        _arm(farArm, isFar: true),
        _leg(farLeg, isFar: true),
        _seat(),
        _leg(nearLeg, isFar: false),
        _torso(),
        _arm(nearArm, isFar: false),
      ].join();
    }
    return [
      _pack(),
      _arm(farArm, isFar: true),
      _leg(farLeg, isFar: true),
      _leg(nearLeg, isFar: false),
      _torso(),
      _head(),
      _arm(nearArm, isFar: false),
    ].join();
  }

  double _nearnessOf(Limb limb) => _view.isStraight
      ? _view.nearnessOf(limb.middle)
      : _view.nearnessOf(limb.root);

  static List<Limb> _farthestFirst(
    List<({double nearness, Limb limb})> limbs,
  ) => [
    for (final (nearness: _, :limb)
        in limbs..sort((a, b) => a.nearness.compareTo(b.nearness)))
      limb,
  ];

  bool _trails(Limb leg) => leg.end.ahead < _pose.hips.ahead - 25;

  /// Leaning over tips him along the page as far as he faces along it. The
  /// rest is seen end on, where the thickness of him makes up for most of the
  /// height he loses.
  String _tippedOver(String art, {Point at = const Point(0, 0)}) {
    final sine = math.sin(_leanOnPage);
    final cosine = math.cos(_leanOnPage);
    final along = _view.ahead;
    final height = cosine + (1 - along) * 0.16 * sine;
    final matrix = [
      1 - along * along * (1 - cosine),
      along * sine,
      -along * sine,
      height,
      _hips.x + at.x,
      _hips.y + at.y,
    ].map((value) => value.toStringAsFixed(3)).join(' ');
    return '<g transform="matrix($matrix)">$art</g>';
  }

  Point _onTorso(Point place) {
    final sine = math.sin(_leanOnPage);
    final cosine = math.cos(_leanOnPage);
    final along = _view.ahead;
    final height = cosine + (1 - along) * 0.16 * sine;
    return Point(
      _hips.x +
          place.x * (1 - along * along * (1 - cosine)) -
          place.y * along * sine,
      _hips.y + place.x * along * sine + place.y * height,
    );
  }

  String _torso() => _tippedOver(switch (_view) {
    View.front => frontTorso,
    View.frontDiagonal => frontDiagonalTorso,
    View.side => sideTorso,
    View.backDiagonal => backDiagonalTorso,
    View.back => backTorso,
  });

  String _pack() => _tippedOver(switch (_view) {
    View.front => frontPack,
    View.frontDiagonal => frontDiagonalPack,
    _ => sidePack,
  });

  /// He keeps his eyes ahead, so his head tips less than the rest of him.
  /// From behind it sinks between his shoulders.
  String _head() {
    final neck = _onTorso(Point(_view.isFromBehind ? 0 : 6, -184));
    final bend = _leanOnPage / (40 * math.pi / 180);
    final sink = (_view.isFromBehind ? 30 : 10) * bend;
    final tilt = _pose.nod + _pose.lean * 0.22 * _view.ahead;
    final art = switch (_view) {
      View.front => frontHead(isBlinking: _pose.blinks),
      View.frontDiagonal || View.side => sideHead(isBlinking: _pose.blinks),
      View.backDiagonal => backDiagonalHead,
      View.back => backHead,
    };
    final turned = _pose.glance * (_view.isStraight ? 1 : 0.6);
    return placed(art, Point(neck.x + turned, neck.y + sink), degrees: tilt);
  }

  String _seat() {
    final share = (_pose.lean / 40).clamp(0.0, 1.0);
    if (_pose.lean < _seatShowsFrom) return '';
    return placed(
      _view == View.back ? backSeat : backDiagonalSeat,
      Point(_hips.x, _hips.y + 6 * share),
    );
  }

  String _leg(Limb leg, {required bool isFar}) {
    final hip = _view.flatten(leg.root);
    final knee = _view.flatten(leg.middle);
    final ankle = _view.flatten(leg.end);
    final limb = drawLimb(
      hip,
      knee,
      ankle,
      radii: (20, 16.5, 14),
      cloth: isFar ? Cloth.farJeans : Cloth.jeans,
      isLowerOnTop: _view == View.front,
    );
    return _foot(leg, ankle, isFar: isFar) + limb;
  }

  String _foot(Limb leg, Point ankle, {required bool isFar}) {
    if (_view == View.back) {
      return placed(leg.tip > 18 ? soleOfShoe : heelOfShoe, ankle);
    }
    if (_view == View.front) return placed(toeOfShoe, ankle);
    return placed(
      sideOfShoe(isFar: isFar),
      ankle,
      degrees: leg.tip * _view.ahead,
      across: _view == View.side ? 0.92 : 0.8,
      down: 0.92,
    );
  }

  String _arm(Limb arm, {required bool isFar}) {
    final drawnShoulder = _onTorso(_shoulderOf(arm));
    final shoulder = _view.flatten(arm.root);
    final shift = Point(
      drawnShoulder.x - shoulder.x,
      drawnShoulder.y - shoulder.y,
    );
    Point on(Joint joint) => _view.flatten(joint) + shift;
    final (elbow, wrist) = (on(arm.middle), on(arm.end));
    final along = math.atan2(wrist.y - elbow.y, wrist.x - elbow.x);
    final hand = placed(
      isFar ? farHand : nearHand,
      wrist,
      degrees: along * 180 / math.pi - 90,
      across: 0.86,
      down: 0.86,
    );
    return hand +
        drawLimb(
          drawnShoulder,
          elbow,
          wrist,
          radii: (18, 15.5, 13.5),
          cloth: isFar ? Cloth.farSleeve : Cloth.sleeve,
          isLowerOnTop: true,
        );
  }

  Point _shoulderOf(Limb arm) {
    final isRight = arm.root.right > 0;
    return switch (_view) {
      View.front => Point(isRight ? -48 : 48, -136),
      View.frontDiagonal => Point(isRight ? -40 : 46, -135),
      View.side => Point(isRight ? -40 : 44, -133),
      View.backDiagonal => Point(isRight ? 40 : -42, -136),
      View.back => Point(isRight ? 48 : -48, -136),
    };
  }
}
