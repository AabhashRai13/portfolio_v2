import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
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
    List<LevelDefinition> levels = campaign,
    bool Function() systemReducesMotion = _platformReducesMotion,
  }) : _settingsRepository = settingsRepository,
       _levels = levels,
       _systemReducesMotion = systemReducesMotion,
       _settings = settingsRepository.read();

  final GameSettingsRepository _settingsRepository;
  final List<LevelDefinition> _levels;
  final bool Function() _systemReducesMotion;

  final PlayerIntent intent = PlayerIntent();
  final ValueNotifier<HudState?> hud = ValueNotifier(null);

  GameScreen _screen = GameScreen.mainMenu;
  GameScreen _screenBehind = GameScreen.mainMenu;
  GameWorld? _world;
  int _levelIndex = 0;
  GameSettings _settings;

  GameScreen get screen => _screen;

  /// The level being played or just ended. A new one takes its place whenever
  /// a level starts, and none is left once the player quits to the menu.
  GameWorld? get world => _world;

  /// Counted from 0.
  int get levelIndex => _levelIndex;

  GameSettings get settings => _settings;

  /// Shown behind the menu.
  LevelDefinition get firstLevel => _levels.first;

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

  void _startLevel(int index, {bool isBriefed = false}) {
    _levelIndex = index;
    final world = _world = GameWorld(_levels[index]);
    hud.value = HudState.of(world);
    intent.clear();
    final needsBriefing = !isBriefed && world.level.briefing.isNotEmpty;
    _show(needsBriefing ? GameScreen.briefing : GameScreen.playing);
  }

  void _leaveIfEnded(GameWorld world) {
    switch (world.status) {
      case WorldStatus.running:
        break;
      case WorldStatus.caught:
        _show(GameScreen.caught);
      case WorldStatus.escaped:
        _show(
          _isLastLevel ? GameScreen.campaignComplete : GameScreen.levelComplete,
        );
    }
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
