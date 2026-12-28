# Enemy AI design and level design in the most acclaimed stealth games

Reading notes for the report writer:

- "Read in full" means I fetched and read the page or document. "Search snippet" means I only saw a search-result summary of it, so treat the claim as weaker.
- "Timeless", "Dated" and "Cautionary" tags are my own judgement, not the source's.
- Numbers are given only where a developer or a primary document published them. Where a source gave an illustrative example rather than a tuning value, I say so.
- The Inferences sections are weighted toward the target game as the coordinator described it: third-person over-the-shoulder camera; one 38 x 36 tile school level; five named hunters that already have waiting, patrolling, searching, looking around (4 s), chasing and stunned states; suspicion from 0 to 1 with investigate at 0.4 and chase at 1.0; random-wander patrols; a hearing radius that ignores walls; light ignored; hunters forget after one look-around; two of five alert the others; no spoken or written lines. The six areas flagged as most useful are: authored patrols, richer search, lingering alertness, proper sound travel, coordination, rule-changing archetypes, and replayability or escalation on a small map.

---

## AI 1. What alert-state machines do the classics use, and what are the transitions and timers?

### Takeaway
Every acclaimed stealth game uses a short ladder of discrete awareness states with slow, readable de-escalation. What the target game lacks compared with the classics is not the ladder itself but the rungs after a chase: a lingering heightened state (Metal Gear's Caution, Splinter Cell's sticky alert, Invisible Inc.'s one-way security level) instead of forgetting.

### Cited Findings

**Thief: The Dark Project (1998), Looking Glass. Timeless.**
- Awareness is stored as a range of discrete states expressing how certain the AI is about an object's presence, location and identity; the higher-level AI maps awareness to an alertness state, and alertness feeds back into the senses. The article does not name or count the states. (Read in full) — [Tom Leonard, "Building an AI Sensory System", Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Rising awareness passes through a time-based filter whose delay depends on the current state, then jumps straight to the goal state; this is the reaction delay that forgives the player. Falling awareness uses a "capacitor" that steps down gradually through every intermediate state. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Leonard's stated goal was a wide grey zone between safe and caught, rather than guards that are only oblivious or fully aware. (Read in full; also a search snippet of the NME feature) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-); [NME feature on Thief](https://www.nme.com/features/how-thief-the-dark-project-sidelined-action-in-favour-of-shadow-clinging-tension-3134111)
- Randy Smith frames the genre as a three-band spectrum: undetected, hunted, discovered. Most play happens undetected, and "hunted" is the tense middle band a designer should prolong, not skip. (Read in full, as summarised by Robert Yang) — [Robert Yang, "Dark Past (part 4)", Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)

**Metal Gear Solid series (1998 onward), Konami. Timeless structure, dated harshness.**
- The level, not the individual guard, holds the state. Alert: guards chase and a gauge drains. When it empties the game enters Evasion: guards search where they last saw the player, spread out and check hiding spots; being found returns the game to Alert at once. When the Evasion timer empties the game enters Caution: guards no longer know where the player is but stay on high alert, and when that timer empties the area returns to normal. (Search snippet of a guide to the MGS3 remake) — [Game8, Metal Gear Solid Delta guide](https://game8.co/games/Metal-Gear-Solid-Delta-Snake-Eater/archives/545740)
- Evasion with a countdown on the radar dates from Metal Gear 2; Caution was added in Metal Gear Solid 2. (Search snippet) — [Giant Bomb, "Evasion"](https://giantbomb.com/wiki/Concepts/Evasion); [Metal Gear Wiki, "Enemy status"](https://metalgear.fandom.com/wiki/Enemy_status) (page returned an error when fetched, so not verified)
- Alert adds guards; Caution keeps reinforcements on patrol; guards report to command by radio. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- Game Maker's Toolkit credits Metal Gear Solid (1998) with the template of guard states most stealth games still use, and calls its instant binary detection harsh. (Search snippet of the video transcript) — [GMTK, "How do Stealth Games Deal with Detection?", episode listing](https://www.thetvdb.com/series/game-makers-toolkit/episodes/7751237)

**Splinter Cell Conviction / Blacklist (2010, 2013), Ubisoft. Timeless. Third-person, so directly comparable.**
- Awareness is defined as a set of discrete mental states reached progressively through perception. Blacklist abstracts this into a filling detection bar with an intermediate state: at some percentage of the bar the NPC knows it saw something and goes to investigate; when full, the player is detected. (Read in full) — [Martin Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Alert state is sticky: after gunfire, a yell or a found body, NPCs search or fight and do not drop back to idle while the threat remains. (Read in full) — [Tommy Thompson, "Bringing balance to stealth AI in Splinter Cell Blacklist", Game Developer](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)

**Mark of the Ninja (2012), Klei. Timeless.**
- Guards have three clearly defined awareness levels, each signalled so the player always knows what caused a change. A guard that glimpses the player at the edge of vision moves toward them quickly but is not on full alert. (Read in full) — [Game Developer, "Mark of the Ninja's five stealth design rules" (Nels Anderson)](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)

**Invisible, Inc. (2015), Klei. Timeless.**
- A level-wide security level with 6 levels, each made of 5 sub-steps with no effect; it rises at the end of every turn, on killing a guard, and when a body is found. It only goes up. Published consequences: level 2 raises all firewalls by one, level 3 brings another patrol into the building. An earlier version with 20 to 30 levels and random consequences failed because players could not plan around it. (Read in full) — [James Lantz, "Game Design Deep Dive: Alarm systems in Invisible, Inc.", Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-)
- Once a guard is suspicious it stays suspicious and wanders looking for the player rather than returning to its patrol. (Read in full) — [Game Developer, "The problems of modern stealth design, and how Invisible Inc. solves them"](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them)

**Hitman (2016) and Hitman: Absolution (2012), IO Interactive.**
- NPCs run behaviour trees and either act alone or join a "situation", a group response where each participant plays a role (for example staff flee and call for help while guards hunt). Triggers include finding a body, the player being compromised, or a fleeing target. The write-up does not name investigate/search/hunt states. (Read in full) — [Tommy Thompson, "The AI of Hitman (2016)", Game Developer](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)

**Generic framing.**
- Guards are finite state machines that move between idle patrol and alert, through intermediate states such as curious, as gathered information crosses thresholds. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)

### Inferences
- The target game's suspicion bar with an investigate threshold at 0.4 and chase at 1.0 is the same shape as Blacklist's bar with an intermediate investigate point. That part already matches a shipped AAA design and does not need rebuilding.
- The clear gap is after the chase. "Look around 4 s, then forget" skips two rungs the classics have: a spread-out search (Evasion) and a long cautious period (Caution). The cheapest fix is a per-hunter "wary" flag that outlasts the search: faster suspicion fill, wider or more frequent look-arounds, altered patrol, for a set period or for the rest of the run.
- A second, level-wide heat value in the Metal Gear / Invisible Inc. style would sit well on top: each chase or found clue raises it, and each step has one announced consequence (a locked door, a hunter moved to the gate, all hunters walk faster). Invisible Inc.'s lesson is to use few steps, each with a known effect, never random ones.
- Thief's asymmetric timing is the feel rule to copy: go up after a short delay and jump straight to the target state; come down slowly, one rung at a time.
- Global phases (Metal Gear) are simpler to build and read; per-guard knowledge (Thief, Hitman) feels fairer because a guard who witnessed nothing does not magically know. With only two of five hunters able to alert others, the target game is already nearer the per-guard model, which is the more admired one.

### Gaps
- Thief's actual state names and counts are not in Leonard's article. A "four levels" figure came only from an unverified search summary, so I have not listed it as fact.
- I found no published durations for Metal Gear's Alert, Evasion or Caution timers.
- I could not fetch the Metal Gear Wiki or the GMTK episode 3 transcript, so Metal Gear details rest on search summaries of guides.

---

## AI 2. How do the sensory systems work (vision zones, awareness accumulation, hearing, noticing world changes)?

### Takeaway
The best systems use several stacked vision shapes with different detection speeds, a detection timer scaled by distance and light, hearing measured along the route sound would travel through rooms and doorways, and cheap "something changed" events for doors and lights. Splinter Cell Blacklist explicitly rejected straight-line hearing through walls, which is what the target game does now, and its developer says the door-and-light trick gave more value for effort than any other system.

### Cited Findings

**Hearing and sound propagation (highest priority for the target game)**
- Blacklist: every sound event has a radius and a priority, and an NPC in range reacts according to the event, who else is in range, and its own state. Straight-line distance was rejected because players would be heard through walls, and querying the audio engine was too slow and bug-prone. Instead the world is divided into areas joined by choke points (doors, windows), and sound distance is the sum of the legs from source to the nearest choke, choke to choke, and last choke to listener. Sounds in the same room use straight-line distance. Walsh calls it a rough approximation that was accurate enough that they "never looked back". (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Priority exists so a small noise cannot override a more important one. Thompson's illustration: a source 10 m away in a straight line can be an effective 50 m away along the route. (Read in full; the figures are illustrative) — [Thompson, Blacklist article, Game Developer](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)
- Thief propagates sounds, including ones the player never hears rendered, through the level geometry with semantic tags; they arrive from realistic directions with attenuated awareness values and become awareness of a position in space. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Alien: Isolation: sounds have strengths and activation thresholds; movement has three noise levels (crouched, walking, running); weapon fire triggers the alien much faster; distant sounds make it run to the source rather than walk; loud sounds pull it out of the vents. Opening lockers, doors and vents makes no sound it reacts to. Sensor readings decay, so it forgets. (Read in full) — [Tommy Thompson, "Revisiting the AI of Alien: Isolation", Game Developer](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Thief resolves sight and sound into one result per think pulse: the stronger sense sets awareness and the details are merged. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Thrown noisemakers and knocking exist to push guards into a curious state so they investigate away from the player's route. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)

**Vision shapes**
- Thief gives each AI an ordered set of 3D view cones tied to head direction. Each cone has horizontal and vertical angles, a length, acuity parameters (for example motion versus light sensitivity) and a relevance tied to alertness. Only the first cone containing the object is used, and each cone gives a constant output anywhere inside it. Leonard's example guard has five cones; the fifth faces backward and reacts to motion, so a player cannot follow right behind a guard. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Robert Yang gives a different count, saying Thief guards have about nine cones each. This conflicts with Leonard's five-cone example; Leonard is the primary source and describes one example configuration. — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Alien: Isolation gives every character (human, android, alien) four cones: Normal (long, straight ahead), Focussed (narrow, shorter, for specific objects), Peripheral (much wider, shorter) and Close (very short, very broad). Detection builds the longer the player stays in a cone, each cone builds at its own rate, and passing a threshold unlocks behaviour-tree branches. (Read in full) — [Thompson, "Revisiting", Game Developer](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Splinter Cell found a plain cone wrong at long range because it keeps widening, so distant guards notice things far off to the side. Conviction replaced cones with boxes for distance; Blacklist uses a coffin shape that widens then narrows, plus a standard cone directly ahead for fast detection and a peripheral shape. The most inclusive shape the player is in sets the range of the detection timer. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Alien: Isolation's alien has no rear sensor, but short ray traces behind it stop players sneaking up directly behind. (Read in full) — [Tommy Thompson, "The Perfect Organism", Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)

**Awareness accumulation**
- In Blacklist, when the player is inside a vision shape, unobstructed and lit, a timer starts. Its range comes from the shape; the value is scaled linearly by distance, and also by how lit the player is and the NPC's state. Walsh says a player just inside the edge is detected "within a couple of seconds at most". (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Blacklist raycasts to eight bones on the player's body; the number that must be visible to start detection depends on stance, so a player in cover with two bones showing is not yet being detected. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Thief gives each object a viewer-independent visibility value from 0 to 1 that combines lighting, movement and exposure. The player's light value is biased toward the light on the floor beneath them, so players can judge their own safety by looking at the ground. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Alien: Isolation scales vision by light and smoke for humans and androids; light does not affect the alien. A lit flashlight is spotted almost at once. (Read in full) — [Thompson, "Revisiting", Game Developer](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Mark of the Ninja rejects analogue visibility: light and dark are binary, shown by the character's colouring, and vision ranges and sound rings are drawn on screen before the player acts. (Read in full) — [Game Developer, Mark of the Ninja rules](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- In Hitman (2016-era), NPCs can see through a disguise from a distance but it takes time, so players scout from the edge of NPC vision. Hitman 2 made NPCs recognise the face (turning away sheds suspicion) and see the player in mirrors. (Search snippets) — [PC Gamer on Hitman's NPC AI](https://pcgamer.com/hitmans-npc-ai-could-mean-a-return-to-form-for-agent-47); [PCGamesN on Hitman 2 mirrors](https://www.pcgamesn.com/hitman-2/ai-detect-mirrors)

**Noticing changes in the world**
- Blacklist: when a door, window or light changes from its last known state it creates an event with a lifetime. The first NPC to witness it claims it and may do a minor investigation. Walsh says this gave "more bang for our buck than any other system" and reviewers singled it out. It only works if sold with an obvious stop-and-look animation, a spoken line, and a left-right sweep through the door. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- The contrast "light off 5 seconds ago is suspicious, 5 minutes ago is not" appears in Thompson's summary as an illustration of timestamps, not as a tuning value. (Read in full) — [Thompson, Blacklist article, Game Developer](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)
- Hitman NPCs keep a knowledge base and notice when nearby items go missing or are tampered with. Immediate "sensors" can be broken by breaking line of sight; shared "services" (disguise, dead body, player status and last seen position) update periodically, so shared knowledge goes stale, which is the gap players exploit. (Read in full) — [Thompson, "The AI of Hitman (2016)", Game Developer](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Hello Neighbor's Neighbor estimates where the player is from sounds and from changes left in the house: opened or closed doors, broken windows, misplaced objects. (Read in full) — [Game Developer interview with Nikita Kolesnikov](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- Commandos 2's snow mission has enemies read the player's bootprints as a trail. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Thief's "sense links" store time, location and line-of-sight per perceived thing, act as the AI's memory, and can be passed to other AIs by speech or observation, with limits on how far knowledge cascades across a level. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)

### Inferences
- Replacing the wall-ignoring hearing radius is the best-supported single change. Blacklist's method maps almost directly onto a tile grid with rooms and doors: build a room graph with door nodes once, and measure sound distance along it (source to door, door to door, door to listener). A closed door can add a fixed distance penalty. With one small map this is a few dozen nodes and trivially cheap.
- Sound priority matters once thrown balls, footsteps, whistles and shouts coexist: a hunter chasing a seen player should not be pulled away by a bounce.
- Three movement loudness levels (crouch, walk, run), as in Alien: Isolation, are a proven minimum and give the player a real trade-off given that the player outruns every hunter.
- The single cone could become three cheap tests in the style of Thief, Alien: Isolation and Blacklist: a very short all-round "close" zone (so nobody can stand touching a hunter's back), the existing forward cone (fast fill), and a long narrow box that does not widen (slow fill).
- Light is ignored today. The sources show two respected options: Thief-style analogue light, or Mark of the Ninja's binary lit or unlit. Binary per-tile light is the cheaper and more readable choice for pixel art, and it would make switchable lights meaningful.
- The door and light change event is the best cost-to-effect idea here: one event with a lifetime, claimed by the first hunter that sees it, with a visible reaction.
- The missing phone is a natural "item gone" trigger in Hitman's style: a teacher who passes the staff room after it is taken raises the level's heat.

### Gaps
- No published cone angles, ranges or fill rates for Thief, Alien: Isolation or Blacklist beyond "a couple of seconds at most".
- I could not fetch the GMTK "How Stealth Game Guards See and Hear" transcript (access refused).
- Thief's room and portal sound database is widely described, but Leonard's article does not detail it and I found no primary description.

---

## AI 3. How do the best games make guards "fair" and believable rather than truly smart?

### Takeaway
Developers consistently say the target is plausibility and readability, not intelligence: guards are deliberately handicapped, delayed, and made to announce what they perceive. For a game whose hunters currently have no lines at all, the strongest published lesson is that behaviour the AI does not announce effectively did not happen for the player.

### Cited Findings
- Walsh's four requirements for a perception model: fairness, consistency, good feedback, intelligence. On intelligence, not being dumb "means always being plausible". Consistency means similar distances and timings every time, while animations and voice lines vary so it does not feel repetitive. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Walsh: what matters is what the player thinks the NPC can see and hear, not what the NPC should perceive; where the two conflict, player perception wins, within the limits of plausibility. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Deliberate deafness: Blacklist halves hearing for certain events on NPCs that are off-screen and far enough away for it to be plausible. Walsh reports the game "instantly became more fun". They did not simply shrink all sound ranges, because a guard you are sprinting at who cannot hear you looks broken. A guard right around the corner still hears you, because the alternative would look ridiculous. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- The detection timer is shown as a growing HUD element, which Walsh describes as the player's window to break line of sight. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Three-tier barks: tier 1 very specific lines ("I think I heard footsteps"), tier 2 generic, tier 3 fully generic ("Huh?"). The game plays tier 1 the first few times so the player learns the cause, then drops to the larger generic pools so a memorable line is never heard twice. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- A reaction to a changed door only reads as intelligence if the NPC announces it; otherwise it looks like a random walk to the door. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- The dismissal done well: two guards talking hear a minor noise, comment on it and dismiss it with a custom line, resume their conversation, and only on a second noise send one to check. If the investigator is silently removed, the other waits, calls out, then investigates. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Thief's reaction delay is explicitly for "player forgiveness", and Thief follows the Half-Life rule that the AI does not see the player until the player could have seen it. "Free knowledge": when a target stops producing sensory pulses, the AI keeps some knowledge scaled by its state, which looks like deduction without visibly cheating. The system uses a few player-perceivable inputs and discrete outputs so players can learn it. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Thief used sound as the main channel for telling players where guards were and what state they were in. (Search snippet) — [NME feature on Thief](https://www.nme.com/features/how-thief-the-dark-project-sidelined-action-in-favour-of-shadow-clinging-tension-3134111)
- Mark of the Ninja's "transparent AI": when a guard's behaviour changes the player should know at once what caused it; a ghost icon marks the last seen position the guard is running to. (Read in full) — [Game Developer, Mark of the Ninja rules](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Alien: Isolation: the alien cannot cheat; the director knows where the player is but only hints at a general area. Designers can mark areas the alien never looks at, to avoid unfair ambushes. Behaviour unlocks never come from player deaths. The alien teleports only twice in the whole campaign, both for cutscenes. (Read in full) — [Thompson, "The Perfect Organism", Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- F.E.A.R.: Jeff Orkin's rule for squad dialogue is "If the AI didn't say it, it didn't happen". (Search snippet of the chapter opening) — [Jeff Orkin, Game AI Pro 2, ch. 2 (O'Reilly listing)](https://www.oreilly.com/library/view/game-ai-pro/9781482254792/K23980_C002.xhtml)
- Walsh adds that Blacklist's lines are a discussion between NPCs rather than callouts, which feels more natural than lines that exist only to inform the player. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- General principle: opponents should emulate, not simulate, intelligence, with limited behaviour patterns, since overly smart AI can hurt the game. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- Camera trade-off: third-person shows the player's immediate vicinity but not what is ahead; first-person sees far but reads the surroundings poorly; corner peeks cover the gap. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- Randy Smith: instant failure is poor stealth design because it removes the tense in-between state; levels should help a failing player stabilise. (Read in full, via Yang) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Counter-view: one critic argues guards that cannot see behind cover, and alerts that instantly inform every guard, both break immersion; Invisible Inc. limits a shout to guards in the same room. (Read in full) — [Game Developer, Invisible Inc. lesson](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them)

### Inferences
- Hunters with no spoken or written lines is the biggest fairness and personality gap the sources point to. Short captions or speech bubbles over a hunter ("Footsteps?", "Who left this open?", "Lost him.") would deliver Walsh's feedback, Orkin's rule and Mark of the Ninja's transparency in one cheap feature. Five named hunters make per-character lines a natural source of personality.
- Tiered lines suit text well: specific the first few times, generic afterwards.
- A fairness checklist every cited developer would recognise: (1) no instant detection, always a visible fill, which the game already has; (2) every state change has a sound and a pose; (3) off-screen and unseen hunters are quietly weakened; (4) hunters say what they noticed; (5) timings and distances are identical every time, only the presentation varies.
- Blacklist is also third-person, so its off-screen halving rule transfers directly: a hunter the camera cannot show should hear worse, unless it is just around the corner.
- Because the camera sits behind the shoulder, the player can see hunters near them but not round corners ahead; audible hunter cues (footsteps, muttering) do the scouting that Thief assigned to sound.

### Gaps
- I did not obtain the full text of Orkin's F.E.A.R. dialogue chapter, only its opening line.
- No source gave reaction-delay durations in seconds.

---

## AI 4. How do search behaviours work after the player is lost?

### Takeaway
Good searches start from the last known position, move outward in a visibly imperfect pattern with "stop and look" moments, involve more than one searcher, and end with an announced give-up into a lingering wary state. The target game's current "walk to the spot, look around 4 s, forget" is the first step of this only. The best-documented system (Alien: Isolation) deliberately visits points in a sub-optimal order and shrinks its search ring on each pass.

### Cited Findings
- Alien: Isolation: a disturbance starts a search called "stalking", which disables any intention to leave. The stalk radius is set separately for the first and later passes and shrinks each pass as the alien closes in. Searches are often circular but can be ring-shaped so the alien does not stand on the point of interest. (Read in full) — [Thompson, "Revisiting", Game Developer](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Alien: Isolation: the alien visits a perimeter of nearby points in a sub-optimal order, prioritised by visibility, which produces backtracking that reads as doubt. "Search" locations are walked to; "spot" locations are where it stops and turns to look. Points of interest are hand-placed or created dynamically, for example by player noise. (Read in full) — [Thompson, "The Perfect Organism", Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- Alien: Isolation: checking lockers and crawling into vents only unlock after the player has escaped several times using them. Many crawlspaces are built so the alien cannot see in or has greatly reduced chances. While hiding, touching the alien, making noise, or exposing yourself past a lower threshold gives you away. (Read in full) — [Thompson, "Revisiting", Game Developer](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Metal Gear's Evasion phase: guards spread out and check hiding spots around the last seen position; rediscovery returns to Alert immediately; a Caution period follows. (Search snippet) — [Game8, Metal Gear Solid Delta guide](https://game8.co/games/Metal-Gear-Solid-Delta-Snake-Eater/archives/545740)
- Hitman's "escort-search": a timer starts, the nearest guard checks the last known location, then others fan out. (Read in full) — [Thompson, "The AI of Hitman (2016)", Game Developer](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Blacklist: each area carries metadata including its size, type (closed room, open balcony) and how many NPCs should enter it for a search. Because NPCs know the room graph, they can recognise a dead-end room and cover its only exit instead of rushing in. After losing the player, two NPCs talk it over and then spread out to search. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Thief 1 and 2 guards tracked players over long distances, prolonging the hunted state, but Yang notes their homing toward the player felt like cheating and drew complaints. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Thief's "free knowledge" lets a guard keep a little information after losing contact, scaled by its state, so the first search step looks like deduction. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Critique of the standard loop: searching is a soft fail whose only answer is to hide for a set time, which is boring. Invisible Inc. answers by never returning guards to patrol and by making time itself costly; cover only delays a guard, who can walk over and look behind it. (Read in full) — [Game Developer, Invisible Inc. lesson](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them)
- Scent trails as an alternative: the player leaves a fading trail guards follow until it runs cold, then they return to patrol. (Read in full; no game named) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)

### Inferences
- A cheap, well-supported search recipe to replace "look around 4 s, then forget": go to the last seen tile; look around; guess the next room from the player's last heading (Thief's free knowledge); visit 3 to 5 nearby points chosen by a score that is not pure distance, so the route visibly doubles back; stop and turn at some of them; shrink the radius on a second pass; announce giving up; return to patrol in a wary state rather than a clean one.
- The existing rule that a hunter who saw the player enter a locker pulls them out matches Alien: Isolation's handling. The next step that game suggests is earned locker checks: after the player has escaped by hiding a few times, a searching hunter may open one nearby locker, announced first, never with certainty.
- "Cover the only exit of a dead-end room" is a strong, cheap behaviour on a room graph and reads as very intelligent. On a small school map the staff room and the shed are the obvious candidates.
- Because all hunters are slower than the player, a chase alone cannot catch anyone on open ground; search quality and exit-covering are where the threat has to come from.
- The "boring wait" criticism suggests the search phase should carry a time cost. With a 180 s par, time spent in a locker already costs the player, which supports a longer search without needing harsher hunters.

### Gaps
- No published search durations for any game.
- I found no primary source on Thief's own search behaviour beyond Yang's remarks and Leonard's "free knowledge".
- Coordinated multi-guard sweeps are described only loosely (Hitman's fan-out, Blacklist's per-area head counts); no source gave an algorithm.

---

## AI 5. Directors: Alien: Isolation's two-tier AI and menace gauge, Left 4 Dead's pacing, Hello Neighbor's learning AI

### Takeaway
A director is a second, invisible AI that manages tension rather than hunting: it knows where the player is, nudges a hunter toward them without revealing the exact spot, measures how much pressure the player has had, and forces relief. Left 4 Dead published exact timings; Alien: Isolation published the structure. Hello Neighbor shows that "learning" the player cannot perceive, or that is too effective, hurts the game.

### Cited Findings

**Alien: Isolation (2014), Creative Assembly. Timeless.**
- Two systems: the director always knows where the player and alien are; the alien does not know and must find the player with its own senses. The director periodically sends the alien toward the player's general area, never the exact position. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation); [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- The design goal is named "psychopathic serendipity": the alien always seems to be in the right place at the right time. Scripted jump scares were avoided as cheap and not repeatable. The developer account comes from Andy Bray's 2016 nucl.ai talk. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- Menace gauge: rises when the alien is within a short walk, when the player has line of sight on it, and when it is close on the motion tracker and could reach the player quickly; it rises more slowly when the alien is near on the tracker but in another room. At the peak the director sends the alien to neighbouring areas or into the vents to give the player a break. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- Gauge parameters exposed in the game files include cooldown timers, time to peak before the alien is told to leave, and a maximum number of menaces per front-stage sequence. Backstage parameters: sweep duration, sweep distance, idle time in vents. Front-stage sweeps are limited to a region near the vent it came out of. There are at least 12 front/backstage configurations, some aggressive, some keeping it hidden. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- The director hands the alien jobs with a task, a place and a priority; priority decides whether it finishes what it is doing or interrupts. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)
- The alien patrols a ring around the player's current objective, near it but not standing on it. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Behaviour tree: over 100 nodes, about 30 top-level (the later article counts 36 branches from the root). Some are locked at the start and unlock when the player meets conditions, plus campaign checkpoints that unlock anything still locked so the alien keeps pace. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation); [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- The alien remembers flamethrower encounters and changes tactics (hissing, vent ambushes, flanking by distance). (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Difficulty: Novice cuts vision and response to movement sounds by over a third; higher difficulties reduce backstage time, lengthen menace duration, and shrink the patrol region around the player. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)

**Left 4 Dead (2008), Valve. Timeless; primary numbers.**
- Each player has an "emotional intensity" value. It rises when hurt (in proportion to damage), when incapacitated, when dragged off a ledge, and when a nearby enemy dies (more when closer). It decays toward zero over time, but not while enemies are actively engaging that player. (Read in full, Mike Booth's slides) — [Mike Booth, "The AI Systems of Left 4 Dead" (Valve, 2009)](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Four phases: Build Up (full threat until intensity crosses the peak threshold); Sustain Peak (keep full threat 3 to 5 seconds after the peak); Peak Fade (minimal threat while intensity decays out of peak range, so the current fight can finish before rest begins); Relax (minimal threat for 30 to 45 seconds, or until the team has travelled far enough, then Build Up again). (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Mobs arrive at a random interval of 90 to 180 seconds on Normal, from a random spot behind the team. Booth calls this "structured unpredictability": neither purely random nor uniform, built by layering several such timed functions at high, medium and low frequency. Bosses are exempt from pacing. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Booth's conclusions: the algorithm changes pacing, not difficulty; and the intensity estimate "is crude, yet the resulting pacing works". Because of player variation, the timing and place of peaks differ on every playthrough. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)

**Hello Neighbor (2017), Dynamic Pixels. Cautionary.**
- The Neighbor first searched likely places and set traps there; later versions analyse where the player could be, why they escaped, and which trap would work if they repeat an action. It also puts moved objects back. (Read in full) — [Game Developer interview with Nikita Kolesnikov](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- The team found the AI was acting "too smart" early on, making progress nearly impossible for beginners, and used a different AI in the early game so players could learn. (Read in full) — [Game Developer interview](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- An object-restoring bug: the AI did not distinguish its own objects from the player's and carried the player's radio to the player. (Read in full) — [Game Developer interview](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- Criticism: Kotaku's reviewer could not tell whether the AI was actually changing its strategy; AV Club said the AI and the puzzle design collide, leaving players fighting controls and physics; Bit-Tech said the model needs a far defter hand. (Search snippets) — [Kotaku review](https://kotaku.com/horror-game-hello-neighbor-is-no-fun-1821199311); [AV Club review](https://www.avclub.com/hello-neighbor-review); [Bit-Tech review](https://bit-tech.net/reviews/gaming/pc/hello-neighbor-review/1/)
- The marketed pitch was that the Neighbor learns which routes you use. (Search snippet) — [GamesRadar preview](https://www.gamesradar.com/au/are-you-the-villain-in-hello-neighbor-the-ai-thinks-so-and-learns-your-tactics-to-hunt-you-down)

### Inferences
- A director is one number and four phases, so it is essentially free to compute. A stealth translation of Booth's algorithm: tension rises while a hunter is near, visible or chasing; it does not decay while any hunter is actively searching for the player; when it peaks, the director assigns nearby hunters patrol targets away from the player for a rest period. Booth's 30 to 45 seconds was tuned for a long co-op level; on a 180 s par run the rest period would need to be far shorter.
- The Alien: Isolation hint rule can be copied exactly and would also fix the weakness of random wander near spawn: every so often, give one hunter a patrol target in the player's general region (a neighbouring room, never the tile).
- A director makes a single map replayable for the reason Booth gives: peaks land at different times and places on each run without changing difficulty.
- Alien: Isolation's ring patrol around the objective fits the phone and the gate key: hunters drift toward the staff room and shed without camping inside them.
- "Learning" should be visible, announced, limited, and unlocked by the player's successes, never by being caught: Alien: Isolation's locker checks are admired, Hello Neighbor's invisible adaptation was not noticed or was resented.
- Applying Left 4 Dead's director to stealth is my extrapolation. Thompson draws the comparison for Alien: Isolation's menace gauge, but no source describes a Left 4 Dead-style director in a pure stealth game.

### Gaps
- No published menace-gauge thresholds, rates or cooldown values for Alien: Isolation.
- I did not find an AI and Games piece on Hello Neighbor; criticism comes from reviews seen only as search snippets.
- Claims that Hello Neighbor 2 does not really learn appear only in user forum posts and are unverified.

---

## AI 6. Guard personality and variety: archetypes, barks, group coordination

### Takeaway
Variety comes from a few enemy types that each change one stealth rule, often built from one shared perception system with different numbers. Personality and apparent coordination come almost entirely from what guards say to each other and from a few simple shared-knowledge rules, not from real group planning.

### Cited Findings

**Archetypes**
- Alien: Isolation runs three perceiver types on one shared four-cone system with different tuning: humans lose much more vision in the dark than Working Joe androids; the alien ignores light entirely. Joes have a designated combat area and give up if the player gets far enough away; armed humans can first warn the player to back off. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Hitman divides NPCs into passive civilians (can confront the player or fetch a guard, never fight) and guards; goals vary by type, with staff and entourage more likely to confront than guests. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Hitman "enforcers" are specific NPCs who see through a disguise; the public can call enforcers to investigate odd behaviour. (Search snippet of a player guide) — [Red Bull, Hitman 3 tips](https://redbull.com/gb-en/hitman-3-tips-guide)
- Little Nightmares II's school pairs one powerful authority figure (the Teacher, with a long-reaching neck) with weaker Bullies who patrol, set traps, and behave only when the Teacher is present. (Search snippet) — [Wikipedia, Little Nightmares II](https://www.wikipedia.org/wiki/Little_Nightmares_2)
- Bully's school has tiers of authority: prefects, teachers and police all respond at the top trouble level, and prefects chase truants. (Search snippet, fan wiki) — [Bully Wiki, Trouble Meter](https://bully.fandom.com/wiki/Trouble_Meter)
- Blacklist: predictability is balanced against novelty by varying NPC behaviour and introducing new archetypes; vision shapes are tuned per difficulty with more blind spots on lower ones. (Read in full) — [Thompson, Blacklist article](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)
- Cameras and remote sensors appear as standard stealth elements, briefly disabled by gadgets in Deus Ex: Mankind Divided's party level. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)

**Coordination and conversation**
- Blacklist conversations are group behaviours that own every member's events, so talking guards react together, discuss a noise in context, and resume. Writers wrote breakout and rejoin lines for every conversation. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Blacklist's "disappearing NPC" rule: if guard A has been within earshot of guard B for 10 seconds, and B then goes silent for 5 more seconds, A gets an investigation event, with a long cooldown to stop repetition and exploits. It was chosen because modelling it properly would be much work for little gain. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Blacklist context changes meaning: seeing the player in the open, in a dead end, or somewhere unreachable triggers different lines and behaviours, and seeing him return to a spot he attacked from before triggers a "he's back" response. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Guards in a group notice a change in group size, such as four becoming three. (Read in full) — [Thompson, Blacklist article](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)
- F.E.A.R.'s squads are remembered for coordination that is largely communicated through dialogue; the underlying character logic is a three-state machine (go to, animate, use smart object) driven by a planner. (Search snippets) — [Jeff Orkin, "Three States and a Plan", GDC 2006](https://pages.cs.wisc.edu/~dyer/cs540/handouts/gdc2006_orkin_jeff_fear.pdf); [Orkin, Game AI Pro 2, ch. 2](https://www.oreilly.com/library/view/game-ai-pro/9781482254792/K23980_C002.xhtml)
- Thief lets knowledge pass between AIs through speech and observation, with caps on how far it cascades. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)
- Hitman's shared knowledge is refreshed periodically, not instantly, and Absolution's developers said the player can stop information spreading by reacting fast. (Read in full for the first; search snippet for the second) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-); [PC Gamer, Hitman: Absolution preview](https://www.pcgamer.com/hitman-absolution-preview/)
- Metal Gear guards radio command; alerts bring reinforcements. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- Invisible Inc. limits a shout to guards in the same room. (Read in full) — [Game Developer, Invisible Inc. lesson](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them)
- With a shared field, one guard's sighting can inform all guards with no explicit messaging at all. (Read in full, academic prototype) — [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)

### Inferences
- The five named hunters already differ in stats. The sources suggest going further so each changes one rule, still as data on the shared system: a near-sighted teacher with sharp hearing; a sharp-eyed but slow one; a fast boy with a short leash who gives up early (the Working Joe pattern); one who never leaves a post and acts as a human camera; one who checks hiding places.
- Two distinct groups (teachers, rival-school boys) invite the Little Nightmares II and Bully pattern: the boys slack off or wander when no teacher is near and tighten up when one is, and the two groups pass information within their group more readily than across it.
- The whistle and the shout are already Invisible Inc.-style limited alerts. Routing them through the room graph (heard in the same room and through open doors) and giving the player a brief window before others react follows Hitman and Thief.
- A meeting rule adds coordination cheaply: when a wary hunter passes within earshot of a calm one, it passes on the wariness with a visible exchange. Thief caps how far this spreads; one hop is a sensible cap on a small map.
- The 10 s / 5 s "my companion went quiet" rule applies directly to stunned hunters: a boy who was near a stunned friend comes to look.
- A two-line exchange between hunters (a question, then an answer) does more for perceived intelligence than real group planning, per Walsh and Orkin.

### Gaps
- I found no developer source on dog, blind or heavy enemy archetypes specifically; that part of the brief is supported only indirectly.
- No source gave bark counts or frequencies.

---

## AI 7. Cheap techniques suitable for a grid game, and patrol authoring

### Takeaway
Three inexpensive, published techniques cover patrol, search and chase on a tile grid: precomputed distance fields (Left 4 Dead's flow distance), a room-and-choke-point graph (Splinter Cell's TEAS), and decaying per-tile maps that pull guards toward where the player probably is and away from where guards have just looked. On patrols, the weight of evidence favours authored, learnable routes with controlled variation over random wander: consistency is treated as a requirement for stealth by every practitioner source, while randomness is reserved for pacing.

### Cited Findings

**Patrol authoring: predictable versus random**
- Walsh lists consistency as one of four requirements: the player needs some idea of what the AI will perceive and how it will react in order to strategise and improve, so behaviour must be somewhat predictable. He stresses that predictable does not mean repetitive. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Randy Smith's patrol guidance: a guard's lit vision and hearing range are its "territory"; guards should periodically give territory up by turning or walking away, and should periodically walk into the player's short-term cover. Routes with tight timing requirements reduce how stealth-friendly an area is. (Read in full, via Yang) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Hitman NPCs follow predictable routines tied to the setting, which the player observes and then interrupts by manipulating the world. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Invisible Inc. is praised because guard behaviour is consistent enough to predict; its designer found random consequences unacceptable in a game built on planning. (Read in full) — [Game Developer, Invisible Inc. lesson](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them); [Lantz, Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-)
- The opposing concern: academic work notes fixed routes and simple state machines are easy to build but become predictable and repetitive, letting players exploit them. Pure random walk is far worse as a threat: in one experiment it caught the player 4% of the time against 80% for a field-driven guard. (Read in full; research prototype, not a shipped game) — [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)
- A middle ground from research: guard positions stay predictable at a given time, but a player-triggered distraction sends a guard onto a different looped patrol. (Search snippet; I could not confirm which McGill paper this comes from) — [Borodovski and Verbrugge, McGill](https://www.sable.mcgill.ca/~clump/papers/borodovski-16-analyzing.pdf)
- A student developer reports that simple L-shaped and U-shaped patrol paths made guards interestingly harder to read than straight back-and-forth ones. (Search snippet; low authority) — [Uppsala game design student blog](https://babel.speldesign.uu.se/?p=5715)
- Left 4 Dead's "structured unpredictability" is the published model for controlled randomness: events at a random time within a fixed window, layered at several frequencies. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Alien: Isolation mixes hand-placed and dynamically generated points of interest, and limits each sweep to a region. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation); [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)

**Search and chase maps**
- Occupancy maps: keep a probability over the player's possible positions; when sight is lost the last known tile is the peak, and the probability spreads to neighbouring unseen tiles over time. Attributed to Damián Isla ("Probabilistic Target-Tracking and Search Using Occupancy Maps", AI Game Programming Wisdom 3) and his stealth game Third Eye Crime (2013). (Search snippets and a forum explanation; I could not open a primary source) — [GameDev.net forum thread](https://gamedev.net/forums/topic/594674-ai-searching-for-the-player-intelligently/?page=1); [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)
- A hobby reimplementation describes the practical loop: the map is culled by what guards can see and hear, and a guard with no sight of the player heads to the highest-probability point. (Search snippet) — [vvgfx, "Building smart AI"](https://vvgfx.github.io/building-smart-ai)
- Staleness: each region's score grows with time since a guard last saw it, pulling guards toward neglected areas (Al Enezi and Verbrugge, 2020 and 2023, as cited). (Read in full) — [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)
- Composite potential fields (2025 paper; grid version uses 4-neighbour moves on a walkable/blocked grid): three per-tile values. Information: on detection, set by a breadth-first flood from the player's tile with strength 5.0 falling off by 0.9 per step. Confidence: each guard adds 1.0 falling off by 0.8 per step around itself, marking recently covered ground. Connectivity: a static score that is higher for dead ends and corridors. All decay by 0.95 per tick. Each guard steps to the neighbour with the lowest smoothed combined score. The weight on the player-scent field jumps to 0.9 on detection and relaxes to 0.4. (Read in full) — [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)
- Reported grid results: capture rate 0.80 for the potential field, 0.56 for staleness, 0.12 for a plain state machine, 0.04 for random walk, 0.95 for a cheating guard that knows the player's position. The paper has no separate patrol, search or chase states, reports no runtimes, and some of its coverage figures are unexplained, so treat the numbers with caution. (Read in full) — [Xu and Verbrugge, arXiv 2508.18527](https://arxiv.org/html/2508.18527v1)

**Precomputed structure**
- Flow distance: Left 4 Dead precomputes travel distance from the start to every area and uses it to place enemies and items and to tell "ahead of" from "behind" the players. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Room graph: Blacklist's TEAS divides the world into areas joined by choke nodes, with per-area metadata (size, type, how many NPCs should enter). It drives sound distance, covering exits and recognising dead ends. Walsh says it suits indoor spaces with well-defined rooms best, and describes how it could be generated by placing choke nodes and flood filling. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Hitman keeps a 2D reasoning grid for walkability, sight tests and tactical spots, precomputes crowd escape paths to each exit with a Dijkstra variant, and updates distant NPCs less often. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Thief scales the detail and frequency of visibility updates with game state and caches values between think cycles. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-)

### Inferences
- Replacing random wander near spawn with authored loops is the change the practitioner sources most clearly support. Random wander gives the player nothing to learn, cannot be balanced with Smith's "give up territory" rule, and in the one measured comparison is almost harmless as a threat.
- A recipe that keeps runs fresh without losing learnability: each hunter has two or three authored loops (L or U shaped, passing through the player's short-term cover, each with a pause-and-turn point); it picks one at the start of the run or switches on a bell or heat step; dwell times vary within a narrow window in the Left 4 Dead manner. The player learns the set, not a single script.
- With doors as the choke points, a 38 x 36 map needs a room graph of only a few dozen nodes, generated once by flood fill. The same graph serves sound distance, exit covering, director hints and spreading alerts.
- Cost is negligible at this size: one breadth-first flood over at most 1,368 tiles per sighting, and one decay pass a few times a second rather than every frame.
- The research paper's emergent no-state approach conflicts with the readability lessons above. The fields are better used inside the existing states as the "where next" chooser: scent field for search targets, "recently checked" field so two hunters do not search the same room.
- The cheating upper bound (0.95) against the fair field's 0.80 suggests a non-cheating search can be nearly as effective, so there is no need to cheat.

### Gaps
- I could not open Isla's Third Eye Crime paper or talk (the AAAI page blocked automated access), so the occupancy-map description is second-hand.
- I did not find a Game AI Pro chapter specifically on stealth search; the free chapters I confirmed are Walsh (perception, read in full) and Orkin (dialogue, opening only).
- No shipped-game developer source compared authored and random patrols directly; the conclusion is assembled from consistency principles plus one academic experiment.

---

## Level design 1. What principles make stealth levels great?

### Takeaway
The clearest framework is Randy Smith's: a level is a patchwork of stealth-friendly and stealth-hostile patches, the player's route is a chain of friendly patches, and the designer balances by adding or removing patches, always leaving at least one path that needs no failure. Hitman and Dishonored add loops, layered public-to-private rings and spaces that make sense as real places.

### Cited Findings

**Randy Smith, "Level Building for Stealth Gameplay" (GDC 2006), as analysed by Robert Yang. Timeless.**
- The talk is catalogued in the GDC Vault under the Game Design track, 2006. (Search snippet) — [GDC Vault listing](https://gdcvault.com/play/1013211/Level-Building-for-Stealth)
- Stealth has a narrow band of failure; that tension is the genre's core. Three consequences: provide a zero-failure path (or make the player believe one exists) so they commit to a plan; use the level to help failing players recover; avoid instant fail. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Areas "afford" stealth along several dimensions (Yang labels them positive or negative valence). Opacity: can the player scout freely, or are there blind corners. Shadow: safe from sight or exposed. Noise: loud floors (metal, marble, water) should be well lit so the hazard is visible; quiet floors (carpet, grass) can be dark. Territory: a guard's vision and hearing zone is hostile and should periodically be given up. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Cover vocabulary: soft cover blocks only NPC sight (shadow, bushes); hard cover blocks everyone's sight (walls); short cover is safe until a guard patrols into it; long cover is safe indefinitely; "ring around the rosie" is a central obstacle a hunted player can circle to evade a moving guard. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Balancing: if an area is too easy from one direction, add hostile elements or remove friendly ones, and the reverse. Chart routes assuming a player with low health and no tools. Fewer routes, or routes with tight timing, reduce stealth affordance. Build, populate, playtest, then balance. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Never join two hostile areas directly: a detected player is chased into the next one ("out of the frying pan and into the fire"). Put a shadowy circling buffer between them. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- "Orbits" (Yang's term): surround the target with a hostile shell that has at least one weak point; inside, place rings of friendly areas overlooking the hostile target so the player circles it gathering information; alternating hostile and friendly rings mark each layer of security. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Smith's stated aim is to create the illusion of a securely guarded area that is nonetheless breachable. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- An academic summary of Smith: a level is stealth-friendly when the tools that reduce detection outweigh the environmental challenges that raise it. (Search snippet) — [Tremblay et al., McGill, AIIDE paper](https://www.cs.mcgill.ca/~jtremb59/Papers/AIIDE-Grammar-Guard.pdf)
- Players under pursuit ask concrete questions: how far is far enough, how loud is this floor, is there a room to duck into. The level must make the answers readable. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)

**Hitman (2016 to 2021), IO Interactive. Timeless.**
- "Snail house": Sapienza and Hokkaido wrap around themselves in a spiral, with layers joined by slopes and stairs; this makes them feel bigger than they are, and the player is not sent back over old ground. Attributed to lead level designer Torbjørn Christensen. (Read in full) — [80 Level, "The snail structure of Hitman's levels"](https://80.lv/articles/the-snail-structure-of-hitmans-levels)
- "Swiss cheese": creative director Christian Elverdam's term for a large space made of many interconnected routes, with Sapienza as its high point; a stated goal was that players never get lost. (Search snippets) — [PC Gamer, "The making of Sapienza"](https://www.pcgamer.com/the-making-of-sapienza-hitmans-best-level); [Wikipedia, Sapienza (Hitman)](https://www.wikipedia.org/wiki/Sapienza_(Hitman))
- Mette Podenphant Andersen's six space types (GDC 2019). Public: basic (few rules, no enforcers, for orientation), purpose (alleys that nudge), rule (familiar places with implied rules and enforcers, good for teaching trespass safely). Private: basic (low-danger trespass, also a breather), professional (kitchens and the like), personal (rare, reveals the target; she says there should not be many). Players read what is allowed from resemblance to real places and from whether enforcers are present. (Read in full) — [Game Developer, "Mapping out the subtle social cues throughout Hitman's level design"](https://www.gamedeveloper.com/design/mapping-out-the-subtle-social-cues-throughout-i-hitman-i-s-level-design)
- Hitman 2 found large public areas can keep players engaged without any trespassing. (Read in full) — [Game Developer, Hitman social cues](https://www.gamedeveloper.com/design/mapping-out-the-subtle-social-cues-throughout-i-hitman-i-s-level-design)

**Dishonored 2, Clockwork Mansion (2016), Arkane. Timeless principles, AAA execution.**
- Lever-pulled room transformations, a "backstage" behind the walls, and rooms that keep sensible real-world functions (kitchen under the dining room). Every backstage space was visually connected to the big rooms so players keep a mental map. The team avoided long, tight, winding passages as the surest way to confuse. (Read in full) — [Game Developer, "Level Design Deep Dive: Dishonored 2's Clockwork Mansion" (Christophe Carrier)](https://www.gamedeveloper.com/design/level-design-deep-dive-i-dishonored-2-s-i-clockwork-mansion)
- The level had to support many play styles at once and can be finished without the target ever knowing the player was there. (Read in full for the first; search snippet for the second) — [Game Developer, Clockwork Mansion](https://www.gamedeveloper.com/design/level-design-deep-dive-i-dishonored-2-s-i-clockwork-mansion); [GamesRadar, "The genius of Dishonored 2's Clockwork Mansion"](https://www.gamesradar.com/the-genius-of-dishonored-2s-clockwork-mansion)

**Other acclaimed levels**
- Thief II's "Life of the Party" is praised for letting the player cross a whole district of rooftops, past a bank and several manors, to a guarded tower; "First City Bank and Trust" is praised as the standout heist and for rewarding smart tool use. Thief levels are praised for resembling real places rather than corridors. (Search snippets of retrospectives and a fan analysis; opinions differ on which is best) — [NME, Thief 2 retrospective](https://www.nme.com/features/why-thief-2-the-metal-age-remains-the-best-stealth-game-ever-made-3189680); [Vent Crawlers blog](https://ventcrawlers.blogspot.com/2020/03/the-almost-perfect-level-design-of.html)
- The Last of Us's financial district encounter: a compact space with a two-storey building, central cover and side routes that add tension and a way to escape or survey; the lesson drawn is to give players room to experiment. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Mark of the Ninja: open-world 2D levels were abandoned; the ideal encounter is about one screen plus 0.5 to 0.75 of a screen in any direction, because players struggle to hold larger 2D spaces in mind. (Read in full) — [Game Developer, Mark of the Ninja rules](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Levels must allow scouting; third-person shows the vicinity but not what is ahead, so corner peeks and remote scouting fill the gap. (Read in full) — [Game Developer, "Examining the essential building blocks of stealth play"](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play)
- Robert Yang, cited by GMTK: removing guards depopulates a level and cuts the connections between systems, making it boring. (Search snippet) — [GMTK, "The Five Types of Stealth Game Gadget", episode listing](https://thetvdb.plex.tv/series/game-makers-toolkit/episodes/7701488)

### Inferences
- Smith's vocabulary can be used as an audit of the existing school map: tag each room, corridor stretch and yard area as friendly or hostile on sight lines, floor noise and patrol coverage, then check (1) at least one chain of friendly areas from start to staff room, to shed, to gate; (2) no two hostile areas share a door without a buffer; (3) a circling obstacle near each hostile area so a chase can be broken.
- "Ring around the rosie" matters more than usual here because the player outruns every hunter: any loop lets a chased player escape, any dead end does not. Loops (a corridor ring, a block of lockers, a playground structure) are therefore the main difficulty dial, and dead-end rooms are where hunters covering exits become dangerous.
- The map already has an orbit shape in principle: a building, a playground and a front yard around two guarded objectives. The staff room and shed should each sit in a hostile core with friendly pockets overlooking them.
- Stunning hunters with thrown balls is temporary, which fits Yang's point: the level never depopulates.
- With an over-the-shoulder camera in a raycast world, "opacity" comes from door windows, open doorways and long corridor views; these are the player's scouting tools since they cannot see past corners ahead.
- One 38 x 36 map is close to Mark of the Ninja's finding that encounters should be small enough to hold in the head. That is a strength for learnability.

### Gaps
- I did not read Smith's own slides; everything is via Yang's write-up and brief citations. Yang says "valence" and "orbits" are his own labels.
- I found no designer-level analysis of Thief's "The Sword", Metal Gear Solid's Shadow Moses, Dishonored 2's "A Crack in the Slab", or Splinter Cell Chaos Theory's Bank and Lighthouse.
- The Level Design Book's stealth page returned "not found" at the address I tried.
- The PC Gamer Sapienza feature was truncated; "swiss cheese" details rest on search summaries.

---

## Level design 2. How do good levels teach without tutorials, how do campaigns escalate, and how is one small map made replayable?

### Takeaway
Teaching is done by safe, familiar spaces, by making systems visible before the player acts, and by cheap failure. Escalation is done by adding enemy types and behaviours rather than raising numbers. Replayability of a single map, which is what the target game needs most, comes from three published sources: rule-changing replays of the same space (Hitman), a pacing director that moves the peaks (Left 4 Dead), and enemy behaviours that unlock as the player succeeds (Alien: Isolation).

### Cited Findings

**Replaying one map**
- IO's Mattias Engström says replayability is considered from the very conception of a Hitman level. (Search snippet of an interview) — [PC Gamer, "How IO made the Hitman trilogy"](https://pcgamer.com/how-io-made-the-hitman-trilogy-its-stealth-masterpiece)
- Hitman's Escalations replay the same level under added rulesets that force creativity or test mastery of the mechanics and the map. (Search snippet) — [GameSpot, on Hitman 3's Escalation missions](https://gamespot.com/articles/you-have-to-play-hitman-3s-escalation-missions/1100-6486801/)
- Completing challenges raises a level's mastery, which unlocks new starting locations and loadout options that change the experience. (Search snippet) — [GameSpot, Hitman 3 review](https://Gamespot.com/reviews/hitman-3-review-perfect-execution/1900-6417632/)
- Hitman's Freelancer mode was built to extend the main game's replayability further. (Search snippet) — [GLHF interview on Freelancer](https://videogames.si.com/features/hitman-freelancer-interview)
- Left 4 Dead lists replayability as a core AI goal and achieves it on fixed maps through "structured unpredictability": population and events vary in time and place within designer-set limits, and the pacing director means peaks differ in timing and location on every playthrough. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Alien: Isolation ships at least 12 director configurations and uses different ones in different places, some where the alien only lurks, some aggressive. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Clockwork Mansion: real-world room logic lets players replay without objective markers, and the level supports many play styles (with or without powers, with or without being seen). (Read in full) — [Game Developer, Clockwork Mansion](https://www.gamedeveloper.com/design/level-design-deep-dive-i-dishonored-2-s-i-clockwork-mansion)
- Blacklist expects players to learn its systems over repeated play, with higher difficulties testing that knowledge by sharpening senses and removing blind spots. (Read in full) — [Thompson, Blacklist article](https://www.gamedeveloper.com/design/bringing-balance-to-stealth-ai-in-splinter-cell-blacklist)
- Invisible Inc. takes the opposite route to variety, procedural levels, and bars replaying failed missions on harder settings. (Read in full) — [Game Developer, Invisible Inc. lesson](https://www.gamedeveloper.com/design/lesson-the-problems-of-modern-stealth-design-and-how-invisible-inc-solves-them)

**Teaching without tutorials**
- Hitman's "public rule" spaces are described as safe places to teach trespassing, because players already know the real-world rules. (Read in full) — [Game Developer, Hitman social cues](https://www.gamedeveloper.com/design/mapping-out-the-subtle-social-cues-throughout-i-hitman-i-s-level-design)
- Mark of the Ninja shows vision ranges and sound rings before the player commits, and places a checkpoint between every meaningful encounter so players experiment instead of repeating one safe tactic; fast reloads were a priority. (Read in full) — [Game Developer, Mark of the Ninja rules](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Blacklist's specific first-time barks teach cause and effect (running makes footstep noise) and then fade to generic ones. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Tarsier (Little Nightmares II) deliberately explains very little; players learn by careful observation. (Search snippet) — [PlayStation Blog, Little Nightmares II](https://blog.playstation.com/?p=346158)

**Escalation**
- Hello Neighbor uses a different, weaker AI early so players can learn how to play against the Neighbor. (Read in full) — [Game Developer interview](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- Alien: Isolation escalates by unlocking behaviours when the player succeeds with a tactic, plus campaign checkpoints that unlock the rest. Its difficulty levels change senses and pacing (Novice cuts vision and movement hearing by over a third; harder settings shorten rest time and tighten the patrol region), not numbers of enemies. (Read in full) — [Thompson, "The Perfect Organism"](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation); [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Batman: Arkham City's Mr Freeze fight reuses every stealth mechanic the game has taught against one stronger foe, as a final exam. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Thief: Deadly Shadows' "Robbing the Cradle" inverts the series rule that light is hostile and dark is safe, late in the game. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Thief II's bank level is described as a difficulty step that rewards skilled use of tools already learned. (Search snippet) — [Vent Crawlers blog](https://ventcrawlers.blogspot.com/2020/03/the-almost-perfect-level-design-of.html)

### Inferences
- A replay ladder for one school map, in Hitman's manner: the same level under added rules (no hiding, never seen, under par, no stuns), alternative starting points (front yard, playground, a classroom), and alternative objective placements (the phone in a different room, the key on a hunter). Each is content with almost no new art.
- Mixing which patrol loops hunters use per run, and adding a pacing director, changes how each run unfolds without changing what the player has learned about each hunter, which is Booth's "pacing, not difficulty".
- If a short campaign is preferred, the same map can escalate across "days": day 1 with two slow hunters; then one new rule per day (a new hunter type, noisy floors, lights off, a locked door, a bell schedule); a late day that inverts a learned rule; a final day that tests everything. Alien: Isolation's difficulty table suggests scaling senses and rest time, not hunter count, which keeps computation flat.
- Unlocking hunter behaviours as the player succeeds (locker checks after repeated locker escapes) gives escalation inside a single run or across runs, provided it is announced.
- A par time already exists; challenge variants built on it (under par, par with no detection) are the cheapest mastery targets.

### Gaps
- All Hitman replayability findings are search snippets of interviews and reviews; I did not read the full pieces.
- I found no developer source that lays out a full stealth campaign difficulty curve with numbers.
- Thief's and Metal Gear Solid's own tutorial levels were not covered by any source I read.

---

## Level design 3. Real-world, mundane locations, and school or institutional stealth levels

### Takeaway
Familiar places do design work for free: players already know which rooms are public, which are private, and what each is for, so they can predict guards and plan routes. Evidence on school-set stealth specifically is thin and mostly descriptive; Bully is the richest example of a school whose timetable and authority figures are game systems.

### Cited Findings
- Yang, extending Smith: privacy and function are culturally encoded. Public spaces (halls, courtyards) are patrolled; private ones (bedrooms, bathrooms, closets) hold vulnerable occupants; storage rooms are rarely visited. Ornament communicates what a space affords. His summary line: "A level is a place." (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Hitman: players infer what is allowed from a space's resemblance to everyday settings; a kitchen communicates its own social rules. The framework draws on Goffman's front stage and backstage. (Read in full) — [Game Developer, Hitman social cues](https://www.gamedeveloper.com/design/mapping-out-the-subtle-social-cues-throughout-i-hitman-i-s-level-design)
- Clockwork Mansion: even a fantastical house keeps believable room functions, which is what lets players navigate it. (Read in full) — [Game Developer, Clockwork Mansion](https://www.gamedeveloper.com/design/level-design-deep-dive-i-dishonored-2-s-i-clockwork-mansion)
- Thief levels are praised for feeling like real places rather than game corridors. (Search snippet) — [PC Gamer, "Thief's brilliant subtlety is still unmatched"](https://www.pcgamer.com/au/thiefs-brilliant-subtlety-is-still-unmatched-18-years-later/)
- Hitman: Blood Money's suburban party and Deus Ex: Mankind Divided's party stage both use an ordinary social gathering with restricted back rooms where odd behaviour is noticed more readily. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Hitman NPC routines are tied to the setting (serving drinks, cooking, guarding entrances) and are predictable but interruptible. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)

**School and institutional examples**
- Bully (2006): a trouble meter tracks heat from rule-breaking; at its top level all nearby prefects, teachers and police give chase. It drains when the player hides or stays out of sight; lockers and bins are hiding places; attending class or entering the dorm reduces it. Classes run on a timetable signalled by a bell; skipping makes the player truant and chased by prefects. (Search snippets of fan wikis, so community-sourced) — [Bully Wiki, Trouble Meter](https://bully.fandom.com/wiki/Trouble_Meter); [Bully Wiki, Hiding](https://bully.fandom.com/wiki/Hiding); [Bully Wiki, Class schedule](https://bully.fandom.com/wiki/Class_schedule)
- Little Nightmares II's School chapter: the Teacher is the main threat, with Bullies who patrol and set traps and behave only in her presence. One preview found the chapter leaned on platforming and combat, which it judged less satisfying than the stealth and puzzle sections elsewhere. (Search snippets) — [Wikipedia, Little Nightmares II](https://www.wikipedia.org/wiki/Little_Nightmares_2); [GameSpot preview](https://www.gamespot.com/articles/i-hope-that-most-of-little-nightmares-2-isnt-like-the-school-level/1100-6486212/)
- Hello Neighbor's suburban house: design starts from the house's physical rules, puzzles are built on them with several solutions each, and the tone moved from horror to cartoonish suspense. (Read in full) — [Game Developer interview](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)

### Inferences
- A school maps cleanly onto Hitman's six types: front yard and playground (basic public, for orientation); corridors (public purpose); classrooms and library (public with rules); supply closets and toilets (basic private, breathers); staff room and caretaker's shed (private professional or personal, the rare high-stakes rooms). The two objectives are already in the right kind of room.
- The setting suggests who belongs where, which gives authored patrols their logic for free: teachers circulate between staff room, corridors and classrooms; the rival-school boys are themselves intruders, so they plausibly hang around the playground, yard and back corners and avoid teachers.
- Bully's timetable is the school setting's unique asset: a bell that changes where hunters stand and which rooms are safe.
- Locker hiding is an established school-stealth convention (Bully), and Alien: Isolation shows how to keep lockers from being a guaranteed win.
- The Little Nightmares II criticism is a warning that a school level loses its appeal when it tips from sneaking into fighting; stuns should stay brief and costly.

### Gaps
- I found no developer talk or detailed analysis of a school-set stealth level. Persona, Yandere-style school sims and Among the Sleep produced no usable sources in my searches.
- Bully details come from fan wikis via search summaries and should be checked before being relied on.
- No source measured whether mundane settings improve readability; the claim is designers' reasoning, not data.

---

## Level design 4. Objectives design

### Takeaway
The strongest objective structures make the player choose between staying longer for more reward and leaving while it is safe, put pressure near the goals rather than on top of them, and give several ways to reach each goal. Published detail here is thinner than for AI.

### Cited Findings
- Invisible Inc.'s rising security level exists to stop slow, risk-free play and to give every move a long-term cost; the inspiration was roguelike hunger clocks and time pressure in X-COM, FTL and Spelunky. The compelling choice is staying for more loot versus getting out. (Read in full; the loot-versus-exit framing is from a review seen as a search snippet) — [Lantz, Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-); [Daily Bruin review](https://dailybruin.com/2015/05/25/video-game-review-invisible-inc/)
- Lantz notes some players disliked the alarm, and that renaming it from "alarm" to "security level" and explaining it in the fiction reduced the negative reaction. (Read in full) — [Lantz, Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-)
- Alien: Isolation makes objectives dangerous by having the alien patrol a ring around the player's objective. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Hitman's world objects can be tampered with to interrupt routines (overflow a sink, turn off a motor, play a tape); some interruptions are immediate, others delayed so the target reaches the payoff sooner. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Hitman's challenges and mastery unlocks give the same level many secondary goals. (Search snippet) — [GameSpot, Hitman 3 review](https://Gamespot.com/reviews/hitman-3-review-perfect-execution/1900-6417632/)
- Hitman's "private personal" spaces, where the target is revealed, should be rare so they feel special. (Read in full) — [Game Developer, Hitman social cues](https://www.gamedeveloper.com/design/mapping-out-the-subtle-social-cues-throughout-i-hitman-i-s-level-design)
- Smith's orbit structure places the objective in a hostile core that the player circles and studies before entering. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Hello Neighbor designs backward from the goal through its prerequisites (key, planks, door) and offers several solutions per puzzle. (Read in full) — [Game Developer interview](https://www.gamedeveloper.com/design/designing-a-domestic-hunter-killer-thriller-the-i-hello-neighbor-i-way)
- Deus Ex: Mankind Divided's party encounter adds a timed sub-task: distract a guest, deal with the target, hide the evidence before the guest returns. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Call of Duty 4's "All Ghillied Up": a mistake leads to a fight, not a restart, and the level alternates build-up and release. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)
- Left 4 Dead places items using precomputed flow distance along the escape route. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)

### Inferences
- The existing structure (phone, then key, then gate) is already a Hello Neighbor-style prerequisite chain. The sources suggest two upgrades: more than one way to obtain each item, and a consequence for taking each one (the missing phone noticed, the shed door left open) so the return leg through the school is tenser than the way in.
- That return leg is the "backtracking through alerted space" idea in the brief. I found no source that discusses it directly; it follows from Blacklist's changed-object events and Metal Gear's Caution phase.
- Optional collectibles become real decisions only if staying costs something. A par timer already does this; a rising heat value would do it more visibly.
- The front gate as the single exit is a natural place for exit-covering behaviour at high heat, which the player should be warned about in advance in the Invisible Inc. manner.

### Gaps
- I found no developer source on Hitman's mission stories as an objective system, on optional loot design in Thief, or on backtracking exits. These parts of the question are largely unanswered by sources.
- No numbers on how many optional objectives or collectibles acclaimed levels use.

---

## Level design 5. Dynamic level state: lights, doors, alarms, schedules and routines

### Takeaway
Levels feel alive when the player can change them and the guards notice, and when the level changes on its own in ways the player can learn. Predictable, announced change is consistently preferred over random change.

### Cited Findings
- Blacklist: doors, windows and lights keep their last known state; a change creates a timed event one NPC investigates, with a line of dialogue and a sweep animation. Developers rated it their best value system. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Yang on doors: Smith treated doors as hostile, Yang as mixed, because a guard is vulnerable while opening one. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Alien: Isolation chose the opposite for hiding: opening and closing lockers, doors and vents does not alert the alien, while footsteps at three loudness levels do. (Read in full) — [Thompson, "Revisiting"](https://www.gamedeveloper.com/design/revisiting-the-ai-of-alien-isolation)
- Doors and windows are the choke points of Blacklist's room graph, used for sound travel and for guards covering exits. (Read in full) — [Walsh, Game AI Pro 2, ch. 28](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter28_Modeling_Perception_and_Awareness_in_Tom_Clancy's_Splinter_Cell_Blacklist.pdf)
- Light as a level tool: Thief biases the player's visibility toward the floor light under them; Mark of the Ninja makes light binary and shows how far the sound of smashing a light will carry before the player does it. (Read in full) — [Leonard, Game Developer](https://www.gamedeveloper.com/programming/building-an-ai-sensory-system-examining-the-design-of-i-thief-the-dark-project-i-); [Game Developer, Mark of the Ninja rules](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Flooring as level state: loud surfaces should be lit so players see the hazard; quiet ones can be dark. (Read in full) — [Yang, Radiator blog](https://www.blog.radiator.debacle.us/2011/07/dark-past-part-4-useful-post-or-randy.html)
- Alarms and escalation: Invisible Inc.'s published steps (firewalls up at level 2, extra patrol at level 3) are announced in advance by tooltip. Metal Gear's alert brings reinforcements and its caution phase keeps extra guards on patrol. Hitman's "evacuate" situation moves the VIP to a designer-marked safe room. (Read in full) — [Lantz, Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-alarm-systems-in-klei-s-i-invisible-inc-i-); [Game Developer, building blocks](https://www.gamedeveloper.com/design/examining-the-essential-building-blocks-of-stealth-play); [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Routines: Hitman NPCs follow setting-specific loops the player can observe and interrupt. (Read in full) — [Thompson, "The AI of Hitman (2016)"](https://www.gamedeveloper.com/design/the-ai-of-hitman-2016-)
- Schedules: Bully's bell-driven timetable changes what the player is allowed to be doing and where, with truancy as an offence. (Search snippet, fan wiki) — [Bully Wiki, Class schedule](https://bully.fandom.com/wiki/Class_schedule)
- Timed pressure built from layered random intervals: Left 4 Dead's mobs every 90 to 180 seconds. (Read in full) — [Booth slides](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf)
- Clockwork Mansion's reconfiguring rooms required AI movement to work in every configuration, and AI to behave sensibly when trapped. (Read in full) — [Game Developer, Clockwork Mansion](https://www.gamedeveloper.com/design/level-design-deep-dive-i-dishonored-2-s-i-clockwork-mansion)
- Thief: Deadly Shadows' "Robbing the Cradle" uses pulsing, flickering lights timed with sound as an environmental hazard. (Read in full) — [Game Developer, "7 great stealth encounters"](https://www.gamedeveloper.com/design/7-great-stealth-encounters-in-games-that-are-worth-studying)

### Inferences
- A school bell is a ready-made, in-fiction, learnable schedule. With a 180 s par, one or two bells per run would be enough: each bell swaps hunters between authored patrol loops, briefly masks noise, and is announced, so the player can plan around it. It combines Bully's timetable, Hitman's routines and Left 4 Dead's timed pressure, and it also serves replayability if the bell time varies within a fixed window.
- Tile state that hunters remember (door open or closed, light on or off, item present or missing) is a few bytes per tile and yields a distraction tool, a visible sign of hunter intelligence, and the tenser return leg described above.
- Doors gain three roles at once under the room-graph model: they muffle sound when closed, they are the spots hunters cover, and their state is a clue.
- Whether doors and lockers make noise is a real design fork: Alien: Isolation makes them silent to keep hiding viable; Blacklist makes changed doors noticeable. A middle path is silent to use, but visible afterwards if left in the wrong state.
- Any change to walkability (a locked door, a shutter) must be reflected in the room graph and distance fields; on a map this size, recomputing on change is cheap.

### Gaps
- No source gave timings for light-switch or door-noise mechanics.
- I found no developer discussion of bell or class-change schedules as a stealth device; the Bully material is descriptive and community-sourced.
- Hitman's schedules are covered as routines, not as timed level-wide events; I found nothing primary on timed set-pieces.
