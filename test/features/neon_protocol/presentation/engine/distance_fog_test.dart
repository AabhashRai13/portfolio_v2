import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

void main() {
  test('things fade steadily to nothing at the view distance', () {
    for (final fog in DistanceFog.values) {
      expect(fog.visibilityAt(0), 1);
      for (var distance = 1.0; distance <= fog.viewDistance; distance++) {
        expect(
          fog.visibilityAt(distance),
          lessThan(fog.visibilityAt(distance - 1)),
        );
      }
      expect(fog.visibilityAt(fog.viewDistance), 0);
      expect(fog.visibilityAt(fog.viewDistance + 1), 0);
    }
  });

  test('a hunter is clear as far away as he can see the player', () {
    expect(DistanceFog.outdoors.visibilityAt(11), greaterThan(0.8));
    expect(DistanceFog.outdoors.visibilityAt(20), greaterThan(0.5));
    expect(DistanceFog.indoors.visibilityAt(14), greaterThan(0.5));
  });
}
