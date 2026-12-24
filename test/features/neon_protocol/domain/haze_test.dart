import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  group('a cloud of powder', () {
    final cloud = PowderCloud(Vector2(5, 5));

    test('hides what is in it and what is on the far side of it', () {
      expect(cloud.hides(Vector2(5.5, 5), Vector2(9, 5)), isTrue);
      expect(cloud.hides(Vector2(1, 5), Vector2(9, 5)), isTrue);
      expect(cloud.hides(Vector2(5, 5), Vector2(5, 5)), isTrue);
    });

    test('hides nothing beside it or short of it', () {
      expect(cloud.hides(Vector2(1, 8), Vector2(9, 8)), isFalse);
      expect(cloud.hides(Vector2(1, 5), Vector2(3, 5)), isFalse);
    });
  });

  group('the haze', () {
    test('lets the powder settle and the sprinklers run dry', () {
      final haze = Haze()
        ..burst(Vector2(1, 1))
        ..startSprinklers()
        ..update(PowderCloud.seconds - 0.1);
      expect(haze.clouds, hasLength(1));
      expect(haze.sprinklersAreOn, isTrue);
      haze.update(Haze.sprinklerSeconds);
      expect(haze.clouds, isEmpty);
      expect(haze.sprinklersAreOn, isFalse);
    });

    test('takes sight and sound only from those under a roof in the wet', () {
      final haze = Haze();
      expect(haze.sightShare(underRoof: true), 1);
      haze.startSprinklers();
      expect(haze.sightShare(underRoof: true), lessThan(1));
      expect(haze.loudnessShare(underRoof: true), lessThan(1));
      expect(haze.sightShare(underRoof: false), 1);
      expect(haze.loudnessShare(underRoof: false), 1);
    });
  });
}
