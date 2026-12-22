import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/robot_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

import '../../helpers/rendered_pixels.dart';

void main() {
  testWidgets('no robot is cut off by the top or sides of its frame', (
    tester,
  ) async {
    final sheet = SpriteSheet();
    paintRobots(sheet);
    final pictures = sheet.finish();
    pictures.light.dispose();
    final last = robotFrame(EnemyType.values.last, RobotPose.values.last);
    final body = await pixelsOf(
      tester,
      pictures.body,
      Size(last.right, last.bottom),
    );

    for (final type in EnemyType.values) {
      for (final pose in RobotPose.values) {
        final frame = robotFrame(type, pose);
        final left = frame.left.toInt();
        final right = frame.right.toInt() - 1;
        final top = frame.top.toInt();
        final edge = [
          for (var x = left; x <= right; x++) body.alphaAt(x, top),
          for (var y = top; y < frame.bottom; y++) ...[
            body.alphaAt(left, y),
            body.alphaAt(right, y),
          ],
        ];
        expect(edge, everyElement(0), reason: '${type.name} ${pose.name}');
      }
    }
  });
}
