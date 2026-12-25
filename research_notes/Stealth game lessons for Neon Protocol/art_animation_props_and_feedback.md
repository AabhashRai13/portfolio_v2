# Visual craft in acclaimed stealth games: art direction, animation, props, lighting, feedback, HUD and game feel

Reading notes for the report writer:

- Confidence labels: **[read]** = the page was opened and read; **[snippet]** = the claim comes from a search-result summary of that page, and the page itself was not opened or came back truncated or blocked. Treat [snippet] items as leads to verify before quoting.
- Several primary sources could not be opened (Doom Wiki 403, Game Maker's Toolkit transcript 403, GameSpot 403, PC Gamer article bodies truncated, ZDoom Wiki timeout). Each Gaps block lists what that cost.
- Target-game facts used for the transfer judgements (supplied mid-task by the coordinator, replacing the original first-person assumption): the game is **third-person over-the-shoulder** in a raycast world, first-person only inside a locker. Characters are smooth cartoon sprite sheets in 8 directions with 4 idle and 8 walk frames and no look-around, startled, catch or throw frames; the environment and props are procedurally painted low-res pixel art, so there is a style gap. Lighting is baked and cosmetic and does not affect detection. Already built: a directional awareness arc per suspicious hunter, a vignette, a status plate with a 6-step bar, a noise meter, "!" and stars over heads, and a fog-of-war minimap showing hunters only when near or in view. Vision cones are not drawn.
- Transfer judgements are in the Inferences blocks. They are my reasoning, not sourced claims.

## 1. Art direction and identity: what gives the best stealth games a distinctive look, how does each look serve readability, and how are mixed art styles reconciled?

### Takeaway
The stealth games remembered for their look pick one strong constraint (binary light and dark, a 1979 technology cut-off, flat untextured colour, 1-bit, a blueprint) and apply it everywhere, and the designers nearly always justify it by legibility first. Realism works against stealth: the director of Splinter Cell: Chaos Theory argues that realistic lighting makes it hard to tell lit from shadowed. Where 2D characters sit in a different-style world, the documented fix is to unify them with lighting, tint and post effects, and with consistent pixel size and outline weight.

### Cited Findings

**Mark of the Ninja (Klei, 2012)**
- A hidden player character is drawn as a dark silhouette with red highlights; when lit the same character is shown in full colour. Light and dark are binary, with no visibility meter. [read] — [Game Developer, "Mark of the Ninja's five stealth design rules"](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Much of the art team came from TV cartoon animation; creative director Jeff Agala previously directed the cartoon Atomic Betty. The team chose expressive hand-drawn 2D over the retro pixel look, and lead designer Nels Anderson argued 2D games need not lean on nostalgia. [read] — [Game Informer, "Afterwords: Mark of the Ninja"](https://www.gameinformer.com/b/features/archive/2012/10/15/afterwords-mark-of-the-ninja.aspx)
- Klei carried over the feel of its Shank games: tight controls and stylised, fluid 60-frame animation. [read] — [Game Developer, "Reinventing stealth in 2D with Mark of the Ninja"](https://www.gamedeveloper.com/design/reinventing-stealth-in-2d-with-i-mark-of-the-ninja-i-)

**Alien: Isolation (Creative Assembly, 2014)**
- The art team tested every asset against whether it could have been built on a 1979 film set and discarded what failed: chunky analogue buttons and CRTs, no touchscreens or LCDs. [snippet] — [TechRadar](https://techradar.com/news/gaming/the-technology-of-fear-how-alien-isolation-will-scare-you-back-to-the-1970s-1267946); [PC Gamer, "Why I love the low-fi tech of Alien: Isolation"](https://www.pcgamer.com/why-i-love-the-low-fi-tech-of-alien-isolation)
- The team worked from film archive material: continuity Polaroids, set blueprints and costume designs. [snippet] — [PlayStation Blog](https://blog.playstation.com/2014/03/26/first-look-behind-the-terror-of-alien-isolation/)
- UI lead Jon McKellan built the interface around a "black box" theme of old computers running dated video technology. Signage, branding, crew patches and decor borrow from Ron Cobb's and John Mollo's film work, including unused designs. [read] — [Art of the Title, "Alien: Isolation"](https://www.artofthetitle.com/title/alien-isolation/)
- To get an analogue look that clean vector graphics resist, McKellan ran gameplay and static UI elements through a used VHS deck and back, and kept the damaged results. His position: this is real analogue degradation applied to the game, not a simulated filter. [read] — [Art of the Title](https://www.artofthetitle.com/title/alien-isolation/)
- He describes recording UI onto worn tapes and magnetising the screen and cables to distort it. [snippet] — [PC Gamer, making-of feature](https://www.pcgamer.com/uk/the-making-of-horror-masterpiece-alien-isolation-it-was-a-giddy-exhausting-intense-time/)

**Splinter Cell and the case against realistic lighting**
- Clint Hocking (creative director, Chaos Theory): advanced rendering makes stealth spaces harder to read. Older games used baked lighting that looked clean and was easy to understand; diffuse light and ambient occlusion blur the line between light and shadow. The original trilogy relied on sharp, clear shadows plus a UI light gauge. He compares good stealth lighting to theatre lighting. [read, secondary write-up] — [FRVR](https://frvr.com/blog/news/splinter-cell-designer-says-one-of-the-difficulties-with-modern-stealth-games-is-realistic-lighting/); original interview by Rick Lane, 23 May 2026 — [PC Gamer](https://www.pcgamer.com/games/sim/the-director-of-the-best-splinter-cell-game-reckons-that-modern-lighting-engines-are-making-stealth-games-so-much-harder-to-read)

**Dishonored (Arkane, 2012)**
- Art director Sébastien Mitton's GDC talk was "World of Dishonored: Raising Dunwall". Coverage reports the palette drew on the painter Jacek Malczewski and the stylised, readable look on Carl Spitzweg. [snippet] — candidate sources: [Kotaku](https://kotaku.com/dishonoreds-art-director-talks-inspiration-cut-levels-5953087); [PCGamesN](https://www.pcgamesn.com/dishonored/dishonored-began-life-game-set-medieval-japan)
- The team studied period London faces and Edwardian mugshots and worked with an anatomist; Viktor Antonov summarised the approach as "everything is a character". Mitton wanted characters whose known traits convey emotion before they speak or move. [snippet] — [PC Gamer](https://www.pcgamer.com/dishonored-3); [Shacknews](https://www.shacknews.com/article/73538/the-unmistakably-english-art-of-dishonored); [Game Informer](https://www.gameinformer.com/b/features/archive/2011/07/20/the-look-and-feel-of-dishonored.aspx)

**Monaco (Pocketwatch, 2013) and Volume (Mike Bithell, 2015)**
- Monaco presents each level as a top-down blueprint with the lights off. The player sees only what the character sees; the rest falls back to dark greyscale. Hazards use saturated neon (red tripwires, green security scan lines). Andy Schatz said the intense high-contrast style exists to make a busy screen readable. [read] — [Kill Screen review](https://www.killscreen.com/kill-screen-review-monaco-will-steal-your-time-and-your-heart/)
- Schatz later said some players could not parse the original look, and Monaco 2 dropped the greyscale blueprint. [snippet] — [Aftermath](https://aftermath.site/monaco-2-demo-interview/)
- Volume uses stylised, no-nonsense scenery so that vision cones and key details dominate the picture. [snippet] — [Gamereactor preview](https://www.gamereactor.eu/volume-preview/)

**Untitled Goose Game, Return of the Obra Dinn, Sly Cooper, Little Nightmares**
- Goose Game: low-poly, flat colours, no textures, carried over from the studio's earlier flat 2D game and treated as a constraint to embrace. Nico Disseldorp said the conflict is always easy to read. [snippet] — [GamesRadar](https://gamesradar.com/untitled-goose-game-preview); [Game Developer, Road to the IGF](https://www.gamedeveloper.com/game-platforms/road-to-the-igf-house-house-s-i-untitled-goose-game-i-)
- Obra Dinn: Lucas Pope's top priority was legibility. He added clear outlines to geometry so 3D space reads, and noted outlines would be counterproductive where things must stay obscured or where distant outlines clutter. Internal resolution was 640×360, later 800×450. Big high-contrast pixels and dithering tired the eyes; his main lesson was to dither as sparingly as possible, and he stabilised the dither by tying it to the camera. [read] — [PlayStation Blog, Lucas Pope on Obra Dinn's art style](https://blog.playstation.com/archive/2019/10/17/lucas-pope-on-return-of-the-obra-dinns-art-style)
- Sly Cooper: Sucker Punch called its rendering "toon-shading" and compared detailed backgrounds with cel-shaded foreground characters to animated films. [snippet, Wikipedia] — [Wikipedia, Sly Cooper and the Thievius Raccoonus](https://en.wikipedia.org/wiki/Sly_Cooper_and_the_Thievius_Raccoonus)
- Little Nightmares II: Tarsier designs monsters by exaggerating a feature or starting from how the enemy should function, aiming for tension over outright horror; art director Per Bergman cites older horror films and Akira. [snippet] — [Unreal Engine developer interview](https://www.unrealengine.com/developer-interviews/how-little-nightmares-ii-plumbs-the-depths-of-adolescent-angst)

**Reconciling 2D characters with a different-style world**
- HD-2D (Octopath Traveler and successors) places flat 2D pixel characters in 3D environments. Acquire's developers said the flat characters against 3D backgrounds were the hard part, and making backgrounds fit the characters was the core challenge. [snippet] — [Unreal Engine interview, Octopath Traveler II](https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style)
- Producer Keisuke Nakajima: simply combining 2D pixel art with 3D backgrounds easily looks disconnected, so each scene is tuned with lighting, depth of field, bloom and other effects. [snippet] — [80.lv interview on an HD-2D title](https://80.lv/articles/interview-how-final-fantasy-resonance-turns-hd-2d-pixel-art-into-a-cinematic-experience/)
- The HD-2D look relies on dynamic lighting and depth of field; producer Tomoya Asano stressed light and shadow on the pixel environments. [snippet, Wikipedia] — [Wikipedia, HD-2D](https://en.wikipedia.org/wiki/HD-2D)
- "Mixels" is the community term for visibly inconsistent pixel sizes, usually caused by assets drawn at different resolutions and then scaled in-engine; obvious differences read as jarring. Common fixes: choose one art resolution in advance, avoid in-engine scaling, and check that every outline has the same thickness. [snippet, community posts] — [itch.io thread](https://itch.io/post/8448610); [itch.io devlog](https://itch.io/blog/1026541/day-16-confronting-the-elephant-pixels-in-the-room)

**Gloomwood (New Blood, early access 2022)**
- A Thief-style retro stealth game whose only notable UI element is a ring that brightens with light exposure. [snippet] — [TechRaptor](https://techraptor.net/gaming/previews/gloomwood-stole-my-heart-away)

### Inferences
- The shared pattern is "one loud rule". A school equivalent could be: saturated colour is reserved for things that matter to stealth (hunters, interactables, light pools), and everything else stays in a muted school palette.
- The style gap (smooth cartoon characters on low-res pixel surroundings) has two respectable precedents pointing in opposite directions. Sly Cooper and animated film deliberately separate clean cel characters from detailed backgrounds, which helps characters read. HD-2D shows that the separation only looks intentional when lighting and colour tie the layers together. Cheap unifying steps suggested by those sources and the mixel advice:
  - Tint and darken character sprites by the light level and colour of the tile they stand on, the same lookup the walls use. This is the single strongest glue and also the basis of light as gameplay (section 6).
  - Draw characters into the same low-resolution buffer as the world, or downsample them to the world's pixel density with nearest-neighbour sampling, so pixel size matches. Mixed pixel sizes are the specific thing players call jarring.
  - Quantise character colours to the environment palette, or to a per-character ramp derived from it.
  - Give every character a uniform dark outline of constant on-screen thickness and a blob shadow on the floor in the world's pixel style. A shadow pins a billboard to the ground more than any other single element.
  - Apply distance fog and any alert colour grade to characters and world alike.
- If the gap is kept on purpose, commit to it as the rule: characters are the only smooth things in the world, which makes hunters pop at a glance. The half-measure (some props smooth, some pixel) is what reads as a mistake.
- Hocking's argument favours the raycaster: per-tile light is the "baked, clean, sharp" lighting he praises.
- Pope's findings apply directly: dither sparingly, keep the pattern stable under camera motion, and do not outline things meant to be hidden.
- McKellan's "bake the damage into the asset" approach suits procedurally painted textures: wear, noise and grime painted once at generation time, with no per-frame filter.
- Does not transfer: Dishonored's anatomist-led faces and Klei's 60-frame hand-drawn animation. What transfers from both is silhouette-first character design, which matters even more for five named hunters who must be told apart at 30 to 60 pixels tall.

### Gaps
- Thief's art direction (chiaroscuro, painted cutscenes): no source opened; PC Gamer's retrospective was truncated.
- Metal Gear Solid: nothing retrieved on Yoji Shinkawa's art or codec screens.
- Hitman art direction, Invisible, Inc. readability, Filcher, Dusk, Cultic, Selaco, Prodeus: no usable sources. Invisible, Inc. coverage only confirmed its spy-noir and cyberpunk influences and Flash-drawn 2D isometric art ([GamingBolt](https://gamingbolt.com/invisible-inc-interview-procedurally-generated-spy-noir-and-ps4-plans), [snippet]).
- No developer source found that addresses smooth high-resolution sprites on a low-res pixel world specifically; the reconciliation advice is extrapolated from HD-2D (pixel characters on 3D) and community mixel guidance.
- The Mitton GDC talk itself was not accessed, and nothing ties Dishonored's silhouettes to stealth readability explicitly.
- Bully and other school-set games were not researched.

## 2. Visual language of detection: visibility, vision cones and facing, sound, alert states, last known position

### Takeaway
Looking Glass and Klei both report the same discovery: stealth systems are invisible by default, and the game does not work until players can see their own visibility, what guards perceive, and why a guard changed state. The strongest designs draw that information in the world with hard edges and a second cue beyond colour, show detection building over time, and in 3D views make the guard's sight visible as something physical, most often a torch beam.

### Cited Findings

**Visibility of the player**
- Thief: after about eighteen months the stealth system still did not work because players could not tell how hidden they were or what guards perceived. The fix was the light gem, an icon at the bottom of the screen that brightens and dims with visibility. Speaker: Paul Neurath. [read] — [Game Developer, "Building the original Thief's revolutionary stealth system"](https://www.gamedeveloper.com/design/building-the-original-i-thief-s-i-revolutionary-stealth-system)
- Mark of the Ninja replaces a meter with a change to the character art: silhouette with red accents when hidden, full colour when lit. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Splinter Cell uses a HUD slider showing exposure; Gloomwood a single ring. [snippet] — [TV Tropes, "Visibility Meter"](https://tvtropes.org/pmwiki/pmwiki.php/Main/VisibilityMeter); [TechRaptor](https://techraptor.net/gaming/previews/gloomwood-stole-my-heart-away)
- One stealth animation guide notes some games show visibility through the player character's body language instead of UI, tightening the pose (hunched shoulders, quicker nervous movement) as risk rises. [snippet, low-authority commercial blog] — [MoCap Online, "Stealth Game Animation Design"](https://mocaponline.com/blogs/mocap-news/stealth-game-animation-design)

**Sound**
- Mark of the Ninja's sound rings came from playtests: early builds gave only a faint hint of noise and players could not understand guard reactions. A first fix used one identical effect for every noise; once the ring's size matched each noise's real radius, players understood at once and planned with it. Speaker: Nels Anderson. [read] — [Game Informer, "Afterwords"](https://www.gameinformer.com/b/features/archive/2012/10/15/afterwords-mark-of-the-ninja.aspx)
- The ring is a spreading blue circle on the playfield, meant to be unobtrusive but clear. Anderson: stealth is about anticipation and planning, and learning hidden systems through failure drives newcomers away. [read] — [Game Developer, "Reinventing stealth in 2D"](https://www.gamedeveloper.com/design/reinventing-stealth-in-2d-with-i-mark-of-the-ninja-i-)
- Mike Bithell treats visible sound ranges in Volume as a player tool comparable to eagle vision in Assassin's Creed or shadows in Splinter Cell. [snippet] — [Game Developer, on Volume](https://gamedeveloper.com/audio/-i-thomas-was-alone-i-dev-brings-his-own-twist-to-stealth-game-design)

**Vision cones and facing**
- Shadow Tactics (Mimimi, 2016) draws one enemy cone at a time with sharp edges and no gradients so players can act with pixel precision. Zones: no cone (free), dark green (safe only while crouched), bright green (off-limits), dotted (bushes), and a striped pattern on the dark zone so it stays identifiable with no bright zone beside it. Author: Moritz Wagner, lead designer. [read] — [Game Developer, "Dynamic detection in Shadow Tactics"](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- All Shadow Tactics guards share one cone size, sweep and speed, unchanged across difficulties, so players never relearn the rules. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- Volume: Bithell said he had played Metal Gear Solid through its small radar and wanted that situational awareness scaled up to the whole screen, which is why cones are so prominent; he wants players to see what guards can see and are thinking. The game is built around occlusion, not shadow. [snippet] — [Game Developer](https://gamedeveloper.com/audio/-i-thomas-was-alone-i-dev-brings-his-own-twist-to-stealth-game-design); [SPOnG interview](https://spong.com/feature/10111139/Interview-Mike-Bithell)
- Sly Cooper, a third-person 3D game, gives guards torches that cast obvious pools of yellow light, making the dangerous area visible in the world itself. Guards without torches have a wider sight range. [snippet] — [Game Maker's Toolkit, School of Stealth transcript](https://amara.org/videos/4SwBdOk0E4LH/en/3100597); [Sly Cooper fan wiki, "Guards"](https://slycooper.fandom.com/wiki/Guards)
- Splinter Cell: Blacklist uses a box for focused vision and a coffin-shaped, movement-sensitive volume for peripheral vision, because a single cone tested as too wide and too strong at range (Martin Walsh, GDC 2014, as reported). [read, secondary] — [Game Design Skills, Alexander Brazie](https://gamedesignskills.com/game-design/stealth/)
- Mark of the Ninja shows guard sight as wedges of light; Dishonored's Dark Vision highlights view cones. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)

**Detection building over time, and from where**
- Game Maker's Toolkit describes detection as gradual: awareness grows while the player is in a cone and fills more slowly with distance, peripheral vision, low light, crouching or stillness; most games mirror the guard's meter on the HUD. [snippet] — [GMTK transcript](https://amara.org/videos/4SwBdOk0E4LH/en/3100597)
- Shadow Tactics: entering a cone plays a unique sound, the cone locks to the character, the game slows, and the green cone fills with yellow from the guard's eyes outward; detection occurs when the yellow reaches the character. The designer found a moving fill clearer than Desperados' static colour change. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- Far Cry 3's indicator shows that an enemy is spotting the player, how well, and from which direction. [snippet] — [TV Tropes](https://tvtropes.org/pmwiki/pmwiki.php/Main/VisibilityMeter)
- Metal Gear Solid V: an indicator points toward a guard who is starting to notice; reduce visibility and it fades without an investigation. Author: Tom Francis. [read, truncated] — [PC Gamer, "Metal Gear Solid 5's failure spectrum"](https://www.pcgamer.com/metal-gear-solids-failure-spectrum)
- MGSV separates a white stage (will investigate) from a red stage (combat alert). [snippet] — [Gamepressure guide](https://www.gamepressure.com/mgs5thephantompain/enemies-states-of-alert/z27b18)
- Dishonored: markers over NPC heads show four detection levels, with red bolt icons at full detection. [snippet] — [PC Gamer on Bethesda's guide](https://www.pcgamer.com/dishonored-chaos-guide-stealth-no-detection-explanation); [Gameranx](https://gameranx.com/updates/id/10285/article/trouble-with-sneaking-in-dishonored-check-out-this-guide-from-bethesda/)
- Dishonored began HUD-less; the team quickly found stealth needed awareness feedback. Speaker: Harvey Smith. [snippet] — [Inverse](https://www.inverse.com/article/21284-dishonored-2-harvey-smith-interview)

**Alert state and last known position**
- Mark of the Ninja guards have three clearly separate awareness levels, each with cues for what triggered it and what the guard is doing. A ghost image marks where the player was last seen and guards run there; guards investigating a noise walk to its source and look at it. Anderson's rule: when a guard's behaviour changes, the player should know at once what caused it. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- A guard who glimpses the player at the edge of vision hurries over without going to full alert. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Anderson on why everything is surfaced: systems should be "very understandable" so players can see consequences before committing. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules); [PC Gamer coverage](https://www.pcgamer.com/uk/stealth-game-design-mark-of-the-ninja/)
- Guard states run at ease, suspicious, alerted; the player should get time to react during the suspicious stage. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- A developer post for the indie stealth game Severlink frames the core UI problem as making the meter always agree with what the player believes from the lighting on screen. [snippet] — [BackerKit update](https://www.backerkit.com/c/projects/chosenbun/severlink-y2k-stealth-action-video-game/updates/43815)

### Inferences
- The existing feedback (awareness arc, status plate, noise meter, over-head icons) already covers "am I being noticed and from where". The gap the sources point at is the step before that: **where is it safe to stand**. Cones are not drawn and light does nothing, so the player has no way to plan, only to react. Anderson's and Bithell's argument is that planning information is what makes stealth feel like stealth.
- How to show sight in an over-the-shoulder raycast view, in rising cost:
  1. Minimap cones for hunters that are already shown (near or in view): flat fill, crisp edge, one pattern for the "only if you move" fringe, following Shadow Tactics' no-gradient rule. Cheapest, and keeps fog-of-war honest.
  2. Sly Cooper's solution, which suits a raycaster well: give patrolling hunters a torch or make their sight a visible floor patch. Tiles inside a hunter's sight get a tint or brightness lift when the floor is drawn, so the danger zone is literally lit ground in the 3D view. Since light is per tile anyway, this is a per-tile flag rather than new geometry.
  3. A facing cue on the sprite itself: an eye-line tick, a cap brim, a torch sprite or a small ground arrow at the feet. With 8-direction sheets the facing is already legible up close; at distance and at three-quarter angles it is not, and a ground marker fixes that.
- Show one hunter's zone at a time when several overlap (the nearest or most aware), following Shadow Tactics' single-cone rule, to keep phone screens readable.
- A last-known-position ghost is cheap with billboards: a translucent or dithered copy of the player sprite at the remembered tile plus a minimap mark. It explains where the hunter is running and why, which is Anderson's cause-visibility rule.
- The noise meter tells the player how loud they are but not how far it carries. Klei's experience says the radius is the useful part: draw an expanding ring on the floor around the third-person character and on the minimap, at the true simulated radius.
- Third person removes the Thief problem of not seeing your own body. Mark of the Ninja's approach becomes available: change the player sprite when hidden (darken to near-silhouette with a rim colour) instead of relying on the "Hidden" plate alone.
- Keep hunter perception rules identical across hunters and difficulties where possible, or make any difference visible on the character (a teacher with a torch sees further), in line with Shadow Tactics' fairness rule.

### Gaps
- Metal Gear Solid's "!" and "?" icons and Hitman's detection UI: no design sources retrieved.
- No published numbers found for detection fill times, grace windows or cone angles in any of these games; the Shadow Tactics article explicitly gives none.
- No Sucker Punch statement found on why Sly Cooper's torch beams were designed as they were; the observation comes from a video essay summary.
- The GMTK transcript was blocked (403); GMTK items are from a search summary.
- No designer source found on screen-edge vignettes or alert colour shifts with specific colours or timings.
- No source found on drawing vision cones in an over-the-shoulder 3D view specifically (as opposed to top-down or isometric).

## 3. Character animation as communication: which states buy the most readability, and how sprite games handle frames, facing and alertness

### Takeaway
Animation is an information channel in stealth: pose, pauses and speed tell the player a guard's state before any icon does, and animators say even a single anticipation frame measurably improves readability. Classic sprite shooters got by on very little: Wolfenstein 3D's chasing guard loops four walk frames with built-in standing pauses, and Doom stores one-off events such as deaths as rotation-free frames, drawn once.

### Cited Findings

**Anticipation and silhouette**
- Animator Mariel Cartwright (Skullgirls, GDC 2014): anticipation is what gives a move contrast, readability and power, and even one frame of it makes a move read much better; for fast characters silhouette is the main tool, so key elements should be exaggerated. [snippet] — [80.lv, "Tips on making fluid and powerful animations"](https://80.lv/articles/tips-on-making-fluid-and-powerful-animations)
- Enemy attacks are commonly structured as anticipation, attack, recovery, and the silhouette during anticipation should hint at what is coming. [snippet] — [Game Developer, "Anatomy of an enemy attack in Dark Souls 3"](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
- A telegraph usually combines animation, sound, voice, visual effects and sometimes haptics, not animation alone. [snippet] — [Game Developer, "Enemy attacks and telegraphing"](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing)
- Developers tend to skimp on anticipation frames. [snippet] — [Game Developer, on silhouettes in fighting games](https://gamedeveloper.com/design/why-one-developer-says-fighting-game-devs-need-to-think-about-silhouettes)
- The quickest test of a pose is to fill it in as a silhouette and see whether it still reads. [snippet] — [Game Developer, "Adding weight to your game design, part 3: staging"](https://gamedeveloper.com/design/adding-weight-to-your-game-design-part-3-staging)

**State telegraphing in stealth games**
- Alertness is shown through pose: relaxed stance for at ease, a cocked ear for suspicion, scanning eyes or running for high alert. Icons reinforce the animation. Audio does the same job: a whistling guard is calm; running feet and shouts mean pursuit. Dialogue can reveal intent, such as one guard calling another over. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- Mark of the Ninja: a guard investigating a sound walks to the source and visibly looks at it. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- In stealth rigs the head and upper spine should lead attention; a body that turns with a head snapping round late looks wrong. [snippet, low authority] — [StudyRaid, character rigging for stealth](https://app.studyraid.com/en/read/99669/4471864/character-rigging-for-stealth-mechanics)
- Little Nightmares shows each enemy in a non-confrontational setting first, to build dread and let the player read it, before the room where the player must deal with it; danger is telegraphed well in advance even in chases. [snippet] — [Level design analysis, Dalhousie student blog](https://web.cs.dal.ca/~marzlin/tabea/blog/level-puzzle-design-little-nightmares/index.html)
- Little Nightmares: in one scene only a pair of grabbing arms is shown, and not seeing the owner makes it scarier. For the Doctor in the sequel, the team treated camera choice as critical so players can judge whether he can reach them. [snippet] — [Game Developer, on Little Nightmares](https://gamedeveloper.com/design/crafting-the-bizarre-off-kilter-gameworld-of-i-little-nightmares-i-); [Bandai Namco interview](https://funfare.bandainamcoent.co.jp/7681/)
- Thief's guards signal state largely by voice; programmer Tom Leonard's goal was to hold the player on the cusp of discovery. [snippet] — [UAL game design blog, Thief case study](https://wemakestuffforfun.myblog.arts.ac.uk/?p=29)

**Wolfenstein 3D (1992)**
- Each enemy is a state machine (standing, patrolling, chasing, attacking, dying); each state has think and action functions, a timer and a next-state pointer. A standing guard's state points to itself. A chasing guard cycles four walk frames with pauses: chase 1, standing pause, chase 2, chase 3, standing pause, chase 4. The heartbeat is 70 ticks per second. [read] — [Game Engine Black Book: Wolfenstein 3D excerpt](https://wolfenstein3d.nl/blackbook7/)
- Enemies notice the player by proximity, sight or sound, with sound the most important. The map is pre-divided into up to 37 sound areas with a connectivity matrix updated as doors open and close. Ambush-flagged enemies ignore sound and react only to sight. Patrols follow hand-placed turn tiles with no pathfinding. [read] — [Black Book excerpt](https://wolfenstein3d.nl/blackbook7/)
- The guard's art sheet includes an unused hands-raised surrender frame. [snippet] — [The Cutting Room Floor](https://tcrf.net/Development:Wolfenstein_3D_(DOS))

**Doom (1993)**
- Sprite lumps are named by a four-character prefix, a frame letter and a rotation digit. Rotations 1 to 8 are the eight viewing angles; rotation 0 means one image from every angle, which is how death frames are stored. Some ports add eight more rotations. [snippet] — [Doom Wiki, "Sprite"](https://doomwiki.org/wiki/Sprite); [ZDoom Wiki](https://www.zdoom.org/wiki/Creating_new_sprite_graphics)
- One image can serve two rotations by mirroring (a lump named with two frame and rotation pairs is flipped for the opposite side). [snippet] — [Doom Wiki](https://doomwiki.org/wiki/Sprite); [ZDoom Wiki](https://www.zdoom.org/wiki/Creating_new_sprite_graphics)

**Modern retro-FPS sprite pipelines**
- Bloodshed pre-rendered more than 40 high-poly enemy models into over 5,700 sprites. Boltgun also renders animated 3D meshes to sprites. [snippet] — [Xbox Wire, Bloodshed](https://news.xbox.com/en-us/2025/10/24/bloodsheds-journey-from-art-prototype-to-release/); [Xbox Wire, Boltgun](https://news.xbox.com/en-us/?p=202509)
- Nightmare Reaper and Gibhard give sprites bump or normal maps so they take light with apparent depth. [snippet] — [80.lv, Nightmare Reaper](https://80.lv/articles/nightmare-reaper-how-an-indie-studio-created-a-retro-inspired-fps-game); [80.lv, Gibhard](https://80.lv/articles/gibhard-indie-shooter-hardcore)

### Inferences
Ranked by readability gained per frame drawn, given 8-direction sheets with only idle and walk today:

1. **Startled / double-take, 1 frame, no rotations.** Doom's rotation-free convention means this can be drawn once (or front and back). It is the anticipation frame Cartwright describes: held for a beat when a hunter first notices, it gives the awareness arc a face and makes the "!" feel earned. Highest value, lowest cost.
2. **Look-around, 2 frames (head left, head right).** If the sheets can be split into body and head layers, these are head-only overlays reused across all 8 body directions, so 2 drawings instead of 16. Used for "suspicious" pauses, for searching at a last known position, and as an idle variation that tells the player the hunter is about to turn.
3. **Catch / lunge, 2 frames (reach, grab), facing the camera.** In third person the catch is the most-watched moment and currently has no animation. Little Nightmares suggests it does not even need the whole body: arms entering frame can carry it. A reach frame before the grab is also the fairness window.
4. **Player crouch or sneak, 1 pose per direction (or a squashed walk with a lowered head).** In third person the player sprite is the best stealth readout there is.
5. **Player hidden variant: no new frames.** Darken the existing sprite toward silhouette with a rim colour (Mark of the Ninja).
6. **Stunned, 1 to 2 frames, no rotations,** with the existing stars.
7. **Throw, 2 frames (wind-up, release),** needed only from behind since the camera sits behind the player.

Further points:
- The current squash, stretch and speed-up tricks are legitimate, but they change timing and not silhouette. The silhouette test says a state reads when its outline differs. One distinct key pose per state matters more than smoother motion.
- Wolfenstein's pauses inside the walk loop are free: a suspicious walk can be the patrol walk with longer holds on the contact frames and a slower timer.
- Head leads body. Even without new art, a hunter about to turn can pause on an idle frame for a few ticks, then snap to the new direction. With head overlays, turn the head one direction step ahead of the body.
- Pair every animation telegraph with a sound, as the telegraphing guidance says.
- Give each of the five hunters one signature idle tic so they are recognisable in silhouette and motion (a teacher checking a watch, a schoolboy bouncing a ball). Dishonored's "known traits read before they move" is the principle.
- Wolfenstein's door-gated sound areas fit a tile-grid school with classroom doors, and give doors a clear stealth meaning.
- Does not transfer: blended look-at, inverse kinematics, 60-frame hand animation, pre-rendering from 3D models.

### Gaps
- Exact Wolfenstein 3D rotation and frame counts per enemy were not confirmed in an opened source. My unverified recollection: eight rotations for standing and for each of four walk frames, with attack, pain and death drawn from the front only.
- Doom Wiki was blocked and ZDoom Wiki timed out, so per-monster frame counts and tic durations are unsourced. My unverified recollection: four walk frames with eight rotations, plus attack frames, one pain frame and a rotation-free death sequence.
- Build-engine enemy frame counts: not researched.
- No sources for Gloomwood, Dusk, Prodeus, Cultic or Selaco enemy animation. Gloomwood and Dusk are polygonal as far as I know, so they may be less relevant than hoped.
- No source gives frame counts or timings for idle fidgets, double-takes, look-arounds or catch animations in any stealth game. The ranking above is inference.
- The anticipation items come from search summaries of animator talks, not the talks themselves. Jonathan Cooper's book Game Anim was suggested by results but not consulted.
- Tom Leonard's "Building an AI Sensory System" was not found in readable form.

## 4. The player's body on screen and hiding-spot views: third-person stealth animation, peeking, locker view, throwing

(The brief's original first-person hands and view-model angle was replaced by the coordinator's correction; this section covers third-person player presentation and keeps the first-person locker view.)

### Takeaway
In third person the player character's own pose is a stealth readout, and cover, peek and crouch poses are standard vocabulary. First-person hiding works because the player is shut inside looking out through a restricted view with something still to do; the documented cautions are that the hide interaction must be taught before it can kill, and that a hunter who loiters at the hiding spot stops being believable.

### Cited Findings
- Third-person cover systems are described as layers: a snap into a wall-hugging pose, a lean or peek that tilts head and torso past the edge, and actions from cover. One guide suggests the move from idle-in-cover to a peek should take about 4 to 6 frames at 30 fps. [snippet, low-authority commercial blog; treat the number as a rule of thumb] — [MoCap Online, "Stealth Game Animation Design"](https://mocaponline.com/blogs/mocap-news/stealth-game-animation-design)
- Some stealth games show visibility through the character's body language, tightening the pose as risk rises. [snippet, same source] — [MoCap Online](https://mocaponline.com/blogs/mocap-news/stealth-game-animation-design)
- Mark of the Ninja changes the player character's rendering itself between hidden and lit. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Little Nightmares II chases often have the player sprinting toward the camera with the pursuer looming large behind. [snippet] — [NME review](https://www.nme.com/reviews/little-nightmares-2-review-2875979)
- Alien: Isolation uses lockers as the main hiding place. From inside, the player watches the creature enter and approach. If it suspects the room it may come up sniffing, and the game prompts the player to pull back and hold their breath; failing gets the player dragged out. [snippet] — [GamesBeat hands-on](https://gamesbeat.com/why-alien-isolation-is-so-freaking-hard-and-why-this-may-deaden-its-scares-hands-on-preview/)
- Hiding is never guaranteed: a well-timed hide can still fail, and the motion tracker is audible to nearby enemies, so using it inside a locker is a risk. [snippet] — [PC Gamer hands-on](https://www.pcgamer.com/alien-isolation-hands-on-pc-gamer-vs-the-monster); [GamesBeat](https://gamesbeat.com/why-alien-isolation-is-so-freaking-hard-and-why-this-may-deaden-its-scares-hands-on-preview/)
- The designers wanted even brief glimpses of the creature to sell its nature, since a hiding player sees little of it. [snippet] — [PC Gamer hands-on](https://www.pcgamer.com/alien-isolation-hands-on-pc-gamer-vs-the-monster)
- Criticism: one review says the hold-breath mechanic arrives without foreshadowing, so the first death to it feels arbitrary; another says the creature sometimes lingers implausibly in one room. [snippet] — [GameSpot review](https://gamespot.com/reviews/alien-isolation-review/1900-6415897/); [Kotaku review](https://kotaku.com/alien-isolation-the-kotaku-review-1641975245)
- Amnesia: The Dark Descent makes light a trade: it protects sanity but exposes the player, and hiding in darkness (including wardrobes) breaks pursuit but drains sanity, so the player cannot sit in the dark forever. [snippet] — [Game Developer analysis](https://gamedeveloper.com/design/-quot-try-to-set-the-night-on-fire-quot-amnesia-the-dark-descent-analysis); [Amnesia Wiki, "Hiding"](https://amnesia.fandom.com/wiki/Hiding)

### Inferences
- The switch from over-the-shoulder to first-person at the locker is itself a strong device: the camera change marks hiding as a different mode and removes the player's wide view exactly when they most want it. Lean into it:
  - Draw the world through a static overlay of dark horizontal slats with thin gaps, narrow and darken the view, and muffle audio.
  - Let the hunter sprite scale up to fill the slats as it approaches; a billboard at point-blank range is naturally imposing, and a close-up face frame (rotation-free, drawn once) pays off Alien: Isolation's "every glimpse counts".
  - Give the player something to do: a hold-to-stay-quiet input with a small breath meter, tied to the existing noise meter.
  - Make the transition a beat: door slam sound, quick fade or iris, a single small shake.
- Teach the locker check safely the first time, and cap how long a hunter loiters. Make a failed hide always traceable to a visible cause (seen entering, noise), per Klei's rule.
- Give hiding a cost so it is not a parking spot (Amnesia's lesson): a patrol that eventually checks lockers, a timer on the objective, or a hunter who remembers a locker that worked once.
- Third-person wall press and corner peek without new art: when the player hugs a wall tile near a corner, slide the camera sideways past the corner and offset or squash the sprite against the wall. The camera move is the peek. One "flat against wall" pose per side would make it read properly.
- During a chase, consider swinging the camera to show the pursuer behind the player, or pulling back and widening the field of view. Little Nightmares frames chases so the threat is on screen; an over-the-shoulder camera normally hides exactly the thing the player is fleeing, which leaves the awareness arc doing all the work.
- Posture as readout: lower and tighten the player sprite as the awareness bar fills (a few pixels of squash and a faster idle), reusing the existing squash trick for meaning.

### Gaps
- Outlast: no sources found on its locker and under-bed hiding.
- Metal Gear Solid's wall press and corner camera, and Splinter Cell's or Hitman's third-person cover presentation: no design sources retrieved. The third-person animation items come from one commercial blog and are weak.
- Thief and Dishonored leaning and keyhole peeking: nothing retrieved.
- The PC Gamer making-of for Alien: Isolation was truncated. The attribution of individual locker details to specific outlets comes from a combined search summary and should be checked.
- No source found on third-person cameras in raycast or sprite-based 3D games.

## 5. Props and interactive objects: which props matter, how they carry world-building and affordance at once, how interactivity is signalled

### Takeaway
The props that matter in stealth are those that change what guards can see or hear (lights, noise makers, doors, hiding places, floor surfaces), and the best games make them native to the setting so dressing and mechanics are the same objects. Designer commentary on highlighting is thin; what exists favours a consistent rule (an era, a colour per system) over per-object glow.

### Cited Findings
- Thief ties props to both senses: lights can be put out with water arrows, moss arrows lay a quiet surface, thrown noisemakers pull guards away. The Hammerites' electric lights cannot be put out, so rooms play differently depending on their fittings. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- Hard floors in Thief (marble corridors, steel walkways) are described by one critic as more frightening than the enemies. [read, truncated] — [PC Gamer, Jeremy Peel](https://www.pcgamer.com/stealth-is-everywhere-in-games-but-the-innovations-of-thief-have-been-forgotten)
- Throwing a rock is the stock distraction; Hitman is credited with more characterful, place-specific ones such as an overflowing sink or a thrown banana. MGSV adds a decoy. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- Hitman's Instinct mode shows enemies through walls and highlights interactive items. [snippet] — [GameSpot, Hitman 3 review](https://gamespot.com/reviews/hitman-3-review-perfect-execution/1900-6417632/)
- IO Interactive's Marin Ansdal describes opportunities as poetic justice for the target, toy-box mechanics and a strong payoff presentation. [snippet] — [TechRadar](https://www.techradar.com/gaming/how-does-ioi-come-up-with-hitman-world-of-assassinations-creative-murder-methods-its-senior-level-designer-says-its-a-combination-of-serving-poetic-justice-to-the-target-intriguing-toy-box-mechanics-and-a-juicy-payoff-presentation)
- IO's Mette Podenphant Andersen has described using social-science ideas about how people behave in spaces to guide players while keeping levels believable. [snippet] — [PC Gamer](https://www.pcgamer.com/how-the-creators-of-hitman-use-social-science-to-design-perfect-murder-playgrounds)
- Alien: Isolation's prop rule doubles as world-building: every device plausible for a 1979 set, with signage and decor in the film designers' graphic language. In-world terminals are deliberately clunky, and playtesters found that fitting. [read] — [Art of the Title](https://www.artofthetitle.com/title/alien-isolation/)
- The motion tracker is an active prop: it must be raised and aimed, feels unreliable, and makes noise. [snippet] — [MCV](https://www.mcvuk.com/development-news/18-things-we-learned-about-alien-isolation-last-night/); [PC Gamer hands-on](https://www.pcgamer.com/alien-isolation-hands-on-pc-gamer-vs-the-monster)
- Batman: Arkham Asylum's gargoyle perches are safe until enemies booby-trap them, which stops one hiding prop becoming a permanent crutch. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- Wolfenstein 3D treats doors as gates between sound areas. [read] — [Black Book excerpt](https://wolfenstein3d.nl/blackbook7/)
- Sly Cooper turns a guard's torch into both a character prop and the visible danger zone. [snippet] — [GMTK transcript](https://amara.org/videos/4SwBdOk0E4LH/en/3100597)
- Monaco uses one colour per hazard family on an otherwise grey map. [read] — [Kill Screen](https://www.killscreen.com/kill-screen-review-monaco-will-steal-your-time-and-your-heart/)

### Inferences
- A school supplies native versions of every classic stealth prop: bell or fire alarm, PA speaker or classroom phone, a thrown ball, a dropped tray, a vending machine, squeaky gym floor against carpeted library (Thief's floor materials), light switches and blinds (Thief's lights), lockers, cupboards and under-desk space, a hall pass or staff key.
- Hitman's "poetic justice plus payoff" suggests tying distractions to each named hunter: the sports teacher who cannot ignore a bouncing ball, the rival who always goes to a ringing phone. That gives five hunters five personalities with no new animation.
- Mix switchable and fixed lights (lamp with a wall switch against daylight from a window), so rooms differ in how they can be solved. This only pays off once light affects detection (section 6).
- For interactivity signalling in low-res pixel art: reserve one accent colour that appears on nothing else, add a proximity cue (one-pixel outline or brightness pulse when in reach), and consider an optional Instinct-style highlight as an assist setting. Because the props are painted in code, the accent can be a palette slot swapped per state.
- The style gap can serve affordance: if characters are the only smooth things, then "smooth equals alive and dangerous, pixel equals world" is a readable rule. Do not break it with smooth props.
- Rotate a hiding prop's safety (the gargoyle lesson): a hunter who found the player in a locker starts checking lockers.
- Keep non-interactive dressing (noticeboards, trophies, clocks) lower in contrast and saturation than interactables so it does not compete at low resolution.

### Gaps
- No designer source found on how any stealth game signals interactivity as a deliberate visual language. The Instinct item is a reviewer's description.
- The cardboard box, Hitman's coin, Dishonored's bottles and keyholes: no design-history sources retrieved.
- No source found on dressing a school, office or mansion convincingly in a stealth game.
- Vents, loot placement and cameras: not covered.

## 6. Lighting and atmosphere: light as a visible gameplay layer, and cheap tricks for raycasters

### Takeaway
Stealth lighting should be built for legibility: clear pools, sharp boundaries, few tiers, and a readout that agrees with the picture. Doom's model is a proven low-cost template (one brightness per sector, a 32-step darkening table, distance dimming, and a fixed brightness offset between wall orientations), and Gloomwood shows three light tiers are enough to carry a whole detection system.

### Cited Findings
- Clint Hocking: light stealth spaces for gameplay intent, like stage lighting; sharp, clean shadows tell players whether they are hidden; realistic diffuse light blurs that; keep a visibility gauge as backstop. [read, secondary] — [FRVR](https://frvr.com/blog/news/splinter-cell-designer-says-one-of-the-difficulties-with-modern-stealth-games-is-realistic-lighting/)
- Mark of the Ninja treats light and dark as fully binary, with the character's rendering as the indicator. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)
- Gloomwood uses three practical tiers: full light (seen from far), half-light (seen only up close), darkness (not seen), with a ring HUD element that brightens to match. [snippet] — [TheGamer](https://www.thegamer.com/gloomwood-early-access-review/); [TechRaptor](https://techraptor.net/gaming/previews/gloomwood-stole-my-heart-away)
- Thief's light gem exists because players could not judge their own lighting, and the system did not work until they could. [read] — [Game Developer](https://www.gamedeveloper.com/design/building-the-original-i-thief-s-i-revolutionary-stealth-system)
- Shadow Tactics night levels shrink cones and enlarge the dark zone, but any light source always creates a bright zone. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- Volume chose occlusion over shadow as its hiding model to stay fast and arcade-like. [snippet] — [SPOnG](https://spong.com/feature/10111139/Interview-Mike-Bithell)
- Amnesia couples light to a second resource so neither light nor dark is free. [snippet] — [Game Developer analysis](https://gamedeveloper.com/design/-quot-try-to-set-the-night-on-fire-quot-amnesia-the-dark-descent-analysis)
- Doom's COLORMAP is a set of lookup tables remapping the palette to darker versions; maps 0 to 31 are brightness levels, 0 brightest. [snippet] — [Doom Wiki, "Colormap"](https://doomwiki.org/wiki/Colormap)
- Each sprite, wall column and floor span picks a colormap from both the sector's light level and its distance from the viewer, so even a very dark sector looks fairly bright at point-blank range. [snippet] — [Doom Wiki, "Light diminishing"](https://doomwiki.org/wiki/Light_diminishing); [Doomworld thread](https://www.doomworld.com/forum/topic/40279-how-does-light-fading-work/)
- Sector brightness is stored 0 to 255 but effectively rounds to steps of 16, which is why Doom's falloff looks banded. [snippet, forum] — [Doomworld](https://www.doomworld.com/vb/post/1223723)
- "Fake contrast": walls along one map axis are drawn slightly darker and along the other slightly brighter so corners read in an engine with only ambient light. [snippet] — [ZDoom Wiki, "Fake contrast"](https://www.zdoom.org/wiki/Fake_contrast)
- Obra Dinn: dither sparingly; Bayer patterns hold tone, blue noise looks organic; unstable dither flickers under camera motion. [read] — [PlayStation Blog](https://blog.playstation.com/archive/2019/10/17/lucas-pope-on-return-of-the-obra-dinns-art-style)
- A lamp can be warmed up by pulsing the scale and opacity of a soft translucent circle; layered sine waves give cheap organic flicker and sway. [read] — [Game Developer, Nathan Lovato, "Squeezing more juice out of your game design"](https://www.gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-)
- HD-2D teams use lighting, bloom and depth of field specifically to bind 2D characters to the world. [snippet] — [80.lv](https://80.lv/articles/interview-how-final-fantasy-resonance-turns-hd-2d-pixel-art-into-a-cinematic-experience/)

### Inferences
- The lighting is already baked per tile and purely cosmetic. Making it count is mostly a rules change plus a readout, not a rendering project:
  - Collapse tile light into three named tiers (lit, dim, dark) as Gloomwood does, and scale each hunter's sight range by the tier of the tile the player stands on.
  - Show the tier on the player: third person allows Mark of the Ninja's method (darkened near-silhouette sprite with a rim colour when in the dark tier), which needs no new HUD. The existing status plate can echo it.
  - Hunters should brighten and darken with their tile too, so a hunter stepping into a pool visibly "lights up".
- Whether to adopt shadow at all is a real choice. Volume deliberately skipped it for pace. In a daytime school, occlusion (desks, lockers, doors, corners) is the believable hiding model and light is the exception (store rooms, a corridor with lamps off, blinds drawn). A modest version: light matters only where the level says so, and those places look unmistakably different.
- Doom's "dark sectors look bright up close" contradicts a stealth readout. Let tile light dominate and keep distance dimming gentle, so the picture never disagrees with the indicator (the Severlink and Hocking point).
- Make pools hard-edged at the tile boundary on floor and walls. Use colour temperature as a code: warm pool for a lamp that can be switched off, cool shaft for a window that cannot.
- Flicker a lamp by stepping its tile light between two or three levels on layered sine timers. If light affects detection, a flickering lamp becomes a timing puzzle.
- A hunter's torch as moving light (the Sly Cooper idea) unifies three systems: it is the vision cone made visible, it is light as gameplay, and it is a character prop. In a tile engine it is a per-frame set of flagged tiles in front of the hunter.
- Palette or lookup-table shifts are the cheapest colour grade: cool and slightly desaturated for calm, warmer and higher contrast for alert. Since lighting is a lookup already, a second table per mood costs almost nothing.
- Fog should fade toward the mood colour but be capped so a lit doorway at the end of a corridor still reads as lit.
- Ordered dithering between light steps suits the look and hides banding; keep it to the transitions and fixed to the screen grid.
- Fake contrast between wall orientations costs nothing and sharpens corners, which matters for an over-the-shoulder camera where the player must judge what is round the corner.
- Does not transfer: dynamic shadows, normal-mapped sprites, ray-traced light. None is needed for legibility.

### Gaps
- Doom Wiki pages were blocked, so the COLORMAP and light-diminishing details are snippet-level and not checked against source code.
- Build engine shade tables: not researched.
- No designer source found on colour grading for calm against alert, time-of-day lighting in stealth levels, or flicker timing.
- Thief's lighting technology and level-lighting practice: no source opened.
- No source found on a raycaster-based game that uses light for stealth detection.

## 7. Juice and screen effects for detection, chase, catch and escape

### Takeaway
The highest-value juice in stealth is a short, unmistakable detection beat that also gives the player a chance to respond: a unique sound, a brief slow-down and a visibly filling indicator, as in MGSV's Reflex Mode and Shadow Tactics. The game-feel talks supply the toolbox (hit pause, camera kick, easing, permanence, strong feedback sounds) and warn that restraint suits tense games better than bounce.

### Cited Findings

**Grace moments on detection**
- MGSV's Reflex Mode slows time for a few seconds when a guard spots the player; neutralising that guard in time prevents the alarm. It can be turned off, and playing without it earns a score bonus. [snippet] — [Metal Gear Informer](https://www.metalgearinformer.com/metal-gear-solid-v-slow-motion-mechanic-can-be-switched-off/); [Metal Gear Informer, no-Reflex bonus](https://www.metalgearinformer.com/metal-gear-solid-v-will-reward-you-for-not-using-reflex-mode/)
- Tom Francis's "failure spectrum": the range of states between clean success and total failure in which the player has failed a little but keeps playing. He argues MGSV has the genre's usual safety nets plus Reflex Mode at the critical moment. [read, truncated] — [PC Gamer](https://www.pcgamer.com/metal-gear-solids-failure-spectrum)
- Shadow Tactics pairs a unique sound, slow motion and a yellow fill running down the cone, added to give players ways to avoid detection before reaching for quickload. Some players feel the slow motion as a punishment and the lead designer says it needs revisiting. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- Mark of the Ninja puts a checkpoint between every meaningful encounter with near-instant reloads, because patient players hate long replays and fear of lost progress breeds dull, repetitive tactics. Anderson cites Super Meat Boy and Trials. [read] — [Game Developer](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)

**Chase and catch staging**
- Little Nightmares II frames chases with the player running toward the camera and the pursuer looming behind. [snippet] — [NME review](https://www.nme.com/reviews/little-nightmares-2-review-2875979)
- Little Nightmares telegraphs danger well ahead even in chases, and Tarsier chose cameras so players can judge whether an enemy can reach them. [snippet] — [Level design analysis](https://web.cs.dal.ca/~marzlin/tabea/blog/level-puzzle-design-little-nightmares/index.html); [Bandai Namco interview](https://funfare.bandainamcoent.co.jp/7681/)
- A grab shown as arms alone can be scarier than showing the whole creature. [snippet] — [Game Developer](https://gamedeveloper.com/design/crafting-the-bizarre-off-kilter-gameworld-of-i-little-nightmares-i-)
- Tarsier aims for tension, not horror as such. [snippet] — [Unreal Engine interview](https://www.unrealengine.com/developer-interviews/how-little-nightmares-ii-plumbs-the-depths-of-adolescent-angst)

**"The art of screenshake" (Jan Willem Nijman, Vlambeer)**
- Nijman takes a dull side-scrolling shooter and applies about 30 small tweaks. Two reported examples: the screen kicks slightly opposite to the direction of fire, and enemies have a 33% chance to explode harmlessly on death. The talk runs about 45 minutes. [read] — [Game Developer](https://www.gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)
- Items listed in secondary reproductions: basic animation and sound, lower enemy health, higher rate of fire, bigger bullets, muzzle flash, impact effects, hit reactions, permanence (debris that stays), camera lerp, screenshake, sleep or hit pause, weapon recoil, camera kick, random explosions, slow motion, and a meaningful game-over screen. [snippet] — [University of Bayreuth handout](https://medienwissenschaft.uni-bayreuth.de/wp-content/uploads/GxD-10-Game-Feel.pdf); [DK Liao recreation breakdown](https://dkliao.itch.io/the-art-of-screenshake-recreation/devlog/451576/quick-breakdown-of-all-the-effects)

**General juicing guidance**
- Linear interpolation looks unnatural; easing adds weight, and appearing UI elements should usually ease out. A hold of a few frames reinforces hits. Dust on running or landing and sparks on collision add impact. [read] — [Game Developer, Nathan Lovato](https://www.gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-)
- Feedback sounds should be full in the bass and mids and louder than everything else; quiet ambient beds ground the player; music is the most efficient emotional tool. [read] — [Game Developer, Lovato](https://www.gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-)
- Warnings: excess juice wastes time and annoys players; juice should reinforce the core mechanic; subtle animation suits story and horror games, bounce suits fast action. [read] — [Game Developer, Lovato](https://www.gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-)
- Alien: Isolation on PS4 mirrors the motion tracker ping on the controller light bar, flashing faster as the creature nears. [snippet] — [WhatCulture](https://whatculture.com/gaming/20-things-you-didn-t-know-about-alien-isolation?page=9)

### Inferences
A beat sheet for the four moments, built from the sourced parts and sized for sprites and a raycaster. The vignette, arc, plate and icons already exist; this is about sequencing and contrast.

- **Noticed (suspicious).** Hunter holds a look-around or startled frame; one soft, distinctive sound; awareness arc eases in. No shake. The stillness is the point.
- **Spotted.** A stinger used for nothing else; hit pause of a few frames; the hunter's rotation-free double-take frame with the "!" popping on an overshoot ease; a short camera kick or turn toward the hunter, since the over-the-shoulder camera may not be facing them; a brief slow-down while the last step of the bar fills (the Reflex-style grace moment, during which a locker or a broken sight line still saves the player); palette shift to the alert grade. Make the slow-down optional and short, given Shadow Tactics' complaints.
- **Chase.** Camera pulls back or widens slightly and gains a small run bob; music layer enters; dust puffs at the feet of player and hunter; the vignette pulses with proximity. Consider letting the hunter be visible on screen when close (camera swing or a rear-view inset), following Little Nightmares.
- **Catch.** Currently there is no animation, so the outcome reads as a rule firing. Minimum: the hunter's reach frame, then a freeze, a single strong shake, a hand or arm sprite entering frame, cut to the caught overlay. Show cause on the overlay (who caught you, where on the map), then restart fast, per Anderson.
- **Escape.** The neglected beat. Mark the moment the hunter gives up: a shrug or look-around frame and a spoken line, the alert grade easing back over a second or two, the music layer dropping out, the last-known-position ghost fading, a small exhale sound. Relief is what makes the next approach tense again.

Further points:
- Reserve shake for the catch and for physical impacts (door slam, ball hit). Constant shake would erase the contrast that makes the spotted beat land.
- Nijman's "permanence" works as evidence in stealth: a locker left ajar, a light left off, a ball at rest. These are alternate tile or sprite states, and hunters can react to them.
- Ease HUD motion: bar steps, arc and minimap pings should ease out and pulse on state change.
- Phone haptics are the equivalent of the light bar: one pulse on noticed, a stronger pattern on spotted, where the platform allows.
- Does not transfer: constant chromatic aberration or heavy post filters on a low-res image, which smear the pixel grid. At most a one to two pixel channel split for a few frames on the catch.

### Gaps
- "Juice it or lose it" (Jonasson and Purho) and Steve Swink's Game Feel: no source retrieved. The general guidance is from Nathan Lovato's tutorial, which covers similar ground but is not those works.
- Nijman's full list of 30 tweaks was not verified against the talk.
- Splinter Cell: Conviction's mark-and-execute and last-known-position silhouette: nothing retrieved.
- No published values for slow-motion factor or duration, hit-pause length or shake amplitude in any stealth game.
- No designer source on escape or "all clear" feedback in any stealth game, nor on result and rank screens.
- The Tom Francis article was truncated after its introduction.

## 8. HUD and diegetic UI: minimal versus informative, radar and minimap, accessibility

### Takeaway
Arkane's experience is the clearest data point: a HUD-less stealth game does not work until awareness feedback is restored. Good designs split the interface (a clean overlay for the player's own state, deliberately awkward in-world devices for the rest) and make information cost attention or risk, which also answers the complaint that a full radar turns stealth into watching the map.

### Cited Findings
- Dishonored started HUD-less and the team quickly found it needed awareness and health feedback. Harvey Smith played the first game with the UI off himself. [snippet] — [Inverse](https://www.inverse.com/article/21284-dishonored-2-harvey-smith-interview)
- Alien: Isolation splits interfaces: the character's own information is a minimalist, easy overlay; in-world interfaces are diegetic and deliberately clunky. McKellan concluded the UI should let players feel some of the character's friction, and playtesters reacted well. [read] — [Art of the Title](https://www.artofthetitle.com/title/alien-isolation/)
- The motion tracker was designed to feel unreliable and risky: raising it blurs the background, it must be aimed, and it is audible. [snippet] — [WhatCulture](https://whatculture.com/gaming/20-things-you-didn-t-know-about-alien-isolation?page=9); [MCV](https://www.mcvuk.com/development-news/18-things-we-learned-about-alien-isolation-last-night/)
- Radar criticism: one critique says parts of Metal Gear Solid can be played with eyes fixed on the Soliton radar, and calls the radar as much a problem as a solution. [snippet, opinion] — [GamingBolt](https://gamingbolt.com/metal-gear-solid-5-ten-things-that-needs-to-change/3)
- Bithell took the opposite lesson for Volume: he played Metal Gear Solid through the radar, so he scaled that awareness up to fill the screen. [snippet] — [Game Developer](https://gamedeveloper.com/audio/-i-thomas-was-alone-i-dev-brings-his-own-twist-to-stealth-game-design)
- Later Metal Gear entries gave less top-down information: MGS3's motion detector and MGS4's radar show vague blobs with no map layout. [snippet] — [Kotaku, MGS4 review](https://kotaku.com/metal-gear-solid-4-guns-of-the-patriots-the-kotaku-review-2000726365)
- Gloomwood's HUD is essentially one element. [snippet] — [TechRaptor](https://techraptor.net/gaming/previews/gloomwood-stole-my-heart-away)
- Shadow Tactics shows one cone at a time to limit information load. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)
- Stealth UI should communicate game state and threat direction so the player can change plan. [read] — [Game Design Skills](https://gamedesignskills.com/game-design/stealth/)
- Accessibility: never let a fixed colour alone carry essential information. Red-green difficulty affects about 8 to 10% of males. Add a second signifier (text, symbol, pattern, shape), check contrast with a simulator, offer presets plus free choice. Whole-screen filters are blunt. For two-way distinctions, orange against blue is safe for the three most common types, and adding a light-against-dark difference covers more. [read] — [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-colour-alone/)
- Shadow Tactics uses stripes and dots as well as colour to separate zones. [read] — [Game Developer](https://www.gamedeveloper.com/design/game-design-deep-dive-dynamic-detection-in-i-shadow-tactics-i-)

### Inferences
- The current HUD is on the informative side: arc, vignette, plate with bar, noise meter, over-head icons and minimap. Several say the same thing in different places. The sources suggest consolidating toward the world: let the hunter's own pose and over-head marker and the player's own sprite carry state, keep the directional arc (it is the one thing an over-the-shoulder camera cannot show), and consider making the status plate smaller or transient, appearing on change and fading.
- The fog-of-war minimap that shows hunters only when near or in view already follows the MGS3/MGS4 direction and avoids the Soliton problem. Two refinements: draw facing or a short cone for shown hunters, since position without facing invites guessing; and ping noise sources as rings, which is honest information the player earned by listening.
- There are two coherent philosophies and the game should choose one: Volume's (put full awareness on the main view, play fast and puzzle-like) or the later Metal Gear and Alien: Isolation one (ration information, make it cost something). The existing fog-of-war choice points to the second; visible floor sight zones point to the first. A middle path is to show sight zones only for hunters in view.
- A diegetic device suits a school (a phone, a hall-pass card, a watch) and could host the map, with the world still visible behind it.
- Alert colours: do not rely on red against green. Since the plate already uses words and a 6-step bar and the icons are shapes, the second signifier largely exists; check the arc and any floor tinting, and prefer an orange against blue pair with a brightness difference.
- Visual sound cues double as support for hard-of-hearing players and for phone play with sound off.
- On small touch screens, edge-anchored indicators and flat high-contrast shapes survive scaling better than minimap detail.

### Gaps
- No Kojima or Konami source links any radar change to the "players watch the radar" criticism; the criticism is sourced only to an opinion piece.
- Dead Space's diegetic UI: not researched.
- Only the colour guideline from Game Accessibility Guidelines was read; pages on audio visualisation, captions for barks and text contrast were not fetched.
- No source found on mobile stealth HUD design or on minimap conventions in retro-styled 3D games.
- Hitman's minimap and Instinct trade-offs: not sourced beyond a reviewer's line.
