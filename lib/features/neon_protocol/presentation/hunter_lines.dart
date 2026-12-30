import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';

/// The changes of mind that a hunter speaks up about.
enum HunterMoment {
  heardSomething,
  sawSomething,
  chaseBegan,
  lostSight,
  checksHidingPlace,
  gaveUp,
  foundNothing,
  cameRound,
  fellForIt,
  sawThroughIt,

  /// What a teacher says to a rival, and what the rival says as he goes.
  toldOff,
  sentPacking,
  wentForHelp,

  /// To himself, to one of his own, and back again.
  muttered,
  chatted,
  answered,
  passedTheWord,
  wasCalled,
  missedSomething;

  static HunterMoment? of(GameEventType type) => switch (type) {
    GameEventType.heardSomething => heardSomething,
    GameEventType.sawSomething => sawSomething,
    GameEventType.chaseBegan => chaseBegan,
    GameEventType.lostSight => lostSight,
    GameEventType.checksHidingPlace => checksHidingPlace,
    GameEventType.gaveUp => gaveUp,
    GameEventType.foundNothing => foundNothing,
    GameEventType.cameRound => cameRound,
    GameEventType.sawThroughIt => sawThroughIt,
    GameEventType.toldOff => toldOff,
    GameEventType.sentPacking => sentPacking,
    GameEventType.wentForHelp => wentForHelp,
    GameEventType.muttered => muttered,
    GameEventType.chatted => chatted,
    GameEventType.answered => answered,
    GameEventType.passedTheWord => passedTheWord,
    GameEventType.missedSomething => missedSomething,
    _ => null,
  };
}

/// The moment that an event is for whoever it is about.
HunterMoment? momentOf(GameEvent event) => switch (event.type) {
  GameEventType.heardSomething when event.isADecoyTaken =>
    HunterMoment.fellForIt,
  GameEventType.heardSomething when event.cause == Giveaway.wasCalled =>
    HunterMoment.wasCalled,
  final type => HunterMoment.of(type),
};

/// What each of the five says, in his own way of putting it. He has nothing
/// to say at a moment that never comes to him.
abstract final class HunterLines {
  static List<String> of(HunterProfile hunter, HunterMoment moment) =>
      switch (hunter) {
        HunterProfile.grimsby => _grimsby(moment),
        HunterProfile.stroud => _stroud(moment),
        HunterProfile.moose => _moose(moment),
        HunterProfile.slink => _slink(moment),
        HunterProfile.stub => _stub(moment),
      };

  static List<String> _grimsby(HunterMoment moment) => switch (moment) {
    HunterMoment.heardSomething => const [
      'Is somebody there?',
      'I heard that.',
      'Footsteps. In my corridor.',
    ],
    HunterMoment.sawSomething => const [
      'You there. Stand still.',
      'Who is that boy?',
      'Is that a pupil?',
    ],
    HunterMoment.chaseBegan => const [
      'Rice. My office.',
      'Do not run from me, boy.',
      'Stay where you are, Rice.',
    ],
    HunterMoment.lostSight => const [
      'He cannot have gone far.',
      'Now where has he got to?',
      'He was here a moment ago.',
    ],
    HunterMoment.checksHidingPlace => const [
      'Let us see what is in here.',
      'I do hope this is empty.',
      'You may as well come out, boy.',
    ],
    HunterMoment.gaveUp => const [
      'He will keep until morning.',
      'Very well. Later, then.',
      'It can wait.',
    ],
    HunterMoment.foundNothing => const [
      'Nothing. Hm.',
      'I must have imagined it.',
      'The building is settling.',
    ],
    HunterMoment.cameRound => const [
      'Somebody will answer for that.',
      'I shall remember that, Rice.',
    ],
    HunterMoment.fellForIt => const [
      'A ball. In my school.',
      'Who threw that?',
      'This will be confiscated.',
    ],
    HunterMoment.sawThroughIt => const [
      'Another one. From over there.',
      'I was not born yesterday.',
      'And who is throwing them?',
    ],
    HunterMoment.toldOff => const [
      'You are not one of mine. Out.',
      'Off my premises, young man.',
      'St Aldric’s. I might have known.',
    ],
    HunterMoment.sentPacking || HunterMoment.wentForHelp => const [],
    HunterMoment.muttered => const [
      'Thirty years. Never once late.',
      'Who left that light on?',
      'Standards, standards, standards.',
      'That bell is four seconds slow.',
    ],
    HunterMoment.chatted => const [
      'A word, Mr Stroud. The trophies.',
      'All quiet, Mr Stroud?',
      'Your whistle carries, Mr Stroud.',
    ],
    HunterMoment.answered => const [
      'Hm. See that it is done.',
      'I had hoped for better.',
      'Carry on, then.',
    ],
    HunterMoment.passedTheWord => const [
      'Rice. He was just along there.',
      'Mr Stroud! That boy is loose.',
    ],
    HunterMoment.wasCalled => const [
      'I am on my way.',
      'Where is he?',
      'Very well. Show me.',
    ],
    HunterMoment.missedSomething => const [
      'Where are those bolt cutters?',
      'Somebody has been in my office.',
    ],
  };

  static List<String> _stroud(HunterMoment moment) => switch (moment) {
    HunterMoment.heardSomething => const [
      'Who’s out of lessons?',
      'What was that?',
      'Who’s there? Show yourself.',
    ],
    HunterMoment.sawSomething => const [
      'You, boy! Stay there!',
      'Is that Rice?',
      'Oi! Which form are you?',
    ],
    HunterMoment.chaseBegan => const [
      'Rice! Stop right there!',
      'Come here, lad!',
      'Don’t you run, Rice!',
    ],
    HunterMoment.lostSight => const [
      'Where’s he gone?',
      'He was just here.',
      'Come out, lad.',
    ],
    HunterMoment.checksHidingPlace => const [
      'In there, are you?',
      'Let’s have this open.',
      'Last chance, lad.',
    ],
    HunterMoment.gaveUp => const [
      'I’ll have him tomorrow.',
      'Back to it, then.',
      'He’ll turn up.',
    ],
    HunterMoment.foundNothing => const [
      'Nobody here.',
      'Must have been the pipes.',
      'Right. As you were.',
    ],
    HunterMoment.cameRound => const [
      'Right. Who did that?',
      'That’s a detention, that is.',
    ],
    HunterMoment.fellForIt => const [
      'Whose is this ball?',
      'Who’s playing silly beggars?',
      'No ball games indoors!',
    ],
    HunterMoment.sawThroughIt => const [
      'Hang on. That came from there.',
      'Think I’m daft, lad?',
      'Where’s he throwing from?',
    ],
    HunterMoment.toldOff => const [
      'Oi! St Aldric’s! Hop it!',
      'You’re not one of ours! Out!',
      'Off the grounds, the lot of you!',
    ],
    HunterMoment.sentPacking || HunterMoment.wentForHelp => const [],
    HunterMoment.muttered => const [
      'Cross-country. That’d sort them.',
      'Three-nil. To St Aldric’s.',
      'Kettle first. Then registers.',
      'Knee’s playing up again.',
    ],
    HunterMoment.chatted => const [
      'Afternoon, Headmaster.',
      'Seen Rice at all, Headmaster?',
      'Quiet one today, sir.',
    ],
    HunterMoment.answered => const [
      'Right you are, Headmaster.',
      'I’ll see to it, sir.',
      'Very good, sir.',
    ],
    HunterMoment.passedTheWord => const [
      'Rice went that way, Headmaster!',
      'He was right there, Headmaster!',
    ],
    HunterMoment.wasCalled => const [
      'On my way!',
      'Where? Where is he?',
      'Coming!',
    ],
    HunterMoment.missedSomething => const [
      'Hang on. Where’s that phone?',
      'Who’s been in my staff room?',
    ],
  };

  static List<String> _moose(HunterMoment moment) => switch (moment) {
    HunterMoment.heardSomething => const [
      'Oi.',
      'What’s that?',
      'Eh?',
    ],
    HunterMoment.sawSomething => const [
      'Who’s that?',
      'That him?',
      'You. Stop.',
    ],
    HunterMoment.chaseBegan => const [
      'Rice!',
      'Come here, you.',
      'Got you.',
    ],
    HunterMoment.lostSight => const [
      'Where’d he go?',
      'Lost him.',
      'Where is he?',
    ],
    HunterMoment.checksHidingPlace => const [
      'In here?',
      'Bet he’s in there.',
      'Knock knock.',
    ],
    HunterMoment.gaveUp => const [
      'Forget it.',
      'He’s gone.',
      'Not worth it.',
    ],
    HunterMoment.foundNothing => const [
      'Nothing.',
      'Huh.',
      'Whatever.',
    ],
    HunterMoment.cameRound => const ['Ow.', 'My head.'],
    HunterMoment.fellForIt => const ['Ball.', 'Ooh. Ball.', 'Mine now.'],
    HunterMoment.sawThroughIt => const [
      'More ball.',
      'Again?',
      'Hm.',
    ],
    HunterMoment.sentPacking => const ['Teacher.', 'Going, sir.', 'Leg it.'],
    HunterMoment.wentForHelp => const ['Lads!', 'Wait there.', 'Oi! Lads!'],
    HunterMoment.toldOff => const [],
    HunterMoment.muttered => const [
      'Hungry.',
      'Is it four yet?',
      'Like my bat.',
      'Bored.',
    ],
    HunterMoment.chatted => const [
      'All right?',
      'Got any crisps?',
      'Seen him?',
    ],
    HunterMoment.answered => const [
      'Nah.',
      'S’pose.',
      'Dunno.',
    ],
    HunterMoment.passedTheWord => const [
      'He was over there.',
      'That way. Come on.',
    ],
    HunterMoment.wasCalled => const [
      'Coming.',
      'On my way.',
      'Where?',
    ],
    HunterMoment.missedSomething => const [],
  };

  static List<String> _slink(HunterMoment moment) => switch (moment) {
    HunterMoment.heardSomething => const [
      'I heard that, Rice.',
      'Somebody’s creeping about.',
      'Now what was that?',
    ],
    HunterMoment.sawSomething => const [
      'Well, well. Who’s that?',
      'I see you.',
      'Is that our boy?',
    ],
    HunterMoment.chaseBegan => const [
      'There you are.',
      'Hold still, Rice.',
      'Run, then. You’ll tire first.',
    ],
    HunterMoment.lostSight => const [
      'Clever. Where are you?',
      'He’s hiding. They always hide.',
      'Oh, he’s good.',
    ],
    HunterMoment.checksHidingPlace => const [
      'I know this trick.',
      'Come on out, Rice.',
      'Shall I look in here?',
    ],
    HunterMoment.gaveUp => const [
      'Another time, Rice.',
      'I can wait.',
      'Enjoy it while it lasts.',
    ],
    HunterMoment.foundNothing => const [
      'Nothing. For now.',
      'Rats, probably.',
      'Hm. Empty.',
    ],
    HunterMoment.cameRound => const [
      'Lucky, Rice. Very lucky.',
      'You’ll pay for that one.',
    ],
    HunterMoment.fellForIt => const [
      'Now who dropped that?',
      'A ball. How careless.',
      'I’ll watch that corner.',
    ],
    HunterMoment.sawThroughIt => const [
      'Oh, that old trick.',
      'Nice arm. Now, where are you?',
      'Wrong corner, Rice.',
    ],
    HunterMoment.sentPacking => const [
      'Just leaving, sir.',
      'We were never here.',
      'Time to be elsewhere.',
    ],
    HunterMoment.wentForHelp => const [
      'Back in a moment, Rice.',
      'Don’t go anywhere.',
      'I shan’t be long.',
    ],
    HunterMoment.toldOff => const [],
    HunterMoment.muttered => const [
      'Patience. He has to come out.',
      'Lovely sight lines, this place.',
      'Dull school. Dull wallpaper.',
      'Tick, tock, Rice.',
    ],
    HunterMoment.chatted => const [
      'Anything to report?',
      'You look lost.',
      'Do keep your voice down.',
    ],
    HunterMoment.answered => const [
      'How thrilling.',
      'I thought as much.',
      'If you say so.',
    ],
    HunterMoment.passedTheWord => const [
      'He slipped off that way.',
      'Go and flush him out for me.',
    ],
    HunterMoment.wasCalled => const [
      'On my way. Slowly.',
      'Coming, coming.',
      'Do we have him?',
    ],
    HunterMoment.missedSomething => const [],
  };

  static List<String> _stub(HunterMoment moment) => switch (moment) {
    HunterMoment.heardSomething => const [
      'Lads? Something moved.',
      'Who’s there? I’m not alone!',
      'Did you hear that? Lads?',
    ],
    HunterMoment.sawSomething => const [
      'Lads! I think it’s him!',
      'Oi! You!',
      'Hang on. Who’s that?',
    ],
    HunterMoment.chaseBegan => const [
      'He’s here! Over here!',
      'Get him!',
      'It’s Rice! It’s Rice!',
    ],
    HunterMoment.lostSight => const [
      'He was right here, I swear!',
      'Where’d he go? Lads?',
      'He’s gone! How’s he gone?',
    ],
    HunterMoment.checksHidingPlace => const [
      'I bet he’s in there!',
      'Right. I’m going to look.',
      'You in there? Say no.',
    ],
    HunterMoment.gaveUp => const [
      'He’s legged it.',
      'I never saw nothing.',
      'Wasn’t me that lost him.',
    ],
    HunterMoment.foundNothing => const [
      'Lads? Never mind.',
      'Just the wind. Probably.',
      'False alarm!',
    ],
    HunterMoment.cameRound => const [
      'Who did that? Not funny!',
      'I’m telling Moose.',
    ],
    HunterMoment.fellForIt => const [
      'Lads? Is that your ball?',
      'Who threw that? Not funny!',
      'A ball! Somebody’s here!',
    ],
    HunterMoment.sawThroughIt => const [
      'Wait. Who keeps throwing these?',
      'It’s him! He’s throwing them!',
      'I’m not falling for that again!',
    ],
    HunterMoment.sentPacking => const [
      'Teacher! Run!',
      'It wasn’t me, sir!',
      'Leg it! Leg it!',
    ],
    HunterMoment.wentForHelp => const [
      'I’m getting the others!',
      'You wait there! Moose!',
      'Right. I’m telling Moose.',
    ],
    HunterMoment.toldOff => const [],
    HunterMoment.muttered => const [
      'Not scared. Just keeping watch.',
      'Moose said five minutes.',
      'What if he’s behind me?',
      'I could have him. Easy.',
    ],
    HunterMoment.chatted => const [
      'Lads! Am I glad to see you!',
      'Can we go home soon?',
      'I nearly had him before!',
    ],
    HunterMoment.answered => const [
      'Did you, though?',
      'I’d have got him.',
      'Same. Exactly the same.',
    ],
    HunterMoment.passedTheWord => const [
      'He went that way! I saw him!',
      'Come on, he’s over there!',
    ],
    HunterMoment.wasCalled => const [
      'Coming! Wait for me!',
      'Where? Where is he?',
      'I’m coming, lads!',
    ],
    HunterMoment.missedSomething => const [],
  };
}
