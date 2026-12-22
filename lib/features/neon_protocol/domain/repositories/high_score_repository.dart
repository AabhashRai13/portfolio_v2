import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';

abstract class HighScoreRepository {
  /// The best scores, best first, at most ten.
  List<HighScore> read();

  List<HighScore> add(HighScore score);
}
