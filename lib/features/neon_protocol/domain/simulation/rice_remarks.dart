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
