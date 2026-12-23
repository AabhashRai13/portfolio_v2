import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';

/// One frame of a walk sheet. The hunter faces right in it and stands a
/// little above its lower edge.
const Size hunterFrameSize = Size(192, 288);

/// How far above the lower edge his feet are, as a share of the height.
const double hunterFootRoom = 0.043;

const int standingFrames = 4;
const int walkingFrames = 8;
const int _framesPerRow = 4;

/// So far each hunter is only drawn from the side.
String hunterSheetAsset(HunterProfile profile) =>
    'assets/images/neon_protocol/${EnumName(profile).name}_side.png';

Rect standingFrame(int index) => _frame(index % standingFrames);

Rect walkingFrame(int index) => _frame(standingFrames + index % walkingFrames);

/// Frames run from left to right and then down.
Rect _frame(int index) =>
    Offset(
      (index % _framesPerRow) * hunterFrameSize.width,
      (index ~/ _framesPerRow) * hunterFrameSize.height,
    ) &
    hunterFrameSize;
