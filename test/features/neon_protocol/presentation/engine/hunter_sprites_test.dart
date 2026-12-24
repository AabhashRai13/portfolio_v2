import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';

import '../../helpers/rendered_pixels.dart';

void main() {
  final frames = [
    for (var frame = 0; frame < standingFrames; frame++) standingFrame(frame),
    for (var frame = 0; frame < walkingFrames; frame++) walkingFrame(frame),
  ];

  final sheets = {
    for (final view in WalkerView.values) ...{
      'Rice from the ${view.name}': playerSheetAsset(view),
      for (final profile in HunterProfile.values)
        '${profile.fullName} from the ${view.name}': hunterSheetAsset(
          profile,
          view,
        ),
    },
  };

  Future<RenderedPixels> sheetOf(WidgetTester tester, String asset) async {
    final bytes = await tester.runAsync(() async {
      final file = await rootBundle.load(asset);
      final codec = await instantiateImageCodec(file.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      expect(image.width, hunterFrameSize.width * 4);
      expect(image.height, hunterFrameSize.height * 3);
      final data = await image.toByteData();
      image.dispose();
      codec.dispose();
      return data;
    });
    return RenderedPixels(bytes!, hunterFrameSize.width.toInt() * 4);
  }

  for (final MapEntry(key: who, value: asset) in sheets.entries) {
    testWidgets('$who is whole in every frame of his sheet', (
      tester,
    ) async {
      final sheet = await sheetOf(tester, asset);
      for (final frame in frames) {
        final left = frame.left.toInt();
        final right = frame.right.toInt() - 1;
        final top = frame.top.toInt();
        final edge = [
          for (var x = left; x <= right; x++) sheet.alphaAt(x, top),
          for (var y = top; y < frame.bottom; y++) ...[
            sheet.alphaAt(left, y),
            sheet.alphaAt(right, y),
          ],
        ];
        expect(edge, everyElement(0), reason: 'cut off in $frame');
        final middle = sheet.alphaAt(
          frame.center.dx.toInt(),
          frame.center.dy.toInt(),
        );
        expect(middle, greaterThan(250), reason: 'nobody in $frame');
      }
    });

    testWidgets('$who stands on the line the game expects', (
      tester,
    ) async {
      final sheet = await sheetOf(tester, asset);
      final frame = standingFrame(0);
      int lowestSolidRow() {
        for (var y = frame.bottom.toInt() - 1; y > frame.top; y--) {
          for (var x = frame.left.toInt(); x < frame.right; x++) {
            if (sheet.alphaAt(x, y) > 128) return y;
          }
        }
        return 0;
      }

      final feet = (frame.bottom - lowestSolidRow()) / frame.height;
      expect(feet, closeTo(hunterFootRoom, 0.012));
    });
  }
}
