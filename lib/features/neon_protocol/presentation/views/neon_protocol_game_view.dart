import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({super.key});

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  final NeonProtocolController _controller = getIt<NeonProtocolController>();
  late final _game = NeonProtocolGame(controller: _controller);

  @override
  void initState() {
    super.initState();
    if (_controller.screen == GameScreen.mainMenu) _controller.startNewGame();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
