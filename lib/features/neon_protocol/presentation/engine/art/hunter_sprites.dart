import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';

/// One frame of a walk sheet, which the player has too. Whoever is in it
/// stands a little above its lower edge.
const Size hunterFrameSize = Size(240, 360);

/// How far above the lower edge his feet are, as a share of the height.
const double hunterFootRoom = 0.043;

const int standingFrames = 4;
const int walkingFrames = 8;
const double standingFramesPerSecond = 3;

const int _framesPerRow = 4;

/// What the player's crouching sheets hold, in this order.
const int crouchingFrames = 4;
const int gettingDownFrames = 4;
const int creepingFrames = 12;

const int _crouchingFramesPerRow = 5;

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

String playerSheetAsset(WalkerView view) => _sheetAsset('rice', view);

String playerCrouchingSheetAsset(WalkerView view) =>
    _sheetAsset('rice_crouch', view);

String hunterSheetAsset(HunterProfile profile, WalkerView view) =>
    _sheetAsset(EnumName(profile).name, view);

String _sheetAsset(String walker, WalkerView view) =>
    'assets/images/neon_protocol/${walker}_${view._assetName}.png';

Rect standingFrame(int index) => _frame(index % standingFrames);

Rect walkingFrame(int index) => _frame(standingFrames + index % walkingFrames);

Rect crouchingFrame(int index) => _lowFrame(index % crouchingFrames);

/// The [share] is how much of the way down he is, short of all of it.
Rect gettingDownFrame(double share) =>
    _lowFrame(crouchingFrames + (share * gettingDownFrames).floor());

Rect creepingFrame(int index) => _lowFrame(
  crouchingFrames + gettingDownFrames + index % creepingFrames,
);

Rect _frame(int index) => _frameOf(index, _framesPerRow);

Rect _lowFrame(int index) => _frameOf(index, _crouchingFramesPerRow);

/// Frames run from left to right and then down.
Rect _frameOf(int index, int framesPerRow) =>
    Offset(
      (index % framesPerRow) * hunterFrameSize.width,
      (index ~/ framesPerRow) * hunterFrameSize.height,
    ) &
    hunterFrameSize;
