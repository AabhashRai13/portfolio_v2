import 'package:equatable/equatable.dart';

class HighScore extends Equatable {
  const HighScore({
    required this.score,
    required this.levelReached,
    required this.completed,
    required this.achievedAt,
  });

  final int score;

  /// Counted from 1.
  final int levelReached;

  /// Whether the whole campaign was finished.
  final bool completed;
  final DateTime achievedAt;

  @override
  List<Object?> get props => [score, levelReached, completed, achievedAt];
}
