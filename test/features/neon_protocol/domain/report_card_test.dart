import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';

void main() {
  const par = 100.0;

  ReportCard cardFor(
    double seconds, {
    int timesCaught = 0,
    int blowsTaken = 0,
    int chases = 0,
    int detentions = 0,
    int teachersHit = 0,
    int teachersShoved = 0,
    int alarmsSounded = 0,
  }) => ReportCard.of(
    seconds: seconds,
    parSeconds: par,
    timesCaught: timesCaught,
    blowsTaken: blowsTaken,
    chases: chases,
    detentions: detentions,
    teachersHit: teachersHit,
    teachersShoved: teachersShoved,
    alarmsSounded: alarmsSounded,
  );

  test('punctuality falls as the time goes past par', () {
    expect(
      [
        for (final share in [0.6, 1, 1.5, 2.25, 2.26])
          cardFor(par * share).punctuality,
      ],
      Grade.values,
    );
  });

  test('a slow run that nobody saw still earns an A', () {
    final card = cardFor(par * 3);
    expect(
      (card.punctuality, card.conduct, card.stealth),
      (Grade.d, Grade.aPlus, Grade.aPlus),
    );
    expect(card.grade, Grade.a);
  });

  test('the top grade needs par as well', () {
    expect(cardFor(par / 2).grade, Grade.aPlus);
    expect(cardFor(par).grade, Grade.aPlus);
    expect(cardFor(par * 2).grade, Grade.a);
  });

  test('a catch takes a grade off the whole card, not off conduct', () {
    final caughtOnce = cardFor(par, timesCaught: 1);
    expect((caughtOnce.conduct, caughtOnce.grade), (Grade.aPlus, Grade.a));
    expect(cardFor(par, timesCaught: 2).grade, Grade.b);
  });

  test('sounding the alarm and hitting a teacher are trouble', () {
    expect(cardFor(par, alarmsSounded: 1).conduct, Grade.a);
    expect(cardFor(par, teachersHit: 1).conduct, Grade.a);
    expect(
      cardFor(par, alarmsSounded: 1, teachersHit: 1).conduct,
      Grade.b,
    );
  });

  test('a blow walked away from is trouble', () {
    expect(cardFor(par, blowsTaken: 1).conduct, Grade.a);
  });

  test('conduct falls as the trouble adds up', () {
    expect(
      [
        for (var blows = 0; blows <= 6; blows++)
          cardFor(par, blowsTaken: blows).conduct,
      ],
      const [
        Grade.aPlus,
        Grade.a,
        Grade.b,
        Grade.c,
        Grade.c,
        Grade.d,
        Grade.d,
      ],
    );
  });

  test('the card never falls below D', () {
    expect(cardFor(par, timesCaught: 9).grade, Grade.d);
    expect(
      cardFor(par * 3, timesCaught: 9, chases: 9, blowsTaken: 9).grade,
      Grade.d,
    );
  });

  test('the card keeps the counts that it shows', () {
    final card = cardFor(par, timesCaught: 1, chases: 2, blowsTaken: 3);
    expect((card.timesCaught, card.chases, card.blowsTaken), (1, 2, 3));
  });

  test('only chases count against stealth', () {
    expect(
      [
        for (var chases = 0; chases <= 4; chases++)
          cardFor(par, chases: chases).stealth,
      ],
      Grade.values,
    );
    expect(cardFor(par, chases: 9).stealth, Grade.d);
    expect(
      cardFor(
        par * 3,
        timesCaught: 2,
        blowsTaken: 3,
        detentions: 2,
        teachersHit: 1,
        alarmsSounded: 1,
      ).stealth,
      Grade.aPlus,
    );
  });

  test('the worst in every subject is a D', () {
    expect(cardFor(par * 3, blowsTaken: 5, chases: 4).grade, Grade.d);
  });

  test('a shoved teacher is trouble, and has a comment of his own', () {
    const onShovingATeacher =
        'Rice is reminded that members of staff are not to be pushed over.';
    expect(cardFor(par, teachersShoved: 1).conduct, Grade.a);
    expect(cardFor(par, teachersShoved: 1).comment, onShovingATeacher);
    expect(
      cardFor(par, teachersShoved: 1, alarmsSounded: 1).comment,
      onShovingATeacher,
    );
    expect(
      cardFor(par, teachersShoved: 1, teachersHit: 1).comment,
      isNot(onShovingATeacher),
    );
  });

  test('the comment is the first that fits', () {
    const onHittingATeacher =
        'Rice has a strong throwing arm and poor judgement about where to '
        'point it.';
    const onTheAlarm = 'The fire drill was not on the timetable.';
    const onDetentions =
        'Two detentions in one afternoon is a school record. It is not one '
        'we display.';
    const onBeingSeen =
        'Rice was seen by everybody, repeatedly. He is not cut out for hide '
        'and seek.';
    for (final (card, comment) in [
      (cardFor(par, teachersHit: 1), onHittingATeacher),
      (
        cardFor(par, teachersHit: 1, alarmsSounded: 1),
        onHittingATeacher,
      ),
      (cardFor(par, alarmsSounded: 1), onTheAlarm),
      (cardFor(par, timesCaught: 2, detentions: 2), onDetentions),
      (cardFor(par, timesCaught: 2, detentions: 2, chases: 4), onDetentions),
      (
        cardFor(par / 2),
        'Rice was not seen all afternoon. Neither was his homework.',
      ),
      (
        cardFor(par, timesCaught: 1),
        'Rice must apply himself. Preferably somewhere else.',
      ),
      (cardFor(par, chases: 3), onBeingSeen),
      (cardFor(par, chases: 4, timesCaught: 3), onBeingSeen),
      (
        cardFor(par / 2, blowsTaken: 3),
        'Rice is asked to settle his differences with St Aldric’s off school '
            'grounds.',
      ),
      (
        cardFor(par / 2, chases: 1),
        'Rice left the premises faster than he has ever arrived at them.',
      ),
      (
        cardFor(par, chases: 1, timesCaught: 1, detentions: 1),
        'Rice must apply himself. Preferably somewhere else.',
      ),
    ]) {
      expect(card.comment, comment);
    }
  });

  test('a higher grade is better, and then a shorter time', () {
    expect(cardFor(100).isBetterThan(cardFor(40, timesCaught: 2)), isTrue);
    expect(cardFor(90).isBetterThan(cardFor(95)), isTrue);
    expect(cardFor(95).isBetterThan(cardFor(95)), isFalse);
  });

  test('the time reads as on a stopwatch', () {
    expect(cardFor(0).time, '0:00');
    expect(cardFor(65.9).time, '1:05');
    expect(cardFor(600).time, '10:00');
  });

  group('extra credit', () {
    ReportCard quietAfternoon({
      double seconds = par,
      int chases = 0,
      int timesCaught = 0,
      int blowsTaken = 0,
      int detentions = 0,
      int alarmsSounded = 0,
      int decoys = 0,
      int rivalsSentPacking = 0,
      bool hasFoughtBack = false,
      bool hasLeftByTheBackWay = false,
    }) => ReportCard.of(
      seconds: seconds,
      parSeconds: par,
      timesCaught: timesCaught,
      chases: chases,
      blowsTaken: blowsTaken,
      detentions: detentions,
      alarmsSounded: alarmsSounded,
      decoys: decoys,
      rivalsSentPacking: rivalsSentPacking,
      hasFoughtBack: hasFoughtBack,
      hasLeftByTheBackWay: hasLeftByTheBackWay,
    );

    test('a quiet, quick afternoon earns the four that need no trick', () {
      expect(quietAfternoon().extraCredit, {
        ExtraCredit.unseen,
        ExtraCredit.gentle,
        ExtraCredit.prompt,
        ExtraCredit.unmarked,
      });
    });

    test('each is lost by what it forbids', () {
      bool has(ExtraCredit credit, ReportCard card) =>
          card.extraCredit.contains(credit);

      expect(has(ExtraCredit.unseen, quietAfternoon(chases: 1)), isFalse);
      expect(
        has(ExtraCredit.gentle, quietAfternoon(hasFoughtBack: true)),
        isFalse,
      );
      expect(
        has(ExtraCredit.gentle, quietAfternoon(alarmsSounded: 1)),
        isFalse,
      );
      expect(
        has(ExtraCredit.prompt, quietAfternoon(seconds: par + 1)),
        isFalse,
      );
      expect(has(ExtraCredit.unmarked, quietAfternoon(blowsTaken: 1)), isFalse);
      expect(has(ExtraCredit.unmarked, quietAfternoon(detentions: 1)), isFalse);
    });

    test('the rest are earned by a trick', () {
      expect(
        quietAfternoon(decoys: 2).extraCredit,
        isNot(contains(ExtraCredit.conjurer)),
      );
      expect(
        quietAfternoon(
          decoys: 3,
          rivalsSentPacking: 1,
          hasLeftByTheBackWay: true,
        ).extraCredit,
        containsAll([
          ExtraCredit.conjurer,
          ExtraCredit.tellTale,
          ExtraCredit.ownWayOut,
        ]),
      );
    });

    test('each has a title and a task of its own', () {
      expect(
        ExtraCredit.values.map((credit) => credit.title).toSet(),
        hasLength(ExtraCredit.values.length),
      );
      for (final credit in ExtraCredit.values) {
        expect(credit.task, isNotEmpty);
      }
    });
  });
}
