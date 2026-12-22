import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';

const _testLevel = [
  '################',
  '#P....N....#..T#',
  '#.....N....D..T#',
  '#.....#....#..T#',
  '##.####....#####',
  '#..........R...#',
  '#..........R...#',
  '#...NN.........#',
  '#...NN.....R...#',
  '#..........R...#',
  '#......#...##.##',
  'S......#.......#',
  '#......T.......#',
  '#......T...S...#',
  '#..............#',
  '######NNNN######',
];

class NeonProtocolGameView extends StatefulWidget {
  const NeonProtocolGameView({super.key});

  @override
  State<NeonProtocolGameView> createState() => _NeonProtocolGameViewState();
}

class _NeonProtocolGameViewState extends State<NeonProtocolGameView> {
  late final NeonProtocolGame _game = _createGame();

  static NeonProtocolGame _createGame() {
    final grid = LevelGrid.parse(_testLevel);
    final start = grid.spawns.firstWhere((s) => s.type == SpawnType.player);
    return NeonProtocolGame(
      grid: grid,
      player: Player(position: start.centre),
    );
  }

  @override
  Widget build(BuildContext context) => GameWidget(game: _game);
}
