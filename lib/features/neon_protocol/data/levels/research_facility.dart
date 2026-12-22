import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';

const researchFacility = LevelDefinition(
  name: 'Research Facility',
  briefing:
      'The labs are dark and the machines are awake. '
      'Take three energy cells and reach the loading bay.',
  theme: LevelTheme.facility,
  difficulty: 1,
  parSeconds: 150,
  rows: [
    'TTTTTTTTTT######NNNNNNN#',
    'T.r..T..aT....#N#.....#N',
    'T....T...T.##.#N..N.N..N',
    'T.T.......c##.D...s..X.N',
    'T.T..T...T.##.#N..N.N..N',
    'T....T...T..s.#N#.....#N',
    'TT.TNNNDNNNNNNN#NN.NNNN#',
    '#..hN.........N###.#####',
    '#.##N..N...N..N###...###',
    '#.##N.........N####..###',
    '#.NNN....c....D......ah#',
    '#......N...N..N.######.#',
    '###.N.......s.N.######.#',
    '###.NNNNNDNNNNN.######.#',
    '###.#####.#####.N####N.#',
    '###.#####.####......c..#',
    '#...#####h##...........#',
    '#.....###.##..NN..NN...#',
    '#.....###.##.....g.....#',
    '#..P..D.......NN..NN.s.#',
    '#.....######...........#',
    '#....#######.s..TTT..a.#',
    '############...........#',
    '####################S###',
  ],
);
