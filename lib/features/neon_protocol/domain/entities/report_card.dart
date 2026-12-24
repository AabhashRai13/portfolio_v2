/// How well a level went, in the marks a school gives.
enum Grade {
  aPlus('A+'),
  a('A'),
  b('B'),
  c('C'),
  d('D');

  const Grade(this.mark);

  final String mark;

  bool isBetterThan(Grade other) => index < other.index;
}

/// What a finished level is judged by.
class ReportCard {
  const ReportCard({
    required this.seconds,
    required this.timesCaught,
    required this.grade,
  });

  /// The time sets the grade against the level's [parSeconds], and every
  /// time the player was caught on the way takes one grade off it.
  factory ReportCard.of({
    required double seconds,
    required int timesCaught,
    required double parSeconds,
  }) {
    final forTime = _slowestFor.indexWhere(
      (share) => seconds <= parSeconds * share,
    );
    final earned = (forTime < 0 ? Grade.d.index : forTime) + timesCaught;
    return ReportCard(
      seconds: seconds,
      timesCaught: timesCaught,
      grade: Grade.values[earned.clamp(0, Grade.d.index)],
    );
  }

  /// The share of par that each grade down to C allows.
  static const List<double> _slowestFor = [0.6, 1, 1.5, 2.25];

  final double seconds;
  final int timesCaught;
  final Grade grade;

  /// A higher grade first, and then a shorter time.
  bool isBetterThan(ReportCard other) =>
      grade.isBetterThan(other.grade) ||
      grade == other.grade && seconds < other.seconds;

  String get time => stopwatchTime(seconds);
}

/// Minutes and seconds, as on a stopwatch.
String stopwatchTime(double seconds) {
  final whole = seconds.floor();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}
