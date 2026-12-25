import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';

/// One frame of a walk sheet, which the player has too. Whoever is in it
/// stands a little above its lower edge.
const Size hunterFrameSize = Size(240, 360);

/// How many pixels his feet are above the lower edge.
const double hunterFootRoom = 15.5;

const int standingFrames = 4;
const int walkingFrames = 8;
const double standingFramesPerSecond = 3;

const int _framesPerRow = 4;

/// The sides somebody was drawn from, from face to back. From the side and
/// from the diagonals he faces right.
enum WalkerView {
  front('front'),
  frontDiagonal('front_diag'),
  side('side'),
  backDiagonal('back_diag'),
  back('back');

  const WalkerView(this._assetName);

  final String _assetName;

  /// Whether he can face left as well, by mirroring the picture.
  bool get facesSideways => this != front && this != back;
}

/// How low the player keeps, with a sheet for each side of him in each.
enum Posture {
  standing('rice'),
  crouching('rice_crouch'),
  crawling('rice_crawl');

  const Posture(this._sheetName);

  final String _sheetName;
}

String playerSheetAsset(Posture posture, WalkerView view) =>
    _sheetAsset(posture._sheetName, view);

String hunterSheetAsset(HunterProfile profile, WalkerView view) =>
    _sheetAsset(EnumName(profile).name, view);

String _sheetAsset(String walker, WalkerView view) =>
    'assets/images/neon_protocol/${walker}_${view._assetName}.png';

Rect standingFrame(int index) => _frame(index % standingFrames);

Rect walkingFrame(int index) => _frame(standingFrames + index % walkingFrames);

Rect _frame(int index) => _frameOf(index, hunterFrameSize, _framesPerRow);

/// Frames run from left to right and then down.
Rect _frameOf(int index, Size size, int framesPerRow) =>
    Offset(
      (index % framesPerRow) * size.width,
      (index ~/ framesPerRow) * size.height,
    ) &
    size;

const LowFrames crouchFrames = LowFrames(hunterFrameSize);

/// Lying down he reaches out from where he is to every side, which leaves some
/// of him nearer than that and so lower in the picture.
const LowFrames crawlFrames = LowFrames(Size(320, 230), footRoom: 60);

/// The frames of a sheet that shows the player crouching or crawling.
class LowFrames {
  const LowFrames(this.size, {this.footRoom = hunterFootRoom});

  static const int still = 4;
  static const int gettingDown = 4;
  static const int moving = 12;
  static const int _perRow = 5;

  final Size size;
  final double footRoom;

  Rect keepingStill(int index) => _at(index % still);

  /// The [share] is how much of the way down he is, short of all of it.
  Rect onTheWayDown(double share) => _at(still + (share * gettingDown).floor());

  Rect onTheMove(int index) => _at(still + gettingDown + index % moving);

  Rect _at(int index) => _frameOf(index, size, _perRow);
}
