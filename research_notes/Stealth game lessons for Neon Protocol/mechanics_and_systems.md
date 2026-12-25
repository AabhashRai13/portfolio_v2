# Core mechanics and systems design of the most acclaimed stealth games

Research date: 2026-12-24.

Source quality key: (P) primary designer source or a reported designer talk; (S) secondary analysis or press; (W) community wiki or guide. Game Maker's Toolkit (GMTK, Mark Brown) "School of Stealth" points come from a third-party transcript dataset of the videos, not the videos themselves. Lessons are tagged [Timeless], [Dated] or [Contested] where the evidence supports a call.

Weighting note from the coordinator: the target game is third-person over-the-shoulder (first-person only inside a locker) and already has a gradual per-hunter suspicion meter (investigate at 0.4, chase at 1.0), creep/walk/run with a noise meter, hiding spots, thrown balls that distract or stun, awareness arcs, per-item checkpoints, and a report card graded on time minus catches. It lacks light and shadow, wall-blocked hearing, more than one level, stealth-based scoring and difficulty options. Inferences below are written against that baseline: what to add beyond a basic suspicion meter, how to grade stealth rather than speed, how to deepen a small verb set, and what makes being chased fun.

## 1. Which stealth games are ranked best, and what is each credited with?

### Takeaway
The same dozen names recur across lists: Thief 1-2, Metal Gear Solid 1-3 and V, Splinter Cell: Chaos Theory, Hitman (Blood Money and World of Assassination), Dishonored, Mark of the Ninja, Invisible Inc., Alien: Isolation and Deus Ex. Each is credited with one sharply legible idea (light as cover, readable guard phases, noise judged against ambience, a disguise sandbox, total transparency, a ticking security level, an unscripted hunter) rather than with breadth of features.

### Cited Findings
- PCGamesN's list (updated 29 Dec 2025) orders: Hitman: World of Assassination, MGS Master Collection Vol 1, Deathloop, Metal Gear Solid V, Invisible Inc., Alien: Isolation, Gunpoint, Dishonored, Mark of the Ninja, Commandos 2, Splinter Cell: Chaos Theory, Thief 2 — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- What that list credits each with: Hitman for freedom in how each target is approached; MGS for a radar that shows which guards can spot you; MGSV for fluid stance changes and Reflex Mode slow motion on being spotted; Invisible Inc. for turn-based stealth under time pressure; Alien: Isolation for an unpredictable enemy where noise both helps and hurts; Gunpoint for an alarm that starts a timer; Dishonored for planning plus end-of-mission stats on detections, alarms and kills; Mark of the Ninja for translating light, sound and hiding spots to 2D; Chaos Theory for noise judged against the environment; Thief 2 for light as the core mechanic with no radar or x-ray vision — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- PC Gamer's "best stealth games on PC" (last updated 16 Sep 2022, James Davenport) leads with Deus Ex; the rest of the page could not be retrieved — [PC Gamer](https://www.pcgamer.com/best-stealth-games/) (S)
- OpenCritic's critic-score ranking of PC stealth games puts Metal Gear Solid V: The Phantom Pain first (93), then Sekiro (90) and Mark of the Ninja: Remastered (90) — [OpenCritic](https://opencritic.com/browse/pc/all-time/score/stealth) (S, aggregate)
- Thief's lead programmer Tom Leonard credits its identity to a wide gray zone between safe and detected, rather than a snap between sensed and not sensed — [Game Developer, Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P)
- Mark of the Ninja's lead designer Nels Anderson credits transparency: the player can see what will happen before committing to an action — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- Alien: Isolation is credited with a single unkillable, one-hit-kill hunter that is unscripted, a deliberate reversal of player-empowerment norms — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S, from developer talks)
- Untitled Goose Game inverts stealth: the goal is to attract NPC attention without getting caught, structured by a per-area to-do list; House House say the goose came first and stealth followed from limiting NPC field of view — [Vice interview](https://www.vice.com/en/article/honks-vs-quacks-a-long-chat-with-the-developers-of-untitled-goose-game/) (P); [Wikipedia](https://en.wikipedia.org/wiki/Untitled_Goose_Game) (W)
- Hello Neighbor is the cautionary entry: Metacritic critic score 38 on PC with 17 of 19 reviews negative; critics said the advertised learning AI was far less smart than promised, and that the game leaned on trial and error and clunky physics — [Metacritic](https://legacy.prod.metacritic.com/game/pc/hello-neighbor/critic-reviews) (S); [AV Club](https://www.avclub.com/hello-neighbor-review) (S); [Kotaku](https://kotaku.com/horror-game-hello-neighbor-is-no-fun-1821199311) (S)
- Josh Bycer notes that pure stealth games have largely given way to stealth systems inside broader games — [Game Developer, Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)

### Inferences
- The acclaimed games are remembered for one clearly communicated core rule each. A small game gains more from making one or two rules fully legible than from adding many half-communicated ones.
- Untitled Goose Game and Hello Neighbor are the two closest famous analogues to a playful, domestic-scale hide-and-seek game. The first succeeded with readable NPC thoughts and a to-do list; the second failed on opaque rules and unreliable AI. The contrast is about legibility, not budget.

### Gaps
- No retrievable source for what critics credit Monaco, Heat Signature, Intravenous, Filcher or The Dark Mod with; a search for Tom Francis's Heat Signature failure-design writing returned nothing relevant.
- Gloomwood: search snippets say reviewers describe a ring on the character's finger that glows brighter in light as the visibility indicator, but I could not confirm which outlet said it.
- PC Gamer's and Rock Paper Shotgun's full lists could not be retrieved; no Eurogamer list was found.

## 2. Detection models: light, sound, vision cones, awareness meters

### Takeaway
A single cone feeding a 0-to-1 meter is the genre's baseline. The classics add four things on top: several stacked view shapes with different fill rates (including a short wide one and a rear one), a visibility value that depends on light, movement and exposure, sound that travels along walkable paths through doorways instead of through walls, and awareness that rises after a reaction delay but drains slowly through each lower state. Designers publish the structure freely but almost never their tuning constants.

### Cited Findings
**Thief: The Dark Project (Tom Leonard, lead programmer)**
- Design goals: a broad spectrum of awareness, few inputs that the player can perceive, and discrete outputs so that designers and players can predict results — [Game Developer, Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P) [Timeless]
- Each AI has an ordered set of 3D view cones tied to head direction; each has horizontal and vertical angles, a length, and separate sensitivity to stimuli such as motion and light; only the first cone containing the target is used, and each gives a constant output wherever the target sits within it — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P)
- The article's example has five cones; the fifth is a rear-facing, motion-sensitive cone that gives a sense of being followed — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P)
- Player visibility is one viewer-independent value from 0 to 1 summing lighting, movement and exposure; lighting is weighted toward the light at the floor under the player so the safety cue is predictable — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P) [Timeless]
- Awareness rises through a time filter whose delay depends on the AI's current state (modelling reaction time and forgiveness) and then jumps to the target state; it falls gradually through every intermediate state, like a draining capacitor — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P) [Timeless]
- Sounds carry semantic tags and propagate through level geometry, arriving with attenuated awareness values; guards pass knowledge to peers by speech, with limits so it does not cascade across a level — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P)
- Half-Life's baseline, which Leonard contrasts: check distance, then cone, then raycast (cheapest first); hearing radius is sound volume multiplied by hearing sensitivity; a rule stops AIs seeing the player until the player has seen them — [Leonard 2003](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-) (P)

**Alien: Isolation (Creative Assembly, via Tommy Thompson)**
- Four view cones per character: normal (longest, straight ahead), focussed (narrow, short), peripheral (shorter, much wider), close (very short, very broad); each builds its signal at a different rate, and the player is seen only once a threshold is passed — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S) [Timeless]
- Movement has three noise levels (crouched, walking, running), each with its own radius; louder events trigger hearing far faster; sensor readings decay so the alien forgets — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Short-range ray traces behind the alien stop players trailing directly behind it — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S)
- Light strongly reduces the vision of human enemies but not the alien's, so one level holds hunters with different senses — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Novice difficulty cuts the alien's vision and movement-sound response by over a third — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)

**Splinter Cell: Blacklist (Martin Walsh, lead AI, GDC 2014, via Tommy Thompson)**
- The main view shape is closer to a coffin than a cone: clear forward vision with limited wide peripheral reach at long range; multiple shapes have different thresholds and fill rates; shapes shrink on lower difficulties — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Exposure is counted by raycasting from the guard's eyes to eight bones on the player's skeleton; each stance needs a minimum number of visible bones before the guard recognises the player, so partial cover matters — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Sound distance is the summed path through doorways and chokepoints, not straight-line distance; sounds carry a priority so trivial noises do not override important ones — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S) [Timeless]
- Guards the camera is not looking at hear less well, a fairness rule; a search-result summary of GMTK's episode puts the reduction at half — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S); [GMTK Part 1 transcript, snippet only](https://amara.org/subtitles/4SwBdOk0E4LH/en/1/download/How%20Stealth%20Game%20Guards%20See%20and%20Hear%20%20School%20of%20Stealth%20Part%201.en.txt) (S, not fetched in full)
- Guards remember the state of doors and lights and when it last changed; a recent change prompts investigation, an old one does not — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Guards notice when a member of their group goes missing, and treat it as more significant than an opened door — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Walsh's principle: what matters is what the player thinks a guard should see or hear, not simulation accuracy; enemies should be plausible rather than smart — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S) [Timeless]

**Other models**
- Mark of the Ninja makes light binary (lit or not, no visibility meter); a guard at the very edge of vision catches a glimpse and approaches quickly without going to full alert — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- Dishonored 2 fills an awareness icon while a guard sees the player: half full means suspicious and approaching, full means alerted, then a second meter leads to combat; breaking line of sight at any stage stops escalation — [GMTK School of Stealth Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)
- Metal Gear Solid (1998) uses instant binary detection, which GMTK calls harsh — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S) [Dated]
- Splinter Cell: Chaos Theory shows ambient noise as a mark on the sound meter; staying below it makes the player inaudible; its visibility meter has four sections — [GameSpot first look](https://www.gamespot.com/articles/tom-clancys-splinter-cell-chaos-theory-first-look/1100-6116458) (S); [Giant Bomb](https://www.giantbomb.com/tom-clancys-splinter-cell-chaos-theory/3030-12354/) (W)
- Floor material is a noise variable in Thief-style levels: metal, marble and water are loud; carpet and grass are quiet — [Radiator blog on Randy Smith's talk](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- Youssef Khatib's thesis summary: peripheral vision should react mainly to sudden movement, direct vision to movement and contrast; slower movement means less noise — [Game Developer, Khatib 2014](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play) (S)
- Josh Bycer: the faster detection happens, the less reaction time the player has; instant detection breeds trial and error — [Game Developer, Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)

### Inferences
- What to add beyond a single cone and meter, in rough order of value per effort, all drawn from the findings above:
  1. Path-based hearing through doors (Blacklist), replacing a wall-ignoring radius. On a tile grid this is a breadth-first flood from the noise source.
  2. A second, short and wide "close" shape plus a small rear or touch radius (Thief, Alien: Isolation), so that hugging a hunter's back is not a free win, and a faster fill rate up close than at range.
  3. Movement and exposure as visibility inputs (Thief, Blacklist): standing still or being partly behind cover fills the meter more slowly than running in the open.
  4. Binary light (Mark of the Ninja) rather than an analogue light value: lit tiles and dark tiles, with the player indicator switching between two states. This is the cheapest way to bring light into detection.
  5. Asymmetric meter dynamics (Thief): a short reaction delay before the first rise, and a drain slower than the fill, passing through the investigate band on the way down.
  6. An ambient-noise floor (Chaos Theory): noisy rooms (a music room, a gym, a bell ringing) mask running.
  7. World-state memory (Blacklist): a hunter who notices a door newly open or a ball that was not there investigates.
- The existing investigate-at-0.4 and chase-at-1.0 thresholds match Dishonored 2's half-and-full pattern. The glimpse behaviour in Mark of the Ninja (a quick approach without full alert at the edge of vision) is the natural refinement of the investigate band.
- Hunters with different senses in one level (Alien: Isolation's light-blind alien against light-dependent humans) is a cheap way to get enemy variety from the same code: one hunter type that sees well and hears poorly, another the reverse.
- Fairness rules cost almost nothing and are repeatedly cited: weaker hearing for hunters the camera is not showing, no detection before the player could have seen the hunter, and designer-marked spots the hunter never checks.

### Gaps
- No designer has published tuning numbers (cone angles, ranges, fill times, decay rates) for Thief, Blacklist or Mark of the Ninja in the sources found; Leonard's article explicitly omits them.
- The Dark Mod wiki's pages on light gem values and AI hearing ranges did not surface in search.
- GMTK Part 1 ("How Stealth Game Guards See and Hear") could not be fetched (HTTP 403); only search snippets were available.

## 3. Information and readability

### Takeaway
Designers of the most praised games agree stealth fails when its rules are hidden: the player must see how visible they are, how far a noise carries, what each guard knows and why a guard changed behaviour, ideally before committing to an action. Indicators drawn in the playfield (rings, ghosts, icons over heads, barks) are preferred to abstract meters, small numbers to fine-grained ones, and realistic lighting is now seen as an enemy of readability.

### Cited Findings
- Nels Anderson's first two rules are a transparent stealth system and transparent AI: hidden characters draw black with red highlights and lit ones in full colour; vision limits are drawn; a ring shows how far each noise carries — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk) [Timeless]
- Every noise an enemy can hear is drawn as a spreading ring showing its exact reach; Anderson said "clarity was the point" — [Game Developer interview](https://www.gamedeveloper.com/design/reinventing-stealth-in-2d-with-i-mark-of-the-ninja-i-) (P)
- Mark of the Ninja guards have three clearly distinguishable awareness levels; when a guard's behaviour changes the cause must be immediately visible, for example a ghost marking where the player was last seen — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- Anderson's diagnosis of why stealth feels punishing: the systems are mostly hidden, so players learn their margins only by failing, while the game tells them to be careful — [Game Developer interview](https://www.gamedeveloper.com/design/reinventing-stealth-in-2d-with-i-mark-of-the-ninja-i-) (P)
- Anderson argues constant bumbling undermines the fantasy, so trial-and-error guessing must go — [PC Gamer](https://www.pcgamer.com/stealth-game-design-mark-of-the-ninja/) (P, reported)
- Splinter Cell: Conviction introduced Last Known Position: when the player breaks line of sight with an alerted guard, a silhouette marks where the guard thinks they are, and enemy focus stays on it until the player is seen again — [Wikipedia](https://en.wikipedia.org/wiki/Tom_Clancy%27s_Splinter_Cell:_Conviction) (W); [The Register review](https://www.theregister.co.uk/2010/04/19/games_review_splinter_cell_conviction?page=2) (S)
- GMTK on the same device in Blacklist: the ghost outline makes the guards' search feel fair rather than omniscient — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)
- Metal Gear Solid's radar shows which state guards are in and which can spot you — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S); [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- Guard barks in Blacklist are tiered from vague to specific (naming what was noticed), so the player learns what a guard perceived — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Untitled Goose Game shows what characters are thinking with thought bubbles and icons — [GMTK School of Stealth final part transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=25) (S)
- 2Dark is praised for a UI that turns red when seen and blue when hidden; lack of clarity about cover, detection range and options is listed as a classic stealth mistake — [Game Developer, Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)
- Invisible Inc. cut its alarm from 20-30 levels to 6 levels with 5 inert sub-ticks each, because players could not tell when the next level would matter; tooltips preview the next real threshold; renaming "alarm" to "security level" made it feel less arbitrary — [Game Developer, James Lantz](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-) (P) [Timeless]
- Lantz: random consequences clash with a planning game; consequences should be predictable — [Game Developer, Lantz](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-) (P)
- A Splinter Cell: Chaos Theory director told PC Gamer (23 May 2026) that modern lighting engines make stealth much harder to read, because light and shadow, safe and dangerous, become hard to tell apart — [PC Gamer](https://www.pcgamer.com/games/sim/the-director-of-the-best-splinter-cell-game-reckons-that-modern-lighting-engines-are-making-stealth-games-so-much-harder-to-read/) (P, reported; only the headline and pull quote were retrieved)
- Related coverage attributes the interview to Clint Hocking and adds that Splinter Cell kept a light gauge even with harsh, clear shadows — [GamesRadar](https://www.gamesradar.com/games/splinter-cell/splinter-cell-designer-clint-hocking-says-i-dont-think-i-could-ever-do-better-than-chaos-theory-so-hell-never-return-to-the-stealth-series/) (S, snippet-level; not confirmed from an article body)
- Thief 2 is still praised for working with no radar or x-ray vision, on light and sound alone — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- Randy Smith's framework stresses affordance: if a space does not signal what it allows, players freeze; noise hazards should be well lit so they can be seen — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)

### Inferences
- Stylised pixel art is an advantage for stealth readability: the Chaos Theory director's complaint about realistic lighting and Mark of the Ninja's two-state character art both point to hard-edged, binary lighting.
- The readable minimum is four answers: am I hidden right now, how loud was that, what state is each hunter in and why, and where do they think I am. Suspicion meters, a noise meter and awareness arcs cover the first three in part. The pieces the classics add are a noise ring drawn in the world at its true reach, a last-known-position ghost during a chase, and cause-revealing barks or thought icons ("heard a ball", "saw the door move").
- Third person lets the player character's own sprite carry state, as Mark of the Ninja does: a darkened or tinted sprite for hidden, a posture change for creeping. That removes the need for a separate visibility gauge.
- Small numbers beat fine-grained meters (Invisible Inc.'s six levels, Chaos Theory's four segments, Mark of the Ninja's three awareness states).

### Gaps
- Randy Smith's slides and talk text were behind the GDC Vault login; his views are reported via the Radiator blog and Khatib's summary.
- Nothing retrievable from a primary source on Hitman's Instinct or on the Thief light gem's thresholds.
- The body of the PC Gamer 2026 lighting interview was not retrieved.

## 4. Failure handling and the chase

### Takeaway
The strongest consensus in the literature: instant-fail stealth is bad because it deletes the tense "being hunted" middle state that defines the genre. The best games make detection gradual, local and recoverable, then turn the escape into a second, faster mode of play with its own readable rules (last known position, a search that narrows, a caution phase that lingers). How to stop save-scumming is contested: frequent checkpoints (Anderson), capped rewinds or a finite cost (GMTK), or no reloads and a persistent penalty (Invisible Inc.).

### Cited Findings
**Why the hunted state matters**
- Randy Smith's model, as reported: stealth has three states — undetected (success), hunted (limbo), discovered (failure) — and most play time is spent in the success state; the narrow but non-zero failure threshold is the genre's central aesthetic, so insta-fail removes the best part — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S) [Timeless]
- Smith's consequences: provide a zero-failure path (or the belief that one exists); use level layout to stabilise a failing player; never link two hostile areas directly, which chains one detection into another — put a shadowy buffer between them — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- Thief prolongs the hunted phase: guards in the early games track players over long distances — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- GMTK: instant game over on being spotted (its example is a Spider-Man game) only works if levels are very small or checkpoints frequent; a forced switch to combat (Uncharted 2) pulls players out of the play style they chose — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)

**What makes the chase and escape fun**
- GMTK's ideal: letting players escape, hide and reset alertness creates a second gameplay mode, shifting from slow sneaking to frantic action, then quickly back to sneaking — [GMTK final part transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=25) (S) [Timeless]
- A "ring around the rosie" structure (a loop around a central obstacle) lets a hunted player circle and shake a pursuer — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S) [Timeless]
- Metal Gear Solid's template: breaking line of sight starts an evasion timer; if guards do not find the player before it expires they return to patrol — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)
- MGS phase order is Alert, then Evasion (guards search the last seen position; staying hidden drains the timer), then Caution (routes expand, guards react faster to noise), then normal — [Game8 MGS Delta guide](https://game8.co/games/Metal-Gear-Solid-Delta-Snake-Eater/archives/545740) (W); [Metal Gear Wiki](https://metalgear.fandom.com/wiki/Enemy_status) (W)
- Only a full Alert counts against the player's record; a guard merely noticing (the exclamation mark) and the Caution and Evasion phases do not — [Game8 MGS Delta guide](https://game8.co/games/Metal-Gear-Solid-Delta-Snake-Eater/archives/545740) (W)
- Guards who lose sight converge on the last known position, shown as a ghost, so the player can deliberately leave it behind and flank — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S); [Wikipedia, Conviction](https://en.wikipedia.org/wiki/Tom_Clancy%27s_Splinter_Cell:_Conviction) (W)
- Alien: Isolation's search after a disturbance shrinks its radius each pass, closing in; it visits points in a deliberately sub-optimal order and backtracks, which reads as doubt — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S); [Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S)
- MGSV's Reflex Mode gives slow motion on being spotted, a last chance to fix the mistake — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- Alarm runners: a spotting enemy runs to an alarm, creating a tense window to stop them — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)
- Dishonored 2 limits alert spread to guards near the shout, so a local mistake does not wake the whole level — [GMTK Part 3 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) (S)
- Lingering caution: in The Phantom Pain guards stop hunting fairly soon but the area stays wary on changed routes for a long time; in Arkham Asylum guards stay nervous and walk back to back — [GMTK Part 3](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=24) and [final part](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=25) transcripts (S)
- Guards dropping straight back to idle with a threat unresolved is described as a common flaw — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Hiding spots that hunters can never check, and every enemy instantly knowing the player's position, are both named as immersion-breaking; waiting out a fixed search timer is called boring — [Game Developer, Granger 2019](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them) (S, opinion)
- Alien: Isolation unlocks locker-searching only after the player has escaped that way several times, and never unlocks behaviours from events that killed the player — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S); [Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S) [Timeless]

**Checkpoints, quick-save and penalties**
- Nels Anderson's fourth rule, limited consequences for failure: Mark of the Ninja checkpoints between nearly every meaningful encounter to encourage experiment and discourage degenerate safe strategies; he stresses near-instant reloads, citing Super Meat Boy and Trials — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- GMTK on quick-save: players save before every risky step and reload on any slip, driven by the flawless-spy fantasy, boring search waits and ghost rankings; this drains tension. Suggested fixes: checkpoints at the start of each encounter, capped rewinds as in racing games, or a finite cost such as Arkham's health that does not regenerate until the encounter ends — [GMTK final part transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=25) (S)
- Contrary view: Brock Granger argues reloads should be impossible and failure should force adaptation; he credits Invisible Inc.'s never-resetting security level and found Mark of the Ninja's low danger dull — [Game Developer, Granger 2019](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them) (S, opinion) [Contested]; contradicted by [Anderson via Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Forced stealth sections are disliked for rudimentary mechanics plus insta-fails, for clashing with the host game's core design, and for stripping player abilities; softeners are optional stealth and fallback routes after repeated failure — [GamingBolt](https://gamingbolt.com/15-worst-forced-stealth-sections-in-video-games/11) (S); [TV Tropes](https://tvtropes.org/pmwiki/pmwiki.php/Main/UselessUsefulStealth) (W); [Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)

### Inferences
- A chase is fun when the player has verbs and geometry to win it, and can read the hunter's belief. From the findings, the ingredients are: a loop to run around (Smith), a last-known-position ghost to shed and flank (Conviction), a search that visibly narrows (Alien: Isolation), a stun or lure as an escape tool, a refuge within reach of every risk zone, and a caution phase afterwards so that escaping changes the level rather than resetting it.
- The existing rule that a hunter who saw the player enter a hiding spot finds them already answers Granger's "hiding without tension" complaint. Alien: Isolation's extension is the next step: after the same kind of spot has saved the player a few times, hunters begin checking that kind of spot, and never as a result of a catch.
- A stricter post-chase caution state (wider routes, faster reaction to noise, as in MGS) is cheap, because it is parameter changes on the existing patrol and meter.
- Per-item checkpoints match Anderson's per-encounter rule. To keep catches meaningful without restarts, the MGS distinction is useful: record only full chases or catches against the grade, and let glimpses and investigations go unpunished.
- Local alerts fit a multi-hunter level: a shout that draws only hunters within earshot (Dishonored 2), with an optional "runner" who goes to ring a bell, gives the player a window to act.

### Gaps
- No primary Konami source on MGS timer lengths; phase behaviour comes from wikis and guides, which differ slightly on sequencing.
- No retrievable writing by Tom Francis on Heat Signature's failure design.
- The forced-stealth evidence is mostly fan lists and trope pages, not designer analysis.
- No designer source was found with concrete chase tuning (speed ratio of hunter to player, search durations).

## 5. Player toolset: keeping a small verb set deep

### Takeaway
Acclaimed stealth games give the player an edge on every axis except brute force, and a small verb set stays deep when each tool changes the level's map of safe and dangerous space rather than simply removing a guard. Thrown-noise distraction is the most universal verb; stance (creep, walk, run) is the cheapest source of depth; and the tools that age best are those that work on the game's own detection rules (dousing a light, silencing a floor, masking noise).

### Cited Findings
- GMTK's five gadget categories: gather information (fibre camera, motion tracker, keyhole peeking); manipulate enemies (visual and audio lures, thrown rocks, environmental distractions such as an overflowing sink in Hitman); redefine space (Thief's water arrows douse lights, moss arrows silence floors, disguises); alter movement (grapnel, Blink); incapacitate (blackjack, tripmine, silenced pistol) — [GMTK School of Stealth Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S) [Timeless]
- Thief's Greg LoPiccolo is cited describing space as the commodity being traded: a level is a sea of danger with islands of safety, defined by light and dark and loud and quiet in Thief, high and low in Batman, public and private in Hitman — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Stances change visibility, noise and speed, and most stealth games rely on them rather than on flashy traversal — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Uses of a lure: pull a guard off a route, open a gap in a patrol, draw an enemy into a trap or into darkness — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Tom Francis (Gunpoint) is cited on knowing more than the enemy as the basis of planning — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Mark of the Ninja's terror dart changes behaviour rather than removing a guard: enemies become paranoid and can turn on each other — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Heavy weapons are avoided because the genre is about advantage through knowledge and control — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)
- Nels Anderson's third rule, a narrow gulf of execution: aiming a thrown tool freezes time with no resource limit, so decisions matter more than dexterity; a metered version was tried and rejected — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk) [Timeless for touch and casual play]
- Anderson contrasts Thief's scarce, unrecoverable, physics-aimed arrows as right for Thief's skill focus but wrong for his game — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- In Mark of the Ninja a smashed light both makes darkness and makes a noise, shown by a ring — one action with a benefit and a cost — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- Hiding tools catalogued by Khatib: vision-blocking objects, crowds, shadow, camouflage, disguise; escape tools after detection: smoke, stun, traps — [Game Developer, Khatib 2014](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play) (S)
- Cover vocabulary from the Randy Smith tradition: soft cover hides the player from NPCs only (shadow, bushes); hard cover blocks sight for everyone; short cover is safe until a patrol arrives; long cover is safe indefinitely — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- In Alien: Isolation noise is two-edged: it lures the alien but endangers the player, and loud sounds can pull the alien out of the vents — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S); [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Bycer: the player must always have some way to avoid detection; a single enemy type that counters everything reintroduces trial and error, so vary enemy abilities instead; player strength should match the fantasy, with weak characters suited to a fixed set of viable options — [Game Developer, Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)
- Mark of the Ninja is praised for balanced power: strong one-on-one, helpless against a group — [Game Developer, Bycer 2017](https://www.gamedeveloper.com/design/the-4-required-elements-of-stealth-game-design) (S)

### Inferences
- The thrown ball already covers two of GMTK's five categories (manipulate by sound, incapacitate by stun). The classics suggest covering a third and fourth with the same verb instead of adding items: redefine space (a ball that knocks out a light, shuts or props a door, or sets off a noisy object) and gather information (a bounce that reveals what is round a corner via its noise ring and the hunters' reactions).
- Once light and surface noise exist as detection inputs, every existing verb gains depth for free: creeping matters more on loud floors, a throw can make a dark tile, and hiding spots divide into soft cover (bush) and long cover (locker).
- Two-edged tools are the pattern to copy: the smashed light that also makes noise, the noise that lures a hunter toward the thrower. A distraction with a readable cost stays interesting far longer than one that is pure benefit.
- Varying hunter senses and counters (one who ignores bounces, one who checks lockers, one who hears well) deepens the same small verb set more cheaply than new player tools, and Bycer warns against one hunter who does everything.
- Anderson's freeze-time aiming is the directly transferable answer for touch input.

### Gaps
- No source found with published balance numbers for gadget limits (ammo, cooldowns, stun durations); GMTK notes balance matters but gives no figures.
- Nothing retrievable on the design history of the MGS cardboard box, or whistling and wall-knocking as distraction verbs.

## 6. Scoring and replayability

### Takeaway
The best stealth games grade style, not speed: a top rank defined by a short list of clear, mostly binary conditions (no alerts, never seen, no harm done, optionally a time limit), plus optional objectives and collectibles that reward a different approach on replay. Time is at most one condition among several. Designers warn that visible perfection rankings also drive save-scumming, so the rank rules need a forgiving band.

### Cited Findings
- Hitman 3's Silent Assassin needs: only targets eliminated, no non-target deaths, never spotted, no witnesses, no bodies found, not caught on camera; one failure loses the rating, but camera footage can be destroyed to recover it — [DBLTAP](https://dbltap.com/posts/hitman-3-silent-assassin-requirements-01exd43krjht) (W)
- Hitman: Blood Money's Silent Assassin is the top mission rank — [Gamepressure](https://www.gamepressure.com/hitmanbloodmoney/silent-assassin-rank-how/zbbcc3) (W)
- MGS1's Big Boss rank: Extreme difficulty, under three hours, no continues, 25 or fewer kills, four or fewer alerts, at most one ration, under 80 saves — [Siliconera](https://www.siliconera.com/how-to-reach-big-boss-rank-in-metal-gear-solid/) (W); a second guide lists only time, saves and continues — [Samurai Gamers](https://samurai-gamers.com/metal-gear-solid/how-to-get-big-boss-title-mgs1/) (W) [sources conflict]
- MGS3's Foxhound rank: Extreme, under five hours, no kills, no alerts — [Siliconera](https://www.siliconera.com/how-to-reach-foxhound-rank-in-metal-gear-solid-3-snake-eater/) (W)
- MGS4's Big Boss emblem: Extreme, 0 alerts, 0 kills, 0 continues, under 5 hours, no healing items, no stealth camo or bandana — [StrategyWiki](https://strategywiki.org/wiki/Metal_Gear_Solid_4:_Guns_of_the_Patriots/Emblems) (W)
- In MGS only a full Alert is counted; glimpses, Caution and Evasion are not — [Game8 MGS Delta guide](https://game8.co/games/Metal-Gear-Solid-Delta-Snake-Eater/archives/545740) (W)
- Mark of the Ninja: three score tiers per level, a bonus for finishing undetected and a larger one for finishing without killing — [Wikipedia](https://en.wikipedia.org/wiki/Mark_of_the_Ninja) (W)
- Each Mark of the Ninja level offers up to 9 Honor points (three score tiers, three hidden scrolls, three optional objectives), spent between levels on upgrades — [MobyGames](https://www.mobygames.com/game/58280) (W)
- Its optional objectives ("seals") stay earned after dying, resetting a checkpoint or starting New Game Plus — [StrategyWiki achievements guide](https://strategywiki.org/wiki/Mark_of_the_Ninja/Achievements_and_trophies) (W, via search summary)
- Its New Game Plus keeps unlocked abilities but makes play harder, with smarter enemies — [Steam store page](https://store.steampowered.com/app/214560) (P, marketing); [Wikipedia](https://en.wikipedia.org/wiki/Mark_of_the_Ninja) (W)
- Dishonored's mission stats screen tracks detections, alarms and kills — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- Untitled Goose Game structures each area with a to-do list of objectives, compared to Hitman's mission structure — [Wikipedia](https://en.wikipedia.org/wiki/Untitled_Goose_Game) (W)
- GMTK: achievements and ghost rankings that reward perfect runs push players to quick-load on every slip; one fix is to hide such tracking until the player discovers it (Assault Android Cactus) — [GMTK final part transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=25) (S) [Contested]
- Difficulty by parameters, not new content: higher Alien: Isolation levels shorten the alien's time away, lengthen menace durations and shrink its patrol region; novice cuts its senses by over a third; Blacklist shrinks view shapes and dulls hearing on lower settings — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S); [Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Invisible Inc. offers a fully customisable campaign difficulty — [Game Developer, Granger 2019](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them) (S)
- The Dark Mod exposes an "AI Vision" option controlling how quickly AI recognise the player once spotted — [The Dark Mod wiki](https://wiki.thedarkmod.com/index.php?title=RTFM) (W, via search summary)

### Inferences
- A report card graded only on time against par rewards the opposite of stealth. Every acclaimed model treats time as one line among several. A subject-per-line card maps cleanly onto the classics: Stealth (times fully chased, MGS-style, ignoring glimpses), Ghost (never seen at all, Mark of the Ninja's undetected bonus), Mercy or Tidiness (no stuns, the no-kill analogue), Thoroughness (collectibles), Extra credit (optional objectives), and Punctuality (time against par).
- Mark of the Ninja's 3 + 3 + 3 structure is the best-documented small-scope replay loop: three grade tiers, three hidden items and three level-specific optional tasks give nine reasons to replay one short level, and objectives that stay earned across attempts remove the pressure to do everything in one perfect run.
- Level-specific optional tasks in the Goose Game and seal style ("finish without hiding in a locker", "never run", "lure two hunters into the same room") make players use the verb set differently, which is where a small toolset reveals its depth.
- The MGS rule (only a full alert is recorded) and Hitman's recoverable condition both point to a forgiving band: a top grade should survive a glimpse, and ideally a mistake can be repaired inside the level.
- Difficulty options and New Game Plus can be pure parameter sets on systems that already exist: sense ranges, fill rates, hunter absence times, caution duration, plus one or two unlocked hunter behaviours.

### Gaps
- No primary IO Interactive or Konami scoring documentation was retrieved; rank rules come from community guides, and MGS1 sources disagree.
- Exact Mark of the Ninja point values per action were not found.
- No sourced data on speedrun community appeal for any of these games.

## 7. Camera perspective: third-person specifics and first-person hide-and-seek

### Takeaway
Third person trades long-range view for body awareness: the camera lets the player see round corners and over cover without exposing the character, and the character's own on-screen pose and tint can carry stealth state. That is a real advantage the genre embraces, provided cover state and detection range are made completely clear. First-person hide-and-seek (the inside-a-locker view) works when the hunter senses rather than cheats, is paced by a director that grants relief, and when hiding costs the player their view and is not guaranteed safe.

### Cited Findings
**Third person**
- Khatib's camera comparison: first person has a strong long-range view and a weak sense of immediate surroundings; third person gives a good close view but a weaker long-range one; over-the-shoulder improves the distance view; context-sensitive camera shifts help the player look round corners — [Game Developer, Khatib 2014](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play) (S) [Timeless]
- Leaning, cover systems and a third-person view round a corner let the player see without being seen, while physically exposing the character raises detection risk — [Giant Bomb, Line of Sight Stealth](https://giantbomb.com/wiki/Concepts/Line_of_Sight_Stealth) (W, via search summary)
- Cover systems give players an unnatural ability to see round corners, an advantage for whoever is in cover — [Giant Bomb, Cover System](https://giantbomb.com/wiki/Concepts/Cover_System) (W, via search summary)
- Metal Gear Solid is credited with the wall-press and peek mechanic: pressing against a wall shifts the camera to show what is round the corner — [All The Tropes](https://AllTheTropes.org/wiki/Take_Cover) (W); [Giant Bomb, Camera Shift](https://giantbomb.com/wiki/Concepts/Camera_Shift) (W)
- Splinter Cell: Conviction added cover-to-cover movement: look at the next piece of cover and press one button to move there — [Wikipedia, Cover system](https://en.wikipedia.org/wiki/Cover_system) (W)
- Rainbow Six: Vegas and Deus Ex: Human Revolution used a hybrid first and third-person camera to make stealth more manageable — [Kotaku](https://kotaku.com/the-triumphant-resurrection-of-a-vanishing-video-game-m-5943409) (S, via search summary)
- A cover system that fails and leaves the character exposed is a known third-person frustration, as is a guard walking round a corner into an instant detection — [GamesRadar](https://gamesradar.com/how-developers-can-fix-stealth-mechanics) (S, via search summary)
- Mark of the Ninja limits what the player sees to an area shaped by the architecture, and draws cues for things beyond it (noise rings from unseen sources) — [Game Developer, Khatib 2014](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play) (S)
- Mark of the Ninja uses the player character's own rendering as the visibility indicator: black with red highlights when hidden, full colour when lit — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk) [Timeless]
- Blacklist counts visible skeleton bones per stance, so a crouched third-person character behind low cover is objectively harder to see, matching what the player sees on screen — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- Blacklist weakens the hearing of guards the camera is not showing, because the player cannot observe them — [Game Developer, Thompson 2020](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist) (S)
- MGSV is praised for smooth movement between crouching, diving and crawling — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)

**First-person hide-and-seek and the hunter**
- Alien: Isolation splits control in two: a director that always knows where the player is and periodically points the alien at the general area (never the exact spot), and an alien that must find the player with its own senses and can be fooled — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S) [Timeless]
- The director's menace gauge rises with the alien's walking distance to the player, the player's line of sight to it, and its presence on the tracker; at a threshold the alien is sent away to give the player a break — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S)
- Tunable director parameters: cooldown before the alien returns, time before the gauge peaks, and a maximum number of menaces per front-stage sequence; at least 12 configurations exist for different areas — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Designers can mark areas the alien never looks at, to prevent unfair ambushes; it has search points it walks to and spot points where it stops and turns to look — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S)
- The alien's behaviour tree has over 100 nodes with about 30 top-level ones; branches such as searching lockers unlock only after the player has escaped that way several times, giving an illusion of learning — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S); [Thompson, revisit](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Hiding in Alien: Isolation is not absolute: crawlspaces sharply lower the chance of being seen, but the player is still caught by using the flashlight, touching the alien, making noise, or staying exposed too long — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- The alien's vent movement sounds come from its real position even when it cannot be seen — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- The alien does not teleport to cheat: per Andy Bray it happens only twice in the campaign, both for cutscenes; scripted jump scares were avoided because they work once — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S)
- Amnesia: The Dark Descent (2010) is credited with reviving no-combat, hide-and-flee horror, a lineage traced back to Clock Tower; followers include Outlast and Alien: Isolation — [Game Developer, McCamant 2017](https://www.gamedeveloper.com/design/beyond-stealth-keeping-horror-gaming-fresh) (S)
- McCamant warns the formula has become a copied default, and praises Anatomy for building tension from the suggestion of a threat that never pays off — [Game Developer, McCamant 2017](https://www.gamedeveloper.com/design/beyond-stealth-keeping-horror-gaming-fresh) (S, opinion)
- Hello Neighbor's reviews fault a learning AI far less capable than advertised, heavy trial and error, and controls and physics that the player fights more than the puzzles — [AV Club](https://www.avclub.com/hello-neighbor-review) (S); [Metacritic](https://legacy.prod.metacritic.com/game/pc/hello-neighbor/critic-reviews) (S)

### Inferences
- An over-the-shoulder camera already grants the "see round the corner" advantage for free. The classics build on it rather than fight it: a wall-hug or corner pose that makes the peek deliberate (MGS), a visibly different crouched or creeping pose that also lowers exposure (Blacklist), and one-tap movement to the next piece of cover (Conviction), which also suits touch controls.
- Because the player can see their own character, the sprite is the best place for state: tint or silhouette for hidden versus lit, posture for noise level. This is Mark of the Ninja's approach and avoids adding gauges to a small screen.
- The camera sees more than the character should know. Two established responses: weaken hunters the camera cannot show (Blacklist), and show cues for off-screen threats (noise rings, awareness arcs) so that nothing detects the player from a place they could not have read.
- Switching to first person inside a locker is the Alien: Isolation and Amnesia trade made literal: safety costs sight. It works best if sound keeps informing the player (footsteps at the hunter's true position, a narrowing search) and if the spot is not perfectly safe (noise made inside, or a hunter type that checks lockers after repeated use).
- A director scales down to a handful of variables: a pressure gauge fed by hunter proximity and visibility, a threshold that sends the nearest hunter away, a cooldown, and a periodic hint toward the player's general area. It is the documented difference between Alien: Isolation's reception and Hello Neighbor's.

### Gaps
- No designer-authored source on third-person stealth camera design was found; the third-person findings come from wikis, press and Khatib's thesis summary, several only at search-summary level.
- No primary Frictional (Thomas Grip) or Red Barrels source on Amnesia's or Outlast's hiding rules was retrieved; search snippets say hiding costs the player their view and monsters may investigate near a hiding spot, but the original source was not confirmed.
- Nothing retrievable from a designer on leaning and peeking in Thief or Gloomwood.
- No developer postmortem of Hello Neighbor's AI was found; the account rests on reviews.

## 8. Pacing and tension

### Takeaway
Tension in stealth comes from oscillation, not constant threat: safe vantage points alternating with exposed crossings in the level, a director or timer that applies pressure and then releases it, and a slow global clock that makes lingering costly. Compact encounter spaces and predictable, pre-announced escalation keep it fair.

### Cited Findings
- In the Randy Smith tradition, alternating hostile and friendly areas creates a rhythm as the player passes through rings of security; the player, not a script, controls the pace — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S) [Timeless]
- The "orbit" layout: friendly rings overlooking a hostile centre let the player circle and gather information before committing — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- Guards should periodically cede territory by turning or patrolling away; good stealth spaces have many routes and vantage points, poor ones have few routes with complex timing — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- Smith's practical advice as reported: do not plan the whole level on paper; build rooms with mixed safe and risky elements, playtest, then rebalance by adding or removing them, assuming a player with no supplies — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S)
- The blog's own extension: public spaces (halls, courtyards, dining rooms) read as dangerous and private ones (storage, bathrooms) as safe, so a building's function tells the player where guards will be — [Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html) (S, the blogger's addition, not Smith's)
- Smith, as summarised by Khatib: stealth's core aesthetic is the illusion of a secure area the player can sneak through — [Game Developer, Khatib 2014](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play) (S)
- Alien: Isolation's director aims for tension, not kills: menace measures how pressured the player feels, and when it peaks the alien is withdrawn; the designers compare it to Left 4 Dead's pacing system — [Game Developer, Thompson](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation) (S) [Timeless]
- Front-stage duration is drawn from designer-set ranges, so each visit varies while overall pacing holds — [Game Developer, Thompson](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation) (S)
- Invisible Inc.'s security level rises every turn, borrowing roguelike hunger; it makes lingering costly, and its consequences were chosen for film-style rising tension rather than balance. Level 2 raises all firewalls by one, level 3 sends in another patrol — [Game Developer, Lantz](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-) (P)
- Lantz: the global clock let the team lower per-level difficulty while keeping pressure high; but many players found it unfair because of expectations from other stealth games — [Game Developer, Lantz](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-) (P) [Contested]
- Gunpoint: tripping an alarm starts a timer, after which a shooter waits at the exit — [PCGamesN](https://www.pcgamesn.com/best-stealth-games-pc) (S)
- Nels Anderson's encounter-size rule for 2D: one screen plus half to three-quarters of a screen in any direction; beyond that players feel lost — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules) (P, reported talk)
- Anderson on rhythm: action games push (enemies come to you), stealth pulls (the player chooses when to disturb the world), so the experience is anticipation and planning — [Game Developer interview](https://www.gamedeveloper.com/design/reinventing-stealth-in-2d-with-i-mark-of-the-ninja-i-) (P)
- GMTK: gadgets set a loop of observing a room and then moving through it — [GMTK Part 2 transcript](https://huggingface.co/datasets/taesiri/GMTK-Transcripts/viewer/default/train?p=43) (S)

### Inferences
- A three-minute level sustains tension by packing a few complete observe, commit, recover cycles: a safe scouting spot, an exposed crossing, a nearby refuge. Smith's buffer rule and Anderson's encounter-size rule both argue for compact, self-contained rooms, which also suits adding more short levels rather than one long one.
- Two independent pressure sources recur in the best games and are cheap to combine: local, bursty pressure from a hunter that is withdrawn after a peak, and a slow, visible, never-resetting clock with few, pre-announced steps. A school offers a natural fiction for the second (a bell schedule), which is the lesson of Invisible Inc.'s renaming.
- A report card that grades only speed already acts as a clock, but an invisible one that punishes the genre's core activity. Invisible Inc.'s version works because the escalation is in the world and announced in advance.
- A school building suits the public and private valence idea naturally: corridors and halls as exposed, store rooms and toilets as refuge. Architecture can then communicate risk without UI.
- Timeless: tension and release, safe vantage points, player-controlled pace, predictable escalation. Dated: instant binary detection (MGS1), long checkpoint gaps, whole-level alerts. Contested: hard time pressure, quick-save, visible perfection rankings.

### Gaps
- No sourced guidance on ideal level length in minutes for short-session or mobile stealth.
- No primary Looking Glass or Arkane source on pacing was retrieved directly; Smith's ideas are second-hand.
- Noclip documentaries, AI and Games material beyond the two Alien: Isolation articles and the Blacklist article, and academic books on stealth design were not reached in this pass.
