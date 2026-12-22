import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

void main() {
  test('light fades steadily to nothing at the view distance', () {
    for (final visibility in [glowVisibility, lampVisibility]) {
      expect(visibility(0), 1);
      for (var distance = 1.0; distance <= viewDistance; distance++) {
        expect(visibility(distance), lessThan(visibility(distance - 1)));
      }
      expect(visibility(viewDistance), 0);
      expect(visibility(viewDistance + 1), 0);
    }
  });
}
