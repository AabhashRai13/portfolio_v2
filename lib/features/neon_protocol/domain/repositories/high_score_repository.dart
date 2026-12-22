import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';

abstract class HighScoreRepository {
  /// The best scores, best first, at most ten.
  List<HighScore> read();

  /// Returns the scores as they are with [score] among them.
  List<HighScore> add(HighScore score);
}
