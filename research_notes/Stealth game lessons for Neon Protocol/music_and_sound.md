# Music and sound design in acclaimed stealth games, and what is practical for a small Flutter/Flame web game

Research date: 24 Dec 2026. Reading notes for the report writer:

- "(snippet)" after a source means the claim comes from a search-result summary of that page; the page itself was not opened or blocked the fetch (HTTP 403/404). Treat these as likely correct but unverified against the full text.
- No direct quotes are used; everything is paraphrased.
- Several famous claims in the brief could not be sourced in this pass. They are listed under Gaps instead of being repeated as fact.
- Project context used in the Inferences (from the coordinator's code survey, not from the web): the game is third-person over-the-shoulder; audio today is 15 CC0 sound effects plus one birdsong ambience loop, no music, nothing reacts to alert state, no noticed/spotted sting, no stereo panning (distance volume falloff only), and the player's footsteps are silent although the game has creep/walk/run paces and a noise meter. There are five named hunters (two teachers, three rival schoolboys), two of whom call others with a whistle or shout; none has spoken or written lines. Tone is a dry British school caper at the end of the school day; being caught is "Detention". Each hunter has suspicion 0..1 (investigate at 0.4, chase at 1.0) and states patrolling, searching, looking around, chasing, stunned.

## 1. Which stealth soundtracks and soundscapes are most praised, and why?

### Takeaway
The most praised stealth audio is rarely "a good soundtrack" in the album sense: it is a sparse ambient bed that leaves room for information-carrying sounds, plus a small number of unmistakable state-change cues. Thief, Mark of the Ninja, Alien: Isolation, Monaco and Untitled Goose Game all share the same shape: quiet (or silent) by default, loud only when the game state changes.

### Cited Findings

**Thief: The Dark Project (1998) - ambience instead of music, sound as the core design pillar**
- Lead programmer Tom Leonard's 1999 postmortem says project director Greg LoPiccolo wanted an aural environment that both enriched the world and was part of the gameplay, credits audio designer Eric Brosius with delivering it, and states that sound plays a more central role in Thief than in any other game he can name - [Game Developer, Thief postmortem, 9 Jul 1999](https://www.gamedeveloper.com/design/postmortem-i-thief-the-dark-project-i-)
- Brosius's ambient soundtrack is built from looped low drones and buzzes; he said he aimed to blur the boundary between ambient sound and music, and that the simplicity of what you hear draws you in and makes you more aware of your surroundings - [PC Gamer US, "The Sound of Silence", Dec 2018 (snippet)](https://www.pressreader.com/usa/pc-gamer-us/20181204/282389810507668)
- Brosius described Thief as the first stealth game that was truly going to depend on audio cues - [PC Gamer US, "The Sound of Silence" (snippet)](https://www.pressreader.com/usa/pc-gamer-us/20181204/282389810507668)
- A PC Gamer writer lists what the ambience is made of: reverberating tunnels, sacred-sounding chanting, distant industrial rumble, humming electrical equipment and a constant low drone in the dark; fans loop these beds for hours on YouTube - [PC Gamer, Thief audio loops](https://www.pcgamer.com/help-i-cant-stop-listening-to-audio-loops-from-the-thief-games-on-repeat)
- A fan researcher traced many of the game's sampled sounds to Korg M1 synthesizer presets, i.e. the celebrated soundscape was made largely from stock synth patches - [PythonBlue on Patreon (snippet)](https://www.patreon.com/PythonBlue/posts/thief-dark-part-82043973)

**Mark of the Ninja (2012) - dynamic range as the design rule**
- Klei audio designer Matthew Marteinsson's rule: every sound must either build the world or inform the player; if everything is loud, players tune out and can no longer read important changes, so quiet is treated as a tool - [Designing Sound, "The Dynamics of Mark of the Ninja", 17 Jun 2013](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Each world has a low-key ambient bed that often blends into environmental sound, so music is not constant; hidden/planning phases are deliberately sparse (guard footsteps, laser hum, idle chatter), and a loud busy soundscape signals that planning time is over - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Guards have movement foley so they are audible; the ninja has no movement sound at all, which reinforces his stealth and keeps the channel clear for threat sounds - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)

**Alien: Isolation (2014) - a fully interactive score driven by threat parameters**
- Creative Assembly's James Magee says game parameters such as Stealth, Threat and an obstructed-distance-to-alien value drove a highly dynamic music system; Haydn Payne gives the example that when the player hides in a locker the music is almost ambient while the alien is far away and rises in intensity as it approaches; tracks were composed "vertically" so layers can dial suspense up as the threat nears or becomes aware - [AudioTechnology, "Listen or Die" (snippet; fetch blocked)](https://audiotechnology.com/?p=29542)
- Composers Joe Henson and Alexis Smith (The Flight) say that apart from cutscenes and scripted cues the whole score was interactive, and that they delivered music in a kind of kit form which the audio team played back according to the alien's position and whether it knew where the player was - [Den of Geek interview (snippet)](https://www.denofgeek.com/games/the-flight-interview-alien-isolation-composing-for-video-games/); [MCV/Develop, "The music of Alien: Isolation" (snippet)](https://mcvuk.com/development-news/the-music-of-alien-isolation/)
- The team warned against over-scoring: if the music reacts too eagerly it tells the player exactly where the creature is - [MCV/Develop, "18 things we learned about Alien: Isolation" (snippet)](https://www.mcvuk.com/development-news/18-things-we-learned-about-alien-isolation-last-night/)
- Sound designer Sam Cooper: timing is critical, because a cue landing a second or two late can turn horror into comedy; the team processed audio in real time rather than baking effects into assets, and leaned on psychoacoustics (conditioning, misdirection, instinctive reactions to certain sounds) to make ordinary objects feel menacing - [MCV/Develop, 16 Jul 2014](https://mcvuk.com/development-news/how-alien-isolation-is-using-audio-to-manipulate-player-emotions)
- A PC Gamer writer says the sound design builds such a complete picture (for example the creature's rasping breath outside a locker) that he barely needs to look at the screen; audio director Jeff van Dyck says the first version of the alien sounded wrong, like a heavy mechanical robot, and had to be reworked - [PC Gamer, "Seeing with your ears"](https://pcgamer.com/the-audio-of-alien-isolation)

**Monaco: What's Yours Is Mine (2013) - silent-film piano, near-silence, then chaos**
- Creative director Andy Schatz wanted a sneaky, playful mood rather than adrenaline heist music, and chose silent-film ragtime because sped-up it has a farcical quality; he argued that simple abstract graphics leave room for imagination and a lone piano helps players fill it in - [Kotaku, "The wonderful, rare sloppiness of the Monaco soundtrack"](https://kotaku.com/the-wonderful-rare-sloppiness-of-the-monaco-soundtrack-498904470)
- The score is mostly sparse with long near-silent stretches; when guards spot the thieves it switches abruptly to hurried glissandos and stomping chords - [Kotaku](https://kotaku.com/the-wonderful-rare-sloppiness-of-the-monaco-soundtrack-498904470)
- Austin Wintory deliberately kept the performance human and imperfect (rushing, dragging, pedal noise) so it feels like a pianist in the room; much of the fast material was recorded slower and then sped up; the piano was sampled from a cheap, warbly upright - [Kotaku](https://kotaku.com/the-wonderful-rare-sloppiness-of-the-monaco-soundtrack-498904470); [YourClassical/Top Score, 31 May 2013 (snippet)](https://www.yourclassical.org/story/2013/05/31/austin-wintory-and-monaco-whats-yours-is-mine-on-top-score)

**Untitled Goose Game (2019) - public-domain piano cut into reactive stems**
- Composer Dan Golding recorded a low-energy and a normal-energy performance of six Debussy Preludes (12 base tracks) and split each into stems; the game maps stem sets to three states: silence while the goose wanders, low energy while it is scheming, and the active version when it is being chased - [Game Developer, "Getting goosey with Debussy"](https://gamedeveloper.com/audio/getting-goosey-with-debussy-creating-an-adaptive-score-for-i-untitled-goose-game-i-)
- Golding exported each stem with a long reverb tail so overlapping stems sound like a held sustain pedal, which is what lets the score switch state almost instantly without sounding cut - [Game Developer](https://gamedeveloper.com/audio/getting-goosey-with-debussy-creating-an-adaptive-score-for-i-untitled-goose-game-i-)
- Reports of granularity differ: "hundreds" of files of about two beats each in one account, single-beat stems with the longest about 478 ms in another - [Wikipedia, Untitled Goose Game (snippet)](https://en.wikipedia.org/wiki/Untitled_Goose_Game); [Mixdown, Dan Golding feature (snippet)](https://mixdownmag.com.au/features/dan-golding-untitled-goose-game/)
- Golding's own DiGRA paper frames the score through silent cinema and notes the unusual step of adapting public-domain classical music - [DiGRAA 2020 paper (snippet)](https://digraa.org/wp-content/uploads/2020/01/DiGRAA_2020_paper_47.pdf)
- The game used FMOD for its adaptive audio - [FMOD blog interview (snippet; page body did not load)](https://www.fmod.com/blog/untitled-goose-game-interview)

**Metal Gear Solid series - named alert phases with their own themes, and the "!" sting**
- For MGS2's Tanker chapter Norihiko Hibino composed a distinct set of themes for the detect, alert, evasion, caution and sneaking states - [Game Developer/Gamasutra, "Creating the iconic soundtrack for MGS2" (snippet)](https://gamasutra.com/audio/creating-the-iconic-soundtrack-for-metal-gear-solid-2-sons-of-liberty)
- The MGS1 manual defines Evasion Mode as the phase where soldiers leave their patrol routes and actively search - [Metal Gear Solid manual, PlayStation (snippet)](https://secure.cdn.us.playstation.com/manuals/classic/games/metal-gear-solid-manual-en.pdf)
- Hideo Kojima has said nobody at Konami believed in Metal Gear until he showed them the exclamation point - [GamesRadar (snippet)](https://www.gamesradar.com/games/metal-gear/nobody-at-konami-believed-in-metal-gear-until-hideo-kojima-showed-them-the-exclamation-point-this-is-gonna-work); he considered dropping the "!" for MGSV before keeping it - [Engadget, 21 Sep 2013 (snippet)](https://www.engadget.com/2013/09/21/metal-gear-solid-5-almost-ditched-iconic-punctuation/)

**Splinter Cell: Chaos Theory (2005)**
- Amon Tobin wrote the gameplay score (his first game score) and Jesper Kyd the cinematics; Tobin told GameSpot he approached it like the score to a Dario Argento film - [Wikipedia (snippet)](https://en.wikipedia.org/wiki/Amon_Tobin); [GameSpot Q&A (snippet)](https://gamespot.com/articles/qanda-chaos-theory-composer-amon-tobin/1100-6117182/)
- A contemporary review notes the music becomes fast-paced when enemies are alerted; PC Gamer's making-of calls the score integral to the game's tense loop - [TechEnclave review (snippet)](https://techenclave.com/threads/splinter-cell-chaos-theory-pc-review.4838/); [PC Gamer, "The making of Splinter Cell: Chaos Theory" (snippet)](https://www.pcgamer.com/the-making-of-splinter-cell-chaos-theory)

**Dishonored series**
- Daniel Licht described his Dishonored score as dark and ambient with atonal textures; for Dishonored 2 he handed over all his stems so Arkane could mix them freely - [Bethesda, "Hitting the right notes: Arkane music" (snippet)](https://bethesda.net/en-AU/news/hitting-the-right-notes-arkane-music)
- A Dishonored 2 audio review notes drones are used more than melody, leaving room for sound design, and criticises occlusion: guards located by voice often sound close when they are outside or on another floor - [The Sound Architect, Dishonored 2 review (snippet)](https://www.thesoundarchitect.co.uk/dishonored-2-game-audio-review/)

**Hitman: World of Assassination**
- Composer Niels Bye Nielsen says the music was meant never to be too dark or frightening, with a slightly playful tone, and that there were no rules about instrumentation: each location got whatever palette suited it - [Laced Records interview (snippet)](https://www.lacedrecords.co/blogs/blog/hitman-composer-niels-bye-nielsen-reflects-on-10-years-of-the-world-of-assassination)

**Sly Cooper and related "mickey-mousing"**
- A Sly Cooper: Thieves in Time review describes a tiptoe musical figure accompanying every footstep while sneaking behind enemies, likened to a cartoon - [God is a Geek review, 2013 (snippet)](https://www.godisageek.com/2013/03/sly-cooper-thieves-in-time-review)
- The best-documented implementation of footstep-driven music is Little Orpheus: the composers arranged a theme for pizzicato strings and tied the samples to the character's sneaking steps - [Audiokinetic blog, "Making music design choices in Little Orpheus" (snippet)](https://blog.audiokinetic.com/making-music-design-choices-in-little-orpheus/)

**Invisible, Inc.**
- Music by Vince de Vera and Jason Garner; players on Klei's forum say they prefer the higher-alarm versions of the music and note a drum beat is added when objectives complete (anecdotal player commentary, not developer documentation) - [Steam soundtrack listing (snippet)](https://store.steampowered.com/app/370650); [Klei forum thread (snippet)](https://forums.kleientertainment.com/forums/topic/44382-music/)

**Little Nightmares II**
- Reviewers credit non-musical ambience (children laughing from the shadows, something large shuffling in the next room) for the dread, and note the game is quiet when it needs to be because the score is sparse - [TrueAchievements reviews (snippet)](https://www.trueachievements.com/game/Little-Nightmares-II/reviews); [Shacknews review (snippet)](https://www.shacknews.com/article/122653/little-nightmares-2-review-terror-in-the-big-city)

### Inferences
- The pattern across Thief, Mark of the Ninja, Monaco, Goose Game and Alien: Isolation is "silence or ambience by default, music as an event". A game with one ambience loop and no music is closer to the Thief/Goose model than it looks; what is missing is the state-change cues (nothing currently reacts to alert state), not a wall-to-wall soundtrack.
- Two tonal families exist: dread (Thief, Alien, Dishonored, Little Nightmares) and playful mischief (Monaco, Goose Game, Sly Cooper, Hitman's lighter touch). A dry British school caper where failure is "Detention" belongs firmly in the second family; Monaco and Goose Game are the closest tonal models, and both use a single instrument that is silent most of the time and goes comically frantic on a chase.
- Thief's soundscape from stock Korg M1 presets, Monaco's from a cheap sampled upright, and Goose Game's from public-domain Debussy show that distinctive stealth audio has repeatedly been made from inexpensive or free source material; the craft is in restraint and state logic.
- Golding's reverb-tail trick is directly transferable: stems or stingers rendered with long tails can be hard-switched without a crossfade engine.

### Gaps
- No primary source found describing how Amon Tobin's Chaos Theory music was layered or switched; the "layered score that intensifies" claim rests only on a review saying the music gets faster on alert.
- No source found for Hitman's adaptive music system structure, Jesper Kyd's rationale, Persona 5, Deus Ex, Payday's heist build-ups, or Hello Neighbor. These are unverified here.
- No developer source for Invisible, Inc.'s alarm-level music structure.
- The claim that Monaco's music literally speeds up at runtime when spotted was not confirmed; the Kotaku piece describes a switch to frantic material and sped-up recordings.
- Sly Cooper 1's adaptive music system is mentioned in a truncated Wikipedia snippet only. No source confirms pizzicato specifically for Sly Cooper.
- Who designed the MGS alert sound and how was not reliably sourced (one low-quality page credits Kazuki Muraoka; unverified).
- Full text of PC Gamer's Alien: Isolation audio feature and AudioTechnology's "Listen or Die" could not be read (truncated / 403), so motion-tracker and occlusion details are not sourced here.

## 2. Adaptive music techniques: layering, re-sequencing, stingers, states, silence

### Takeaway
Shipped stealth games use very few music states (typically three to five) and one of two mechanisms: fade synchronized layers in and out (vertical) or jump between segments (horizontal), with a stinger to mark the moment of change. The most reusable template is Mark of the Ninja's: ambient bed, detected cue, a search cue one notch lower, then fade back.

### Cited Findings
- Winifred Phillips (GDC 2021) defines vertical layering as several independent audio files playing simultaneously in sync, composed so they can sound in multiple combinations and be manipulated independently; unlike mix stems, the layers are not all meant to play at once - [Game Developer, "Pure vertical layering", GDC 2021](https://www.gamedeveloper.com/game-platforms/pure-vertical-layering-for-game-music-composers-from-spyder-to-sackboy-gdc-2021-)
- Phillips's examples: Sackboy/LittleBigPlanet used a six-layer system; in Spyder layers were added by mission progress, location and intensity. Her stated advantage is a sense of progression and variety without cutting the composition into pieces; she stresses no single method is the right one - [Game Developer](https://www.gamedeveloper.com/game-platforms/pure-vertical-layering-for-game-music-composers-from-spyder-to-sackboy-gdc-2021-)
- Horizontal re-sequencing divides music into segments that loop, branch or transition at runtime; its cost is that it fragments the composition - [Game Developer, "Horizontal resequencing and dynamic transitions", GDC 2021 (snippet)](https://www.gamedeveloper.com/audio/horizontal-resequencing-and-dynamic-transitions-for-game-music-composers-from-spyder-to-sackboy-gdc-2021-); [White Rose thesis, ch. 3 (snippet)](https://etheses.whiterose.ac.uk/27365/1/Chapters/Chapter%203/Chapter%203.html)
- Hybrid horizontal-plus-vertical systems are common in shipped games (Phillips's Sackboy example) - [Game Developer, "Hybrid horizontal/vertical structure" (snippet)](https://www.gamedeveloper.com/game-platforms/hybrid-horizontal-vertical-structure-for-game-music-composers-from-spyder-to-sackboy-gdc-2021-)
- A stinger is a short phrase played on top of the music to mark a game event; it can be fired immediately or held to the next beat or phrase end, and should stay consonant with the current key - [O'Reilly, Game Audio Development with Unity, "Transition timelines and stingers" (snippet)](https://www.oreilly.com/library/view/game-audio-development/9781787286450/40be5d42-2d84-497c-b7bb-abd05ac2b6b8.xhtml)
- Layered stems must share tempo, key and structure; each transition should define a crossfade duration and whether it snaps to a musical boundary (vendor guides; treat specifics as rough) - [abratabia adaptive music guide (snippet)](https://abratabia.com/ai-game-audio/adaptive-music.php); [bugnet beginner's guide (snippet)](https://bugnet.io/blog/adaptive-music-a-beginners-guide)
- Mark of the Ninja's music state logic: ambient bed by default; being spotted triggers a high-energy cue; while guards search the music drops a notch to say "not safe yet"; if found again it rises; if not it fades back to ambient - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Mark of the Ninja also uses a single timed cue that rises steadily in tension and volume over a time limit, fades when the objective is cleared, restarts for the next one, and flows into the detection music if time runs out; Marteinsson notes it works because the surrounding quiet gives the build room to mean something - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Alien: Isolation composed its cues vertically and drove layer intensity from continuous parameters (stealth, threat, obstructed distance to the creature) rather than discrete states - [AudioTechnology, "Listen or Die" (snippet)](https://audiotechnology.com/?p=29542)
- Untitled Goose Game uses three states (silent / low energy / high energy) and switches near-instantly by overlapping short stems with rendered reverb tails - [Game Developer](https://gamedeveloper.com/audio/getting-goosey-with-debussy-creating-an-adaptive-score-for-i-untitled-goose-game-i-)
- MGS2 used five named themes: detect, alert, evasion, caution, sneaking - [Game Developer/Gamasutra (snippet)](https://gamasutra.com/audio/creating-the-iconic-soundtrack-for-metal-gear-solid-2-sons-of-liberty)
- Indie postmortems: Rise & Shine used vertical re-mixing, adding or removing layers on a base track according to player behaviour - [Game Developer, Rise & Shine audio post-mortem (snippet)](https://gamedeveloper.com/audio/rise-shine-audio-post-mortem-); Eon Altar started exploration on a base layer set and added a pre-battle tension layer while enemies were visible - [Game Developer, "Under the hood: Eon Altar music system" (snippet)](https://www.gamedeveloper.com/audio/video-game-audio-under-the-hood-eon-altar-music-system-); Spirit of the North 2 subtracts stems to make a night mix - [Audiokinetic blog (snippet)](https://www.audiokinetic.com/en/blog/driving-narrative-and-emotion-through-music-systems-the-interactive-score-of-spirit-of-the-north-2)
- Raising tempo generally raises perceived tension - [Berklee Online, Take Note (snippet)](https://online.berklee.edu/takenote/?p=14985)

### Inferences
- The game's existing alert model already supplies everything these systems need. Mapping (a design suggestion, not a sourced fact): calm = all hunters below 0.4 suspicion (ambience only, no music, as in Goose/Monaco/Thief); suspicious = any hunter at or above 0.4 or in "looking around" (one quiet tension layer); chase = any hunter chasing (full or separate chase loop, entered with a sting); cooldown = no one chasing but someone "searching" (chase loop minus its top layer, as in Mark of the Ninja's search notch and MGS's evasion/caution); then fade back to calm.
- Three stingers cover the transitions the brief calls out: "noticed" when the highest suspicion first crosses 0.4, "spotted" when it reaches 1.0, and "escaped" when the last chaser gives up. A fourth, the existing caught sound, already exists. These are one-shots and work even on the current audio stack.
- Vertical layering suits short loops better than horizontal re-sequencing when there is no middleware: it needs only "start N loops together, fade volumes", whereas re-sequencing needs beat-accurate scheduling.
- Stinger-covers-the-seam is the cheapest transition: a loud detection sting masks a hard switch or a fast fade, so beat-quantisation becomes optional.
- Fatigue control for short loops, drawn from the cases above: keep music absent in the calm state, make layers different bar lengths so combinations recur less often, and reserve the loudest material for brief states.
- A single rising timed cue (Mark of the Ninja's power-restore level) is an inexpensive way to score an end-of-school-day countdown or final dash with one non-looping file.

### Gaps
- No authoritative source found for typical crossfade durations between stealth states; vendor guides suggest stingers of roughly 2-4 seconds without evidence.
- No GDC-talk text from the Alien: Isolation, Monaco or Chaos Theory teams was retrieved; Karen Collins's "Game Sound" and Game Maker's Toolkit's adaptive-music essays were not consulted.
- Phillips's article (as fetched) does not cover pitfalls such as muddiness, fatigue or the same-length/tempo/key requirement; that requirement is sourced only from vendor guides.

## 3. Sound as a mechanic: propagation, surfaces, hearing, positional audio, tells

### Takeaway
Thief's lasting lesson is that sound is a two-way information channel: the player reads guards by ear, and guards read the player by ear, using the same rules. Floor surfaces, noise-making distractions and audible guard states are the three cheapest parts of that model to reproduce.

### Cited Findings
- Thief's designers built a secondary "room database" describing how spaces connect, mainly so sound could propagate realistically in real time; Leonard says the sound design probably could not have worked without it, because it let both player and AI perceive sounds plausibly and locate opponents - [Game Developer, Thief postmortem](https://www.gamedeveloper.com/design/postmortem-i-thief-the-dark-project-i-)
- Thief AIs perceive through sound and rarely cheat; player-made noise can reveal the player or be used to distract. AIs also communicate with each other almost entirely through sound (speech, clashing swords), so a loud fight or a cry for help alerts neighbours, which pushes players to act quietly - [Game Developer, Thief postmortem](https://www.gamedeveloper.com/design/postmortem-i-thief-the-dark-project-i-)
- Instead of two AI states (oblivious or omniscient), Thief guards had a graded range of awareness, and varied speech told the player where guards were and how aware they were. Leonard believes non-human enemies' limited vocal range was a key reason players disliked the "monster levels" - [Game Developer, Thief postmortem](https://www.gamedeveloper.com/design/postmortem-i-thief-the-dark-project-i-)
- Thief's propagation is good enough that players lean against doors to eavesdrop - [PC Gamer, Looking Glass feature (snippet)](https://www.pcgamer.com/uk/what-thief-has-in-common-with-submarine-combat-and-other-tales-from-iconic-but-short-lived-developer-looking-glass-studios/)
- Thief floor surfaces: carpet and moss are near-silent, stone is louder, tile can alert nearby guards even at a walk, and metal is effectively always heard; crouching and slower movement reduce noise - [Ludo.guide, Thief: The Dark Project "Hard surfaces" (snippet)](https://www.ludo.guide/guide/thief-the-dark-project/3-5-hard-surfaces); [PC Gamer US, Dec 2018 retrospective (snippet)](https://www.pressreader.com/usa/pc-gamer-us/20181204/282480004820884)
- PC Gamer's Thief retrospective opens by saying the hard marble corridors and steel walkways are more unsettling than the undead - [PC Gamer](https://www.pcgamer.com/stealth-is-everywhere-in-games-but-the-innovations-of-thief-have-been-forgotten)
- Alien: Isolation's creature reacts to noise and torchlight, which required a sound engine that responds dynamically to both player and alien - [Game Informer / Creative Assembly dev diary (snippet)](https://www.gameinformer.com/games/alien_isolation/b/pc/archive/2014/04/04/new-trailer-focuses-on-the-sounds-of-terror.aspx)
- Dishonored's AI responds to sound and can be lured; a Dishonored 2 review shows the cost of weak occlusion, with guards sounding near when they are on another floor - [The Sound Architect (snippet)](https://www.thesoundarchitect.co.uk/dishonored-2-game-audio-review/)
- Mark of the Ninja makes guards always louder than the player by giving only them movement foley - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Game Maker's Toolkit's "School of Stealth" part 1 treats barks as the warning that a guard is starting to notice you, and argues some ambiguity in detection is unavoidable and causes friction - [GMTK transcript on Amara (snippet; fetch blocked)](https://amara.org/subtitles/4SwBdOk0E4LH/en/1/download/How%20Stealth%20Game%20Guards%20See%20and%20Hear%20%20School%20of%20Stealth%20Part%201.en.txt)

### Inferences
- The game already has the Thief ingredients on the simulation side (creep/walk/run paces and a noise meter) but the player's footsteps are silent, so the noise the hunters "hear" is invisible to the player's ears. Thief's model argues for making the player's own footsteps the audible readout of that meter: quieter and sparser when creeping, louder and faster when running, with the sample chosen by floor surface.
- Thief and Mark of the Ninja make opposite choices about player footsteps (audible feedback versus silence). Both agree that hunters must be louder than the player. A reconciliation: player footsteps audible but mixed well below hunter footsteps, and near-silent at creep pace.
- Surface-dependent footsteps need only two or three variants (for example squeaky gym floor, hard corridor, soft grass or carpet) plus a per-surface noise multiplier feeding the existing noise meter. This is the highest-value mechanic per kilobyte of audio in the genre and creates route choices (quiet grass versus loud gym floor).
- In a third-person over-the-shoulder view the camera faces the same way as the player most of the time, so simple left/right panning relative to camera heading plus the existing distance falloff is enough to locate a hunter by ear; true HRTF is unnecessary. A slight low-pass or volume cut for hunters behind walls or closed doors addresses the Dishonored 2 occlusion complaint. Both packages discussed in section 7 can pan on web.
- A tile-based level can copy Thief's room database cheaply: let sound travel along walkable/door-connected tiles (path distance) rather than straight-line distance, so a wall or closed door muffles and blocks hearing for both player and hunters.
- Audible tells before a hunter appears (footsteps, whistling, humming, keys) follow from Thief's rule that AI state must be broadcast. Two hunters already whistle or shout to call others; that same event is both a gameplay signal and a positional cue if panned.
- A distraction (thrown ball) is only readable if the noise event visibly and audibly changes hunter state, as in Thief; a "noticed" sting or bark on the hunter that heard it closes that loop.

### Gaps
- No developer source for exact per-surface noise values in Thief; rankings come from guides and retrospectives.
- No source retrieved on player heartbeat/breathing as detection feedback, on Alien: Isolation's motion-tracker beeps, or on specific pre-turn tells such as keys jangling or radio chatter.
- No source retrieved on Mark of the Ninja's on-screen sound rings.
- Splinter Cell's noise meter and MGS's footstep surfaces were not researched.

## 4. Barks and vocal feedback, and cheap alternatives to voice acting

### Takeaway
Barks are feedback first and flavour second: each should carry one fact about AI state, every alert level needs its own set, and repetition is the main risk. Gibberish or processed voices give the same state readability without a voice cast.

### Cited Findings
- Ubisoft writer Richard Dansky (Splinter Cell: Conviction): barks tell the player the game state has changed; players hear them more than almost any other dialogue, so they must be solid - [Kotaku, "Why video game characters say such ridiculous things"](https://kotaku.com/why-video-game-characters-say-such-ridiculous-things-5921878)
- Each bark should convey a single piece of information; packing several facts into one line multiplies variants and lengthens lines. Barks should be short, clear and unobtrusive, and overly clever lines become vague or distracting - [Kotaku](https://kotaku.com/why-video-game-characters-say-such-ridiculous-things-5921878)
- Writing is half the job: the code that picks which bark plays and when can make a good line fail. Mark of the Ninja example from Chris Dahlen and Nels Anderson: a guard "reacting to a sound" looked absurd when the trigger was a light breaking right in front of him - [Kotaku](https://kotaku.com/why-video-game-characters-say-such-ridiculous-things-5921878)
- Repetition makes a line far more memorable than intended; Conviction's lines naming the hero are the cautionary example (the author counted over 130 such lines) - [Kotaku](https://kotaku.com/why-video-game-characters-say-such-ridiculous-things-5921878)
- Far Cry 2 recorded barks in other languages (Afrikaans, Swahili), which adds atmosphere and masks repetition - [Kotaku](https://kotaku.com/why-video-game-characters-say-such-ridiculous-things-5921878)
- Mark of the Ninja: guard chatter depends on alert state, each alert level needs its own performance (differences mostly in tone, not volume), and every event type needs responses for all alert levels so the logic never bounces between levels - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Thief selected lines by concept plus tags (for example a moderate alert caused by hearing the player), filtered candidates with a pattern matcher and picked one by weighted random choice; designers edited the tables without code changes - [Game Developer, Thief postmortem](https://www.gamedeveloper.com/design/postmortem-i-thief-the-dark-project-i-)
- Animal Crossing's Animalese was made by chopping up and editing recorded samples of real speech - [Nookipedia, Animalese (snippet)](https://nookipedia.com/wiki/Animalese)
- An indie devlog describes generating critter speech from one recorded sample, stretched to any line length with pitch variation and formant filtering driven by the text - [Springbound devlog 4 (snippet)](https://brycetown.substack.com/p/springbound-devlog-4-making-critters-talk); a second tutorial reproduces Animal Crossing-style dialogue sounds in Unity - [Goodlands devlog on itch.io (snippet)](https://geolojosh.itch.io/goodlands/devlog/314373/how-to-animal-crossing-dialogue-sounds)
- Disasterpeace built a procedural gibberish voice-over system for Reigns and found a seed phrase made performances more focused and consistent - [Disasterpeace blog, Reigns tag (snippet)](https://disasterpeace.com/blog/tag.Reigns.html)
- Gibberish game speech is common enough to have a trope name, "Banjospeak"; Star Fox Command distorts the player's own recorded voice into gibberish - [TV Tropes (snippet)](https://www.tvtropes.org/pmwiki/pmwiki.php/Main/Banjospeak)

### Inferences
- Minimum bark coverage implied by Thief, Mark of the Ninja and the Kotaku piece, expressed in the game's own states: idle/patrolling tell, heard-something (suspicion crossing 0.4), looking around, spotted (chasing), lost sight (searching), giving up (back to patrolling), stunned (hit by the ball). One cue per transition; the hunters currently have none of these, so this is the largest readability gain available.
- Five named hunters invite per-character voices without words. Options consistent with the sources: (a) Animalese/Reigns-style gibberish from a few self-recorded syllables, pitch- and speed-shifted per character (deep and slow for a teacher, higher and quicker for a schoolboy); (b) a signature non-verbal sound per character (a teacher's throat-clear or tutting, a whistle, keys, a recorder toot, squeaky shoes), which doubles as the pre-arrival tell; (c) a short instrument motif per character. Options (b) and (c) are my suggestion, not drawn from a cited game.
- Gibberish suits a dry comic tone and resists repetition fatigue in the way Far Cry 2's foreign-language barks do: intonation (questioning "hm?", sharp "oi!", deflated sigh) carries the state without words that wear out.
- Pair every bark with a text bark or icon above the head. For a British school caper, short written lines ("You, boy!", "Must have been the wind", "Detention!") carry the dry humour that gibberish audio cannot, cost nothing, and serve as captions. Dansky's rule applies: one fact per line, several variants, never clever at the expense of clarity.
- Thief's tag-plus-weighted-random table is small enough to implement directly: map (hunter, state, cause) to a list of clips/lines and avoid repeating the last one played.

### Gaps
- No source found for how Undertale's, Celeste's or Banjo-Kazooie's voice blips were made.
- The well-known MGS guard lines and Hitman/Dishonored bark design were not sourced in this pass.
- No research found comparing bark wording, timing or volume against measured player comprehension.

## 5. School and everyday-setting soundscapes

### Takeaway
I found very little documented, developer-sourced material on school soundscapes specifically; the usable evidence is by analogy from games that make mundane spaces tense with ambience rather than music.

### Cited Findings
- Little Nightmares II's School chapter is singled out by previewers for its environmental design; reviewers attribute the dread to off-screen human-ish sounds (children laughing in the shadows, something large shuffling next door) and to a sparse score that leaves ambience to do the work - [NME first impressions (snippet)](https://www.nme.com/features/little-nightmares-2-first-impressions-tarsier-studios-flaunts-its-mastery-of-pint-sized-immersive-horror-2855266); [TrueAchievements (snippet)](https://www.trueachievements.com/game/Little-Nightmares-II/reviews)
- Bully (Rockstar's school game) has a score by Shawn Lee built on playful drums, guitars, xylophones and basslines, noted as unlike other Rockstar games - [Kotaku, "Bully doesn't sound like your typical Rockstar game" (snippet)](https://kotaku.com/bully-doesnt-sound-like-your-typical-rockstar-game-1845413977)
- Thief's ambience shows the general recipe for an interior: a constant low drone plus humming electrical equipment and distant mechanical rumble - [PC Gamer](https://www.pcgamer.com/help-i-cant-stop-listening-to-audio-loops-from-the-thief-games-on-repeat)
- Alien: Isolation's team aimed to make ordinary objects feel menacing through subtle audio and misdirection - [MCV/Develop](https://mcvuk.com/development-news/how-alien-isolation-is-using-audio-to-manipulate-player-emotions)

### Inferences
- The existing birdsong loop already sets "end of the school day, outdoors". The Thief recipe suggests splitting ambience by zone: birdsong and distant playground/traffic outside; indoors a fluorescent-tube hum as the drone, a wall-clock tick as the pulse, muffled birdsong through windows, and occasional one-shots (locker clang, distant door, PA crackle, a far-off piano lesson or recorder practice for the comic tone). All are common CC0 field-recording subjects.
- Diegetic sounds can double as game signals (Mark of the Ninja's rule that every sound builds the world or informs the player): the school bell as the level-start/time-pressure stinger, squeaky gym-floor footsteps as the loud surface, a PA chime before a hunter is summoned.
- Bully's xylophone-and-bass palette and Monaco's/Goose Game's piano suggest a toy-like, percussive, slightly amateur instrument set (upright piano, glockenspiel, recorder, woodblock, school-band snare) fits both a school and a dry caper.

### Gaps
- No developer interview or sound-design breakdown was found for any school level (Little Nightmares II, Bully, Hello Neighbor, Persona 5). Bully's rumoured interactive-stem score could not be confirmed.
- No film-sound sources on tension in mundane spaces were consulted.

## 6. Audio feedback and accessibility

### Takeaway
Every gameplay-critical sound needs a non-audio twin. The reference implementations are The Last of Us Part II's awareness indicators and Fortnite's on-screen sound visualisation.

### Cited Findings
- The Last of Us Part II offers Awareness Indicators that show when the player is being spotted in stealth and can persist to point toward high-threat enemies; Traversal and Combat Audio Cues map common actions to recognisable sounds, catalogued in an audio glossary players can revisit; Enhanced Listen Mode works like sonar - [PlayStation, TLOU2 accessibility options](https://www.playstation.com/en-gb/games/the-last-of-us-part-ii/accessibility/); [Naughty Dog blog](https://www.naughtydog.com/blog/THE_LAST_OF_US_PART_II_ACCESSIBILITY_FEATURES_DETAILED)
- Fortnite's "Visualize Sound Effects" shows a radial on-screen indicator of the direction of sounds; it is off by default, and a third-party guide says colours distinguish sound types (for example white for footsteps, gold for chests, orange/red for gunfire) - [Epic Games help](https://www.epicgames.com/help/fortnite-battle-royale-c-34254770/a25071786); [GameSpot guide (snippet)](https://www.gamespot.com/articles/how-to-use-visualize-audio-effects-in-fortnite/1100-6498314/)
- Ghost of Tsushima pairs its archer audio warning with a visible enemy animation because, per a design analysis, audio alone is insufficient for accessibility - [Game Developer, Ghost of Tsushima design analysis (snippet)](https://gamedeveloper.com/game-platforms/ghost-of-tsushima-design-analysis)
- Mark of the Ninja: volume shifts themselves tell the player whether to stay still or move - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)

### Inferences
- A small game can cover the essentials with: separate music / SFX / ambience volume sliders, a visual direction indicator for hunter footsteps and calls (Fortnite model), text barks above heads, and an awareness indicator that mirrors the detection sound (TLOU2 model).
- On phones many players have sound off or the ringer switch muted (see section 7), so the visual twins are a core requirement for a web build, not an optional extra.
- A rising tone tied to suspicion is the audio half of that pair; technically it is one looping tone whose pitch (playback rate) and volume follow the highest hunter suspicion between 0.4 and 1.0, resolved by the "spotted" sting at 1.0. Playback rate and volume are available on web in both packages discussed below.

### Gaps
- No source was found describing the rising detection tone in Far Cry, Assassin's Creed or Ghost of Tsushima; the technique is widely recognised but unsourced here.
- Mix ducking on alert and low-pass filtering while hiding were not found documented for a specific stealth game in this pass.

## 7. What the Flutter/Flame audio stack can do as of late 2026

### Takeaway
flame_audio (on audioplayers) can do one-shots, a music loop, volume and stereo balance on web, but each player is a separate HTML audio element with no synchronized start, no scheduling and no filters, so it cannot do tight layered loops. flutter_soloud 5.x mixes everything in one engine and now supports web fully (gapless loop regions, volume/pan faders, scheduled playback, buses, resonant low-pass, 3D audio); it is the package that can do synced layers plus panning, with iOS Safari behaviour still needing an on-device test.

### Cited Findings

**flame_audio / audioplayers**
- flame_audio latest stable is 2.12.2 (page shows "5 months ago", about July 2026), with a 2.13.0-dev.2 prerelease; it depends on audioplayers ^6.2.0 and flame ^1.38.0 and lists web among its platforms - [pub.dev, flame_audio](https://pub.dev/packages/flame_audio)
- audioplayers latest stable is 6.8.1 (page shows "6 months ago", about June 2026), with a 7.0.0-dev.0 prerelease - [pub.dev, audioplayers](https://pub.dev/packages/audioplayers)
- Flame docs: `FlameAudio.play`/`loop` are intended for short clips and described as optimised for gapless looping; `playLongAudio`/`loopLongAudio` take any length but cause frame-rate drops and leave a small gap between loop iterations; `FlameAudio.bgm` handles pause/resume on app lifecycle; `AudioPool` keeps preloaded players for rapid-fire effects; audio should be preloaded with `audioCache.load`/`loadAll` because the first play is otherwise delayed; recommended formats are MP3, OGG and WAV - [Flame docs, flame_audio](https://docs.flame-engine.org/latest/bridge_packages/flame_audio/audio.html)
- audioplayers feature parity table for Web: loop, volume, seek, playback rate and balance are supported; low-latency mode is not (it is deprecated and Android-only); audio ducking and respect-silence are not; byte-array sources work via conversion - [GitHub, audioplayers feature_parity_table.md](https://raw.githubusercontent.com/bluefireteam/audioplayers/main/feature_parity_table.md)
- audioplayers' web source: playback is an `HTMLAudioElement` routed through a `MediaElementAudioSourceNode`, a `GainNode` (volume) and a `StereoPannerNode` (balance) in a lazily created shared `AudioContext`; looping uses the element's native `loop` property; nothing is scheduled against the audio clock, so there is no sample-accurate or synchronized start across players; `start()` explicitly resumes a suspended context, with a code comment that Safari requires this after a user gesture; panning requires CORS to be enabled for the audio source - [GitHub, audioplayers_web wrapped_player.dart](https://raw.githubusercontent.com/bluefireteam/audioplayers/main/packages/audioplayers_web/lib/wrapped_player.dart)

**flutter_soloud (SoLoud engine)**
- Latest version 5.6.1, published 19 Dec 2026 (5.6.0 on 14 Dec 2026; 5.0.0 on 3 Sep 2026; 4.0.0 on 3 Apr 2026; last 4.x is 4.1.7 on 8 Aug 2026) - [pub.dev changelog](https://pub.dev/packages/flutter_soloud/changelog)
- Supported platforms include Web with stated minimums of iOS 16.4+ Safari, Chrome 91+, Edge 91+, Firefox 89+; the Dart plugin is MIT-licensed, with a note that Apache 2.0 code is in every build - [pub.dev, flutter_soloud](https://pub.dev/packages/flutter_soloud)
- Features listed: gapless looping with half-open loop regions, filters (reverb, echo, limiter, parametric EQ, pitch shift and more), faders and oscillators, 3D positional audio with Doppler, mixing buses with their own volume and filters, and scheduled playback (`playClocked`, `playScheduled`, `repeatEvery`) - [pub.dev, flutter_soloud](https://pub.dev/packages/flutter_soloud)
- Formats: MP3, WAV, OGG, FLAC; M4A/MP4/AAC also work on web via WebCodecs/Web Audio; AC-3 is not available on web - [pub.dev, flutter_soloud](https://pub.dev/packages/flutter_soloud)
- Web-relevant changelog entries: 4.1.6 (3 Aug 2026) removed the threads/SharedArrayBuffer requirement so it works on hosts that cannot set cross-origin isolation headers; 5.0.0-pre.0 (25 Aug 2026) added AudioWorklet rendering in a multi-threaded WASM build used when the page is cross-origin isolated; 5.0.0 renamed the web loader script to `init_soloud.js`; 5.5.1 made disk load mode work on web and 5.5.2 reduced initial memory; 5.6.1 made filters on a single sound work on web - [pub.dev changelog](https://pub.dev/packages/flutter_soloud/changelog)
- Adaptive-music-relevant entries: `playClocked`, `playScheduled`, `stopScheduled`, `fadeScheduled` and `getEngineTime` (4.1.0, 28 Jul 2026); `repeatEvery` (5.4.1); loop end points `loopingEndAt`/`setLoopEndPoint` (4.1.0); `setLoopFadeTime` to smooth the loop wrap (5.5.2); voice groups (since 2.1.0) with group fades fixed in 5.3.0; mixing buses (4.0.0-pre.0, 24 Mar 2026); `fadeVolume` that can stop at the end, plus fades on play/stop/pause (5.6.0); `setPan`/`setPanAbsolute` (2.1.0); `biquadResonantFilter` replacing `biquadFilter` (5.4.0) with cutoff up to 20 kHz (5.6.0); batched 3D updates and Doppler/attenuation fixes (5.4.0) - [pub.dev changelog](https://pub.dev/packages/flutter_soloud/changelog)
- `createVoiceGroup` takes no arguments and returns a group handle; the API page does not explain usage further - [pub.dev API docs, createVoiceGroup](https://pub.dev/documentation/flutter_soloud/latest/flutter_soloud/SoLoud/createVoiceGroup.html)
- The docs site lists sections for platforms/web, playback and looping, 3D audio, volume, buses, filters and latency, and describes web rendering as multi-threaded Web Audio AudioWorklet; the platform table gives Safari 16.4 as the web minimum - [flutter_soloud docs](https://docs.page/alnitak/flutter_soloud_docs)
- iOS entries: playback resumes after background suspension (5.1.5, 5.3.0); a freeze of up to 2 s on audio-route change fixed in 5.6.0; no changelog entry (in the portion read) mentions browser autoplay or AudioContext unlocking - [pub.dev changelog](https://pub.dev/packages/flutter_soloud/changelog)
- Flutter's own cookbook documents flutter_soloud usage (`init`, `loadAsset`, `play` with `looping` and `loopingStartAt`, `setVolume`, `fadeVolume`, `setRelativePlaySpeed`, `stop`, `disposeSource`) - [docs.flutter.dev cookbook](https://docs.flutter.dev/cookbook/audio/soloud); Google also publishes a codelab on adding sound and music to a Flutter game with it - [Google codelab (snippet)](https://codelabs.developers.google.com/codelabs/flutter-codelab-soloud)

**Browser constraints**
- Autoplay: audible playback is generally allowed only if the media is muted, the user has interacted with the site (click, tap, key press), the site is allow-listed, or a permissions policy grants it; `play()` returns a promise that rejects with `NotAllowedError` when blocked; `navigator.getAutoplayPolicy()` can be queried for media elements and audio contexts; Firefox by default blocks Web Audio until sticky activation and blocks background-tab autoplay - [MDN, Autoplay guide for media and Web Audio APIs](https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Autoplay)
- iOS Safari lets HTML audio elements play with the hardware mute switch on, but not Web Audio, which iOS treats as "ambient" sound; the common workaround plays a silent clip through an audio element and an AudioContext on user interaction - [feross/unmute-ios-audio README (snippet)](https://www.github.com/feross/unmute-ios-audio); [WebKit Bugzilla 252746 (snippet; which of the surfaced WebKit bugs carries the "ambient" explanation was not confirmed)](https://bugs.webkit.org/show_bug.cgi?id=252746)
- Safari 16.4+ exposes an Audio Session API where setting the session type to playback ignores the mute switch (single unofficial source; verify) - [GitHub gist (snippet)](https://gist.github.com/silvb/5a7504828b4e84afec867d9c7bbe1568)
- A click or touch gesture is still required to start audio on iOS; `touchstart` has been unreliable as an unlocking gesture since iOS 9 - [WebKit bug 149367 (snippet)](https://bugs.webkit.org/show_bug.cgi?id=149367)
- iOS audio may not resume after a visibility change (tab switch/lock) without explicit handling, as reported for another web engine - [Babylon.js forum (snippet)](https://forum.babylonjs.com/t/audio-is-not-resuming-to-play-after-visibilitychange-in-iphone-browsers-works-on-android-and-desktop/54164)
- Ogg Vorbis in the audio element: not supported in iOS Safari up to 17.3, partial in 17.4-18.3, full from 18.4; desktop Safari partial from 14.1, full from 18.4 - [caniuse, Ogg Vorbis](https://caniuse.com/ogg-vorbis)

### Inferences
- Capability comparison for the needs in the brief (derived from the sources above; "?" means not verified):

| Need | flame_audio / audioplayers 6.x (web) | flutter_soloud 5.6 (web) |
|---|---|---|
| Stingers and one-shot SFX | Yes (`play`, `AudioPool`) | Yes |
| Stereo pan for locating hunters | Yes: `setBalance` drives a StereoPannerNode (assets must be same-origin or CORS-enabled) | Yes: `setPan`, or 3D audio with attenuation |
| Several loops started in sync (vertical layers) | No: separate media elements, no clock scheduling | Likely yes: one mixer, voice groups, `playClocked`/`playScheduled`; exact sync on web "?" until tested |
| Volume fades per layer | `setVolume` only; fades must be stepped from the game loop | `fadeVolume`, faders, buses |
| Gapless looping | Relies on the element's `loop` attribute; Flame documents a gap for long audio | Gapless loop regions, `setLoopFadeTime` |
| Rising detection tone (pitch follows suspicion) | Playback rate supported on web | `setRelativePlaySpeed` |
| Low-pass while hiding / through walls | None | `biquadResonantFilter` per sound (web since 5.6.1) or per bus |
| Beat-quantised transitions | Not available | `getEngineTime` + scheduled play/stop/fade |
| iOS Safari minimum | Not stated | 16.4 |

- Direct answer to "which package can do synced layered loops and panning on web and iOS Safari": panning alone is achievable today on the existing flame_audio/audioplayers stack; synced layered loops are not, because each loop is an independent `HTMLAudioElement`. flutter_soloud is the only researched option whose architecture (single mixer with scheduling) supports both, and it now runs on web without special hosting headers. "Reliably on iOS Safari" is not yet established by any source I read: it requires iOS 16.4+, and latency, unlock behaviour and ringer-switch behaviour need a device test before committing.
- A staged path consistent with the evidence: Stage 1 on the current stack, with no new dependency: noticed/spotted/escaped stingers, player footsteps by surface and pace, per-hunter barks, stereo balance on hunter sounds, a rising suspicion tone via playback rate, and a single chase loop cross-faded against ambience by stepped volume. Stage 2, only if tight musical layers or filters are wanted: move music and ambience (or everything) to flutter_soloud.
- With audioplayers alone, a loose approximation of layering is to start two or three loops in the same frame at volume 0 and step their volumes; drift between independent media elements makes this safe only for non-rhythmic layers (drones, pads, clock tick, heartbeat), not percussion. This is an engineering judgement, not a sourced fact.
- A sync-proof fallback that needs no synchronized start at all: render the layers into separate pre-mixed loops (for example "pulse only" and "pulse plus percussion") and cross-fade between them under cover of a stinger. It costs file size but works on either package.
- flutter_soloud decodes inside its own engine, so OGG should work on older iOS Safari regardless of native codec support; with audioplayers on web, MP3 or AAC/M4A is the safer choice for iOS below 18.4. Unverified; test on device.
- Because SoLoud on web renders through Web Audio, the iOS ringer switch may silence the whole game unless the Audio Session workaround is applied; audioplayers also routes its elements through an AudioContext, so it may behave the same. Either way, strong visual twins for audio cues (section 6) are prudent.
- Autoplay pattern that satisfies MDN's rules: initialise/resume audio inside the first tap on the menu's Play button, never on page load, and re-resume on `visibilitychange`.
- File-size arithmetic: uncompressed 44.1 kHz 16-bit stereo WAV is about 10.6 MB per minute (176,400 bytes/s), so music loops and ambience should ship compressed (OGG or MP3 at roughly 96-128 kbps is about 0.7-1 MB per minute) and mono where possible; short SFX can stay WAV.
- The removal of the SharedArrayBuffer requirement in flutter_soloud 4.1.6 matters for shared hosting where COOP/COEP headers cannot be configured.

### Gaps
- flutter_soloud's web setup page was not read (first URL returned 404; the correct page appears to be docs.page/alnitak/flutter_soloud_docs/platforms/web, unverified), so the exact `index.html` script tags, WASM payload size and any iOS Safari caveats are unconfirmed.
- Not verified: whether voice groups or `playClocked` give sample-accurate simultaneous start on web, real-world latency of flutter_soloud on iOS Safari, and whether it handles AudioContext unlock automatically. The last 13,770 characters of the changelog page (oldest entries) were not read.
- audioplayers' behaviour on iOS Safari (loop gap for long files, AudioPool reliability, mute-switch behaviour) was not confirmed from issues or tests.
- just_audio, FMOD (web/Flutter bindings) and raw Web Audio via JS interop were not researched; no claim is made about them.
- No official Flame-side integration for flutter_soloud was checked; status unknown.
- Two search summaries about flutter_soloud's web status conflicted (pub.dev says fully supported; an older GitHub README says work in progress); the dated pub.dev changelog is the current authority.

## 8. Simple adaptive-music architectures for small games

### Takeaway
The architecture that recurs in small-team write-ups is: one base bed, one to three added layers faded by a tension value, a stinger on detection, and optionally a separate chase loop. It can be built with three or four short files and maps directly onto a 0..1 suspicion value plus a chase state.

### Cited Findings
- Rise & Shine (indie): engine adds or removes stems on a base track according to player behaviour - [Game Developer, Rise & Shine audio post-mortem (snippet)](https://gamedeveloper.com/audio/rise-shine-audio-post-mortem-)
- Eon Altar (indie): exploration base layers, a pre-battle tension layer while enemies are visible, separate states for danger zones - [Game Developer, Eon Altar music system (snippet)](https://www.gamedeveloper.com/audio/video-game-audio-under-the-hood-eon-altar-music-system-)
- Mark of the Ninja: ambient, detected, searching (one notch down), back to ambient; plus one timed rising cue for countdown levels - [Designing Sound](https://designingsound.org/2013/06/the-dynamics-of-mark-of-the-ninja)
- Untitled Goose Game: silent / low / high states with tail-overlapped stems - [Game Developer](https://gamedeveloper.com/audio/getting-goosey-with-debussy-creating-an-adaptive-score-for-i-untitled-goose-game-i-)
- Alien: Isolation: a continuous threat value (distance and awareness) drives layer intensity, and the team deliberately avoided letting music give away the creature's exact position - [AudioTechnology (snippet)](https://audiotechnology.com/?p=29542); [MCV/Develop (snippet)](https://www.mcvuk.com/development-news/18-things-we-learned-about-alien-isolation-last-night/)
- Stems must share tempo, key and length to be layered - [abratabia guide (snippet)](https://abratabia.com/ai-game-audio/adaptive-music.php)
- flutter_soloud provides the needed primitives (looping play, `fadeVolume`, scheduled play/stop, buses, filters); audioplayers on web provides independent looping players with volume, rate and balance but no synchronization - [pub.dev changelog](https://pub.dev/packages/flutter_soloud/changelog); [audioplayers_web source](https://raw.githubusercontent.com/bluefireteam/audioplayers/main/packages/audioplayers_web/lib/wrapped_player.dart)

### Inferences
- Suggested minimal design for this game, derived from the cases above (all thresholds are starting points to tune by ear):
  1. Tension = the maximum suspicion across the five hunters, smoothed so it rises quickly and falls slowly; plus two booleans, "anyone chasing" and "anyone searching".
  2. Calm (tension below 0.4): birdsong/school ambience only, no music.
  3. Noticed (tension crosses 0.4): a short "noticed" sting; fade in Layer B, a quiet pulse (clock-tick ostinato, plucked bass or soft snare brush), with volume or pitch following tension from 0.4 to 1.0.
  4. Spotted (any hunter chasing): "spotted" sting, then the chase loop (frantic piano or school-band percussion in the Monaco/Goose spirit); duck ambience.
  5. Searching (no chaser, someone searching or looking around): drop the top layer but keep the pulse, as in Mark of the Ninja's search notch.
  6. Escaped (back to patrolling): "escaped" sting, fade music out over a few seconds, ambience back to full.
  7. Optional: low-pass music and ambience while hidden; a single rising cue for any end-of-level timer.
- Minimum asset list: 3 stingers (noticed, spotted, escaped), 1 pulse loop, 1 chase loop, optionally 1 search variant: about five or six short files, a few hundred kilobytes compressed.
- If all layers must lock rhythmically, they need the same length and tempo, started together and only faded; that requires flutter_soloud or pre-mixed variants. On the current stack keep the pulse layer non-rhythmic or accept a stinger-masked hard switch into the chase loop.
- The Alien: Isolation caution applies: drive music from what hunters know (suspicion, chase state), not from their distance, or the music becomes a radar that removes tension. Positional cues should come from the hunters' own panned sounds instead.
- Rendering layers and stingers with reverb tails (Goose Game) hides imprecise fades and loop points.

### Gaps
- No postmortem was found for adaptive music specifically in a browser or Flutter game; the architecture above is transferred from native indie titles.
- No sourced numbers for fade times.

## 9. Sourcing licence-safe music and sound

### Takeaway
CC0 sources (Kenney, CC0-filtered Freesound) are the lowest-friction option; CC-BY sources are fine with a credits file; CC-BY-NC must be avoided for anything commercial or ad-supported; AI-generated music terms were volatile in 2026 and need per-track record keeping.

### Cited Findings
- Kenney: all game assets on the asset pages, including audio packs such as Music Jingles (85 files), UI Audio, RPG Audio, Interface Sounds and Sci-fi Sounds, are CC0 and usable commercially - [kenney.nl/support (snippet; fetch blocked)](https://kenney.nl/support); [Kenney Music Jingles (snippet)](https://kenney.nl/assets/music-jingles); [Kenney RPG Audio (snippet)](https://kenney.nl/assets/rpg-audio)
- Freesound offers three licences per sound: CC0, CC-BY and CC-BY-NC (older uploads may still carry the retired Sampling+ licence); Freesound's FAQ reads NonCommercial as barring earning money from the resulting work; the search UI can filter by licence - [Freesound FAQ (snippet)](https://freesound.org/help/faq); [Freesound forum (snippet)](https://freesound.org/forum/legal-help-and-attribution-questions/38292)
- Freesound's remix table: CC0 sounds can be combined under any licence; a BY-NC sound cannot be folded into a CC0 or BY work - [Freesound FAQ (snippet)](https://freesound.org/help/faq)
- Sonniss GDC bundles: free, royalty-free WAV libraries released yearly (the GDC 2026 bundle is 347+ files, 7.47 GB); earlier licences required no attribution and allowed unlimited commercial projects; since 2024 the licence forbids using the sounds to train AI models - [Rekkerd, GDC 2026 bundle (snippet)](https://rekkerd.org/sonniss-releases-gdc-2026-game-audio-bundle/); [Bedroom Producers Blog, 16 Mar 2026 (snippet)](https://bedroomproducersblog.com/2026/03/16/sonniss-gdc-2026-bundle/); [GameFromScratch on the 2024 licence (snippet)](https://gamefromscratch.com/?p=28664)
- Pixabay Content License: free use without attribution and with modification, covering audio as well as images; prohibits standalone redistribution of unaltered content, use in trademarks, and misleading uses; some content may carry third-party rights - [Pixabay licence summary](https://pixabay.com/service/license-summary/)
- incompetech (Kevin MacLeod): free under a Creative Commons route that requires crediting each track with the generated credit text, or a paid Standard License when attribution is unwanted or impossible - [incompetech licences page](https://incompetech.com/music/royalty-free/licenses/)
- jsfxr is BSD-3-Clause code (a port of sfxr maintained by Chris McCormick); the related jfxr states that sounds made with it are entirely the user's, including for commercial projects; the sfxr.me site lists unrestricted commercial use as a Pro feature - [GitHub, chr15m/jsfxr (snippet)](https://github.com/chr15m/jsfxr); [GitHub, ttencate/jfxr (snippet)](https://github.com/ttencate/jfxr); [sfxr.me (snippet)](https://sfxr.me)
- BeepBox is MIT-licensed and states it will always be free to use - [beepbox.co (snippet)](https://beepbox.co/); [GitHub, jummbox fork (snippet)](https://github.com/jummbus/jummbox)
- AI music (secondary sources only; verify against current terms): Suno's current Terms of Service took effect 3 Sep 2026; free-tier output cannot be used commercially; paid-tier rights language names Pro and Premier; Suno retains a broad licence to user content; since September 2026 only downloaded songs may be released, with a monthly cap on Pro - [terms.law Suno guide (snippet)](https://terms.law/ai-output-rights/suno/); [Dubspot blog, AI music licensing 2026 (snippet)](https://blog.dubspot.com/ai-music-licensing-explained-2026); [Music In Africa on Suno/Warner terms change (snippet)](https://www.musicinafrica.net/magazine/suno-adjusts-ai-music-ownership-terms-after-warner-music-partnership)
- Udio: a 17 Feb 2026 notice reportedly disabled audio, video and stem downloads during a product transition, and sources disagree on whether paid plans still grant commercial rights - [licenseorg.com AI music licensing (snippet)](https://licenseorg.com/blog/ai-music-licensing-suno-elevenlabs); [Playgama FAQ (snippet)](https://playgama.com/blog/business-faqs/what-are-the-commercial-licensing-terms-for-udio-generated-g/)
- Purely AI-generated output generally does not qualify for copyright under current US Copyright Office guidance, so a commercial-use grant is not the same as owning exclusive rights - [terms.law (snippet)](https://terms.law/ai-output-rights/suno/)

### Inferences
- Lowest-risk stack for this project, which is already all-CC0: Kenney CC0 packs for jingles and UI; Freesound filtered to CC0 for school field recordings (bell, lockers, fluorescent hum, clock, corridor, squeaky shoes) and vocal one-shots; sfxr-family tools for retro blips; BeepBox or similar for self-made loops, where the author owns the composition outright.
- Self-composed loops in a tracker/BeepBox also solve the stem problem: each channel can be exported separately at identical length and tempo, which third-party tracks almost never offer.
- Public-domain compositions sequenced or performed by the developer (the Goose Game route) avoid licensing entirely, provided the recording is one's own; an existing recording of a public-domain piece is separately copyrighted.
- CC-BY assets need a persistent credits entry per asset (title, author, source URL, licence); the project already keeps an audio credits file. CC-BY-NC and CC-BY-SA should be excluded by default.
- For AI-generated music, keep the plan tier, generation date and downloaded file per track and prefer it for prototyping; terms changed at least twice in 2026.

### Gaps
- OpenGameArt's FAQ could not be fetched (403); its licence mix (CC0, CC-BY, CC-BY-SA, GPL, OGA-BY) and the share-alike/anti-DRM cautions are not sourced here.
- incompetech's page as fetched does not name the exact Creative Commons version (widely reported as CC BY 4.0) nor mention games explicitly; verify on the site.
- ChipTone's and Bosca Ceoil's output terms were not confirmed; LMMS was not researched. A comment on Bosca Ceoil Blue's itch.io page suggests the author's bundled demo songs are not covered by the tool's MIT licence; unverified.
- Whether jsfxr (as opposed to jfxr) explicitly grants rights in generated sounds was not confirmed; the sfxr.me "Pro" wording suggests checking the site's terms.
- Suno and Udio terms were read only through secondary summaries, not the primary Terms of Service.
- No stem-friendly CC0 music packs were identified by name in this pass.
