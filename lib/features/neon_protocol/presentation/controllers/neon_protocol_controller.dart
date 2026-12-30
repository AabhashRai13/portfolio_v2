import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';

enum GameScreen {
  mainMenu,
  controls,
  settings,
  briefing,
  playing,
  paused,
  levelComplete,
  caught,
  campaignComplete;

  bool get isSideScreen => this == controls || this == settings;
}

/// One visit to the game: the screen in front, the level being played and the
/// values that outlive a level. Listeners hear about screens and settings;
/// what changes while playing goes through [hud].
class NeonProtocolController extends ChangeNotifier {
  NeonProtocolController({
    required GameSettingsRepository settingsRepository,
    required GameRecordsRepository recordsRepository,
    List<LevelDefinition> levels = campaign,
    bool Function() systemReducesMotion = _platformReducesMotion,
  }) : _settingsRepository = settingsRepository,
       _recordsRepository = recordsRepository,
       _levels = levels,
       _systemReducesMotion = systemReducesMotion,
       _settings = settingsRepository.read();

  /// In seconds. A frame held up for longer is a hitch, in which nobody
  /// should have been caught.
  static const double longestFrame = 0.25;

  final GameSettingsRepository _settingsRepository;
  final GameRecordsRepository _recordsRepository;
  final List<LevelDefinition> _levels;
  final bool Function() _systemReducesMotion;

  final PlayerIntent intent = PlayerIntent();
  final ValueNotifier<HudState?> hud = ValueNotifier(null);

  /// Kept for the whole visit, so that nothing is taught twice.
  final Lessons _lessons = Lessons();

  GameScreen _screen = GameScreen.mainMenu;
  GameScreen _screenBehind = GameScreen.mainMenu;
  GameWorld? _world;
  int _levelIndex = 0;
  GameSettings _settings;
  ReportCard? _bestBefore;
  Set<ExtraCredit> _creditBefore = const {};

  GameScreen get screen => _screen;

  /// The level being played or just ended. A new one takes its place whenever
  /// a level starts, and none is left once the player quits to the menu.
  GameWorld? get world => _world;

  /// Counted from 0.
  int get levelIndex => _levelIndex;

  GameSettings get settings => _settings;

  /// Shown behind the menu.
  LevelDefinition get firstLevel => _levels.first;

  /// The best that the level just finished had been finished with before.
  ReportCard? get bestBefore => _bestBefore;

  /// The best that the first level has been finished with so far.
  ReportCard? get bestOfFirstLevel =>
      _recordsRepository.bestOf(firstLevel.name);

  /// The extra credit earned in the first level over all attempts.
  Set<ExtraCredit> get creditOfFirstLevel =>
      _recordsRepository.creditOf(firstLevel.name);

  /// The extra credit earned in the level just finished before this attempt.
  Set<ExtraCredit> get creditBefore => _creditBefore;

  /// Whether being caught sends the player back less than the whole level.
  bool get hasCheckpoint => _world?.checkpoint != null;

  bool get reducedMotion => _settings.reducedMotion ?? _systemReducesMotion();

  bool get _isLastLevel => _levelIndex == _levels.length - 1;

  void startNewGame() => _startLevel(0);

  void beginLevel() {
    if (_screen == GameScreen.briefing) _show(GameScreen.playing);
  }

  void nextLevel() {
    if (_screen == GameScreen.levelComplete) _startLevel(_levelIndex + 1);
  }

  void restartLevel() {
    final world = _world;
    if (world == null || world.status == WorldStatus.escaped) return;
    _startLevel(_levelIndex, isBriefed: true);
  }

  /// Goes on from the last checkpoint, or from the start without one.
  void retry() {
    final world = _world;
    if (world == null || _screen != GameScreen.caught) return;
    _play(GameWorld.retrying(world));
  }

  void pause() {
    if (_screen != GameScreen.playing) return;
    intent.clear();
    _show(GameScreen.paused);
  }

  void resume() {
    if (_screen == GameScreen.paused) _show(GameScreen.playing);
  }

  void open(GameScreen screen) {
    if (!screen.isSideScreen || _screen == GameScreen.playing) return;
    if (!_screen.isSideScreen) _screenBehind = _screen;
    _show(screen);
  }

  void back() {
    if (_screen.isSideScreen) _show(_screenBehind);
  }

  void quitToMenu() {
    _world = null;
    hud.value = null;
    intent.clear();
    _show(GameScreen.mainMenu);
  }

  void updateSettings(GameSettings settings) {
    final allowed = settings.clamped();
    if (allowed == _settings) return;
    _settings = allowed;
    _settingsRepository.write(allowed);
    notifyListeners();
  }

  List<GameEvent> tick(double dt) {
    final world = _world;
    if (world == null || _screen != GameScreen.playing) return const [];
    final seconds = math.min(dt, longestFrame);
    _stepBy(seconds, world);
    final events = world.takeEvents();
    _lessons.watch(world, events, seconds);
    hud.value = _hudOf(world);
    _leaveIfEnded(world);
    return events;
  }

  /// A slow device draws fewer frames, but its clock keeps time.
  void _stepBy(double seconds, GameWorld world) {
    for (var left = seconds; left > 0; left -= GameWorld.longestStep) {
      world.step(math.min(left, GameWorld.longestStep), intent);
    }
  }

  @override
  void dispose() {
    hud.dispose();
    super.dispose();
  }

  void _startLevel(int index, {bool isBriefed = false}) {
    _levelIndex = index;
    final world = GameWorld(_levels[index]);
    final needsBriefing = !isBriefed && world.level.briefing.isNotEmpty;
    _play(world, behind: needsBriefing ? GameScreen.briefing : null);
  }

  void _play(GameWorld world, {GameScreen? behind}) {
    _world = world;
    hud.value = _hudOf(world);
    intent.clear();
    _show(behind ?? GameScreen.playing);
  }

  void _leaveIfEnded(GameWorld world) {
    switch (world.status) {
      case WorldStatus.running:
        break;
      case WorldStatus.caught:
        _show(GameScreen.caught);
      case WorldStatus.escaped:
        _keepRecord(world);
        _show(
          _isLastLevel ? GameScreen.campaignComplete : GameScreen.levelComplete,
        );
    }
  }

  HudState _hudOf(GameWorld world) =>
      HudState.of(world, lesson: _lessons.suggestionFor(world));

  void _keepRecord(GameWorld world) {
    final name = world.level.name;
    final report = world.report;
    _creditBefore = _recordsRepository.creditOf(name);
    _recordsRepository.addCredit(name, report.extraCredit);
    final best = _bestBefore = _recordsRepository.bestOf(name);
    if (best != null && !report.isBetterThan(best)) return;
    _recordsRepository.save(name, report);
  }

  void _show(GameScreen screen) {
    if (_screen == screen) return;
    _screen = screen;
    notifyListeners();
  }

  static bool _platformReducesMotion() => WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;
}
