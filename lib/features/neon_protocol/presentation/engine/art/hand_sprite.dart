import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

const Size handFrameSize = Size(128, 128);

/// Rice's own hand from below the view, in his red jacket.
enum HandPose {
  empty,
  holdingBall;

  Rect get frame => Offset(index * handFrameSize.width, 0) & handFrameSize;
}

final Size handSheetSize = Size(
  HandPose.values.length * handFrameSize.width,
  handFrameSize.height,
);

void paintHand(SpriteSheet sheet) {
  for (final pose in HandPose.values) {
    sheet.add(pose.frame, (brush) => _paintHand(brush, pose));
  }
}

void _paintHand(SpriteBrush brush, HandPose pose) {
  _paintSleeve(brush);
  brush.plate(const [
    (62, 62),
    (98, 60),
    (104, 78),
    (98, 96),
    (76, 100),
    (58, 84),
  ], SchoolColors.skinShade);
  if (pose == HandPose.holdingBall) {
    paintFootball(brush, centre: const (54, 46), radius: 36);
  }
  _paintFingers(brush);
}

void _paintSleeve(SpriteBrush brush) => brush
  ..plate(const [
    (76, 92),
    (102, 78),
    (122, 128),
    (90, 128),
  ], SchoolColors.sleeve)
  ..plate(const [
    (96, 81),
    (102, 78),
    (122, 128),
    (114, 128),
  ], SchoolColors.sleeveLight)
  ..plate(const [
    (76, 92),
    (82, 89),
    (100, 128),
    (90, 128),
  ], SchoolColors.sleeveShade)
  ..strut(const (76, 91), const (103, 77), 7, SchoolColors.sleeveShade);

void _paintFingers(SpriteBrush brush) {
  brush.plate(const [
    (84, 54),
    (96, 58),
    (103, 76),
    (96, 88),
    (76, 92),
    (62, 86),
    (74, 74),
  ], SchoolColors.skin);
  for (final (knuckle, tip) in const [
    ((92.0, 58.0), (77.0, 34.0)),
    ((88.0, 66.0), (68.0, 48.0)),
    ((82.0, 75.0), (60.0, 60.0)),
    ((76.0, 84.0), (52.0, 72.0)),
  ]) {
    _paintFinger(brush, knuckle, tip);
  }
}

void _paintFinger(SpriteBrush brush, Corner knuckle, Corner tip) {
  final (knuckleX, knuckleY) = knuckle;
  final (tipX, tipY) = tip;
  brush
    ..strut(
      (knuckleX, knuckleY + 2),
      (tipX, tipY + 2),
      9,
      SchoolColors.skinShade,
    )
    ..disc((tipX, tipY + 1), 4.5, SchoolColors.skinShade)
    ..strut(knuckle, tip, 8, SchoolColors.skin)
    ..disc(tip, 4, SchoolColors.skin)
    ..strut(
      (knuckleX + 1, knuckleY - 3),
      (tipX + 1, tipY - 3),
      1.5,
      SchoolColors.skinLight,
    );
}
