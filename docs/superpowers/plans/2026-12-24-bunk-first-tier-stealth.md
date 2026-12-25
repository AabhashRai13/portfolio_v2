# Bunk First-Tier Stealth Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tell the player what the hunters know: cues, written hunter lines, directional footsteps, learnable patrol rounds, first-sighting remarks with a duty rota, and a report card marked in three subjects.

**Architecture:** The world emits one event per hunter change of mind, carrying the hunter. Audio cues, on-screen lines and the report card's counters all read that stream. Everything else extends a class that already exists: `HunterBrain` for rounds, `GameAudio` for balance and pitch, `ReportCard` for the subjects.

**Tech Stack:** Flutter, Flame 1.38, `flame_audio` 2.12 on `audioplayers`, `vector_math`, `flutter_test`. No new package.

**Spec:** `docs/superpowers/specs/2026-12-24-bunk-first-tier-stealth-design.md`

## Global Constraints

- All paths below are under `lib/features/neon_protocol/` and tests under `test/features/neon_protocol/` unless they start with another folder.
- `domain/` imports no Flutter. `presentation/` reads the world and never changes it.
- Write each test first and watch it fail. Finish every task with `flutter test test/features/neon_protocol` and `flutter analyze lib/features/neon_protocol test/features/neon_protocol` both clean.
- Code reads like a book: clear names, small functions, comments only for a surprising why and never for what the code does. Match the voice of the comments already in these files.
- Audio never breaks the game: every player call that can fail stays inside `GameAudio._succeeds` or an equivalent guard.
- New sounds are synthesised with ffmpeg in `tool/fetch_game_audio.sh`, as `alarm_bell.wav` is, and get a row in `assets/audio/neon_protocol/CREDITS.md`. Do not run the whole script: it downloads recordings. Run only the new ffmpeg commands.
- A record saved before this change still loads.
- Do not commit, stash, switch branch or touch files outside the task. The developer reviews the working tree in the morning.
- British spelling in game text. Curly apostrophes (`’`) in strings, as the level text uses.

## Review Focus

1. Two hunters change their minds in one step: one cue plays, not two (Task 1).
2. A hunter stunned mid-chase and then coming round: no `noticed` cue, no `heardSomething`, and no `allClear` while he is still seeing stars (Task 1).
3. A record saved before this change (no subject marks): loads, shows, and is compared by grade and time (Task 6).
4. A hunter taken off his round (chase, stun, detention) rejoins it; a hunter with no round still wanders (Task 4).
5. A browser that refuses balance or playback rate: the sound still plays and the game goes on (Task 3).
6. Rice's first-sighting remark and the rota never replace a message that is still showing (Task 5).

---

### Task 1: Hunter events and cues

**Files:**
- Modify: `domain/simulation/game_event.dart`, `domain/simulation/game_world.dart`, `presentation/engine/audio/game_sound.dart`, `presentation/engine/audio/game_audio.dart`, `tool/fetch_game_audio.sh`, `assets/audio/neon_protocol/CREDITS.md`
- Create: `assets/audio/neon_protocol/noticed.wav`, `spotted.wav`, `all_clear.wav`
- Test: `domain/game_world_test.dart`, the existing `GameAudio` test file under `presentation/engine/`

**Interfaces:**
- Produces:
  - `GameEvent(this.type, this.position, {this.hunter})` with `final HunterProfile? hunter`.
  - `GameEventType` gains `heardSomething, sawSomething, lostSight, gaveUp, cameRound, noticed, spotted, allClear`. `suspicionRaised` is removed.
  - `chaseBegan` and `footstep` events now carry `hunter`.
  - `GameSound.noticed('noticed.wav')`, `GameSound.spotted('spotted.wav')`, `GameSound.allClear('all_clear.wav')`.

Rules the world follows in `_updateHunters`, comparing each hunter before and after `_brain.update`:

| Event | Before | After |
| --- | --- | --- |
| `sawSomething` | waiting or patrolling | searching, and `HunterBrain.hasSpottedPlayer(hunter)` |
| `heardSomething` | waiting or patrolling | searching, otherwise |
| `chaseBegan` | not chasing | chasing |
| `lostSight` | searching or chasing | looking around |
| `gaveUp` | looking around | waiting or patrolling |
| `cameRound` | stunned | not stunned |

A hunter is *engaged* when `isAlert || isStunned`. Across the whole loop: `noticed` when nobody was engaged before and somebody is alert after; `spotted` when nobody was chasing before and somebody is after; `allClear` when somebody was engaged before, nobody is after, and a `spotted` has happened since the last `allClear`. These three carry no hunter and the player's position.

- [ ] **Step 1: Write the failing world tests** in `game_world_test.dart`, in a new group `'what the hunters let on'`, using the helpers already in that file:
  - `'a hunter who hears a ball bounce says so once'`: events contain exactly one `heardSomething` whose `hunter` is his profile, and one `noticed`.
  - `'a hunter who makes the player out says so'`: one `sawSomething` with his profile.
  - `'a chase is announced once however many join it'`: two hunters set on the player in one step give two `chaseBegan` and one `spotted`.
  - `'losing the player and giving up are each told'`: after the player is out of sight, `lostSight` then later `gaveUp`, then one `allClear`.
  - `'a hunter coming round says only that'`: stun a chasing hunter, step past `HunterBrain.stunSeconds`; events contain `cameRound` and no `heardSomething`, `sawSomething`, `noticed` or `allClear` between the stun and his coming round.
  - `'giving up without a chase is not an all clear'`: a hunter drawn by a bounce who gives up emits `gaveUp` and no `allClear`.
- [ ] **Step 2: Run** `flutter test test/features/neon_protocol/domain/game_world_test.dart` and see them fail to compile on the new names.
- [ ] **Step 3: Implement** the event field, the new types and the rules above. Replace every use of `suspicionRaised`.
- [ ] **Step 4: Write the failing audio tests**: `'being noticed, spotted and in the clear each have a sound'` (each of the three events plays its `GameSound`); `'a cue is as loud far off as close by'` (a `noticed` event forty cells away plays at the full volume); `'a cue does not repeat within two seconds'` (two `noticed` events one second apart on the injected clock play once; three seconds apart play twice).
- [ ] **Step 5: Implement** in `soundFor` and `GameAudio`: the three cues map to their sounds, ignore distance, and share `static const Duration _shortestCueRepeat = Duration(seconds: 2)`. `heardSomething`, `sawSomething`, `lostSight`, `gaveUp` and `cameRound` map to no sound. `chaseBegan` keeps the shout.
- [ ] **Step 6: Make the three sounds.** Read how `tool/fetch_game_audio.sh` makes `alarm_bell.wav`, add one function per cue beside it, and run only those ffmpeg commands. `noticed.wav`: two soft sine notes rising (about 660 Hz then 880 Hz, 0.12 s each, quick fade). `spotted.wav`: a hard, short sting (two detuned square or saw tones near 220 Hz with a fast decay, about 0.35 s). `all_clear.wav`: two notes falling (880 Hz then 587 Hz, 0.18 s each, gentle). Mono, the sample rate and format of the other files, each under 40 KB. If ffmpeg is not installed, write the same tones with a throwaway Dart script kept out of the repository, and still add the recipes to the shell script. Add three rows to `CREDITS.md` in the style of the alarm bell's.
- [ ] **Step 7: Run** the whole feature suite and the analyzer. Fix any test that named `suspicionRaised`.

---

### Task 2: Hunter lines over heads

**Files:**
- Create: `presentation/hunter_lines.dart`, `presentation/engine/hunter_voices.dart`, `presentation/engine/rendering/line_renderer.dart`
- Modify: `presentation/engine/neon_protocol_game.dart`
- Test: `presentation/hunter_lines_test.dart`, `presentation/engine/hunter_voices_test.dart`, `presentation/engine/line_renderer_test.dart`

**Interfaces:**
- Consumes: `GameEvent.hunter` and the event types of Task 1; `GameWorld.isAwareOf(Hunter)`; `CameraView.project(worldX, worldY)`; `GameText.pixel`.
- Produces:

```dart
enum HunterMoment {
  heardSomething, sawSomething, chaseBegan, lostSight, gaveUp, cameRound;
  static HunterMoment? of(GameEventType type);
}

abstract final class HunterLines {
  static List<String> of(HunterProfile hunter, HunterMoment moment);
}

class HunterVoices {
  HunterVoices({math.Random? random});
  static const double secondsShown = 2.5;
  void hear(GameEvent event, {required double at});
  String? lineOf(HunterProfile hunter, {required double at});
  void clear();
}

class LineRenderer {
  void render(Canvas canvas, Size size, GameWorld world, CameraView camera,
      HunterVoices voices, double time);
}
```

The lines, exactly:

| | heardSomething | sawSomething | chaseBegan | lostSight | gaveUp | cameRound |
| --- | --- | --- | --- | --- | --- | --- |
| Dr Grimsby | Is somebody there? / I heard that. | You there. Stand still. / Who is that boy? | Rice. My office. / Do not run from me, boy. | He cannot have gone far. / Now where has he got to? | He will keep until morning. / Very well. Later, then. | Somebody will answer for that. / That was a ball. Indoors. |
| Mr Stroud | Who’s out of lessons? / What was that? | You, boy! Stay there! / Is that Rice? | Rice! Stop right there! / Come here, lad! | Where’s he gone? / He was just here. | I’ll have him tomorrow. / Back to it, then. | Right. Who threw that? / That’s a detention, that is. |
| Moose | Oi. / What’s that? | Who’s that? / That him? | Rice! / Come here, you. | Where’d he go? / Lost him. | Forget it. / He’s gone. | Ow. / My head. |
| Slink | I heard that, Rice. / Somebody’s creeping about. | Well, well. Who’s that? / I see you. | There you are. / Hold still, Rice. | Clever. Where are you? / He’s hiding. They always hide. | Another time, Rice. / I can wait. | Lucky shot. / You’ll pay for that one. |
| Stub | Lads? Something moved. / Who’s there? I’m not alone! | Lads! I think it’s him! / Oi! You! | He’s here! Over here! / Get him! | He was right here, I swear! / Where’d he go? Lads? | He’s legged it. / I never saw nothing. | Who did that? Not funny! / I’m telling Moose. |

- [ ] **Step 1: Write the failing tests.**
  - `hunter_lines_test.dart`: `'every hunter has two lines for every moment'` (for each profile and moment, `of` returns two distinct non-empty strings no longer than 32 characters); `'only what a hunter does has a moment'` (`HunterMoment.of(GameEventType.footstep)` is null, `of(GameEventType.chaseBegan)` is `chaseBegan`).
  - `hunter_voices_test.dart`: `'a hunter says a line for two and a half seconds'` (`lineOf` is non-null at 0 and 2.4, null at 2.6); `'a newer line replaces the one he was saying'`; `'he never says the same line twice running'` (twenty `heardSomething` events for one hunter, each three seconds after the last: no two consecutive lines are equal); `'an event about nobody says nothing'` (a `noticed` event leaves every `lineOf` null); `'clearing silences everybody'`.
  - `line_renderer_test.dart`, following the pattern of the other renderer tests and `helpers/rendered_pixels.dart`: `'a line is drawn over a hunter in view'` (pixels differ from an empty render near his projected column, above the horizon line of his head); `'nothing is drawn for a hunter the player is not aware of'`; `'nothing is drawn while nobody speaks'` (the canvas is untouched); `'a hunter in earshot behind the player is quoted at the edge on his side'`.
- [ ] **Step 2: Run them** and see them fail.
- [ ] **Step 3: Implement.** `HunterVoices` picks at random among the lines other than the last it gave for that hunter and moment. `LineRenderer` lays a line out once when it first appears and keeps the `TextPainter` until the line changes, so a frame with a line costs one paint and a frame without one costs nothing. Text style: `GameText.pixel(GamePalette.chalk, shadow: true)` or the nearest light colour the palette has. A line is centred on the hunter's projected column, just above where his alert mark is drawn, and kept inside the screen by eight pixels. A hunter who is not in front of the camera is quoted at the left or right edge, at half height, by the sign of `world.player.bearingOf(hunter.position - player.position)`.
- [ ] **Step 4: Wire it in** `neon_protocol_game.dart`: feed each event from `takeEvents` to `voices.hear(event, at: world.elapsed)`, render after the sprites and before the screen effects, and `clear()` whenever a world starts or restarts.
- [ ] **Step 5: Run** the feature suite and the analyzer.

---

### Task 3: Footsteps with direction

**Files:**
- Modify: `domain/simulation/game_event.dart`, `domain/simulation/game_world.dart`, `presentation/engine/audio/game_sound.dart`, `presentation/engine/audio/game_audio.dart`, `presentation/engine/neon_protocol_game.dart`, `test/.../helpers/fake_sound_player.dart`
- Test: `domain/game_world_test.dart`, the `GameAudio` and `FlameSoundPlayer` test files

**Interfaces:**
- Consumes: `GameEvent.hunter` on `footstep` (Task 1); `Player.bearingOf(Vector2)`.
- Produces:
  - `GameEventType.ownFootstep`.
  - `SoundPlayer.play(GameSound sound, double volume, {double balance = 0, double rate = 1})`.
  - `GameAudio.onEvent(GameEvent event, {Vector2? heardFrom, double bearing = 0})`.
  - `PlayedSound` in the fake becomes `({GameSound sound, double volume, double balance, double rate})`.

Values: balance is `math.sin(bearing) * 0.8`, and 0 for a sound within half a cell of the listener. Footstep rates: Dr Grimsby 0.8, Moose 0.75, Mr Stroud 1.0, Stub 1.12, Slink 1.25. `ownFootstep` plays `GameSound.footstep` at half loudness, balance 0, rate 1. The footstep pool grows from two players to four.

- [ ] **Step 1: Write the failing world tests**, group `'footsteps'`: `'the player's own are heard walking and running, never creeping'` (walk two cells: at least two `ownFootstep`; creep two cells: none); `'the three nearest hunters in earshot are heard, and no others'` (four walking hunters within seven cells and one beyond: footsteps carry only the three nearest profiles). Update the existing test that expects only the nearest.
- [ ] **Step 2: Write the failing audio tests**: `'a sound to the right is heard on the right'` (`onEvent` with `bearing: math.pi / 2` plays with balance 0.8; `-math.pi / 2` gives -0.8; `0` and `math.pi` give 0 within 1e-9); `'a sound where the listener stands is in the middle'`; `'each hunter steps at his own pitch'` (a `footstep` for each profile plays at the rate above); `'the player's own step is quieter and in the middle'`; `'a player that refuses balance or rate still plays'` (in the `FlameSoundPlayer` test, with the fake audio platform made to throw on those two calls, the play still starts and nothing escapes).
- [ ] **Step 3: Run them** and see them fail.
- [ ] **Step 4: Implement** the world side: emit `ownFootstep` each time the player crosses a stride while walking or running; replace "nearest only" with the three nearest within `_hearingRange`.
- [ ] **Step 5: Implement** the audio side. `_Voice` sets balance and rate before resuming, each guarded so that a refusal is ignored. In `neon_protocol_game.dart` pass `bearing: player.bearingOf(event.position - player.position)`.
- [ ] **Step 6: Run** the feature suite and the analyzer.

---

### Task 4: Patrol rounds

**Files:**
- Modify: `domain/entities/level_definition.dart`, `domain/simulation/hunter.dart`, `domain/simulation/hunter_brain.dart`, `domain/simulation/level_population.dart`, `domain/simulation/game_world.dart`, `data/levels/school.dart`
- Test: `domain/hunter_brain_test.dart`, `data/campaign_test.dart`

**Interfaces:**
- Produces:

```dart
typedef Cell = ({int x, int y});
typedef Round = List<Cell>;

// LevelDefinition
final Map<HunterProfile, List<Round>> rounds;   // default const {}

// Hunter
Hunter({required profile, required position, required grid, Round round = const []});
final Round round;
int nextStop = 0;
bool isOffRound = false;

// LevelPopulation
LevelPopulation(LevelGrid grid, {Map<HunterProfile, List<Round>> rounds = const {}, math.Random? random});
```

Behaviour: `_startPatrol` on a hunter with a round heads for `round[nextStop]` and then advances `nextStop`, wrapping. Searching, chasing, being stunned and `sendBack` set `isOffRound`; the next `_startPatrol` then first sets `nextStop` to the stop nearest him in a straight line and clears the flag. A hunter with an empty round picks a cell of his `beat` as today. `LevelPopulation` picks one of a hunter's rounds with the world's `Random`.

The school's rounds:

| Hunter | Round A | Round B |
| --- | --- | --- |
| `grimsby` | (14,20) (10,21) (5,15) (10,14) | (14,20) (10,19) (15,15) (21,16) |
| `stroud` | (22,13) (21,10) (22,5) (19,14) | (22,13) (3,14) (4,8) (12,16) |
| `moose` | (23,34) (19,35) (15,31) (22,30) | (23,34) (27,29) (10,25) (9,28) |
| `slink` | (31,8) (30,4) (27,7) (31,13) | (31,8) (33,2) (31,4) (34,10) |
| `stub` | (11,30) (3,28) (10,34) (16,29) | (11,30) (20,25) (28,21) (27,14) |

These were read off the map by eye. The test below is the authority: move any stop that fails it to the nearest open cell that keeps the round's purpose (the spec's table says what each round is for).

- [ ] **Step 1: Write the failing tests.**
  - `hunter_brain_test.dart`, group `'a hunter with a round'`: `'visits its stops in order, for ever'` (a three-stop round in `openField`; record the cell he rests in each time he enters `waiting`; the first seven are stops 0,1,2,0,1,2,0); `'rests at each stop'`; `'rejoins at the nearest stop after a chase'` (set him chasing far from stop 0 and near stop 2, let him give up: the next stop he rests at is 2); `'rejoins after being sent back'`; `'without one, wanders as before'` (an existing wander test still passes untouched).
  - `campaign_test.dart`: `'every hunter in the school has two rounds'`; `'every stop is open floor that its hunter can walk to'` (for each stop, `grid.blocks` is false, the cell has no door, and a `FlowField(grid, passesDoors: true)` rebuilt at the hunter's spawn has `distanceAt(x, y) >= 0`); `'each round has three to five stops'`; `'a world picks one of the rounds'` (with a seeded `Random`, each hunter's `round` is one of his two).
- [ ] **Step 2: Run them** and see them fail.
- [ ] **Step 3: Implement** the types, the brain's behaviour and the population's choice.
- [ ] **Step 4: Add the rounds to `school.dart`** and fix any stop the test rejects.
- [ ] **Step 5: Run** the feature suite and the analyzer. Tests that relied on a school hunter wandering are updated to the new behaviour, not deleted.

---

### Task 5: First-sighting remarks and the duty rota

**Files:**
- Create: `domain/simulation/rice_remarks.dart`
- Modify: `domain/simulation/game_world.dart`, `domain/simulation/fixtures.dart`, `domain/entities/level_dressing.dart`, `data/levels/school.dart`, `presentation/engine/art/wall_textures.dart`, `presentation/engine/art/hallway_textures.dart`
- Test: `domain/game_world_test.dart`, `data/school_dressing_test.dart`, the wall-texture test that covers the noticeboard

**Interfaces:**
- Produces:

```dart
// rice_remarks.dart
Message remarkOnSeeing(HunterProfile hunter);
const Message rotaRemark = Message('Rice',
    'Duty rota. Stroud has the staff room or the hall. '
    'Grimsby never goes far from his office.');

// GameWorld
final Set<HunterProfile> met = {};      // carried over a retry
bool hasReadTheRota = false;            // carried over a retry

// level_dressing.dart
WallDecor.rota(<an unused letter>)
```

The remarks, exactly, all spoken by `'Rice'`:

| Hunter | Words |
| --- | --- |
| `grimsby` | The Head. Slow, but he hears a pin drop. |
| `stroud` | Stroud. One blast on that whistle and they all come. |
| `moose` | Moose. Quick over ten yards, and blind as a bat. |
| `slink` | Slink. Keep a wall between us. |
| `stub` | Stub. Small, loud, and never alone for long. |

Rules: Rice meets a hunter when he is within ten cells, `player.bearingOf(toHunter).abs() < 1`, there is a line of sight, and the player is not hiding. The remark shows for three seconds. If a message is still showing, nothing is said and he is not yet met, so the remark waits for the next chance. The rota is read when the wall the player faces within reach (the ray `Fixtures` already casts) is decorated `WallDecor.rota`, under the same rule, for five seconds, once. In the school the noticeboard at wall cell (22, 12), beside the staff room door, becomes the rota. Its texture is the hall noticeboard with `DUTY` across the top in `TinyFont`.

- [ ] **Step 1: Write the failing tests.** In `game_world_test.dart`, group `'what Rice says'`: `'he remarks on a hunter the first time he sees him'`; `'he says it once'`; `'he does not talk over a message that is showing'` (take an errand item, bring a hunter into view while its reply shows: the message is still the reply, and the remark comes after it ends); `'he says nothing about a hunter behind him or behind a wall'`; `'a retry does not have him say it again'`; `'he reads the rota the first time he faces it up close, and once'`. In `school_dressing_test.dart`: `'the rota hangs beside the staff room door'`. In the texture test: `'the rota is the noticeboard with a heading'` (its pixels differ from the plain hall noticeboard's only in the top rows).
- [ ] **Step 2: Run them** and see them fail.
- [ ] **Step 3: Implement** the remarks, the two rules in the world's step (after the hunters have moved), the decor, the school's letter and the texture.
- [ ] **Step 4: Run** the feature suite and the analyzer.

---

### Task 6: The report card in three subjects

**Files:**
- Modify: `domain/entities/report_card.dart`, `domain/simulation/game_world.dart`, `data/repositories/local_game_records_repository.dart`, `presentation/widgets/overlays/level_complete_overlay.dart`
- Test: `domain/report_card_test.dart`, `domain/game_world_test.dart`, `data/local_repositories_test.dart`, `presentation/overlays_test.dart`

**Interfaces:**
- Consumes: the `spotted` event's rule from Task 1 (count where it is emitted).
- Produces:

```dart
class ReportCard {
  const ReportCard({
    required this.seconds, required this.timesCaught, required this.grade,
    this.punctuality, this.conduct, this.stealth, this.comment,
  });
  factory ReportCard.of({
    required double seconds, required double parSeconds,
    required int timesCaught,
    int blowsTaken = 0, int chases = 0, int detentions = 0,
    bool hitATeacher = false, bool soundedTheAlarm = false,
  });
  final Grade? punctuality, conduct, stealth;
  final String? comment;
}

// GameWorld, all carried over a retry as timesCaught is
int blowsTaken = 0;
int chases = 0;
bool hitATeacher = false;
bool soundedTheAlarm = false;
```

Marks, as indexes into `Grade.values` (0 is A+):
- Punctuality: the existing `_slowestFor` table, unchanged.
- Conduct: trouble is `2 * timesCaught + blowsTaken`; 0, 1, 2 give A+, A, B; 3 or 4 give C; 5 or more give D.
- Stealth: `chases` of 0, 1, 2, 3 give A+, A, B, C; 4 or more give D.
- Overall: `((punctuality + conduct + stealth) / 3).round()`.

The comment is the first that fits, exactly:

| When | Comment |
| --- | --- |
| `hitATeacher` | Rice has a strong throwing arm and poor judgement about where to point it. |
| `soundedTheAlarm` | The fire drill was not on the timetable. |
| `detentions >= 2` | Two detentions in one afternoon is a school record. It is not one we display. |
| no chases and no trouble | Rice was not seen all afternoon. Neither was his homework. |
| Stealth is C or D | Rice was seen by everybody, repeatedly. He is not cut out for hide and seek. |
| Conduct is C or D | Rice is asked to settle his differences with St Aldric’s off school grounds. |
| Punctuality is A+ | Rice left the premises faster than he has ever arrived at them. |
| otherwise | Rice must apply himself. Preferably somewhere else. |

- [ ] **Step 1: Write the failing tests.**
  - `report_card_test.dart`: `'a slow run that nobody saw earns an A'` (seconds three times par, nothing else: punctuality D, conduct A+, stealth A+, grade A); `'the top grade needs par as well'` (seconds at par, nothing else: grade A+; seconds at half par: A+; seconds at twice par with nothing else: A); `'a catch costs conduct two and a blow one'` (one catch: B; one blow: A; two catches and a blow: D); `'only chases count against stealth'` (0 to 4 chases give A+, A, B, C, D); `'the comment is the first that fits'` (one case per row of the table, plus a run that fits two rows getting the earlier one). Replace the tests of "one grade off per catch".
  - `game_world_test.dart`: `'counts a blow, a chase, a teacher hit and the alarm'`; `'a glimpse is not a chase'` (suspicion that never reaches 1 leaves `chases` at 0); `'the counts carry over a retry'`.
  - `local_repositories_test.dart`: `'a card keeps its three marks'` (save and read back equal marks); `'a record from before the subjects still loads'` (stored JSON with only `seconds`, `timesCaught`, `grade` reads as a card with that grade and null marks).
  - `overlays_test.dart`: `'the card shows three subjects, the grade, the time and the comment'`; `'an old best is still compared'`.
- [ ] **Step 2: Run them** and see them fail.
- [ ] **Step 3: Implement** the card, the world's counters (`hitATeacher` where a ball stuns a hunter whose `isStaff`; `soundedTheAlarm` in `_soundAlarm`; `blowsTaken` in `_hurt`; `chases` where `spotted` is emitted) and `GameWorld.report`.
- [ ] **Step 4: Implement** the repository's optional marks and the overlay: `Punctuality`, `Conduct`, `Stealth`, `Grade` and `Time` as marks, and the comment as a line under them in `GamePalette.chalk`, above the comparison with the best. A card without marks shows `Time`, `Caught` and `Grade` as today.
- [ ] **Step 5: Run** the feature suite and the analyzer.

---

### Task 7: The whole thing together

- [ ] **Step 1: Run** `flutter test` for the whole project and `flutter analyze` for the whole project. Both clean.
- [ ] **Step 2: Build** `flutter build web --release` and confirm that it succeeds.
- [ ] **Step 3: Read the diff** against the spec, section by section, and list anything missing or different.
