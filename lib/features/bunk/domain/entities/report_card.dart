import 'dart:math' as math;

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

/// What a pupil can do beyond getting out, each for a line on his report.
enum ExtraCredit {
  unseen('Invisible', 'Get out with nobody giving chase'),
  gentle('Hands to himself', 'Shove, hit, trip and blind nobody'),
  prompt('Early bell', 'Get out inside the time for an A'),
  unmarked('Not a scratch', 'Take no blow and no detention'),
  conjurer('Misdirection', 'Draw them off with a noise three times'),
  tellTale('Tell-tale', 'Have a teacher send off somebody who is after you'),
  ownWayOut('Own way out', 'Find another way off the premises'),
  onARoll('On a roll', 'Outsmart them five times running, unseen');

  const ExtraCredit(this.title, this.task);

  final String title;

  /// What it is given for, as an instruction.
  final String task;
}

/// What a finished level is judged by.
class ReportCard {
  const ReportCard({
    required this.seconds,
    required this.timesCaught,
    required this.grade,
    this.punctuality,
    this.conduct,
    this.stealth,
    this.chases,
    this.blowsTaken,
    this.closeShaves,
    this.feats,
    this.mostFeatsInARow,
    this.extraCredit = const {},
    this.comment,
    this.nickname,
  });

  /// Marked in three subjects, which count the same towards the grade. Every
  /// time he was caught then takes one off it.
  factory ReportCard.of({
    required double seconds,
    required double parSeconds,
    required int timesCaught,
    int blowsTaken = 0,
    int chases = 0,
    int detentions = 0,
    int teachersHit = 0,
    int teachersShoved = 0,
    int alarmsSounded = 0,
    int closeShaves = 0,
    int feats = 0,
    int mostFeatsInARow = 0,
    int decoys = 0,
    int rivalsSentPacking = 0,
    bool hasFoughtBack = false,
    bool hasLeftByTheBackWay = false,
  }) {
    final punctuality = _markForTime(seconds, parSeconds);
    final trouble = blowsTaken + alarmsSounded + teachersHit + teachersShoved;
    final conduct = _markForTrouble(trouble);
    final stealth = _markForChases(chases);
    return ReportCard(
      seconds: seconds,
      timesCaught: timesCaught,
      grade: _lowered(
        _average([punctuality, conduct, stealth]),
        by: timesCaught,
      ),
      punctuality: punctuality,
      conduct: conduct,
      stealth: stealth,
      chases: chases,
      blowsTaken: blowsTaken,
      closeShaves: closeShaves,
      feats: feats,
      mostFeatsInARow: mostFeatsInARow,
      extraCredit: {
        if (chases == 0 && timesCaught == 0) ExtraCredit.unseen,
        if (!hasFoughtBack && alarmsSounded == 0) ExtraCredit.gentle,
        if (seconds <= parSeconds) ExtraCredit.prompt,
        if (blowsTaken == 0 && detentions == 0 && timesCaught == 0)
          ExtraCredit.unmarked,
        if (decoys >= _decoysOfAConjurer) ExtraCredit.conjurer,
        if (rivalsSentPacking > 0) ExtraCredit.tellTale,
        if (hasLeftByTheBackWay) ExtraCredit.ownWayOut,
        if (mostFeatsInARow >= _featsOnARoll) ExtraCredit.onARoll,
      },
      nickname: _nicknameFor(
        timesCaught: timesCaught,
        chases: chases,
        feats: feats,
        hasFoughtBack: hasFoughtBack,
      ),
      comment: _commentOn(
        punctuality: punctuality,
        conduct: conduct,
        stealth: stealth,
        detentions: detentions,
        hitATeacher: teachersHit > 0,
        shovedATeacher: teachersShoved > 0,
        soundedTheAlarm: alarmsSounded > 0,
        wentUnseen: chases + trouble + timesCaught == 0,
      ),
    );
  }

  /// The share of par that each grade down to C allows.
  static const List<double> _slowestFor = [0.6, 1, 1.5, 2.25];
  static const int _decoysOfAConjurer = 3;
  static const int _featsOnARoll = 5;
  static const int _featsOfAFox = 6;
  static const int _chasesOfAnEel = 3;

  final double seconds;
  final int timesCaught;
  final Grade grade;

  /// A card kept from before there were subjects has only its [grade].
  final Grade? punctuality;
  final Grade? conduct;
  final Grade? stealth;
  final int? chases;
  final int? blowsTaken;
  final int? closeShaves;

  /// How often he got the better of somebody, and how often running.
  final int? feats;
  final int? mostFeatsInARow;

  /// What this attempt earned of it.
  final Set<ExtraCredit> extraCredit;
  final String? comment;

  /// What the way he went about it has earned him.
  final String? nickname;

  /// A higher grade first, and then a shorter time.
  bool isBetterThan(ReportCard other) =>
      grade.isBetterThan(other.grade) ||
      grade == other.grade && seconds < other.seconds;

  String get time => stopwatchTime(seconds);

  static String _nicknameFor({
    required int timesCaught,
    required int chases,
    required int feats,
    required bool hasFoughtBack,
  }) {
    if (timesCaught >= 2) return 'the Regular';
    if (hasFoughtBack) return 'the Scrapper';
    if (chases >= _chasesOfAnEel) return 'the Eel';
    if (timesCaught > 0) return 'the Chancer';
    if (feats >= _featsOfAFox) return 'the Fox';
    return chases == 0 ? 'the Ghost' : 'the Chancer';
  }

  static Grade _markForTime(double seconds, double parSeconds) {
    final mark = _slowestFor.indexWhere(
      (share) => seconds <= parSeconds * share,
    );
    return mark < 0 ? Grade.d : Grade.values[mark];
  }

  static Grade _markForTrouble(int trouble) => switch (trouble) {
    0 => Grade.aPlus,
    1 => Grade.a,
    2 => Grade.b,
    3 || 4 => Grade.c,
    _ => Grade.d,
  };

  static Grade _markForChases(int chases) => switch (chases) {
    0 => Grade.aPlus,
    1 => Grade.a,
    2 => Grade.b,
    3 => Grade.c,
    _ => Grade.d,
  };

  static Grade _average(List<Grade> marks) {
    final total = marks.fold(0, (sum, mark) => sum + mark.index);
    return Grade.values[(total / marks.length).round()];
  }

  static Grade _lowered(Grade grade, {required int by}) =>
      Grade.values[math.min(grade.index + by, Grade.d.index)];

  /// The first that fits.
  static String _commentOn({
    required Grade punctuality,
    required Grade conduct,
    required Grade stealth,
    required int detentions,
    required bool hitATeacher,
    required bool shovedATeacher,
    required bool soundedTheAlarm,
    required bool wentUnseen,
  }) {
    if (hitATeacher) {
      return 'Rice has a strong throwing arm and poor judgement about where '
          'to point it.';
    }
    if (shovedATeacher) {
      return 'Rice is reminded that members of staff are not to be pushed '
          'over.';
    }
    if (soundedTheAlarm) return 'The fire drill was not on the timetable.';
    if (detentions >= 2) {
      return 'Two detentions in one afternoon is a school record. It is not '
          'one we display.';
    }
    if (wentUnseen) {
      return 'Rice was not seen all afternoon. Neither was his homework.';
    }
    if (_isPoor(stealth)) {
      return 'Rice was seen by everybody, repeatedly. He is not cut out for '
          'hide and seek.';
    }
    if (_isPoor(conduct)) {
      return 'Rice is asked to settle his differences with St Aldric’s off '
          'school grounds.';
    }
    if (punctuality == Grade.aPlus) {
      return 'Rice left the premises faster than he has ever arrived at them.';
    }
    return 'Rice must apply himself. Preferably somewhere else.';
  }

  static bool _isPoor(Grade mark) => mark == Grade.c || mark == Grade.d;
}

/// Minutes and seconds, as on a stopwatch.
String stopwatchTime(double seconds) {
  final whole = seconds.floor();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}
