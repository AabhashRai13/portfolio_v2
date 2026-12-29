import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';

/// What Rice says the first time he sees somebody who is after him.
Message remarkOnSeeing(HunterProfile hunter) => Message(
  'Rice',
  switch (hunter) {
    HunterProfile.grimsby => 'The Head. Slow, but he hears a pin drop.',
    HunterProfile.stroud =>
      'Stroud. One blast on that whistle and they all come.',
    HunterProfile.moose => 'Moose. Quick over ten yards, and blind as a bat.',
    HunterProfile.slink => 'Slink. Keep a wall between us.',
    HunterProfile.stub => 'Stub. Small, loud, and never alone for long.',
  },
);

/// What Rice has to say once, the first time that it comes up.
enum Aside {
  hardShoes('Hard shoes. That’s a teacher.'),
  trainers('Trainers. That’s one of St Aldric’s.'),
  decoy('He’s gone to look. Now.'),
  decoyComesPast('Not yet. He’s coming past me.'),
  decoyInTheWay('Bad throw. Now he’s standing where I need to go.'),
  sawThroughIt('He knows I’m throwing them. Time to be elsewhere.'),
  scolding('The staff can’t stand St Aldric’s either. Worth knowing.'),
  missed('He’s noticed it’s gone. Time I was, too.'),
  chatting('Look at them, gossiping. Round the back.'),
  help('He’s gone for the others. He’ll be back, and not alone.'),
  underADesk('The Head doesn’t bend. Not for anybody.');

  const Aside(this.words);

  final String words;

  Message get message => Message('Rice', words);
}

/// What Rice lets out when somebody who nearly had him goes away.
const List<String> sighsOfRelief = [
  'Too close.',
  'He looked right at me.',
  'Breathe, Rice.',
  'That was nearly it.',
];

/// What the duty rota says of today, by the index of the round that each
/// teacher was given.
Message rotaRemark({int? stroudsRound, int? grimsbysRound}) => Message(
  'Rice',
  [
    'Duty rota.',
    if (_stroudsBeat(stroudsRound) case final beat?) 'Stroud: $beat.',
    if (_grimsbysBeat(grimsbysRound) case final beat?) 'Grimsby: $beat.',
  ].join(' '),
);

String? _stroudsBeat(int? round) => switch (round) {
  0 => 'the staff room',
  1 => 'the corridor and the library',
  _ => null,
};

String? _grimsbysBeat(int? round) => switch (round) {
  0 => 'the west corridors',
  1 => 'the east corridor and Room 2',
  _ => null,
};
