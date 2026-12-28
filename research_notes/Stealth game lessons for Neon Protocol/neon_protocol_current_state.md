# Neon Protocol ("Bunk"): current state of the game

Source: read-only survey of the working tree on `feat/neon_protocol` (committed code plus a large uncommitted change set, see section 9). Nothing was run; everything below is read from code. Paths are relative to `lib/features/neon_protocol/` unless they start with `assets/` or `test/`. Distances are in map cells (one wall = 1 cell), speeds in cells per second.

Two corrections to the working assumption:

- The in-game title is **"Bunk"** (`presentation/game_title.dart:1`); "neon_protocol" is only the folder and route name. Nothing in it is neon or sci-fi.
- It is **not first-person**. It is a raycast (Wolfenstein-style) world seen from a **third-person over-the-shoulder camera** 2.3 cells behind, 0.4 to the right, that pulls in and climbs near walls (`domain/simulation/shoulder_eye.dart:15-37`). The view is first-person only while hiding and behind the main menu (`presentation/engine/neon_protocol_game.dart:203-226`).

## 1. Core loop, win and lose

- **One level exists.** `data/levels/campaign.dart:4` is `[school]`; a test asserts "the whole school is one level". The controller supports multi-level campaigns (`nextLevel`, `campaignComplete`), but there is nothing to advance to.
- Level "Last Period" (`data/levels/school.dart:10-84`): a hand-authored 38 x 36 ASCII map. School building in the north-west (assembly hall, library, staff room, Room 1, Room 2, Head's office, two corridors), playground to the east with the caretaker's shed, front yard along the south with the gate.
- **Goal:** complete two "errands" by walking over pickups (reach 0.6): the phone in the staff room, then the gate key in the caretaker's shed. That "opens" the exit; step on the gate tile to win (`domain/simulation/game_world.dart:112-116, 395-408, 436-449`). Errands can be done in either order.
- **Lose:** a non-stunned hunter gets within 0.6 cells with line of sight, or reaches the entrance of a hiding place he saw you enter (`hunter_brain.dart:60-67`). Being fully recognised does not end the level; he has to physically catch you.
- **Checkpoint:** set each time an errand item is taken. "Try again" restores position, items and balls, keeps the clock and catch count, and resets all hunters to their spawns; "Start over" restarts (`game_world.dart:51-59`, `checkpoint.dart`).
- Par time is 180 s (`school.dart:46`).

## 2. Player verbs

- **Three paces** (`domain/simulation/player.dart:8-12`): creep 1.3 (silent, 0.55x visibility), walk 2.5 (heard 2.5 cells, 1x), run 4.4 forward only (heard 7 cells, 1.5x visibility). No crouch, lean, cover-stick, climb or jump.
- **Hide** (E) in lockers (18 on the map), bushes (6) and playhouses (2). While hidden the player cannot be seen, cannot throw or pick up, and looks out through slats with the view limited to +/-0.6 rad (`player.dart:38, 93-108`, `rendering/hiding_view.dart`).
- **Throw a ball** (left click): carry at most 3, start with 0, 7 lie around the map. Thrown at 14 cells/s up to 12 cells with gravity, bounces and aim assist onto hunters (`thrown_ball.dart:26-34`, `shoulder_eye.dart:40-51`). A bounce is a noise of loudness 8 (distraction); a direct hit **stuns for 4 s and wipes what the hunter knew** (`game_world.dart:274-309`, `hunter_brain.dart:28, 70-74`). Balls come to rest and can be picked up again.
- **Doors** (9): open over 0.5 s, stay open 4 s, close by themselves. Opening makes noise 4 unless creeping; hunters open doors too (`door.dart:6-8`, `game_world.dart:224-227`).
- **Fire alarm and fire extinguisher** exist in the simulation: the alarm makes a noise of loudness 60 at the player's position and runs sprinklers for 20 s that halve hunter sight range and player footstep loudness indoors; the extinguisher leaves a powder cloud (radius 1.3, 8 s) that blocks sight and stuns hunters inside it (`game_world.dart:237-272`, `haze.dart`). **Neither is placed on the school map** (no `A`/`E` tiles; only a decorative "fire point" wall texture), and no renderer draws the cloud or the water. Effectively unreachable today.
- No takedowns, no carrying or hiding bodies, no lock-picking, no disguises, no inventory beyond errand items and balls. `PickupType` also lists radio, frontDoorKey and boltCutters, unused by the level.

## 3. Hunter AI

- **Five named hunters, one of each**, all in the level (`domain/entities/hunter_profile.dart:4-51`):

| Hunter | Role | Sight range | Cone half-angle | Watchfulness | Hearing | Stroll / search / chase | Special |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Dr Grimsby | staff | 9 | 1.3 rad (about 150 degree cone) | 1.3 | 1.5 | 0.9 / 1.4 / 2.2 | patrol radius 5 (others 11) |
| Mr Stroud | staff | 9 | 0.92 rad (about 106 degree cone) | 1 | 1 | 1.7 / 2.9 / 3.9 | blows a whistle to call the others |
| Moose | rival, cricket bat | 6 | 0.92 | 0.8 | 0.8 | 1.2 / 3.4 / 4.1 | fastest chaser |
| Slink | rival, slingshot | 15 | 0.92 | 1.2 | 1 | 1.8 / 2.8 / 3.7 | long sight |
| Stub | rival, belt | 7 | 0.92 | 1 | 1.2 | 1.6 / 2.6 / 3.5 | shouts to call the others |

  Every chase speed is below the player's run (4.4) by design. Weapons are story only; nobody attacks at range.
- **States** (`hunter.dart:8-15`, `hunter_brain.dart:144-170`): waiting (rest 1.2-3 s, head sways), patrolling (walks to a random cell 3 to patrolRange steps from his spawn; no authored routes), searching, lookingAround (4 s), chasing, stunned (4 s).
- **Sight** (`hunter_brain.dart:81-107`): distance within range, inside the cone, grid line of sight, not through powder. **Light and shadow play no part**, nor does the player's facing or cover height.
- **Detection is gradual.** Suspicion 0 to 1 per hunter; time to full is `0.7 + 0.2 x distance` seconds, scaled by watchfulness and pace visibility (at 5 cells: about 1.7 s walking, 3.1 s creeping, 1.1 s running). It decays at 0.2 per second when unseen. At 0.4 ("curiosity") he comes over at stroll speed while facing you; at 1.0 he chases, running straight at you.
- **Hearing** (`hunter_brain.dart:118-125`): a noise reaches a hunter if straight-line distance <= loudness x hearing. **Walls do not muffle it.** He walks to the noise at search speed, looks around 4 s, resumes patrol.
- **Losing the player:** a chaser who loses sight goes to the last seen cell, looks around 4 s, then patrols. There is no room-by-room search, no checking of hiding places (unless he saw you get in), no lasting heightened alert, and no memory between events.
- **Coordination:** only Stroud and Stub call the others, once per alert, as a noise of loudness 16 at the player's position (`game_world.dart:365-377`). No conversations, idle chatter, or noticing of open doors, missing items or stunned colleagues.
- **Barks:** audio only and generic: a whistle (staff caller), a "hey" shout (rival caller, and anyone starting a chase). No spoken or written hunter lines.
- Pathfinding is a BFS flow field per hunter, 4-neighbour (`flow_field.dart`).

## 4. Feedback and readability

- HUD (`presentation/controllers/hud_state.dart`, `presentation/widgets/hud/game_hud.dart`): objective plate with area name and stopwatch; a "radio" plate for lines of dialogue; inventory slots for phone and key; ball count with 3 pips; a **noise meter** (shoe icon plus 4 bars: creep 0, walk 2, run 4 in red; `game_hud.dart:473-526`); an interaction prompt by the crosshair.
- **Detection plate** under the minimap (`game_hud.dart:530-568`): "Noticed?" with a 6-step bar, "Spotted!", "Run!", and "Hidden" while in a hiding place.
- **Screen effects** (`rendering/screen_effects.dart`): a vignette that darkens with the highest suspicion, and **one directional arc per suspicious hunter** around screen centre, widening and turning amber to red as his suspicion rises (the same idea as modern awareness indicators). Plus an aim dot.
- In the world: a yellow "!" over any alert hunter, stars over a stunned one, a glow under pickups, a green lit sign on the open exit.
- **Minimap** (`rendering/minimap_renderer.dart`): 9 cells each way, fog of war revealed within 6 cells, hiding places in blue, doors amber, exit green once open, errand items once explored. Hunters appear as red facing-arrows only if within 7 cells or in the player's view with line of sight. No vision cones are drawn anywhere. Toggle with M.

## 5. Story and tone

- Player: **Rice**, a schoolboy. Hunters: two staff (headmaster-type Dr Grimsby, Mr Stroud with a whistle and a confiscation habit) and three boys from rival school St Aldric's. Tone: dry, British, comic school caper; consequences are detention or a beating, nothing darker.
- Menu premise (`widgets/overlays/main_menu_overlay.dart:20-21`): "Three boys with a score to settle and two teachers with a list. Get out of school before any of them sees you."
- Briefing (`school.dart:12-18`): "Three boys from St Aldric's have come to your school to settle a score: Moose with a cricket bat, Slink with a slingshot, Stub with his belt round his fist. ... Mr Stroud has your phone in the staff room. The gate key hangs in the caretaker's shed. Get both, get out, and let nobody see you."
- In-level lines, all spoken by Rice: "Got it. Eleven missed calls from Mum. One thing at a time."; "That's the gate key. Sorry, Mr Okafor. You'll get it back."; on a ball hit "Sorry, sir!" (staff) or "Have that, Moose."; on the alarm "Fire drill. Everybody out."
- Caught (`widgets/overlays/caught_overlay.dart`): title "Detention" or "They got you"; "Dr Grimsby has you by the collar, and your name is already on the list."; followed by a fixed tip paragraph.
- Ending (`school.dart:39-43`): "The gate clicks shut behind you and the street is empty. ... You will be back tomorrow. So will they."
- Environmental storytelling lives in the textures: Stroud's rules and confiscation shelf, Grimsby's portrait, a trophy cabinet with a gap, Mr Okafor's key hooks with one empty. There are no cutscenes, no character arcs, no readable notes, no reason given for the feud.

## 6. Art and animation

- **Environment is procedural pixel art painted in code at load**: 64 px wall textures with per-room variants and painted-on decor (28 wall decor kinds), ground and ceiling textures, 11 prop kinds (bench, bin, backpack, books, wet-floor sign, mop bucket, swivel chair, reading table, pupil desk, plant, tree), items, and a sky panorama (`presentation/engine/art/`, e.g. `pixel_painter.dart`, `hallway_textures.dart`, `prop_sprites.dart`).
- **Characters are pre-drawn PNG walk sheets**, not pixel art: smooth cartoon figures with thick outlines (30 files in `assets/images/neon_protocol/`, 6 characters x 5 views, mirrored to give 8 directions). Each sheet has **4 standing and 8 walking frames only** (`art/hunter_sprites.dart:7-25`).
- No animation exists for running, creeping, throwing, being hit, catching, hiding or looking around. These are faked: a throw stretches the sprite, a stun squashes and sways it under stars, a chase is the walk cycle played faster (`rendering/level_sprites.dart:134-193`). There is no catch animation; the screen cuts to the overlay.
- **Lighting is baked and cosmetic**: afternoon sun direction, cast wall shadows, sun patches through windows, 24 ceiling strip lights with pools, indoor shade, distance fog (36 cells outdoors, 24 indoors) (`rendering/daylight.dart`, `floor_light.dart`, `ceiling_lamp_renderer.dart`, `distance_fog.dart`). Time of day is fixed.
- UI palette: charcoal, chalk cream, amber "pencil", alarm red, exit green; a custom pixel font "BunkPixel" (`art/game_palette.dart:9-17`).

## 7. Audio

- 15 CC0 sound files (`assets/audio/neon_protocol/CREDITS.md`): footstep, door, ball throw/bounce/hit/taken, item taken, hide, whistle, shout, alarm bell, spray, caught, escaped, ambience.
- **No music at all.** One ambience loop (park birdsong) plays indoors and out and only stops on pause.
- **Nothing adapts to alert state**: no tension layer, no chase theme, no sting when noticed (`suspicionRaised` and `exitOpened` deliberately map to no sound, `audio/game_sound.dart:28-44`).
- Positional audio is distance-only: volume halves at 6 cells; **no stereo panning** and no occlusion (`audio/game_audio.dart:36, 69-74`). Only the nearest hunter's footsteps are played, as a proximity cue. The player's own footsteps make no sound.

## 8. Meta

- **Report card** (`domain/entities/report_card.dart:26-43`): grade from time against par (A+ at <=60 %, A <=100 %, B <=150 %, C <=225 %, else D), minus one grade per catch. Being seen, stunning people or setting off the alarm costs nothing. Best result per level is saved in browser localStorage and shown on the menu and the end screen.
- Settings: look sensitivity, volume, field of view 60-95, graphics auto/low/medium/high, reduced motion. **No difficulty options**, no key rebinding, no separate music/effects volume.
- Controls: WASD or arrows, mouse look with pointer lock, Space or C creep, Shift run, E interact, left click throw, M map, Esc pause; touch has a stick, drag-to-look and creep/run/throw/use/pause buttons (`widgets/overlays/controls_overlay.dart:16-35`).
- Performance: ray count 240/360/640; auto mode drops a level when most of 90 frames are slower than 1/45 s (`rendering/auto_detail.dart`).
- About 14,600 lines of game code and 8,200 lines of tests.

## 9. Uncommitted work

39 files modified, 12 untracked, about +1,280 / -160 lines. It reads as one "make it a chase game with consequences" pass:

- A real **chasing** state with per-hunter chase speeds and patrol ranges. In the committed version, suspicion reaching 1 was itself the catch; now a hunter must reach you.
- **Ball hits stun** (new `ball_hit.wav`, stars and burst sprites); before, balls only distracted.
- **Checkpoints** on errands and a retry flow.
- **Report card, grades, par time and saved records.**
- **Fire alarm, sprinklers and extinguisher** (`haze.dart`, new tiles, textures, two synthesized sounds), not yet placed in the level or drawn.
- The shoulder camera moved into the simulation (`shoulder_eye.dart`) with aim assist for throws.
- Matching test additions. Mr Stroud's spawn moved along the main corridor.

## 10. What a stealth designer would notice (my inference)

Already present and decent: gradual detection with distance and pace, directional awareness arcs, a noise meter, last-known-position search, distinct hunter stats, a distraction-plus-stun tool, hiding places that fail if you were watched, a cohesive tone.

Missing or thin:

1. **One level, about three minutes**, two fetch errands, no difficulty curve or new mechanics introduced over time.
2. **No music and no adaptive audio**; no stinger on detection, no stereo direction, a single outdoor ambience used indoors.
3. **Light and shadow are purely visual.** The game already computes per-cell brightness but detection ignores it.
4. **Sound ignores walls**, and the player cannot see how far a noise will carry.
5. **Hunters have no voices or written barks**, so their state changes are read only from the "!" icon and the HUD; no personality comes through in play despite strong profiles on paper.
6. **Search behaviour is shallow**: go to one point, look around 4 s, forget. No escalation, no persistent alert, no checking lockers, no reaction to stunned colleagues or open doors.
7. **Patrols are random wandering**, not authored, learnable routes, so there is little to observe and plan around; no vision cones on map or floor.
8. **Animation set is walk and idle only**; no catch, throw, alert or search animation.
9. **Getting caught is cheap and unscored beyond one grade**; no ghost or no-stun bonuses, no optional objectives, no alternative routes rewarded.
10. **Story is bookend text only**; the feud has no cause, the hunters never speak, nothing changes mid-level.
11. The most systemic tools (alarm, extinguisher) are built but not in the level.
12. Ball hits are free, reusable 4 s amnesia with aim assist, and every hunter is slower than the player, so pressure may be low. I could not verify feel without playing.

Not determined: how the game actually looks and feels in motion, real difficulty, and frame rate; no design documents for the game were found under `docs/`.
