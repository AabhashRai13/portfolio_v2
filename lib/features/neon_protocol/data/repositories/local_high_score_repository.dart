import 'package:my_portfolio/features/neon_protocol/data/repositories/local_json_store.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/high_score_repository.dart';

class LocalHighScoreRepository implements HighScoreRepository {
  LocalHighScoreRepository({Map<String, String> Function()? storage})
    : _store = LocalJsonStore('neonProtocol.highScores', storage: storage);

  static const int _places = 10;

  final LocalJsonStore _store;

  @override
  List<HighScore> read() => switch (_store.read()) {
    final List<dynamic> entries => _best(entries.map(_decode).nonNulls),
    _ => const [],
  };

  @override
  List<HighScore> add(HighScore score) {
    final best = _best([...read(), score]);
    _store.write([for (final entry in best) _encode(entry)]);
    return best;
  }

  static List<HighScore> _best(Iterable<HighScore> scores) =>
      (scores.toList()..sort(_compareRank)).take(_places).toList();

  static int _compareRank(HighScore a, HighScore b) => a.score == b.score
      ? a.achievedAt.compareTo(b.achievedAt)
      : b.score.compareTo(a.score);

  static Map<String, Object> _encode(HighScore entry) => {
    'score': entry.score,
    'levelReached': entry.levelReached,
    'completed': entry.completed,
    'achievedAt': entry.achievedAt.toIso8601String(),
  };

  static HighScore? _decode(dynamic entry) {
    if (entry case {
      'score': final int score,
      'levelReached': final int levelReached,
      'completed': final bool completed,
      'achievedAt': final String achievedAt,
    }) {
      final date = DateTime.tryParse(achievedAt);
      if (date == null) return null;
      return HighScore(
        score: score,
        levelReached: levelReached,
        completed: completed,
        achievedAt: date,
      );
    }
    return null;
  }
}
