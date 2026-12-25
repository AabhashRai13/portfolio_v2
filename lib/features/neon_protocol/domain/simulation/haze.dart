import 'package:vector_math/vector_math.dart';

/// The powder out of a fire extinguisher, which nobody sees through until
/// it has settled.
class PowderCloud {
  PowderCloud(this.centre);

  static const double radius = 1.3;
  static const double seconds = 8;

  final Vector2 centre;
  double age = 0;

  bool get hasSettled => age >= seconds;

  /// Whether it hangs between two places, or around either of them.
  bool hides(Vector2 from, Vector2 to) {
    final way = to - from;
    final share = way.length2 == 0
        ? 0.0
        : ((centre - from).dot(way) / way.length2).clamp(0.0, 1.0);
    return (from + way * share).distanceTo(centre) < radius;
  }
}

/// What gets in the way of seeing and hearing indoors once the player has
/// set it off: the sprinklers, and the powder from the extinguishers.
class Haze {
  static const double sprinklerSeconds = 20;
  static const double _sightInTheWet = 0.5;
  static const double _loudnessInTheWet = 0.5;

  final List<PowderCloud> clouds = [];
  double sprinklerSecondsLeft = 0;

  bool get sprinklersAreOn => sprinklerSecondsLeft > 0;

  void startSprinklers() => sprinklerSecondsLeft = sprinklerSeconds;

  void burst(Vector2 at) => clouds.add(PowderCloud(at.clone()));

  void update(double dt) {
    if (sprinklersAreOn) sprinklerSecondsLeft -= dt;
    for (final cloud in clouds) {
      cloud.age += dt;
    }
    clouds.removeWhere((cloud) => cloud.hasSettled);
  }

  /// How much of his usual distance somebody sees, who may be [underRoof].
  double sightShare({required bool underRoof}) =>
      sprinklersAreOn && underRoof ? _sightInTheWet : 1;

  /// How much of its usual distance a footstep carries.
  double loudnessShare({required bool underRoof}) =>
      sprinklersAreOn && underRoof ? _loudnessInTheWet : 1;

  bool hides(Vector2 from, Vector2 to) =>
      clouds.any((cloud) => cloud.hides(from, to));
}
