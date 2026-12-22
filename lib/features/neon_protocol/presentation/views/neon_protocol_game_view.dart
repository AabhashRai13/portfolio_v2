import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({super.key});

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  final _game = NeonProtocolGame(gameWorld: GameWorld(campaign.first));

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
