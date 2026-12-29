# Bunk: tell the player what the hunters know

Date: 2026-12-24
Status: Approved in conversation ("Run with it"), then built without further questions at the developer's request. Calls marked "my call" were made by the assistant, not the developer.

## Intent

Bunk already simulates gradual suspicion, noise, hiding, cover, a chase and five hunters with their own stats and punishments. The research in `reports/Stealth game lessons for Neon Protocol.md` found that the best stealth games differ from Bunk less in what they simulate than in what they tell the player. This work surfaces what the simulation already knows, so that a player can plan a route instead of reacting to one.

Two of the report's seven "do first" items were built while the research ran (the fire alarm and extinguisher, and an end card worded for whoever ended the level), so five pieces remain.

## Goals

1. **Cues.** A sound for being noticed, a sting when a chase starts, and a sound when the last pursuer gives up.
2. **Hunter lines.** A short written line over a hunter's head whenever his state changes, in his own manner.
3. **Report card.** Three subject marks (Punctuality, Conduct, Stealth), an overall grade that is their average, and a teacher's comment that reacts to the run.
4. **Patrol rounds.** Each hunter walks a fixed, learnable round instead of wandering.
5. **Footsteps and writing.** Rice's own steps are heard; every hunter in earshot is heard, placed left or right, each with his own pitch; Rice remarks on each hunter the first time he sees him; a duty rota on the corridor noticeboard hints at the rounds.

## Non-goals

Light as a detection input, hearing routed through doorways, a deeper search after a lost chase, new sprite frames, music, difficulty options, a preview of the alarm's reach, a separate indoor ambience, new levels, recorded voices, and any new package. Audio stays on `flame_audio` and `audioplayers`.

## Anti-goals

- A line or cue that repeats until it grates, or fires so often that it stops meaning anything.
- A card that punishes a glimpse. Only a full chase counts against Stealth.
- Rounds so tight that a route is unbeatable, or so varied that nothing can be learned.
- Sound that the game depends on. Every cue has a visual twin already (the status plate, the awareness arcs, the mark over a hunter's head), and audio keeps failing silently.
- Text layout or audio players that cost frames on the web build.

## Constraints

- The feature's layers stay as they are: `domain/` has no Flutter imports, `presentation/` reads the world and never changes it.
- Nearly every file has a test beside it under `test/features/neon_protocol/`. New behaviour is written test-first, and the existing suite keeps passing.
- Code reads like a book, with comments only for a surprising why (the developer's standing rule).
- New sounds are made by `tool/fetch_game_audio.sh` out of tones and noise, as the alarm bell is, and are listed in `assets/audio/neon_protocol/CREDITS.md`.
- A saved best from before this change still loads.
- The reduced-motion setting, touch controls and keyboard play are unaffected.

## Approaches

The five pieces all need to hear the same thing: which hunter changed his mind, and why.

- **A. One event carries who and why (chosen, my call).** `GameEvent` gains the hunter it is about, and the world emits one event per change of mind (heard something, saw something, began chasing, lost sight, gave up, came round). Cues, lines and the card's counters all read that one stream. It costs one new field on an existing class and keeps every consumer out of the hunters' internals.
- **B. Each consumer watches the world every frame.** The awareness arcs already work this way. It needs no new events, but three consumers would each re-derive "what just changed" and could disagree.
- **C. A speech system inside the simulation.** It would own lines, timing and repetition in `domain/`. That puts presentation text and timers where the tests for hunter behaviour live, for no gain.

For where a line appears: over the hunter's head in the view (chosen, my call), because it ties the words to the man who said them; the message plate was rejected because it holds one message and Rice's own remarks would fight for it; icons alone were rejected because they cannot say why.

For the grade: the average of three subjects (chosen by the developer) over stealth alone setting it.

## Design

### 1. Hunter events

`GameEvent` gains an optional `hunter` (a `HunterProfile`). The world emits, once per change:

| Event | When |
| --- | --- |
| `heardSomething` | he starts to search because of a noise, having been calm |
| `sawSomething` | he starts to search because he made Rice out (suspicion reached 0.4), having been calm |
| `chaseBegan` (exists) | he starts to chase |
| `lostSight` | a chase or search ends in looking around |
| `gaveUp` | he goes back to his round after being alert |
| `cameRound` | a stun ends |

`suspicionRaised` is replaced by `heardSomething` and `sawSomething`. Three world-level events carry no hunter: `noticed` (somebody became alert when nobody was), `spotted` (somebody began to chase when nobody was chasing) and `allClear` (nobody is alert any more, after at least one chase since the last all-clear).

### 2. Cues

`noticed`, `spotted` and `allClear` each play one new sound at full volume wherever the hunter is: `noticed.wav` (two soft rising notes), `spotted.wav` (a short hard sting, under the existing shout) and `all_clear.wav` (two falling notes, relaxed). A lure counts as being noticed: the cue confirms it worked. No cue plays twice within two seconds.

### 3. Hunter lines

Each hunter has two or three lines for each of the six events above. A line is one fact, short enough to read at a glance. The manner of each:

| Hunter | Manner | Example on hearing something |
| --- | --- | --- |
| Dr Grimsby | quiet, formal, never hurried | "Is somebody there?" |
| Mr Stroud | brisk games master | "Who's out of lessons?" |
| Moose | blunt, few words | "Oi." |
| Slink | sly, pleased with himself | "I heard that, Rice." |
| Stub | loud, keen to tell the others | "Lads? Something moved." |

The line appears over his head for about two and a half seconds, in the game's pixel type with its hard shadow, and only for a hunter the player is aware of (the rule the minimap already uses: within earshot, or in view with a clear line). A hunter out of view but in earshot has his line pinned to the screen edge on his side. One line per hunter at a time; a newer one replaces it. The same line is never chosen twice running for the same hunter and event. The lines live with the rest of the game's text in `presentation/`.

### 4. Report card

| Subject | Counts | A+ | A | B | C | D |
| --- | --- | --- | --- | --- | --- | --- |
| Punctuality | time as a share of par (unchanged) | up to 0.6 | up to 1 | up to 1.5 | up to 2.25 | slower |
| Conduct | trouble: 2 for each catch (a detention is a catch), 1 for each blow taken | 0 | 1 | 2 | 3 or 4 | 5 or more |
| Stealth | chases: each time somebody began to chase when nobody was | 0 | 1 | 2 | 3 | 4 or more |

The overall grade is the three marks averaged and rounded to the nearest, so a slow run that nobody saw earns an A and an A+ needs par as well. The world counts blows and chases beside catches, and all three carry over a retry from a checkpoint, as the clock does.

The card shows the three marks, the overall grade, the time, and one comment in the form tutor's voice. The first of these that fits is used:

| When | Comment |
| --- | --- |
| a teacher was hit with a ball | "Rice has a strong throwing arm and poor judgement about where to point it." |
| the fire alarm was sounded | "The fire drill was not on the timetable." |
| two detentions | "Two detentions in one afternoon is a school record. It is not one we display." |
| no chases and no trouble | "Rice was not seen all afternoon. Neither was his homework." |
| Stealth is C or D | "Rice was seen by everybody, repeatedly. He is not cut out for hide and seek." |
| Conduct is C or D | "Rice is asked to settle his differences with St Aldric's off school grounds." |
| Punctuality is A+ | "Rice left the premises faster than he has ever arrived at them." |
| otherwise | "Rice must apply himself. Preferably somewhere else." |

A best is still the better overall grade, then the shorter time. The saved record gains the three marks; a record saved before this change loads with its grade and time and shows no subject marks.

### 5. Patrol rounds

A level may give a hunter rounds: each a list of cells he visits in order, for ever. At each stop he rests as he does today (standing, swaying his gaze), then walks on at his strolling pace. One of his rounds is picked when the world is made, so an attempt is learnable and two attempts can differ. After anything that takes him off it (a search, a chase, a stun, a detention) he rejoins at the nearest stop. A hunter with no round wanders as before, which keeps the test levels as they are.

The school gives each hunter two rounds of three to five stops. Who goes where follows who he is (exact cells are the builder's, checked by a test that every stop is open floor that he can reach):

| Hunter | Round A | Round B |
| --- | --- | --- |
| Dr Grimsby | his office, the south corridor, the west half of the main corridor | his office, the main corridor, the door of Room 2 |
| Mr Stroud | the east end of the main corridor and the staff room | the length of the main corridor and the assembly hall |
| Moose | round the hedges by the front gate | between the gate and the building's south door |
| Slink | round the climbing frames | between the playground and the caretaker's shed |
| Stub | round the west of the front yard | up from the yard to the playground door |

Each guarded place (the staff room, the shed, the gate) is on only one of its hunter's two rounds, and every round has a stretch that walks away from it.

### 6. Footsteps with direction

- The world emits a footstep for Rice on each stride while he walks or runs, and none while he creeps. It plays quieter than a hunter's and in the middle.
- It emits footsteps for the three nearest hunters in earshot, where today only the nearest is heard.
- Every sound that has a place (footsteps, doors, bounces, whistles, shouts, blows) is placed left or right by its bearing from where Rice faces, and still fades with distance. A sound dead ahead or behind is in the middle.
- Each hunter's step has its own pitch: Dr Grimsby and Moose low, Mr Stroud as recorded, Stub a little higher, Slink highest. Their pace already differs with their speed.
- `SoundPlayer.play` gains a balance and a rate. The footstep keeps a pool of four players. A browser that refuses either setting is ignored, as every audio failure is.

### 7. Remarks and the rota

- The first time in a level that Rice has a hunter in view with a clear line within ten cells, he says one line about him on the message plate for three seconds. Each line carries one useful fact. It never interrupts a message that is still showing, and it is not said again after a retry.

| Hunter | Rice says |
| --- | --- |
| Dr Grimsby | "The Head. Slow, but he hears a pin drop." |
| Mr Stroud | "Stroud. One blast on that whistle and they all come." |
| Moose | "Moose. Quick over ten yards, and blind as a bat." |
| Slink | "Slink. Keep a wall between us." |
| Stub | "Stub. Small, loud, and never alone for long." |

- The main corridor's noticeboard is headed "DUTY" in the tiny sign type. The first time Rice stands facing it within reach, he reads it out on the plate: "Duty rota. Stroud has the staff room or the hall. Grimsby never goes far from his office."

## Left to the builder

- Exact cells of every round, the pitch values, the tones of the three cues, and the pixel layout of a line and of the card.
- Whether a line is drawn by the engine or as a widget over it, so long as it costs nothing while no line shows.
- The remaining lines for each hunter, in the manner above.
- The order of work. Suggested: events, cues, lines, footsteps, rounds, remarks and rota, report card.

## As built

The build changed these points of the design. Where this section and the text above disagree, this section is what the code does.

- **Events.** The school-wide event for a chase beginning is `chased` (sound `chased.wav`), not `spotted`, which already meant "made out at 0.4" on the HUD. A step that would tell both `noticed` and `chased` tells only `chased`. Changes of mind are compared once per step, in `domain/simulation/changes_of_mind.dart`, so a state a hunter only passes through inside a step is never told, and a rival dragging Rice out of a locker announces his chase like any other. A step in which a detention is given tells nothing and clears any whistle or shout still waiting to be heard.
- **Lines.** Lines that would overlap are stacked. A line at the screen edge keeps the side it first appeared on. The lines for coming round are true of a ball or an extinguisher: Dr Grimsby's second is "I shall remember that, Rice.", Mr Stroud's first is "Right. Who did that?" and Slink's first is "Lucky, Rice. Very lucky."
- **Footsteps.** Browsers keep a sound's pitch when its speed changes, so pitch comes from pre-pitched files, not a playback rate: `footstep_low.wav` (0.78) for Dr Grimsby and Moose together, `footstep_stub.wav` (1.12), `footstep_slink.wav` (1.25), and the original for Mr Stroud and Rice. The three hunters heard are the three nearest who moved. Balance grows from nothing at the listener to its full 0.8 one cell away. There are 23 audio players, up from 17.
- **Report card.** A blow counts against Conduct only if Rice walked away from it: the blows of a beating are part of that catch, so a beating costs what any catch costs. A pursuit is one chase from its start to the all-clear, however often the chaser loses and finds him. The detentions in the comment are counted over the whole level, across retries.
- **Rounds.** Mr Stroud's round B is `(22,13) (12,16) (3,14) (6,13)`: the length of the main corridor, never the assembly hall, where the player starts. The rota says "Stroud has the staff room or the corridor." A retry keeps each hunter's round.
- **Rota.** Its dressing letter is `U`. The same wall is seen from the staff room, so that face has a matching texture.

Left for the developer to decide: moving the report's counts and what Rice has noticed out of `game_world.dart` into small objects of their own; the level-complete title "Not seen" over a card that says he was seen (only possible with more than one level); a best saved under the old marking keeps its old grade; a line for a hunter ahead but behind a wall is drawn at his position, not at the screen edge; a detention by bumping into a teacher counts no chase.

## After the play-test

A play-tester's report (`reports/Bunk playtest.md`) led to these changes on 2026-12-25. They supersede the text above where the two disagree.

- **Report card.** Being caught on purpose was the quickest route to a good grade. Conduct now counts behaviour only: one for each blow he walked away from, each fire alarm sounded and each teacher hit with a ball. Every catch takes one grade off the overall, after the three marks are averaged, and never below D. The card shows a line of counts (caught, chased, blows) under the marks. A retry without a checkpoint still starts the card afresh, since the player can always start over.
- **Hunters who never saw him.** A hunter remembers whether he has made Rice out since he became alert. Only then does he tell `lostSight` and `gaveUp`; otherwise he goes back to his round with a new `foundNothing`, which has its own lines. Every moment but coming round now has three lines for each hunter.
- **Only the boys shout** when a chase begins. The staff are silent; the `chased` cue marks the moment.
- **Lines.** They keep out of everything the HUD draws (read from the HUD's own laid-out areas), are never drawn through a wall, and carry the speaker's name whenever they are not over his head. A hunter out of view is quoted at the edge on his side; the side is held only for one nearly dead behind.
- **Rice's remarks.** He remarks only on a hunter within the screen's view (half a radian either side) who is calm.
- **The rota.** Reading it is something the player does (`Interaction.readRota`, prompt "Read the rota"), as often as he likes, and it tells today's rounds: "Duty rota. Stroud: the staff room. Grimsby: the west corridors." with the words following the round each teacher was given. The board is painted with DUTY and the two names.
- **Smaller things.** A rival standing close no longer keeps the gate shut. The HUD names the place he hid from. Arrow-key turning is capped to the world's step. The controls screen lists crouching and cover and everything the use key does, and the touch button for creeping has a new icon. The end cards scroll on a sideways phone with their buttons always in reach.

Not done, and why: teaching in the assembly hall, the direction Rice faces at the start and where a retry puts him next to a teacher are level design, and another piece of work is refitting the school's map; the game is not linked from the site's pages, which is the developer's call; nobody has listened to the sounds.

## After the second play-test

Changes made on 2026-12-29, and after their review on 2026-12-30. They supersede the text above where the two disagree.

- **Throwing.** Holding the button takes aim and letting go throws. A level throw carries six cells (it came down two cells away before). The arc and the landing are shown, and what each of them would do about it (`BallAnswer`): go and look, only turn to it, come for the thrower, or keep his eyes on the player. It warns when somebody would come past the player, end up in his way or come for him, and when a teacher would be hit. `Z` puts the ball away again. On touch the thumb that holds Throw also turns the view, and the other thumb has a button that puts the ball away.
- **Distraction.** Whoever goes to see about a ball keeps his eyes on it, notices half as quickly and misses quiet steps. `HunterProfile.ballsBelieved` is how many he falls for before he goes to where the last was thrown from: the Head and Slink one, Mr Stroud and Stub two, Moose all of them. Each throw counts, also from the same spot, and its bounces count once.
- **What Rice says.** `GameWorld.distraction` tells whether the way is clear, not yet, or blocked by the one who was drawn. Rice and the HUD both read it, so neither says to go too soon.
- **Being walked into.** Whoever bumps into the player is startled for 0.9 seconds before he can lay hands on him or begin to strike.
- **Feats.** `Feats` names and counts the ways of outsmarting somebody unseen. Being spotted or caught ends a row, and during a chase only having a teacher take somebody off his heels counts. Fooling somebody takes four cells more between the two, and nobody is outdone twice in 25 seconds. The report shows the total, the longest row and a nickname; the Ghost and the Fox were never caught and hit nobody.
- **The five.** `SmallTalk` has them mutter, chat and pass the word. `LevelDefinition.keepers` says who misses what is taken, once he looks at the place and no sooner than five seconds after.
- **The eye.** It comes no nearer than 1.25 cells. A wall that it is then behind is cut away (`castRayPastCut`) with the player's own floor in its place, and furniture and props in front of him fade.
- **The HUD.** `HudLayout` places the plates by the size that they have, so that the forecast, the feats and the prompt keep clear of the message, the map and what is below it.
- **Slow devices.** A long frame is played in several steps, up to a quarter of a second. Low and medium have a budget of pixels (`RenderDetail.mostPixels`).
- **The play-test in the tests.** `test/features/neon_protocol/playtest/` has a player who reads the map and keeps out of sight. Change Stub's `firstStops` or what a ball does, and it says whether the opening is still fair.
