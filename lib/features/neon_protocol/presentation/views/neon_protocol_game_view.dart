import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/repositories/high_score_repository.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({this.controller, super.key});

  /// Left out, the view makes a controller of its own and disposes it.
  final NeonProtocolController? controller;

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  late final NeonProtocolController _controller =
      widget.controller ?? _createController();
  late final _game = NeonProtocolGame(controller: _controller);

  @override
  void initState() {
    super.initState();
    if (_controller.screen == GameScreen.mainMenu) _controller.startNewGame();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  static NeonProtocolController _createController() => NeonProtocolController(
    settingsRepository: getIt<GameSettingsRepository>(),
    highScoreRepository: getIt<HighScoreRepository>(),
  );

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
