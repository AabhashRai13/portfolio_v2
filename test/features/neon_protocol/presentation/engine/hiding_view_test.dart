import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hiding_view.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(160, 100);

void main() {
  testWidgets('there is a gap to look through at eye level', (tester) async {
    final pixels = await drawn(
      tester,
      _size,
      (canvas) => HidingView().render(canvas, _size),
    );
    final centre = _size.width ~/ 2;
    expect(pixels.alphaAt(centre, _size.height ~/ 2), lessThan(60));
    expect(pixels.alphaAt(centre, 1), greaterThan(200));
  });
}
