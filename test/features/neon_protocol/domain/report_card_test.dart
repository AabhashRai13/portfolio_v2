import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';

void main() {
  ReportCard cardFor(double seconds, {int timesCaught = 0}) => ReportCard.of(
    seconds: seconds,
    timesCaught: timesCaught,
    parSeconds: 100,
  );

  test('the grade falls as the time goes past par', () {
    expect(
      [60, 100, 150, 225, 226].map((seconds) => cardFor(seconds * 1).grade),
      [Grade.aPlus, Grade.a, Grade.b, Grade.c, Grade.d],
    );
  });

  test('every time caught takes a grade off, down to a D', () {
    expect(cardFor(60, timesCaught: 1).grade, Grade.a);
    expect(cardFor(100, timesCaught: 2).grade, Grade.c);
    expect(cardFor(150, timesCaught: 9).grade, Grade.d);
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
}
