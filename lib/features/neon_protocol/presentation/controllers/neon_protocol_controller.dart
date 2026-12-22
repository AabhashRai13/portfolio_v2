import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/high_score_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/weapon_inventory.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';

enum GameScreen {
  mainMenu,
  controls,
  settings,
  highScores,
  playing,
  paused,
  levelComplete,
  gameOver,
  campaignComplete;

  /// Whether this screen opens over another one and leads back to it.
  bool get isSideScreen =>
      this == controls || this == settings || this == highScores;
}

/// One visit to the game: the screen in front, the level being played and the
/// values that outlive a level. Listeners hear about screens and settings;
/// what changes while playing goes through [hud].
class NeonProtocolController extends ChangeNotifier {
  NeonProtocolController({
    required GameSettingsRepository settingsRepository,
    required HighScoreRepository highScoreRepository,
    List<LevelDefinition> levels = campaign,
    DateTime Function() clock = DateTime.now,
    bool Function() systemReducesMotion = _platformReducesMotion,
  }) : _settingsRepository = settingsRepository,
       _highScoreRepository = highScoreRepository,
       _levels = levels,
       _clock = clock,
       _systemReducesMotion = systemReducesMotion,
       _settings = settingsRepository.read(),
       _highScores = highScoreRepository.read();

  final GameSettingsRepository _settingsRepository;
  final HighScoreRepository _highScoreRepository;
  final List<LevelDefinition> _levels;
  final DateTime Function() _clock;
  final bool Function() _systemReducesMotion;

  final PlayerIntent intent = PlayerIntent();
  final ValueNotifier<HudState?> hud = ValueNotifier(null);

  GameScreen _screen = GameScreen.mainMenu;
  GameScreen _screenBehind = GameScreen.mainMenu;
  GameWorld? _world;
  int _levelIndex = 0;
  _Loadout _loadoutAtStart = (score: 0, weapons: WeaponInventory());
  GameSettings _settings;
  List<HighScore> _highScores;

  GameScreen get screen => _screen;

  /// The level being played or just ended. A new one takes its place whenever
  /// a level starts, and none is left once the player quits to the menu.
  GameWorld? get world => _world;

  /// Counted from 0.
  int get levelIndex => _levelIndex;

  GameSettings get settings => _settings;

  /// Best first.
  List<HighScore> get highScores => _highScores;

  bool get reducedMotion => _settings.reducedMotion ?? _systemReducesMotion();

  bool get _isLastLevel => _levelIndex == _levels.length - 1;

  void startNewGame() => _startLevel(0, (score: 0, weapons: WeaponInventory()));

  void nextLevel() {
    final world = _world;
    if (world == null || _screen != GameScreen.levelComplete) return;
    _startLevel(
      _levelIndex + 1,
      (score: world.score, weapons: world.player.weapons),
    );
  }

  void restartLevel() {
    final world = _world;
    if (world == null || world.status == WorldStatus.extracted) return;
    _startLevel(_levelIndex, _loadoutAtStart);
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

  /// Moves the level on by [dt] seconds and returns what happened in it.
  List<GameEvent> tick(double dt) {
    final world = _world;
    if (world == null || _screen != GameScreen.playing) return const [];
    world.step(dt, intent);
    hud.value = HudState.of(world);
    final events = world.takeEvents();
    _leaveIfEnded(world);
    return events;
  }

  @override
  void dispose() {
    hud.dispose();
    super.dispose();
  }

  void _startLevel(int index, _Loadout loadout) {
    _levelIndex = index;
    _loadoutAtStart = loadout;
    final world = _world = GameWorld(
      _levels[index],
      score: loadout.score,
      weapons: loadout.weapons,
    );
    hud.value = HudState.of(world);
    intent.clear();
    _show(GameScreen.playing);
  }

  void _leaveIfEnded(GameWorld world) {
    switch (world.status) {
      case WorldStatus.running:
        break;
      case WorldStatus.playerDestroyed:
        _record(world.score, completed: false);
        _show(GameScreen.gameOver);
      case WorldStatus.extracted when _isLastLevel:
        _record(world.score, completed: true);
        _show(GameScreen.campaignComplete);
      case WorldStatus.extracted:
        _show(GameScreen.levelComplete);
    }
  }

  void _record(int score, {required bool completed}) {
    if (score == 0) return;
    _highScores = _highScoreRepository.add(
      HighScore(
        score: score,
        levelReached: _levelIndex + 1,
        completed: completed,
        achievedAt: _clock(),
      ),
    );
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

typedef _Loadout = ({int score, WeaponInventory weapons});
