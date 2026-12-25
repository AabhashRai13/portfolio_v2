import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';

import '../../helpers/rendered_pixels.dart';

void main() {
  _Sheet walkOf(String asset) => (
    asset: asset,
    framesAcross: 4,
    framesDown: 3,
    frames: [
      for (var frame = 0; frame < standingFrames; frame++) standingFrame(frame),
      for (var frame = 0; frame < walkingFrames; frame++) walkingFrame(frame),
    ],
    heightOfHisMiddle: 0.5,
  );

  _Sheet crouchOf(String asset) => (
    asset: asset,
    framesAcross: 5,
    framesDown: 4,
    frames: [
      for (var frame = 0; frame < crouchingFrames; frame++)
        crouchingFrame(frame),
      for (var frame = 0; frame < gettingDownFrames; frame++)
        gettingDownFrame(frame / gettingDownFrames),
      for (var frame = 0; frame < creepingFrames; frame++) creepingFrame(frame),
    ],
    heightOfHisMiddle: 0.25,
  );

  final sheets = {
    for (final view in WalkerView.values) ...{
      'Rice from the ${view.name}': walkOf(playerSheetAsset(view)),
      'Rice, down low, from the ${view.name}': crouchOf(
        playerCrouchingSheetAsset(view),
      ),
      for (final profile in HunterProfile.values)
        '${profile.fullName} from the ${view.name}': walkOf(
          hunterSheetAsset(profile, view),
        ),
    },
  };

  Future<RenderedPixels> pixelsOf(WidgetTester tester, _Sheet sheet) async {
    final width = hunterFrameSize.width.toInt() * sheet.framesAcross;
    final bytes = await tester.runAsync(() async {
      final file = await rootBundle.load(sheet.asset);
      final codec = await instantiateImageCodec(file.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      expect(image.width, width);
      expect(image.height, hunterFrameSize.height * sheet.framesDown);
      final data = await image.toByteData();
      image.dispose();
      codec.dispose();
      return data;
    });
    return RenderedPixels(bytes!, width);
  }

  for (final MapEntry(key: who, value: sheet) in sheets.entries) {
    testWidgets('$who is whole in every frame of his sheet', (
      tester,
    ) async {
      final pixels = await pixelsOf(tester, sheet);
      for (final frame in sheet.frames) {
        final left = frame.left.toInt();
        final right = frame.right.toInt() - 1;
        final top = frame.top.toInt();
        final edge = [
          for (var x = left; x <= right; x++) pixels.alphaAt(x, top),
          for (var y = top; y < frame.bottom; y++) ...[
            pixels.alphaAt(left, y),
            pixels.alphaAt(right, y),
          ],
        ];
        expect(edge, everyElement(0), reason: 'cut off in $frame');
        final middle = pixels.alphaAt(
          frame.center.dx.toInt(),
          (frame.bottom - frame.height * sheet.heightOfHisMiddle).toInt(),
        );
        expect(middle, greaterThan(250), reason: 'nobody in $frame');
      }
    });

    testWidgets('$who stands on the line the game expects', (
      tester,
    ) async {
      final pixels = await pixelsOf(tester, sheet);
      final frame = sheet.frames.first;
      int lowestSolidRow() {
        for (var y = frame.bottom.toInt() - 1; y > frame.top; y--) {
          for (var x = frame.left.toInt(); x < frame.right; x++) {
            if (pixels.alphaAt(x, y) > 128) return y;
          }
        }
        return 0;
      }

      final feet = (frame.bottom - lowestSolidRow()) / frame.height;
      expect(feet, closeTo(hunterFootRoom, 0.012));
    });
  }
}

typedef _Sheet = ({
  String asset,
  int framesAcross,
  int framesDown,
  List<Rect> frames,
  double heightOfHisMiddle,
});
