import 'package:my_portfolio/features/bunk/data/repositories/local_json_store.dart';
import 'package:my_portfolio/features/bunk/domain/entities/report_card.dart';
import 'package:my_portfolio/features/bunk/domain/repositories/game_records_repository.dart';

class LocalGameRecordsRepository implements GameRecordsRepository {
  // Players' records are already saved under the game's first name.
  LocalGameRecordsRepository({Map<String, String> Function()? storage})
    : _store = LocalJsonStore('neonProtocol.records', storage: storage),
      _creditStore = LocalJsonStore('neonProtocol.credit', storage: storage);

  final LocalJsonStore _store;
  final LocalJsonStore _creditStore;

  @override
  ReportCard? bestOf(String levelName) => switch (_records[levelName]) {
    final Map<String, dynamic> record => _cardIn(record),
    _ => null,
  };

  @override
  void save(String levelName, ReportCard card) => _store.write({
    ..._records,
    levelName: {
      'seconds': card.seconds,
      'timesCaught': card.timesCaught,
      'grade': card.grade.name,
      'punctuality': ?card.punctuality?.name,
      'conduct': ?card.conduct?.name,
      'stealth': ?card.stealth?.name,
      'chases': ?card.chases,
      'blowsTaken': ?card.blowsTaken,
      'closeShaves': ?card.closeShaves,
      'feats': ?card.feats,
      'mostFeatsInARow': ?card.mostFeatsInARow,
    },
  });

  @override
  Set<ExtraCredit> creditOf(String levelName) => switch (_credit[levelName]) {
    final List<dynamic> earned => {
      for (final name in earned) ?ExtraCredit.values.asNameMap()[name],
    },
    _ => const {},
  };

  @override
  void addCredit(String levelName, Set<ExtraCredit> earned) =>
      _creditStore.write({
        ..._credit,
        levelName: [
          for (final credit in {...creditOf(levelName), ...earned}) credit.name,
        ],
      });

  Map<String, dynamic> get _credit => switch (_creditStore.read()) {
    final Map<String, dynamic> credit => credit,
    _ => const {},
  };

  static ReportCard? _cardIn(Map<String, dynamic> record) => switch (record) {
    {
      'seconds': final num seconds,
      'timesCaught': final int timesCaught,
      'grade': final String grade,
    }
        when Grade.values.asNameMap().containsKey(grade) =>
      ReportCard(
        seconds: seconds.toDouble(),
        timesCaught: timesCaught,
        grade: Grade.values.byName(grade),
        punctuality: _markIn(record['punctuality']),
        conduct: _markIn(record['conduct']),
        stealth: _markIn(record['stealth']),
        chases: _countIn(record['chases']),
        blowsTaken: _countIn(record['blowsTaken']),
        closeShaves: _countIn(record['closeShaves']),
        feats: _countIn(record['feats']),
        mostFeatsInARow: _countIn(record['mostFeatsInARow']),
      ),
    _ => null,
  };

  static Grade? _markIn(Object? saved) => Grade.values.asNameMap()[saved];

  static int? _countIn(Object? saved) => saved is int ? saved : null;

  Map<String, dynamic> get _records => switch (_store.read()) {
    final Map<String, dynamic> records => records,
    _ => const {},
  };
}
