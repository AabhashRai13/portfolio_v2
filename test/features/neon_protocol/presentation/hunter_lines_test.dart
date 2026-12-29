import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/hunter_lines.dart';

void main() {
  bool comesTo(HunterMoment moment, HunterProfile hunter) => switch (moment) {
    HunterMoment.toldOff || HunterMoment.missedSomething => hunter.isStaff,
    HunterMoment.sentPacking || HunterMoment.wentForHelp => !hunter.isStaff,
    _ => true,
  };

  int leastFor(HunterMoment moment) => switch (moment) {
    HunterMoment.cameRound ||
    HunterMoment.passedTheWord ||
    HunterMoment.missedSomething => 2,
    HunterMoment.muttered => 4,
    _ => 3,
  };

  test('every hunter has enough lines for every moment that comes to him', () {
    for (final hunter in HunterProfile.values) {
      for (final moment in HunterMoment.values) {
        final lines = HunterLines.of(hunter, moment);
        final reason = '$hunter, $moment';
        if (!comesTo(moment, hunter)) {
          expect(lines, isEmpty, reason: reason);
          continue;
        }
        final count = leastFor(moment);
        expect(lines, hasLength(count), reason: reason);
        expect(lines.toSet(), hasLength(count), reason: reason);
        for (final line in lines) {
          expect(line.length, inInclusiveRange(1, 32), reason: line);
        }
      }
    }
  });

  test('nobody who comes round claims to know what hit him', () {
    for (final hunter in HunterProfile.values) {
      for (final line in HunterLines.of(hunter, HunterMoment.cameRound)) {
        expect(line, isNot(matches('ball|threw|shot')), reason: hunter.name);
      }
    }
  });

  test('only what a hunter does has a moment', () {
    expect(HunterMoment.of(GameEventType.footstep), isNull);
    expect(
      HunterMoment.of(GameEventType.chaseBegan),
      HunterMoment.chaseBegan,
    );
    expect(
      HunterMoment.of(GameEventType.foundNothing),
      HunterMoment.foundNothing,
    );
  });
}
