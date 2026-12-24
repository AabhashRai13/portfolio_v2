import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';

/// The whole school in one piece: the building in the north-west, the
/// playground east of it and the courtyard along the south, with the gate in
/// its railings.
const school = LevelDefinition(
  name: 'Last Period',
  briefing:
      'Three boys from St Aldric’s have come to your school to settle a '
      'score: Moose with a cricket bat, Slink with a slingshot, Stub with '
      'his belt round his fist. Dr Grimsby and Mr Stroud are after you '
      'too.\n\n'
      'Mr Stroud has your phone in the staff room. The gate key hangs in '
      'the caretaker’s shed. Get both, get out, and let nobody see you.',
  errands: [
    Errand(
      item: PickupType.phone,
      objective: 'Take your phone back from the staff room',
      reply: Message(
        'Rice',
        'Got it. Eleven missed calls from Mum. One thing at a time.',
      ),
    ),
    Errand(
      item: PickupType.keys,
      objective: 'Find the gate key in the caretaker’s shed',
      reply: Message(
        'Rice',
        'That’s the gate key. Sorry, Mr Okafor. You’ll get it back.',
      ),
    ),
  ],
  debriefing:
      'The gate clicks shut behind you and the street is empty.\n\n'
      'Somewhere inside, Stub is shouting your name at a locker. Mr Stroud '
      'is blowing his whistle at Moose. Nobody is looking at the road.\n\n'
      'You will be back tomorrow. So will they.',
  exit: 'front gate',
  theme: LevelTheme.frontYard,
  rows: [
    '###GG#G####GG#GG###GG#GG##FFFFFFFFFFFF',
    '#,,,,,,,,W,,,,,,,W,,,,,,,#........SSSF',
    '#,,,,,,,,W,,,,,,,W,,,,,p,#.........kSF',
    'U,,P,,,,,W,KK,KK,W,,,,,,,#....b...SSSF',
    'U,,,,,,,,W,,,,,,,W,KK,,,,G...........F',
    'U,,,,,,,,W,,,,,,,W,,,,,,,G..CC.......F',
    'U,,W,,W,,W,KK,KK,W,,,,,K,#..CC.......F',
    'U,,,,,,,,W,,,,,,,W,,,,,K,#........T..F',
    'U,,,,,,,,W,,,,,,,W,,,,,,,G.....4.....F',
    '#,,,,,,b,W,KK,,,,W,KK,,,,#.H.........F',
    '#,,,,,,,,W,,,,,b,W,,,,,,,#.H.........F',
    '#,,,,,,,,W,,,,,,,W,,,,,,,#......CC...F',
    '#WLLWDWLWWLLWDWLLWWLWDWLW#......CC...F',
    '#,,,,,,,,,,,,,,,2,,,,,,,,D...........F',
    '#,,,,,,,,,,,,,,,,,,,,,,,,#.........H.F',
    '#WLWDWLLW,,WWLLWLWWLWDWLL#.T.......H.F',
    '#,,,,,,,W,,W,KK,,,W,,,,,,#....HHH....F',
    'G,KK,KK,W,,W,,,,,,W,KK,,,G...........F',
    '#,,,,,,,D,,D,,1,,,W,,,b,,G.......b...F',
    'G,KK,KK,W,,W,,,,,,W,K,,KK#...........F',
    '#,,,,,,,W,,W,,,,KKW,,,,,,#...........F',
    '##GG#GG##DG##GG#G###G#GG##...........F',
    'F....................................F',
    'F............H..........H........b...F',
    'F............H..........H............F',
    'F....HHHHB..............B..HHHHHB....F',
    'F....................................F',
    'F.................OO..............H..F',
    'F.H........5......................H..F',
    'F....................................F',
    'F...BHHHH....B............BHHHHH.....F',
    'F............H..........H............F',
    'F............H.........3H............F',
    'F..b.................................F',
    'F....................................F',
    'FFFFFFFFFFFFFFFFFFFXFFFFFFFFFFFFFFFFFF',
  ],
);
