import 'package:my_portfolio/features/neon_protocol/data/repositories/local_json_store.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_records_repository.dart';

class LocalGameRecordsRepository implements GameRecordsRepository {
  LocalGameRecordsRepository({Map<String, String> Function()? storage})
    : _store = LocalJsonStore('neonProtocol.records', storage: storage);

  final LocalJsonStore _store;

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
    },
  });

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
