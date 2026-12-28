# Bunk playtest

25 December 2026. One level, "Last Period". Uncommitted overnight build, played from the fresh web build in `build/web`.

## Verdict

I would play Bunk for ten minutes and then stop. The school is a pleasure to look at and the writing has a voice. But the game does not yet reward the thing it asks for. Sneaking took my careful player about four and a half minutes and earned a C. Sprinting through, getting caught on purpose and letting a teacher carry me most of the way to the gate took under a minute and earned a B. A newcomer who simply walks out of the first room is expelled or in detention within 15 to 40 seconds, and the game tells him almost nothing first. The overnight additions mostly work as built. The lines over heads are the best of them, and they are also the ones with the clearest fault: the HUD covers them.

## How I played, and what each way can and cannot show

- **Browser.** I served a copy of `build/web` and drove it in the built-in browser pane with synthetic key presses. The pane was hidden because nobody was at the machine, so it drew about 1.3 frames a second. To play at all I replaced the page's frame timer in the browser (not in the project) and ran the game in bursts of real-time frames between screenshots. So I played in stop-motion. I can report what is on screen. I cannot report frame rate, how the mouse feels, or anything that happens inside half a second. I reached the hall, the main corridor, Room 1, the south corridor and the staff room door. I never reached the playground or the yard in the browser.
- **Simulation.** A throwaway test drove `GameWorld` with four scripted players, eight random seeds each, through the whole level with retries. Scripts are not people. The careful script is clumsier than a good human. The runner knows the map. Read their numbers as bounds, not as averages of real players. I ran the scripts twice. The second time, three of them steered round hunters they could see or hear. The table is from the second batch. Two excerpts are from the first and say so.
- **Stills.** A throwaway widget test put the real game view on screen at desktop and phone sizes, placed hunters by hand, and saved PNGs. These use the real widgets and the real level. The test harness shows the touch layout and draws button icons as empty squares. Ignore those two things.
- **Sound.** I cannot hear. I measured the files, counted what would play from the simulation timelines, and counted audio objects in the browser.

Each finding below says which of these it came from.

## The overnight additions

### Lines over heads

What works:

- In open view they are readable. White pixel text with a dark edge sits just above the "!" marker. See [the Head starting a chase](playtest/13-head-line-chase.jpg) and [the Head after my ball landed](playtest/19-head-close-meter-empty.jpg). (Browser.)
- They carry real information. I threw a ball and the Head said "I heard that." and walked to where it bounced. I knew what he knew. (Browser, [screenshot](playtest/18-ball-thrown-i-heard-that.jpg).)
- Each of the five sounds like himself. Stub's "Who's there? I'm not alone!" and Slink's "He's hiding. They always hide." are good.
- For a careful player the rate is comfortable: 3.8 to 9.2 lines a minute, and no line more than twice in a run. (Simulation, 8 runs, 32 minutes.)

What does not:

- **The HUD covers them.** Lines are kept inside the screen but not clear of the HUD panels, which are drawn on top. In [this still](playtest/31-still-lines-under-the-hud.png) three hunters are speaking. Stroud's "Is that Rice?" is under Rice's message box. Stub's "Oi! You!" is half under it. Moose's line is wholly under the minimap and the "Spotted!" tag. On a phone it is worse: [here](playtest/33-still-phone-line-cut-by-message.png) the Head's "You there. Stand still." loses its first word, and [here](playtest/32-still-phone-lines-under-the-hud.png) a line is hidden behind the minimap. (Stills.)
- This is not a rare case. Rice's remark on first seeing a hunter opens the message box at the very moment that hunter is most likely to speak. The two additions collide by design. (Stills, and [browser on a phone-sized screen](playtest/25-phone-landscape-head-chase.jpg).)
- **A line can float with nobody under it.** A hunter who is ahead but behind a wall has his line drawn at his position. I saw "What was that?" hanging over a poster in an empty corridor. It was Stroud, inside the staff room. See [screenshot](playtest/14-line-with-no-speaker.jpg). Your notes list this as known. As a player it read as a bug. (Browser.)
- **Stacked lines do not say who is speaking.** In [this still](playtest/30-still-three-lines-stacked.png) three lines sit over three hunters standing close together. I could not match them. (Still.)
- **They grate when things go wrong.** Each hunter has two lines for each change of mind and strictly alternates them. My clumsy player, stuck in a retry loop, read 27 lines a minute. "Is somebody there?" came up 15 times in about three and a half minutes. (Simulation.)
- When the fire alarm brings all five to one spot, ten lines appear in eleven seconds, up to seven on screen at once. Funny once. Also, hunters who only heard the alarm then say "Where'd he go?" and "He was right here, I swear!" about a boy they never saw. (Simulation. The timeline below is from the first batch.)

```
  8.0  alarm sounded, Rice hides in the locker beside it
 13.8  Mr Stroud   Where's he gone?
 17.6  Dr Grimsby  Now where has he got to?
 17.8  Mr Stroud   I'll have him tomorrow.
 20.4  Stub        Where'd he go? Lads?
 20.8  Moose       Where'd he go?
 20.9  Slink       Clever. Where are you?
 21.6  Dr Grimsby  He will keep until morning.
 24.5  Stub        He's legged it.
 24.8  Moose       Forget it.
 24.9  Slink       Another time, Rice.
```

### Sound cues for noticed, chased and in the clear

I cannot say how they sound. What the numbers say:

- A careful run hears about 3 cues a minute. A run that is going badly asks for 18 a minute, and the two-second gap between repeats drops about a third of the "noticed" ones. (Simulation.)
- The "chased" cue never plays alone. A chase beginning also plays the shout, so the cue shared its moment with a shout 314 times out of 314 across all runs. With Stroud the whistle is often there too. (Simulation and the sound table in code.)
- "Chased" has the lowest average level of the three cue files: about 3 dB below "noticed" and "all clear". Its peak is 2 dB above theirs. It is the one that matters most and it has the most competition. (File measurement.)
- "All clear" only follows a chase. If you are merely noticed and they give up, there is a cue going in and none coming out. The alarm timeline above has a "noticed" at 8.0 and nothing at 24.9 when the last of them walks away. (Simulation.)

### Footsteps

Again by numbers only:

- Rice walking makes 4.2 footstep sounds a second. Running makes 7.3. A person walks at about 2. This follows from a 0.6-cell stride at 2.5 and 4.4 cells a second. The runner's log plays that one file 540 times a minute, for Rice and Stroud together. Please listen to that with ears. (Code and simulation.)
- Rice and Mr Stroud use the same file. Rice's own steps play at a fixed half volume. Stroud's steps reach half volume at six cells. So at six cells the only difference between your feet and his is left-right balance. (Code.)
- The three pitched files are 4 semitones down, 2 up and 4 up from the original, on clips 0.2 to 0.33 seconds long, each with up to 25% random volume change. Stub and Slink are 2 semitones apart. I doubt a player can name a hunter from that, but I cannot test it. (File measurement.)
- Up to 13 sounds overlapped at once in the busiest moments. (Simulation.)

### Fixed patrol rounds

This addition works. (Simulation, six minutes of watching each round.)

- The rounds can be learned. Laps are regular to within a second or two: Stroud 22 s (staff room round) or 33 s (corridor round), Grimsby 39 or 49 s, Slink about 21 s, Stub 31 or 46 s, Moose 28 or 49 s.
- None is unbeatable. The most watched spot I measured, the phone on Stroud's staff room round, is looked at 37% of the time, in spells of about 6 seconds with about 13 clear seconds between.
- Two are trivial. On Stroud's corridor round the phone is never looked at, and the corridor outside the staff room door is clear for 27 to 30 seconds of every 33. On Grimsby's longer round the corridor outside the hall door is looked at 4% of the time.
- Nobody ever enters the assembly hall. I stood in it for six minutes on 40 seeds and was never noticed. The start is safe for ever.
- The player cannot tell which of a hunter's two rounds is on today except by watching a full lap from hiding. The rota does not say.
- The hard part of the level for a careful player is not a round at all. It is the open playground under Slink, who sees 15 cells. 21 of my careful player's 36 chases began there, and Slink spoke 77 of the 184 lines that player read.

### Rice's remarks and the duty rota

- The remarks are well written and each gives one true, useful fact. "Slink. Keep a wall between us." is exactly right. (Browser and simulation.)
- A remark can name someone who is not on screen. Rice "sees" 57 degrees to either side; the camera shows 35. My first one was "The Head. Slow, but he hears a pin drop." with [no Head in the picture](playtest/12-rice-remark-noticed.jpg). Two seconds later he was [behind me](playtest/13-head-line-chase.jpg). (Browser and code.)
- **The DUTY board has no rota on it.** It is the ordinary noticeboard (a timetable, "LOST", "NO") under a blue heading. The heading reads clearly from two cells away and more. There is nothing else to read. See [the still from two cells](playtest/35-still-duty-board-two-cells.png) and [the real build, enlarged](playtest/27b-duty-board-enlarged.png). (Still and browser.)
- All the information is in one remark, shown once for five seconds when you face the board from close: "Duty rota. Stroud has the staff room or the corridor. Grimsby never goes far from his office." See [still](playtest/36-still-duty-board-remark.png). It says nothing about the three boys or about which round is on.
- The remark is easily wasted. It fires if you merely pass that wall, from either side. My runner triggered it from inside the staff room 0.2 seconds before a detention message replaced it. It never shows again. My clumsy player spent it the same way in 6 of 8 runs. (Simulation.)
- The board is beside the spot where Stroud starts. You learn where he walks by standing where he stands. In the browser I got there and was in detention before I could turn to face it. (Browser, [screenshot](playtest/27-duty-board-and-stroud-line.jpg).)
- The poster next to it, "CONFISCATED ITEMS KEPT STAFF ROOM, MR STROUD", is readable and tells you where the phone is. That is the kind of thing the rota should be.

### The report card

- It reads well on a desktop and on an upright phone. The teacher's comments have the right dry tone. See [desktop](playtest/37-still-report-card-desktop.png) and [upright phone](playtest/39-still-report-card-phone-portrait.png). (Stills.)
- On a phone held sideways the marks are [cut off at the bottom edge](playtest/38-still-report-card-phone-landscape.png). The comment and the buttons are below that. It scrolls, but nothing says so.
- The overall grade is the fourth item in a run of five, in the same size and colour as the rest. It should be the first thing I see.
- The card gives marks but no reasons. "Conduct C" does not say that it was one detention and one blow.
- What the marks reward is the real problem. See the next section.

### 23 audio players

In the browser pane (Chromium) the game made 23 audio contexts, all 23 running. In twelve seconds of play it started 42 sounds and none was refused. All 21 files loaded. The console had no errors at any point. Note that the game's audio code swallows every failure, so a quiet console alone would prove little; that is why I counted directly. I could not test Safari, an iPhone or Firefox, and those are where the risk is.

## The game as a whole

### What works

- **The school.** Lockers with numbers, a wet floor sign, a vending machine, a portrait of Grimsby with his name under it, a rules poster that bans running, phones and balls. It looks like a place. See [the corridor](playtest/11-corridor-east.jpg). (Browser.)
- **Hiding in a locker.** The view through the slats, the "Hidden" tag and the "Come out" prompt are clear at a glance. See [screenshot](playtest/07-hidden-in-locker.jpg).
- **The awareness tag.** "Noticed?" with filling pips, then "Spotted!", then "Run!" under the minimap. I always knew which of the three I was in. See [screenshot](playtest/17-noticed-meter.jpg).
- **The Expelled card.** "Dr Grimsby does not raise his voice. He holds his office door open, and your parents are already on their way." Then three plain tips. Good writing, useful advice. See [screenshot](playtest/20-expelled.jpg).
- **Door and locker prompts.** "E Open door" and "E Hide" appear where I look. No hunting for the hotspot.

### What does not

**1. Running and getting caught beats sneaking.** (Simulation.)

- My runner finished all eight seeds. Median 50 seconds of play. In three seeds, 27 seconds.
- A detention is a lift. In five of eight runs the runner grabbed the phone, grabbed the key, was caught by Stroud in the shed, and was set down in Room 1 with both items. Room 1 is eight seconds from the gate. The cost is 30 seconds on the clock.
- The result: 0:56 on the card, Punctuality A+, grade B.

```
  0.0  start in the hall
  6.9  Mr Stroud   Come here, lad!            (chase begins)
  9.2  phone taken
 18.6  gate key taken, in the shed
 19.1  Detention. Carried to Room 1. Clock jumps 30 s.
 24.6  Moose       Rice!
 27    out of the gate. Card: 0:56, grade B.
```

- My careful player finished all eight too. Median 4 minutes 24. Grades: five C, one B, one A, one D. Seven of eight were told "Rice was seen by everybody, repeatedly. He is not cut out for hide and seek."
- Even a flawless slow run cannot beat a dirty fast one by much. No chases and no catches in 4:24 is an A. The three subjects count equally, and Punctuality starts falling after 1:48.

**2. Conduct does not measure conduct.** (Simulation and code.)

- One run, in a single attempt, sounded the fire alarm, hit both teachers with a football, and got Conduct A+ and A+ overall in 1:24. (First batch.) Conduct counts only catches and blows taken. The alarm and the teachers change the comment and nothing else.
- Being caught before you have the phone wipes the card. The clock goes back to 0:00 and the counts to nothing. I saw this in the browser. In the simulation, a player sent back to the start 14 times before reaching the phone was carrying a card that read 0:45, grade A.

**3. The first mistake comes fast and nothing prepares you.** (Browser and simulation.)

- My four attempts in the browser, playing as a newcomer would: detention at 0:39, expelled at 1:27, expelled at 0:20 while standing still outside the hall door, detention at 0:17.
- My clumsy script, which walks the shortest way in the open and runs when chased, never finished. Zero of eight, with 15 attempts each. Its first detention or expulsion came 10 to 14 seconds in.
- Once it had the phone it fell into a loop. The checkpoint puts you back in the staff room, a dead end whose only door opens on the spot where Stroud starts. Detention puts you in Room 1, whose doors open onto Grimsby's rounds. Each attempt lasted about 14 seconds: detention, detention, expelled. A person would try something else. But the first thing a person tries will fail the same way.

**4. The level is over before it starts.** The phone is 9 seconds' run or 13 seconds' walk from the start. The whole route is about 110 cells: 25 seconds at a run. Par is three minutes. (Simulation.)

**5. The three boys barely matter.** The briefing is about Moose, Slink and Stub. Across every attempt in every run, the two teachers ended 135 and gave 242 detentions. The three boys ended 8. Blows on the final card were 0 to 3. (Simulation. Scripts spend most of their time failing indoors, so this overstates it, but the gap is large.)

**6. The ball is very strong.** Aim is assisted, a hit stuns for four seconds, the ball can be picked up again, and nothing is charged for it. My tool-using script threw 3 to 19 times a run and hit about seven in ten. (Simulation. A person will hit less often.)

### What is confusing

- **The camera near walls.** When Rice stops by a wall he turns his back to it, and the camera is squeezed in. His face then fills the bottom of the screen. See [at the library door](playtest/28-rice-blocks-view-at-wall.jpg) and [in the south corridor](playtest/16-rice-fills-the-view.jpg). Facing a wall closely gives [a screen of wall](playtest/09-camera-against-wall.jpg). This happens exactly when you try to read a noticeboard. (Browser.)
- **The start faces a blank wall.** The door is behind and to the right. See [first view](playtest/05-first-view.jpg). (Browser.)
- **The controls screen leaves things out.** It lists move, look, creep, run, doors and hiding, throw, map, pause. It does not mention crouching behind things, pressing to walls, the fire alarm, the extinguisher or the drinking fountain. See [screenshot](playtest/02-controls.jpg). The Expelled card says "stay behind things" but not how.
- **The HUD icons are unlabelled.** Five boxes at the bottom left. I worked out phone, key, ball and health. The fifth turned out to be detentions.
- **The Head two cells away with an empty meter.** In [this screenshot](playtest/19-head-close-meter-empty.jpg) he seems to look at me, the tag says "Noticed?" and the pips are empty. Under a second later I was expelled. He may have been looking round after the ball. I could not tell, and a player could not either.
- **On a phone the creep button looks like a mute button.** A speaker with a line through it. See [screenshot](playtest/23-phone-portrait-play.jpg).

## The first five minutes, as a newcomer meets them

All from the browser.

1. The site's pages do not link to the game. I found no tile, menu item or project card for it. I typed `/work/neon-protocol`.
2. [Menu](playtest/01-menu.jpg). Clean. "Get out of school before any of them sees you." I press Play.
3. [Briefing](playtest/04-briefing.jpg). Five names in one paragraph. I remember "phone, staff room, key, shed".
4. [I am in a hall](playtest/05-first-view.jpg) facing a wooden wall. Top left says "Get your phone". Nothing else. I walk forward into the wall.
5. I turn. There is a football. I walk over it and a box at the bottom lights up. Nothing says what the ball is for.
6. [Lockers with "E Hide"](playtest/06-locker-prompt.jpg). I press E. [I am inside, looking out](playtest/07-hidden-in-locker.jpg). Nice. I press E and come out facing the other way.
7. [A door with "E Open door"](playtest/08-open-door-prompt.jpg). Twenty seconds have passed and nothing has moved. I do not know that this room is safe, or that the next one is not.
8. [The corridor](playtest/10-corridor-south-wall.jpg). The best-looking moment so far. I turn left and walk.
9. At 0:35 a box says ["The Head. Slow, but he hears a pin drop."](playtest/12-rice-remark-noticed.jpg) I cannot see any Head. A tag says "Noticed?".
10. At 0:37 [he is behind me](playtest/13-head-line-chase.jpg). "Rice. My office." The tag says "Run!". I keep going.
11. At 0:39 [I am in a classroom](playtest/15-detention-room1.jpg) and the clock says 1:11. "Detention, Rice." I had not seen Mr Stroud at all.
12. I leave by the nearest door, find the corridor again, see the Head by the vending machine, and throw the ball. He says ["I heard that."](playtest/18-ball-thrown-i-heard-that.jpg) I walk closer to see what he does. [Expelled](playtest/20-expelled.jpg) at 1:27.
13. Try again. The clock is back at 0:00. I walk to the hall door, step out and stop to look. At 0:17 the Head comes round the corner already chasing. At 0:20 I am expelled.
14. Try again. This time I hurry along the north wall to the staff room. At 0:17 "Who's out of lessons?" appears at the left edge of the screen and a hand with a clipboard beside it. Detention.

Four failures in under three minutes of play. I learned the map. I did not yet know I could crouch.

## The four ways of playing

Simulation, eight seeds each. "Play time" is time at the controls, across retries. "Card" is what the report card would show.

| Style | Finished | Play time, median (range) | Card time, median | Catches incl. detentions | Chases | Grades | Usual comment | How it would have felt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Careful creeper | 8 of 8 | 4:24 (2:31 to 5:32) | 4:24 | 0 to 2 | 2 to 7 | C ×5, B, A, D | "Seen by everybody, repeatedly" (7 of 8) | Tense and fair indoors. Then a long, exposed crawl across the playground, and a card that says you were bad at it. |
| Runner | 8 of 8 | 0:50 (0:26 to 2:23) | 1:35 | 1 to 6 | 2 to 6 | B ×4, C ×4 | "Settle his differences" or "Two detentions" | Like finding the trick. Over before the game has shown you anything. |
| Ball, lockers, alarm, extinguisher | 8 of 8 | 2:28 (1:43 to 4:57) | 2:13 | 0 to 6 | 0 to 8 | A+, A ×2, B ×2, C ×2, D | "Strong throwing arm" (7 of 8) | The most fun. Busy, loud, and the alarm trick is a good joke. Very uneven. |
| Clumsy first-timer | 0 of 8 | 3:27 for 15 attempts | none | 41 to 44 in six runs | 27 to 30 | none | none | Fourteen seconds, caught, again. He would have closed the tab. |

## Bugs and rough edges

1. **HUD hides hunters' lines.** Stand in the main corridor near the vending machine. Have one hunter just behind your left shoulder, one close on the left and one close on the right, all noticing you, while Rice's remark box is open. Their lines land under the message box and under the minimap. Stills [31](playtest/31-still-lines-under-the-hud.png), [32](playtest/32-still-phone-lines-under-the-hud.png), [33](playtest/33-still-phone-line-cut-by-message.png).
2. **Line drawn through a wall.** Run east along the main corridor while Stroud is in the staff room. His "What was that?" appears in the corridor at his position behind the wall. [Screenshot](playtest/14-line-with-no-speaker.jpg).
3. **Rota remark spent in passing.** Walk past wall cell (22, 12) on either side, facing it for one step. The remark shows and never returns. If another message arrives it is replaced at once.
4. **Remark about someone off screen.** Stand so a hunter you have not met is 40 to 57 degrees to one side of where you look, within ten cells. Rice remarks on him. He is not in the picture.
5. **Wrong place name in a locker.** In the assembly hall, hide in a locker on the south wall. The HUD says "Main corridor". [Screenshot](playtest/07-hidden-in-locker.jpg).
6. **Arrow-key turning spins after a stall.** Hold an arrow key and stall the page for a second or two (a debugger pause will do). The view turns by the whole stalled time at 2.4 radians a second, while the world moves only 0.05 seconds. I met this because my stop-motion harness stalls frames on purpose. Real players will meet it rarely.
7. **Cards need scrolling on a sideways phone, with no hint.** At 812 by 375 the Expelled card ends mid-sentence and "Try again" is below the edge. The report card's marks are cut. [Expelled](playtest/26-phone-landscape-expelled-cut-off.jpg), [report card](playtest/38-still-report-card-phone-landscape.png).
8. **Phone HUD covers Rice.** At 812 by 375, when a message box is open the item row is pushed down over Rice's head. [Still](playtest/33-still-phone-line-cut-by-message.png).
9. **Card wiped by an early catch.** Get a detention, then get expelled before taking the phone, then press "Try again". The clock reads 0:00 and the detention is gone.
10. **A rival within arm's reach keeps the gate shut.** Reach the gate tile holding the key while one of the three boys is within 0.6 of a cell. The level does not end while he is touching you. In one runner run Rice stood on the gate tile with the key, took a blow from Moose, and 0.2 seconds later Stroud arrived and gave him a detention. The code checks "is anybody holding him" before "is he on the gate", and a rival's hold does nothing but still counts. (Simulation and code.)
11. **One shout for all five.** A chase beginning plays the same shout file for every hunter, including the Head, of whom the Expelled card says he does not raise his voice. (Code. I cannot hear it.)
12. **"Where'd he go?" from hunters who never saw him.** Sound the alarm and hide. See the timeline above.
13. **The game is not linked from the site.** Only the route exists.
14. **Corner button over the objective when paused.** Press Esc in play. The full-screen button sits on top of "Get your phone". [Screenshot](playtest/21-paused.jpg). Minor.

## What I could not judge

- **Sound.** Everything about how it sounds: whether the cues read, whether footsteps place a hunter, whether pitches tell hunters apart, whether anything is unpleasant. The files do not clip. Peaks are between -4 and -12 dB. "Caught" is about 20 dB louder on average than a footstep.
- **Audio on Safari, iPhone and Firefox.** Only Chromium was to hand.
- **Frame rate and smoothness.** The pane was hidden and throttled.
- **How it feels to steer.** Mouse look, the touch stick, creeping with a held key. I pressed keys by script and saw stills.
- **Whether a 2.5-second line can be read while moving.** I read them in frozen frames.
- **The playground, the yard, bushes, the alarm and the extinguisher in the real build.** I saw them only through the simulation.
- **The end card in the real build.** I never finished the level in the browser. The cards shown are the real widget drawn by a test.
- **How a patient human does.** My careful script was chased two to seven times a run. A good player would do better, and might find the playground fair.

## Five recommendations, in order

1. **Make being caught cost more than it saves.** Do not let a detention carry the player and his items closer to the gate. Then re-weigh the card so a clean slow run beats a dirty fast one: count the alarm and hitting a teacher against Conduct, stop an early catch from wiping the card, and print the counts beside the marks.
2. **Keep the lines out from under the HUD.** Place them clear of the message box, the minimap and its tag, and the item row on phones. Do not open Rice's remark at the same instant the hunter he remarks on speaks. Give a line behind a wall no position, or do not show it. Tint or name the speaker when lines stack.
3. **Use the safe hall to teach, and soften the first step out.** Three or four prompts there: creep, crouch behind the plant, throw the ball at the far wall. Start Rice facing the door. Keep Grimsby's stop away from the hall door for the first half minute. After a checkpoint or a detention, do not restart the player next to a teacher.
4. **Put a rota on the rota, and give the hunters more to say.** Paint names on the board. Let the player read it again. Have it say which round each teacher is on today, and something about the three boys. Give each change of mind four or five lines and a rest between repeats.
5. **Do a sound pass with ears and on an iPhone.** Start with footstep rate (4 a second walking, 7 running), Rice and Stroud sharing a file, the "chased" cue arriving under a shout and a whistle, and the Head shouting. Then try 23 audio contexts on Safari.

## Other screenshots

[Settings](playtest/03-settings.jpg). [Menu on an upright phone](playtest/22-phone-portrait-menu.jpg). [Corridor on a sideways phone](playtest/24-phone-landscape-corridor.jpg). [Detention with the touch layout](playtest/29-detention-touch-layout.jpg). [Three lines on an upright phone, clear of the HUD](playtest/34-still-phone-portrait-lines.png).

## Housekeeping

My throwaway tests are deleted. My server is stopped. I added only this file and `reports/playtest/`. I committed nothing and changed no existing file.
