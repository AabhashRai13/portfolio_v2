enum LevelTheme { facility, reactor, command }

class LevelDefinition {
  const LevelDefinition({
    required this.name,
    required this.briefing,
    required this.theme,
    required this.difficulty,
    required this.parSeconds,
    required this.rows,
  });

  final String name;
  final String briefing;
  final LevelTheme theme;
  final double difficulty;
  final int parSeconds;
  final List<String> rows;
}
