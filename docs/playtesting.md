# Playtests and regression checks

## Mayor’s house

The house test steers a server traveller through the back of the ground floor and to the centre of both other floors. It reverses on each stair, rejoins mid-flight and in each room, checks barriers, and uses two independent viewers. With a second traveller at the same coordinates it checks collision, healing, pulling, packed snapshots and prediction. A separate five-floor fixture checks additional flights above and below ground.

From `game/`, run `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/mayors_house.gd`. Render with `godot --resolution 1280x720 -s tests/penobay_views.gd -- mayor_lane mayor_hall mayor_stairs mayor_study mayor_cellar mayor_well` on a graphical display.

**Linux results.** Godot 4.7.2 passed the seven core suites and `sh tools/life.sh` before and after the change. The 236-tile bake, workshop, chunking, tavern, mayor’s house, respawn, departure, raising, group, accounts, sharing, wire, select, shared and online checks passed. One workshop run reported a headless renderer error. The isolated rerun was clean. The online test client still reports the known shutdown warnings. Software captures show the cutaway at play zoom.

**Mac check.** Enter through the teal doors northwest of the Font. Cross the hall behind the benches. From the entrance climb the left staircase, walk across the study, then come down the same way. Descend the right staircase into the cellar. Try reversing, saving halfway and using **V** at both landings. With a friend, stand directly above each other, then meet on the stairs. Watch for foot sliding, a distracting view change at the midpoint and stalls on first entry. Check frame pacing on the M1 Air.

## Creator feedback

| Revision | Observation and response |
| --- | --- |
| 8658549 | A broad, flat strip crossed the beach below the western hill at East 1039.5, North 4213.4. |
| c238d9c | The first screenshot felt too overhead. Lowered the camera and recalibrated steering. Movement felt good in play. |
| 643bd2e | Disappearing scenery was distracting. Keep the scene intact even when the traveler is hidden. |
| 3982c10 | Balance felt good. The player wanted a little more contact persistence and clearer swing feedback. |
| 1ee22f3 | Added light grip, target preference and a visible swing arc. Creator liked the result as a starting point. Preserve it through 0.25. |
| 8e038a6 | Mac playtest accepted POC 0.25. Movement and combat felt unchanged. Visual glitches appeared behind the arch. Combat might benefit from slightly more grip. Investigate the arch in 0.26 and defer grip tuning. |
| 8e038a6 · performance | Creator reported consistent 60 FPS on the M1 Air. Resolution and duration unspecified. Use as the pre-art comparison. |
| b271be7 · art | “Better, closer, warmer.” The creator still sees a considerable gap from the concept artwork. M1 performance and arch glitch verification remain open. |
| 351b606 · art | “Love it, much much closer!!” Creator approved the environmental direction and authorized character production. No B.2 M1 results or confirmation of the arch fix. |
| d559b49 · character | “I wish his face and hair looked a little more refined and better.  Looks a little goofy.” Review the new portrait before a garment trial. |
| d559b49 · arch | Creator reports no further flicker or visibility problems since the earliest builds. Keep solid occlusion. |
| d559b49 · M1 Air | “stable 60fps always.” Resolution, zoom, run length and separate minute 1 and 30 readings unspecified. |
| 6409ade · character | “Still a great improvement and definitely moving in the right direction!” |
| 6409ade · cloak | The creator saw the arms clip through the cloak from behind as they swung back. |
| 0.54 · hive | Going from the entrance into the hive, and between its floors, the whole screen went black with a torch lit: "disorienting and confusing. I thought it was a bug." The next floor is now drawn through every doorway. |
| 0.58 · first ship | "It feels like a lot is cramped together in the current build." The ship was enlarged and the stores moved to an open hold below. Not yet seen by the creator. |
| 0.58 · combat | "Currently every swing sounds like it wiffs and misses." Asked for a sound of the weapon connecting and a blood splatter. A hit has its own sound, blood and a flinch now. Not yet heard or seen by the creator. |
| 0.58 · forest edges | "The dead-straight forest edges. Blend those and make it more natural. There's a similar horizontal line south of South Farms where the South Forest begins." The woods cross both lines raggedly since 0.58.1. Not yet seen by the creator. |
| 0.58.1 · movement | "Pressing a button, such as accessing your inventory, or E to pick something up, or to talk to someone, shouldn't cancel mouse tracking movement. That's annoying." No key stops a runner since 0.59.1, and P changes places at a run. Not yet tried by the creator. |
| 0.59 · weather | On the M1 Air: "The performance is still great." "Rain, wind, and snow all sound great!" "Early spring trees should just have buds." Asked what becomes of somebody on a wide lake, or on an island in it, when the ice melts. Both are answered in the same version. Not yet seen by the creator. |
| 0.60 · looks, first drafts | Reshaped faces were "definitely the most disappointing". "Male thoom heads should be a bit smaller, and both male and female Fen heads should be larger." "The slightly tilted halfling faces bother me a bit." New faces are being tried on their own. The heads and the Halflings are changed in 0.60. Not yet confirmed on the Mac. |
| 0.60.2 · running arms | "When running, with almost all races - they have a bug where their forearm and wrist point down." Of the ways to treat the sword hand: "same fix as the empty hand looks better". [Corrected for every body](#running-arms). Chosen from renders, not yet seen on the Mac. |
| 0.59.2 · puddles | "Everythings looks and sounds amazing except for walking through puddles. Those should sound more splashy." Then: "Almost musical. It should just be a splash, 'psh' sound. No 'ker plunk ker plunk' with it." Then, of plain noise: "more like running through crunchy snow. Need to sound a bit more wet." It did measure almost the same as the step in snow. The steps are now cut from recorded splashes, in three versions. The creator chose the light one from clips. Not yet reported on in the game. |
| 0.63 · smoother roads | On the M1 Air: "performance is overall a lot better. still an occassional loading hiccup, but overall much better." "First time loading takes a long time also." "still definitely a 2 second hiccup when loading into the hive the first time, however loading in from the crack in south farms was pretty quick". The crack was used after the mouth, so the hive was ready by then. The start and the hive are answered in [0.66](#066--gawky-and-the-bar). Not yet seen by the creator. |
| 0.92 · canoe | On the Mac: "it's amazinnnggg", and then "the canoe glide was perfect. You hit that out of the park." The numbers of the glide stay. Resting the cursor on the sword in the satchel stopped the game, which was older than the canoe and is mended in 0.93. Godot also closed once at launch, before the game had loaded. The cause isn't known. |

## Tests that run by themselves

Since 28 December GitHub runs the tests for every change pushed to `main` or to a `claude/` branch. Nobody has to start them. The repository is public, so its machines cost nothing.

**Where to look.** On the [Actions page](https://github.com/jssblngr/mmoconcept/actions/workflows/tests.yml), or at the small mark beside a commit on GitHub: green is good, red is not, amber is still running. Open a red one and its first page says which test failed and what it said. What each test printed can be downloaded there for a week.

**What is run,** in twelve groups side by side: every suite in `game/tests` that passes or fails, the scripts in `tools` that play the real thing through, most with a server and two players, and the [native part](technical-architecture.md) against the scripts. It takes about ten minutes. When pictures, models or sounds have changed Godot has to import them first, which takes up to seven more.

**What it can't say:** how anything looks, sounds or feels, whether it runs well, and anything about a Mac or Windows. Those still need eyes.

- **A new `game/tests/*.gd` is picked up by itself.** [checks.txt](../tools/checks.txt) says which take long, which need words after `--`, and which are left out and why. A line there for something that is gone is a mistake, and is reported.
- **On Linux by hand:** `python3 tools/check.py`, or with names, `python3 tools/check.py combat blows`. `--together` for those with two players, `--list` for what there is.
- **A test with two players that fails is run once more,** because it plays in real time and a slow moment can spoil it. If it passes then, the run is green with a warning that names it. A suite gets one try.
- **Don't push over a red mark** without knowing why it is red, and don't take a test out to be rid of it.

**What the first run found.** 119 of 124 suites passed and 17 of the 18 scripts. With `character_studio`, found on the way, seven failed. Five of them had been noted here as "fails on `main` too", some of them many times, and left:

| Test | What was wrong | Now |
| --- | --- | --- |
| `walls` | It had tested nothing since 0.42: the map loads piece by piece, and its list of walls was empty | Tests the shores, walls and railings about Pebblewick, and today's movement passes. With the runs taken out it fails 74 times |
| `crossings` | Judged the North wood by three newcomers, of whom one fell. Of twelve, ten fall | Twelve there |
| `rocks.sh` | Looked for Thorn on the server at the moment Thorn's own game arrived, some six steps early. The gap is the same as in 0.87 | Waits for the last steps |
| `character_studio` | Knew nothing of hands that hang at ease, or of a tabard and a coat without a hood, all made on 25 December | Allows an empty hand 16 degrees at a run, where the most is 15.4. Before the arms were put right it was 40 |
| `expedition`, `relief`, `west` | They walked the land as it was before the map was redrawn | [Moved to today's land](#the-land-can-be-walked) the same day |
| `hands`, later that day | Red on two branches by luck. It allowed a busy scene of works 0.3 ms a step by the stopwatch, and GitHub's machines aren't equally fast: 0.314 and 0.317 ms on two slow ones, where the step without works was slower as well (0.29 and 0.33 ms, against 0.22 on the test computer). On every machine looked at, the works cost about as much as the rest of the step | A slower machine is allowed as much more as it is slower, up to twice. With the works slowed on purpose it still fails, on a quiet computer and on a busy one |
| `scribe`, later that day | Red on `main` by luck, on a commit that had just been green on its branch. A save that fails is tried again on the world's next step. The test tried that with the disk still refusing, let the disk write again, and looked one step too early if the writing thread was a hair slow. The save was there a step later | Waits until the second try has failed as well. With a slower thread the old test failed 7 times in 12 and this one never. If the game doesn't try again, it still fails |
| `folk`, 2 January | Red by luck on a branch that had changed nothing it loads: the guard was inside a corner. He really was, about one day in 400, and no run was like another, so nobody could look again | [The walking is put right](#after-0115--nobody-cuts-a-corner), the test is stricter, and a day has a number |
| `tibb`, 2 January | Red by luck on a branch: too far from home for a tenth of his nights. One set of three days in fifty is like that | [His days have a number](#after-0117--what-stands-across-an-edge) |
| `creatures`, 2 January | Red by luck on `main`. It looked at the world twice and expected the same creatures. The first look gives a deer at rest its exact place, and then it may be near enough for the second: 3 of 146 tries | Compares what is sent with the look it was made from |

**Does it notice?** Tried with two mistakes made on purpose. A healing reach of twice the length failed `care`. A script with a typing mistake failed everything that needs it within a quarter of a minute, and by name.

### The land can be walked

Three tests walked the map from before it was redrawn. Since 28 December they walk today's, and run by themselves with the rest. No new version: the game is as it was.

| Test | What it says | Time |
| --- | --- | --- |
| `reach` (it was `west`) | Every den, creature, resident, font and gate can be reached on foot | 24 s |
| `relief` | How high the land lies, that water lies lowest, how slopes slow a traveller and a creature, what the camera shows from a height | 12 s |
| `expedition` | A Fighter and a Healer cross the country together and come home with what they wore, carried and learned | 16 s |

**Nobody and nothing is out of reach.** `reach` lays out all 951 tiles in half-metre squares, which it compares with a traveller's own feet at 24,000 places, and walks outward from where a newcomer arrives. On the first day that is 25.35 km². It holds all 3,648 dens, 53 residents and 9,840 creatures but these, which are meant to be hidden: 3 dens and the unweaver on Ebbrock (low tide), 5 dens, the tidekeeper and the moonwright on the islet (the causeway), and 2 dens in the hive (its crack). With those ways open there is nothing left over. (Birds and seals out in the shallows are left out of it: only the eye follows them there.) So a den walled in by a tile edit, or a newcomer's shortcut to a hidden place, fails by name.

It also holds that whoever wakes at a font is left alone (the nearest thing that bites is at least 40 m short of noticing them), that danger grows with every ring round Pebblewick, that a road goes on where the next tile begins, that the outer edge is closed, that the four long bridges bear a traveller and a creature both ways, that the green the other tests borrow is open and level, and that a save from the old map wakes at the font with everything in it.

**Slopes, on a hillside of 28 in 100 south-west of Pebblewick:** 6.5 m a second on the level and straight across, 3.5 up, 7.3 down. 30 m up takes 8.4 seconds and down 4.2. Of 179,506 places looked at, 315 climb more than 40 in 100.

**The journey is the same every time.** Every die is loaded and the clock stands still, and three runs in a row printed the same to the last figure. Nine more with other dice passed as well: `tests/expedition.gd -- 8` is another journey. More than 400 m from the font nothing in it bites, because it is about the country and not about a fight. With the wild as it is, that pair, steered straight at whatever came, fell on the way from the Wend to Iri or on the way home in most tries, even with 12 to 16 ranks in what they used. A person plays better than that, so it says little about the balance. It may be worth a look by somebody who has walked there.

**Do they notice?** Seven mistakes were made on purpose, one at a time: cliff all round the den at the farm's edge, the East Road's paint taken out beside a tile edge, no slowing uphill, a camera that asks for nothing further off, a wall across the East Road, a Healer who mends nothing, and a bag that is lost with the save. Each failed the test it should, in words that say what is wrong.

**One oddity in the land, left as it is.** Off the cliffs at 788, 5234 the height picture laps some metres out to sea, so the ground there stands up to 2 m too high under the water. Nobody can stand there, and in pictures from the beach and the clifftop nothing shows.

## Automated baseline

From the repository root with Godot 4.7.2 on PATH, run these commands.

```sh
cd game
godot --headless --import # on a fresh checkout
godot --headless -s tests/route.gd
godot --headless -s tests/combat.gd
godot --headless -s tests/traveler.gd
godot --headless -s tests/hunt.gd
# Linux x86_64 reference build only
godot --headless -s tests/replay.gd
```

Route and combat passed on Linux at gameplay revision 1ee22f3. Require successful exit, the corresponding zero-failure summary and no script errors. Route checks include camera alignment, scenery, controls, traversal and reset. Combat checks include contact, cadence, exhaustion, grip, misses, release, retreat, falling and the safe road. Tests do not measure subjective feel or display performance.

### POC 0.25 Linux results

Route and combat passed at 1440734 and after refactoring. Added checks cover competing targets, independent actors and RNG streams, and R restoring the HUD binding, pose and spider models. The seeded replay matched the original SHA-256 over 617 ticks at 60 Hz. It walks north on the populated map, places the traveler at contact, then presses, drifts, coasts, brakes and retreats. Each tick records motion, selected target, Health, Balance, swing timing and direction, exhaustion, RNG state and both spiders’ movement and combat state.

The digest uses Godot binary serialization and exact floating-point values. Compare on the same Linux build. A different CPU or engine may give a different digest. Investigate a mismatch against the original trace before updating the reference.

## Short Mac regression pass

1. Pull main and run with F5. Walk north at different cursor distances using mouse and trackpad. Coast, then compare with centering. Walk behind the arch.
2. Approach the first spider to the right. Hold contact with small cursor deviations. Watch for one arc per swing. Look for the pause after four uninterrupted swings. Misses still spend Balance.
3. Steer sideways, then retreat. Stand still and confirm no automatic response. Compare recovering Balance with persistent Health loss.
4. Let the traveler fall, press R, check the standing pose, full gauges, cleared messages and both spiders back at home, then follow the road center across the bridge. Check both zoom limits. Confirm the second spider on the left is optional.

For longer tests record commit, device, resolution, zoom, F3 frame rate after 30 minutes and steps to reproduce issues. Target 30 FPS sustained, 60 preferred. See [coast checklist](coast.md) for remaining manual checks.

## POC 0.26 starting measurements · 8e038a6

Godot 4.7.2 official Linux x86_64. Route and combat each exited 0 with zero failures. The 617-tick seeded replay exited 0 and matched 1440734.

A separate Compatibility render under Xvfb with Mesa llvmpipe at 1280 × 720 showed the expected spawn view. With coast.tscn instantiated at default zoom, idle and F3 off, after 12 frame_post_draw signals Godot's Performance monitors reported 323 draw calls, 3,458,535 primitives and 461 objects in frame. Repeat under the same conditions after integration. These are rendering counts from a single frame. Audio fell back to dummy and VSync was unavailable. M1 timing is still open.

For paired Mac runs use F5 at the same recorded window pixel size, power mode and default zoom. Start fresh, turn on F3 and record spawn, north through arch and first right-hand fight. Reset and repeat over 30 minutes. Compare the same views at start and end, recording FPS ranges, visible stalls and profiler frame times where available. Separately test the arch from both directions and off center at both zoom limits. Capture a short clip with F3 if it glitches, noting whether stone, shadow or traveler pixels change.

## POC 0.26 environment checkpoint

On Godot 4.7.2 Linux, a clean import and all three suites passed. The populated obstacle list contained the same 663 entries in the same order as 8e038a6, compared by hash of the printed arrays. Render counts under the starting conditions fell to 302 draw calls, 1,647,896 primitives and 440 objects. These measurements include the simplified grass geometry and shadow change. They do not predict M1 FPS.

After import, with a graphical display, run `godot --resolution 1280x720 -s tests/views.gd` from game/. It prints the spawn counts and writes approach, arch and contact captures in the displayed user data directory, replacing previous captures. Reviewed four positions from north 31.5 to 34 at default zoom. The crown remains solid and hides the traveler as expected. Still images cannot rule out transient flicker. Repeat the paired Mac run and report any remaining artifacts, stutter or distracting surface noise.

## POC 0.26B.2 · visual trial

Both b271be7 and B.2 passed route and combat with zero failures on Linux Godot 4.7.2. Both matched the 617-tick replay. A separate clean import from regenerated assets passed all three. The printed obstacle array had 663 entries with SHA-256 `0ee50ab0807e5437f3cbf2a18e0888c62ea4debfd589f1afeb95e42e2f16af01` on both. Fresh b271be7 approach and contact renders matched the earlier PNGs pixel for pixel.

| Xvfb, Compatibility, Mesa llvmpipe | b271be7 | B.2 |
| --- | ---: | ---: |
| Spawn draws | 302 | 279 |
| Spawn primitives | 1,647,896 | 625,100 |
| Spawn objects | 440 | 417 |
| Mean ms per sampled traversal frame | 556.5 | 571.6 |

Use `tests/views.gd` as above for 1280 × 720 spawn counts and paired views. Run `godot --audio-driver Dummy --resolution 960x540 -s tests/traverse.gd` separately. After six warm-up frames this times nine fixed simulation and presentation steps through frame_post_draw per sample, excluding explicit readback and PNG saves. It collects 12 northbound samples apiece at zoom 11, 18 and 22 and writes walk00–35 to user://. The final script also writes 16 untimed fight samples at default zoom. Both sequences overwrite previous captures. Compare on the same Linux build and host. These are single runs in software. Final time was about 3% higher. Do not infer a reliable difference or Apple GPU FPS from this sample.

The same B.2 route took 873.7 ms with four directional shadow splits and 647.0 ms with two. A single orthogonal sun shadow map retained the dappled silhouette at both zoom limits, so we kept it. The viewing camera remains perspective. Check moving shadow edges on Mac.

The sampled sequence shows solid crown occlusion and a visible swing in the clearing. The ring briefly overlaps the traveler. These spaced frames cannot resolve rapid flicker or confirm real-time smoothness.

**M1 decision.** Use the paired 30-minute run above at a fixed resolution. Note FPS at spawn, on both sides of the arch and in the first fight at minute 1 and 30. Watch the fine edges of leaves, joints, ring and traveler while crossing slowly in both directions and offset from center. Check minimum and maximum zoom. Record whether the orange mantle, spider legs and swing arc separate clearly. Report the frame range and recurring stalls even if the visuals feel good. Below 30 sustained, resolve performance before further production. At 30–59 measure headroom before committing to this foliage density. Prefer steady 60.

## POC 0.26C · rigged traveler

Before changes on 351b606 and after a fresh import of the new game directory, Linux Godot 4.7.2 passed route, combat and the exact 617-tick replay. The new route test checks the actual head bone after falling and after R. Add `godot --headless -s tests/traveler.gd` after the three baseline commands. It passed with zero failures, including planting, sweep direction, reaction, fall and restoration. All 663 obstacles matched the B.2 hash above.

| Same host, Xvfb and llvmpipe | Fresh 351b606 | 0.26C |
| --- | ---: | ---: |
| Spawn draws | 279 | 251 |
| Spawn primitives | 625,100 | 591,376 |
| Spawn objects | 417 | 389 |
| Mean sampled traversal frame ms | 1084.3 | 724.0 |

Used the B.2 views and traverse commands. These single software runs vary substantially from the historical timings. The counts show a decrease. Timing alone cannot establish a speedup. None of the results establish M1 frame rate or flicker behavior.

In the new test, a left boot point 10 cm below the ankle ranged from −0.7 to 118 mm at 1.4 m/s and −14 to 314 mm at 6.5 m/s. Lateral error near the floor stayed below 7 mm in both. A separate straight-line probe found residual fore-aft drift. Over 209 post-warmup ticks, mean absolute longitudinal speed of that point when within 29 mm of the floor with heel and toe within 40 mm vertically was 0.19 m/s walking, 0.46 at 2.8 m/s and 0.44 at top speed. This proxy includes touchdown and release. It excludes terrain, pivots and combat. Review short steps and transitions in motion.

Run `godot --audio-driver Dummy --resolution 640x560 -s tests/turntable.gd` and `godot --audio-driver Dummy --resolution 768x432 -s tests/journey.gd` for the [character review](traveler.md). These overwrite numbered turn, clip and journey PNGs under user://. The first uses a separate studio camera. The second uses the game camera and simulation. Traversal samples at 11, 18 and 22 show a solid crown, distinct orange mantle and visible attack at contact. The foreground blocks much of a tight turn under the crown as intended.

**Mac review.** Pull main in GitHub Desktop and open the same game/project.godot. F5 and F3. At default zoom creep, walk, run and reverse on the road. Coast and brake. At both zoom limits cross the arch slowly in both directions along the middle and near each pillar. Check shadow color, foot drift, clipping and flicker separately. Turn right into the first fight. Look for a single arc on hits and misses, visible recoil, Balance recovery and the familiar pause. Stop steering, let the traveler fall and press R. Confirm upright pose, full gauges and both spiders. Repeat the paired 30-minute protocol above. Report resolution, zoom, minute 1 and 30 ranges, recurring stalls and any glitch clip. Aim for steady 60, with 30 sustained as the floor.

## POC 0.26C.1 · Linux verification

Godot 4.7.2 passed route, combat, replay and traveler before and after the revision. The seeded 617-tick replay matched 1440734. The revised traveler suite measures mean absolute longitudinal speed of the left sole point over 600 ticks after 30 warm-up ticks at each speed. Count frames within 29 mm of ground with less than 40 mm height difference across 275 mm of boot. The baseline used the same probe on d559b49.

| Speed | Baseline drift, samples | Revised drift, samples |
| --- | --- | --- |
| 1.4 m/s | 0.226 m/s, 375 | 0.061 m/s, 350 |
| 2.8 m/s | 0.435 m/s, 255 | 0.260 m/s, 242 |
| 6.5 m/s | 0.454 m/s, 168 | 0.395 m/s, 168 |

Toe pitch changes which frames qualify. This proxy excludes turns, slopes and combat. Check the [matched motion](art/stride.mp4) alongside the figures. At 1280 × 720 in Compatibility with llvmpipe, views.gd counted 251 draws, 592,732 primitives and 389 objects at spawn. Draws and objects held steady against the recorded 0.26C result. The extra 1,356 primitives add about 0.23%. The revised build has no new Mac timing yet.

## POC 0.26C.2 · rear cloak clearance

Route, combat, seeded replay and traveler passed before and after on Godot 4.7.2 Linux. All six exported clips retained identical key times and values. Blender found sleeve or cuff intersections in 60 walk, 31 run and 19 swing samples at 6409ade. The revised export passed all 396 samples across six clips, checking the mantle against sleeves, cuffs and hands at every key and midpoint. This covers individual clips. Check blends on Mac by walking north, accelerating and easing off, then turning into the first fight.

## POC 0.30 · Linux verification

Creator feedback at c9770ad accepts the scenery and revised traveler as foundations. The Mac rear-cloak check is still open. No new Mac performance data yet. Use the [single itinerary](project-status.md).

Godot 4.7.2 Linux x86_64 passed route, combat, traveler and replay at c9770ad and after integration. The populated route retained all 663 obstacles with the B.2 hash above. The 617-tick replay retained its original digest. Traveler now repeats its pose checks on the original, alternate and uncovered cuts, including all 16 inverse binds. Blender 4.3.2 found no mantle intersections with sleeves, cuffs or hands in 396 samples of the alternate cut. Blended transitions remain a visual check.

The new hunt suite drives the populated scene at 60 Hz. With combat seed 123, it cleared five rats 7.48 simulated seconds after starting, including an initial idle period. Health was 91.44 and practice was 54. After resting and approaching by the road, a spider fell at 43.68 seconds with Health 60.30 and practice 92. The suite covers gathering, the panel action, removal, attachment, dying, interrupting care, repopulation, outgrowing rats, bundle expiry, uniqueness, save validation and both resets. It uses a temporary test file. A separate two-process launch in an isolated home directory restored the tide cut and 12 practice after a single rat. One fixed trajectory cannot establish difficulty across player skill levels.

### Cost and captures

At 1280 × 720 on Linux Compatibility under Xvfb and Mesa llvmpipe, the Godot monitors recorded these single frames. The first row uses the original views script. Its counters printed before a read-only output directory blocked PNG saving. Subsequent captures used a writable temporary home. Both spawn samples wait 12 frames. Other captures wait four. The panel and yard use different camera positions.

| View | Draw calls | Primitives |
| --- | ---: | ---: |
| c9770ad spawn | 251 | 592,732 |
| [0.30 spawn](art/start.jpg) | 228 | 587,962 |
| [Malt house](art/yard.jpg) | 193 | 528,504 |
| [Satchel](art/pack.jpg) | 243 | 526,438 |
| [Bristleback](art/den.jpg) | 113 | 546,538 |
| [Bridge](art/span.jpg) | 87 | 527,838 |
| [Grove](art/grove.jpg) | 78 | 480,012 |
| [West](art/west.jpg) | 67 | 404,652 |

From game run `godot --headless -s tests/cost.gd`. Copy the same test to a c9770ad archive for comparison. At idle spawn after 40 warmups, 600 calls to step and present had a median of 145 µs and p95 of 290 µs with two old spiders. Two new spiders and five rats cost 640 µs median and 2,787 µs p95. The extra CPU work is measurable despite fewer spawn draws. Samples include collision, actor updates and render submission to the headless server. They exclude GPU work, frame scheduling and presentation on an M1. Check sustained frame delivery before increasing population.

Run `godot --audio-driver Dummy --resolution 1280x720 -s tests/outing.gd` for staged stills. The satchel and circlet views inject rewards for inspection. For the [movie](art/hunt.mp4) run `godot --audio-driver Dummy --resolution 768x432 -s tests/first_steps.gd`. Encode hunt%03d.png at 10 fps. This is a scripted hunt with six simulation ticks per frame and a cut over the Balance wait and walk to spider contact. The [garment reel](art/tide.mp4) uses the separate turntable procedure in [traveler](traveler.md). Neither movie measures live FPS.

## 0.31 · The First Settlement

**Creator report for 0.30.** Approved on the M1 MacBook Air with 16 GB RAM, steady 60 FPS across the Retina display with aspect preserved. The 0.31 Mac pass is [here](project-status.md).

**Linux Godot 4.7.2.** Route, combat, traveler, hunt and replay passed on 8ef7943 and again on the completed build. Use the five headless commands above after import. The 617-tick combat trace still matches 1440734. The updated hunt buys the old cape and circlet with fixture money. It checks sparse drops and injects a guaranteed material for expiry. The yard cleared at 7.48 s with 86.81 Health and 54 practice. Spider down at 43.68 s with 74.26 Health and 92 practice. Collecting now stops movement only when there is loot, so hunt Health changed. The settlement map has 659 circles and ten wall rectangles.

* From game run `godot --headless -s tests/settlement.gd`. Passed 0.30 migration, unallocated experience, interrupted writes, relocation, quantity and currency validation, repeated purchases and sales, all six approaches and stale interaction rejection. Seeded rolls produced 190 barley and 444 silk per 2,000 kills of each species.
* From the repository root run `sh tools/life.sh` on Linux. It isolates user data under a fresh temporary directory and opens the actual entry scene in three processes. Passed teacher, hunt, care, inn, wages, cloak, sale, spider, resume, fallen reload, explicit departure and wipe. The test supplies one barley, sets exact injury, facing, cooldown and balance for comparison, and stages the fall. It uses simulation input and service calls rather than desktop clicks.
* From game run `godot --audio-driver Dummy --resolution 1280x720 -s tests/village_views.gd`. Reviewed solid occlusion, the inn opening and conversational panels. The new foreground roof initially obscured Bram. Moving it south restored the sightline. A walk test exposed counter interference and led to a wider approach between stools. Nearby residents are solid. A human player crowd remains untested.
* Run `godot --audio-driver Dummy --resolution 768x432 -s tests/homecoming.gd` for the [scripted preview](art/homecoming.mp4). The film uses six fixed ticks per frame, 10 fps, reading holds, three starting glints and cuts to the inn and shop. The clip demonstrates presentation and is unsuitable for timing performance.

| Linux Compatibility, llvmpipe, 1280 × 720 | Draw calls | Primitives |
| --- | ---: | ---: |
| 0.30 spawn | 230 | 588,246 |
| 0.31 spawn | 253 | 746,110 |
| Common | 207 | 699,058 |
| Inn | 116 | 575,618 |
| Clothier with panel | 126 | 536,058 |
| Market with panel | 218 | 670,096 |

At spawn the increase was 10% in calls and 27% in primitives. From game run `godot --headless -s tests/cost.gd` for CPU samples after warmup. The original spawn median and p95 were 478 and 965 µs. First 0.31 pass gave 519 and 752 µs at spawn, 519 and 733 µs on the common and 323 and 555 µs north. Repeating after a Cloud restart gave 551 and 1,103 µs at spawn, 566 and 1,634 µs on the common and 338 and 740 µs north. Nearby actor counts were 12, 13 and two respectively, excluding the hero. The village includes up to six additional skeletons sampled around 20 Hz. These samples omit GPU work, file writes and frame scheduling. Check sustained Mac frame delivery separately.

## 0.31 follow-up · Wildlife and sightlines

On Linux Godot 4.7.2, all six suites passed on 992530f. After changes, replay checks both the 617-tick legacy trace with 3.1 m awareness and the new trace with 5.25 m awareness. The latter starts pursuit earlier. Combat checks both sides of the new threshold, a bite when lingering on the road, a full-speed crossing without damage and ten seconds beside a passive rat without movement, bites, threat messages or combat rolls. Hunt cleared the yard at 7.53 s with 100 Health. It injects a wound to continue testing font recovery. Life still tests healing to the higher trained maximum across the three-launch route.

Route checks projected cursor alignment in three directions at each V angle. Run `godot --audio-driver Dummy --resolution 1280x720 -s tests/angle_study.gd` from game for the square, arch, [yard](art/rats0.jpg) and a staged rat profile. Use `-- --detail` to capture just the profile. Compare the [30° arch](art/arch30.jpg) and [45° arch](art/arch45.jpg). The current trees and open inn were composed for the original view. Look for obscured exits and NPCs at full zoom on Mac. No Mac numbers yet for this experiment.

### Reproduction while camping

From game run `godot --headless -s tests/respawn.gd`. The test populates 128 seeded layouts and checks habitat bounds, solid ground, spacing and combat RNG isolation. For all seven creatures it advances the final two ticks of the respawn timer with the traveler on the den, away and fallen. The same seed must produce the same point on the same tick. Route also checks the new 30° initial angle. [Malt house at 30°](art/rats30.jpg) shows the small silhouettes at the closest gameplay zoom.

## 0.32 · A Shared World

**Creator feedback** — 0.31 through 9770989 accepted, including Kettlewick, wildlife, camping respawns and 30°. The creator confirmed travelers must be solid. [Mac itinerary](project-status.md) for 0.32 awaits feedback.

### Linux Godot 4.7.2 verification

Gameplay revision 1bfd617. At 9770989 and again after implementation, route, combat, traveler, hunt, replay, settlement and respawn passed. Both seeded traces matched. The three separate life launches passed hunt, resume and fallen. For a fresh import use the five commands near the top of this page plus settlement and respawn, then run `sh tools/life.sh` from the repository root.

Run `sh tools/shared.sh` from the repository root on Linux. It creates temporary storage, starts a real headless server and two independent headless game processes, stops and restarts the server, opens a returning client and runs the isolated simulation tests. Check every exit code and search the printed log directory if interrupted. This test uses ENet on loopback. It drives client intent and menu handlers programmatically. No Mac, internet or LAN results yet.

* Both clients joined, spoke Unicode text, saw equipment changes, moved and observed the same three rat deaths. Mara earned wages, bought and wore fern, studied Endurance, gathered barley, sold it and received care. Thorn saw the mantle. Speech outside the radius reached only the speaker. Both landed hits on the same spider and observed its death. Mara earned 35 rat practice and 39 spider practice. Thorn earned 40 spider practice. Thorn stayed connected during Mara's exit and return. A new server and new Mara process recovered 74 invested practice, two glints and the worn mantle.
* Fixtures cut the walks between venues, seed the yard and combat rolls, supply one barley bundle and a wound, and place the pair on opposite sides of a spider. Actual contact inputs resolve the kills. Supply, proximity, movement and timing still need the linked human pass. In a separate Linux launcher rehearsal a wrapper added headless mode, automatic entry and timed client exits. Both defaults entered, option 1 reopened Mara and q closed the world. Finder launch and window management remain untested.
* In-process tests additionally reject invalid names, duplicate sessions, repeated sales and a second gather. They check solid bridge contact, P, cooldown and wall rejection, uninvolved bystander exclusion, partial-write recovery, endangered reconnect, wounded return and empty-world respawn. The existing settlement test covers migration and invalid records.

### Movement experiment

[tests/shared.gd](../game/tests/shared.gd) uses a seeded queue in memory. A 12-second trial runs north from spawn, brakes, presses toward a spider and stops after death. The input and snapshot paths independently lose 3% probabilistically and add uniform ±1.2 ticks of jitter to half the nominal RTT, rounded to ticks. Zero uses neither impairment. The next input moves locally in one physics tick (16.7 ms), before acknowledgment. This measures simulation response, excluding display delay. All five traces killed the spider once, earned 40 practice and ended near 47.52 Health.

| Nominal RTT ms | Corrections over 2 cm / accepted | Correction p95 / peak m | Simultaneous position disagreement p95 m | Longest snapshot gap ticks |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 1 / 240 | 0 / .041 | 0 | 3 |
| 50 | 25 / 230 | .108 / .433 | .217 | 7 |
| 100 | 31 / 230 | .108 / .975 | .325 | 7 |
| 150 | 28 / 230 | .108 / 1.192 | .542 | 7 |
| 225 | 32 / 229 | .108 / 1.733 | .758 | 8 |

Corrections measure the change to simulated position after replay, before visual smoothing. Disagreement compares the predicted and server positions at the same instant, so it includes the input lead. The largest correction occurred on release through a newly dead creature. Watch for a burst forward or late braking on a slow link. A single seeded pursuit cannot validate PvE contact generally.

From game run `godot --headless -s tests/delivery.gd`. A separate 6 m/s remote straight run applied simulated deliveries to a real traveler skin. In 150 ticks after warmup, stationary frames numbered 0, 0, 1, 0 and 0 respectively, with a maximum step of 10 cm. Turns, contention and rendered frame pacing still need observation.

### Budget and scaling

Linux Cloud, two CPU quota cores. A headless server sampled near 130 MiB RSS and two independent headless clients near 132 MiB each in a short loopback visit. Shared memory may count multiple times. The server still loads art at boot. One 65-checkpoint integration run spent 32.9 ms total on writes, another under rendering load took 118.2 ms. Writes run on the simulation thread. In a separate timing pass the two clients saw their own chat echoes after 75 and 48 ms. The purchase reached the client ledger in 47 ms. These single samples include physics polling and startup scheduling.

Synthetic ticks include all seven creatures, steering, body collision, combat and periodic checkpoint checks with disk disabled. Median and p95 use 90 ticks. Snapshot cost samples 30 builds plus one Variant serialization each. Payload is one full snapshot before headers. Remote pose costs come from a separate headless test with one fewer skin than total travelers, excluding local presentation, GPU work and transport.

| Actors | Server median / p95 ms | Encode median µs | Bytes | Other skins median ms |
| ---: | ---: | ---: | ---: | ---: |
| 2 | .23 / .47 | 18 | 864 | .016 |
| 5 | .44 / .74 | 28 | 1,344 | .061 |
| 10 | .77 / 1.60 | 46 | 2,144 | .135 |
| 20 | 1.46 / 1.80 | 78 | 3,744 | .316 |
| 50 | 4.14 / 6.57 | 195 | 8,544 | 1.058 |
| 100 | 10.37 / 14.35 | 414 | 16,544 | 2.165 |

Only two independent clients were verified. At 20 Hz the synthetic payload implies 1.50 MB/s aggregate outbound at 20 and 33.1 MB/s at 100, excluding framing, retransmission and private messages. A full frame can fragment with as few as five travelers. Encoding separately per peer, scanning all bodies and synchronous file writes threaten the 16.67 ms budget. Under concurrent software rendering, synthetic 50 and 100 actor p95 rose to 33.7 and 49.7 ms. First measure actual 5–10 peer delivery. Then partition nearby entities, pack and reuse common updates, reduce stationary traffic and benchmark 20 real connections. Treat 100 as a longer-term target.

### Godot visual review

From game with a display, run the following.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --audio-driver Dummy --resolution 960x540 -s tests/common.gd -- client name=Mara
```

[Gate](art/gate.jpg) · [Greeting](art/meeting.jpg) · [Running](art/together.jpg) · [Strike](art/pair.jpg) · [Crowd](art/crowd.jpg) · [Preview](art/shared.mp4) · [Slow contact](art/contact.mp4)

These are original Godot renders made from staged, in-process World snapshots with fixture clothing, conversation, positions and a cut to combat. Six fixed ticks per image. The first movie uses frames 0–93 at 10 fps. The second shows 40–79 at 5 fps. The final crowd is a visual fixture. Compatibility on llvmpipe reported 119 draws and 586,798 primitives at the greeting, 135 and 573,844 moving, 139 and 609,730 in combat, 166 and 705,974 with ten travelers. The crowd uses wider zoom. Camera differences prevent isolating cost per player. No new third-party game assets.

### 0.32 chat follow-up

The creator confirmed multiplayer worked and reported a clipped entry field. [Updated Godot view at 800 × 450](art/chat.png). From game on Linux run `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/chat.gd -- client name=Mara`. For the staged captures replace --headless with --audio-driver Dummy --resolution 800x450 on a display. Both passed with Godot 4.7.2. The test toggles steering while typing, cancels the draft, resizes to 980 × 640 and back, checks simultaneous bubbles, wraps 160 characters and expires speech. The seven gameplay suites, three launches and shared suite passed during the follow-up. Confirm the lower margin on Retina.

## 0.33 · The First Healer

Linux Godot 4.7.2. Before changes on 0604f58, the seven headless suites, delivery, chat, life and shared passed. From game run `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/care.gd`. The fixture grants a stone before the choice UI exists. Passed active versus coasting, short contact, separation, costs, partial restoration, same-request retry, resource limits, recovery, save mid-pulse, swap, disconnect, support and practice. Two seeded bites at three Health both ended at zero. A nine-point blow allowed raising and a sixteen-point blow gave the severe verdict. This is experimental tuning pending human play.

At the 5028a85 checkpoint, the seven suites, delivery, chat, care, life, shared and offline reader tests passed again. The save-in-care fixture caught a JSON float versus integer membership check during development. Version checks now compare numeric values directly.

## 0.34 · Character Identity

**Linux Godot 4.7.2.** Passed route, combat, traveler, hunt, replay (both traces), settlement, respawn, delivery, chat, care and identity, plus the three life launches, shared integration and four offline archive-reader tests. Import with writable editor cache and config directories. From game after import, use the baseline commands above and the following additional checks.

```sh
for name in settlement respawn delivery care identity facing cost; do
    XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/$name.gd || exit 1
done
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/chat.gd -- client name=Mara
# With an available display
for dims in 800x450 1280x720; do
    XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --audio-driver Dummy --resolution "$dims" -s tests/roles.gd -- client name=Mara
done
cd ..
sh tools/life.sh
sh tools/shared.sh
python3 tools/test_puddleopedia.py
```

- Identity covers early refusal, missing and expired review, deferral, stale request numbers, repeated choice, continuing study, legacy v2 location and ledger, invalid resources, solo practice, the Mend self button signal, reload, restart and a synthetic hundred-rank curve. Settlement retains v1 migration coverage.
- Care also checks simultaneous healers, a trivial wound, loss of input, disconnect during wind-up and both server insertion orders. A following Healer could previously crowd a Fighter through a spider in one order. Holding the provisional origin until contact fixed the failure.
- The isolated loopback test retains the original common, chat, purchases, clothing, wages, rat hunt and two-hitter spider. Both fresh clients then review and pledge different roles, swap in the inn opening and take a second spider in formation. The Healer spent Spirit and retained full Balance while earning practice. Both clients observed a light fall and raise. The Fighter reconnected. Both characters resumed after server restart. Fixtures shorten travel, seed rolls, reset the spider and Balance and stage the rescue injury. Steering, contact, costs, dialogue and credit run through production authority.
- Inspected Godot Compatibility renders on Linux Mesa llvmpipe at default zoom. [Choice](art/choice.png), [compact moonstone](art/healer.png) and [contact](art/moonstone.png) are staged in-process snapshots. The render test checks the bar is absent at full Health and present on injury. No external art was added.
- Headless cost median/p95 in microseconds was 629/1261 at spawn and 674/1641 on the common. Two-player synthetic server ticks measured 356/598 with a 1,000-byte snapshot. At 100 simulated movers, p95 reached 23.3 ms and snapshots reached 23,344 bytes. This exceeds a 60 Hz tick budget and requires work before larger sessions. These results say little about Retina frame delivery.

**Pending creator feedback.** Try the [Mac route](project-status.md). In particular, compare how easy it is to hold the rear position, read the bar while talking and keep enough Spirit for a rescue. No human LAN test or new M1 performance claim.

### 0.34 follow-up · Continuous care

Linux Godot 4.7.2 before (972c9c9) and after. The seven original suites, both seeded replays, delivery, care, identity, chat, life, shared and four offline reader tests passed. The two-client hunt now starts the Healer injured and presses M during contact. The client confirms concurrent self-care through server snapshots before receiving support credit. The pair also tested the light rescue, reconnect and reopening both characters after restart.

- Care checks every step of a second at 60 Hz, interrupting contact, a partial last tick, the one-Health floor, payment across two helpers and bounded checkpoint frequency. Starting from 60 Health, combined care ended the second at 62 with 87.4 Spirit and five Health restored to the companion. Stopping self-care kept contact. Coasting while self-care ran stopped only ally care.
- A separate timing comparison from 40 to 100 Health took about 12.37 seconds including approach wind-up at 30, 60 and 120 simulated ticks per second. Each consumed 72 Spirit and six Health and produced one healer log entry. The original five payments took 3.78 seconds at 60 Hz. The well takes six seconds.
- Try M during Sella’s exercise on Mac. Watch the Health bars change direction as self-care toggles and check whether holding a reserve feels worth the extra time. Test the button, steering and typing M in chat separately. New human playtest feedback is pending.
- Inspected combined care at 1280 × 720 and the [800 × 450 portrait](art/healer.png). The in-process render fixture now leaves simulated online mode before opening the satchel so it cannot send a halt to a nonexistent peer. Both display runs passed after that correction.

### 0.34 follow-up · Facing and healing light

On Linux with Godot 4.7.2, [the facing fixture](../game/tests/facing.gd) reproduced the local reversal on 39cdf10. It presses east while feeding the local model a 2 mm westward correction every tick for a second, then holds still for half a second. Snapshots arrive every third tick. The test compares the local and remote models to the server and checks an unacknowledged turn through replay.

The two-client hunt checks the Healer’s direction and both glows from each window. The render fixture separates [contact alone](art/moonstone.png), combined care and self-care after release. Check the brightness on Mac in direct sun and shade. Compare both views while approaching from several directions, particularly when sliding around a stationary patient.

Passed on Linux with Godot 4.7.2. The seven original suites, delivery, care, identity, facing, cost, chat, life, shared and four offline reader tests completed. Inspected renders at 1280 × 720 and 800 × 450. Software rendering verifies appearance only. Mac frame pacing and human LAN play remain open.

## 0.35 · The First Expedition

**Linux, Godot 4.7.2 official.** Started at 7878335. Before and after, the seven baseline suites (route, combat, traveler, hunt, replay, settlement, respawn), delivery, care, identity, facing, cost, chat, life, shared and the four offline reader tests passed. Both historical replay hashes still match over the original two spiders. Use the commands in the 0.34 section above. Use the guarded shared temporary directory and pass client arguments only to chat and the roles render.

From game, after import, add the following. Use a graphical display for the second command. The scripts save captures to their temporary Godot user directory.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/expedition.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --audio-driver Dummy --resolution 1280x720 -s tests/east_views.gd
```

**One seeded run, simulated seconds at 60 Hz.** The expedition test drives two independent guests with steering input, including a stop to recover Spirit. A separate staged fall tests a rescuer who already knows the way. These figures exclude human wayfinding, reading, guide writing and time spent finding help.

| Journey | Seconds | Observation |
| --- | ---: | --- |
| Kettlewick common to the drying frames via the high span | 81.1 | Includes 23 seconds regrouping. The Healer transferred 121.4 Health. Fighter arrived with 64.8. |
| Frames to Vey via the cairns and stone bridge | 46.7 | No new bites. Fighter returned with 70.4 Health. Both crossed and the Healer regained full Spirit. |
| Gullcross clock to a light fall just beyond the cairns | 32.4 | Healer traveled alone and raised the Fighter. A separate deep fall returned wounded to Kettlewick. |

A first north run with uninterrupted pressure exhausted Spirit and the Fighter fell. A later attempt with a rest still lost the Fighter near the frames. Moving a den to the northern flank left room to choose the fight. An extra solo scene run with the same spawn seed used the low bridge and gap, survived the last bristleback with 48 Health and learned the dye secret. Real play varies with den placements, misses, steering and training.

**Checks.** The expedition suite compares indexed collision with a full scan at every circle, tests both decks and solid banks, checks role clothing, five slots, discovery, one-time reward, reopening, a legacy Healer with old possessions, and a forbidden white shirt. Life and merchant fixtures set the carrier flag to isolate trade checks. The shared script runs separate processes. It stages the approaches, then the clients steer across the high span, hear each other, change pants and boots while running, see a light fall and rescue on the far bank, rejoin and reopen the server saves. The continuous overland walk uses an in-process authority. No human guide handoff has been attempted.

**Visual and performance review.** Godot Compatibility with Mesa llvmpipe rendered the road, clock, quay, farms, cart, bridges, forest, frames and clothing at zoom 11–22. The roles fixture at 800 × 450 and 1280 × 720 checked the glow and rendered a hooded Fighter in combat with a Healer in white. [Gallery and Mac route](project-status.md). A tree initially obscured that fight. It now stands farther south. Dividing terrain into tiles cut the clock view from about 548k to 381k submitted primitives. Headless median simulation and presentation times were 437 µs at spawn, 452 µs on the common, 104 µs at the clock, 261 µs on the span and 368 µs near the gap. These omit GPU time. A first two-guest snapshot was 1,592 bytes and triggered ENet’s 1,392-byte MTU warning. Packing the creature rows reduced this to 1,088 bytes in the synthetic test. The expedition test also serializes an equipped pair and checks all creature fields on receipt. Larger parties and many drops can still fragment updates. Revisit interest management before wider testing. Sustained M1 FPS and real LAN behavior remain open.

## 0.35 · Headland and patrol follow-up

Baseline at 81e1f7b and final pass on Linux Godot 4.7.2 passed the seven original suites, delivery, care, identity, facing, cost, chat, expedition, life, shared and four offline reader tests. The two older contact traces use their historical idle rules. A third trace uses live patrols. Combat checks radius, return, resumed roaming and combat random state. Shared checks a patrolling creature on real terrain and separate friend storage. The v4 bridge save stays on deck after migration and after another save and reopen.

The paired walk took 103.4 simulated seconds outbound via the beacon and 69.8 returning via the arches. The Fighter arrived with 38.1 Health after 92.6 Health of aid. A fight left the Healer blocking the next step in one run. The fixture now uses the same swap available with P. The known rescue route from Gullcross took 32.4 seconds. These are one seed and a scripted guide. Try crossing a field at different moments in a patrol and compare solo escapes with paired kills.

Run tests/headland_views.gd like tests/east_views.gd above. Reviewed six 1280 × 720 software renders at zoom 9–25 including the fork, both paths, arrival, rats and farmland. The separate peer run passed the staged hunt, bridge crossing, clothing, care, rescue, reconnect and restart checks. The two-traveler synthetic snapshot remains 1,088 bytes.

Launcher smoke tests used Linux Bash, headless clients with automated login, the real ENet server on loopback and isolated Godot directories. Both names reopened separate files in the two save directories. The launcher rejected public, wildcard and malformed addresses. Verify Finder, Windows, private networking across households, human rescue communication and sustained M1 performance separately.

## Windows friend export (0.35, retired in 0.36)

The Windows x86-64 preset uses the official Godot 4.7.2 stable release template. Verified the template archive against the release SHA-512 list and compared Kettlewick.exe byte for byte with the official template. The exported PCK was run with the matching Linux release runtime on a virtual display. At 800 × 450 the host and traveler fields fit, Enter moved focus and submitted the name, and the server logged the same traveler arriving, departing with F6 and rejoining. Chat tests validate private address ranges and reject malformed and public addresses. ZIP integrity and bundled engine notices checked. Native Windows launch, Windows graphics drivers and a remote connection to a Mac remain to be tested.

## 0.36 · The Online World

**What kind of evidence this is.** Everything below ran on Linux with Godot 4.7.2.

| Kind | Status |
| --- | --- |
| Automated simulation | Separate client and server processes on loopback, plus in-process suites |
| Simulated internet | A loopback UDP proxy adding delay, jitter and loss ([netem.py](../tools/netem.py)) |
| Exported builds | Run on Linux only: the packaged Linux server, and an exported Linux client under a virtual display |
| Native Windows or Mac | Not run here |
| Real internet | Not run here: no remote host, home network or second household |

Those last two need the creator's first playtest.

### Suites

From game/, each with disposable storage:

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/accounts.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/sharing.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/select.gd -- client
```

From the repository root:

```sh
sh tools/online.sh
sh tools/shared.sh
NETEM="40 10 0.01" sh tools/shared.sh
NETEM="110 30 0.03" sh tools/shared.sh
PACKAGE="/path/to/The Clearing Server 0.36.0 Linux x86_64" sh tools/online.sh
```

| Suite | Covers |
| --- | --- |
| accounts | PBKDF2 against RFC vectors, lock, names, passwords, hashes, invitations, recovery, ownership, legacy import (paths with spaces, never claiming owned archives), admin commands, verified writes, backup, restore (refuses path escapes), which backups stay however often it restarts, settings, identity, UTF-8 and IPv6 limit keys |
| online.sh | A production-mode server and a raw-protocol client process. Checks plain UDP and wrong certificates refused, welcome without private data, version mismatch explained, hello required, oversized, mistyped and odd handshakes, prompt drop after refusal, oversized passwords, invitations (required, single use, expiry), weak or path-like names, case-insensitive uniqueness, identical messages for unknown accounts and wrong passwords, lockout and expiry, reserved names, creation, entry, snapshots, takeover, other accounts unable to enter or claim, bad messages ignored, names-only player list, flood kick, resume after loss, logout revoking tokens, forged tokens, address rate limit. Then a restart: account and traveler survive. Fails on any script error or a plaintext password in logs or files. 48 checks. |
| shared.sh | Two client processes and a development server. Covers the staged hunt and expedition, clothing sync, care and rescue, reconnect, server restart and resume. |
| sharing | Share and unshare, limits (which survive leaving and rejoining), no duplication, outgrown creatures, carried fractions, fall and rise notices, maturity, regions, sense delay and cooldown, toggle pattern and flood cap |
| select | ⌘/Ctrl-click selection, ring indicator, player list selection, no movement, strike or care from selecting, S/U hotkeys |

**Results at this revision.** Every suite above passed, along with the seven original suites, delivery, care, identity, facing, cost, expedition, chat, life and the reader tests. The packaged Linux server passed all 48 online checks. Its start.sh, admin.sh and stop.sh made an invitation, reported status and stopped with a verified backup. Ctrl+C in its window did the same.

An exported Linux client created an account against the packaged server, entered the world and rendered Kettlewick ([frame](art/online/exported-client.jpg)). The Windows and Mac archives were built from the same project with official templates. They have not been launched natively.

**Security review.** An independent read-only review found ten issues and confirmed four by experiment. All are fixed and have regression checks:

- refused peers not dropped until the auth timeout
- wrong-typed hello fields raising script errors, and invalid UTF-8 filling logs
- a full disk replacing saves with empty files and pruning good backups
- unbounded password length
- one address saturating the hashing workers, and IPv6 rotation
- a login racing a password reset, and tokens surviving reset or disable
- a cross-thread Dictionary race in hashing jobs
- account names probeable without an invitation
- leave-and-rejoin resetting share toggle limits
- development mode reachable from the network

### Measurements

Per-viewer packed snapshots at 20 Hz, from tests/shared.gd on one Linux core:

| Players | Layout | Snapshot bytes | Server time per send round | Per client | Datagrams |
| --- | --- | ---: | ---: | ---: | ---: |
| 2 | together | 437 | 0.10 ms | 8.5 kB/s | 1 |
| 10 | together | 1,101 | 0.96 ms | 21.5 kB/s | 1 |
| 10 | spread | median 95 · max 354 | | | 1 |
| 20 | together | 1,941 | 2.9 ms | | 2 |
| 50 | together | 4,461 | 17 ms | | |
| 50 | spread | median 664 | 4.2 ms | | |
| 100 | together | 8,661 | 65.6 ms | 169 kB/s | 7 |
| 100 | spread | median 1,354 · max 1,634 | 15.6 ms | 26 kB/s | |

The 0.35 full-world snapshot was 3,256 bytes for 10 players and 27,376 for 100. The world tick takes a median of 0.32 ms at 10 players and 5.85 ms at 100.

**Reading the table.** 2–10 players are comfortable. 100 players spread across the map are feasible. 100 in one crowd are not yet: those sends cost more than a 60 Hz tick. The fix is a spatial grid for interest queries, one encoded row per actor shared across viewers, and quantized or delta fields. These are noted, not built.

The packaged server uses about 200 MB of memory and about 3% of one core while idle.

**Network impairment through tools/netem.py:**

| Profile | One-way delay | Jitter | Loss | Result |
| --- | ---: | ---: | ---: | --- |
| Home | 40 ms | ±10 ms | 1% | Every shared.sh check passed |
| Harsh | 110 ms | ±30 ms | 3% | Every check passed. Speech round trip about 282 ms, purchase about 317 ms. |

Lost DTLS handshake packets log a server "TLS handshake error". Clients redial quietly. One harsh run stalled the script: Thorn landed a finishing blow on a rat before Mara, and the scripted inn payment expects Mara's three rats. The stage now credits the yard to Mara after all three die, and the rerun passed. The proxy is a simulation and does not model bandwidth or real routers.

**Screens.** [Sign in](art/online/login.jpg) · [Create account](art/online/register.jpg) · [Server](art/online/server.jpg) · [Unavailable](art/online/unavailable.jpg) · [Version](art/online/version.jpg) · [Characters](art/online/characters.jpg) · [World with player list and selection](art/online/world.jpg) · [Fallen notices](art/online/fallen.jpg). Rendered with Mesa llvmpipe under Xvfb by tests/online_views.gd. Retina scaling and Apple GPU frame pacing need the Mac.

## 0.36 follow-up · Smooth frames

**Feedback.** In the first internet playtest, the Mac felt slightly stuttery at 70–80 FPS, while Windows felt smooth.

**Cause.** The world steps 60 times a second. Movement, the camera and every character moved only on those steps. A screen drawing 75 frames a second therefore showed one step twice in every five frames, so everything paused briefly.

**Change.** Clients use Godot's physics interpolation, which draws characters, creatures and the camera between the last two steps. The camera now follows the drawn character every frame. Speech bubbles anchor to the drawn position. Arrivals, respawns and long moves appear immediately instead of sliding. The server is unchanged, and so are game rules, prediction and the network.

**Check.** From game/, with disposable storage, try several frame rates:

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 75 -s tests/smooth.gd
```

The suite walks the character across open ground and records the camera once per drawn frame.

| Frame rate | Before: repeated frames | After: repeated frames | After: 5th–95th percentile step |
| ---: | ---: | ---: | --- |
| 75 | 30 of 149 | 0 | 0.087–0.088 m |
| 60 | | 0 | 0.108–0.110 m |
| 144 | | 0 | 0.034–0.045 m |
| 50 | | 0 | 0.130–0.132 m |

The camera stayed locked to the drawn character in every run. Everything is drawn about one step (17 ms) behind the simulation. This is the usual cost of interpolation, and small next to typical internet delay. It has not yet been felt on the Mac.

**Second cause, from the creator's recording.** On a 10-second Mac recording of that build, phase correlation measured ground movement per frame. Movement was a steady 4–5 px a frame, but every 0.3–0.6 s it jumped about 11 px and then crawled 1–2 px for three frames. The server stepped every tick with the newest heading and acknowledged the newest input. A 75 FPS client sends 0, 1 or 2 inputs per frame. The server's moves and acknowledgements therefore drifted apart by one tick, and the client corrected by one step (10.8 cm). Windows at 60 FPS sends one input per frame, so it rarely happened there. The server now consumes inputs in order ([multiplayer](multiplayer.md)).

A real server and a headless client at 75 FPS walked east for 6 seconds, through tools/netem.py:

| Link | Corrections over 1 cm, before | After | Camera step 5th–95th, before | After |
| --- | ---: | ---: | --- | --- |
| Loopback | 46 of 120 updates | 0–1 | 0.071–0.097 m | 0.084–0.087 m |
| Home (40 ms ±10, 1% loss) | 60 of 118 | 0 | 0.051–0.104 m | 0.085–0.087 m |
| Harsh (110 ms ±30, 3% loss) | 66 of 119 | 5 | 0.057–0.109 m | 0.068–0.087 m |

tests/smooth.gd now also feeds the in-process server inputs that arrive one or two ticks late. Walking straight needs no correction: 23 corrections of 10.8 cm before, 0 after. The remaining harsh-link corrections come from lost packets.

**Mac result.** After the Windows server update, the creator reported "super smooth" movement on the Mac.

**Repeat check.** Update the server on the Windows PC (host guide, section 10). Then pull main, press F5 and walk in long lines across the farmland with F3 on. Watch the ground and the camera for small hitches, then compare with Windows.

## 0.36 follow-up · Lighting and colour

**Request.** After the [0.36 review](review-0.36.md), the creator asked for a lighting and colour pass on its own, with no new models or map changes.

**Change.** The sun is warmer and a little stronger, and the sky fill is cooler and weaker, so shade has depth. Saturation is slightly lower and contrast slightly higher. Ground and grass share gentle patches of sunlit gold and cooler hollows a few metres across. Characters and creatures have a soft contact shade. The tonemap stays linear, so lamps, windows and the healing glow keep their approved brightness. All values live in [daylight.gd](../game/daylight.gd) and [patches.gdshaderinc](../game/art/patches.gdshaderinc).

**Rejected during the pass.** The AgX and Filmic tonemaps gave richer highlights, but dimmed the lamps, windows and healing glow and turned sunlit grass beige. Sky-coloured ambient light washed the scene out. A rim light on characters barely showed from this camera, so the character material is unchanged.

**Matched views.** From game/, with a display:

```sh
godot --audio-driver Dummy --resolution 1280x720 -s tests/light_views.gd -- <folder>
```

This saves the same twelve views into user://<folder>/. Before is on the left, after on the right: [common](art/light/common.jpg) · [eastern field](art/light/field.jpg) · [Gullcross](art/light/gullcross.jpg) · [first bristlebacks](art/light/contact.jpg) · [Iri's frames in shade](art/light/madder.jpg) · [healing glow](art/light/glow.jpg).

**Cost.** Against 70dfd2a, the last build before smoothing, the contact shade adds 1–8 draw calls per view, at most about 4% (common 182 → 188, arch 259 → 267, field 77 → 79), and a few primitives. The colour adjustment adds one full-screen pass on the GPU. Software rendering can't measure that, so check F3 on the Mac.

**Results.** Linux, Godot 4.7.2, Compatibility with Mesa llvmpipe at 1280 × 720. Before and after, the seven original suites and life passed. After the change, shared (`Shared failures 0`) and smooth at 75 and 60 FPS also passed. The existing roles render fixture hung on the unchanged code in this environment, so the glow was checked with the staged view above instead.

**Mac check.** Pull, press F5 and compare the Kettlewick common, the eastern fields and Iri's frames with the images above. Check F3 at default and maximum zoom against your earlier 60 FPS. Note anything that now feels too dark, too dull or too busy.

**Missing arch, found in the Mac review.** The Kettlewick arch and the shale rocks were invisible from 83272d0 onward. Smoothing turned on physics interpolation after the scenery was already built. Godot kept a blank previous position for anything placed earlier, and because nothing moves it again, it was never drawn. The lighting pass didn't cause it, but its first renders shared the same broken baseline. Interpolation now starts before anything is built, and the images above were remade against 70dfd2a. Every view matched that build's draw count, plus the contact shade. The seven suites, life, shared, and smooth at 75, 60 and 144 FPS passed again. smooth needs `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`.

## 0.37 · Characters

**Change.** A new human and a new elf replace the traveller ([record](traveler.md)). traveler.gd builds one merged, dyed mesh per character from named pieces. Tests updated with it: tests/traveler.gd measures stance width and ankle height from the rig instead of the old fixed numbers, checks every bind against the skeleton, checks that the hood replaces the hair, that white selects the Linen cut, and runs three cuts on the elf. tests/hunt.gd checks the circlet by the pieces worn. No protocol, save or server change.

**Results.** Linux, Godot 4.7.2. Before the change, on main: the seven suites, life and shared all passed. After the change, after a fresh import: route, combat, traveler, hunt, replay, settlement and respawn passed (traveler 0 failures; the yard cleared at 7.53 s, spider down at 43.22 s), `sh tools/life.sh` passed and `sh tools/shared.sh` with isolated storage ended `Shared failures 0`. A scripted solo start with `-- --elf` began as the elf, and F7 switched the traveller and the satchel mirror back to the human. Two generator runs gave byte-identical GLBs and atlases.

**Renders and cost.** From game/, with a display:

```sh
godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- look <heads|bodies|motion|lineup|healer|residents>
godot --audio-driver Dummy --resolution 1280x720 -s tests/crowd.gd
```

The crowd test puts 24 mixed travellers at play zoom: 96 draw calls and 780,546 primitives with shadows, against 141 and 981,552 on main; 10,842 triangles per character on average and 12,024 at most, against 13,632 and 20,360. Across the twelve light_views scenes, draw calls rose by 0–6 and primitives moved between −4% and +7%. llvmpipe frame times don't predict an M1. Check F3 on the Mac.

**Mac check.** See the route in [project status](project-status.md). Also look for anything that clips in mixed transitions (a swing while running, a hit during a turn), which the still frames can't show.

### 0.37 follow-up · Cloth, leather and the hood

**Change.** A character shader with surface kinds by slot and a generated detail texture (tools/fabric.py). The hood was rebuilt to close over the forehead with a brim on the brow line, and character.gd darkens the face under it. The breeches are drawn in under the skirt and the skirt follows its leg more closely, which removed the dark thigh patches on the white linen in the run and swing frames. The character textures now import with mipmaps. No protocol, save or server change.

**Results.** Linux, Godot 4.7.2, after a fresh import: route, combat, traveler (0 failures), hunt (yard cleared at 7.53 s, spider down at 43.22 s, 0 failures), replay, settlement and respawn all exited 0. `sh tools/life.sh` passed and `sh tools/shared.sh` with isolated storage ended `Shared failures 0`. Traveler passed again after the last shader change. Two generator runs into fresh folders gave byte-identical files that match the committed ones. The crowd test: 96 draw calls and 787,437 primitives (+0.9%, from the larger hood), 10,937 triangles per character on average and 12,024 at most.

**Second round.** The creator found the shirt lacing sitting on the neck and a boot cuff that didn't wrap the leg. The lacing now lies on the shirt below the neckline, as a dark slit with three leather crossings. The separate cuff ring is gone; the cuff is shaped from the boot itself and the top edge is level. The breeches are drawn in inside the boot so they don't show under the cuff, and the jagged ankle strap colour band was removed. All seven suites, life and shared passed again afterwards, with the same hunt timings.

**Mac check.** Cloth reads up to six texture samples per pixel now. Watch F3 in the common with many characters on screen and at the closest zoom.

### 0.37 follow-up · Halflings

**Change.** Two halfling bodies with their own skeleton and clips, generator refinements gated to them, and per-body stride, sword point, reach and hand size in character.gd ([record](traveler.md#037-follow-up--halflings-and-a-sharper-workflow)). traveler.gd mounts the model for the body's skeleton. F7 steps through four bodies in solo play. tests/traveler.gd now runs three cuts on each halfling, scales its lengths by the skeleton, measures boots in the world (a body can be drawn larger than its skeleton) and checks that a planted boot passes at the speed of travel for every body. A halfling plants for a shorter share of each run stride, so its limits are 100 flat samples (140 for the human) and 0.36 / 0.54 m/s mean drift at 2.8 / 6.5 m/s (0.34 / 0.48). tests/crowd.gd and tests/characters.gd take `who=`. No protocol, save, account or server change.

**Results.** Linux, Godot 4.7.2. Before the change: route, combat, traveler, hunt, replay, settlement and respawn exited 0, `sh tools/life.sh` passed and `sh tools/shared.sh` ended `Shared failures 0`. After the change, after a fresh import: the same seven suites exited 0 (traveler 0 failures over 19 body and cut combinations; yard cleared at 7.53 s and spider down at 43.22 s, as before), life passed and shared ended `Shared failures 0`. Planted boot speed at 1.4 and 6.5 m/s: human 1.406 and 6.52, elf 1.406 and 6.53, halfling man 1.405 and 6.48, halfling woman 1.404 and 6.47. A full four-body rebuild into a fresh folder matched the committed human.glb (5642a888…), elf.glb (ce0d2abf…) and both atlases byte for byte, and reproduced the halfling files. The accounts, sharing, select and online checks were not run, since nothing they cover changed.

**Renders.** The coast scene was run as each body with the satchel open ([frames](art/characters/halfling-game.jpg)); lineup, healer, heads, all eight looks and motion sheets for Ember, Vesper tails and hooded linen on both halflings were inspected. A sleeve vertex showing through the elbow-length cape in one run frame was traced to the cape's weights and fixed. Crowd of 24: 96 draw calls; 784,701 primitives for human and elf (unchanged from the commit before), 802,485 with all four bodies, 825,519 with halflings only.

**Mac check.** See the route in [project status](project-status.md). Nothing here was run on a Mac or an Apple GPU.

**Then: the refinements on the human and elf.** The creator asked for them. The switch that limited them to the halflings is now on for every body, the lip measurement is restricted to the mouth (the elf's included stray vertices and painted a frown), and a skirt's whole lower edge is levelled (the long linen's hem had a ragged corner on the human and elf). No game script, protocol, save, account or server change.

*Results.* Linux, Godot 4.7.2, after a fresh import of the rebuilt files: route, combat, traveler, hunt, replay, settlement and respawn exited 0 (traveler 0 failures; planted boot speeds unchanged, since the clips are; yard cleared at 7.53 s and spider down at 43.22 s, as before), `sh tools/life.sh` passed and `sh tools/shared.sh` ended `Shared failures 0`. The run before this change is the one recorded above. Two full four-body rebuilds into fresh folders gave byte-identical GLBs and atlases that match the committed ones, and the halfling files are unchanged from the commit before. The accounts, sharing, select and online checks were not run, since nothing they cover changed.

*Renders.* For the human and elf, before and after: six views of each head, all eight looks from three sides, and walk, run, swing and fall sheets in Ember, Vesper tails and hooded linen. Also the eight residents (beards and hats intact), the four-body lineup and Healer sheets, and the coast scene as each body with the satchel open. Crowd of 24 humans and elves: 96 draw calls, 805,125 primitives (+2.6%), 11,183 triangles a character and 12,270 at most (10,899 and 11,986 before).

*Mac check.* Step 7 of the route in [project status](project-status.md). Not run on a Mac or an Apple GPU, and not seen in live play.

### 0.37 · Dwarf review

Linux, Godot 4.7.2, Blender 4.3.2. The seven baseline suites and life passed before and after. The final run also passed care and expedition in isolated storage. The two-client shared suite passed during the fit pass. The last revision adjusted the skirt panels and hidden breeches. Two builds of the final dwarf assets produced byte-identical GLBs and PNGs.

The route test cycles F7 through the bodies with the original clothes, checks the satchel mirror and measures planted ankles after each switch. The traveler test checks both dwarves with all four mantle cuts and no mantle, including hood and circlet handling, beard visibility, inverse binds, a single surface, six clips, hit, swing, fall and reset. Near-flat boot drift averaged 0.037, 0.105 and 0.130 m/s at 1.4, 2.8 and 6.5 m/s. All three pass the existing limits of 0.12, 0.34 and 0.48 m/s.

With Healer linen, circlet and Fern, the male and female outfits measured 13,044 and 13,913 triangles respectively. The same human and elf outfits measured 11,007 and 12,070. [Review frames and reel](traveler.md) were captured with Mesa llvmpipe. Check the high knee, cuff folds, beard clearance and mantle edges in mixed turns on the Mac, along with F3 frame pacing. Solo body switching does not exercise networked race selection.

### 0.37 · Dwarves and halflings together

**Change.** main (dwarves) and the halfling branch were merged. One generator builds six bodies. character.gd lists the dwarves beside the others (skeleton, drawn size, stature, stride, sword point, swing reach), and traveler.gd mounts the model for whichever skeleton a body uses, which replaces main's in-place rig swap. F7 steps human, elf, male dwarf, female dwarf, halfling man, halfling woman. The dwarves' swing streak is now sized to their reach (0.935 of the human's). No protocol, save, account or server change.

**Generator check.** A full build into a fresh folder reproduced human.glb, elf.glb, both halfling GLBs and all four of their atlases byte for byte. The dwarf atlases also matched main's byte for byte. The dwarf GLBs can't match by bytes here, because main's were exported with Blender 4.3.2 and this machine has bpy 5.3.1; compared number by number, every vertex position and bone weight is identical and the six clips agree to within float rounding (1e-7). main's dwarf files are kept as committed.

**Results.** Linux, Godot 4.7.2, after a fresh import: route (F7 through all six bodies with the mirror, clothes and planted ankles checked after each), combat, traveler (0 failures over 29 body and cut combinations, the dwarves now also under the planted-boot speed check: 1.402, 2.834 and 6.555 m/s at 1.4, 2.8 and 6.5), hunt, replay, settlement and respawn exited 0. `sh tools/life.sh` passed, `sh tools/shared.sh` ended `Shared failures 0`, and care and expedition passed in isolated storage, as main ran them. Both sides had passed the suites before the merge. The accounts, sharing, select and online checks were not run, since nothing they cover changed.

**Renders.** [All six in a line](art/characters/six-lineup.jpg), main's dwarf review stills, both dwarf heads, and the coast scene as each of the six with the satchel open were inspected. Crowd of 24, 96 draw calls each time: human and elf 805,125 primitives; all six bodies 846,543 (11,758 triangles a character, 13,759 at most); dwarves only 897,831 (12,471 / 13,829). The dwarves are the heaviest bodies and sit above the 12k budget, as main's record already says.

**Mac check.** F7 through all six bodies, then the routes in [project status](project-status.md). Nothing here was run on a Mac or an Apple GPU.

**Then: residents' hats removed.** The creator asked for the sphere-and-disc hats on Vey, Nib, Ula and Sella to go. neighbors.gd no longer adds them. Linux, Godot 4.7.2: the seven suites, `sh tools/life.sh` and `sh tools/shared.sh` passed before (the merge above) and after. The [residents sheet](art/characters/residents.jpg) was re-rendered and inspected. Not seen on a Mac.

## Trial · male elf with painted maps

Linux Godot 4.7.2, bpy 5.3.1. Before changes on 361ede9 and after: route, combat, traveler, hunt, replay, settlement, respawn and `sh tools/life.sh` passed with zero failures. Route's F7 check cycles all eight bodies, Human New included. A full rebuild of the six wardrobe bodies matched the committed human, elf and halfling GLBs and all six atlases byte for byte; the dwarf GLBs matched a rebuild from 361ede9 with the same Blender. Two builds of the trial gave identical files.

From game on a display, `godot --audio-driver Dummy --resolution 1122x1402 -s tests/fine.gd -- <folder> sheet`. Other modes: close, turn, play, motion, world. Reviewed front and back against the sheet, 24 close-ups, four frames of each clip from two sides, and the real coast at zoom 18, 11 and 6. Software rendering only. No Mac run and no frame rate.

After merging main's Human New (089cc75) and again after the face pass and the Human New smooth-shading fix, the same seven suites and `sh tools/life.sh` passed with zero failures. Human New was rendered through the same script (`... -- <folder> close human_new`) at sheet, close-up and all six clips, before and after the fix. `tools/makehuman.py --record` verified 122 pinned inputs, seven added and none changed. [Results and gaps](traveler.md#trial--a-male-elf-with-painted-maps-branch-only).

## 0.36.2 · Race on the live server

**Change.** F7 works online (see [decisions](decisions.md#0362--race-on-the-live-server)). wardrobe.gd stores `body` in the record. world.gd accepts the `body` action. protocol.gd adds the body as a 26th row field. companion.gd redraws remote players in their body, with the name tag at their height. Protocol 3, version 0.36.2. tools/package.sh now also builds the Linux client.

**Tests added.** tests/shared.gd: a valid body is stored, an unknown one is refused, the row carries it through encode and decode, it survives a record round trip, older records load as human, and Wardrobe.BODIES matches the models in character.gd. tests/peers.gd (run by `sh tools/shared.sh`): Mara presses F7 twice (human → Human New → elf) and her own model and satchel mirror follow the server. Thorn sees her as an elf, sends an unknown body (refused) and then the female dwarf, and Mara sees it. Both bodies are back after the server restart and after Mara reconnects.

**Results.** Linux, Godot 4.7.2. Before and after the change: route, combat, traveler, hunt, replay, settlement, respawn, accounts, sharing and select exited 0, `sh tools/life.sh` passed, `sh tools/shared.sh` ended `Shared failures 0` and `sh tools/online.sh` ended `Online failures 0`. A render with seven remote players set to each body (llvmpipe, 1280 × 720) showed each in its own body and mantle.

**Not verified here.** No Mac, Apple GPU or native Windows run, and no play over the internet. The packaged builds were launched on Linux only.

**Male elf merged in.** The male elf trial branch (claude/keen-brahmagupta-b0pd98) is merged, and `elf_m` joins Wardrobe.BODIES, so it works online too. Remote trial bodies keep their own materials and aren't tinted. Linux, Godot 4.7.2, after a fresh import: the seven suites, accounts, sharing and select exited 0, and life, shared and online passed. In a render of eight remote players, the male elf showed in his own outfit. tests/fine.gd is a render tool that needs a display; it wasn't run.

## 0.36.3 · Training Ledger

From game, run `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/training.gd`. The new suite covers profession and teacher checks, a three-slot ledger, the 50% switch, renewal and overflow, removal confirmation, Fitness and Vanguard, trained care, saved Spirit above 100 and invalid material. The shared hunt now collects Renewal at Bram and activates it separately, then checks persistence after restart.

Linux Godot 4.7.2 passed the seven original suites, care, identity, expedition, accounts, sharing, select, training, life, shared and 48 online checks. The [800 × 450 ledger](art/training-ledger.png) was inspected with Mesa software rendering. No Mac performance or human pacing results yet.

### Revision · Lesson counts

The ledger fixture now checks hidden partial progress, counts for the current set, renewal, exhaustion across a reload, a named warning, old material expansion and completing Fitness plus Vanguard with ordinary bristleback rewards. Sharing checks that an exhausted recipient loses the incoming share and resumes learning only after activation. For a visual check, run training on a display at 800 × 450 and inspect /tmp/ledger.png. The active Footwork lesson is halfway complete internally and should show zero completed lessons and five left.

### Merge onto 0.36.2 and renumber to 0.36.3

Codex's two commits (`99b3ff3`, `38956c7`, built on 83272d0) were merged onto main at 7e96f3d (0.36.2 with the male elf) and renumbered 0.36.3, protocol 4, traveller archive 7. The archive keeps `body`. Shared and peers checks combine both sides: training numbers from the ledger, body checks from 0.36.2.

Linux, Godot 4.7.2, fresh import. Before, on 7e96f3d: route, combat, traveler, hunt, replay, settlement, respawn, accounts, sharing and select exited 0, `sh tools/life.sh` passed, `sh tools/shared.sh` ended `Shared failures 0` and `sh tools/online.sh` ended `Online failures 0`. Expedition failed one check on main (`authoritative clothing` still expected the snapshot row to end before 0.36.2's body field); the check now reads the four clothing fields and the body. After: all of the above plus training (`Training failures 0`), care, identity and expedition exited 0, life passed, `Shared failures 0` and `Online failures 0`. The [ledger](art/training-ledger.png) was re-rendered at 800 × 450 with Mesa llvmpipe under Xvfb. No Mac, Apple GPU, Windows or internet run.

## 0.38a · Stakes and plain-text content

Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`, SHA-512 checked against the release), fresh `--import`. Suites with storage use `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`; chat runs with `-- client name=Mara`.

**New suites.**

```sh
godot --headless -s tests/content.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/departure.gd
```

| Suite | Covers |
| --- | --- |
| content | Every file in game/data is valid. Whole numbers stay whole, places become positions, place names are filled in, resident cuts and F7 bodies exist in code, every export preset carries data/*.json. Fixtures prove these are reported with the file, the entry and a suggestion: a missing comma (with its line), a shop selling an unknown item, a fractional price, goods in a shop, a misspelt and a missing creature setting, text where a number belongs, an unknown drop, a broken den, a teacher skill with no rank numbers, a teacher who isn't a resident, a missing coefficient, an unknown `{place}`, Iri's errand topic removed, a resident without a place. A renamed place reaches residents' words. |
| departure | Flat amount and cap for an untrained traveller; debt paid before saved practice and before lesson progress; paying debt leaves diminishing returns unchanged; completed lesson, Health maximum and rank untouched; half a lesson per departure, capped at one; most advanced skill when nothing is in training; exhausted sets still pay; fraction 0 and cap 0 turn it off; numbers refused in the lines; solo depart lines, save and private record; archive 8 valid, 7 migrates to none, bad debt refused, 9 refused; on the server a Healer's raise adds nothing and `return` adds debt, which is saved and survives a restart; an incoming share pays the recipient's debt and the sharer pays only from what they keep. |

**Before any change (03b8e17).** route, combat, traveler, hunt, replay, settlement, respawn, training, care, identity, expedition, delivery, cost, facing, chat, accounts, sharing and select exited 0. `sh tools/life.sh` passed, `sh tools/online.sh` ended `Online failures 0` and `sh tools/shared.sh` ended `Shared failures 0`. Seeded replay: legacy `e6c1ac2c…7203`, wider `6abc73e6…3915`, current `59ac5777…d7ac`, matching the references in tests/replay.gd. The only error lines were the expected TLS refusals in online and chat.

**After part 1, data files (05a7bcf).** Every suite above plus content passed, with the same replay digests and the same error lines. A temporary parity script (not committed) compared every old constant with the loaded data including value types and key order, `Training.apply` bit for bit over 400 random ledgers in each of the three professions, the order and state of every creature, and the sharing regions on a 3 m grid. The only difference was Iri's answer "The roots.", which was never shown because services.gd always replaced it; the file now holds that replacement line.

**After part 2, departure.** Every suite above plus departure passed, replay digests unchanged, same error lines. One expectation changed legitimately: settlement's "unknown future save" now writes version 9, because 8 is the current archive.

**Also run.** A copy of the project with two typos started as a headless server: it printed the three problems and exited 1. The same copy rendered under Xvfb with Mesa llvmpipe showed the problem page instead of the world. An exported server pack (`--export-pack "Linux server"`) contained all five data files and started listening from the pack. Godot already packs .json files; the include filter is there to make it explicit. A solo render after falling, departing and earning showed the three log lines inside the message panel.

**Not verified here.** No Mac, Apple GPU or native Windows run, no exported client or packaged server built with templates (`tools/package.sh` not run), no NETEM runs, no internet play. Editing a file in the Godot editor and pressing F5 was simulated by the headless check and the rendered copy, not done in the editor. The departure values have not been felt in play.

## 0.38b · World workshop

Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`), fresh `--import`. Suites with storage use `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`; select runs with `-- client`, chat with `-- client name=Mara`.

**New suite.**

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/workshop.gd
```

| Area | Covers |
| --- | --- |
| Committed data | The 2 × 2 example block exists; every committed bake equals a fresh bake of its tile, byte for byte for the valley (fails with "out of date … press F5" otherwise); the content check is clean; no misnamed tile scenes; the handshake digest; every prop file is in props.json with source, licence and a footprint. |
| Mistakes in plain words | Fixtures built from the real marker and prop scenes: a misspelt creature with "Did you mean", an unknown resident and region, two arrivals, a den count of 30, no region marker at all, a den on painted water, one resident placed on two tiles, a prop and a marker outside the tile, a 100 × 100 picture, a damaged bake. Each message names the tile file and the marker or prop. |
| Blocking | A dropped boulder blocks with no other step; Walk Through removes it; a loose Footprint blocks. Walking at each of the valley's larger prop circles (radius 0.8 m or more, 8 or more of them) never gets inside it; water (from three sides), cliff, the south and east edges of the tile world hold; crossing between tiles is free. |
| Ground | Height is continuous across both internal edges (worst step under 1 cm) and within range. |
| Saves | A saved workshop position loads in place; the same save on a build without that tile starts on open ground on the old map. |
| Dens and residents | The first 14 actors are unchanged; the valley's two dens add 3 rats and 1 bristleback near their dens on open ground; a tile rat forages; the warden stands at her marker, talks and answers, and is solid on the server. |
| Regions | Markers name the valley and the rise; the nearest marker wins; `Sharing.region` on a 6 m grid over the whole old map is identical with and without tiles. |
| Tile edge | Two server travellers straddling the 9_8 / 9_9 edge compared with the same layout 20 m south inside 9_8: Healer contact healing for 150 ticks, both walking for 150 ticks, and a bristleback that wakes, chases across the edge, bites, gives up and goes home across it again for 300 ticks. Positions, speech range (the host's 16 m rule), healing and creature positions, alert state and the bitten traveller's Health match exactly (largest difference 0.000000 m). The bristleback crosses the edge twice with no step over 0.05 m. |
| Streaming | The camera's farthest visible ground at maximum zoom, worked out from the camera (25° field of view, 34° pitch, zoom 22) for 16:9, 16:10 and 21:9 windows while standing 4.45 m above the lowest ground, is under the 72 m placement distance; tiles in range are placed at once at the arrival, the valley sits at its corner with its ground, all are freed far away and come back. |
| Scenes | Every prop, tile and marker scene instantiates and runs a frame without errors. |

Mutation checks, not committed: making `Map.keep` refuse every step across a tile edge fails four checks (walking across, steering, pursuit, the bristleback's crossings); moving a rock in 9_9.tscn without baking fails "committed bakes match their tiles".

**Before any change (9992513).** route, combat, traveler, hunt, replay, settlement, respawn, training, care, identity, expedition, delivery, cost, facing, accounts, sharing, content, departure, select and chat exited 0. `sh tools/life.sh` passed (`fallen failures 0`), `sh tools/online.sh` ended `Online failures 0` twice and `sh tools/shared.sh` ended `Shared failures 0`. Seeded replay matched the legacy, wider and current references (`e6c1ac2c…7203`, `6abc73e6…3915`, `59ac5777…d7ac`). Error lines: 6 expected TLS refusals in online, 2 in chat.

**After (b04ccfe).** The same 20 suites plus workshop exited 0 with the same summaries; replay digests unchanged; hunt still counts 881 obstacles and 54 walls; life, online (twice `Online failures 0`) and shared passed; the same 6 and 2 expected TLS error lines and no others. Two suites needed no change in their expectations but did need code fixes on the way: combat's "bounded roaming" and shared's "authority patrols" take the last bristleback, which is now the valley's; it patrols like the east dens (5.4 m) and every Motion knows the tile map.

**Editor.** `godot --headless --editor --quit` and opening each of the 4 tiles, 7 props, the prop template and 5 marker scenes in the headless editor printed no errors after one fix (the drystone wall's outline redrew itself until the stack overflowed). One run of shale_flat printed an engine-internal `slot >= slot_max` error at exit; three reruns were clean.

**F5 bake.** Moving a rock in 9_9.tscn and starting the game from source rewrote `world/baked/9_9.json`; undoing it and starting again restored the original bytes. A bake of the four tiles takes about 0.2 s, a start with nothing changed about 0.4 s (first run, including loading the props).

**Exports.** All six presets include `data/*.json,world/baked/*.json,world/tiles/*.png,world/*.png,props/props.json`. `--export-pack "Linux server"` contains the four bakes, the pictures, props.json, the tile, prop and marker scenes and scripts. That pack, run with the 4.7.2 editor binary and `--main-pack`, started listening with `World tiles 4 · tile check a1cf426a51a9`, the same check as the source build, and `PACKAGE=… sh tools/online.sh` passed against it (`Online failures 0` twice). The first such run found a real fault: the pack, started from inside the checkout, baked into the source folder and emptied props.json. Baking now never runs from a pack.

**Server memory.** Linux, the pack above started as a server with no players, resident memory 12 s after "listening", 5 runs each. Runs fall into two groups about 28 MB apart (seen for the 0.38a build too), so the upper group is compared.

| Build | Resident memory |
| --- | --- |
| 0.38a (9992513) | 319 MB (lower group 292 MB) |
| 0.38b, 4 tiles | 321–323 MB |
| 0.38b plus 64 copies of a baked tile (68 tiles) | 322.5–324.5 MB |
| 0.38b with the old map's scenery not built on the server | 241.8 MB, every run |

Measured inside the process, Map code costs 0.26 MB and each tile 37 kB (68 tiles 2.4 MB). A 1.2 km region is about 360 tiles, about 13 MB. The old map's scenery accounts for about 80 MB of the server's memory (50 MB against the lower group); that is what the server saves once 0.38c stops building it. These numbers come from the editor binary; a template build is smaller, so compare against the roadmap's 200 MB only after measuring a packaged server.

**Drawing.** Xvfb with Mesa llvmpipe, Compatibility, 1280 × 720, `tests/workshop_views.gd`.

| View | Draw calls | Primitives | Objects |
| --- | --- | --- | --- |
| Old map spawn, zoom 18 | 281 | 843,624 | 445 |
| Old map spawn, zoom 22 | 293 | 840,308 | 457 |
| Valley arrival, zoom 18 | 72 | 100,960 | 236 |
| Valley arrival, zoom 22 | 69 | 95,800 | 233 |
| Valley ruin and arch, zoom 18 | 105 | 126,456 | 269 |
| Valley pond, zoom 18 | 61 | 111,621 | 225 |
| Corner of all four tiles, zoom 18 | 74 | 140,614 | 98 |

The tiles are much emptier than Kettlewick, so this shows the floor cost, not a finished region's. Each tile's ground is 8,192 triangles plus a skirt in one draw.

**Solo cost on the old map.** tests/cost.gd: the median step plus pose rose by about 70–90 µs at every sample point (for example 441 → 537 µs at the eastern dens). Removing the four workshop creatures brought it back to within about 20 µs of 0.38a: every creature is simulated everywhere in solo play, about 15 µs each on this machine.

**Not verified here.** No interactive editor session: dragging props, gizmos, Inspector dropdowns, Page Down, the 1-second picture refresh and editor saves were not exercised; the generator that built the example tiles was a script, not the editor. No Mac, Apple GPU or Windows run, no packaged build with export templates, no internet play. The look of the tiles was judged in software renders only.

## 0.38c · The west in grey

Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`), fresh `--import`. Suites with storage use `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`; select runs with `-- client`, chat with `-- client name=Mara`. After a fresh clone run `godot --headless --import` once before headless suites, so the tile and prop scenes' uid lines are registered (otherwise Godot prints "invalid UID … using text path" warnings).

**New suite.**

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/west.gd
```

| Area | Covers |
| --- | --- |
| The world | 361 tiles (19 × 19), nothing of the old map (no obstacle list, no walls), the content check clean. |
| Closed edge | A flood fill on a 0.5 m grid from the font over every walkable cell (circles included) never reaches the region's outer edge and never comes within 40 m of it: the sea, cliffs and forest close it. Reachable on foot: 0.70 km² of 1.48 km². |
| Reachable | Every resident can be reached within talking distance from the font on foot and stands at their marker; every den and the font can be reached. |
| Markers | Dens, the font and the arrival stand on open ground; no resident or region marker on water or cliff; every creature starts near its den. |
| Crossings | Tollboard Bridge, Shingle Ford and Heron Steps: both banks open; a traveller walks across each east and back west at full speed without getting wet; a creature walks across each both ways; 40 m north of each the river blocks; a bristleback chasing a traveller follows more than 6 m onto each crossing in both directions and never into the water. |
| Roads | Cobbles and earth continue across every tile edge (no cuts), and the East Road is unbroken from the square to the river. |
| Encounter site | Tile 2_15 has no props or markers and holds both water and sand (a lagoon and its beach). |
| Danger bands | Rats live within 320 m of the font; bristlebacks more than 300 m out; more bristlebacks in each band further out (within 400 m, 400–600 m, beyond); 9–13 bristlebacks in all, as before; at least 3 dens beyond the river. |
| The borrowed green | The open grass on the Highsward that several suites use for staging (tests/places.gd, `OPEN`, tile 11_10) is clear, level (rise under 0.5 m) and has no den within 60 m. |
| Migration | A version 8 traveller standing in old Kettlewick opens on the server at the new font with coins, bag, wardrobe, lessons, practice and debt intact and is saved as version 9; a version 9 save keeps its place; a version 8 solo save wakes at the font with its coins and debt. |

`tests/places.gd` is a shared helper, not a suite: the open staging spot and a grid route finder that suites use to walk between places around buildings.

**Before any change (0859740, 0.38b).** route, combat, traveler, hunt, replay, settlement, respawn, training, care, identity, expedition, delivery, cost, facing, chat, accounts, sharing, select, content, departure and workshop exited 0 with zero failures. `sh tools/life.sh` passed (`fallen failures 0`), `sh tools/online.sh` ended `Online failures 0` twice and `sh tools/shared.sh` ended `Shared failures 0`. Replay matched `e6c1ac2c…7203`, `6abc73e6…3915`, `59ac5777…d7ac`. Error lines: the expected TLS refusals only (6 in online, 2 in chat).

**Part 1 (111d462), old map still present.** Every fixed place became a marker or data, creature ids became stable and the protocol moved to 7, with all 21 suites, life, online and shared passing and **the three old replay digests unchanged**: the motion and combat code did not change, only where the world comes from.

**After (part 4, d89f990).** All 22 suites exited 0 with zero failures and no script errors: `Route checks, failures = 0`, `Combat checks, failures = 0`, `Traveler checks, failures = 0`, `Hunt checks, failures = 0`, `Seeded replays match 1440734, wider pursuit and patrol`, `Settlement failures 0`, `Respawn failures 0`, `Training failures 0`, `Care failures 0`, `Identity failures 0`, `Expedition failures 0`, delivery and cost exit 0, `Facing and healing feedback failures 0`, `Chat failures 0`, `Account failures 0`, `Sharing failures 0`, `Selection failures 0`, `Content failures 0`, `Departure failures 0`, `Workshop failures 0`, `West failures 0`. `sh tools/life.sh`: `hunt failures 0`, `resume failures 0`, `fallen failures 0`. `sh tools/online.sh` twice, each `Online failures 0` twice. `sh tools/shared.sh`: `Shared failures 0` (twice in a row before part 4, once after). Error lines: the same 6 and 2 expected TLS refusals and no others.

**New replay digests.** The world changed, so the traces changed: legacy `18d1c6e1…4c65`, current `8b0356c1…1204`, wider `5770ccb7…3404` (full values in tests/replay.gd). The traced pair is now the two Gloamholt bristlebacks of the den "HoltNests", the second moved 8.5 m so the wider trace includes a pursuit, as the old pair did.

**Changed expectations.** Mechanic tests keep their assertions; only coordinates and fixtures moved, listed here. Tests of the old map itself were replaced by the west suite above.

| Suite | Before | Now |
| --- | --- | --- |
| combat | Roadside spot (50, 36); independence from (50, 22); third rat by list position; full-speed road crossing north from (50, 22) to y > 65 | First bristleback's home minus 3.6 m east; `Motion.START`; third rat of the rat list; full-speed crossing east over Tollboard Bridge from (910, 608) for 460 ticks, past the bridge by 43 m |
| care, facing, departure | (30, 20), (53.6, 36), (31, 21) | `Places.OPEN` (750, 680) on the Highsward, `BEAST` = OPEN + (23.6, 16), OPEN + (1, 1) |
| departure | archive 8 valid, 7 migrates, 9 refused; server save version 8 | archive 9 valid, 8 migrates, 10 refused; server save version 9 |
| settlement | drowned spot (31, 30), distant spot, bridge and channel on the old river; the host needed a special approach; unknown future version 9 | drowned (932, 640) in the Wend, distant (10, 600) in the sea, bridge deck (932, 608), solid river (932, 616); the same approach works for every resident; future version 10 |
| identity | beside Sella at the old well; v2 migration kept the old position | care's place + (1.45, −0.7); v2 migration wakes at `START` (then the test walks back beside Sella) |
| sharing | Tam and Thorn at old spots; "out in the eastern fields"; six old regions | Tam and Thorn at `OPEN`; "out on the Highsward"; six new regions tested at START, (186, 612), (305, 880), OPEN, (800, 330), (1070, 560) |
| hunt | scripted straight walks; yard of 5 rats; 881 obstacles and 54 walls | walks follow routes around buildings with a time budget; the 4 rats of the den nearest the font; no obstacle list, no walls, more than 1,000 map circles |
| expedition | old routes, Gullcross bridge, old v4 migration spot | routes through the town and over the bridge, the Wend at 420, 520 and 700 north for the water check, the return by Heron Steps; v4 migration wakes at `START` |
| route | camera spots at the arch and a pine; grove elevation; level crossing on the old deck; old bank, rail, slide and overlook | in front of the inn and the bell tower; Highsward higher than the square; the deck within 0.15 m of both banks; bridge walk east and back; the Wend bank at 520 north; the rail; sliding along the town wall; the pier end as overlook |
| replay | old pair and digests | new pair and digests (above) |
| content | old place ids; a broken creatures.json den list | `{tallowquay}`, `{netting}` and new region words; a leftover den list in creatures.json is reported as an unknown setting (dens are markers now) |
| workshop | the 4 valley tiles, old map unchanged around them, F9 to the valley | 361 tiles; coverage, props, pond, cliff and seams in the region; the edge test on a lone fixture tile; every creature from a den marker (12–24 of them, the sum of den counts); every walkable point named |
| cost | old town, road, headland, Gullcross and eastern dens | font, Vey, the malt yard, the granary farm, the bridge, Iri's clearing and the Gloamholt nests |
| life, peers (shared.sh), shared | old town spots and the Gullcross bridge | the same scripted errands at the new residents and dens; Thorn waits within 50 m (the interest radius) while Mara runs errands; the fourth malt-yard rat is parked so "three rats" stays deterministic; the bridge checks use Tollboard Bridge |

**Removed tests.** `tests/east_views.gd`, `headland_views.gd`, `light_views.gd` and `village_views.gd`: review-render scripts that only toured old places (not suites). `tests/workshop_views.gd` now renders the west region instead.

**Exports.** `--export-pack "Linux server"` contains the 361 bakes, 722 tile pictures, the tile, prop and marker scenes, `props/grey`, props.json and the data files. Run with the 4.7.2 editor binary and `--main-pack`, it starts listening with `World tiles 361 · tile check 896616440f00`, the same check as the source build, and `PACKAGE=… sh tools/online.sh` passed against it twice (`Online failures 0` twice each). No preset needed a change.

**Editor.** `godot --headless --editor --quit` and opening tiles 0_0, 2_8, 2_15, 4_9, 14_9, 14_12 and 16_10, the grey house and bridge and coast.tscn in the headless editor printed no errors and changed no files.

**Bakes.** A forced bake of all 361 tiles takes 11–13 s. A start from source with nothing changed checks every bake in about 1.2 s and writes nothing; a source server is listening about 2.9 s after launch. Rebaking after the uid lines were added left every bake byte-identical.

**Server memory.** As in 0.38b: the exported pack started as a server with no players, resident memory 12 s after "listening", 5 runs.

| Build | Resident memory | Start to listening |
| --- | --- | --- |
| 0.38b, old map plus 4 tiles | 321–323 MB | |
| 0.38b with the old scenery skipped (measured then) | 242 MB | |
| 0.38c, 361 tiles, old map code removed | 235–236 MB, every run | 2.5–3.4 s |

The map data is about 19 MB of that (49,000 blocking circles, ground kinds and heights for 361 tiles). Keeping prop circles once instead of twice saved 6 MB. The editor binary was used; a template build will be smaller.

**Drawing.** Xvfb with Mesa llvmpipe, Compatibility, 1280 × 720, `tests/workshop_views.gd`.

| View | Zoom 18: draw calls, primitives | Zoom 22: draw calls, primitives |
| --- | --- | --- |
| Town centre (the font) | 84, 170,628 | 87, 152,459 |
| Dock | 34, 99,708 | 36, 99,772 |
| The Netting | 45, 90,468 | 51, 99,316 |
| Bellward | 57, 82,220 | 62, 99,688 |
| Ryebarrow farm | 41, 81,612 | 40, 98,948 |
| Highsward (stone ring) | 35, 73,036 | 38, 72,864 |
| Reedsward | 31, 99,072 | 31, 99,072 |
| Tollboard Bridge | 27, 73,292 | 26, 73,268 |
| Shingle Ford | 25, 98,784 | 23, 81,376 |
| Heron Steps | 51, 82,188 | 51, 90,868 |
| Forest edge | 33, 82,388 | 41, 92,340 |
| Deep forest | 45, 100,236 | 47, 117,644 |

Every view is under a quarter of the 840k primitives the old town drew at 60 fps on the M1 Air. 17 tiles are placed at once at most.

**Streaming.** The worst-case farthest visible ground at zoom 22 is 62.5 m (21:9, standing 4.45 m above the lowest ground), under the 72 m at which a tile is placed at once. Loading starts at 104 m in the background: 32 m, about 4.9 s at 6.5 m/s, before a tile would have to be loaded on the spot.

**Solo cost.** `tests/cost.gd`, median µs per step and pose, three interleaved runs of each build on the same (noisy, shared) machine, median of the three.

| 0.38b (0859740) | µs | 0.38c | µs |
| --- | --- | --- | --- |
| Old well (50, 22) | 901 | Font (301.6, 608) | 333 |
| Common (31, 21) | 959 | Vey (226, 604) | 369 |
| North road (50, 74) | 490 | Malt yard rats (394, 602) | 506 |
| Headland (21, −72) | 335 | Granary farm (305, 880) | 399 |
| Gullcross (35, −170) | 351 | Tollboard Bridge (932, 608) | 378 |
| Gullcross bridge (179, −155) | 582 | Iri's clearing (1003, 642) | 319 |
| Eastern dens (217, −176) | 648 | Gloamholt nests (994, 836) | 513 |

Single runs varied by up to 50 % on this machine, so compare the shape, not the digits: the new world costs no more than the old one, with 17 creatures instead of 18 and far fewer residents' models nearby at the font.

**Renders.** Reviewed at play zoom: the square, the dock, the Netting, Bellward, a farm, both field halves, all three crossings, the forest edge and deep forest. Kept in docs/art: [the square](art/west-town-centre.jpg), [the dock](art/west-dock.jpg) and [Tollboard Bridge](art/west-bridge.jpg).

**Repository size.** The 0.38c commits add about 2.9 MB to the Git history (zlib-compressed objects; 16.9 MB uncompressed, mostly the 361 bakes at 13 MB, the tile scenes at 1.5 MB and the overview and three renders at 0.76 MB). Git packs compress the bakes further: they are about 0.5 MB gzipped.

**Not verified here.** No Mac, Apple GPU or Windows run, so frame rate and feel on the M1 Air are untested. No hands-on editor session: dragging grey blocks, resizing them in the Inspector and saving from the editor were not exercised, only opening tiles headless. No packaged downloads built with export templates; no internet play. Distances and navigation were judged from renders, the flood fill and calculations, not by playing with a mouse. Walls and houses are rows of circles; walking into one within about 20° of head-on stops instead of sliding along, unlike the old rectangle walls.

## 0.39 · Things That Live There

Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`). Suites as in 0.38c (`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`, select with `-- client`, chat with `-- client name=Mara`). Always run headless suites under `timeout`: a script error leaves headless Godot waiting.

**Before any change (ee4f8ba, 0.38c).** All 22 suites exited 0 with zero failures, `tools/life.sh` passed (`hunt`, `resume`, `fallen failures 0`), `tools/online.sh` ended `Online failures 0` twice in each of two runs, `tools/shared.sh` ended `Shared failures 0`. Replay matched `18d1c6e1…4c65`, `8b0356c1…1204`, `5770ccb7…3404`.

**Part 0 (e460305, 5ccd4b1, 5dbaecf).** Walls slide; a broken script stops the bake; four unused shaders removed. **Part 1a (7defe26):** creatures described by data and habits, only the rat and bristleback present, the old limit rule still in place, protocol 8. At both points all suites, life, online and shared passed and **the three 0.38c replay digests still matched**: the wall change touched no traced step, and the data refactor changed no behaviour.

**New suites.**

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/walls.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/creatures.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/pace.gd
```

| Suite | Covers |
| --- | --- |
| walls | The bakes' circle groups and the straight runs built from them. Pushing at full speed into the longest house side, wall, fence, hedge, pier edge and straight shore at 5° to 85° off head-on, both ways along: always slides, never ends inside. The same pushes against the bare circles still catch at 8° (a control, so the old behaviour can't quietly return). Round a house corner without a stop; pushing into 10+ wall joints from every direction never gets through or inside. A creature slides too. Server and client prediction give bit-identical positions. Every tile, prop and marker script loads; a deliberately broken one is reported and nothing is baked (this prints 2 expected ERROR lines). |
| creatures | **Habits:** a barn rat flees but stays within its leash, turns and bites when cornered ("The barn rat turns on you."), the granary rat never runs; the farm-edge bristleback wakes, chases, gives up, goes home; struck reed stoats bring their den-mates while a territorial pair does not; shingle crabs stay hidden until 2.2 m and chase only briefly; grey striders walk a round across at least three tiles and come back; a strider chases more than 30 m (bounded by its leash), crosses a tile edge and returns home, while a bristleback gives up much sooner; a Holt hound chases over Tollboard Bridge and home without entering the water; the Ford mossback watches from afar, wakes only close and stays near its spot. **Danger:** a new traveller clears the malt yard unharmed; falls to the Holt hounds (6.1 s, all three standing); a traveller at 0.38's old cap falls to the elder mossback (6.6 s, 26 of its 34 hits left). **Variants:** each variant's numbers equal its data, scale and tint differ, tells (flee distance, notice distance, call distance, chase distance) differ as stated. **Mixes:** seeded per creature; the HighNorth den raises only pale bristlebacks; the granary's barn share over many returns is 0.28–0.39 for a 1 in 3 mix; rolling variants uses no combat or spawn dice; server and solo agree. **Sleeping:** a creature sleeps exactly beyond 60 m, wakes when someone comes near, respawns on time both near a traveller and far from everyone; an empty world sleeps; a seeded trace is reproducible. **Teaching:** full, fading and nothing by standing; different builds fade at different rates; kill lines from a real strike; shares between a veteran and a newcomer and to a Healer, debt paid first. **Payloads:** a record round trip through the real protocol contains no digits in any line; the record has no standing, lesson or debt keys; a snapshot's alive slot is only 0 or 1. |
| pace | Prints the kills-to-rank table and the first-hour comparison in [economy](economy.md#039--what-a-kill-teaches) from the live data, and fails if the first three ranks take more than 30% more or fewer kills than under the 0.38 rule. |

`tests/first_ranks.gd`, `tests/server_cost.gd` and `tests/creature_views.gd` are measurements and render scripts, not suites.

**After (final tree).** All 26 suites exited 0 with zero failures: `Route checks, failures = 0`, `Combat checks, failures = 0`, `Traveler checks, failures = 0`, `Hunt checks, failures = 0`, `Seeded replays match 1440734, wider pursuit and patrol`, `Settlement failures 0`, `Respawn failures 0`, `Training failures 0`, `Care failures 0`, `Identity failures 0`, `Expedition failures 0`, delivery and cost exit 0, `Facing and healing feedback failures 0`, `Chat failures 0`, `Account failures 0`, `Sharing failures 0`, `Selection failures 0`, `Content failures 0`, `Departure failures 0`, `Workshop failures 0`, `West failures 0`, `Wall failures 0`, `Creature failures 0`, `Pace failures 0`. Error lines: chat's 2 expected TLS refusals and walls' 2 expected broken-script lines, no others.

`sh tools/life.sh`: `hunt failures 0`, `resume failures 0`, `fallen failures 0`. `sh tools/online.sh` twice, each `Online failures 0` twice (6 expected TLS refusals per run, no other errors). `sh tools/shared.sh`: `Shared failures 0`. `godot --headless --editor --quit`: no errors or warnings, no files changed. `sh tools/west.sh --overview` redrew the [overview](art/west-overview.png) with the new dens.

**New replay digests.** Content changed, so the traces changed: legacy `44f1c589…12d6`, current `0e938947…d861`, wider `f90496a4…a530` (full values in tests/replay.gd). The traced pair is still the two Gloamholt nest bristlebacks, now found by den name, and the trace records the engaged creature by its place in the pair instead of its place in the whole roster (which grew). Checked: with sleeping switched off, the final code and content produced exactly the trace the parity commit 7defe26 (0.38c behaviour) produced with the same recording, so legacy and wider differ from the 0.38c digests only because the engaged creature is recorded differently, and the 70 new creatures elsewhere do not touch the traced pair; current differs also because the second bristleback sleeps until the traveller comes within 60 m, which starts its patrol pause later.

**Changed expectations.** Mechanic tests keep their assertions; fixtures are now found by den name instead of list position, and expected experience is computed from the rule instead of written as a number. No test was skipped or loosened.

| Suite | Before | Now |
| --- | --- | --- |
| combat, route, west, common, journey, traverse, views, angle_study, roles, departure | "the first bristleback" (`spiders[0]`, `spiders[1]`, `spiders[3]`, `spiders[-1]`, `actors[2]`), "the third rat of the list" | Named dens: `ReedSouth` and `ReedPond` (one plain bristleback each), `HighNorth` (pale), `FarmEdge`, `HoltSouth`, `MaltYardRats` creature 3 |
| places (helper) | The bristleback whose den is nearest the font | The `FarmEdge` den, pinned to the plain variant |
| replay | Pair = the first two bristlebacks within 10 m of each other; engaged creature by roster index | `Encounter.from_den(…,"HoltNests","15_13")`; engaged by index in the pair; new digests (above) |
| hunt | Outgrow rats at `practice = 180`; fixture creature `limit 960` | Outgrow rats at three ranks of saved experience (`reserve = threshold(3)`); the fixture has `lesson 99` |
| care | "learn once", "solo practice" and "support only" expected 40 | Expected = `gain_for` of that creature before the award (now 50: a fresh traveller below a bristleback gets the 25% bonus); new "fresh healer learns in full" |
| sharing | "outgrown creatures do not transfer" by practice | By standing (the recipient trained three ranks past the creature); new "elder far above a fresh companion", "far-above creatures do not transfer", "near prey shares in full" |
| training | "reachable on bristlebacks" (a practice limit high enough for every rank) | A ladder of creatures that keeps teaching: "reachable on the region's creatures" through at least four kinds including the rat (found: rat, hare, stoat, crab, strider, mossback, hound) |
| shared (tools/shared.sh) | Contributors, advancement, restart and latency expected 40 per bristleback | `Wardrobe.new().gain_for(bristleback)` (50); new "a creature far from everyone sleeps"; the scout patrols with Mara 30 m away so its creatures stay awake |
| peers (tools/shared.sh) | Shared kill practice 75/40, support 114/80, Thorn and resume values from 0.38 | 86/50, 136/98, resume 136 and Renewal 136, Thorn 98, reconnect 136 (the same rule applied to 50 instead of 40); new audit: no log line that names a creature or mentions learning contains a digit; the lead waits for the finisher's kill line in words; the first hunt fails if a creature's health ever arrives above 1 |
| expedition | Creature state copied with health; whole-world frame ≤ 1,392 bytes | Health only standing or fallen (≤ 1); the packed frame the fighter is actually sent ≤ 1,392 bytes |
| shared (two-player budget) | Whole in-process frame ≤ 1,300 bytes | The packed frame one viewer is sent ≤ 1,300 bytes (the in-process frame grows with every den and is only timed) |
| workshop | 12–24 creatures from dens; non-rats hunt; first rat by kind | 60–100; every kind that bites hunts; the malt yard rat; the moved-den identity test uses the same indexed motion as the first |
| west | Rats within 320 m; bristlebacks beyond 300 m and more of them further out; 9–13 bristlebacks | Danger (bite rate × hits, by mix) rises band by band and the strongest den grows band by band (town edge 3.8, farms 7.7, near 31.3, far 117.9, river and forest 290.5); only weak creatures at the town's edge; no hunting den within 12 m of a road inside 330 m; at least one hunting den beside a road beyond 450 m (FordStoats); 60–100 creatures (91); the staging green out of every creature's reach |
| content | | New: kill lines (missing `{name}`, digits, missing key), noticing distance of 70 m reported "under 50 m", standing weights (missing Aim, "Fitnes" → Did you mean "Fitness"), the share window |

**Measurements.** Linux, editor binary, headless; the machine is shared, so small differences are noise.

| | 0.38c (ee4f8ba) | 0.39 |
| --- | --- | --- |
| Creatures | 17 in 13 dens | 91 in 44 dens |
| Solo step, median µs (tests/cost.gd, median of 3 alternating runs): font, Vey, malt yard, granary, bridge, Iri, nests | 474, 558, 779, 626, 461, 490, 782 | 319, 335, 486, 314, 201, 227, 436 |
| Server world tick, nobody in (tests/server_cost.gd) | 200–211 µs (1.2% of a 60 Hz tick) | 61 µs (0.4%) |
| Server world tick, four travellers hunting in different places | 410 µs median (2.5%) | 636 µs median, 1,953 µs p95 (3.8%) |
| Static memory in the measuring process | 43.4 MB | 46.6 MB |
| Fresh solo traveller to the experience for ranks 1, 2, 3 (tests/first_ranks.gd bot) | 8.9, 24.6, 45.5 min | 5.6, 7.6, 16.9 min |

The server tick is measured in process (world.gd's step with all creatures and travellers, no network), not as operating-system load. Before sleeping and neighbour lists, the four-traveller tick was 1,195 µs. The 0.38c bot found only bristlebacks near its start and spent most of its time walking to the well; the 0.39 bot found rats, barn rats and hares close by. That is a bot's route, not a player's: tests/pace.gd's kill counts are the fairer comparison (17 kills to the third rank in 0.38, 15 in 0.39).

**Exported server.** `--export-pack "Linux server"` with no preset change; run with the 4.7.2 editor binary and `--main-pack`, it prints `World tiles 361 · tile check 7c4a948efb74`, the same as the source server, and `PACKAGE=… sh tools/online.sh` passed twice (`Online failures 0` twice each). The same measurement on a pack exported from ee4f8ba, three runs each, no players: resident memory 12 s after listening, then the process's processor time over the next 30 s.

| Pack | Resident memory | Idle processor use |
| --- | --- | --- |
| 0.38c (ee4f8ba) | 236–237 MB | 4.2–4.4% of one core |
| 0.39 | 240–242 MB | 2.9–3.1% of one core |

Idle use is mostly the engine's own loop; creatures asleep make the world's share smaller than before even with five times as many. A real server with four networked players was not measured; the in-process tick above stands in for it.

**Drawing.** Xvfb with Mesa llvmpipe, Compatibility, 1280 × 720, `tests/creature_views.gd`. Images: [contact sheet zoom 18](art/creatures-sheet.jpg), [zoom 22](art/creatures-sheet-zoom22.jpg), [forest hounds](art/creatures-forest.jpg), [north coves](art/creatures-coves.jpg), [Highsward striders](art/creatures-field.jpg). I looked at each: every silhouette reads differently at zoom 18; the first gloam hound read too close to the holt hound and was made darker and larger.

| View | Zoom 18: draw calls, primitives | Zoom 22 |
| --- | --- | --- |
| Contact sheet (all 20 variants and a traveller) | 116, 246k | 115, 237k |
| Holt hounds at the forest edge | 49, 114k | 53, 117k |
| North cove crabs | 39, 114k | 39, 107k |
| Highsward striders | 36, 82k | 35, 90k |
| Malt yard, busiest place with creatures | 63, 153k | 69, 144k |

The busiest place is dominated by buildings; 40 m around the malt yard holds four creatures.

## 0.40 · Teachers and a Shared Discovery

Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`). Suites as before (`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`, select with `-- client`, chat with `-- client name=Mara`), always under `timeout`.

**Before any change (2ec9917, 0.39).** All 25 suites exited 0 with zero failures (delivery and cost are measurements and print no failure line), `tools/life.sh` passed (`hunt`, `resume`, `fallen failures 0`), `tools/online.sh` ended `Online failures 0` twice in each of two runs, `tools/shared.sh` ended `Shared failures 0`. Replay: `Seeded replays match 1440734, wider pursuit and patrol`.

**Each part** (3d12d29 and 343f094 Part 0, c0a8880 Part 1, 0d6a8d3 Parts 2 and 3, 4b2c414 Part 4) was committed only after every suite, life, online twice and shared passed on a copy of that exact tree. **The replay digests did not change** in any part: no traced den, teacher marker or rule touched the traced pair.

**New suites.**

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/leaks.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/wire.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/teachers.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/ways.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/raising.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/untraining.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/group.gd   # about 2 minutes
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/lagoon.gd
```

| Suite | Covers |
| --- | --- |
| leaks | 100 joins and leaves on a server world, 30 presses of Sella's practice hand and 5 resets (R) return to the same object count and memory; a scripted walk round the region with tiles streaming stays bounded and frees tiles behind (`LEAK_MINUTES` lengthens it). |
| wire | The record a server sends its owner and a snapshot, through the real protocol: no experience, practice, reserve, lessons, debt, standing, rank or count anywhere; progress within a lesson, debt and saved experience are invisible; ledger rows are skill, teacher and a word; the client holds no experience after receiving it; others' bars are shares; offers are words; the old `public_record` is gone. |
| teachers | Thirteen teachers and the unteacher, each standing on a tile and reachable; at least four hidden; five ledger slots; every teacher's remarks are their own, number-free, start at 0 and change as you grow; each hidden condition refuses in character and then teaches (Oda alone/with company, Hesk before/after three ranks with Tovin, Varn by standing, Grell by hide); role limits; fresh-materials and nothing-more lines; the ledger's five words; every new skill's effect (Reach distance, Surge speed and price and no effect on the lightly hurt, Circle within its radius only, Challenge taunt, Fury cost and blows, Houndlore against hounds only, Wellspring and Stewardship overlapping differently, Tidewalking blend); wide-Healer standing below the raw sum; content-check messages for bad remarks and unknown skills. |
| ways | Both concealed ways run over water; without Pathfinding the river stops you; rank 1 crosses the Wend both ways but not the low-tide path; rank 2 walks out to the islet and back; the way's sides are still river; creatures cannot take a way even chasing someone who can; on the server the pathfinder crosses and the other is stopped; a save mid-way wakes on the bank; no pulling a companion in. |
| raising | Depth from the blow and time lain, capped; combined reach; a fresh Healer raises a light fall at the usual price; a deep fall is beyond them, both sides told in words, no Spirit spent; Raising reaches bristleback and mossback falls; two fresh Healers together raise what one cannot ("nearly" line, the completing hand pays); three reach what two cannot; the fallen's band changes as the fall deepens; returning is always open; snapshots carry only the band; depth survives a server restart. |
| untraining | Ommet is a resident; the share is substantial and grows; saving never looks much weaker than spending; asking unpicks nothing; confirming unpicks with the first share lost, the price paid, debt kept, path kept, home at the font, Health clamped; creatures judge them as before; debt is taken from the next learning; the returned experience can be spent; the share grows to its most; forged answers (confirm without the warning, away from Ommet, without glints, with nothing to unpick, another teacher's id) unpick nothing; archive 10, a version 9 file reads as never unpicked, a damaged count is refused. |
| group | The forest-edge simulation (table in [economy](economy.md#040--teachers-raising-and-untraining)); fails unless a raising Healer brings more groups home than no Healer, loses no more often, the hounds fall in at least 24 of 40 and Raising raises more than a plain Healer. |
| lagoon | Two stones about 41 m apart and a spring, each on open ground; one traveller never opens it in eight simulated minutes of random tries and cannot walk out along the shut causeway; two open it, one crosses while the other holds, it closes after the last steps off and the causeway always leads back; three (or a Healer on the spring) set it open with nobody on the stones, closing in time; each partial step is in what a client is sent; a disconnect or a fall mid-way holds nothing; no message opens it; a late joiner's snapshot carries its state; creatures can't step onto the causeway; solo: alone nothing opens, the F10 helper stands where left, is company nearby, opens it with you, F10 sends them away, and never works online. |

`tests/lagoon_views.gd` (renders) and `tests/server_cost.gd` are not suites.

**After (final game tree, 4b2c414).** All 33 suites exited 0: `Route checks, failures = 0`, `Combat checks, failures = 0`, `Traveler checks, failures = 0`, `Hunt checks, failures = 0`, `Seeded replays match 1440734, wider pursuit and patrol`, `Settlement failures 0`, `Respawn failures 0`, `Training failures 0`, `Care failures 0`, `Identity failures 0`, `Expedition failures 0`, delivery and cost exit 0, `Facing and healing feedback failures 0`, `Chat failures 0`, `Account failures 0`, `Sharing failures 0`, `Selection failures 0`, `Content failures 0`, `Departure failures 0`, `Workshop failures 0`, `West failures 0`, `Wall failures 0`, `Creature failures 0`, `Pace failures 0`, `Leak failures 0`, `Wire failures 0`, `Teacher failures 0`, `Way failures 0`, `Raising failures 0`, `Untraining failures 0`, `Group failures 0`, `Lagoon failures 0`. `sh tools/life.sh`: `hunt failures 0`, `resume failures 0`, `fallen failures 0`. `sh tools/online.sh` twice, each `Online failures 0` twice. `sh tools/shared.sh`: `Shared failures 0`. `godot --headless --editor --quit`: exit 0, no errors or warnings, no files changed. The "ObjectDB instances were leaked at exit" warning no longer appears in any suite, life, shared or the server's own log (0.39: in every suite). The adversarial raw-protocol client inside `tools/online.sh` (`tests/online.gd`) still reports 338 and 8 at exit: its `Conn` helpers connect signals to callbacks that hold the helper itself. That is test teardown only and was left alone.

**Exported server.** `--export-pack "Linux server"` with no preset change; run with the 4.7.2 editor binary and `--main-pack`, it prints `World tiles 361 · tile check b3ac2245c1ed`, the same as the source server, and `PACKAGE=… sh tools/online.sh` passed twice (`Online failures 0` twice each).

**Changed expectations.** No test was skipped, deleted or loosened.

| Suite | Before | Now | Why |
| --- | --- | --- | --- |
| training | Three ledger sets fit | Five fit; the test removes two to continue as before; ledger clicks at the compact rows' positions | Ledger 5 slots (Part 1) |
| creatures | Standing set by saved experience (`reserve`) | Set by trained Fitness ranks | Saved experience now counts in steps of two (Part 3); the expected standings are unchanged |
| departure, settlement | Archive version 9; "a future version" is 10 | Version 10; future is 11 | Archive 10 (Part 3) |
| west | Tile 2_15 left empty; every resident reachable on foot | 2_15 holds exactly the lagoon (two stones, spring, centre, causeway, Seren); Ommet and Seren stand beyond a way whose shore end is reachable on foot; archive version 10 | Parts 1 and 4 |
| peers (tools/shared.sh) | Read the client's own experience (`coast.book.practice`); Thorn's support credit 98 | Read the dev server's save (`kept()`), and check the client holds none (`blind()`); Thorn 100 | A client is no longer told its experience (Part 0); Thorn's saved 50 no longer lifts his standing, so he learns 50 rather than 48 (Part 3) |
| creatures (payloads) | Record built with `public_record()` | Built with `view()` | Part 0 |
| pace | Rows labelled "0.39" | "Now"; three wide builds added | Part 1 |

**Measurements.** Linux, editor binary, headless; the machine is shared, so small differences are noise.

| | 0.39 (2ec9917) | 0.40 |
| --- | --- | --- |
| Memory per server login (join and leave) | about +91 objects and 0.4 MB each; 200 logins grew a process from 194.9 to 255.4 MB | no growth: 100 logins +0 counted objects, under 2 MB in all |
| Objects leaked at exit (a suite) | 22,937 | warning gone |
| Server world tick, nobody in (tests/server_cost.gd, three alternating runs) | 61–64 µs median | 66–69 µs median (0.4% of a 60 Hz tick) |
| Server world tick, four travellers in four places (same) | 600–633 µs median, p95 2.1–2.7 ms | 636–747 µs median (4.0% on average), p95 2.3–2.7 ms |
| Four travellers walking and fighting at the Reedsward, mean µs per tick (scratch script, two alternating runs of three) | 856–954 | 875–978 |
| The lagoon's share of a tick | — | about 18 µs |
| Exported server, resident memory 12 s after listening, no players (three runs) | 240–242 MB | 243–246 MB |
| Exported server, idle processor use over 30 s | 3.1–3.4% of one core | 3.5–3.7% |
| Static memory after three throwaway worlds (scratch script) | 50.8 MB, 3,226 objects | 45.4 MB, 1,863 objects |

**Forest-edge simulation** (`tests/group.gd`, 40 seeds per row; full table and setup in [economy](economy.md#040--teachers-raising-and-untraining)). Final run: two Fighters alone won cleanly against the Holt hounds 13 times (7 more with someone departing, 20 lost); with a Healer without Raising 17 (20, 3); with a Healer with Raising 29 (10, 1). Against a plain mossback: 6 (34, 0), 18 (22, 0), 39 (1, 0). Across three full runs the raising Healer's clean wins against the hounds were 25–29.

**Drawing.** Xvfb with Mesa llvmpipe, Compatibility, 1280 × 720, `tests/lagoon_views.gd` at zoom 18. Images: [the lagoon in six states](art/lagoon-states.jpg) (at rest, one stone, both stirring, open, set, the islet), [three hidden teachers' places](art/hidden-teachers.jpg) (Hesk under the arch, Wick in the cove, Ommet by the tower stub). I looked at each. The first version drew the open causeway as a flat slab over the water and read as a pier; it was replaced by a sandbar with stepping stones and a foam ring. The stones' sinking is subtle at zoom 18; the foam and the sandbar read clearly.

## 0.40.1 · The ways can be walked

**Fault.** The creator, solo on a Mac: the lagoon causeway open with the F10 helper, but the hero stopped about 10 m out. Reproduced headless: walking from (162, 962) toward the islet stops for good at (162.0, 973.61) with the way open. Inside a way `Motion.constrain` still pushed against every straight run, and since 0.39 the shore's runs are runs; they stood across every way's shore ends. On an indexed motion (solo, the server's `coast.motion`, every client) the Wend reed gap stopped a pathfinder at 934.6 (23.4 m short), the low-tide path 30.2 m short, the causeway 12.9 m short, in both directions. **Why the tests passed:** lagoon.gd and ways.gd built worlds from `Motion.new()` without `index_map()`, which holds no circles and no runs, so only painted ground held and the way branch skipped it.

**New checks** (they fail on 0d3050b: 13 in ways, 6 in lagoon, among them "stopped 23.4 m short" and "(161.999, 973.61)"). ways: on an indexed motion a pathfinder walks the Wend gap and the low-tide path end to end and back, steered every step; without Pathfinding the bank holds; steering 25° and −40° off the line slides along the way's side to the far end, never stuck and never in the water beside it; a rock or a prop wall across a way still stops you while the same line as a run of shore does not; a creature still can't take the ford; on a server built from the indexed map a traveller crosses both ways and back while their client predicts every step bit for bit. lagoon: on an indexed server, B walks from the far stone round to the beach (a route found by tests/places.gd), out to the islet and back while A holds a stone, with a predicting client exact at every step; 30° off the line slides to the islet; after it closes, no step back out toward the islet, and the causeway leads all the way back; a creature can't walk out along it; solo with the F10 helper, the hero walks from the stone to the beach, across to the islet and back.

**Results.** Linux, Godot 4.7.2. Before (0d3050b) and after: all 33 suites exited 0 with zero failures, `tools/life.sh` (`hunt`, `resume`, `fallen failures 0`), `tools/online.sh` (`Online failures 0` twice) and `tools/shared.sh` (`Shared failures 0`) passed. **Replay digests unchanged** (`Seeded replays match 1440734, wider pursuit and patrol`, identical output), walls `Wall failures 0`. The 5,202 runs and 4,164 loose circles are identical in place and order to 0.40.0 (hashed); only their new kind differs. No bake changed: the tile check is the same. Error lines: the expected 6 TLS refusals in online and 2 in chat, and walls' 2 broken-script lines, the same before and after.


## 0.40.1 with free assets

The four free asset libraries (props, sounds, icons, surface textures) merged onto 0.40.1 and re-fitted (branch `claude/assets-on-main`). No gameplay, protocol, save or data file changed. Linux, official Godot 4.7.2 (`4.7.2.stable.official.ed1daf0bf`), suites as in 0.40 (`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)`, select with `-- client`, chat with `-- client name=Mara`).

**Before (main, 155125d) and after (this branch).** All 33 suites exited 0 with the same summary lines (`Route checks, failures = 0` … `Lagoon failures 0`; delivery and cost exit 0), `tools/life.sh` (`hunt`, `resume`, `fallen failures 0`), `tools/shared.sh` (`Shared failures 0`) and `tools/online.sh` (`Online failures 0` twice) passed. Seeded output is identical: replay (`Seeded replays match 1440734, wider pursuit and patrol`), route, combat, hunt (yard cleared at 21.05 s, bristleback down at 142.02 s) and the whole of `tools/life.sh`'s output. Lines that differ between any two runs on main itself (the creatures suite's solo-fight seconds, the group table, cost, delivery, leak object counts, ports in online and shared) differed here too; leaks counts one more object and resource at start (the soundscape script `coast.tscn` now names) and the same growth. Error lines: the same 10 expected lines before and after (TLS refusals, walls' deliberately broken script). `godot --headless --editor --quit`: exit 0, no errors, no tracked file changed.

**New checks.**

```sh
python3 tools/props_check.py                       # the 36 props: models, scenes, props.json, provenance
cd game
godot --headless -s world/rebake.gd                # 361 tiles, problems 0, no bake changed
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s audio/trace.gd   # Trace failures 0 (98 checks)
xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s tests/props_views.gd [-- shelf]
```

`tests/props_views.gd` is a render, not a suite: the new props beside the workshop's own on the Highsward at zooms 18 and 11 (23 props: 89 draw calls, 186k primitives at zoom 18 on llvmpipe), or the shelf viewer. A throwaway tile 20_20 (not committed) holding `mossy_rock_c`, `rock_face_a`, `barrel_a`, `chest` (turned 90°), `log_fallen` (45°), `shrub_b`, the old `rocks/boulder`, `shore_rocks_b` and the walk-through `fern_a`, `grass_clump_a` and `branches`, baked by `world/bake.gd` and loaded as the only map tile: eight circle groups for the eight blocking props and none for the three plants; a traveller walking into each blocking prop from four sides came no closer than its circles (−0.01 to +0.04 m); the plants were walked straight through.

**Dedicated server.** From source, `godot --headless -- server data=…`: listening as 0.40.1, no sound device opened, resident memory 12 s after listening 254 MB on main and 254 MB here. With the soundscape forced on and the `server` argument, the node removes itself.

**Exported pack.** `--export-pack "Linux client"` (no template needed): 2,910 files, among them `CREDITS.md`, `audio/sounds.json`, all 55 imported Oggs, the 36 new prop scenes with their imported models and textures, `props/props.json`, the 19 surface textures and the icons.

**Not run.** Packaged downloads built with export templates, a Mac, an Apple GPU or audio device, a hands-on editor session, and any online session with the sound.

## 0.41 · Verticality

**Change.** One relief picture for the whole region, a stair prop, pace on slopes, and a lifted camera with a far view from high ground ([architecture](technical-architecture.md#041--relief-stairs-pace-and-the-vista)). Version 0.41.0, protocol 11, bake version 5.

**Before** (155125d, Linux, Godot 4.7.2): all 33 suites exited 0 with zero failures; `tools/life.sh` (`hunt`, `resume`, `fallen failures 0`); `tools/online.sh` and `tools/shared.sh` passed.

**New suite: relief** (`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/relief.gd` from `game`). It checks: the picture's coding survives a round trip and is smooth between pixels; the town climbs from the quay, the Highsward stands above the Reedsward, the Lookout above the Highsward, the Wend in a valley; no shore lies below its water (13,270 shore samples; the river's own fall is allowed for); the Wend runs downhill southward without steps; Tollboard Bridge meets its banks; pace up, down and level on a measured hillside, and the dead band; the Lookout trail can be walked end to end, and straight up and down; the tower stair is climbed to the top and descended, the railings hold, and from the ground it can be entered only at its foot; creatures slow uphill by the same rule; the vista's lift is zero in the square, at the East Gate, on the bridge, on the Highsward and the Reedsward, partial on the summit and full on the tower. Its printed measurements: land −0.3 to 45.6 m; hillside 48%, up 1.95 m/s, down 7.28 m/s, level 6.50 m/s; trail 29.4 s, straight up 24.8 s, straight down 15.0 s; tower up 10.5 s, down 7.3 s; summit 12.4 m and tower head 24.2 m above the land around.

**Existing checks changed on purpose.**
- replay: all three seeded digests are new (legacy `f42bb9be…`, wider `0ed3fdf0…`, current `4810d280…`). The same recording walks a slightly different line because slopes change the pace of the traveller and the creatures. Identical on repeated runs.
- route "grove elevation": the town square is now 2.6 m up (was under 1.5 m); the check compares the Highsward with the town instead.
- route "bridge south": walked out and back for the same number of ticks and expected to return within 10 cm. The road now dips to the bridge, so the way back takes a slightly different time; the check walks back to the start and requires the same line and about the same time.
- workshop "heights in range": the upper bound includes the relief's 64 m.
- (Tests that borrow an open green on the Highsward for combat and creature fixtures needed it level, so the relief keeps that 62 × 88 m green level at 22.5 m. That is a concession to the tests, visible as a slightly flat field south of the Lookout.)

**After.** All 34 suites exit 0 with zero failures; `tools/life.sh` (`hunt`, `resume`, `fallen failures 0`); `tools/online.sh` (`Online failures 0`); `tools/shared.sh` (`Shared failures 0`); `godot --headless --editor --quit` prints no errors or warnings; a full rebake reports 361 tiles and 0 problems. During development one run of group reported its Healer comparison one loss worse (1 against 0); it passed on the final tree. It is a small-sample comparison and worth watching.

**Renders.** `tests/vista_views.gd` (not pass/fail) captures eleven views under Xvfb with llvmpipe at 1280 × 720: the square, the trail's foot, the trail, the summit, two stair flights, the tower head looking two ways, the plateau's brow, the bridge and the East Gate. [Four of them](art/verticality.jpg). Looked at for: the hero's place in the frame, the horizon and sky when lifted, no gap between near tiles and the far land, the bridge seated on its banks, and no change in the ordinary view in town.

**Not measured.** Frame time on any GPU. The far land adds one 93,000-vertex mesh and, when lifted, tiles out to about 220 m.

**Merged with main (17 December).** Main had gained the prop, sound, icon and surface libraries since this work began. After merging them in (two doc pages conflicted; both sides kept): all 34 suites exit 0 with zero failures, `tools/life.sh`, `tools/online.sh` (`Online failures 0`), `tools/shared.sh` (`Shared failures 0`), `python3 tools/props_check.py` (`workshop props OK`), `audio/trace.gd` (`Trace failures 0`), a rebake (361 tiles, 0 problems, no bake changed) and the headless editor (no errors or warnings). The sound has not been heard on hills by anyone.

## 0.42 · The Penobay Reach (Stage 1)

**Change.** Scaled workshop tiles to 192 m × 192 m (`6,912 × 8,448 m` regional canvas), added compact RLE baking + `world/baked/index.json`, on-demand server chunking (3 × 3 active ring, 30 s idle eviction), client 64 m sub-meshes + prop `visibility_range_end`, and authored 236 Stage 1 tiles for Pebblewick, North/South Farms, North Beach → Moonpool Basin, South Beach → Smuggler's Rest & Ebbrock, and blocked frontier gates. Version 0.42.0, protocol 12, archive 11, bake version 6.

**New suite: chunking** (`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/chunking.gd` from `game`). Covers lazy index-only boot (`tiles.size() == 0` with `tile_keys.size() == 236`), chunk wake/eviction around moving players, Stage 1 travel-time/geography checks, and v10→v11 archive migration to Pebblewick's Font.

**Existing checks updated for 192 m Penobay Reach:**
- `tests/places.gd`: `Places.OPEN` moved to the flat meadow east of Pebblewick `(1650, 3936)`; `Places.route()` loads overlapping chunks in lazy mode.
- `tests/replay.gd`: traced bristleback pair moved to `SouthEdgeBeasts` (tile `8_15`); deterministic 0.42 digests verified identical across repeated runs (legacy `0b4384d0…`, wider `f33cae46…`, current `07c2a104…`).
- `tests/workshop.gd`: updated out-of-tile coordinates (`200`, `196`), ground PNG size (`192 × 192`), creek/seam test (`n = 4032`, 0.000000 m parity across the 192 m tile edge), regions, and streaming tile key `(7, 20)`.
- `tests/sharing.gd`, `tests/peers.gd`, `tests/shared.gd`: updated hardcoded Tallowquay region/deck/wait coordinates to Pebblewick and the West Pier deck.

**Results (Linux, Godot 4.7.2).**
- Baseline before edits: all 7 core suites, `workshop`, and `tools/life.sh` passed with 0 failures.
- After Stage 1 build & rebake (`Baked 236 tiles · problems 0`, tile check `19ea7c19d40d`): `route`, `combat`, `traveler`, `hunt`, `replay`, `settlement`, `care`, `workshop`, `chunking`, `teachers`, `ways`, `lagoon`, `group`, `untraining`, `departure`, `raising`, `accounts`, `sharing`, and `select` all exited 0 with 0 failures.
- Multi-process & isolated storage: `sh tools/life.sh` (`hunt`, `resume`, `fallen failures 0`), `sh tools/shared.sh` (`Shared failures 0`, two live UDP/DTLS clients + restart + resume), and `sh tools/online.sh` (`Online failures 0` twice) all passed.

**Renders (`tests/penobay_views.gd`).** Seven 1280 × 720 Linux software renders (Mesa llvmpipe) inspected at play zoom (`docs/art/penobay/*.jpg`): Pebblewick Green (82 dc / 391k prims), West Pier (65 dc / 320k prims), Fighter's Yard & Bram's Camp (78 dc / 357k prims), North Farms (48 dc / 285k prims), Moonpool Basin (59 dc / 288k prims), Smuggler's Rest (39 dc / 289k prims), and East Frontier Gate (36 dc / 265k prims). Also verified `docs/art/penobay-overview.png` against `docs/art/concepts/maps/penobay-reach.png`.

**Not verified here.** M1 Air GPU frame pacing (60 FPS target), mouse steering on coastal slopes, soundscape transitions in live play, and Mac/Windows exports.


## Pebblewick village review

The regional build at `33ed034` preserves the main destinations. The painted coast has deep inlets around Pebblewick and Moonpool, while the generated shore is much straighter. Long beach walks still need a separate navigation test. The village pass keeps those travel distances and focuses on the first few minutes.

The original pier road ended in a straight strip, the east road crossed the corral and several approaches pinched off at the ring. The new `tests/chunking.gd` check samples the complete 20 m radius circuit and six approaches against baked earth and traveller collision. Tarn and Bram stand beside their paths so players can pass without steering around them. The test covers the centre of each path. Try passing another player and approaching the trainers from either side on the Mac.

Run `godot --path game --audio-driver Dummy --rendering-driver opengl3 -s tests/penobay_views.gd` on a display. The last image uses an orthographic camera with distance culling disabled for inspection. The other nine use the play camera. The green measured 152 draw calls and 331k primitives at 1280 × 720 on Mesa llvmpipe, up from 82 draw calls in the initial report. Check the M1 Air at arrival and on a second lap through the green. Software rendering does not predict Mac FPS.

**Linux results** with Godot 4.7.2 and map digest `94895583e6e9`. All 236 tiles validated. Every generated scene and ground image matched the authored files. Route, combat, traveler, hunt, replay, settlement, respawn, chunking, care, workshop, life and shared passed. The shared test used isolated storage and local loopback. No save migration or protocol change was needed.

## Western hill view

[Before and after at zoom 18](art/penobay/hill-view.jpg). The distant mesh used to appear beyond 66 m even when detailed tiles were visible. The client now masks those tiles and joins the two surfaces along their outer edges. Loading distances stay the same.

Godot 4.7.2 on Linux, Compatibility renderer. With F3 on, stand at East 1039.5, North 4213.4 facing 30°. Check that the beach stays continuous at zoom 18 and 22. Both views and two nearby slopes rendered cleanly. Run `tests/penobay_views.gd -- coast_hill` on a graphical display to repeat the default view. The route suite checks the mask on arrival and after the beach unloads. Check moving views and frame pacing on Mac.

## Stage 1 landscape review

Godot 4.7.2 on Linux, map `13bd71634d67`. The previous village revision passed route, combat, traveler, hunt, replay, settlement, respawn, workshop, chunking and life before this pass. Regenerating in a scratch directory matched all 714 generator outputs byte for byte. The world bake validated 236 tiles with zero problems.

Run `godot --headless --path game -s tests/landscape.gd` to sample collision and slope along the two beach trails and both farm roads. The test also checks water spans, island landings and bluff height. Aroo’s River measures at least 200 m east to west at northing 5570. The narrower WendFord test now starts walkers on dry land 25 m either side of its centre. The Ebbrock distance check reads the actual region marker, 1,992 m from the Font. The old fixture measured to an offshore point.

| Route from the village approach | Length | Estimated run |
| --- | ---: | ---: |
| North beach to the Moonpool spring | 2,359 m | 6.17 min |
| South beach to Wick’s camp | 2,196 m | 5.78 min |
| North road through the farms to the NE approach | 1,402 m | 3.63 min |
| South road through the farms to the SE approach | 1,608 m | 4.13 min |

Estimates sample the centre line every 0.5 m or less with the game's grade multiplier at 6.5 m/s. They exclude acceleration, pauses, detours and encounters. A separate connectivity check on the 1 m baked ground with prop circles found mainland approaches to all dens and residents except the two island residents, Ommet and Seren. Ways and lagoon exercised the special crossings. The original three replay digests remain unchanged.

Passed route, combat, traveler, hunt, replay, settlement, respawn, chunking, landscape, workshop, ways, lagoon, care, teachers, group, untraining, departure, raising, life and shared. The shared test used isolated local clients. The render script accepts optional shot names after `--`. Survey shots load extra tiles and disable distance culling. At play zoom the two farmyards measured 108 and 110 draw calls on Mesa llvmpipe at 1280 × 720. The Mac review still needs frame pacing as farm tiles stream, steering through crops, and whether the fork to the stones is easy to follow without a map.

## 0.42.1 · Leaving Pebblewick

**Creator report.** Five to eight minutes from Pebblewick to Moonpool with zero encounters. More risk wanted farther out. Maintain a continuous world when entering buildings.

**Linux reproduction.** On `bb60502` the surveyed north beach route triggered zero hostile dens across seeds 7, 41 and 97. Its 2,359 m centre line takes an estimated 6.17 minutes at full pace. The new map has 339 creatures in 176 dens across the region, up from 67 in 27. Counts include peaceful animals. The survey below counts distinct dens whose creatures became aggressive on each run.

| Route | Dens inside 600 m per km | Dens beyond 600 m per km | Longest gap in three runs | Cumulative damage range |
| --- | ---: | ---: | ---: | ---: |
| Moonpool | 3.5 | 6.2 | 360 m | 69–123 |
| Smuggler’s Rest | 1.7 | 7.4 | 389 m | 101–128 |
| North Farms | 1.8 | 7.2 | 393 m | 27–60 |
| South Farms | 1.8 | 5.8–6.7 | 389 m | 57–74 |

`tests/danger.gd` uses actual pursuit and bites on the same routes as `tests/landscape.gd`. The runner faces forward with full Balance, follows the line at grade-adjusted speed, ignores body blocking and never swings. Restoring Health after each bite measures exposure even past a lethal amount. These figures cannot predict survival. Each run needs at least four distant dens, a distant rate at least 1.5 times the nearby rate, no quiet stretch over 500 m and at least ten damage. The first Moonpool measurement includes the quiet approach from town.

**Verification.** Linux, Godot 4.7.2, isolated saves. Route, combat, traveler, hunt, replay, settlement, respawn, life, accounts, sharing, select, shared and online passed before and after. The initial baseline online start timed out under load and passed in isolation. The online client reported the same ObjectDB exit warnings before and after. Additional passes covered training, untraining, teachers, care, raising, group, identity, departure, pace, ways, content, wire, chunking, landscape, danger, workshop and tavern. The forced bake reported zero problems across 236 tiles. In one `server_cost.gd` run with four separated travellers, world ticks measured 0.59 ms median and 1.98 ms p95 without networking. Mac frame rates remain unmeasured.

**Reproduce.** From `game/`, use `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/danger.gd`. Run each other suite the same way in fresh storage. Use `tests/group.gd -- formation` for the positioning and hilt comparison in [economy](economy.md). For a render with an active display, run `godot --rendering-driver opengl3 -s tests/penobay_views.gd -- tavern_porch tavern_room` with isolated storage. The shared-world tavern check steers across both thresholds both ways and reloads an interior save. The software render covered the street, porch, room at three camera angles and the rear exit. Separate renders checked Bram, Sella, Nib and the satchel with all twenty possessions.

**Still to play on Mac.** With K off, approach the tavern at a shallow angle and turn back halfway through the porch. Watch for a flicker, a hidden traveller or a step that catches. Have a companion wait outside while you walk through. Run the north beach once directly and once taking detours. Note the first bite, the longest quiet spell, whether packs can be spotted in time and any hitches when a new tile or creature appears.

## 0.42.2 · The grain sheds and the Healer trial

**Creator target.** Give a fresh Traveller a short fight that costs about a third of their Health, a nearby place to practise for the first 50–100 ranks and a reason to bring two companions to Moonpool before becoming a Healer.

**Linux, Godot 4.7.2.** Rebuilt 236 tiles without errors. Inspected the sheds, grey and brown rats, Sella’s directions and [Pip’s dialogue](art/penobay/pip_trial.jpg) at 1280 × 720 in the software renderer. The north beach survey now drew 13–14 hostile dens in three seeds, 3.5 per kilometre near town and 6.2–6.7 farther out. See the survey limits above.

| Fresh Traveller, 256 seeds each | Successful hits to kill | Mean swings | Mean Health lost | Hurt | Fell |
| --- | ---: | ---: | ---: | ---: | ---: |
| Grey mill rat | 2 | 2.18 | 26.7 | 244 | 0 |
| Brown vicious rat | 3 | 3.26 | 33.3 | 249 | 1 |

Each duel starts 5.5 m away on open grass. Keep pressing toward one target with the standard sword. No training, invincibility, healing or friends. Several simultaneous bites can be much worse.

A separate ledger simulation repeated three grey rats then one brown until rank 60 and brown alone thereafter. Training Fitness to 7, Renewal to 25 and Endurance to 48, renewing materials as soon as they ran out, reached 50 total ranks in 468 kills, 60 in 733 and 80 in 1,449. This counts rewards only. It excludes travel, rest, losses, debt and waiting for respawns. Judge whether the later stretch feels worthwhile or people prefer to leave earlier.

The trial test uses three sessions in one authoritative world. It checks an unearned pledge, a bystander at an open bridge, two people on one stone, a disconnect, a fallen helper, a distant pickup and a duplicate pickup. It walks the real crossing and hill in both directions, expires the session before reloading the stone and again after pledging. It places the party at the shore and the candidate back in town for the conversations. The separate shared client test stages a returning candidate.

```sh
godot --path game --headless -s tests/granary.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --path game --headless -s tests/moonstone.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --path game --headless -s tests/creatures.gd
```

**Mac playtest.** Start fresh with K off. Try drawing one rat from each yard and judge whether the brown coat gives enough warning. In shared play have three people make the whole trip together. Check that the spring answer is clear, that all three can cross, and that only the candidate can lift a stone. Try trading places before going home. Check frame pacing at the sheds and the island summit on the M1 Air.

## 0.43 · A living Pebblewick

**Change.** Day and night, residents who keep hours, varied conversation, optional AI answers, and a first pass on the look. [Status](project-status.md) · [Look review](look-review.md).

**Linux, Godot 4.7.2, isolated saves.** New suites, each 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/folk.gd` | The hour, every resident's day walked from midnight to midnight, stopping for travellers, no repeated line until all are used, and what the server sends |
| `tests/muse.gd` | AI questions against a pretend service on this computer: limits, refusals, bad keys, redirects, no names or keys sent or logged |
| `tests/outlook.gd` | Views open at a cliff after a pause and nowhere in the village, close on walking or fighting; the sky is within the camera's reach; no hour is too dark; no plants on roads, water or floors |

`sh tools/online.sh` now also asks a resident a question through a real client and server and checks that only the asker's own conversation is answered.

**Before and after.** Route, combat, traveler, hunt, replay, settlement, care, content, wire, workshop, teachers, chunking, identity, accounts, sharing, select, departure, danger, granary, creatures, lagoon, moonstone, raising, tavern, group, training, untraining, ways, character_studio, landscape, first_ranks, respawn, smooth, leaks, `life.sh`, `shared.sh` and `online.sh` pass on both. Three needed new expectations: chunking (version), workshop (a resident now blocks as a moving body) and lagoon (a longer snapshot).

**Already failing before this work, with exactly the same failures now:** `relief` (18), `walls` (5), `west` (222) and `expedition`. They describe the world before the Penobay Reach and should be updated or retired. `roles` and `characters` capture pictures and need a display.

**Measured.** Residents cost about 0.035 ms of each server step, 5.6 ms at worst when someone plans a walk. A village snapshot is 385 bytes. The meadow holds about 8,600 plants and takes at most 2.2 ms a frame while filling in. The green draws 170 batches, from 154.

**Renders inspected at 1280 × 720** (software renderer): the green, pier, shore, tavern inside and out, camp, cottages, malt yard and three viewpoints at morning, afternoon, sunset, night. Four faults were found this way and fixed: the sky was never drawn, tavern windows floated when its walls opened, near and far sea did not match, and flowers hid a rat.

**Still to play on Mac.** Frame rate at full screen on the green and the bluff. Residents walking past at normal speed. Whether talk on the green is pleasant or too much. Whether opening views feel like a reward. A real AI key was never used.

## 0.44 · Firelight and cliffs

**Change.** Moving fire that lights its surroundings, Vey's dressed cottage, and rock cliffs at the three viewpoints. [Status](project-status.md) · [Look review](look-review.md#done-in-044).

**Linux, Godot 4.7.2, isolated saves.** New suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/hearths.gd` | Torches burn only after dark and are lit one by one; campfires burn all day; one fire throws shadows, never two; no lamp stays behind after a jump. The brink stops a walker in three directions at each viewpoint. Both headlands and the smugglers' fire can be walked to. Nobody can stand where rock hides them from any of the three camera angles. Vey can be reached and the cottage is solid. |

**All passing on the final world:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), content, folk, muse, outlook, hearths, workshop, landscape, danger, chunking, tavern, ways, creatures, lagoon, leaks, wire, teachers, identity, accounts, sharing, select, departure, granary, moonstone, raising, group, training, untraining, character_studio, first_ranks, respawn, smooth, `life.sh`, `shared.sh` and `online.sh`.

Two suites have new expectations. Chunking has the new version. Folk now allows a path to shave a corner by up to one centimetre, because paths are tried every 12 cm and Vey's passed their loom 2 mm too close.

**Still failing as before:** `relief` (18), `walls` (5), `west` (220, was 222) and `expedition` (13, was 11). They describe the world before the Penobay Reach. `expedition` now survives its first leg, so it reaches two more checks that expect places from the old map. `roles` and `characters` need a display and were not run.

**Faults the checks found, now fixed.** A fence stood in the south road. The camera stayed partly raised while walking and fighting on the new bluffs. On part of one cove's beach the camera would have been inside the rock. The north cliff's headland was in plain sight but cut off by two metres of rock.

**Measured** at 1280 × 720 with the software renderer, so these are amounts drawn and not frame rates:

| Place | Day | Night |
| --- | --- | --- |
| Bram's fire | 103 draws | 204 |
| Vey's cottage, from the south | 124 | 218 |
| The green | 177 | 281 |
| Bluff, view open | 74 | 75 |

The night figures include shadows from the nearest fire. Setting `CASTS` to 0 in `lamps.gd` turns them off; beside one torch that saved 32 draws of 107.

**Renders inspected:** the cottage by day and night, camp, torches, green, tavern room, both coves from the beach, and the three viewpoints between morning and moonlight.

**Still to play on Mac.** Frame rate at full screen at night beside Bram's fire and on the green, and on the bluff. Whether the flicker is comfortable. How walking along the brink feels. Whether the thatch and white walls sit well beside the older cottages.

## 0.44.1 · Both lines of work together

**What was checked on Linux (Godot 4.7.2).** The 236-tile bake reports no problems. These pass on the joined version:

- the seven gameplay suites and `sh tools/life.sh`
- `mayors_house`, `folk`, `hearths`, `tavern`, `outlook`, `landscape`, `chunking`, `workshop`, `content`, `muse` and the other current suites
- `accounts`, `sharing`, `select`, `wire`, `sh tools/shared.sh` and `sh tools/online.sh`

Four suites for the old map still fail exactly as they did in 0.44: `relief` 18, `walls` 5, `west` 220 and `expedition` 13. `roles` and `characters` were not run.

**New checks.** `folk` now stands a traveller on each floor of the mayor's house with a resident at the same spot. The resident is in the way on the ground floor only, and can be spoken to from the street only.

**Pictures looked at.** The mayor's house from the lane and on its three floors, at noon, 16:00 and 21:30. These use a software renderer, so they show how it looks and not how fast it runs.

**Needs the Mac.** Frame rate at night in the hall and by the torch at the door. The 0.42.3 and 0.44 Mac checks still stand.

## 0.45 · Rivers, surf and tides

**Change.** Water that moves: currents solved from the real banks, breaking surf, a tide, floating boats, waders. The West Pier is rebuilt in timber. [Status](project-status.md) · [How it works](technical-architecture.md#045--rivers-surf-and-tides).

**Linux, Godot 4.7.2, isolated saves.** New suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/water.gd` | The client's sea and the shader use the same numbers. The solved shoreline agrees with the painted banks at 221,202 places, with none different. The Wend and the Aroo run downstream, quicker where they narrow. The tide is high at 3 and 15 and low at 9 and 21. Waves travel in and close up near the beach. Boats stay moored, ride the tide and never capsize. Waders stand knee-deep at the ford and dry on the causeway. The tide changes no ground and closes no beach. |
| the same, for the pier | Still water under it stands at −0.45 m at low tide and +0.12 m at high. The highest wave passes 1.05 m under the boards. The piles reach below the lowest water. The gangway has no steps. The landing can be stood on. Nobody can climb the sides from the beach. |

**All passing on the final world:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), water, content, folk, muse, outlook, hearths, mayors_house, tavern, workshop, landscape, danger, chunking, ways, creatures, lagoon, leaks, wire, teachers, identity, accounts, sharing, select, departure, granary, moonstone, raising, group, training, untraining, character_studio, first_ranks, respawn, smooth, `life.sh`, `shared.sh` and `online.sh`.

**Still failing as before:** `relief` (18), `walls` (5), `west` (220) and `expedition` (13). They describe the world before the Penobay Reach. `roles` and `characters` need a display and were not run.

**A fault in our own check, now fixed.** `shared.sh` failed at some times of day and not others, on 0.44.1 as well. Its travellers walk the pier in a straight line, and at certain hours of the world's day a villager stood in the middle of it. The villager now stands at the edge, and the check holds the world at noon.

**Measured** in the software renderer, so for comparison only. Against 0.44.1, a view full of river takes about 20% longer to draw and the open sea and the green 2 to 4% or less. The pier went from twelve pieces to two.

**Renders inspected:** the pier from four places at low and high tide, surf by day and at 22:00, both rivers, the ford, the ebb at the salt marsh, Moonpool, and the bluff at sunset. The rapids were first set too far out to be seen from the bank, and were moved.

**Needs the Mac.** Frame rate beside the Wend, on the pier at night by its lantern, and on the bluff. Whether the waves, the river and the tide move at a pace that feels right.

**The 100-minute day, added the same day.** One number in `clock.gd`; the version, protocol and tile check are unchanged, because the server tells clients the hour. Passing with it: the seven gameplay suites, folk (a whole longer day), hearths, water, muse, wire, chunking, outlook, `life.sh`, `shared.sh` and `online.sh`. The same real time each evening lands 9.6 world hours later than the evening before.

### Sound re-fitted to the Reach

**Change.** The client soundscape still described the town before 0.42. Pebblewick's bed, the surf, the hammer, the pier's creak and the mill rats' voice now follow the current map. [What was wrong and what changed](sound.md#what-was-verified-linux-godot-472).

**Linux, Godot 4.7.2.** From `game/`, `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s audio/trace.gd`: 13 failures before, 0 of 134 checks after. Route, combat, traveler, hunt, replay, settlement, respawn and `life.sh` passed before and after, with identical output from the six suites compared (all but traveler and `life.sh`). Care, water, folk and content passed after.

**After merging with 0.46, and again with 0.47.** The trace: 0 of 142 checks failed. Route, combat, traveler, hunt, replay, settlement, care, night, respawn, folk, content and `life.sh` passed both times, and satchel with 0.47. The merge also fixed the wind and birds that played inside the Wickless.

**Not run.** `shared.sh`, `online.sh` and the account suites: only the client's sound changed, and it removes itself on the server and in headless runs. Version, protocol, map and saves are unchanged.

**Needs the Mac.** All of it by ear: the [listening route](sound.md#mac-listening-route).

## 0.46 · Dark nights, the moon and a cave

**Change.** Dark nights, a moon with phases, a 100-minute day, a torch for either hand, a cave, and hands that close. [Status](project-status.md) · [How it works](technical-architecture.md#046--the-moon-dark-places-and-hands).

**Linux, Godot 4.7.2, isolated saves.** New suite, 0 failures:

| `tests/night.gd` | Checks |
| --- | --- |
| Moon | A day is 100 minutes and a cycle 28 days. Eight phases in order. Two machines agree. A full moon lights midnight and a new one doesn't; half moons light half the night each. |
| Nights | Darker the thinner the moon. The distance ends within 60 m at new moon and stays open at full. Noon is the same whatever the moon. |
| Torch | One torch, in one hand, or put away. The left stows a moonstone. The server decides, refuses anything else, and tells everyone which hand. |
| Saves | A lit torch is kept. A torch in both hands is refused. A 0.45 traveller loads and is given one. |
| Cave | Every chamber can be reached on foot. There is one way in and no gap in the rock. A third of a second under the arch nothing outside can be seen, and it is back on the way out. |
| Hands | Every body has closed hands, and no gap between wrist and sleeve. |

**All passing on the final world:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), night, landscape, chunking, content, wire, outlook, hearths, water, folk, danger, tavern, mayors_house, accounts, sharing, departure, identity, untraining, training, moonstone, granary, muse, ways, creatures, lagoon, raising, group, first_ranks, smooth, leaks, workshop, `life.sh`, `shared.sh` and `online.sh`. The seven, `life.sh`, `shared.sh` and `online.sh` also passed on 0.45.0 before the change. teachers and respawn passed before the last small change to the world, the removal of one torch, and were not run again. After `main` was merged in, the seven, night, select, folk, outlook, wire, hearths, water, muse and chunking passed again.

**Not run:** `relief`, `walls`, `west` and `expedition`, which already failed on 0.45, and `roles` and `characters`.

**A fault the suites caught.** The host's `import` command kept its own copy of the newest save version and would have refused every 0.46 traveller. The number now lives in one place, `archive.gd`.

**Expectations changed on purpose.** `outlook` allowed no hour to be dark; it now asks that of a full moon only. Saves are version 12, protocol 19, and a new satchel holds a torch.

**Measured.** Snapshots grow about 2% (8,915 to 9,119 bytes with 100 travellers in one place).

**Creator feedback during the work,** separate from the tests:
- The first torch grip was wrong: the hand was mangled and the wrist had a gap. Both fixed and shown again.
- Seeing the outside map from inside the cave was "a no go". The outside now goes black at the first step.
- A light at the mouth should be the light from outside, not a torch, and very subtle under a new moon. A standing torch on the path 12 m away was taken out too.

**Renders inspected:** the green at new and full moon and by day, a dark field with and without a torch, the lanes at dusk, the bluff at new and full moon, the mayor's house on a dark night, the cave from outside and inside with and without a torch, its mouth at noon, dusk, full and new moon, the satchel's hand sockets, and hands on every body. `tests/night_views.gd` makes them.

**Needs the Mac.** Frame rate with a torch in hand, above all in the cave. Whether the darkest night is too dark or not dark enough on a real screen. Whether **F** is a comfortable key while steering.

## 0.47 · A new interface

**Change.** One window with Character, Satchel, Ledger and Travelers pages, a limited satchel, setting goods down, larger packs, friends, a new conversation window, and Ommet the brain surgeon. [Status](project-status.md) · [How it works](technical-architecture.md#047--the-interface).

**Linux, Godot 4.7.2, isolated saves.** New suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/satchel.gd` | How spaces are counted. A full satchel tops up its stacks, leaves the rest on the ground and never blocks changing clothes. Nothing is charged when there is no room. Packs cost what they say and are never swapped for a smaller one. An overfull older save loads, loses nothing and can be sold down. Setting goods down, handing them to a second traveller, and limits on litter. Selling by number key and all at once. A torch takes no space and can always be put away. The pages, their buttons and their place on three screen sizes. |

Extended: `accounts` (the friends list survives a restart, stays private and never locks anyone out when damaged), `online` (friends and arrival notices over the real network, with hostile names), `select` (the Travelers page, typing in it, one window at a time), `content` (mistakes in bag data are named) and `wire` (what a client is told).

**All passing on the final code:** the seven headless suites (route, combat, traveler, hunt, replay, settlement, respawn), satchel, care, accounts, sharing, select, wire, training, teachers, untraining, content, identity, chat, chunking, first_ranks, folk, muse, outlook, hearths, mayors_house, tavern, workshop, landscape, danger, ways, creatures, lagoon, leaks, water, departure, granary, moonstone, raising, group, shared, smooth, character_studio, night, `life.sh`, `shared.sh` and `online.sh`. The seven suites and `life.sh` also passed before the change.

**Still failing as before:** `expedition` (13) and `audio/trace.gd` (13). Both describe the world before the Penobay Reach, and fail in the same places on the code from before this change. `relief`, `walls` and `west` were already failing and were not run.

**Renders inspected** at 1280 by 720 and 1280 by 800: every page, an overfull satchel, conversations with eleven residents, a permanent pledge, Ommet in the world and up close, and the credits. To repeat them on a display, from `game/`:

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --resolution 1280x720 -s tests/interface_views.gd -- client
```

**Changed while testing.** The first plan was twelve spaces with ten to a space. A simulation showed it would hardly ever fill, so it became [eight, with five to a space](decisions.md#how-soon-the-satchel-fills). Escape in a text box ended typing but kept the keyboard, so the next key was lost. It now lets go.

**Needs the Mac.** Whether text and icons read well on a Retina screen, dark clothes on dark sockets above all. Frame rate with the character page open. Whether eight spaces feels right. A friend arriving while you are busy.

## 0.48 · Growing over years

**Change.** New rank curves, one measure of standing, harder country farther out, credit for one's own part of a fight, and learning by helping. [Status](project-status.md) · [Numbers](economy.md#048--growing-over-years).

**Linux, Godot 4.7.2, isolated saves.** New suite `tests/balance.gd`, 0 failures. It fights real creatures with the real combat and server code:

| Part | Checks |
| --- | --- |
| Builds | For the same experience no build found is more than 1.35 times an even spread, and no sensible one falls under 0.6. |
| Growth | 100, 300, 1,000 and 3,000 ranks each matter and none outgrows the world. A young Healer holds their own alone. |
| Limits | No skill is ever finished. The heavy hilt never carries a whole fight. |
| Country | Each den is too much too soon and possible later, alone and in company. |
| Company | A Healer brings home groups that fail without one. |
| Landing | A Fighter's training reaches every creature. A wayfarer finds each harder than the last, and never hopeless. Nothing near home is harder. |
| Wayfarers | Never near a Fighter of the same ranks, and further from it with time. Their raising is worth more to a group than their blows. |
| Credit | One blow beside a veteran pays for one blow. Friends a little apart lose nothing. Two newcomers who bring something down themselves learn it all. |
| Raising | Teaches part of the creature's lesson, more for a harder blow, once it has fallen, and never more than one lesson of it. |
| No farming | Five minutes of bites and mending, repeated falls, waiting, and newcomers behind strong friends earn nothing extra. |
| Helping | Pays only a veteran who guards or mends a companion that shares with them, once per creature, and far less than hunting. |
| `-- years` | Projects a life of play. The two paths stay within a quarter of each other and are still learning after five years. |

Run it from `game/` with `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/balance.gd`. It takes about a minute, the projection a few. `-- alone` and `-- company` are its two halves, to run side by side.

**Small groups at the forest edge,** `tests/group.gd`:

| Group (40 seeds each) | against | won, nobody departed | won, someone departed | lost | raises | clean wins where both Fighters learned |
|---|---|---:|---:|---:|---:|---:|
| Two Fighters | the Holt hounds | 4 | 7 | 29 | 0 | 4 |
| Two Fighters | a plain mossback | 1 | 39 | 0 | 0 | 0 |
| Two Fighters and a Healer without Raising | the Holt hounds | 36 | 2 | 2 | 17 | 36 |
| Two Fighters and a Healer without Raising | a plain mossback | 5 | 35 | 0 | 0 | 0 |
| Two Fighters and a Healer with Raising | the Holt hounds | 37 | 1 | 2 | 18 | 37 |
| Two Fighters and a Healer with Raising | a plain mossback | 39 | 1 | 0 | 32 | 29 |
| Two Fighters and a Healer with Raising | the gloam hounds | 0 | 0 | 40 | 3 | 0 |

The last row is there to stay lost: the gloam hounds are for later. Two den markers have each other's names: `GloamHounds` holds Holt hounds and `HoltEast` holds gloam hounds. That was so before, and I left the map alone.

**All passing after joining 0.46, and again after joining 0.47:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), respawn, content, training, teachers, untraining, creatures, sharing, departure, raising, group, pace, balance, identity, wire, first_ranks, moonstone, danger, ways, accounts, select, lagoon, granary, folk, night, chunking, workshop, water, tavern, mayors_house, hearths, delivery, leaks, cost, server_cost, `life.sh`, `shared.sh` and `online.sh`.

`satchel` passes too.

**All of them again on 23 December,** after making dangerous creatures harder to hit. The first version failed `combat`, `replay`, `granary` and `group`, because it was too hard on beginners. The finished one passes all four with their expectations unchanged.

**And once more the same day,** after raising began to teach: the same suites and tools pass.

**A third time that day,** after Varn became the one who makes Fighters: the same suites and tools pass, and so does `muse`. `teachers` follows him from the first greeting: he stands near the font, introduces himself, has words for each path, takes nobody before ten ranks and by no way round, and Sella no longer makes Fighters nor he Healers. His words grow with a Fighter and he names Brunna exactly when she will teach them. `shared.sh` has one traveller join Varn while the other joins Sella. `muse` and `folk` check the words and the day.

**Looked at in real renders** (software drawing, not the Mac): Varn on the lane at play zoom, his conversations from first question to handshake, Brunna, and both hints.

**Still failing as on `main`:** `relief` (18), `walls` (5), `west` (223) and `expedition` (13). `west` was written for the retired map and says no resident can be reached; Brunna is one more resident for it to miscount. A walk with the real movement rules reaches her from the font in about 1,285 m. **Not run:** the other tests that need a display.

**Expectations changed on purpose.** Health, Balance and Spirit after a first lesson, a trained Healer's swing, how soon small rats stop teaching, Varn's condition, who can beat the forest, archive 13 and protocol 21.

**Needs the Mac.** Whether the first ranks still feel worth having, whether the farther dens feel like a next step, and whether helping a friend is fun.

## Getting up as a light

**Linux, Godot 4.7.2, isolated saves.** Two new suites, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/wisp.gd` | Three times a runner, and no faster for a client that sends more; over what stops a runner; 100 s of wild steering that never leaves known ground, the end of a lane and a corner; what the owner is sent and what others are; seventeen things it may not do; hearing; the depth of a fall at seven times; raised while far away; signing out and in; spoilt saves; prediction against the server, edges and all; down and up the hive; the way over the lagoon (below); ten lights among ten travellers. Then solo play with the friend, from X to standing again. |
| `sh tools/wisp.sh` | A server and two real clients. One falls 300 m off and drifts into town in 15 s, corrected by nothing as a rule (the check allows 2 cm), and by a step or more when a word comes late, as it does a walker. On a choked machine that has been metres. The other sees a light without a name, speaks to it and is heard, and is told nothing of what it says or shares. He raises her while she is in town. |

**Measured.** One of ten travellers together is sent 1,153 bytes; with ten lights among them 1,194. One of those lights is sent 1,255. A light costs the server about 10 to 60 microseconds a step (timings vary that much from run to run), and nothing when there is none.

**Also run after it, 0 failures:** route, combat, traveler, hunt, replay, settlement, respawn, care, raising, training, teachers, content, wire, weather, needs, ember, bar, leaks, chunking, tiles, accounts, sharing, select, departure, night, mayors_house, tavern, lighthouse, voyage, balance, group, walks, `life.sh`, `shared.sh`, `ember.sh` and `online.sh`. `online.sh` failed once at "Sella greets", at eight in the evening of the world, [as it may](#mending-after-the-fight), and passed at ten. `tests/hands.gd` fails "one datagram" as on `main`, and its time per tick by chance on both. Two checks changed with the rule: `raising.gd` now waits four hours for the deepest fall, and reads the depth across a restart.

**Hidden places, with spoilers.** A square is 32 m wide. Two of them reached from the shore over the water to the islet's beach, and three from the top of the southern cliff down into the cove. So both places are shut to a light whose owner has never stood in them. Checked for the islet from four places, the tips of the shore and half way over the rocks among them, by day and with the way open, and for the cove from the cliff: never there, nobody and nothing of it told, and never stuck. Whoever has been there drifts back at noon. **How they were found:** for every resident outside Pebblewick, each square near them was searched for ground more than 160 m away on foot. The two fords, the low-tide islet, the crack and the decks of the hive share nothing that isn't seen on foot from the same spot.

**The way to help.** Along a road with three corners the glow leads back the way they came and gets whoever follows it to town. The nearer of two is the brighter, one never visited has none. For somebody who has been everywhere, five ways are worked out in 36 seconds, 0.14 ms a tick, the nearest first.

**On top of 0.67.0:** all of the above again, balance and group included, with lagoon, moonstone, moonlight, folk, water, ways, satchel, system, display and `moon.sh`.

**Looked at in renders** (`tests/wisp_views.gd`): the thread, the edge of the mist, a town from both sides and coming home, by night and by day. **Not measured:** what the mist costs a Mac to draw, and how any of it feels.

## 0.68.1 · Only sand

**Change.** The two old stones on the lagoon's shore are gone: three markers in tile 7_31, their drawing in `lagoon_view.gd`, and Ula's line. One tile baked anew, tile check `b135a052c048`.

**A trap.** `sh tools/west.sh` is not the test of that name. Without a word after it, it draws the tiles it thinks are missing, 140 of them and in an older size, and the game no longer starts until they are deleted again. The test is `tests/west.gd`.

## 0.68 · Healers give of themselves

**Change.** Kindling, the slow return of Spirit, a new Healer's weaker hand, giving of oneself. Protocol 58, archive 18. [Numbers](economy.md#068--a-new-healer-begins-small) · [Status and route](project-status.md#068--healers-give-of-themselves--24-december)

| Run from `game/` | What it covers |
| --- | --- |
| `tests/kindling.gd` | Seventeen travellers saved by the 0.62 game itself (`saves_062.json`): focused, exhausted, half-finished, full ledger, finished and removed, untrained, veteran, in debt with a dark ember, back at sea, a Fighter, a Traveller. Each opens, every point is accounted for, what isn't training is as it was, it saves the same twice, and lessons go on. The same as archives 6 to 16. Ommet afterwards. Spoiled and forged records refused. How long Spirit takes at each lesson. The name changed in one place. Signing in from an old file on the server |
| `tests/giving.gd` | Nothing slides: pressing on, jostling, a dropped line, a wavering hand, the next friend, Spirit that came back, an old yes carried to somebody else. The price, the beats, the double beats, down to one and no further. Raising. Practice, a dark or stowed ember, other paths, Circle. What each client is told, over the wire and back. A client that flickers, floods or asks for what there isn't. That it teaches once. Signing out in the middle. The solo helper |
| `sh tools/ember.sh` | At its end, two real clients: one runs out, presses on for nothing, lets go, presses again and gives. The other is told so and feels it |
| `audio/trace.gd` | A heartbeat for each the server counts, for the two of them and nobody else, and no sound of being hurt |
| `tests/evenings.gd -- hounds never` | What a group does with a Healer who never gives |
| `tests/climb.gd -- Healer seed=1`, `-- Fighter seed=1`, `-- at=100 seed=1`, `-- lone at=150` | How somebody gets on who hunts alone and strikes for themselves, and what an hour brings alone and in a three. Prints numbers, passes no judgement. A minute and a half to two minutes each |

To take pictures: `tests/giving_views.gd`. To try it alone: hold an ember in solo play and press **Shift+F10**. It puts a badly hurt helper in front of you and empties your Spirit.

**Linux, Godot 4.7.2, isolated saves, 0 failures after joining 0.67:** the seven gameplay suites and life, care, raising, training, teachers, first ranks, untraining, ember, moonstone, moonlight, walks, content, wire, night, chunking, accounts, sharing, select, group, balance, hive, leaks, system, bar, giving, kindling, identity, departure, needs, guise, hair, folk, lagoon, water, ways, weather, archery, felling, forge, fishing, signs, mayors_house, tavern, delivery, danger, blows, new_stars, granary, hearths, atlas, landmarks, toll, satchel, lighthouse, pace, display, thunder, indoors, tiles, muse, splash and voyage. And `audio/trace.gd` and `online.sh`. *This page once named the hive's fights here too. What had run was `hive.gd`, which checks the hive and fights nobody. `hive_fights.gd` was run on 0.72.2, with and without what 0.68 to 0.72.1 changed for Healers alone: [no difference](economy.md#an-old-healer-alone).*

**Two that come and go.** `shared.sh` and `ember.sh` each ended once with the complaint about meshes and leaked textures that [clients without a screen](#the-way-over-the-lagoon-and-the-pool-on-the-hill) make, with every check passed. Then each ran clean four times, and six times on `main` without this. `moon.sh` failed so too, and with an error of its own: its server looked for Mara after she had left again. After joining 0.67.1 all four ran clean, `shared.sh`, `online.sh`, `ember.sh` and `moon.sh`, and so did 34 suites run again. `snow.sh` now and then finds a step of about .08 m put right in deep snow, on `main` as well, once in seven.

**Failing before and after, in the same words:** hands (three checks on its datagram, its time and its picture). Not run: walls, relief and expedition, known to fail. An earlier version of this page also named crowd and first_steps. They are no tests: one measures drawing and the other makes a film, both need a display, and here they only ran until they were stopped.

**Broken on purpose, to see that the tests notice:** a conversion that drops what is left over (80 failures), one that forgets the captain's count, and a yes that never goes stale.

**Older tests changed,** because their exact figures were the old rates: care, identity, training, teachers, group, balance, pace and the pair in peers.gd, whose Healer now has the hand of some lessons.

**The glow of mending in the dark,** at the creator's word: it mustn't make a torch unnecessary. Measured in renders of an open field with no moon, brightness of the picture from 0 to 255:

| | Nobody mends | Mending, gold | Giving, red | A torch |
| --- | ---: | ---: | ---: | ---: |
| Around the two of them, before | 12 | 109 | 66 | 64 |
| Around the two of them, now | 12 | 21 | 19 | 64 |
| The ground 1 to 1.5 m off | 13 | 13 | 13 | 80 |
| The ground 4 to 7 m off | 3 | 3 | 3 | 47 |

It never lit the ground, because it is laid over the picture. What was too bright was the glow itself. By day it is as before, and under a full moon about half. [Picture](art/healing/glow-in-the-dark.jpg): gold and red with no moon, red under a full moon, a torch with no moon. Beside the other light that can be carried it is just as faint. The dark ground looks lighter the longer one stands in it, whoever is mending, because the eye gets used to it. So compare pictures taken after the same time.

**Not tried:** on a Mac, by people, with headphones or speakers, three Healers giving to each other, long journeys.

## The way over the lagoon, and the pool on the hill

**Spoilers in this section.** What they are: [the way](teachers.md#the-way-over-the-lagoon), [the pool](teachers.md#the-pool-on-the-hill) · [How they work](technical-architecture.md#the-way-over-the-lagoon-and-the-pool-on-the-hill) · [Mac route](teachers.md#a-playtest-route-for-both)

**Change.** Rocks under the lagoon carry people over by moonlight, in place of the two stones for two people. The pool beyond gives light to whoever stands still in it at night. Version 0.64.0, protocol 57, archive as before. No tile was changed and nothing baked.

| Run | What it covers |
| --- | --- |
| `tests/lagoon.gd`, rewritten | A whole month by the minute: 20 nights of 28, never by day or under a new moon. One alone walks from a far stone over the water into the pool and back, every step steered, and a client foresees each of them exactly. At seven hours without enough moon nobody gets over. Home from Pip by day and under a new moon. Dawn half way over, signing out on the rocks and coming back at noon, two people and an ember on the old stones, clouds, creatures, forged messages, the one byte that is sent, the words, and what is drawn |
| `tests/moonstone.gd`, rewritten | Seren, Pip and the way make nobody anything |
| `tests/moonlight.gd` | 282 checks in 45 seconds. Every condition of the pool by itself: where, nine hours, ten ages of the moon, what is in each hand, standing still, alive, on that floor. Others’ torches and embers, two at once, midnight, again once it has worn off and not before, signing out and in, the server stopping, old saves and eleven spoilt ones, a client that asks for it, sends too much or fiddles with a torch, every byte that is sent, Pip’s one line, and the same rules solo |
| `sh tools/moon.sh` | A real server and two real clients. One walks over the water, up the hill and into the pool. The other spoils it with a torch, puts it out and sees all of it. Then the first signs out in the light and comes back with what was left. About two minutes. `NETEM="90 30 0.03"` for a bad line |
| `tests/moonlight_views.gd` | Takes the pictures |

**Measured on this Linux computer.** With twenty travellers in the town and nobody near, the pool takes one to two millionths of a second a tick. A traveller with the light costs two bytes in a snapshot, a waking pool one, nobody nothing. The lagoon costs one byte where it cost seven.

**Worked out from the weather itself.** The lagoon froze over on none of 1,008 days in three different winters, while a lake further north did on 34 to 49 days of each year.

**Results.** The seven suites and `life` pass, before and after. So do `lagoon`, `moonstone`, `night`, `care`, `content`, `wire`, `weather`, `teachers`, `training`, `needs`, `ember`, `leaks`, `chunking`, `folk`, `water`, `ways`, `tiles`, `identity`, `departure`, `untraining`, `raising`, `new_stars`, `satchel`, `bar`, `system`, `display`, `character_studio`, `landmarks`, `indoors`, `muse`, `accounts`, `sharing`, `select`, `moonlight`, `shared.sh`, `online.sh` and `moon.sh`. `shared.sh` fails when three other suites run beside it, because its two clients then need longer to start than it waits. Alone it passes. `hands` fails two checks. One, the size of a busy snapshot, fails on `main` in the same way. The other, the time a busy scene takes, passes or fails by chance on this computer: eight runs one after another gave anything from −306 to 1,089 millionths of a second, on `main` and on 0.62 as well as here.

**Expectations changed on purpose.** `folk` no longer has the news about the way over, and `water` finds the rocks where it found the bar.

**Looked at in real renders** (software drawing, not the Mac), by day, under a thin, a half and a full moon, and with none in the sky.

**Guessed:** how plain the rocks are, a minute of standing still, nine metres, and how strong the light is. **Not tested:** the frame rate. The ripples on the ground are the thing to watch, because they are worked out for each point of the screen near whoever has the light.

**Nothing was tried on a Mac** before it went to `main`.

**The first try on a Mac, 24 December.** The creator walked over and talked to Pip. In the pool nothing happened, though they knew the secret. The rules worked as written, but three things kept them from showing anything: an ember still in the hand, a place at the rim that was wet and didn’t count, and dusk that looks like night. Since then the whole water counts, it begins when it is really dark, it takes 40 seconds instead of 60, and with a light in the way the eggs come up part of the way and shrink back. `tests/moonlight.gd` checks each of those, and plays it once as a player does, with every step of the solo game: a Healer at the rim at half past eight, ember in hand, who puts it away with its key. At first the eggs came up to a third. In a render beside a torch that could hardly be seen, so it is two thirds.

**The second try, the same evening:** “I do see the stones glow, but my character certainly doesn’t.” The blue came after 34 seconds, when nothing had been new for a while. Now it begins after six and rises with the eggs. It was judged by pictures of real play, five seconds apart at play zoom ([them](art/moonlight/climbing.jpg), and `play` in `tests/moonlight_views.gd`): is there something new on the traveller in each? In the first round there wasn’t, because the blue was too weak to be seen, and passed the head at 35 seconds. Now it is stronger while it climbs, and reaches the head at the end. A halfling stands deeper in the water, and saw nothing on themselves for fifteen seconds; so it begins at the water, however tall somebody is.

**Joined to `main` on top of 0.63.0 and the bar,** with [where you have walked](#a-wisps-speed-and-where-you-have-walked): 28 runs of the way and the pool, then 13 with the walks as well, 0 failures on Linux.

**`moon.sh` may fail with "unimplemented base type" or "wrong RID"** although every line says Pass. It did so twice out of three times. Since 0.63 the ground's meshes are made on another core, and Godot's renderer for `--headless` doesn't allow two threads to make meshes at once. It concerns clients without a screen, which only tests are. The server builds no stream of tiles (`coast.gd`, `serving`), and its log was clean. The renderers that draw do allow it. [Mended since](#without-a-screen-one-thread).

## 0.71 · The wisp, whole

**Linux, Godot 4.7.2, isolated saves,** on top of 0.70.0: 75 suites, and life, shared, wisp, ember, moon, online and coach with real servers and clients. 0 failures, except: `hands` says "one datagram" as on `main`, and `shared.sh` stopped once with the renderer's own complaint about meshes and passed when run again. `tests/fishing.gd`, which takes a quarter of an hour, was last run on 0.68.1. `tests/west.gd` still expects the old map and fails on `main` in the same way (1,684 on 0.68.1, and one more for each of the 14 new dens). A Healer out of Spirit who raises with their own Health calls a light back like any other raise. Somebody's own moonlight goes out when they fall, none of it is on the body or on the light, and the cold goes on passing meanwhile. The pool's light stays with the body, and a light is told nothing of the pool. The shrines were looked at in renders at play zoom, by day, at dusk, at night, in deep snow and blurred.

**Not tried:** a Mac, people, the sound of the hum. **Not measured:** what a shrine costs a Mac to draw. It has about 22,000 triangles, the broken one 18,000, and is two draws.

![Mud close up, under the light of mending, and from play zoom](art/wisp/mud.jpg)

Barrow has no light of his own, and a light sees him lying there if he is near and on ground it knows.

## Wisps that cannot be caught

`tests/elusive.gd`, 0 failures: how often a blade and an arrow find one, that nothing but a wisp is `elusive`, that a missed arrow flies on, that none bites or is faster than a runner, where the dens are, which hum, and three Fighters hunting one den for a minute (`-- hunt=1050 ranks=500` for longer).

| Evenly spread ranks | Swings that hit before | now |
| ---: | ---: | ---: |
| 0 | 92% | 0.8% |
| 100 | 96% | 6.1% |
| 500 | 99% | 14.5% |
| 1,000 | 99% | 16.0% |

**Measured with stand-ins, so only roughly:** one of three chases and two cut it off. Over 17 minutes, half a night, they put out 3 at 100 ranks, none at 500 (they never got within reach) and 2 at 1,000. So it is luck and legwork more than ranks. At 4% that makes less than one wisplight in a night. Real players may be cleverer. The hunt paid the 100-rank Fighters 44 to 88 each and the others nothing, for whom a wisp has nothing left to teach.

The full round passed, and wisp, ember, life, the sound trace and the views with a display. `tests/cost.gd` stops at an old mistake of its own (it adds a dictionary to a list). **Guessed:** the curve, the drop and the number of lights. **Not tried on a Mac,** and nobody has listened to the hum.

## Going to ground

`tests/earth.gd`, in place of `departure.gd`, 0 failures: the price at five sizes of traveller, up to forty times; the star that goes out; what is said before; ten hours of play for somebody who learns nothing, and none for standing about; the debt before the lesson; touching a shrine, the nearest one, the default; spoilt and old saves; the server's asking and doing, from the body and from a light far off; mud for all to see, for not a byte; a raise that costs nothing; and solo play from E to standing up. hunt, life, ember, care and shared expected one press and the font, and were changed with the rule. The full round passed afterwards, on top of 0.67. **Guessed:** every number. **Not tried on a Mac.** Where the five shrines stand, that each is solid with room to come up before it, and what Hodge, Hob and Tarn say to whom were added with the shrines. The broken shrine and the reminders in town came after and are in the same suite; earth, content, wire, needs, folk, ember, teachers and mayor passed with them, the full round was not run again.

### Pip’s lesson, and a light of their own

**Spoilers.** [The lesson](teachers.md#pips-lesson) · [The light](teachers.md#a-light-of-their-own) · [How it works](technical-architecture.md#the-way-over-the-lagoon-and-the-pool-on-the-hill) · [Mac route](teachers.md#a-playtest-route-for-both)

**Change.** Pip teaches whoever has been in the pool. The tenth lesson puts a light of their own on the sixth place of the bar. It takes Spirit and leaves them cold for ten minutes. Version 0.70.0, protocol 60 and archive 19 on the branch `claude/lore-moon`, because an older game doesn’t know the lesson.

| Run | What it covers |
| --- | --- |
| `tests/moonlight.gd` | 840 checks now, in 100 seconds. **The lesson:** nothing of it before the pool, to a changed client either; anybody may take it; four at a time; each of nine ranks by itself; no line that hints at more. **The light:** nothing of it with nine ranks, there with ten; what it takes, to a tenth of a point; the cold, that it never adds up, passes only while they are here and is kept through signing out, falling and unpicking; by day, under the ground, on top of the pool’s, without Spirit; nonsense from a client; what ten people who all have it cost; the four in town; the bar and the key in solo play |
| `tests/bar.gd` | What was pushed off its place while nobody could see it takes the first free one on the day it is theirs, doesn’t push onto a full bar, and is remembered. Bars kept by 0.63 |
| `sh tools/moon.sh` | At its end the server gives one of the two real clients ten lessons. They light their own with the key, the other sees it and asks for one without getting it, and the first puts it out again |

**Measured.** Ten people who stand together and all have it make a snapshot of 1,102 bytes, and 1,082 without it. How much of a night each kind of traveller has light for was run through the game’s own rules: [the table](teachers.md#a-light-of-their-own). At a quarter of a point of Spirit a second in the cold, a Fighter with ten lessons had 39 % of a night. The aim is a third, so it is a fifth of a point.

**Results,** on the branch joined with 0.67.0 and the pool as it is since the creator’s first try. 0 failures in 56 runs: the seven suites and `life`, all those named [above](#the-way-over-the-lagoon-and-the-pool-on-the-hill), and `walks`, `splash`, `cast`, `mayor`, `tibb`, `haul`, `guise`, `archery`, `first_ranks`, `thunder` and `lighthouse`. `shared.sh`, `online.sh` and `moon.sh` ran one after another with nothing beside them. `group` and `hands` were last run before the joining with 0.64.0: `group` passed, and `hands` failed the two checks explained there.

**Joined with 0.68.0.** 60 runs, 0 failures: the seven suites and `life`, all the others named here, `giving`, `kindling`, `group`, `select`, and `moon.sh`, `ember.sh`, `shared.sh` and `online.sh` one after another. `hands` fails its two checks as before. `chunking`, `wire` and `select` ran again with protocol 60. After the joining of 0.68.1: `lagoon`, `moonstone`, `chunking`, `content`, `tiles`, `wire`, `night`, `moonlight`, `water`, `landmarks`, `route`, `combat`, `traveler`, `settlement`, `folk`, `moon.sh` and `shared.sh`, 0 failures.

- **Old saves** go through archive 18 first (`wardrobe.gd melt`) and then through this one. `kindling` checks that with saves of 0.62.
- **The night, measured again** with what a Healer can learn now. A Fighter with ten lessons has light for 30 to 34 % as before, since it is the cold that counts and not how fast Spirit comes back otherwise.
- **What shines on somebody** (`tests/moonlight.gd`, 840 checks). Until then mending hid the moonlight, and a check expected that. Now it demands both, in whatever order they come and go, giving of oneself as well, and a pale face beneath them.
- **Looked at in renders,** close by and at play zoom ([them](art/moonlight/both.jpg)). Simply added up, gold and blue were pink. With the blue made strong enough to hold its own, people looked painted, and nobody saw that a face was pale.

**Looked at in real renders** (software drawing, not the Mac): the light on the hill and in town with the interface about it, the pale Spirit bar, and the Abilities page with all eight things on it.

**Guessed:** ten minutes of cold, eight metres, and whether anybody wants to pay that. **Nothing was tried on a Mac.**

### The lagoon without a moon

**Spoilers.** [What it is](teachers.md#the-way-over-the-lagoon) · [How it works](technical-architecture.md#the-way-over-the-lagoon-and-the-pool-on-the-hill) · [Mac route](teachers.md#a-playtest-route-for-both), steps 1 and 6 of the light

**Change.** On a night without a way somebody’s own light shows the rocks, and carries them and whoever keeps close. Version 0.74.0, protocol 64, archive 21 as before.

| Run | What it covers |
| --- | --- |
| `tests/lagoon.gd` | At new moon: one over and back in their own light, each step foreseen exactly; just as far as it reaches, with ten lessons and with sixty; a friend led over and back; a friend who falls behind, goes back, or is fetched; the light going out half way, of itself, by hand and with whoever signs out; the pool’s light, a torch, the day and a client’s word, none of which do it; under a moon as before; Seren’s line; what is drawn. In 70 seconds |
| the same, for whoever falls out there | Under a moon they lie where they fell and a Healer walks out and raises them; when it sets they are on dry ground within half a minute, and a Healer reaches them from the shore or from behind; the same when a light goes out or is carried away; nobody who lies on land is moved. As a light: told of no way and no moonlight there, the thread leads to wherever the body is by now, back into it, and to ground from the shore and from the middle of the water. All of it solo as well |
| the same, over a delay | A friend 2.5 m behind and one at the very edge, at 0, 100 and 200 ms there and back: no correction at all |
| `tests/wisp.gd` | A light that sees somebody with a light of their own isn’t told that it is theirs |
| `sh tools/rocks.sh` | A real server and two real clients in a minute. One tries it alone, is led over, and goes home in the dark. Out on the rocks they were off by 0 and 2 cm, on a bad line (`NETEM="90 30 0.03"`) by 8 and 4 |

**Measured.** With nobody alight it takes the server less than a millionth of a second a tick, and with ten lights far away eight.

**Where it still flickers.** Whoever runs ahead, along the very edge of a friend’s light, is off by a step or two now and then. So is whoever pushes against the water at the moment it is lit.

**Results,** joined with 0.69.1. 54 suites, `life` among them, and `rocks.sh`, `moon.sh`, `shared.sh`, `ember.sh` and `online.sh`. All pass but `giving`, which expected two numbers where there are three now, was corrected and passes. **Joined with 0.70.0:** 51 suites, `coach`, `three`, `carriage` and `crowd` among them, and the same five with real connections. `shared.sh` failed once with “wrong RID”, the fault of clients without a screen that is described above, although every step passed; the second time it ran clean.

**Joined with 0.71.0 to 0.72.2,** when whoever falls could get up as a light. After 0.72.1 one full round: 84 suites clean, `life` and all named above among them, and `rocks.sh`, `wisp.sh`, `moon.sh`, `shared.sh`, `ember.sh`, `online.sh` and `coach.sh` one after another. After 0.72.2 only `coach` and `chunking` again. What fails does so on `main` without this as well: `hands` twice as before; `roofs` once and `creatures` four times since 0.71, because the big shrine isn’t in [roofs.gd](../game/world/roofs.gd) and the two kinds of wisp are too alike for the suite (both [pass since](#073--the-sea-chest)); `hive_fights` twice, because it gives the Queen only three tries: over a hundred fights four Fighters and a Healer of 600 ranks win a third, on 0.71.0 as on 0.72.2; `relief` and `expedition`, which expect the old map.

**Found by it, and mended.** The water first left the body just where the sand begins, and there a Healer’s hand didn’t reach it. And out on the rocks nobody could be mended or raised at all, moon or no moon, since 0.64.

**`wisp.sh` is too close to its limit, on `main` as well.** It allows a light to be put right by 66 cm once on the way, two steps. In 13 runs here it was 17 to 80 cm, four times over; in 11 on `main` without this 0 to 80, once over. That is a difference chance can make, and nothing of this change runs for a light on its way. In `tests/wisp.gd`, where no packet is late, both sides agree exactly.

**Looked at in a render** ([it](art/moonlight/led.jpg), software drawing, not the Mac). At first the rocks could be seen further off and not at their own feet, where the lit water outshone them. A body brought ashore lies on dry sand, its feet towards the water. **Nothing of it was tried on a Mac.**

### The house on the hill

**Spoilers.** [What it is, and the Mac route](teachers.md#the-house-on-the-hill)

**Change, on top of 0.84.1.** Two new props in one tile (7_31), smoke by the clock, and two questions for whoever has been in the pool. Version 0.85.0, protocol 76, archive 27 as before, tile check `8fb6ab7abb0b`.

| Run | What it covers |
| --- | --- |
| `tests/cabin.gd`, 9 seconds | Neither question is offered to a stranger, nor answered when a client asks all the same; both are to whoever has been in the pool; nobody else is asked. From 32 sides nobody walks into the house or over the boat, or sticks to them. There is a way all round it, and up to the pool as before. In none of the three views does it stand before the pool. Smoke at noon and at no other time, and nothing to do for it far off. In solo play the window shows the questions once they may be asked |
| `tests/cabin_views.gd` and `tests/weather_views.gd` | Looked at by day, at dusk, at night with somebody in the pool, coming up the hill, in the three views, in autumn and in 20 cm of snow (software drawing) |

**Results.** 106 suites clean, `life`, `lagoon`, `moonlight`, `roads`, `roofs`, `leaks` and `cabin` among them, and `rocks.sh`, `wisp.sh`, `moon.sh`, `shared.sh`, `ember.sh`, `online.sh`, `coach.sh` and `chest.sh` with real servers and clients, one after another. `smooth`, which measures even frames, failed once while other work ran beside it, and passed twice by itself. Three fail on `main` without this in just the same way: `crossings` once (the north wood, three tries), and `relief` and `walls`, which expect the old map. `expedition` and `west`, which do too, weren't run.

**Not tried on a Mac,** so nobody knows yet what it does to the frame rate there. The house has about 9,600 triangles, the boat 2,600, and the roof 304 tufts of grass. The [travel map](world-map.md) wasn't drawn again: a few metres of hill are fewer to walk on, and it would only show where to look.

## A wisp's speed, and where you have walked

**Can the land keep up with a wisp?** `tests/swift.gd` carries somebody through the whole solo game at a given speed and times each frame's own work. Linux, four cores, without drawing, 60 frames a second:

| Way | Speed | Tiles | Middle | 99 in 100 under | Longest | Over 33 ms |
| --- | --- | --- | --- | --- | --- | --- |
| Chum's Toll to Fort Rostock, 900 m | 19.5 m/s | 14 | 2.7 ms | 6.0 ms | 15 ms | 0 |
| The same, 350 m | 6.5 m/s | 6 | 2.6 ms | 4.6 ms | 17 ms | 0 |
| Pebblewick to the north farms, 661 m | 19.5 m/s | 9 | 3.0 ms | 5.8 ms | 62 ms | 1 |
| The same, 350 m | 6.5 m/s | 3 | 2.9 ms | 5.1 ms | 58 ms | 1 |
| To Cedarhearth, 483 m | 19.5 m/s | 6 | 3.2 ms | 5.8 ms | 11 ms | 0 |
| Past the hive's mouth, 404 m | 19.5 m/s | 6 | 3.0 ms | 5.5 ms | 127 ms | 1 |
| The same, 200 m | 6.5 m/s | 2 | 2.2 ms | 7.2 ms | 141 ms | 1 |

**So three times a runner's speed is no harder on it than a run.** The two hitches come at the same two places at either speed. The one in Pebblewick is not land being loaded: no tile was being made. The one by the hive's mouth comes while that tile is made. Neither is explained yet. `tests/tiles.gd` runs at 24 m/s and finds no tile late: `stream.gd` puts one down at once at 80 m if it has to. **Not measured:** the graphics driver's part, and anything on a Mac.

**Where you have walked** (`tests/walks.gd`, 0 failures): every square of three tiles ticked and only that one; four ways walked in the shared world, against the squares counted beside it; nothing for the fallen or for whoever stands; a changed client trying fourteen verbs, long texts and impossible steering; not in the view, the snapshot or the log; sixteen kinds of spoilt text, and old and spoilt saves that lose nothing else; a restart; solo play and a fresh traveller. Each save takes 0.02 to 0.13 ms longer for somebody who has been everywhere, 9,475 bytes in place of 588.

**Also run with it, 0 failures:** route, combat, traveler, hunt, replay, settlement, respawn, care, raising, training, teachers, content, wire, weather, needs, ember, bar, leaks, chunking, tiles, accounts, sharing, select, departure, voyage, `life.sh`, `shared.sh`, `online.sh` and `ember.sh`. All but voyage and the last three were run on `main` first as well. Nothing was tried on a Mac.

## Mending after the fight

balance.gd checks it under `afterwards`: eighteen ways to be mended or raised around one creature's fall, what each pays, and that old wounds are forgotten. evenings.gd measures and passes no judgement: `evening` for the first two hours of two Fighters and a Healer, `outing` for the same company at 20 to 400 ranks, `edge` and `hounds` for fights at the edge of what they can do.

    XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/evenings.gd -- evening

**Shut out.** training.gd signs 121 Healers out rested and in again (`rested`). On 0.62.0 twelve of them were refused.

**Linux, Godot 4.7.2, isolated saves, before and after, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), life, care, raising, training, teachers, first ranks, untraining, ember, moonstone, content, wire, night, chunking, accounts, sharing, select, group, balance, hive, leaks and system. `sh tools/shared.sh` after. **Not tried:** on a Mac, or by people.

**Joined to `main` on top of 0.63.0, 24 December.** 26 suites with 0 failures on Linux, among them the seven gameplay suites, life, shared, online, ember with two real clients, accounts, sharing, select and tiles.

**The list of baked tiles was renewed with it** (`world/baked/stamps.json`). 0.63 had changed a prop's script, `pieces/stand.gd`, without it, so a fresh start built 904 tiles again, only to arrive at the files it already had. Whoever changes a file that props are made of should start the game once and commit that list.

**When online.gd fails at "Sella greets",** look at the hour. Between about 17:30 and 21:30 in the world Ena may be standing at the font, on the way from the pier to Sella, and a conversation opens with whoever is nearest. The test then waits for the wrong person. It isn't the load on the machine, as was thought.

## 0.67 · Faces in the village

**Some spoilers in this section.**

**Change.** New looks for all residents and the ship's crew, Chum and Tibb in Pebblewick, Tolliver, and the supply road. The same protocol and archive, a new tile check. [Status and route](project-status.md#067--faces-in-the-village-chum-tibb-and-the-supply-road--24-december).

**New checks.** Run them from `game/` like the others.

| Run | What it covers |
| --- | --- |
| `tests/cast.gd` | Everybody has a look that can be made, no two share a face, no figure is stretched, and hats, hair and beards don't fight |
| `tests/mayor.gd` | Chum's day, from the hall to his keg and home. Sitting, the rod, the line and the float in the water. That he has things to say to his float by day, and others at night. Tarn meets whoever lands and says it once, but isn't called out of the tavern. The errand, there and back. Who the toll goes to |
| `tests/tibb.gd`, `tests/tibb_peers.gd` | Where he goes over days, that he is never in anybody's way, that nobody can speak to him, and that he only says what is true just then |

To take pictures: `tests/residents_views.gd` and `tests/tibb_views.gd`. [How somebody's look is written](data-files.md).

**Linux, Godot 4.7.2, isolated saves, with the bar and 0.63 in it, before 0.64 was joined:** 0 failures in 59 suites, among them the seven gameplay suites, life, online, shared play, accounts, sharing, select, bar, cast (2,740 checks), mayor, tibb, needs, lighthouse, ember, indoors, roads, toll, tiles and chunking.

**Again with 0.64 joined:** 0 failures in 59 suites, among them the seven gameplay suites, life, online, shared play, accounts, sharing, select, chunking, tiles, moonlight, walks, lagoon, lighthouse, tibb, mayor and cast, and `tools/moon.sh`. 

**And with 0.66 joined, as it went to `main`:** 0 failures in 37 suites, among them the seven gameplay suites, life, online, shared play, splash, tiles, chunking, cast, mayor and tibb. Nothing is left for the graphics driver at the hive's mouth, from 22 m before it to 12 m inside (`tools/firsts.sh mouth`). The real start, from Gawky to the cabin aboard ship, was looked at in a render.

**A start after pulling changed land.** A computer that had played before used to bake every changed tile again, although its bake came with it. Now it believes the one it was given, if what went into it and the bake itself are what `stamps.json` says. With the road's 29 tiles that is 7 s here instead of 14, of which every such start takes 7 anyway. A wrong bake is still found and made again.

**Three tests hung on chance and were mended.** Tarn's distance was measured after he had walked on. Now and then a crab stood in the way to the lighthouse. And Tibb had to be on the pier 2% of the time, where six runs gave 1.7 to 4.7%.

**`hands` fails twice, and does so on `main` (0d6b5f4b) too.** Ten people together no longer fit in one message: 1,400 bytes, where the test allows 1,350. The server copes, because works get only the room that is left and take turns. And eight busy works add 0.4 ms to a tick here, where the test allows 0.3. Run side by side, both versions took about the same.

**Looked at in renders** (software drawing): everybody at close range and most of them where they stand, Chum on the pier with Tibb and Tarn, Tolliver at the bar, and eleven places along the road.

**Not tried:** a Mac. How smoothly it runs there with 48 new figures, and how long the first import takes, nobody knows yet.

**The travel map was drawn again.** Its tool still called a function that 0.63 had renamed, and has been mended.

## The carrier's day

**On Linux, 24 December.** `tests/haul.gd`, 0 failures: four days of the world second by second without a jump, out one day and back the next, his stops within sight of Wenna, Mab and Tolliver, as many passengers in the evening as in the morning, and room for him and a cart 1.6 m wide and 3 m long at every metre of the way, both ways. Asking where he is takes some 2 to 6 microseconds. **Nobody can see him yet.**

## The supply road

**On Linux, 24 December,** on the branch, before it joins the residents' new looks. The world was built again from `tools/penobay`. Built without the change it gives the same tiles as before, except for harmless numbering in `7_20`, which was kept as it is on `main`. 951 tiles baked, no problems. The same 1,719 dens with the same creatures, four of them moved.

**0 failures** in roads (every road walked both ways, 190 minutes of walking), signs, toll, ways, landmarks, landscape, chunking, route, traveler, hunt, replay, settlement, combat, respawn, content, creatures, danger, wild, folk, hearths, muse, life, workshop, stride, weather, online and, run by itself, shared play (once).

**Again on top of 0.62.0,** the same evening: built and baked anew with the lighthouse, 951 tiles, no problems, tile check `d70f2497040b`. The same 1,718 dens as on `main`, and only the road's tiles differ from it. 0 failures in roads, chunking, landscape, landmarks, signs, toll, ways, route, traveler, content, folk, guise, voyage, hunt, replay, life, lighthouse, needs, ember, combat, settlement, creatures, danger, hearths, wild, weather, respawn, muse and online.

**A check of its own:** the solid parts of everything that stands within reach of the road were measured against its middle. From the last house of Pebblewick to the fort's gate only a torch at the halfway house, the toll's gateway, torches and bar stand within 6.5 m of it.

**Looked at in real renders** (software drawing): eleven places along it, before and after. **Not tried on a Mac.**

## 0.62 · The lighthouse, small needs and the ember

**Spoilers in this section.**

**Change.** The lighthouse, what people are missing, the coal, the lighting, and the ember in place of the moonstone. Protocol 56, archive 17. [Status and route](project-status.md#062--the-lighthouse-small-needs-and-the-ember--24-december).

**New checks.** Run them from `game/` like the others. **Spoilers in all of them.**

| Run | What it covers |
| --- | --- |
| `tests/lighthouse.gd` | Every floor and stair walked, up and down. The gallery’s view and steering. The lamp and the stars |
| `tests/needs.gd` | The lot over 400 days: eight a day, everybody’s turn, never the same thing twice running. Every place walked to from the font. Two travellers doing the same good turn. A client asking for what it may not have. Midnight, twice. Old and damaged saves. Every line short enough to read |
| `tests/ember.gd` | The coal from cold to awake. The lighting by two people who really walk it, a little late, and by one with the keeper. Straying, cloud, rain and night. A cold coal, no coal, two coals, the fallen and the gone. Old saves half way through the old trial. What a client is told |
| `tests/moonstone.gd`, rewritten | The two stones, the tide and Pip’s hill work, and make nobody anything |
| `sh tools/ember.sh` | A real server and two real clients: one stands in the light, the other holds the glass, each going only by what their own client is told. Then an ember that goes dark and is lit from another’s. About 80 seconds. `NETEM="90 30 0.03"` for a bad line |
| `tests/indoors.gd`, more of it | The five rooms of the tower are shut in like any house’s, and the gallery isn’t |

To take pictures: `tests/lighthouse_views.gd`, `tests/needs_views.gd` and `tests/ember_views.gd`.

**Measured.** Two people took 63 seconds to light a coal, walking with a delay of 0.4 s. On a fair day the glass was covered 24% of the time, for 90 s at the longest. Over the years the Sun reaches it in 67% of the usable hours.

**Linux, Godot 4.7.2, isolated saves, 0 failures at the end:** lighthouse, needs, ember, moonstone, the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), content, weather, care, raising, training, teachers, first ranks, untraining, lagoon, mayors_house, tavern, folk, night, new_stars, satchel, guise, wire, atlas, signs, landmarks, chunking, departure, identity, pace, outlook, leaks, workshop, accounts, sharing, select, chat, archery, system, voyage, delivery, facing, toll, ways, creatures, wild, danger, hive, group, balance, fishing, felling, forge, muse, landscape, blows, doorway, granary, stride, water, roads, hearths, hands, smooth, character_studio, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh` and `tools/snow.sh`. The seeded replay plays out as before.

**Failing before and after, in the same words:** walls, relief, expedition and west. They look for things in the land of before 0.42.

**Found by the suites and mended.** The keeper stood too near the bench to be walked up to from the north. Lost things took the places in the grass that are kept for creatures. The ember’s glow would have shown as a pale square in driving snow. The life test pressed **E** beside Orris and picked up what was lying there.

**The world was generated twice** from the same source and came out the same, but for `7_20`, whose parts are numbered differently each time.

**Joined to `main` on top of 0.61, 24 December.** 58 suites with 0 failures on Linux, among them the seven gameplay suites, life, shared, online, snow, group and balance, and after the last bake the 16 it touches once more. Two real clients lit the coal in 63 seconds with `sh tools/ember.sh`, on the branch also with 90 ms of delay, 30 ms of jitter and 3% of messages lost.

**New since the branch.** The tower's rooms are shut in like those of every other house, and the dark lifts on the last stair, where the sea opens up. The hall counts as under a roof, the gallery doesn't. The [travel map](world-map.md) is drawn again, with the lighthouse on it.

**Not tested.** Nobody has walked any of this with a mouse.

**Nothing tried on a Mac or on Windows.** Software drawing in 1280 × 720 needed 365 to 424 draws and 0.8 to 0.9 million triangles on the gallery facing the town. The hall of the tower needs 119 and 0.29 million, so the gallery is the place to watch the frame rate.

## 0.60 · Plash's mirror

**Change.** Colours, coats and markings chosen aboard ship, saved and seen by others. New head sizes, and level Halfling faces. Version 0.60.0, protocol 53, archive 16. [Status](project-status.md#060--plashs-mirror--24-december) · [How it works](looks.md).

**Linux, Godot 4.7.2, isolated saves,** on the merge with 0.58.1:

| Suite | Result |
| --- | --- |
| The seven core suites, `tools/life.sh` | Pass before and after. The seeded replay still matches 1440734 |
| `tests/guise.gd` (new) | Pass, 3,308 checks. What each people is offered, nonsense refused from clients and saves, saving, a hood, the bookmark aboard, what others receive, landing, head sizes, and a click on everything in the mirror |
| `tests/voyage.gd` | Pass. It now chooses at the mirror, and lands in a black coat with a white front |
| `tools/online.sh`, `tools/shared.sh`, shared, accounts, sharing, select, wire | Pass. The online client now asks for colours a Zo can't have, and gets none of them |
| content, chunking, night, departure, untraining, satchel, character_studio | Pass. Those that name the version, protocol or archive were brought up to date |

**Two faults the tests found, both fixed.** The server refused the first form of the message, so nobody could have landed online. After landing, the figure in the satchel stayed somebody else until the next start, in 0.58 too.

**Looked at in real renders** (software drawing, not the Mac): [the mirror](art/looks/mirror.jpg) for eight bodies, [every people](art/looks/people.jpg), [every pattern](art/looks/patterns.jpg), [every colour](art/looks/swatches.jpg), raised hoods on the Halflings, and everybody [on deck](art/looks/aboard.jpg) at both zooms.

**Failing before this work too:** `tests/cost.gd` stops on an error of its own.

**Not run:** the suites not named here, and exported Mac or Windows programs.

**New faces, on `claude/looks-faces-human-m`,** with the weather and the hair joined in. The seven core suites, life, online, shared, accounts, sharing, content, voyage, hair and guise (now 4,886 checks) pass with [five new Human men, ten Halflings and five Dwarf women](art/looks/faces/README.md). Guise now checks that each new face hangs on the right bones, replaces the old head, comes with hair, takes every hairstyle and every colour, fits under a hood, and comes off again. Looked at in real renders of the game's own figure: every side, running, swinging, hooded, at both zooms, and in the mirror. **Known flaw:** with her hood up, a wisp of hair shows through on one side of the Halfling woman's.

**Joined with the weather of 0.59, on Linux.** 0 failures in the seven core suites, life, online, shared, guise (3,378 checks), voyage, weather, accounts, sharing, select, wire, content, chunking, untraining, departure, night, character_studio, satchel, folk and blows. Looked at in renders: the three new men and five recoloured travellers in snow, by day and in a storm.

**Joined with the hair and crests, the finished Halflings, and the spring buds and lake rescue from `main`, on Linux.** 0 failures in the seven core suites, life, online, shared, guise (4,713 checks), hair (1,883), voyage, weather, accounts, sharing, select, wire, content, chunking, untraining, departure, night, character_studio, satchel, folk, blows, raising and group. After the last faces, which changed only art, guise, hair, voyage, traveler and content ran again. `tools/shared.sh` failed once, on one refused connection while four programs shared the machine, with every check in it passed. By itself it passes. Looked at in renders: the mirror for four bodies, ten Halflings from the front, and eight travellers with new hair by the font at two zooms.

**Joined with 0.59.1 from `main`, on Linux.** 0 failures in all of those again, and in `tests/stride.gd`. `main` had taken protocol 52, so this is 53. Plash stops a runner before she sits them down.

**Joined with the Dwarf women, ears that fit under a hood, and the thinning hair, on Linux.** 0 failures in all of those once more (guise 4,952 checks, hair 1,952, 100 pieces of at most 3,481 triangles). Looked at in renders: the five Dwarf women from the front, from behind and hooded, Halflings hooded, the thinning style on four men, and both Zo in the palest and darkest skins from six sides. **Seen and not mended yet:** torn-looking threads at the left of the Dwarf women's collar. The new Elves' ears are straighter than the painted ones, which lift toward the tip.

**Joined with the Human man's last two faces, on Linux.** 0 failures in the same 31 suites (guise 5,035 checks). Looked at in renders: both new men from the front, three-quarter, the side and behind.

**Skin that follows its colour, and cloth that doesn't.** Bare necks, chests and shoulders of both Zo and both Humans are marked as skin wherever they show, and cloth under lifted hair stays cloth ([every body in the palest and darkest skin](art/looks/hair/skins.jpg)). Joined with the first Human woman, the Zo men, both Elves, all five Human women, the Zo women, hair that goes over the ear instead of through it, and hair cut to the new heads' even skulls: 0 failures in the 31 suites (guise 5,915 checks, hair 2,202).

**Joined with the five Dwarf men, on Linux.** 0 failures in guise (6,145 checks), hair (2,213), traveler, voyage, route, combat, hunt, settlement, respawn, replay, life, content, select, accounts, sharing, online, shared, wire, departure, raising and stride. Looked at in renders: all five from the front, three-quarter, the side and behind, and the mirror with the painted face and with a new one. The beard row goes away when he is shaved. **Nothing tried on a Mac.**

**The women's hair, joined, on Linux.** 0 failures in guise (18,654 checks), hair, traveler, voyage, content, select, accounts, sharing, leaks, stride, life, combat, route, replay and online. Shared failed once on "authority patrols away from players", which fails by chance now and then, and passed when run again. Looked at in renders: all 25 new pieces on new faces from the front and behind, four women in the mirror, and ten under a helm and a hood. A second round mended blotches on fair hair drawn back tight, the ribbon, the comb and the silver leaves. After it the same suites and hunt, settlement and respawn were run again, with 0 failures, shared among them. Nothing on a Mac.

**The beards, second round, joined, on Linux.** Tight curls are new. Beards match the blackest hair, and the dark patch on the old Halfling's throat is gone. 0 failures in guise (10,988 checks), hair, traveler, voyage, content, select, accounts, sharing, leaks, life, online and shared. Looked at beside the hair on seven men, and in the mirror on three. Nothing on a Mac.

**The ten Frosk and their crowns, joined, on Linux.** 0 failures in guise (10,683 checks), hair (2,145), traveler, voyage, content, select, accounts, sharing, life, online and shared. Looked at in renders: all ten from the front, three-quarter and side, every crown on every woman, the mirror, Plash and Rill. A look saved with the old painted head, or sent by a client, comes back with the first new face. Not looked at: a whole passage played through with them. Nothing on a Mac.

**The beards, joined, on Linux.** 0 failures in guise (10,115 checks), hair (2,213), traveler, voyage, route, combat, hunt, settlement, respawn, replay, life, content, select, accounts, sharing, online, shared, leaks and stride. Looked at in renders: all fourteen on eleven faces, front and side, in the palest and darkest skin, on the move and in the mirror. *Seen, and mended in the second round:* a dark patch on an old Halfling's throat under side whiskers, and beards a little greyer than the blackest hair. Nothing on a Mac.

**A tenth number in every look, on Linux,** for what is worn in the hair. Nothing can be chosen there yet, and a look saved with nine still opens. 0 failures in guise, hair, content, voyage, online, shared, select, traveler, accounts, wire and replay.

**Mouths and brows, on Linux.** The black speck at the mouth's corners is now a soft brown shadow, seen only very close up, on the other forty-five faces. Gone with it is a thin orange line between the lips in dark skins. Brows no longer keep an edge of the old skin when a new one is chosen. 0 failures in online, guise, hair, traveler, voyage, content and select. Compared before and after in rendered close-ups: mouths on four faces in their own and in the darkest skin, brows on five.

**With the ten Minou, on Linux.** 0 failures in the same 34 suites. `shared` failed once with four suites running at a time: the players took 16 seconds to load and its server waits 17. Alone they took 9, and it passed. Then the mirror's single page for Minou: 0 failures in guise, voyage, hair and content. Seen in rendered stills: all ten from the front and turned, two in the mirror. **Nothing tried on a Mac.**

**With `main` (0.59.2) merged in, on Linux.** Version 0.60.0, protocol 54, archive 16. 0 failures in 34 suites: group, respawn, online, shared, hunt, voyage, life, content, combat, traveler, stride, guise, raising, replay, select, sharing, route, settlement, departure, accounts, wire, hair, chunking, indoors, roofs, thunder, mayors_house, weather, system, night, outlook, character_studio, leaks and untraining. Then the Dwarf men's third round: 0 failures again in guise, hair, traveler, voyage, content and online. **Nothing tried on a Mac.**

**0.60.2, the painted faces out of the mirror, on Linux.** Before `main`'s 0.60.1 was joined, 0 failures: guise (18,785 checks), voyage, hair, chunking, traveler, content, combat, route, hunt, stride, settlement, respawn, replay, life, accounts, sharing, select, online, leaks, wire, raising, group and shared. Then with it joined, 0 failures in 26 suites, `new_stars` and `weather` among them. Shared failed three times in six and passed the other three: twice at "two travelers ready", when a player was not ready in time with other suites running, and once at "authority patrols away from players" (below). `main` without this change also failed once in two at "two travelers ready". Looked at: the mirror for a Dwarf man, Human man and woman, and Minou woman, and every small picture of hair.

**The Dwarf men's second round, on Linux.** 0 failures in the same suites and in group: guise (6,161 checks), hair (2,213), traveler, voyage, route, combat, hunt, settlement, respawn, replay, life, content, select, accounts, sharing, online, shared, wire, departure, raising, group and stride. Looked at in renders: all five from the front and three-quarter, Dour from the side, behind and in the mirror. Known: a dark speck at the corners of the mouth, very close up, softened for the Dwarf men in the third round and for the other forty-five faces after that. Left: a small torn corner of trim at the widest swing. **Nothing tried on a Mac.**

**What a new face costs, measured on Linux only.** The first new face put on a body took 21 to 39 ms, and changing to another 4 to 6 ms, on the bodies tried. (Changing took 13 ms for an Elf until the mended piece of cloak was kept between faces.) That is processor time in this container, not a frame rate. With a new face a Dwarf woman has 21,500 to 23,100 triangles (20,838 as painted), a Human man 21,300 to 23,300 (20,031), and a Halfling fewer than before: 15,000 to 16,500 (about 19,400). One face adds about 0.6 MB to the download, so five for each of nine bodies come to roughly 27 MB. **For the Mac:** is there a hitch the first time a face is picked, or when a stranger with one walks into view?

**One check in `tests/shared.gd` fails by chance,** here and on `main` alike: "authority patrols away from players". If the den lands somewhere hemmed in, the creature can't stray 3 metres in the ten seconds the check allows. That was 2 of 368 fresh worlds here and 1 of 231 on `main`. Run it again if you see it.

**Another in `tests/online.gd` fails now and then:** "Sella greets", and the two checks after it. Seen once in five runs and twice in seven, on two branches, with other suites running. 20 more runs, up to seven at a time, all passed: the traveller reached her each time after about 1,405 of the 1,800 steps allowed. So the cause is not known. It might be too little time, or a creature near enough to stop a conversation. The test now prints where the traveller stood when it fails.

**Needs the Mac.** Whether the mirror opens without a pause, how long hair moves, the frame rate with many recoloured travellers, how the colours look on its screen, and dragging the glass with a trackpad.

## 0.59.1 · Keep running

**Change.** No key ends a run, on the client or the server. Version 0.59.1, protocol 52. [Status](project-status.md#0591--keep-running--24-december) · [How it works](technical-architecture.md#0591--hands-and-feet).

**New suite,** `tests/stride.gd` (101 checks, 15 s, isolated storage as below). With the old behaviour put back, 29 of them fail.

| Part | What it checks |
| --- | --- |
| In the scene | Pages, Esc, torch, bow, camera, picking up, setting down and talking all leave a runner at full speed on the same line. A conversation closes between 6 and 6.2 m off. A click stops you and keeps it open. The pointer on the satchel holds the course, over the map it steers. Resting, the System window and leaving the game's window still stop you |
| Aboard | The same for E, Esc, a click and walking off |
| On the server | Gathering, setting down and speaking never slow a runner. A rest is not undone by steering sent before it |
| Changing places | At a run past somebody standing, walking the same way, coming the other way, and pressed up against them. Whoever pressed P covers over 3.1 m in the next half second, and the other keeps their exact velocity |
| What a client sees | With six ticks of delay each way and one packet in nine lost, the swap is the only correction and is never seen as a step back |

**One old check was changed on purpose.** `tests/route.gd` said that **V** stops you. It now says that it doesn't.

**A fault found by the new suite and mended.** Online, E at the font while running: with a single steering message still queued, the rest was cancelled at once and healed nothing. The untouched copy did the same.

**This was built on 0.58.1 while 0.59 was being finished,** so “before” means 0.58.1, and “after” this change on top of it. The two were then merged.

**Linux, Godot 4.7.2, isolated saves, 0 failures before and after:** route, combat, traveler, hunt, settlement, replay, respawn, system, atlas, archery, voyage, care, shared, satchel, folk, toll, landmarks, delivery, teachers, muse, accounts, sharing, select, chat, wire, smooth, granary, group, raising, felling, forge, `tools/life.sh`, `tools/shared.sh` and `tools/online.sh`. The seeded replay still matches. **After only, 0 failures:** content, chunking, draw, and `tools/shared.sh` over a poor link (`NETEM="40 10 0.01"`).

**Failing before and after:** one speed limit in `tests/hands.gd`. Works in sight should add under 0.3 ms a tick. On this machine they add 0.57 ms before and 0.44 ms after, run alone. Everything else in it passes.

**Run again on the merged 0.59.1, 0 failures:** stride, all of the suites named above, 0.59's weather, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh` and `tools/snow.sh`. `tests/hands.gd` was not run again. When spring buds and the lake rescue reached `main` the same day, they were merged too, and these ran once more, 0 failures: stride, the seven gameplay suites, system, atlas, archery, voyage, care, chunking, wire, select, accounts, sharing, weather, satchel, content, landmarks, delivery, shared, smooth and all four `tools/` runs.

**`tools/shared.sh` can fail on a message that isn't the game's.** Over a poor link every check passed in all 5 runs, but 2 of them exited 1, on “1 RID allocations of type … DummyMesh” (or DummyTexture) “were leaked at exit”. The 0.59 on `main` did not show it in 4 runs. The cause is in Godot's stand-in renderer for `--headless`: making meshes and textures while a tile loads in the background loses a few. A small script doing only that, on the 0.59 from `main`, lost some in 5 of 5 runs, and in 0 of 5 with nothing loading in the background. [Mended since](#without-a-screen-one-thread), so a run that fails now has a reason.

**Load matters.** `shared.sh`, `online.sh` and `smooth.gd` each failed at least once here when other suites ran beside them, on the untouched copy too. Run one at a time, they pass.

**Not run:** fishing (it ran out of time on the untouched copy), relief, walls, west and expedition.

**Needs the Mac.** How all of it feels. The tests move the pointer in straight lines. Nobody has yet sorted a satchel at a run with a real mouse or trackpad, or run past a real friend. [Route](project-status.md#0591--keep-running--24-december).

## 0.59 · Seasons and weather

**Change.** Calendar, turning sky, weather, snow, ice, trodden paths, torches in rain, cloud shadows. Protocol 51. [Status](project-status.md#059--seasons-weather-and-the-turning-sky--24-december)

**New checks.**

| Run | What it covers |
| --- | --- |
| `tests/weather.gd`, from `game/` as the others | **Sky:** the pole stands still, 15° an hour, about 1° a night, a figure a month, exactly back after 1, 3 and 40 years, all twelve upright at midnight on their first night. **Climate:** twelve winters in three worlds; no snow south of the bridge or in summer, snow for three quarters of winter or more at Crosswind, Talon Bend and Keg Lake never bearing. **Walking:** deeper is slower, slides, shut slopes, ice, paths. **Thaw:** brought ashore from 108 places on Talon Bend and Keg Lake, up to 278 m, always to mainland that can be stood on, and nobody has a nearer one; asleep or awake, on the ice or on an island walked to over it; nobody is moved off Moonpool's island. **Sharing:** a client holds the server's bytes exactly, and bad bytes change nothing. Shader and world use the same numbers |
| `sh tools/snow.sh` | A real server and two real clients in winter. One treads a path and the other has it. In snow and over ice, clients were put right by about 1 cm, and by 3.4 cm once. Run it by itself: on a crowded computer steps are skipped, and each costs 7 cm on ice, or 11 on grass |
| `sh tools/online.sh`, extended | Two players are told the same weather byte for byte. It follows from the number on the server's disk, survives a restart, and that number is never sent. A client that sends weather changes nothing |

**Measured over 18 winters.** Days of snow at Cedarhearth: 17 to 97, in 3 to 11 spells. At Crosswind: 94 to 162. Lakes that bear at Crosswind: 24 to 50 days, 1.7 to 3.5 real ones. Winters had 5 to 25 storms, summers 8 to 21 spells of rain.

**Nobody gets stuck.** On a 3 m grid over the snow country that can be walked today, about a million cells, every place that can be reached in deep snow can also be left. About 35 steep cells can't be climbed to. Measured with the woods of 0.58.1.

**Linux, Godot 4.7.2, isolated saves.** 0 failures in the seven gameplay suites, `weather`, accounts, sharing, select, respawn, wire, night, water, pace, landmarks, content, chunking, system, lagoon, leaks, ways, wild, creatures, folk, roads, toll, archery, blows, care, balance, danger, departure, doorway, facing, hands, felling, forge, fishing, voyage, tavern, teachers, training, untraining, moonstone, muse, granary, group, hearths, hive, hive_fights, identity, landscape, mayors_house, outlook, raising, satchel, signs, smooth, delivery, fauna_art, workshop and `audio/trace.gd`, and in `sh tools/life.sh`, `sh tools/shared.sh`, `sh tools/online.sh` and `sh tools/snow.sh`. The seeded replay plays out as before.

All of that was run again after 0.58.1 was merged in.

**Buds and the thaw, later on 24 December.** 0 failures in the seven gameplay suites, `weather`, landmarks, chunking, system, lagoon, ways, respawn, night, water, outlook, voyage, wild, creatures, landscape, accounts, sharing, select, leaks, wire, felling, forge and moonstone, and in `sh tools/life.sh`, `sh tools/shared.sh`, `sh tools/online.sh` and `sh tools/snow.sh`. The seeded replay plays out as before; it caught a rescue that moved whoever asked for a free place, since put right. The last changes to the rescue were followed by a shorter run: the seven, `weather`, ways, hive, lagoon, accounts and wire. Spring was looked at in real renders at four woods, and spruce and pine in midwinter, which keep every needle.

**The warning and its price, later still.** `tests/weather.gd` now plays a whole winter by the northern lakes and checks each thaw second by second: groans 250 s before, cracks 75 s before, never without a thaw after. It walks ashore from the first groan (147 m, bare ice and 40 cm of snow), runs from the cracks, stays on the ice, stays on an island, and checks what each costs. The same through a server's own world. `audio/trace.gd` hears the groans, cracks and the end; `-- ice` runs only that part. Two faults found this way: a bank under 20 cm of snow or more could be too slippery to leave the lake by, and a rescue could choose a shore that was still ice. 0 failures in `weather`, the seven gameplay suites, chunking, landmarks, accounts, sharing, wire, ways, lagoon, hive, water, night, voyage, leaks, system, blows, moonstone, outlook, wild, creatures and respawn, and in `sh tools/life.sh`, `sh tools/shared.sh`, `sh tools/online.sh` and `sh tools/snow.sh`. The replay plays out as before. Run again after 0.59.1 and 0.59.2 were merged in, with their own `stride`, `indoors`, `roofs` and `thunder`. The panel and the ice were seen in a real render. Nobody has heard the new sounds.

**Seen twice.** `sh tools/snow.sh` ended in an error though every check passed: `Parameter "t" is null`, and later `Initializing already initialized RID`, from the stand-in renderer that Godot uses without a screen, as a tile's ground was loaded. That code is unchanged, and the game with a screen doesn't use that renderer. [Mended since](#without-a-screen-one-thread).

**Failing as on `main`, with the same lines:** `relief` (18), `walls` (5), `west` (1,682) and `expedition` (9). They describe retired maps.

**Cost.** In this container's software renderer, snow adds about 9% to a frame at Cedarhearth and 64 draw calls, and a storm 2 to 5% more. That says little about an M1 Air.

**Looked at in renders** (software drawing): autumn and bare woods, rain in town, snow at Cedarhearth and the logging camp, a snowstorm, cloud shadows, a frozen Talon Bend, a torch in rain and in snow, one line of prints and a trodden path, campfires and the lake shore in storms, the sky at midnight and two hours later, the W panel. To make more, run `tests/weather_views.gd`; its first lines say how.

**The first twelve figures taken out, later on 24 December.** [Why](decisions.md#24-december--clan-lords-own-work-taken-out). On Linux with Godot 4.7.2 and isolated saves, 0 failures before and after in the seven gameplay suites, `weather`, content, `sh tools/life.sh` and `sh tools/online.sh`, and after only in wire, outlook, night, system, leaks, chunking, `sh tools/shared.sh` and `sh tools/snow.sh`. The sky at the first midnight of winter and two hours later was drawn before and after and compared: only the figures and their lines are gone, and every other star is where it was. The solo panel lists *Month 1* to *Month 12*. `tests/weather.gd` now also accepts a month without a figure. **Nothing tried on a Mac.**

**Twelve figures of our own, and stars that stay put, still 24 December.** [What changed](technical-architecture.md#059--seasons-and-weather). On Linux with Godot 4.7.2 and isolated saves, 0 failures before and after in the seven gameplay suites, `weather`, content, night and `sh tools/life.sh`, and after only in system, voyage, outlook, chunking, leaks, wire, `sh tools/shared.sh`, `sh tools/online.sh` and `sh tools/snow.sh`. The seeded replay plays out as before.

- **The old faults were real.** Between a new and a full moon the shader dropped about four in ten stars, whatever their brightness, and it chose them by a sum that graphics chips round differently.
- **New checks in `tests/weather.gd`.** The numbers behind every star add up to one known sum. The stars are spread evenly, and none stands on a figure's own star. The drawing has nothing in it that could switch a star off at once. Dusk, dawn and the moon never change the sky by more than 3% in a minute of the world. Every figure keeps inside its box. The server's own words for the weather name no month.
- **Measured on renders** (software drawing, 1280 × 720). Every bright star at midnight that was still in the picture an hour and a half later stood where the turning sky should have put it, to about a sixth of a pixel, and so did those in the same patch of sky under a full moon. None was missing. Over five patches there were 396 ordinary stars to count, and 434 in the old sky.
- **All twelve were looked at** at midnight on their first night. Every name fits in the W panel.

**Spoiler: the new star, 0.60.1.** `tests/new_stars.gd` is new (run it like the others): two nights and gone from any hour of departing, in the usual view for a while in every month at its start, middle and end, 300 at once, the same for two clients, a restart, damaged files and bad messages, and no word said to anybody. `sh tools/online.sh` now starts with stars in the sky and checks that two travellers are told the same ones, that one still to come isn't told, and that all survive a restart. After it, 0 failures in that and `weather`, the seven gameplay suites, content, night, system, voyage, outlook, chunking, leaks, wire, departure, care, raising, accounts, sharing, select, `sh tools/life.sh`, `sh tools/online.sh`, `sh tools/shared.sh` and `sh tools/snow.sh`. To render some, give `tests/weather_views.gd` `new=50`.

**Brought to `main` on top of 0.60, 24 December.** Run again there, on Linux: 0 failures in `new_stars`, `weather`, the seven gameplay suites, content, night, thunder, system, voyage, outlook, chunking, leaks, wire, departure, care, raising, accounts, sharing, select, `sh tools/life.sh`, `sh tools/online.sh`, `sh tools/shared.sh` and `sh tools/snow.sh`. The first midnight of winter with one new star, and a flash of lightning under the stars, were drawn and looked at.

**Nothing tried on a Mac or on Windows.**

**Needs the Mac.** The frame rate in a snowstorm and in a snowy settlement. How snow, ice and paths feel. Every new sound: none has been heard. The night sky on a real screen.

## Inside, the outside is hidden

**Change.** From inside a tavern, the mayor's house or the Marigold nothing outside is seen, and daylight falls in at the windows. A sunset before bed aboard, and newcomers land at the world's own hour. [Status](project-status.md#inside-the-outside-is-hidden--24-december) · [How it works](workshop.md#indoors).

### Puddles and summer thunder (0.59.2)

**Linux, Godot 4.7.2, isolated saves, with *Keep running* from `main` merged in.** Version 0.59.2, protocol 53, tile check still `d7baca502e52`.

| Suite | Result |
| --- | --- |
| `tests/thunder.gd` (new) | Pass. In 40 made-up summers 265 of 581 storms had thunder, about ten world hours each, and no other season had any. Two people together see the same strikes. No two flashes are within 5.5 seconds, and each brightens once and fades once. The sound comes when it has had time to. Switched off, it thunders and never flashes. None in a cellar, under rock or at sea. Puddles are drawn and stepped in by the same sums, none lie under a roof, and nobody is slowed |
| The seven gameplay suites, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh`, `tools/snow.sh`, accounts, sharing, select, chat, group, draw, smooth, stride | Pass |
| weather, roofs, indoors, voyage, system, tavern, mayors_house, night, hearths, folk, chunking, content, landscape, water, leaks, outlook, care, doorway, facing, blows, wire, workshop, training, teachers, untraining, creatures, wild, pace, archery, departure, forge, landmarks, lagoon, felling, danger, delivery, signs, identity, raising, satchel, balance, ways, roads, toll, moonstone, muse, granary, hive, hive_fights, fauna_art, hands | Pass |

Before the merge two failed once on a busy machine: `hands` on a limit in microseconds, and one check in `tools/online.sh` that waits for a villager's answer. Both passed when run again.

With thunder let into every season, left out of the message, let into the cellar, strikes let closer together, the switch ignored, roofs ignored and one number of the puddles changed on one side only, the new suite fails on each.

**Cost on this Linux container,** drawing in software at 1280 × 720, before and now: the farm road in a storm 887 and 887 ms, the village green in a storm 1,132 and 1,131, and on a clear day 1,105 and 1,093. One more draw call when it is wet.

**Looked at in real renders** (software drawing): the farm road and the village green in rain, half dry, nearly dry, in sun and by moonlight. Lightning by day and night outdoors, in the tavern, the mayor's study and the cellar. The puddles took four tries: none at all, tar, too white in the sun, then this. The first flash turned midnight into noon and is now less than half as strong.

**The sounds have only been measured,** not heard: length, loudness, and that enough of the thunder lies above 100 hertz for a laptop's speakers.

**Needs the Mac.** How thunder and splashes sound, how a flash feels in motion, and the frame rate in a thunderstorm on the farm road.

### Snow and rain stop at a roof (0.59.2)

**Linux, Godot 4.7.2, isolated saves, with 0.59.0 merged in.** The branch then called itself 0.59.1, protocol 52, tile check `d7baca502e52`. A rebake changed 23 of 951 tiles, each with a roof on it.

| Suite | Result |
| --- | --- |
| `tests/roofs.gd` (new) | Pass. Dry in all three taverns, a tent, a stall, the gazebo, the mill and the Wickless, and wet a step outside. No wading, prints or doused torch under any. The ground, the snow on things and what falls are told the same boxes. Every prop with room to stand under it is listed or excused |
| The seven gameplay suites, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh`, `tools/snow.sh`, accounts, sharing, select, chat, group, draw, smooth | Pass |
| indoors, voyage, weather, tavern, mayors_house, night, hearths, folk, leaks, outlook, care, chunking, landscape, content, doorway, facing, blows, workshop, system, wire, water, archery, training, teachers, untraining, creatures, wild, pace, landmarks, lagoon, ways, roads, toll, balance, danger, departure, hands, felling, forge, fishing, moonstone, muse, granary, hive, hive_fights, identity, raising, satchel, signs, delivery, fauna_art | Pass |

With the rule taken out of walking and torches, the snow's own list left empty and one prop unlisted, 10 checks fail in the roofs suite.

**After `main` moved on** (spring buds and the lake rescue), it was merged in and these ran again and passed: the seven gameplay suites, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh`, `tools/snow.sh`, weather, roofs, indoors, voyage, workshop, group, accounts, sharing, chunking, content, night, landscape, teachers, wire, tavern and mayors_house.

**Still failing as on `main`:** `relief` (18), `walls` (5), `west` (1,682) and `expedition` (9).

**A real client and a real server,** again on the merged code: held at 22:30 in a winter storm, and moved on by seven hours. The newcomer woke to the server's hour both times, and in the storm to the same fall of snow.

**Cost on this Linux container,** drawing in software at 1280 × 720, 0.59.0 and now: Cedarhearth's street in a snowstorm 1,057 and 1,107 ms, the logging camp 906 and 908, the gazebo in rain 1,135 and 1,088, and on a clear day 1,189 and 1,140. Draw calls differ by one at most. The differences are noise.

**Looked at in real renders** (software drawing): tents, a stall, the sawmill, a watchtower and the Cedarhearth tavern inside, in the doorway, in the street and behind, all in a storm over 30 cm of snow. Pebblewick's tavern and gazebo, the smithy, the lumber mill, the thatched cottage, the archery shelter, a blockhouse and the mouth of the Wickless in summer rain. A stone arch had a neat bare square under it, and was taken off the list. [Before and after](art/indoors/roofs.jpg).

**Needs the Mac.** How the edge of the dry ground looks in motion, and the frame rate in a snowstorm beside the logging camp.

### The mayor's house and the Marigold

**Linux, Godot 4.7.2, isolated saves, on 0.58.1.** The runs of the trial after its merge serve as the "before".

| Suite | Result |
| --- | --- |
| route, combat, traveler, hunt, replay, settlement, respawn, tavern, mayors_house, night, hearths, folk, leaks, outlook, care, chunking, landscape, doorway, content, workshop, facing, blows, group, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh`, accounts, sharing | Pass before and after |
| system, wire, water, select, chat | Pass after |
| `tests/indoors.gd` | Pass, with the mayor's house added: the hall closes in as the tavern does, nothing opens on the stairs or in the cellar, each floor has only its own windows, the cellar none, and the garden is put away and brought back |
| `tests/voyage.gd` | Pass, with the crossing added: no sea from below, the dark lifts by degrees up the stair, the day passes in the hold, the sunset is found from any view, ends by itself or by **E** or **Esc**, and gives everything back. Lanterns at night. No line promises an hour of landing |
| smooth | Failed once, with one held frame, while other tests kept all four cores busy. It measures real frame timing. Passed twice by itself |

With seven of these rules broken on purpose in a copy, 14 checks fail in the voyage suite and 7 in the indoors one.

**A real client and a real server,** three crossings from bunk to pier: the server's clock held at 22:30, moved on by seven hours, and left alone. The newcomer woke to the server's hour each time, within the seconds that had passed.

**Cost on this Linux container,** drawing in software at 1280 × 720, before and after:

| Where | Draw calls | Median frame, ms |
| --- | --- | --- |
| Mayor's hall | 147, 68 | 2,084, 2,089 |
| Cellar | 151, 72 | 2,086, 1,978 |
| Study | 151, 76 | 2,187, 2,220 |
| The mess aboard | 210, 213 | 2,209, 2,266 |
| On deck | 87, 95 | 2,042, 1,910 |
| At the sunset | new, 169 | new, 1,377 |

Fewer draws come from putting away what stands outside. The times say little here: almost all of each is spent filling the screen in software.

**Looked at in real renders** (software drawing, not the Mac): all three floors of the mayor's house by day and two of them at night, on both stairs and at the door, cabin, mess, barber's and hold, the companion stair step by step, the deck by day, at dusk and at 1:00 in port, the sunset at five moments and from all three views, and the films linked from the status page.

**Found on the way and fixed.**
- The ship's deck lanterns never lit. The code asked for a value the light does not have.
- A strip of grass showed over the top of the cellar's far walls.
- Half way up the companion stair a dim room cut straight to a deck in the sun. Both sides of the change are now dark but for the traveller.

**Needs the Mac.** The [route](project-status.md#inside-the-outside-is-hidden--24-december). Sound was only checked for being asked for, never heard.

### The taverns, first

**Linux, Godot 4.7.2, isolated saves.**

| Suite | Result |
| --- | --- |
| route, combat, traveler, hunt, replay, settlement, respawn, tavern, mayors_house, night, hearths, folk, leaks, outlook, `tools/life.sh`, `tools/shared.sh` | Pass before and after |
| `tests/indoors.gd` (new) | Pass. The dark only closes in on the way in, never by more than 6% in a frame at a full run, and holds still for whoever stands in the doorway. Nothing is hidden behind or beside the house. People in the street are hidden, those on the doorstep are not, and nobody talks through a wall. The day outside is unchanged after leaving. With the rule broken on purpose, 16 checks fail |
| care, chunking, landscape, doorway, voyage, content, workshop, smooth, facing, group | Pass after |
| `tools/online.sh`, accounts, sharing | Pass after |

The table above is from 0.58.0. After merging 0.58.1 from `main`, all of these suites and `tests/blows.gd` ran again and passed.

**Not run by themselves:** select and chat, which need a server started for them, and the remaining suites. Nothing in networking, accounts or storage changed.

**Cost on this Linux container,** drawing in software at 1280 × 720, median frame before and after: street 1,423 and 1,347 ms, doorway 1,275 and 1,276 ms, inside 1,313 and 1,308 ms. Draw calls differ by three at most. The differences are noise. The curtain reads the depth of the whole screen, as the cave's does, and a real graphics chip may feel that where this one doesn't.

**Looked at in real renders** (software drawing, not the Mac), at play zoom: noon, 9, 14, 16 and 19:12, full and new moon, all three views, the closest and widest zoom, a torch in hand, eight steps through the south door, all three taverns, and [a film of walking in and out](art/indoors/walk.mp4).

**Found on the way.** At Cedarhearth and Fort Rostock the tavern stands level with the ground, so grass covers its floorboards. It did before this change too. Fixed in 0.59.2.

**Needs the Mac.** Whether it feels cosy or cramped, whether running through blinks, and the frame rate in the doorway and inside.

## 0.58.1 · Woods without a ruler

**Change.** Woods cross the border of the 0.42 land instead of ending on it, and three speeches name the right key for the map. Version 0.58.1, protocol 50, tile check `b6f69e722c06`. [Status](project-status.md#0581--woods-without-a-ruler--24-december) · [How it works](technical-architecture.md#048--the-open-frontier).

**The generator was checked first.** On unchanged source it gave back all 934 tiles but `7_20`, which differs only in how its parts are numbered and was left as committed. After the change 119 tiles differ, and in the baked ones only trunks and stones do: ground, heights, dens and residents are identical. 8,482 things were added and 3,506 taken out, all of those on the frontier's side.

**Obstacles within 48 m of each line,** from the game's own collision, shore left out:

| East 2688, west side / east side | Before | After |
| --- | --- | --- |
| Row 9 (north 1728) | 13 / 74 | 147 / 141 |
| Row 10 | 8 / 148 | 77 / 32 |
| Row 11 | 10 / 60 | 94 / 88 |
| Row 15 (north 2880) | 13 / 95 | 15 / 46 |
| Row 16 | 11 / 109 | 111 / 154 |
| Row 17 | 12 / 201 | 67 / 106 |
| Row 18 | 12 / 166 | 127 / 160 |
| Row 19 | 9 / 100 | 78 / 94 |
| Row 20 | 5 / 70 | 64 / 35 |
| Row 22 (north 4224) | 14 / 77 | 73 / 21 |
| Row 23 | 8 / 127 | 161 / 110 |
| Row 24 | 1 / 61 | 106 / 99 |

| North 1728, south side / north side | Before | After |
| --- | --- | --- |
| Column 6 (east 1152) | 148 / 10 | 29 / 12 |
| Column 7 | 101 / 9 | 19 / 13 |
| Column 8 | 123 / 16 | 163 / 112 |
| Column 9 | 142 / 17 | 188 / 216 |
| Column 10 | 175 / 12 | 190 / 174 |
| Column 11 | 196 / 8 | 159 / 106 |
| Column 12 | 142 / 28 | 70 / 155 |
| Column 13 | 189 / 5 | 156 / 142 |

The other borders of that land, at north 5184, east 2112 and north 6528, had no wall of trees. Their thinner heather and single trees are blended too.

**Linux, Godot 4.7.2, isolated saves, 0 failures before and after:** route, combat, traveler, hunt, replay, settlement, respawn, content, chunking, roads, signs, wild, creatures, landmarks, landscape, atlas, `tools/life.sh`, `tools/shared.sh` and `tools/online.sh`. The seeded replay still matches. **After only, 0 failures:** accounts, sharing, select, wire, ways, water, night, outlook, folk, system, voyage and leaks. `reach.py` finds all 1,772 markers within reach. A traveller saved on any of 3,450 trunks near the border woke within 2.3 m of it. `relief`, `walls`, `west` and `expedition` were already failing and were not run.

**Looked at in real renders** (software drawing, not the Mac), before and after: 15 places at play zoom along both lines and [both lines from above](art/forest-edges.jpg).

**Cost at play zoom, zoom 22, noon, software renderer.** Draws and thousands of primitives:

| Place | Before | After |
| --- | ---: | ---: |
| In the southern wood, unchanged, (2980, 1540) | 168 · 846 | 168 · 846 |
| On the south line, (2420, 1730) | 111 · 425 | 161 · 570 |
| On the south line, (1720, 1732) | 104 · 329 | 152 · 625 |
| New wood by the South Road, (2620, 2100) | 84 · 224 | 158 · 534 |
| Where the lines meet, (2700, 1780) | 94 · 284 | 143 · 622 |
| The plainest place on the east line, (2688, 3300) | 103 · 507 | 122 · 392 |
| New spruce, east of North Farms, (2686, 4540) | 90 · 255 | 131 · 332 |
| On the south line, now a meadow, (1240, 1722) | 102 · 384 | 83 · 226 |
| Middle of all 22 views | 104 · 407 | 140 · 552 |

The heaviest view is the same one as before and costs the same. New wood costs what the wood beside it already did.

**Needs the Mac.** Frame rate at the busiest places above, and whether the edges look natural to the creator. [Route](project-status.md#0581--woods-without-a-ruler--24-december).

## Blows that land

**Change.** A sound, drops and a flinch when a blade lands, voices for four creatures, and the ship's sound fault. Clients only. [Status](project-status.md#blows-that-land--23-december) · [Sound measurements](sound.md#what-was-verified-linux-godot-472).

**Linux, Godot 4.7.2, isolated saves.**

| Suite | Result |
| --- | --- |
| route, combat, traveler, hunt, replay, care, creatures, archery, system, `tools/life.sh` | Pass before and after. The seeded replay still matches 1440734, so no fight plays out differently |
| `tests/blows.gd` (new) | Pass. A blow is seen and heard when the blade gets there, a miss draws nothing, each kind has its colour, the largest creatures count at full reach, arrows are blunt, a friend's blow counts online, and marks fade and stay within their limits. It fails with the old sound code put back |
| `tests/voyage.gd` | Pass, now with sound on through the whole rat hunt |
| `audio/trace.gd` | 16 failures before, none after |
| `tools/shared.sh` | Pass. Both clients see the Fighter's blow land |
| fauna_art, hive, muse, respawn, wild | Pass |

**Not run:** `tools/online.sh`, accounts, sharing, select, wire and the rest. Nothing in networking, accounts or storage changed.

**Cost on this Linux container.** 1 µs a frame when nothing is bleeding. With every drop and mark in use, 0.33 ms median and 0.50 ms at the 95th percentile.

**Looked at in real renders** (software drawing, not the Mac), at play zoom: a boar struck and killed, a wolf killed, a rat in the ship's hold.

**Needs the Mac.** Nobody has heard these sounds. They were chosen by description and measured. Whether a hit feels like a hit, whether the blood is too much, and the frame rate in a crowded fight.

## 0.58 · The passage

`tests/voyage.gd` plays the whole crossing by steering, as a player would: both washrooms, every people, the barber, the captain, five rats, sleep, port, changing sex and people there, and the gangway. It also checks every shut door, all three floors, that leaving partway and coming back works, and that each room keeps its open floor.

| Open floor, m² | First build | Now |
| --- | --- | --- |
| Cabin | 4 | 20 |
| Each washroom | 5 | 15 |
| Lobby | 13 | 39 |
| Mess | 51 | 102 |
| Barber | 10 | 22 |
| Passage forward | 15 | 95 |
| Stores, now the hold | 22 | 264 |
| Deck | 128 | 309 |

**Linux results.** Godot 4.7.2, all with no failures: the seven core suites, `sh tools/life.sh`, `sh tools/shared.sh`, `sh tools/online.sh`, voyage, accounts, sharing, select, wire, system, identity, departure, content, delivery, satchel, teachers, training, untraining, creatures, wild, balance, care, danger, night, group, raising, ways, workshop, chunking, water, landscape, signs, atlas, landmarks, lagoon, granary, mayors_house, tavern, toll, muse, folk, hands, hearths, forge, felling, fishing, hive, hive_fights, pace and leaks. Tests that name the version, protocol, archive or the old human were brought up to date. The online client still reports the known shutdown warnings. `hands` has a limit of 0.3 ms that both this version and 0.56 miss now and then when the machine is busy. `crowd` needs a display and was not measured.

**Again on the merge with the archery yard of 0.57,** no failures in the seven core suites, `life.sh`, `shared.sh`, `online.sh`, archery, voyage, night, hands, content, chunking, select, wire, accounts, sharing, delivery, satchel, system, identity, departure, teachers, training, untraining, creatures, wild, atlas, landmarks, signs, tavern, care, danger, group, folk, raising, ways, balance, hive, toll and muse. Fishing, felling and the forge were last run just before it. The bow was looked at in a painted traveller's hands, at rest, running and drawn. Sailing in again puts it away. Before going to `main`, the same online suite passed against a packed server, a packed client sailed, and a packed server opened a world last saved by 0.56: its travelers loaded, and `cloak`, `sail` and `backup` worked. The packs ran on the Linux editor binary, not as exported Mac or Windows programs.

**Renders inspected** (software drawing, not the Mac), at play zoom: each room, both stairs, the hold with rats in it, the deck at sea and in port, the gangway, the sleep picture, and the conversations.

**Two faults found by looking and testing, both from painted figures becoming real bodies, both fixed.** The soldiers' helmets sat behind the painted heads. A painted traveller kept the sword in the same hand as a fishing rod, axe or hammer and did not raise the arm. `tests/hands.gd` now looks for the blade itself.

**Failing before this work too,** and not touched: relief, walls, west and expedition.

**Mac check.** The [route](project-status.md#058--the-passage-to-pebblewick--23-december). Frame rate on deck and in the mess, steering indoors, and going through doorways are what a Linux machine can't judge.

## 0.57 · The archery yard

**Change.** Straw targets and a fletcher in the Fighter's Yard, a practice bow that anybody may borrow, the bow online, and a bolder ring round what would be hit. Version 0.57.0, protocol 48. [Status](project-status.md) · [How it works](technical-architecture.md#057--the-bow-online) · [Decisions](decisions.md#057--the-archery-yard).

**Linux, Godot 4.7.2, isolated saves.**

| Suite | What is new in it |
| --- | --- |
| `tests/archery.gd` | 199 checks, from 117. Every target can be hit from the open ground beside Linnet and is missed by a shot that falls short or goes wide. A creature in front of the straw is met first. Nineteen practice arrows take nothing off a creature and it still comes; the twentieth makes one blow. Travellers, Fighters and Healers are all lent the bow. It shares the hands with a torch and a moonstone. On the server: no loan no bow, a lost packet loses no shot, a lowered bow keeps its arrow, a link gone quiet lowers it, and claiming a full draw or hammering the button gains nothing. A blunt arrow never draws a creature off somebody else. A client's own guess agrees with the server through delay and loss. |
| `tools/shared.sh` | Two real clients and a server. Mara borrows a bow, draws it and hits the farthest target, by the server's word. Thorn sees it drawn and sees it hit the same target. After a restart the loan is remembered. |
| `wire`, `chunking` | The owner's view holds one more number, the pace of the draw. Protocol 48. |

**All passing on the finished change:** the seven gameplay suites (route, combat, traveler, hunt, settlement, replay, respawn), `life.sh`, `shared.sh`, `online.sh`, accounts, sharing, select, chat, wire, archery, balance, content, training, teachers, untraining, first_ranks, outlook, system, landmarks, danger, care, satchel, moonstone, creatures, wild, facing, forge, folk, workshop, chunking, delivery, smooth, group, roads, signs, hearths, night, doorway, landscape, felling, fishing, granary, hands, hive, hive_fights, leaks, draw, identity, lagoon, mayors_house, muse, pace, raising, tavern, toll, water, ways, departure, atlas and fauna_art. The same seven, `life.sh`, `shared.sh`, `online.sh` and select also passed just before it.

**Failing as before:** `relief` (18), `walls` (5) and `expedition` (9), the same on an untouched copy, and `west`, which now counts one more resident it can't walk to, as it does for everybody: it expects a map of 19 by 19 tiles.

**A poor connection.** `shared.sh` also passes through 40 ms of delay, 10 ms of jitter and 1% loss (`NETEM="40 10 0.01"`).

**A fault found and mended on the way.** The targets first shared their shapes through a static variable, which kept every script alive when the game closed. `shared.sh` caught it. Each target makes its own now.

**Looked at in renders:** the yard, the pale ring and the orange one by day and at night, the ring round a bristleback on grass, the arrow in the straw, somebody else drawing and shooting, Linnet's conversation, the Keys page and the F9 list. The first ring was too thin to see on bare earth at play zoom, so it was made bolder. To make most of them again, run `tests/archery_views.gd`.

**Still for the Mac:** how it feels online, the sounds, and whether somebody new finds out what to do from Linnet alone.

## 0.56 · A bow to try

**Change.** A solo trial of a bow, turning on the spot, and longer notice distances for some creatures. The version, protocol and tile check are unchanged. [Status](project-status.md) · [How it works](technical-architecture.md#056--a-bow-to-try) · [Decisions](decisions.md#056--a-bow-to-try).

**Linux, Godot 4.7.2, isolated saves.** One new suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/archery.gd` | A runner stops dead, turns from the cursor and runs on after. Empty hands only turn. The arrow comes down where the line said. The pull is measured from the traveller wherever the button went down, with the view level or lifted. The line grows all the way in the time it should, flicking the cursor away does not draw the bow, and Aim draws it sooner. Too soon, winded or out of arrows, nothing flies. Never more than 9 metres. Something solid stops it. Two arrows are one blow. A kill counts as the sword's does. Every sort of creature that is struck answers. No server or client encounter has a bow, and nothing of it is kept with the traveller. The mouse, Space, Q, Esc and R in the real scene, and the whole of a chase: running with the cursor ahead, stopping, shooting behind and running on. |

**Before the change,** on an untouched copy: route, combat, traveler, hunt, settlement, replay, respawn, `life.sh`, balance, creatures, content, wild, system, danger, facing, hive and ways passed.

**All passing after it:** those, with care, satchel, moonstone, night, landmarks, training, hands, hive_fights, select, `shared.sh` and `online.sh`.

**Two checks were changed on purpose.** `combat` looked for a bristleback waking at 6 metres, and now looks at 8.5. In `replay` the trace that uses today's notice distance has a new digest; the two older traces are identical. The new code with the old creature numbers gives all three old digests, so fighting with a sword is unchanged.

**`tests/west.gd` fails, and did before this change,** with the same failures on an untouched copy but for one count inside one message. It expects 361 tiles and finds 9.

**Roads.** `tests/danger.gd` runs four roads without fighting. One more den notices you on the way to Moonpool and one more in South Farms. Bites on the way come to about what they did.

**Looked at in renders:** the line, the marked creature, an arrow in flight, the bow carried, running and drawn, the grey line and the Keys page. To make the pictures again, run `tests/archery_views.gd`.

**First playtest on the Mac, 23 December: "feels GREAT!"** With two requests: strength measured from the character, and a draw time that training shortens. [What changed](project-status.md).

**Checked after that change:** route, combat, traveler, hunt, settlement, replay, respawn, `life.sh`, archery (now 117 checks), balance, content, training, teachers, outlook, system, danger, care, satchel, moonstone, creatures, wild, facing, forge, select, `shared.sh` and `online.sh` pass. All but creatures, wild, facing, danger, care, satchel, moonstone, forge, system, select, `shared.sh` and `online.sh` were also run just before it. Putting the two old faults back makes three of the new checks fail, as they should.

**A mistake in the first round, put right.** A headless window has no cursor: it always answers from the top left corner. The chase check therefore ran with the cursor there, and not ahead of the runner as this page implied. It now uses a cursor the test moves (`cursor` in [coast.gd](../game/coast.gd)), and passes.

**Still for the Mac:** the length of the draw, whether ranges can be learned, and the view levelling out on a hilltop.

## 0.66 · Gawky and the bar

**Change.** A loading screen, a start that looks over only what has changed, and the hive's shaders made ready behind the bar. Protocol 57, archive 17 and the tile check are those of 0.64. [Status](project-status.md#066--gawky-and-the-bar--24-december) · [How it works](technical-architecture.md#066--the-loading-screen).

**Linux, Godot 4.7.2, isolated saves.** One new suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/splash.gd` | The version in words, the engine's own picture and ground, and no edge round it. The bar only goes forward, with and without a look at every file. A real world built behind it: solo play waits, nothing is drawn too soon, and afterwards everything moves, at full size. Work that never ends is given up. One letter changed, a file added and a file gone are each a change. What is prepared for the hive has a shader, once each. |

**Run on the final code, 0 failures:** replay, system, hunt, route, combat, guise, settlement, workshop, traveler, display, identity, indoors, doorway, night, voyage, thunder, accounts, weather, sharing, hive, leaks, respawn, lagoon, roofs, water, outlook, hearths, lighthouse, smooth, moonstone, needs, departure, landmarks, ember, tavern, mayors_house, atlas, signs, wild, tiles, creatures, group, chunking and select, display with real windows, and `life.sh`, `shared.sh`, `online.sh`, `ember.sh` and `snow.sh`. The title Frog Lord came after them, and was looked at in renders of both screens. `tests/relief.gd` and `tests/west.gd` test the old map and failed before this as well.

**Joined with 0.64.0 (the bar on 1 to 6, the lagoon and the hill) and run again:** all of these, with bar, satchel, archery, moonlight, walks, wire, folk and `moon.sh`, 0 failures in the end, and the way into the hive measured again by both doors. Two scripts with real clients failed once beside other programs and passed alone: `snow.sh`, where one client was put right by 8 cm in deep snow and 1 cm is usual, and `moon.sh`, which says itself that it wants the computer to itself.

**Mistakes still stop the world.** In a copy of the game with everything in order and remembered: a comma missing from `creatures.json`, and a den with a creature that doesn't exist. Each was told of at two starts running, and the mended file went straight through.

**Found by running it.** The first draft waited for a frame to be drawn. When the window can't be seen none is, so it stood still, and the world behind it stayed held after it gave up. Both are mended.

**The hive, for the first time.** What the driver still has to make on the way in, from a fresh start with nothing remembered, 4 cores, drawing in software. The Mac is several times faster: there the mouth took 2 seconds. `sh tools/firsts.sh mouth` measures it, with `bare` for before.

| Metres from the line | Before, at the mouth | After | Before, at the crack | After |
| --- | --- | --- | --- | --- |
| -22 | 4 programs, 2.0 s | 0, 0.01 s | 4 programs, 2.1 s | 0 |
| -9 | 17 programs, 1.4 s | 0, 0.6 s | 0 | 0 |
| -5 | 24 programs, 3.8 s | 0, 0.04 s | 0, 0.3 s | 0, 0.06 s |
| -1 | 11 programs, 4.4 s | 0, 0.1 s | 0 | 0 |
| 1 | 15 programs, 2.3 s | 0, 0.03 s | 41 programs, 6.5 s | 0, 0.09 s |
| 5 | 1 program, 0.2 s | 0 | 0 | 0 |
| 12 | 1 program, 0.3 s | 0 | 2 programs, 0.6 s | 1, 0.2 s |

Times vary by a second or more from run to run, the numbers of programs by a few. The 0.6 s at 9 m came back in every run with no program behind it, and is not explained.

Fewer programs were not enough. Drawn on plain boxes beforehand they were all made, and the way in still took seconds: the driver also goes by the mesh and the smoothing of edges. The real meshes brought it to nothing.

**What it costs.** 117 programs behind the bar, 19 s here in software when nothing is remembered. By the 2 seconds the mouth cost on the Mac that is 3 to 4 there, *a guess*. When the driver here had kept them, 2.4 to 3.4 s.

**The start,** until the world stands and before anything of it is drawn, three times each:

| | |
| --- | --- |
| 0.63, every time | 10.1, 10.8, 10.6 s |
| 0.66, nothing changed | 5.8, 5.7, 5.7 s |
| 0.66, after a change, once | 12.7 s |


**Left as it is.** 34 to 44 m before the mouth, and wherever else something is first drawn, there is still a hitch: 3 to 23 programs at each of the two in this test, which starts at the font and jumps there. These are a likely source of the "occasional loading hiccup". Only the hive is seen to so far.

**Looked at in renders:** the loading screen at five points of the bar, the way it gives onto the ship, and the real client: Gawky moving over, the sign-in and the characters.

**Still for the Mac:** how long both starts take, the longest frame at the mouth, whether later starts are quick or prepare everything again, and the picture while the Mac slides into full screen.

## 0.63 · Smoother roads

**Change.** New land is made ready on another core and set down a little a frame, and the game slows down in the background. Protocol 56, archive 17 and the tile check are those of 0.62. [Status](project-status.md#063--smoother-roads--24-december) · [How it works](technical-architecture.md#063--tiles-made-on-another-core).

**Linux, Godot 4.7.2, isolated saves.** One new suite and two longer ones, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/tiles.gd`, headless and with a display | Eight kinds of tile (fort, hive mouth, cave, town, lighthouse, fields, harbour, hive) made both ways and held against each other: every node, mesh, tree and stalk, and what blocks. Hurried and given up after each of many steps, with nothing left behind. A neighbour that loads meanwhile, a damaged file, a run past new tiles with none late, half made or two in a frame, and the far side of a doorway. Four mistakes put in on purpose were each found. |
| `tests/display.gd` | What the game is held to behind another program and out of sight, that a lower limit stays, and that it is remembered. With a display, a window really minimised: 15 frames a second, the world still at 60 steps, and back. |
| `tests/system.gd` | The new row on the Graphics page. |

**Joined with 0.62 and run again, 0 failures:** route, combat, traveler, hunt, replay, settlement, respawn, identity, doorway, indoors, workshop, chunking, voyage, guise, night, weather, thunder, accounts, sharing, hive, lagoon, leaks, roofs, hearths, water, outlook, smooth, lighthouse, needs, ember, moonstone, departure, landmarks, atlas, signs, tavern, mayors_house, wild, creatures, group and select, with `life.sh`, `shared.sh`, `online.sh`, `ember.sh` and `snow.sh`. `tests/relief.gd` fails the same 18 checks as in 0.61: like `tests/west.gd`, it describes the old, smaller map.

**Found by running them.** Joining the two broke the far woods seen from the lighthouse, without a conflict in Git: `farland.gd` asked `stand.gd` for a tree in the old way. `shared.sh` and `ember.sh` caught it. The outside of the tower cost 64 ms as it came into range, and is now made once.

**Not explained.** In two batches the server that `online.sh` starts took over 70 s to listen, and the script waits 40. After that it started in 9 to 14 s in 24 tries under the same load, 0.61 and 0.63 alike, and `online.sh` passed each time.

**Entering new country.** Four runs at 24 m/s, four times a traveller's, frame by frame without drawing, on four cores:

| Run | | Longest | Over 16 ms | Over 33 ms | Lost in long frames |
| --- | --- | --- | --- | --- | --- |
| North through the woods, 36 tiles | 0.61 | 47 ms | 29 | 3 | 220 ms |
| | 0.63 | 23 ms | 4 | 0 | 12 ms |
| To Fort Rostock, 15 tiles | 0.61 | 104 ms | 13 | 2 | 221 ms |
| | 0.63 | 14 ms | 0 | 0 | 0 ms |
| To the hive's mouth and past, 33 tiles | 0.61 | 454 ms | 36 | 11 | 998 ms |
| | 0.63 | 23 ms | 5 | 0 | 23 ms |
| To the lighthouse and past, 22 tiles | 0.62 | 123 ms | 23 | 8 | 444 ms |
| | 0.63 | 16 ms | 0 | 0 | 0 ms |

A run varies: 0.61 took 156 ms at the hive's mouth another time, and 88 at the fort. The frame in the middle took as long before as after, 2.1 and 2.2 ms side by side.

**Looked at in renders,** 0.61 and 0.63 side by side after walking there: the well yard at Fort Rostock, the hive's mouth, the wood below Cedarhearth, a meadow, a marsh, the fields west of the farms and the pier at Pebblewick. The gallery of the lighthouse, by day and at dusk, against 0.62.

**Left as it is.** Each floor of the lighthouse takes 40 to 55 ms to make, the first time somebody climbs to it.

**Still for the Mac:** the longest frame while running, the first time each new material is drawn, whether anything appears late, and whether the background setting is felt in heat and battery.

### Without a screen, one thread

**Change, on top of 0.70.0.** With `--headless`, clients read files and make tiles ready on the main thread: `stream.gd`, `tile_maker.gd` and `farland.gd`, where `apart` is false, as `neighbors.gd` does for residents. `hollow.gd` already did nothing there. With a screen nothing is different. The version stays, and neither host nor players have anything to do.

**Why.** Godot's stand-in for the renderer, which it uses without a screen, breaks when two threads make meshes at once. Headless suites and shared scripts stopped now and then on `Parameter "m" is null`, `Attempting to initialize the wrong RID`, `unimplemented base type encountered in renderer scene cull` or meshes “leaked at exit”, with every check passed. **Such an error is now a reason to look, no longer to run it again.**

**Linux, Godot 4.7.2, 25 December.** Runs with engine errors:

| | `main` | With the change |
| --- | --- | --- |
| A small script, not kept: past new tiles at 24 m/s while the main thread makes 40 meshes a frame. 0.69.0 and 0.70.0 | 10 of 22 | 0 of 22 |
| `sh tools/shared.sh`, up to three at a time on four cores. 0.69.0 | 1 of 6 | 0 of 10 |
| The same. 0.70.0 | 0 of 5 | 0 of 10 |

`shared.sh` met the error less often here than when it was first counted (two in five), so the first row says more than the other two.

**0 failures and no renderer errors with the change, on 0.70.0:** tiles, walks, roofs, workshop, chunking, leaks, smooth, crowd, carriage, coach, lighthouse, the seven core suites, `life.sh`, `coach.sh`, `online.sh`, and `moon.sh` and `snow.sh` twice each. `relief` fails the same 18 checks as on `main`.

**With a screen** (Xvfb, OpenGL), `main` and the change side by side: `tests/tiles.gd` passes on both. Past 28 tiles the work comes in the same order and takes 0.10 to 0.15 ms a frame in the mean on both. The longest frame is the ground of the first new tile, 24 to 72 ms, and varies as much with nothing changed: over 32 ms in 7 of 14 runs before, 7 of 14 with only comments added, 4 of 14 after.

**What headless runs no longer try:** making tiles on other threads, which is what players have. After a change to `tile_maker.gd` or `stream.gd`, run `tests/tiles.gd` with a display too. The command is at the top of the file.

## 0.61 · Graphics settings

**Change.** System has a Graphics page, and tiles are set down in smaller steps. Protocol 55, archive 16 and the tile check are unchanged. [Status](project-status.md#061--graphics-settings--24-december) · [How it works](technical-architecture.md#061--the-window-and-the-level-of-detail).

**Linux, Godot 4.7.2, isolated saves.** One new suite and one longer one, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/display.gd`, headless | The sums for resolution, window size and frame rate limits. Nonsense in the file is ignored. Each level reaches the sun, the meadow, the fires and the edges, and Max equals the project's own settings. A thinner meadow is the first part of the same one. Every choice, lightning too, is there after a real start. |
| `tests/display.gd`, with a display | Real windows under Xvfb and openbox: full screen, borderless, a chosen size, any size, a dragged size remembered, F11 both ways, five changes at once, and a window changed by other means. |
| `tests/system.gd` | The Graphics page: every choice, the list of resolutions opening over the page and closing, and room for every note. |

**Also 0 failures on the finished change:** route, combat, traveler, hunt, replay, settlement, respawn, identity, doorway, indoors, workshop, chunking, voyage, guise, night, weather, thunder, accounts, sharing and select, with `life.sh`, `shared.sh` and `online.sh`. The seven gameplay suites, system, identity, doorway, indoors, workshop and `life.sh` also passed on 0.60.1 before it. `tests/west.gd` failed before the change too: it still describes the 361-tile map of 0.38.

**What each thing costs.** Measured with software drawing at 640 × 360 in a wood by day, so only the shares mean anything:

| Drawn | A frame |
| --- | --- |
| As it was | 1773 ms |
| Sun's shadow map 2048 across instead of 4096 | 1052 ms |
| 1024 across | 857 ms |
| No edge smoothing | 1179 ms |
| No meadow | 1650 ms |

At night in town, the nearest fire's shadows were a third of the frame, and 100 of its 285 draw calls. A real graphics processor shares its time out differently.

**Entering new country.** The same walk past 40 tiles, 3,300 frames, without drawing:

| | Longest | Over 16 ms | Over 33 ms | Over 50 ms |
| --- | --- | --- | --- | --- |
| Before | 59 ms | 27 | 13 | 2 |
| After | 38 ms | 23 | 2 | 0 |

One tile still takes about 24 ms in the middle case: its ground 9 to 18 ms, its woods 2 to 20, reading it 3 to 13.

**Looked at in renders:** the page at 1280 × 720 and 2880 × 1800, its list open and closed; the font on all four levels; and a tavern, the hive's mouth by torchlight and the font at night, drawn at full size and at 60%.

**Still for the Mac:** every window choice, Retina sizes, whether the frame rate is steady, how much each choice gains, and whether 1920 × 1080 is sharp enough.

## 0.56 · The System window

**Change.** Esc or a cog opens System, with settings and a list of every key. Self-heal is on **5** and the map on **M**. The version, protocol and tile check are unchanged. [Status](project-status.md) · [How it works](technical-architecture.md#056--the-system-window).

**Linux, Godot 4.7.2, isolated saves.** One new suite, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/system.gd` | Esc stops, brakes or closes before it opens System. System, the other windows and the F9 list never overlap. 5 mends only a Healer and still answers in a conversation. N does nothing. Every setting agrees with its key and is remembered, and nonsense in the file is ignored. Quitting asks first. Every key found in the source is in the list, and every line of it fits. |

**All passing on the finished change, joined with 0.56:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), care, satchel, atlas, signs, landmarks, select, chat, identity, content, wire, training, moonstone, accounts, sharing and hands, with `life.sh`, `online.sh` and `shared.sh`. In `shared.sh` the Healer now mends with 5. The gameplay suites, `life.sh` and `shared.sh` also passed on 0.55 before the change. **Passing on 0.55 with the change, and not run again after joining:** leaks, folk, teachers, forge, felling and fishing.

**A limit that depends on the machine:** on 0.55 one line of `hands`, 0.3 ms a tick for a busy scene, failed here before the change (0.50 ms) and after it (0.41 ms). On 0.56 it passes.

**Looked at in renders:** both pages, solo and online, and a Healer mending. On 0.55, a real solo session changed the camera angle, the readout and full screen, was closed and started again with all three as they were left, and quit from the window. To make the pictures again, run `tests/interface_views.gd`.

**Still for the Mac:** hearing the volume, full screen, and whether Esc ever opens the window when you did not want it.

## 0.56 · One world

**Change.** The Open Frontier merged into 0.55. [Status](project-status.md#056--one-world--23-december) · [How it works](technical-architecture.md#056--one-world) · [Decisions](decisions.md#056--one-world).

**Linux, Godot 4.7.2, isolated saves.** **All passing on the finished change:** the seven gameplay suites, accounts, atlas, balance (alone and in company), care, character_studio, chat, chunking, content, creatures, danger, delivery, departure, doorway, draw, facing, fauna_art, felling, first_ranks, fishing, folk, forge, granary, group, hands, hearths, hive, hive_fights (runs, deep, queen), identity, lagoon, landmarks, landscape, leaks, mayors_house, moonstone, muse, night, outlook, pace, raising, roads, satchel, select, server_cost, shared, sharing, signs, smooth, tavern, teachers, toll, training, untraining, water, ways, wild, wire and workshop. So do `tools/life.sh`, `shared.sh`, `online.sh`, `hands.sh`, `fishing.sh` and `forge.sh`. `tools/penobay/reach.py` finds every one of 1,771 markers within reach.

**Found by these checks and fixed.**

- **Online fights would have jittered.** The client's copies of creatures started asleep, and its movement ignores sleepers. So the server held a traveller at sword's length while the screen stepped 30 cm closer and was pulled back, 20 times a second. The fault came with the Open Frontier. `tests/shared.gd` printed it but never failed on it; now it does. Off by more than 2 cm in 92 frames of 240, now 1, as on `main`.
- **Colours and motion lost beside lakes.** Posts and stones in the water used up the renderer's room for values of their own. They share now ([why](technical-architecture.md#056--one-world)).
- **A busy moment no longer fitted one datagram,** 1,417 bytes against 1,300. Creatures are packed smaller: 1,279.
- **Stones hung over the lake bed** by Saint Jonn's shrine, set there when water was flat. They are let down to the bed when drawn.
- **An error for every frame of fishing** in shared play, from a water lookup on the map's southern edge.
- **The four hardest creatures** taught as if they were the Queen. The creator has since [confirmed that raise](decisions.md#056--one-world), so they do again. After it, the seven gameplay suites, creatures, danger, wild, content, care, fauna_art, group, balance, `tools/life.sh` and `tools/shared.sh` pass.

**Joined with the doorways you can see through,** which reached `main` during the merge. Creatures beyond a doorway sleep now, since nobody is near them, so both the game and the server settle and show them from this side. `tests/doorway.gd` checks it at every doorway.

**Joined with the map and the signposts of 0.55,** which reached `main` during the merge too. The signs had called the toll, Fort Rostock, Cedarhearth, Tamarak and Saint Jonn’s Bridge shut. They now give the minutes there. **N** had two uses, so the painted travellers of solo play moved to **J**. Out on the frontier the map page no longer sends you to Ula for a map she doesn’t have. And nine posts past the old roadblocks have working arms. `tests/signs.gd` walks every arm of all 34. The painting's lakes, camp and log bridge are pinned to where they were built, and no part of the land folds over.

**Tests changed to fit.** `draw`, `hive` and `balance` place or wake their creatures first, because creatures sleep now. `leaks` allows 5,000 more objects on its walk, from 4,000: the busiest country has more in it, and all of it goes again. `landscape` walks round the hidden crack, which it had failed on since the hive. `delivery` had printed 9,024 script errors since 0.46; its traveller is up to date again. `hive_fights` allows ten travellers of 300 ranks one lucky win in three: over 13 fights each they won once here and once on `main`. `reach.py` follows the hive's doorways: 25.0 km² to walk, 1,771 markers, none out of reach.

**Sixteen pictures.** The ground shader reads twelve and the engine two more, and a Mac allows sixteen. With the driver here made to report sixteen, the toll and the ford drew the same and without errors.

**Measured, software renderer:** the Blackspruce 131 draws and 353,000 triangles, the toll 114 and 310,000 by day and 180 and 410,000 after dark, Tamarak 136 and 275,000, the Queen's Chamber 101 and 182,000. **A server** starts in about 14 seconds here, against 9 on `main`. Four travellers cost it 1.1 to 1.2 ms a step, 6 to 7% of a core, against 1.4 ms and 8% on `main`; an idle world 0.01 ms against 0.56, because everything sleeps.

**Still failing as before:** `relief`, `walls`, `west` and `expedition`, which describe retired maps. **Need a display, so not run headless:** `first_steps`, `homecoming`, `characters`, `roles` and the picture scripts.

**Needs the Mac:** frame rate, above all in the Blackspruce and at the toll after dark, and everything about how it feels.

## 0.55 · A map and signposts

**Change.** A world map with fog, cleared by maps that are bought or earned, and signposts that lead where they say. Version 0.55.0, protocol 46, tile check `7d1fdda5303c`, archive 13. [Status](project-status.md) · [How it works](technical-architecture.md#055--the-map-and-the-signposts).

**Linux, Godot 4.7.2, isolated saves, joined with the hive’s doorways.** Two new suites, 0 failures:

| Suite | Checks |
| --- | --- |
| `tests/atlas.gd` | Known places lie on the right part of the painting, and the built land never folds over itself. Buying, earning, asking after an old payment, saving, and what a client is told. The server refuses a purchase from across the village or from the wrong person. Mistakes in maps.json are reported. **M**, zoom, drag, find me, the mark for a new map. Every resident’s goods and questions fit the window, and all of Tarn’s can be reached. |
| `tests/signs.gd` | Every arm of every signpost: the place exists and may be named, walking along the arm brings you nearer over open ground, the minutes are fair, and the post stands on the ground. No road is far from a sign. |

**All passing on the finished change:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), content, workshop, wire, satchel, chunking, accounts, sharing, select, training, teachers, folk, care, ways, doorway, hive, hive_fights, creatures, balance, hands, felling, fishing, forge, water, lagoon, night, outlook, leaks, smooth, group, raising, hearths, tavern, moonstone, identity and others, with `life.sh` (also before the change), `shared.sh`, `online.sh`, `hands.sh`, `forge.sh` and `fishing.sh`. `shared.sh` failed once while five other suites ran beside it, because a sign-in did not get through. By itself it passes.

**A packed build** holds the new map files. It was not started.

**Failing on `main` too, with the same lines:** `relief` (18), `walls` (5), `west` (234), `expedition` (10), `landscape` (1) and `delivery`. They were written for the older map.

**Looked at in renders:** the whole map, each part, the fog, the fog lifting, the marker underground, the three shop windows, and six signposts by day, dusk and torchlight. To make them again: `VIEWS=folder godot -s tests/atlas_views.gd -- whole farms sign-green`.

**Still for the Mac:** pinch and two-finger drag, the lettering, the frame rate with the map open, and whether it helps someone who is lost.

## 0.54 · Clear water

**Change.** The water is a clear surface over a bed, with moving waves, ripples, a mirrored sky and moon, and fish. The picture only: the version, protocol and tile check `b503c7563fbc` are unchanged. [Status](project-status.md) · [How it works](technical-architecture.md#054--clear-water).

**Linux, Godot 4.7.2, isolated saves.** `tests/water.gd` keeps all its 0.45 checks and gains these, 0 failures:

| Part | Checks |
| --- | --- |
| Surface | Built only where there is water. The bed is lowered in the drawing alone. The game and the shader agree on its depth. |
| Pictures | `foam.png` keeps its import settings (mipmaps, no compression). |
| The moon | The water shows it in the ordinary view through the night, and not by day. |
| Fish | The same places have the same fish. They keep to water deep enough for them. |
| The causeway | Can't be seen in Moonpool while it is shut. |

**All passing on the finished change, joined with 0.54.0:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), respawn, water, lagoon, content, chunking, wire, leaks, night, outlook, ways, folk, teachers, training, satchel, accounts, sharing, select, `hands`, `fishing`, `felling`, `forge`, `hive`, `life.sh`, `shared.sh`, `hands.sh`, `fishing.sh`, `forge.sh` and `online.sh`. `fishing` takes longer than nine minutes in one go here, so its last part (`cheats`) was run on its own, split by kind of fish.

**Failing on `main` too:** `landscape` finds South Farms blocked at (1849, 2973), with or without the water. `hands` has a stopwatch check that failed once here at 0.50 ms and passed later on. `main` failed it as well.

**Fishing, before and after.** One seeded angler was played on `main` and on the new water, and the rounds came out the same. Pictures were compared at the look, the wait, the nibble, the float going, the float gone, the fish about to run, the run and the catch: a mackerel from the beach at 17, a chub in the river at 15, an eel at 22 under a full moon, and the old one from the pier head at 22. Every sign reads at least as well. Three faults were found that way and mended:

| Found | Now |
| --- | --- |
| Scenery fish swam among the ones you can catch | None within a cast of a fishing water (`tests/water.gd` checks each one) |
| Dark fish were lost in deep water at night, which was nearly black | Deep water is lighter after dark. By day it is as it was |
| Pale rings vanished over the reflected moon | The moon dims while your own line is out |

**Passing before joining `main`,** and not repeated since: workshop, hearths, mayors_house, moonstone, tavern, granary, identity, raising, untraining, facing, departure, danger, muse, smooth, pace.

**Failing as before:** `relief` (18), `walls` (5), `west` (223) and `expedition` (13). `delivery` reports no result and prints 9,024 script errors from `companion.gd:56`, exactly as it does without this change. **Not run to an end:** `crowd`, and `first_steps`, `journey`, `outing` and `homecoming`, which are for recording films.

**Looked at in real renders** (software drawing, not the Mac), up to 2560 × 1440: the West Pier at high and low tide, surf by day and night, the Wend's rapids and calm water, Moonpool by day, by night and with the causeway shut, half up and open, wading, all four kinds of fish, the bluff at noon and dusk, a full and a crescent moon. Land and the cave look as they did. To make more, from `game/` with a display: `godot -s tests/water_views.gd -- out=/some/folder size=1280x720 pier:1300,3928:16`. A shot is `name:east,north:hour`, then optionally zoom and view; more options are at the top of the file.

**Measured** in the software renderer, for comparison only. Time to draw one frame at 1280 × 720, two passes each:

| View | Before | After |
| --- | ---: | ---: |
| West Pier | 1,212 and 1,215 ms | 1,500 and 1,605 ms |
| Surf | 1,019 and 1,016 ms | 1,368 and 1,368 ms |
| Inland | 1,273 and 1,329 ms | 1,244 and 1,377 ms |

Putting a tile of ground into the world while walking takes about 10 ms, water included, where it took 13 ms without. The ground meshes are the same, vertex for vertex, in the four tiles compared.

**Found on the way.** A server's first start on a cold disk took 46 seconds here, with or without this change. `online.sh` gives up after 40, so run it again if it stops at once.

**Needs the Mac.** Frame rate at the pier, in the surf and beside the Wend, above all. Whether the waves and ripples move at a pace that feels right. Whether the moon in the water feels natural when you turn the camera. Whether the fish are easy enough to notice, and shy enough. Whether fishing at night still reads well to a person.

## 0.54 · Doorways

**Change.** The next floor of the hive is drawn through each doorway, in place of the dark ([status](project-status.md) · [how](technical-architecture.md#049--under-the-ground)). By a doorway the server also sends what is just beyond it. Tunnel walls that run along the line of sight are no longer cut to teeth.

**Linux, Godot 4.7.2, isolated saves.** 0 failures in route, combat, traveler, hunt, replay, settlement, respawn (four shares), `doorway` (new), hive, hive_fights, draw, content, chunking, wire, creatures, night, workshop, hearths, care, cost, leaks, smooth, lagoon, water, folk, ways, outlook, accounts, sharing, select, `life.sh`, `shared.sh` and `online.sh`. After those, only how the cave closes behind someone leaving changed, and doorway, hive, workshop, hearths, night, content, smooth, cost, leaks, combat and route were run again. The fishing, felling and forge suites were not run: nothing they cover was touched.

| Check | What it covers |
| --- | --- |
| `tests/doorway.gd` (20 s) | At all twenty sides: the doorway is seen coming, it does not go dark, a place beyond it is drawn further on, and nothing changes place in the step across. Afterwards every tile is back where it was. Leaving the mouth brings back the fields. A friend just beyond a doorway is sent, one further off is not. With a display it also checks that what was cut at the line is made whole. |

**Pictures compared** (software drawing), 8 cm before the line and 8 cm after it, at 0°, 30° and 45°. At the eighteen sides that join, crossing changed the picture as much as any other step of 8 cm: 1.1 to 2.8 levels out of 255 on average, against 1.1 to 3.7. Before, both sides were black.

| View, 6 m before the line | Draws, one floor | both | Triangles, one floor | both | Time a frame, one floor | both |
| --- | --- | --- | --- | --- | --- | --- |
| Mouth | 78 (with the fields) | 94 | 201,000 | 170,000 | 437 ms | 216 ms |
| Foot of the way in | 74 | 108 | 110,000 | 209,000 | 134 ms | 193 ms |
| West Fall | 62 | 106 | 97,000 | 158,000 | 128 ms | 173 ms |
| East Sink | 53 | 125 | 79,000 | 147,000 | 120 ms | 172 ms |

Software times say which is slower, not how fast a Mac is.

**Needs the Mac.** Frame rate within 25 m of a doorway: the creator's screenshots read 53 FPS in the mouth before this. Whether crossing feels like one tunnel in motion, alone and online.

## 0.54 art pass

**Change.** The hive’s models, walls, floors and light, on the client only. [Status](project-status.md) · [How it is drawn](technical-architecture.md#049--under-the-ground).

**Linux, Godot 4.7.2, isolated saves.** Before: route, combat, traveler, hunt, replay, settlement, care, hive, night, content, chunking, creatures, workshop, cost, draw and `life.sh`, 0 failures. After: the same, and respawn (in four shares), leaks, smooth and `shared.sh`, 0 failures. `workshop` failed once on the way, because a new function was called `deck` and [bake.gd](../game/world/bake.gd) takes any prop with a `deck` for a bridge. It was renamed, and `hive` now checks for that and that every sculpted piece is whole.

**Again on the merge with 0.54.0,** 0 failures in the seven gameplay suites, hive, hive_fights (runs), draw, hands, felling, forge, fishing, content, chunking, creatures, night, workshop, care, cost, leaks, smooth, `life.sh`, `shared.sh`, `online.sh`, `hands.sh`, `fishing.sh` and `forge.sh`. `tests/fishing.gd` takes more than five minutes in one go here; in seven parts side by side, about two. Accounts, sharing and select were not run: nothing they cover was touched.

**Renders inspected** (software drawing, not the Mac), at play zoom: all of `tests/hive_views.gd`, the draw, and a throwaway merge with the painted travellers, which merges cleanly but for one conflict in this page.

| View | Draws before | after | Triangles before | after |
| --- | --- | --- | --- | --- |
| Root hall | 50 | 95 | 62,000 | 146,000 |
| Great Garden | 71 | 124 | 79,000 | 169,000 |
| Muster | 85 | 127 | 104,000 | 177,000 |
| Egg chamber | 88 | 126 | 74,000 | 170,000 |
| Queen | 76 | 100 | 63,000 | 191,000 |

Digging out a tile takes 0.9 to 1.5 s on its background thread, up from 0.6 to 0.9 s, and starts 60 m before a doorway is reached.

**Needs the Mac.** Frame rate in those rooms. Whether the floors are still dark enough, and whether creatures stand out on the comb.

## 0.54.0 · The hive joins the makers

**Change.** The Redjaw Hive and the draw merged with fishing, felling and the forge. Eight files had changed on both sides, nearly all of them lists. The one rule to decide was what **E** does first: a bundle, then a rare find, a resident, and then a work.

**Linux, Godot 4.7.2, isolated saves, on the merged code.** 0 failures in the seven gameplay suites, hive, hive_fights (runs, deep, queen), draw, hands, felling, forge, fishing, content, chunking, wire, satchel, leaks, raising, creatures, night, folk, lagoon, training, teachers, workshop, ways, identity, group, respawn, accounts, sharing, select, chat, `life.sh`, `shared.sh`, `online.sh`, `hands.sh`, `fishing.sh` and `forge.sh`. The draw was rendered again. `relief`, `walls`, `west`, `expedition` and `delivery` failed on both sides before the merge and were not run again.

**Expectations changed on purpose.** Protocol 45.

## 0.49.1 · The draw

**Change.** The Queen's amber is [drawn for](decisions.md#0491--the-draw) among those who took part, instead of going to the first to gather.

**New suite,** `tests/draw.gd -- client` (5 s, isolated storage as below): who has taken part, through made-up fights and through real blows, bites and mending; one late blow and standing by give nothing; the fallen count and are waited for; gathering never takes it; strangers, the far away, the fallen and nonsense requests are refused; stepping back; ending early; even odds over 4,000 draws; a full satchel; nobody reaching; leaving the world; the host's practice amber, which nobody ever keeps; what each viewer is told over the wire; and the prompts and presses on the client. `tests/hive_fights.gd -- queen` now also checks that everyone in a group that beats the Queen may reach. `tests/draw_views.gd` renders it. In `tools/shared.sh` two real clients now both press **E** for one find over the network and exactly one gets it; it was also run once with 40 ms delay and 1% loss.

**Linux, Godot 4.7.2, isolated saves.** 0 failures in draw, hive_fights (queen), the seven gameplay suites, hive, content, chunking, wire, satchel, leaks, raising, creatures, night, folk, lagoon, shared, group, respawn, ways, teachers, identity, accounts, sharing, select, chat, `life.sh`, `shared.sh` and `online.sh`. `relief`, `walls`, `west` and `expedition` were already failing and were not run again.

**The practice amber,** tried through Kettlewick.command itself on Linux with a virtual screen: both windows signed in, 3 set it down, E in each window reached for it, Mara got it and it crumbled.

**An older fault found on the way.** On a new development world the two windows failed to sign in when a single frame took longer than half a second, because the server hung up before the refusal was read. A mistyped password could show "The connection closed" for the same reason. The server now waits up to two seconds. Checked at 1 and 60 frames a second.

**Expectations changed on purpose.** Protocol 23.

**Renders inspected** (software drawing, not the Mac): the real client in the Queen's Chamber, before, during and after a draw. **Changed after looking:** the amber looked like a campfire, the prompt ran off its box, and the lines were too long for the event log.

**Needs people.** No group of real players has done this. Is 90 seconds right? Do people understand that not reaching is a choice? Is the wait too long when somebody leaves it for a friend?

## 0.49 · The Redjaw Hive

**Change.** Four floors and an old cut under the farms, nine castes of redjaw, doorways between floors, creatures that hunt along tunnels, and Corrie. [Status](project-status.md) · [Numbers](economy.md#049--the-redjaw-hive) · [How it works](technical-architecture.md#049--under-the-ground).

**New suites,** all run from `game/` with `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s`:

| Suite | Checks |
| --- | --- |
| `tests/hive.gd` (5 s) | Doorways come in pairs and lead back. Every den can be walked to from the mouth, and each floor is deeper and harder than the one above. The crack and the fall stop anyone below Pathfinding 2. Noticing goes by the tunnels and grows from caste to caste. A shriek can be prevented. A den boils over at uneven times and goes home. Broodlings hatch, the Queen calls her brood, and only she has amber. Only gentle redjaws live by the mouth. A player on a delayed connection goes down and up again without a flicker, and the hive is awake around them. |
| `tests/hive_fights.gd -- runs`, `-- deep`, `-- queen` (10 to 80 s each, side by side) | The [table of parties](economy.md#049--the-redjaw-hive): who can hunt where, and who must not beat the Queen. |
| `tests/hive_views.gd -- mouth_outside queen …` (needs a display) | Writes the [pictures](art/hive). |

**Linux, Godot 4.7.2, isolated saves, after merging 0.48.** 0 failures in: the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), hive, hive_fights, creatures, content, workshop, chunking, night, ways, respawn, wire, identity, satchel, leaks, cost, server_cost, shared, group, teachers, training, untraining, folk, muse, chat, facing, lagoon, smooth, departure, raising, pace, balance, first_ranks, moonstone, danger, granary, water, tavern, hearths, mayors_house, accounts, sharing, select, `life.sh`, `shared.sh` and `online.sh`. A walk with the real movement rules goes from the font to Corrie, the mouth and the farthest foragers, and from Brunna to the crack.

**Expectations changed on purpose.** Counts of tiles and creatures, protocol 22. `respawn` and `shared` now know that the Queen’s return is uneven. `respawn` allows two millimetres for how exact a number can be 14 km out; it had failed on a stoat by a tenth of a millimetre. It has grown to several minutes with the number of creatures, so run it in four shares side by side: `-- 0 4`, `-- 1 4`, `-- 2 4`, `-- 3 4` (about a minute).

**Still failing as on `main`:** `relief`, `walls`, `west` and `expedition`. The first two fail on exactly the same lines as before. `west` was written for the retired map and cannot reach anything new, so its count grew with the hive’s outdoor dens and Corrie. `delivery` ends well but prints script errors, because its made-up traveller predates stacked floors; that is so on `main` too. **Not run:** `roles` and the other tests that need a display.

**Renders inspected** (software drawing, not the Mac), at play zoom: both ways in, the foragers, Corrie, and fifteen chambers across all floors, plus a walk through the doorway step by step. **Changed after looking:** clay less orange, pools that read as water, brighter glowworms leading down, a shorter blackout at the doorway, the crack’s walls closed, and two bristlebacks moved off the path beside Corrie.

**Needs the Mac.** Frame rate underground, above all in the Great Garden and the Queen’s Chamber. Whether the doorway feels like going down or like a glitch. Whether the floors are too dark on a real screen. Whether people get happily lost or just lost. Whether the hum before a den boils over is noticed in time.

## 0.48 · The open frontier

**Change.** Four times the land with true distances, settlements, a guarded toll, fifteen new kinds of animal and monster, new ground and trees, and F9's landmark list. Then merged with 0.47 and checked again as a whole. [Status](project-status.md) · [How it works](technical-architecture.md#048--the-open-frontier).

**Linux, Godot 4.7.2, isolated saves.** New checks, 0 failures:

| Check | What it does |
| --- | --- |
| `tests/roads.gd` | Walks all sixteen roads and trails from end to end and back, steering as a player does, and times them. Pebblewick to Fort Rostock 11.3 minutes, Cedarhearth 11.3, Tamarak 10.5. Fort to Tamarak 9.1. Cedarhearth to the fort 9.1. |
| `tools/penobay/reach.py` | Floods the finished map from the font: 25.0 km² to walk, 1,647 markers, none out of reach. |
| `tests/toll.gd` | At 499 ranks the bar holds and at 500 it doesn't. A toll buys one crossing and survives saving. Coming back is free. Friends can't swap places through the bar. The client predicts exactly what the server decides. Edda never says a number. |
| `tests/wild.gd` | Each new habit does what the [bestiary](bestiary.md#the-wild-things-of-048) says: soft feet get closer to deer, one bolts and all bolt, a boar backs down, a pack loses heart, a scout cut off brings nobody. |
| `tests/pace.gd` | Also counts the kills to the toll's 500 ranks: about 2,000 for a Fighter and 1,600 for a Healer. It fails if either path stops short. |
| `tests/landmarks.gd` | Every stop on F9's list lands on open ground where it says. Nothing of it exists in shared play. |
| `tests/server_cost.gd` | Four travellers among 4,860 creatures: median 0.65 ms a tick, 3.9% of a core, 66 MB. |
| `tests/fauna_art.gd` | Every new animal has its poses and stays within its triangle budget. |

**All passing on the final world:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), wild, toll, landmarks, creatures, ways, water, content, folk, muse, outlook, hearths, mayors_house, tavern, workshop, landscape, danger, chunking, lagoon, leaks, wire, teachers, identity, accounts, sharing, shared, departure, granary, moonstone, raising, group, training, untraining, character_studio, first_ranks, respawn, pace, smooth, 0.46's night, 0.47's satchel, select, `life.sh`, `shared.sh` and `online.sh`.

**Tests changed to fit the new world.** `life` places the animals before it looks at them, because they are now placed when somebody comes near. `ways` expects the second ford. `respawn` settles its creature first. `wild` stands near enough to the herd that all of it is awake. `night` also puts the torch in both hands of all fourteen painted travellers, and `satchel` asks that everything Nib buys has a picture.

**Still failing as before:** `relief` (18), `walls` (5) and `expedition`. They describe the world before the Penobay Reach. `west` tests that retired map tile by tile and now reports more (1,713, from 220). `roads.gd` and `reach.py` do its work. `smooth` measures real time between frames and failed once while pictures were being rendered beside it; alone it passed three times in three.

**Faults found by these checks and fixed.** Invisible blocks at the joints of the long bridges. Cedarhearth's spring, lost on a tile seam. A stuck corner at the fort's gate. Dens on rocks nobody could reach. Fireflies drawn as squares beside a fire.

**Measured** in the software renderer, so for comparison only. At zoom 22 the toll at night draws 181 calls and 443,000 triangles. The heaviest view found, in the Blackspruce, is 263 calls and 622,000. The targets are 1,500 and 700,000.

**Renders inspected:** the toll by day and night, the fort, Cedarhearth by day and night, Tamarak, the mill, the logging camp, the ford, each country, nine kinds of animal where they live, and the landmark list. After the merge: the toll conversation in the new window, a torch in painted hands, the cave mouth, and the toll, fort, Cedarhearth and marsh under a new moon.

**Needs the Mac.** Frame rate, above all in the Blackspruce and at the toll after dark. The first import of the new pictures. How a long walk feels, and whether the animals read as clever.

## Painted travellers

Linux results for the [fourteen painted characters](traveler.md#painted-travellers--everyones-body-since-058), 22 December 2026. RTX 4090, Godot 4.7.2, Compatibility renderer.

- **Suites.** Route, combat, traveler, hunt, replay, respawn, character studio, accounts, sharing, select, facing, leaks, moonstone, care, creatures and group report no failures, as do `life.sh`, `shared.sh` and `online.sh`. Route now presses N through the whole cast. Character studio checks each figure's clips, sword reach, props, feet and arm layers, and that switching looks leaves nothing behind.
- **In the real game.** All fourteen were reached with key presses. A switch took 11 to 19 ms. The scene drew about 263,000 primitives in 142 calls, against 313,000 in 150 with the previous default figure. Texture memory rose by about 8 MB and did not build up. The sword trail, healing glow and satchel mirror were inspected in renders.
- **Feet.** Sliding is 0.01 to 0.04 m/s at a walk and 0.05 to 0.19 m/s at a run. Existing bodies measured 0.07 to 0.14 m/s at a run.

- **First open.** A fresh copy imports and passes the studio, route and traveler suites. Godot itself crashed during 1 of 32 first imports with these files and 1 of 31 without them, at different points. Opening the project again completed the import.

**Feedback, 22 December 2026.** Accepted as “a solid pass” after a run on the Linux PC. Jesse said they look good. No device, frame rate or combat notes were given.

**Not confirmed.** Mac appearance and M1 Air frame pacing. How they feel in a fight. On the Mac, press N through the cast at zoom 11 and 18, run and turn with a Zo and a Halfling, then fight one rat as a Fen.

### Second pass · cloth and hoods

Linux, Godot 4.7.2, 22 December 2026.

- **Suites.** Route, combat, traveler, hunt, replay, settlement, respawn and character studio report no failures, as do `life.sh` and `shared.sh`. Route now raises and lowers each hood with H on the traveler and in the mirror. Character studio checks the hood switch, and that cloth stays on the body and settles after a run.
- **Cost.** 0.07 to 0.19 ms per frame for a cape and up to 0.24 ms with the hood as well, median on the Linux PC processor. The M1 Air has not been measured.
- **Export.** A Windows pack loaded all fourteen figures with nine capes and eight hoods. The export presets now include `art/painted/*.json`, which holds the cloth.
- **Renders.** All fourteen were compared with the first pass in a run and a sword swing from several sides.

**Not confirmed.** Mac appearance and frame pacing. On the Mac, press N to the male Elf, run, turn hard and stop, then press H and repeat. Do the same with a Dwarf and a Halfling, and swing at a rat with the hood up.

## Running arms

**The cause.** The Run clip was made for a hand that always holds a sword (`gait` in [characters.py](../tools/characters.py)). The wrist bends down about 40° to cancel the shoulder and elbow and keep the blade level. All fourteen painted figures and the hooded traveller were given that same hand motion, to a tenth of a degree, whether or not they hold anything. The body's lean and the far backswing also left the forearm 30 to 40° below level on average.

**The correction** is `raise_run` in [painted.gd](../game/painted.gd), once for each figure as it loads. `roll_bow` in [traveler.gd](../game/traveler.gd) turns a carried bow 25° outward at a run.

**Linux, Godot 4.7.2, 24 December 2026.** 0 failures before and after in route, combat, traveler, hunt, replay, settlement, respawn, life, night, guise and character studio, and after it in archery and shared. Shared failed once at “two travelers ready” with eleven suites running beside it, and passed alone. Character studio has new checks for the wrist, the forearm and the bow on every figure. They fail on the old run. After joining 0.61.0, 0 failures again in all of these but hands, and in system, display and chunking. The hands suite fails one check with or without this change: a busy snapshot is 1,399 bytes, too big for one datagram.

**Measured over a run, on all fifteen figures.** The largest angle between forearm and hand was 42 to 58° and is 10°. The sword comes no nearer the head than 4 cm. Without the outward roll the bow touched nine heads. With it, two near-touches (under 1.5 cm) remain, both on the Frosk woman, against fifteen on the torso and legs before any of this.

**Looked at in rendered stills:** all fifteen from the side and both quarters with empty hands, three of them with sword, torch, moonstone and bow, and a film at the game's camera angle.

**Needs the Mac.** How it looks in motion at the usual distance, and in a fight.

## The bar and the Abilities page

**Change.** Six places on 1 to 6 and a page to arrange them. No change to the protocol, saves, the version or any rule. [Status](project-status.md#the-bar-on-1-to-6-and-the-abilities-page--24-december) · [The spec](abilities.md).

**Linux, Godot 4.7.2, isolated saves.**

| Suite | Checks |
| --- | --- |
| `tests/bar.gd`, headless | New. Fourteen changes of hands, from what is held to what is held after. A torch for one hand only. What a Traveller, a Healer and somebody with a bow see. Reasons in words, a dark ember's too. The open page shows what ends by itself, and rests otherwise. Numbers answer in a conversation. No key stops a runner. Arranging by pointing, and as it was at first. What is kept, for each traveller by themselves, and nonsense in the file. A click on an empty place steers, and the aiming button goes through the bar. Room for six tabs. |
| `tests/bar.gd`, with a display | The same, dropping things with a real pointer (`xvfb-run`). Headless there is none, so there the drop is handed to the bar. |
| `tools/shared.sh` | A Healer mends with 5 and Mara puts her bow away with 4, both through the bar and answered by a real server. |
| `tests/identity.gd`, `system.gd`, `satchel.gd`, `atlas.gd` | Changed where they pressed the old buttons or counted pages. |

**0 failures on the finished change, with 0.63.0 merged in:** the seven gameplay suites, bar, system, satchel, atlas, identity, archery, stride, care, thunder, voyage, training, chat, night, display, landmarks, doorway, teachers, guise, ember, needs, lighthouse, evenings, tiles, chunking, accounts, sharing and select, with `life.sh`, `shared.sh`, `online.sh`, `hands.sh` and `ember.sh`. `ember.sh` exited 1 once beside another script, on the headless renderer's own leak, noted above, and 0 by itself. `online.sh` gave up once waiting for a server to start on a busy machine, and passed by itself. The seven, `life.sh`, `shared.sh`, system, identity, archery, stride, satchel, care and thunder also passed before it, on 0.61.

**`tests/hands.gd` fails once, here and on `main` alike, at 0.62.0 and at 0.63.0:** "with a busy snapshot it is one datagram (1400 bytes)". Not looked into then, and [settled since](#one-message-one-datagram). Its timing check can fail too on a busy machine.

Render with `xvfb-run -s "-screen 0 1280x720x24" godot --audio-driver Dummy --resolution 1280x720 -s tests/bar_views.gd`, with `-- client` for shared play.

**Not tested.** A Mac, a trackpad, and a keyboard where the numbers need Shift.

## Empty places, and Barrow

| Test | Checks |
| --- | --- |
| `tests/crowd.gd` | 5,000 more residents cost nothing. Who is near is found by place, bodies are made and put away, and after a jump the nearest come first. |
| `tests/three.gd` | The shivering monk by Mab's fire. |
| `tests/haul.gd` | The timetable, the passengers and what people say of him. |
| `tests/coach.gd` | A whole day with nobody near and with somebody there. In the way, spoken to, bitten, lying there, over a restart, raised, and not raised over and over. The price at the fort. The bandage. Playing alone. |
| `tests/carriage.gd` | The coach as drawn: rolls as far as it goes, comes round, never under him when he falls, both hands on the shafts, and gone when nobody is near. |
| `sh tools/coach.sh` | A real server and two real clients on the road with him. Both see him walk and fall, only the Healer is told to press, and the Healer raises him. Asking for things out of reach gives nothing. |

**Linux, Godot 4.7.2, 25 December 2026, with 0.68.0 joined in.** 0 failures in the seven gameplay suites and some eighty others, among them care, raising, folk, training, hive_fights, accounts, sharing, select, chat, fishing and forge, and in `life.sh`, `shared.sh`, `online.sh` and `coach.sh`. Looked at in rendered stills: the coach by day and night, on the way home, at the fort and after a fall, Oswin's window and the bandage in the satchel. `tools/firsts.sh` at the hive's mouth is no slower than `main`.

**Needs the Mac.** Whether anybody appears late when you run into the village, how Barrow looks in motion, and whether the bandage is worth its price.

**`leaks.gd` found one fault in this work,** and it is corrected: after a fresh start in solo play the coach still held the old creatures.

**Fail on `main` too, and were left alone:** `walls`, `expedition`, `places`, `relief`, `west` and one check in `hands`. `cost` prints errors there as well.

**Without a screen, Godot's stand-in for the renderer breaks when two threads make meshes at once:** three runs of a small test crashed in all three, and with OpenGL 216,000 meshes came out right. It explains the renderer error seen now and then in headless suites. Residents' files are read on the main thread there. Tiles were still made on others, so `shared.sh` stopped on it in two runs of five on `main` and two of four here, with every check passed. Since then tiles are made on the main thread there too, and [it no longer turns up](#without-a-screen-one-thread). Neither players nor the server were affected: a server draws nothing.

## 0.82 · The peoples

| Run | What it covers |
| --- | --- |
| `tests/born.gd` | Passes or fails, in a quarter of a minute. The seven newcomers. That nobody from before changes, in any body. That learning never makes anything worse. The same hand, ember, lessons and price for all. A blow with nothing behind it. The gangway, alone and on a server with and without births. Saves, spoiled ones and those from before. Tarn's crossing, and what it keeps. The passage in solo play |
| `sh tools/born.sh` | A real server and two real clients: Thorn lands as a Halfling, Mara as a Human by the shortcut of Kettlewick.command. She asks Tarn, sails, chooses in her own time and comes back a Knott. Thorn sees her go and come |
| `tests/peoples.gd -- first zo` | How the seven fare: `first`, `strength`, `company`, `evening`. It prints numbers and passes no judgement |

**Linux, Godot 4.7.2, isolated saves, joined with 0.81.0: 0 failures** in the seven gameplay suites and `life.sh`, born, voyage, halfway, leaning, care, ember, giving, kindling, raising, training, teachers, untraining, first_ranks, moonstone, moonlight, wire, picture, content, chunking, scribe, plots, balance, group, hive, hive_fights (all three parts), archery, weapons, blows, named, chest, satchel, draw, creatures, tempers, danger, elusive, wild, pace, coach, barrow, needs, folk, toll, tibb, wisp, night, weather, bar, atlas, earth, crowd, indoors, hearths, signs, leaks, chat, muse, haul, identity, accounts, sharing and select, and in `born.sh`, `ember.sh`, `moon.sh`, `wisp.sh`, `chest.sh`, `shared.sh`, `online.sh` and `coach.sh`.

**Nobody from before changes.** Every number training gives was written down by 0.81.0 and by this, for 1,200 mixtures and for seventeen travellers of the 0.62 game in eight bodies each: the two lists are the same to the last digit.

**Fail as before:** `system` (**Z** isn't on the Keys page) and `hands` (a busy scene takes a little more than 0.3 ms a tick on this computer). Not run: `walls`, `relief` and `expedition`, known to fail.

**Changed on purpose:** `life` counts what somebody has seen, and no longer counts that they have heard about the Marigold.

**Pictures:** the seven's windows aboard and Tarn's on the pier.

**Not tried:** a Mac, people, and births in a shared world by anybody but two bots.

## 0.81 · The chart in the ledger

`tests/leaning.gd` checks where the marker goes and what never moves it, that far out isn't the same as advanced, that a class is found only by asking somebody who will deal with you, what must not be given away, that a server answers none of it and writes nothing down, and that a save keeps it. From `game/`:

`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/leaning.gd`

Pictures of every page need a display: `tests/leaning_views.gd`, with how to run it at the top.

**Linux results, 25 December.** Before and after: the seven suites, `tools/life.sh`, content, training, satchel, wire, halfway, bar, kindling and untraining, all without a failure. After only: `leaning.gd`, teachers (the run before was spoiled by an edit made while it ran) and `tools/shared.sh`. Pictures were drawn by a software renderer at 1280 × 720 and 2560 × 1440. All of them again, teachers and `tools/shared.sh` with them, once joined with 0.80.0. As 0.81.0, with only the numbers changed since: the seven suites, `tools/life.sh`, leaning, content, satchel, wire, chunking, training, halfway, kindling, accounts, sharing, select, `tools/shared.sh` and `tools/online.sh`, all without a failure. The fog's cost on an M1 Air and how the small triangles read on its screen still need the Mac.

## 0.80 · Mab and a Fighter's ember

From `game/`, each with `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s`:

| Run | What it covers |
| --- | --- |
| `tests/halfway.gd` | Passes or fails, in about a minute. How bright an ember burns. That sixty mixtures of today's Healer lessons give exactly the Healer of before. Mab's lessons for everybody, and that no Fighter's hand sinks with them. Sella, the coal and the lighthouse as a Fighter. That one without Tending mends nobody, that a dim ember is slower and dearer by as much as it is dim, that it warms anybody. The slow Spirit, the dearer wounds of one's own. Light falls and deep ones. Going dark and being lit. Saves from before and spoiled ones. What others are sent, to the byte |
| `tests/embers.gd -- at=60 FFH EEE:0.5` | Three Fighters with embers beside two and a Healer. It prints numbers and passes no judgement. `hard` for one den at a time, `others` for embers that never mend their own. Run it before changing anything in `ember` or in Mab's lessons |
| `sh tools/ember.sh` | At its end, two real clients: a Fighter's small ember, seen to be small, mends somebody |

**The bots were wrong until 0.80.** A Healer in [evenings.gd](../game/tests/evenings.gd) chose the worst hurt anew at every step. Between two friends who were hurt alike they went to and fro and hardly mended either, because a hand rests a moment before it mends. Now they stay with one. It mattered where a group goes on at half its Health (`bold`, `climb.gd` in a three, `embers.gd`), and hardly at all in the two-hour evening and the hard fights. Three menders also ran after each other in rings.

**Linux, Godot 4.7.2, isolated saves, first joined with 0.77.0: 0 failures** in the seven gameplay suites and `life.sh`, halfway, care, ember, giving, kindling, raising, training, teachers, untraining, first_ranks, moonstone, moonlight, wire, content, chunking, balance (alone and in company), group, hive, hive_fights (all three parts), archery, weapons, blows, named, chest, draw, creatures, tempers, danger, elusive, wild, pace, coach, barrow, needs, folk, toll, tibb, wisp, night, weather, bar, atlas, earth, crowd, indoors, hearths, signs, hands, chat, muse, haul, identity, accounts, sharing and select, and in `ember.sh`, `moon.sh`, `wisp.sh`, `chest.sh`, `shared.sh`, `online.sh` and `coach.sh`.

**Again with 0.79.0 joined in, before it went to `main`:** 0 failures in all of these but the ones below, and in scribe, plots and display. `tests/picture.gd` compares the short way of telling with the whole picture some 150,000 times, now with small embers, dark ones and stowed ones among the crowd.

**Fail here and on the untouched `main` alike,** one check each: `system` (**Z** isn't on the Keys page) and `hands` (a busy scene takes 0.34 to 0.37 ms a tick on this computer, where 0.3 is allowed). Not run: `walls`, `relief` and `expedition`, known to fail.

**`leaks` failed too, and the fault was in the test.** It counted whoever left last, who is kept among those near until the next step: fourteen objects after a hundred joins and leaves, and the same after three hundred. It takes that step now and passes.

**Changed on purpose:** the old check that a Fighter's coal never wakes, the number of teachers, and two old fixtures: a Healer made without the step that always follows a pledge, and one who knew nothing but fighting.

**On the wire:** one byte more for each traveller nearby whose ember burns low, and none for anybody else.

**Pictures,** at play zoom, by noon, at dusk and by night: a full ember and a dim one are told apart at once, two dim ones hardly. Mab's and Sella's windows, the Abilities page and the ledger were looked at too. With a stale shader cache every rendered run here ended in "Illegal instruction". `MESA_SHADER_CACHE_DISABLE=true` puts that right.

**Not tried:** a Mac, people, bandages beside an ember, and what somebody of more than 300 ranks makes of it.

## 0.77 · Danger

New suites, all without a display, from `game/`, each with `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s`:

| Suite | What it does |
| --- | --- |
| `tests/tempers.gd` | Passes or fails, in a quarter of a minute. That dens move, and keep off the supply road and doorsteps. That hunters stand in every 200 m of open country. Each temper by what it does: cuts off, lies flat, skulks, springs away, calls, runs hurt. That whoever turns away early gets away |
| `tests/crossings.gd` | A fresh traveller runs seven ways through the world. Name one, `seeds=8`, `ranks=100`. `measure` only prints. Every second one steers round whatever they can see within 26 m |
| `tests/barrow.gd` | Barrow's days on the road with a traveller beside him, about a minute each: `days=1 from=N`, even days out, odd days back |
| `tests/prey.gd` | Who can hunt what: `role=Fighter ranks=0,3,6 out=file.json`. The tables in [hunting](hunting.md) |

**Linux, Godot 4.7.2, isolated saves.**

**Joined with 0.76.0, as 0.77.0: 0 failures** in the seven core suites, accounts, sharing, select, `life.sh`, `coach.sh`, `shared.sh`, `online.sh`, `chest.sh`, `wisp.sh`, and in tempers, danger, creatures, wild, fauna_art, wire, content, chunking, coach, toll, archery, weapons, named, draw, blows, care, elusive, ember, wisp, night, chat, bar, hive, hive_fights, group, raising, balance, pace, atlas, tiles, walks, ways, roads, roofs, landmarks, leaks, folk, crowd, giving, needs, teachers, training, untraining, tavern, voyage, water, weather, climb, delivery, smooth, workshop, felling, forge, fishing, chest and two dozen smaller ones. The seven, `life.sh` and `shared.sh` also passed on the untouched copy before.

**Again with 0.76.1 joined in, before it went to `main`:** 0 failures in the seven core suites, tempers, danger, creatures, wild, wire, content, chunking, coach, toll, archery, weapons, named, hands, blows, care, elusive, ember, wisp, hive, raising, needs, group, chest, night, bar, crowd, earth, kindling, training, accounts, sharing and select, and in `life.sh`, `shared.sh`, `online.sh`, `coach.sh`, `chest.sh` and `wisp.sh`.

**Sixty people at once,** `throng.sh` run from the editor, twice each with 0.76.1 and with this, in turn: 15.5 and 16.9 ms a tick before, 16.9 and 17.3 now. Nobody was cut off. The server held 462 MB before and 595 MB now. An exported server was not measured.

**Fail here and on the untouched copy alike,** one or more checks each, and were left alone: `walls`, `relief` and `expedition`. (`hands` failed too, and 0.76.1 has put it right.) In `expedition` the two walkers now get further and are killed on the way. `west` fails there by the hundred and was not run here.

**`system` fails one check since 0.76,** not from this change: **Z**, which tries the weapons in solo play, is not on the Keys page.

**The crossings** in the [status](project-status.md#077--danger--25-december) were run before 0.72 to 0.76 were joined in, eight trips a way. Two more a way on 0.77.0 gave the same picture: 8 to 13 dens in ten minutes, all eight travellers bound for Cedarhearth and Tamarak fell, one of two did in the North Wood, and nothing went for anybody on the supply road.

**Barrow:** eight days, four out and four back. Nothing went for him.

**Changed on purpose:** two of the replay's three digests, because what bites notices from further off and moves faster. With the bristleback's 0.71 numbers put back, today's code gives all three old ones exactly. `shared.gd` reads how far a bristleback wanders from its own numbers, where 5.4 m was written in. `workshop.gd` expects more creatures and a bristleback that runs. `wild.gd` lets a heron stand in the marsh, away from open water, as one always has. `respawn.gd` leaves the rest of a creature's own den out when it checks that it comes back to the same spot wherever the player is: a seal whose place is blocked lies down in its neighbour's once somebody wakes it.

**Not tried:** a Mac, people, the frame rate with so many more creatures about, and whether anybody can tell the tempers apart.

## 0.72 · Making things, simpler

The creator's own play of the three, at 0.69.1 on a Mac: the forge hard to get right, felling too complicated, Tarn hard to find, fishing clunky. [Their words](decisions.md#25-december--making-things-simpler) are kept apart from the results here.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026, on 0.70.0.** 0 failures in the seven gameplay suites, content, folk, mayor, water, felling, forge and fishing, `life.sh`, `shared.sh`, `fishing.sh` and `forge.sh` (a real server and two clients each). The suites also ran on an untouched copy of 0.70.0 before, except mayor and water; of the scripts only `life.sh` did. `online.sh`, accounts, sharing and select were run later, for 0.72.0.

**Again with 0.71.0 joined in:** the same suites and scripts, `wisp` and `earth`, 0 failures. `wisp.sh` sometimes fails "her own eyes and the server agree to a step or two" when other scripts run beside it: 2 runs in 7 here, and 2 in 4 on untouched 0.71.0 with four at once. Alone it passed twice on each. Run it by itself.

**As 0.72.0, protocol 62, before it went to `main`:** 0 failures in the seven gameplay suites, content, chunking, wire, accounts, sharing, select, felling, most of forge and fishing, `life.sh`, `shared.sh`, `online.sh`, `fishing.sh`, `forge.sh` and `wisp.sh`. The server reports tile check `e78cef1f4e30`, as in 0.71.0.

**`hands` fails one check here and on the untouched copy:** with a busy snapshot the message is 1394 bytes.

**Looked at:** a film of one mackerel by day, from cast to satchel, through the real cursor and **E**. Pictures of a tree cut, falling and split, and of the bar in the fire, half beaten, ready and quenched.

**Needs the Mac.** All three with a real hand. Whether they are still worth doing a tenth time, now that they are easy. The sounds.

## 0.73 · The sea chest

**Change.** A chest of 40 spaces for every traveller in the Copper Kettle, and ten goods to a space. [Status and Mac route](project-status.md) · [Choices](decisions.md#25-december--the-sea-chest).

**New suite,** `tests/chest.gd` (8 s, isolated storage): one and all in and out, a full satchel, a full chest, spares, nonsense, and 3,000 random moves after which everything is still there. The save, from archive 20 and spoilt ones. The prop stands where the data says, and it can't be opened from the street. The server's answers to whatever a client asks. Both windows by real clicks, and what **E**, **Esc**, **I** and walking off do. **New script,** `sh tools/chest.sh` (16 s): a real server and two clients at the same chest, each with their own things, one of them asking for what isn't theirs. The server's file on disk is read afterwards.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** 0 failures, before and after, in the seven core suites, satchel, accounts, sharing, select, wire, content, tavern, system, bar, hearths, identity, `life.sh`, `shared.sh` and `online.sh`. After only: chest, chunking, kindling, needs, night, untraining, workshop, walks, voyage, mayors_house, leaks, teachers, haul, earth, group, tiles and `chest.sh`. The seeded replay still ends without a mismatch. The server reports tile check `1991ac30c6f5`.

**Again with 0.72.2 joined in:** 0 failures in the seven core suites, chest, satchel, accounts, sharing, select, wire, content, tavern, system, bar, chunking, identity, coach, haul, training, kindling, needs, night, untraining, `life.sh`, `chest.sh`, `shared.sh`, `online.sh` and `coach.sh`.

**`roofs` failed one check here and on the untouched copy, and passes since:** the Earth's shrine of 0.71 has room to stand under and wasn't listed in `world/roofs.gd`. All 57 m² of it is under the tree, whose leaves begin 4.3 m up, and none under the old man. In renders the crown has gaps in summer and is bare in winter, so it is in `OPEN` and rain and snow come through as before. Baking all 951 tiles again changes no file, so the version, protocol and tile check stay. Linux, Godot 4.7.2, 25 December 2026, on 0.73.0 and again on 0.74.0: 0 failures in `roofs`, `workshop`, `earth`, the seven core suites and `life.sh`, and on 0.74.0 in `creatures`. Nothing to try on a Mac.

**Expectations changed on purpose.** Protocol 63, archive 21, and `tests/satchel.gd` counts in tens.

**Looked at:** the chest in the room, and both windows open, at 1280 × 720. **Changed after looking:** the chest's window covered the prompt at the foot of the screen.

**Needs the Mac.** Whether the chest is found without being told, whether moving things is quick enough with a trackpad, and whether anybody still notices their satchel filling up.

## 0.75 · Something for the neck

**Change. Spoilers.** Old Marrow leaves his claw now and then, Petra hangs it on a cord, and it is worn at the neck. [What it is, and the Mac route](crafting/named.md#built-old-marrows-claw) · [Choices](decisions.md#25-december--the-first-necklace).

**New suite,** `tests/named.gd` (10 s, isolated storage): ten kinds of mistake in the data are named. The odds over 60,000 of the world's days: 5.3 falls on average, never more than 20, once a day, and nothing counted that taught nobody. The memory through a restart, a backup and spoilt files. Petra's two steps, and what happens without the part, the hide, the glints or a free space. The effect on heavy blows and on nothing else. The save, from archive 21 and spoilt ones. In a shared world: the draw, setting it down, picking it up, and getting it back when nobody does, when its owner leaves and when the server stops. Alone: the find, the pages by real clicks, and the development key.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** Joined with 0.74.0, 0 failures in the seven core suites, named, chest, satchel, content, draw, accounts, sharing, select, wire, tavern, system, bar, chunking, identity, coach, haul, training, kindling, needs, night, untraining, cast, guise, archery, blows, raising, moonlight, earth, folk, hive, smooth, ember, atlas, danger, facing, roofs, landmarks, creatures, `life.sh`, `chest.sh`, `shared.sh`, `online.sh` and `coach.sh`. The seeded replay still ends without a mismatch. **Before,** on 0.73.0: 0 failures in the same ones where they were run, except `creatures` and `roofs`, which 0.74 has put right since.

**`hands` fails one check here as before:** with a busy snapshot the message is 1394 bytes.

**Expectations changed on purpose.** Protocol 65, archive 22. Older saves in the tests lose the place at the neck, which they never had (`tests/places.gd` `before_neck`). `tests/draw.gd` knows of two rare things. `tests/chest_peers.gd` no longer looks for a player who has already left; that was a race in the test.

**Looked at,** in the painted software renderer: the claw on the ground from near and at play zoom, the satchel, the character page with five places on the left, and Petra's conversation.

**Changed after trying it.** A lone traveller who can't be hurt had not brought him down after 400 seconds, so the playtest route could not have been walked. **Shift+K** now leaves him one blow from falling as well. With six ranks he then takes 0.3 to 5 seconds, and a brand-new traveller 15 seconds to more than 100.

**Needs the Mac.** The whole route. Whether the claw is seen in the grass, whether the character page is too crowded, and whether anybody cares about something nobody can feel. **How long it takes real people to get one is only calculated.**

## 0.76 · Three weapons to tell apart

**Change.** What is in the hand decides a blow. A real dagger for newcomers, and a maul to try in solo play. [Status and Mac route](project-status.md#076--three-weapons-to-tell-apart--25-december) · [Choices](decisions.md#25-december--weapons-the-first-step).

**New suite,** `tests/weapons.gd` (8 s, isolated storage): the sword to the last number, two cuts to a blow, the maul's late landing and what it does when the creature has gone, changing in the middle of a swing, the three states, two hands against a torch, an ember and a bow, Bram's hilt, saves from before and after, what a client is told, and **Z** in solo play and online.

**New numbers, which pass or fail nothing:** `tests/arms.gd` (what each weapon wins) and `tests/purse.gd` (what a newcomer earns in an hour). **For looking at:** `tests/weapon_views.gd`.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** 0 failures before and after in route, combat, traveler, hunt, replay, settlement, respawn, blows, voyage, archery, bar, teachers, kindling, wire, satchel, character_studio, content and `life.sh`. After only: weapons, accounts, sharing, select, `online.sh`, care, identity, delivery, training, danger, elusive, coach, balance, wild, raising, moonlight, tibb, crowd, ember and earth.

**`shared.sh` failed one check once,** "authority patrols away from players", and passed eight times after. It is chance, not weapons: on the untouched copy that creature strays outside what the test expects in 5 of 290 tries.

**`hands` fails one check here and on the untouched copy:** with a busy snapshot the message is 1394 bytes. `creatures`, `departure` and `expedition` fail on both copies too.

**Again with 0.74.0 joined in:** 0 failures in the seven core suites, weapons, wire, content, chunking, chest, needs, night, accounts, sharing, select, voyage, archery, blows, bar, satchel, kindling, teachers, wisp, untraining, `life.sh`, `shared.sh` and `online.sh`. **Not done:** `first_steps` was stopped at 500 seconds without a result, and wasn't tried on the untouched copy.

**Again with 0.75.0 and the claw joined in:** 0 failures in the seven core suites, weapons, named, wire, content, chunking, chest, needs, night, accounts, sharing, select, voyage, archery, blows, bar, satchel, kindling, teachers, untraining, identity, draw, `life.sh`, `shared.sh` and `online.sh`. `hands` was not run again.

**Expectations changed on purpose.** Protocol 66, archive 23, and one more number in what a client is told: what a shot costs, beside what a swing does.

**Looked at:** each weapon from ready to struck on the Human, the Halfling woman, the Knott and the Frosk woman, and in the world at play zoom with a crab. **Changed after looking:** the maul's grip came down with its end in the face.

**Needs the Mac.** Everything about how it feels, which is the whole question. The sounds are the sword's own, higher for the dagger and lower for the maul, and nobody has heard them.

## One message, one datagram

**Change.** `tests/hands.gd` had failed since 0.62 because a snapshot and the works beside it came to 1,394 bytes, over 1,350. They never travel together, so both the check and the server's sum were wrong. The server now gives the works a datagram of their own. No layout changed, so version and protocol stay as they are.

**What the transport does,** measured with Godot 4.7.2, DTLS as the game sets it up, and a relay that noted every datagram:

- Every `send_bytes` leaves at once in a datagram of its own (`put_packet` ends in a flush). Two messages of 1,000 bytes together are two datagrams, as are two of 1,394.
- One message is cut in two above 1,363 bytes, and is lost if either half is. The 1,392 that Godot warns about is ENet's MTU with its headers in it. `Protocol.DATAGRAM` allows 1,350.

**What it cost players.** The works got only what the snapshot left of 1,300 bytes. With eight or more people at the four ash trees, everybody missed 11 to 16% of what the trees beside them did. Now nobody misses any. There the snapshot is up to 1,232 bytes and the works up to 750. With fewer people nothing changes.

**Checks in `hands`:**

- The snapshot and the works each fit one datagram, counted as they leave a real connection. The limit itself is counted too: with 1,392 in its place the suite fails.
- The time check keeps its 300 us. It timed one world after the other, so a slow second fell on one of them: 5 of 18 runs failed, on `main` and with this change alike, and the same code read from -107 to 423 us. The two worlds now take turns. 27 runs passed: 24 of them read 193 to 240 us, and three 254, 282 and 299 with the whole machine slower. With 120 us of extra work put in, it failed five times in five. A machine that is slow from beginning to end can still fail it, and `SLOW=1` is there for that.
- "The page has its example" fails only where `docs/` isn't beside `game/`. It still fails there, and now says why.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** 0 failures before and after in the seven core suites, wire, chunking, satchel, accounts, sharing, select, felling, ember, shared, chest, `life.sh`, `shared.sh`, `online.sh` and `hands.sh`, and after it in `fishing.sh`. All but `fishing.sh` again with 0.76.0 joined in, 0 failures.

**One that comes and goes.** `forge.sh` fails on a busy machine, at "the camera is near" or "and answered": 5 of 12 on untouched `main` with six side by side. At the forge the server sends the very same bytes as before.

**Not tested:** a Mac, and a real crowd over the internet.

## Room for more people

`sh tools/throng.sh many=60 way=mixed seconds=20` starts a real server with disposable storage and signs in that many real encrypted clients, who steer 60 times a second. `way` is `mixed` (three in ten in town, the rest in parties of five), `crowd` (all in one spot) or `apart`. `PACKAGE=/path/to/server/folder` measures an exported server. It reports the server's load, what the clients heard, and whether anybody was cut off. The clients are bots that walk and stand. They don't fight as players do.

**Linux, Godot 4.7.2, 25 December 2026, one 2.1 GHz Xeon core whose speed swings by about half.** A tick may take 16.7 ms.

The world and its sending alone, in one process, on 0.72.2, old and new turn about, the middle of three runs:

| People | Where | Before | After |
| ---: | --- | ---: | ---: |
| 24 | mixed | 8.7 ms | 5.2 ms |
| 50 | mixed | 22.5 ms | 10.0 ms |
| 100 | mixed | 74.7 ms | 22.2 ms |
| 50 | one crowd | 48.1 ms | 13.1 ms |
| 100 | one crowd | 197.0 ms | 26.8 ms |
| 50 | each alone | 37.7 ms | 14.0 ms |

An exported server with real encrypted clients on the same computer. Before is 0.72.2, after is 0.76.0 with this work joined in:

| People | Where | Before | After |
| ---: | --- | --- | --- |
| 60 | mixed | 18 cut off | nobody cut off, 60 of 60 ticks a second (14 ms), twice |
| 80 | mixed | not run | nobody cut off, 51 of 60 |
| 100 | mixed | 73 cut off (another test ran beside it for part of the time) | nobody cut off, 39 and 41 of 60 |
| 50 | one crowd | 25 cut off | nobody cut off, 60 of 60 (12 ms) |
| 100 | one crowd | not run | nobody cut off, 35 of 60 |

An earlier run of 60 on a slower moment of the same machine reached 55 of 60 ticks. Memory stays under 400 MB. Each client hears 15 to 20 kB a second when people are spread about, 100 kB in a crowd of 50 and up to 200 kB in one of 100 that keeps its pace.

**The same play.** Old and new code were run side by side from the same seeds, with 40 bots who fight, heal, fall and raise. After 700 ticks everything sent and everything kept was the same to the last byte: three seeds on 0.72.2 and two on 0.76.0.

**Suites, on 0.76.0 with this joined in.** 0 failures in the seven gameplay suites and in accounts, sharing, select, care, raising, wire, giving, wisp, coach, doorway, draw, archery, ember, moonlight, satchel, night, folk, group, chest, named, weapons, lagoon and content, and in `life.sh`, `shared.sh`, `online.sh`, `coach.sh`, `wisp.sh`, `chest.sh` and `rocks.sh`.

**As 0.76.1, with the works' own datagram joined in, before it went to `main`:** 0 failures in the seven gameplay suites, hands, accounts, sharing, select, care, raising, wire, giving, wisp, coach, draw, archery, chunking, lagoon, folk, chest, weapons, forge, fishing and felling, and in `life.sh`, `shared.sh`, `online.sh`, `hands.sh` and `coach.sh`.

**Fail without this work too** (0.72.2, not tried again on 0.76.0): four checks in `creatures` about the far wisp, and two in `hive_fights`. Those two hang on chance: four Fighters and a Healer of 600 ranks lost all three of their fights with the Queen, and they win [30% of 40](economy.md#an-old-healer-alone). At that rate three in a row are lost about one time in three.

**What still stands in the way of 100:**
- **A faster core.** A tick at 100 people takes 23 ms here and may take 16.7. A core half as fast again should do it. Not measured.
- **The players' own computers.** Without a screen, 99 others in view cost 36 ms of each frame on this processor and 49 cost 15 ms, nearly all of it moving their bodies. With the lighter way that far-off villagers already have, for all but the nearest twelve, 99 cost 13 ms. That is an experiment and not built. Nobody has seen such a crowd on a Mac.
- **Everybody signing in at once.** A password takes 2.9 s to check here, two at a time, with 16 waiting. The rest are told that the server is busy.
- **Rats.** About nineteen creatures near Pebblewick suit a newcomer, back after 19 to 26 s. By reckoning, not by test, that keeps five to eight newcomers busy at once.

**What the land holds,** by reckoning: 26 km² and some 5,200 creatures. A hundred people in parties of four or five have about 1.2 km² to a party, with the next one some 500 m off. The world is large enough for 100. It is too large for ten.

**Needs the Mac.** That nothing feels different, alone and on your own server.

## A rented server, kept up and copied

**Tools only, 1 January 2027.** Nothing in the game has changed, nor its version. [Why](decisions.md#1-january--a-server-that-stays-up), and [how to use them](host-guide.md#10-update-to-a-new-version).

**`sh tools/hosting.sh`,** about four minutes, on Linux with Docker. GitHub runs it with the others. It puts up six pretend rented servers side by side, each Ubuntu 24.04 with systemd and SSH, and runs the real server on them:

- **What changes nothing:** the newest is there already, an older one, one that doesn't exist, a damaged download, too little room, no backup to be had. The server only stops for the last of these, and comes back by itself.
- **An update and back again:** everybody is still there, all of the program is new, and `undo` puts back the program and the world and sets aside what was done since.
- **Three bad versions:** one that won't start, one that loses a traveler, one that falls over a few seconds after it came up. Each time the old one is back with everybody as they were, and says so.
- **The copies:** fetched over real SSH, checked, never twice, a spoilt one again, and kept when the server throws its own away. The key can do nothing else: eleven things were tried with it. A server that names a file somewhere it shouldn't go gets nowhere.
- **The world from a copy,** on the same server and on a new one after the first is lost. The new one is known to players' games again.

**Tried by hand as well:** the real 0.106.0 from GitHub onto a bare server, half a minute. From that to a real 0.107.0 package with 12 travelers, with the connection cut while the server was closing: it went on and finished.

**What the test found in the tools:** a server that had just crashed was waited for as if it still ran, so the world would not have been put back in time. And a crash from weeks ago would have counted against a good new version. Both are mended.

**Not tried:** any real provider, a Mac, a world of more than 12 travelers, and Ubuntu 26.04 from start to end (single commands only).

**On the Mac, once there is a server.**

1. Double-click **Back Up Kettlewick.command** and type how you sign in to it, such as `ubuntu@ADDRESS`. It should say how many are new and that it will do so every night.
2. Look in `KettlewickBackups` in your home folder.
3. The next day, double-click it again. It should say "0 new", because the night has fetched them. If it finds new ones from before 3:40, the night didn't run: send `log.txt` from `~/Library/Application Support/Kettlewick Backups`.

## A hundred people in 0.106

**The published 0.106.0 server,** 1 January 2027, with real encrypted clients on the same computer: four 2.1 GHz Xeon cores, the same kind as [below](#room-for-many-hundreds). A step may take 16.7 ms.

| People | Where | A step | Steps a second, of 60 | In 0.79 |
| ---: | --- | ---: | ---: | ---: |
| 6 | mixed | 2.2 ms | 60 | |
| 30 | mixed | 5.4 ms | 60 | |
| 100 | mixed | 14.8 ms | 59.3 | 11.7 ms |
| 100 | one crowd | 11.0 ms | 60 | 7.9 ms |

- **It holds a hundred on this core, with little to spare** when they are spread about. A step has grown by a quarter to a third since 0.79.
- **Nobody was cut off,** and no script failed.
- **Each hears** 5.5 kB a second spread about and 16 kB in the crowd. **Memory:** 505 MB.
- **Not measured again:** more than a hundred, and any computer one could rent.

## Room for many hundreds

**0.79.0,** measured on its branch before it went to `main`. Linux, Godot 4.7.2, 25 December 2026, a cloud computer with four 2.1 GHz Xeon cores whose speed swings by up to half.

**An exported server with real encrypted clients on the same computer.** They steer 60 times a second. `mixed` is three in ten in town, half of them walking, and the rest in parties of five who hunt, heal each other, fall and come back. `crowd` is everybody in one square, half of them walking. A step may take 16.7 ms.

| People | Where | A step | Steps a second, of 60 | Cut off |
| ---: | --- | ---: | ---: | ---: |
| 100 | mixed | 11.7 ms | 60 | 0 |
| 140 | mixed | 15.6 ms | 59 | 0 |
| 150 | mixed | 17.3 ms | 56 | 0 |
| 200 | mixed | 21.3 ms | 47 | 0 |
| 300 | mixed | 35.3 ms | 28 | 0 |
| 100 | one crowd | 7.9 ms | 60 | 0 |
| 200 | one crowd | 17.0 ms | 57 | 0 |
| 400 | one crowd | 59.1 ms | 17 | 12 |

- **It holds about 140 spread about, or close to 200 in one crowd, at full speed on this core.** With 0.76.1 100 people got 40 steps of 60 here, and those bots only walked.
- **Slowed down it holds 300** at half speed. Everything goes slower, for everybody, and nobody is cut off. With 400 it ran at a third, the test computer had nothing left to give, and 12 of them lost their connection.
- **The limit is one core,** and on it the world itself. With 300 people three quarters of a step are walking, creatures and fights, a sixth is writing down what everybody is to be told, and a tenth is taking in where they steer. The network has cores of its own and is a third busy.
- **It would be more without the bots beside it.** They take two of the four cores. A server alone, with the same people in it and nobody connected, did its step 15 to 25% quicker.
- **More cores in one world don't help, more worlds do.** Four threads made looking up who is near slower. Three worlds of 100 side by side, each a program of its own, took 13 to 15 ms a step, and one alone 13 to 14 (`tests/weigh.gd`, no network).
- **Not measured: a faster computer.** The step is work for one core, so one that is twice as fast should hold about twice as many, some 300 at full speed. A present-day desktop or an M1 is likely to be about that much faster than this one, but nobody has tried. A thousand is out of reach for one server as the game is written.

**What each hears:** 5 kB a second spread about and 15 to 24 kB in a crowd. It was 27 and 205. **Memory:** 400 to 475 MB.

`sh tools/throng.sh many=200 way=mixed` measures it, `PACKAGE=` an exported server. `sh tools/weigh.sh many=100` has no network and no clients, and shows which functions the time goes to.

**The same play.** Old and new were run side by side from the same seeds in six scenes (hunts, falls and raisings, a crowd, snow) with 50 to 70 people for 400 to 900 steps. Everything that is saved and everything in the full picture was the same to the last byte. One thing was put back for that comparison: what is done once a second for each traveller (mud, rain on a torch, the ice) is no longer done for all of them on the same step.

**A player's own game,** the real client with nothing drawn, on the same slow core:

| Others about | Its step before | Now |
| ---: | ---: | ---: |
| 12 | 5.9 ms | 5.4 ms |
| 49 | 21.0 ms | 11.0 ms |
| 99 | 49.7 ms | 12.9 ms |

- **When fifty arrive at once** the longest step was 0.52 s and is 0.08 s. They appear within a second or two, the nearest first.
- **To draw,** 60 others in view ask for 1,139 draw calls where it was 1,404, and 2.9 million triangles. With nobody there it is 227 and 0.4 million. Every figure has some 20,000 triangles, seen at 50 pixels. A coarser figure for the distance is the next thing to make, if the Mac needs it.
- `tests/company.gd` measures the first and `tests/crowd_views.gd` the second, with pictures.

![Sixty others in the square](art/online/crowd60.jpg)

**What a player could notice, if they look for it.** In a big crowd, those further off are a little further behind, and their capes are stiff. A calm animal thinks 20 times a second and not 60 while the server is short of time. Nothing else.

**Signing in.** A password takes 1.1 s to check here when nothing else runs and up to 3 s when it is busy. This server checks two at a time, and a computer with eight cores six. So three hundred people after an update need some minutes, and are asked to try again meanwhile.

**Tests.** 0 failures in the seven gameplay suites and in accounts, sharing, select, care, raising, wire, delivery, draw, chunking, teachers, creatures, hive, hive_fights, tempers, danger, wild, coach, giving, kindling, crowd, forge, fishing, felling, archery, balance, blows, ember, folk, guise, hair, moonlight, voyage, weather, wisp, workshop and thirty more. `shared.sh`, `online.sh`, `life.sh`, `coach.sh`, `wisp.sh`, `hands.sh`, `chest.sh`, `rocks.sh` and `ember.sh` passed. New: `plots` (648,000 steps with and without what is remembered of the ground end in the same places), `picture` (what a client makes of it against the whole picture, 151,000 checks, with lost messages and a crowd of 400), `scribe` (saving on a thread) and `company`.

**Fail with and without this work,** with the same words and numbers where there are any: one check in `crossings` (the North Wood lets two of three through), `leaks` (12 objects after a hundred joins, 14 now), `system` (Z is not on the Keys page), and `relief`, `walls`, `west` and `swift`, which test the land as it was before the tiles. `hands` allows 0.3 ms a step for a busy work and takes 0.33 to 0.35, old and new alike, when this computer is slow.

**Not run,** because they need a screen or arguments: `characters`, `common`, `roles` and `purse`. `respawn` says nothing within five minutes, on `main` either.

**Needs the Mac.** Whether the game with 30, 60 and 100 others runs smoothly, and how they look: double-click **Crowd Kettlewick.command**. `sh tools/throng.sh` needs Linux.

## 0.83 · The short sword

**Change.** A second weapon, two sellers and two prices, and changing between weapons. [Status and Mac route](project-status.md#083--the-short-sword-and-its-price--25-december).

**`tests/weapons.gd` has more in it** (8 s): both sellers and a third who has none, one glint short, bought twice, what is in the other hand, the bow, the save, spoilt records, what a client may ask for, what others are told in both kinds of message, and **1** and the page.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** Joined with 0.81.0, 0 failures in the seven core suites, weapons, wire, content, chunking, picture, chest, needs, night, halfway, accounts, sharing, select, voyage, archery, blows, bar, satchel, kindling, teachers, untraining, named, system, identity, leaning, hands, coach, `life.sh`, `shared.sh` and `online.sh`. After the sword moved from Bram to Linnet only weapons, needs, content, archery, teachers, satchel, chunking and voyage were run again. **Again with 0.82.0, the peoples, joined in:** 0 failures in the seven core suites, weapons, born, wire, content, chunking, picture, chest, needs, night, halfway, accounts, sharing, select, splash, identity, voyage, archery, bar, satchel, system, kindling, untraining, named, `life.sh`, `shared.sh` and `online.sh`. The seeded replay still ends without a mismatch.

**Expectations changed on purpose.** Protocol 72, archive 26. The view has one more word, `arms`. No message has grown: which weapon somebody carries sits in bits that were free, with room for eight.

**Looked at:** both shops, the page and each weapon from ready to struck, at 1280 × 720. **Changed after looking:** the seller's answer about the price can be on a second page, so it is also said to whoever can't pay. **Changed after testing:** Bram had it at first, and his window ran over (`tests/needs.gd`). Linnet has it now.

**Needs the Mac.** Whether **1** again is found without being told, and whether the sword feels worth its price.

## 0.84 · Fishing skill

**Change.** Skill for fishing, fish too strong for whoever hooks them, and a rod to buy. [How it works](crafting/fishing.md#skill-and-a-better-rod).

**`tests/fishing.gd` has more in it:** `skill` (every kind at every skill with both rods, Tarn's words, no digits in them), `reach` (fifteen fights by somebody who makes no mistake, just inside and just outside what can be held), and `kept` (the rod bought once and only from Tarn, the save, seven spoiled records, a save from 0.83, and that no client is told). `bands` and `evening` measure and are run by name. `tests/fishing_views.gd` takes pictures.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026,** joined with 0.83.0. The seven core suites, hands, content, wire and fishing on 0.83.0 before and on 0.84.0 after: 0 failures, but for two in `hands` before, because that copy had no `docs` folder. Also 0 failures after: chest, born, night, halfway, untraining, needs, named, weapons, kindling, satchel, training, folk, felling, forge, accounts, sharing, chunking and `select -- client`. `life.sh`, `fishing.sh`, `hands.sh`, `shared.sh` and `online.sh` passed.

**Expectations changed on purpose.** Protocol 74, archive 27. The simulated anglers are given the skill each fish asks for, as they were made to test the pulls. No message has grown.

**Needs the Mac.** Whether a fish that can't be held is a reason to come back or a nuisance, and whether skill comes at a pleasant pace.

### 0.84.1 · What fish are worth

**Change.** Nib buys fish by the so many, and the ash rod costs 10 glints. [Numbers](crafting/fishing.md#measured).

**`tests/fishing.gd` has a part `sold`:** what he won't take, one lot, all he can take with some left over, too few, every one, and barley one at a time as ever. `evening` sells to Nib now and says what was sold, and `able=85` starts it with somebody skilled. `tests/content.gd` checks a wrong name under `lots`. `tests/fishing_views.gd -- nib` takes a picture of his window, and it was looked at.

**`atlas` failed on 0.84.0 and nobody had run it.** It counted Tarn's goods and didn't know about the rod. Everything could be reached all the time. It counts bags and rods itself now.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** 0 failures in the seven core suites, content, wire, satchel, training, needs, named, weapons, chest, folk, atlas, accounts, sharing, chunking, night, halfway, `select -- client`, fishing with `measure`, and some thirty others that touch shops, talk or saves. `life.sh`, `fishing.sh`, `shared.sh` and `online.sh` passed. `hands` missed its speed limit once (307 of 300 microseconds) with other tests beside it, and passed the next time. `expedition` fails here and on an untouched 0.83.0 alike, as it has for a while.

**Expectations changed on purpose.** Protocol 75, and the count in `atlas`.

## 0.86 · Your own clothes

**Change.** Whole bodies, clothes and armour that show, everything off, a place for gloves, a weapon that can be put away. [What it is](clothing.md) · [Status and Mac route](project-status.md#086--your-own-clothes--25-december).

**New suites.** `tests/clothes.gd` (one minute): every body with every face, hair, beard and cloak, seams, necks, hands, the outfit switch, putting away and drawing, saves. `tests/worn.gd` (three minutes, or `-- cut` for one garment): every garment on everybody it is made for, whole at the seams, over nothing that pokes through, darker than a healer's linen, and kept from those who can't wear it. `tests/crowd_views.gd -- dressed` has a crowd in clothes and armour. `tests/picture.gd` compares both kinds of message with half of its people dressed.

**Counted, at 1280 × 720:** thirty others in clothes and armour take 904 draw calls and 1,734 thousand triangles, in painted outfits 717 and 1,682. Frame rates here say nothing about a Mac.

**Linux, Godot 4.7.2, isolated saves, 25 December 2026.** Joined with 0.84.0, 0 failures in about 85 suites, the long simulations among them. Again with 0.85.0: 0 failures in the seven core suites and some forty others, and in `life.sh`, `shared.sh` and `online.sh`. With 0.84.1 also in the two-player scripts for the ember, the chest, fishing, hands, births, the moon, the wisp, the forge, rocks, snow, Tibb and the coach.

**Found by running `shared.sh` on a busy machine, where one traveller lost sight of the other for two to four seconds:**

- **Somebody dressed took long to load,** and the game stood still meanwhile. Milliseconds on the test computer, for somebody who comes into sight:

  | | Before | Now, the first of their kind | Now, after that |
  | --- | ---: | ---: | ---: |
  | In a painted outfit | 17–47 | 18–48 | as before |
  | In plain clothes | 88–126 | 22–42 | less |
  | In plate with a tabard | 163–201 | 83–105 | 35–45 |

  They were made in their painted outfit first and then again, and script went through sixteen thousand triangles the slow way. 980 combinations on all fourteen bodies come out triangle for triangle as they did.
- **ENet held back what a slow client was told.** That was so on `main` too. When a game answers more slowly than its line did before, ENet leaves out more and more of what may be lost, always the same things. `tests/stall.gd` (16 s) has a client that gets three times slower: with `-- bare`, as ENet does it, some of it never comes, and with `steady()` in [door.gd](../game/server/door.gd) all of it does. After that `shared.sh` held out six times of six, two at once and beside other work.

**Failing on `main` before this just the same,** compared side by side with 0.84.0: `crossings` (in the wild North wood one newcomer in three falls, and it expects two), `west` (3,615, the same lines), `walls`, `relief`, `expedition`, `cost`, and a time limit in `hands` that this machine misses either way.

**Expectations changed on purpose.** Protocol 77, archive 30, and one byte more in a traveller's row. Older saves in the tests lose the place for gloves, which they never had. **1** puts a single weapon away, where it did nothing. The view has one more word, `geared`.

**Needs the Mac.** All of it: how it looks near and at play zoom, how a run in a long skirt or cloak feels, and the frame rate alone and in a dressed crowd.

## A test of eyes that lie · solo development only

**What it is.** **D** in solo play: about twelve seconds in which a friend is seen as a walking dead tree, and two such trees as friends. A test for the creator's Mac, not a feature. No version, protocol or save changed. All of it is in `game/daze/`, and `coast.gd` loads it when the key is pressed.

- **D** begins it, and pressed again clears it. **Shift+D** goes through four kinds: breath or shadow as the clue, each with the swaying and without.
- Standing still holds it at its strongest, about 18 seconds in all. Walking, it is over in about 11. The trees stand about for another seven, so you can see whom you stood beside.
- A press into somebody is a blow, as with any foe. They stagger. Nobody loses Health.

**`tests/daze.gd`** (isolated storage, half a minute): nothing is loaded before the key and nothing is left after, never in shared play, nobody loses Health, the feet go where they are told, standing costs Balance and walking doesn't, their own moonlight shows who is who, a struck friend staggers, and F10, R, a fall or a jump elsewhere ends it cleanly. **`tests/daze_views.gd`** takes the pictures and, with `cost=1`, times one frame with and without each part.

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures before and after in the seven core suites, system, wisp, leaks, `life.sh` and `shared.sh`, and after in daze. The Keys page was full, so **T** and **Y** share a line. After those runs only `daze/` and its own tests changed, and daze passed again. The network suites were not run: nothing they cover changed.

**Cost here.** Software drawing at 1280 × 720, one run, in the middle of the change, when it costs the most: a frame took 2,092 ms with it and 1,809 without, so a sixth more. Nearly all of that is the second bodies. The pass over the whole screen is about 4%. A step of the world took about 0.5 ms longer. **The Mac's own number is unknown.**

**Looked at:** 217 frames of one run, 15 a second. Nobody changes at once. **Changed after looking:** the friend turned too fast, the blur left a weave, and walking into somebody stopped you dead.

**The two clues.** Breath can be seen in moonlight and torchlight, softly. The missing shadow is plain on a dark night and faint under a full moon, and on Low and Medium a torch throws no shadows at all (`display.gd`), so there it can't be the only clue.

**Not judged:** whether it frightens or sickens, frames on the Mac, and the footsteps from the wrong side, which nobody has heard.

**Joined with 0.86.0, 26 December.** The tree was remade nearer to the chosen picture: it leans, its top is torn higher on one side, and it has one long arm and one stump. 0 failures again in all thirteen runs named above. The film and the costs are from before this.

### Its first second, without the stutter

**Creator, on the Mac:** "it stutters for a good second or so the first time when it loads the resources, but then works awesome!! love it!"

**Where the second went,** on a fresh start, software drawing on Linux:

- Reading files for the two figures: about 0.9 s in one go from a cold disk, and little when the disk has them in memory.
- Drawing everything for the first time, which is when shaders are worked out: one frame of 10.1 s beyond the usual, where a frame takes 1.3 s. By far the most of it here.
- Building bodies and trees 12 ms, changing the shaders 14 ms, the scripts 38 ms.
- **There was a second one nobody had named,** at the very end: 5.6 s here, as the friend went back to paint that had never been drawn.

**Now** `daze/ready.gd` does it a little in each frame: files one at a time on another thread, then each part of a body, then each new shader drawn on a figure two millimetres high. It takes about 100 frames, and then the confusion begins. The longest frame is 1.9 s beyond the usual, a fifth of what it was. Ten frames are over a third of an ordinary one, and after it has begun there are none. A second press takes 35 frames. Nothing of it shows: 98 frames looked through by number, and one by eye.

**What can't be seen here:** how long a Mac takes for one shader. One can't be split, so ten small hitches may still be felt in the first two seconds. Sending pictures to a graphics card isn't measured either.

**For whoever wants it sooner:** `prepare()` well before, `is_ready()`, `begin()`, and `drop()` to let go of what is held. Until then it holds the files of both figures. `tests/daze_start.gd` takes the times.

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures before and after in the seven core suites, daze, system, wisp, leaks, `life.sh` and `shared.sh`.

## 0.87 · Faults and battles

**Change.** The five faults of the [back-end review](review-0.84-scale.md#what-breaks-first), and a battle that can be fought again and again. [How it works](technical-architecture.md#a-server-that-is-let-down). Play itself is as it was.

### New tests

| Run | What it does | Time |
| --- | --- | ---: |
| `tests/steady.gd` | A backup of one moment beside a busy world, damaged ZIPs, the lock while the world stands still and when somebody takes it, coming back after a restart, a save without the disk's word, asking the disk. `-- many=1000` times a backup of that many accounts | 15 s |
| `sh tools/returning.sh` | The real client through a stop and a start, then through a `kill -9` and a start, then Esc | 1 min |
| `sh tools/battle.sh` | Five battles, below. Not pass or fail | 1½ min here |

`steady` writes to `user://`, so give it a place of its own: `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/steady.gd` from `game/`. `online.sh` now also brings 45 people back at once after a restart and makes a backup while they play.

### Measured, before and now

Linux, Godot 4.7.2 (editor build), 26 December 2026, a cloud computer with four 2.1 GHz Xeon cores. The same script on 0.84.1, and on 0.84.1 with this work. It joined 0.86 afterwards.

| Accounts | A backup before, the world standing still | Now, beside the world |
| ---: | ---: | ---: |
| 250 | 1.13 s | 0.09 s |
| 500 | 4.31 s | 0.19 s |
| 1,000 | 16.6 s | 0.36 s |
| 5,000 | not measured | 1.8 s |

The world itself waits 0.17 ms. While a backup runs, handing over saves takes 1.4 ms a step where it is 1.0.

| Online | One arrival told to everybody, before | Now |
| ---: | ---: | ---: |
| 100 | 4.6 ms | 0.16 ms |
| 200 | 16.3 ms | 0.33 ms |
| 500 | 98.6 ms | 0.94 ms |
| 1,000 | 420 ms and 15.8 MB | 2.4 ms and 40 kB |

- **A world that stood still for 38 s,** and an invitation asked for from another window meanwhile: 0.84.1 lost its lock and would have closed without saving. Now it keeps it, and the admin tool says that nothing was done.
- **After a restart** a real client was back 13 s after the server went, and 25 s after it was killed. Nothing was typed.
- **Power cuts,** simulated by copying a virtual ext4 disk in mid-play, 60 travellers: 0.84.1 lost all 60 at the first cut while they were new, twice out of twice, and none at the later ones. With a disk that is slower to write down (`noauto_da_alloc,commit=15`) it lost all 60 at each of four cuts. With this work none were lost in eight cuts, four of each kind, and its oldest save was 4.7 s old.

### The five battles

`sh tools/battle.sh` puts bots round one elder mossback, or among hounds, on open ground at Holt East, in the server's own code and without a network. Nobody drops out: whoever is nearly down gets strength, and a fallen hound is replaced. So it says what a battle costs, and nothing about who would win. A step may take 16.7 ms.

| Battle | A step, on the cloud core | Of full speed | Fighting at any moment | Sent to each | Digest |
| --- | ---: | ---: | ---: | ---: | --- |
| 100 people, one elder mossback | 8 ms | 100% | 14 | 15 kB/s | `0bb3b677` |
| 200 people, one elder mossback | 17 ms | 95% | 14 | 23 kB/s | `ed2101b5` |
| 100 people, 100 hounds | 25 to 28 ms | 57% | 44 | 52 kB/s | `18ad9fe9` |
| 100 people, 300 hounds | 68 to 71 ms | 23% | 39 | 67 kB/s | `9e19d341` |
| 200 people, 300 hounds | 91 to 93 ms | 18% | 53 | 71 kB/s | `5b1f2741` |

Two runs each. "Of full speed" is on the computer as it was at that moment, a little slower than the usual cloud core. The last battle took 85 to 87 ms for the [review](review-0.84-scale.md#a-giant-or-an-invasion) with an earlier form of this test.

- **On another computer** each line also says what the 2.1 GHz cloud core would have taken, so that lines from a Mac can be compared with this table.
- **The last word of a line is a digest** of where everybody stood in the end and how they were. Two runs give the same one. A change that only makes the server faster must leave it as it was. If the rules change on purpose, it changes too.
- **One of your own:** `sh tools/battle.sh many=150 foes=80 creature=wolf`. **Where the time goes:** `sh tools/battle.sh where many=100 foes=300`.

**With 100 people and 300 hounds** 32 of 74 ms are `move_creature` in [encounter.gd](../game/encounter.gd), which keeps the hounds out of each other, and 6 are `contact`, their bites. That is where native code would begin.

**Play is as it was.** The first and the third battle end on the same digests on 0.84.1, on 0.86.0 and here.

### Checks

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures on 0.84.1 before, on 0.84.1 with this work, and again joined with 0.86.0: the seven core suites, accounts, sharing, `select -- client`, `chat -- client` and respawn, and `life.sh`, `shared.sh` and `online.sh`. Also 0 failures after: scribe, steady and `returning.sh`, and on the joined version wire, clothes and stall.

**Once more on what went to `main`,** with the test of eyes that lie: 0 failures in all of these and in daze. `shared.sh` failed once, at "two travelers ready", just after the test computer had been restarted, and passed both times it was run again. Its server waits 17.5 s for two players, and a computer with nothing loaded yet can need longer.

**Expectations changed on purpose.** Protocol 78 with two new messages, `S_CAME` and `S_SHARES`. A server that closes is no longer the end of a visit: the game waits for it. `online.sh` expects both.

**Not tried:** a Mac, Windows, an exported server, a real power cut, and a real crowd all coming back at once.

## After 0.87 · Lessons for the asking

**Change.** **S** and **Shift+S** in solo play ([status](project-status.md)). Nothing shared play uses is touched.

**Added to `tests/training.gd`:** every skill of both paths is trained past 60 ranks or to its cap, and the ledger can be saved after every press. A set goes on by itself, creatures still teach afterwards, and what is past a cap is saved practice. The key does nothing for the fallen or online.

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** Before and after: 0 failures in the seven core suites, `training`, `system`, `landmarks` and `life.sh`. After it also in `content`, `wire`, `kindling`, `leaning`, `untraining` and `teachers`. In a real solo game under Xvfb, 21 lessons in Force were there again when the save was read back. The ledger and the Keys page were looked at in renders.

**Joined with the test of eyes that lie, 26 December.** That took **D**, which this had first, so this is on **S**. Online **S** still shares. 0 failures again in the seven core suites, `training`, `system`, `landmarks`, `daze`, `wire`, `content`, `sharing`, `select` and `life.sh`. The Keys page was full, so the three keys for a concept look share a line.

**On what went to `main`, joined with 0.87.0:** 0 failures in all of these again, and in `accounts` and `shared.sh`. `online.sh` was not run: nothing of this is in the server.

**Needs the Mac.** Whether one and ten are the right steps for trying builds.

## 0.88 · The first native code

**Change.** Who is in whose way, and who is near whom, can be worked out by a small library in Rust on a server that has it. [How it works](technical-architecture.md#the-native-part-of-a-big-battle). One sum in `advance` in [world.gd](../game/world.gd) is also done in a better order, for every server. Play itself is as it was.

### New tests

| Run | What it does | Time |
| --- | --- | ---: |
| `sh tools/native.sh` | Builds the library. It needs Rust | Some minutes the first time |
| `sh tools/melee.sh` | Library against scripts. First `tests/melee.gd`: 90 creatures of every kind and 14 people thrown together at random 300 times, 75,009 comparisons to the last bit. Then ten battles of 40 against 60, each with another kind of creature, fought both ways | 45 s |

`tests/melee.gd` says "no native part to compare" and ends with 3 if nobody has built it. That is not a pass. To see that it notices, the script was changed on purpose in small ways: a creature that may be hit under water, spacing a thousandth less, a reach a thousandth shorter, and a choice of target worth .088 where it is .09. Each was caught. Differences ten times smaller than that in the choice of target were not.

### Measured

Linux, Godot 4.7.2 (editor build), 26 December 2026, the same cloud computer as for 0.87. A step may take 16.7 ms. All in one run after another, on the cloud core.

| Battle | 0.87.0 | 0.88 on scripts alone | 0.88 with the library | Digest, all three |
| --- | ---: | ---: | ---: | --- |
| 100 people, one elder mossback | 8 ms | 8 to 9 ms | 8 to 9 ms | `0bb3b677` |
| 200 people, one elder mossback | 17 ms | 19 ms | 17 to 18 ms | `ed2101b5` |
| 100 people, 100 hounds | 25 to 28 ms | 26 to 27 ms | **14 to 15 ms** | `18ad9fe9` |
| 100 people, 300 hounds | 68 to 71 ms | 60 ms | **23 to 24 ms** | `9e19d341` |
| 200 people, 300 hounds | 91 to 93 ms | 77 ms | **41 to 44 ms** | `5b1f2741` |

- **Every battle ends as before,** with everybody in the same place.
- **An ordinary evening gains nothing.** An exported server with 100 real encrypted clients hunting all over took 14.4 ms a step with the library and 14.3 without, at 60 steps a second both times. There is no crowd in which to look for anybody.
- **What is slow now,** with 200 against 300, in a step of 42 ms: telling everybody what they see, 14 ms. Copying travellers to be saved, 5. The rest is spread thin over how people walk and creatures choose.
- **People are pushed a long way in a crush.** Up to 5 m in one step with 100 hounds, 4 m with 300. That was so before. It is why a list of only the nearest would have been wrong now and then.

### Checks

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures on 0.88.0: the seven core suites, accounts, sharing, `select -- client`, `chat -- client`, respawn, scribe, steady, wire, clothes, stall, danger, wild, tempers, creatures, archery and care, and `life.sh`, `shared.sh` and `online.sh`. In those last two the server had the library. Once more, with 0 failures, after joining the smoother start of the eyes that lie from `main`, and chunking and daze as well. And again on what went to `main`, with the lessons for the asking: 0 failures in all of these and in training, system, landmarks and `melee.sh`.

**An exported Linux server** started with the library, without it, with `native=off` and with a library that isn't the right one, and closed as it should each time. A library cut short took it down at first, which is why there is now a `.sha256` to check. Since then it says that the library is damaged and goes on without.

**Not tried:** building it on a Mac, on Windows or for ARM. The whole of `tools/package.sh`, because only the Linux template was at hand. A battle of real players.

## 0.88.1 · A battle to stand in

**Change.** A big battle with a window, to see and to measure. It found two faults in the game itself, a crash and a crowd that couldn't be drawn, and both are mended.

### The battle

**Battle Kettlewick.command** asks how many people, how many hounds (1 is a giant) and whether to walk about in it or have it measured. Since 1 January it can also measure [how many figures a computer can draw](#how-many-figures-a-computer-can-draw). It starts two programs, as in real play:

- **A development server** in the visit's folder, with bots for people. They are dressed and practised as real ones are, and every fourth heals. Fallen hounds are followed by others from outside, so it never ends. It uses the native part if that is built.
- **The game itself,** which signs in and is set down in the middle. It draws and works out all it would in play.

A line every ten seconds, on the screen and in Terminal. The second line in Terminal says what it is made of:

| It says | It is |
| --- | --- |
| frames a second, 95 in 100 within so many ms, the longest | How smooth it is. 60 a second is 17 ms |
| people and creatures in view, the world at so many of 60 | How much there was to see, and whether the server kept up |
| ms of 16.7 to move everybody | The game's own step, 60 times a second. **Over 16.7 it can't keep up,** whatever the graphics |
| ms to draw them, and on the graphics chip | Each picture. The chip's part is left out where Godot can't tell |

Measuring starts on open ground out of sight, to compare with, then takes the battle from as far out as the game zooms, at each level of detail. It draws as often as it can, not only as often as the screen changes. It waits until everybody is there, and measures again if the server was lost meanwhile. `tests/battlefield.gd` has the other choices, one of them for a computer without a graphics chip (`blind`).

### Measured

Linux, Godot 4.7.2 (editor build), 26 December 2026, the same cloud computer as for 0.88. It has no graphics chip, so this is only the step, which may take 16.7 ms. Zoom 18, everybody dressed.

| Battle | The step | Of it, other people | Creatures |
| --- | ---: | ---: | ---: |
| Open ground, nobody near | 1 ms | 0 | 0 |
| 20 people, 20 hounds | 9.5 ms | 6 | 1.5 |
| 50 people, 50 hounds | 16 ms | 10 | 4 |
| 100 people, 100 hounds | 25 to 33 ms | 22 | 8 |

**Nothing here says how fast a Mac is.** If an M1 does this work two to three times as fast *(a guess)*, 100 against 100 take 8 to 17 ms there, so it may just fit or just not.

### The two faults

- **A crash.** A blow is seen to land a moment after the swing, and the game asked the one who struck what they had in their hand. If they had gone out of sight by then, all of Godot went down. It happened in the first battle, 40 against 40. `tests/blows.gd` has it now, and crashes on the old code.
- **Too many values.** The renderer has room for 256 things with a shader value of their own. A dressed traveller took 3.9 on average, one in the painted outfit 1.2, each creature one. In the square 50 dressed others were drawn right and 60 were not. With 100 hounds about it would be about 40, by the same sums. **Crowd Kettlewick.command** with its usual 60 was such a crowd. Now none of these takes any, and `tests/water.gd` keeps it so.
- **It looks as it did.** 28 dressed people of all bodies, running, and 24 creatures, some of them struck, from near and far: not one dot differs between the old code and the new.

### Checks

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures in the seven core suites, accounts, sharing, `select -- client`, `chat -- client`, respawn, scribe, steady, wire, clothes, stall, danger, wild, tempers, creatures, archery, care, chunking, daze, training, system, landmarks, guise, blows and water, and `life.sh`, `shared.sh` and `online.sh`. `shared.sh` failed the first time, because it reads who struck a blow, and that had changed its name. All five battles of `sh tools/battle.sh` end with the same digests as in 0.88.0.

**Battle Kettlewick.command** was run on Linux from start to end, measuring, with a stand-in that opens the window unseen. It closed its server, and the player's folder held nothing afterwards but Godot's log.

**First try on the Mac, 26 December: it never got to the battle.** The window stood at the gate and said that 192.168.40.186 isn't answering. The launcher named only the port, so the game took the address from the server last joined on that Mac. It had only been tried with an empty profile here. Both **Battle Kettlewick.command** and the two windows of **Kettlewick.command** now name this computer's own address each time. Tried on Linux with such a profile: the old launcher fails the same way, the new ones get in, and the saved server stays as it was. `select`, `chat`, `accounts`, `sharing`, `shared.sh` and `online.sh` have 0 failures with it.

**Needs the Mac.** All that counts: how many frames a second, and whether such a fight can be played.

## Something in the Blackspruce · the body only

Step 1 of 3. Only how it looks and moves; nothing about it crosses the network yet. Linux, Godot 4.7.2, after the change. No run was made on the unchanged branch for comparison.

| Check | Result |
| --- | --- |
| route, combat, traveler, hunt, replay, settlement, respawn | 0 failures. The seeded replay is unchanged. |
| creatures, wild, hive, blows, wisp, content | 0 failures |
| `sh tools/life.sh` | passed |
| `tests/fauna_art.gd` | 0 failures. It now holds the new form too: one skinned mesh, 2,992 triangles, 38 bones, every pose finite, the pieces lie about for nine seconds and then are gone. |
| `tests/grafted_views.gd` | Pictures and two films to judge by eye. Not pass or fail. |

**Twenty of them in sight,** 1280 × 720, night with a torch, software drawing on Linux: 286 draw calls instead of 180, 670,000 triangles instead of 476,000, and 1.7 to 2.1 ms a frame to move their limbs.

The Mac's frame rate is unknown until it's tried.

**The first one seen.** `tests/grafted_start.gd`, software drawing, no remembered shaders, an ordinary frame 1,200 ms. Without making ready, the frame in which they come is 1,620 ms longer than that. With [grafted_ready.gd](../game/grafted_ready.gd) the longest is 590 ms, in three parts, and all of it falls before anything can be seen. One run each. What a Mac feels is unknown.

**Joined with main 0.87.0** and run again: the same suites, daze and life, 0 failures. Not run: accounts, sharing, select, shared and online, because this changes nothing that is sent or saved.

## Something in the Blackspruce · the invisible ones

The creator, on a Mac, 27 December: "i'm getting some grafted showing up as invisible", "it's invisible ones coming up and attacking me".

- **Cause, reproduced on Linux:** the last Shift+W. The preview keeps the clearing's own creatures out of sight. As it ended it ran once more, after the traveller had been moved to the real stones, and hid everybody there for good: 20 of 20 near. Solo only, only after that preview, and until the game was closed.
- **A second fault:** the grass lay down round those that are up in the trees as well, so an empty path gave away where they were.
- `tests/grafted_seen.gd` goes through the preview and then a night among the real ones in the game itself. It failed on both before, and holds now: whoever is about is drawn, whole and in the right place, and whoever is up a tree leaves no mark.

## Something in the Blackspruce · warm and cold

Version 0.90.0, protocol 81. The creator, after playing 0.89.0: "works great!" And on what didn't fit the story: "Yes, match the story".

- `tests/shun.gd` has three new parts, 0 failures: how far a torch calls and that it calls one lot only; what stands in blue light, who is noticed, what is told; what undoes it (a torch, an ember, a blow, the light going out, morning).
- [Crossing a clearing by blue light](bestiary.md#how-strong-beside-its-neighbours), eleven rows of forty. Bots are clumsy: in 6 to 8 of 40 they stuck on a tree on the way round.
- The first try was the wrong way round: they stand on the ground by blue light, so a blunder cost more than running through in the dark. Now one that was waiting takes 3 seconds or more to be up.
- They could hardly be seen by blue light. Now all of it catches some. Looked at with OpenGL and with Mobile on Linux.
- **On the Mac, solo:** Shift+F3 lends a blue light. Then look whether you can count them by it.

## Something in the Blackspruce · joined with Metal

Version 0.89.0, protocol 80, all three steps on main 40a5be5e. Linux, Godot 4.7.2.

- 0 failures: tone, dragged, shun, fauna_art, grafted_start, the seven suites, respawn, creatures, content, chunking, wisp, daze, water, blows. `tools/online.sh`, `tools/shun.sh` and `tools/dragged.sh` passed. The thread's shader changed after that; tone, fauna_art and grafted_start ran again.
- **Drawn both ways on Linux:** `grafted_views.gd` with OpenGL and with `--rendering-method mobile` on a software Vulkan. The pale heads, the pull and the furrow look the same. The thread turned into a row of beads with Mobile and has a rule of its own there now. This is Vulkan and not Metal, so a Mac still has to show it.
- **Not ours, but seen on the way:** by day the spruces round a clearing (5648, 3390) come out far darker with Mobile than with OpenGL. `dragging` in `grafted_views.gd` shows it in `furrow-day.png`.
- **On the Mac, look at** the row of pale heads at the edge of a torch's light, the hair-thin thread by the flame, and the furrow by torch and by day.

## Something in the Blackspruce · the dragging

Step 3 of 3, in 0.89.0 with the other two. Linux, Godot 4.7.2. Not tried on a Mac.

| Check | Result |
| --- | --- |
| `tests/dragged.gd` | 0 failures. The first moments; a friend near; a friend coming; light; morning; an arrow; going to ground; as a light; the furrow, what is told of it and how it goes. Then 96 bodies, twelve round each clearing: half went the whole 60 m, and a walker could follow every one. |
| `sh tools/dragged.sh` | A real server and two real clients. Mara was dragged 37 m as a light and saw nothing pulling. Thorn, far off, was told nothing. Then Thorn found Mara by the furrow alone. |
| the seven suites, creatures, wild, hive, blows, daze, tempers, danger, accounts, sharing, care, chunking, walks, wisp, lagoon, haul, content, shun, fauna_art, grafted_start, picture | 0 failures. picture ends with its usual lines about resources. |
| `tools/shun.sh`, `online.sh`, `shared.sh`, `life.sh`, `wisp.sh` | Passed. After them the list of stones was mended (it kept old worlds in memory); dragged, daze, shun, chunking, wisp and `tools/dragged.sh` ran again. |

The furrow and the pull were looked at in renders, close up, by day and by torch. Joined with main 6468be7b, and given a sound: dragged (now also in solo play, with one scrape for each pull), blows, thunder, chunking, shun, content and `tools/dragged.sh` ran after that, 0 failures. Nobody has listened to the scrape yet: only its loudness is measured.

## Something in the Blackspruce · how it hunts

Step 2 of 3, version 0.89.0, protocol 80, joined with main 0.88.1. Linux, Godot 4.7.2. Not tried on a Mac.

| Check | Result |
| --- | --- |
| `tests/shun.gd` | 0 failures. Torch, rain and shadow; leaning on a stone; which are stones, over eight days; what is told by day and night; the edge of the light, the dart from behind, the dark; one for a light; the ember; being shot at; where the dens lie. |
| `sh tools/shun.sh` | A real server and two real clients at night. Neither was told of one it couldn't see. It was heard first, had no name, and came when the torch went out. |
| `tests/shun_fights.gd` | The [strength tables](bestiary.md#how-strong-beside-its-neighbours). Bots, forty fights a row, all eight clearings. |
| route, combat, traveler, hunt, replay, settlement, respawn, creatures, content, wild, hive, wisp, blows, daze, tempers, danger, care, chunking, water, fauna_art, grafted_start, accounts, sharing, `select -- client` | 0 failures. respawn found stones lying half in one another, and a grouse under one. Mended, then respawn, shun, creatures, wild, tempers, replay, hunt, fauna_art and `tools/shun.sh` once more. |
| `sh tools/life.sh`, `sh tools/shared.sh`, `sh tools/online.sh` | Passed, before that mend. |
| `sh tools/melee.sh` | The native part and the scripts end the same, in 75,009 sums and ten battles. These creatures are not among the ten. |
| `tests/walls.gd` | 5 failures, the same five as on main 0.88.1 without this work. |

### On the Mac

**What the creator sent,** 26 December, M1 Air, measured by **Battle Kettlewick.command**, 100 against 100 at 1920 × 1080: 80 frames a second on open ground, 1 to 2 in the battle, the same at every level of detail. 13 to 26 ms to move everybody, 410 to 497 to draw them.

**Why.** Measured the same day on the same Mac with a probe that is not in the repository. The Compatibility renderer puts every animated piece into its pose with a pass of its own, on every frame (`update_mesh_instances` in Godot's `mesh_storage.cpp`), and one more for each blend shape in use. A dressed person has six or seven such pieces. By Apple's OpenGL each pass costs about 0.4 ms.

| One frame, in ms | OpenGL, as the game is | Metal (`--rendering-method mobile`) |
| --- | ---: | ---: |
| Open ground | 13 | 9 |
| 20 people, 20 hounds | **168** | **14** |
| 100 people, 100 hounds | **577** | **146** |
| The same, nobody moving | 29 | 19 |
| The same, one piece on each person | 228 | 137 |

- **It is not the triangles, the shadows or the level of detail.** The same picture with everybody standing still takes 29 ms.
- **OpenGL by way of Metal (`opengl3_angle`) is no way out.** It waited for the graphics chip at nearly every draw, and wasn't in the world after four minutes.
- **What is left with Metal is mostly our own.** A slow frame has to make up for lost time with up to eight steps, 14 ms each, and poses everybody again in each of them. That is 110 of the 146 ms.
- **With Metal it looks nearly the same, not quite.** Seen in one picture only: the hounds are grey instead of brown and black, and the light is flatter. Nothing else has been looked at: water, night, caves, indoors, the crossing.

**Still to be judged by hand:** whether such a fight can be played.

## Macs draw by Metal

**Change, after 0.88.1.** Macs draw by Godot's Mobile renderer and Metal, matched to look as the game looks with OpenGL. Everybody else draws as before. [How](technical-architecture.md#macs-draw-by-metal). Nothing about play, saves or what is sent has changed, so 0.88.1 with and without it play together.

### On the Mac, before and after

**Battle Kettlewick.command**, measured, on the creator's M1 Air at 1920 × 1080, 26 December 2026, on `main` at `40a5be5e`. Frames a second:

| | OpenGL, before | Metal, now |
| --- | ---: | ---: |
| Open ground | 80 | **108** |
| 100 people, 100 hounds, Max | 1 | **11** |
| High · Medium · Low | 2 · 2 · 2 | **9 · 9 · 8** |
| 20 people, 20 hounds, Max | 6 | **72** |
| High · Medium · Low | not measured | **84 · 84 · 87** |

- **To draw 100 against 100 took 411 to 497 ms a frame, and takes 6 to 16 now,** 59 in the run on Low, which nothing explains yet.
- **What holds the big fight back is our own step.** To move everybody takes 12.4 to 13.5 ms of the 16.7 there are, sixty times a second. Too little is left to draw in, so the game falls behind and does up to eight steps for each picture. With 20 against 20 it takes 6.
- **The level of detail makes no difference** in the big fight, for the same reason.
- The first number for 20 against 20 comes from the probe described [above](#on-the-mac), the others from the launcher.
- **A false alarm:** "nobody answers", and then the battle came. The first start with Metal stood still for longer than the 30 seconds that allows. Only time in which somebody could have answered counts now.

### The freeze

A small project that does nothing but read files and throw materials away, run on the creator's M1 Air with Metal, 26 December 2026:

| | Slots for background work | Result |
| --- | --- | --- |
| Eight files at once, as the game did | 2 | **Froze for good** in 2 of 3 runs, once in the first round and once in the 34th. The third got through only 12 slow rounds |
| Two files at once | 2 | 1,500 rounds without a freeze |
| Two files at once, more slots: **as the game does now** | 7 | 1,500 rounds without a freeze, and it closed as it should |

The game itself came to a stand here on Linux with the same renderer before the cure, in two picture runs: in a storm and in the hive. Both get through since.

### How long it takes to start

The loading screen on the same Mac, playing alone, 1280 × 720, with `main` as it was:

| | First start | Second start |
| --- | ---: | ---: |
| OpenGL | 14 s | 11 s |
| Metal | 20 s | **5 s** |

The very first start with Metal on that Mac, some hours before, took about a minute and a half. macOS keeps some of that work, so it couldn't be measured again.

### The same picture

Taken with both renderers on Linux and laid side by side, about 130 pairs: the square and the pier at noon, dusk, by moonlight and by torch; indoors, the ship, snow and a storm, the hive, the lighthouse, the forge, felling, fishing, Tibb, the mirror, clothes, hands, wisps, the eyes that lie. **Mostly 1 to 10 shades of 255 apart on average,** and by eye the same. Metal's darkest greens and blues are a little lighter. Metal on the Mac and its stand-in on Linux gave the same shades in two small scenes.

- **OpenGL's picture is as it was before.** Five places from this version and from `main` differ by 0.3 shades at most, and two runs of `main` by 0.2: fish and waves move.
- **Not compared:** the mayor's house and the caves other than the hive. The needs, the mirror and the eyes that lie only in part, because the stand-in is slow.
- **On a Mac nobody has judged the matched look yet.** The battle ran with it, without errors.

A new picture script should wait a few drawn frames before its first picture with Metal's stand-in, or the sun is missing from it. The game's loading screen does so already.

**Linux, Godot 4.7.2, isolated saves, 26 December 2026.** 0 failures in the seven core suites, `life.sh`, accounts, sharing, `select -- client`, `chat -- client`, `online.sh`, respawn, scribe, steady, wire, danger, wild, tempers, creatures, archery, care, clothes, stall, chunking, daze, landmarks, water, splash, display, tiles, cabin, ember and the new `tone`, which looks at all 89 shaders, the strength of the lamps and the reading of files. `shared.sh` ran out of time while the players were still loading, once with pictures being made at the same time and once just after the computer had started. By itself it has 0 failures.

## Everybody posed once a picture

**Change, after 0.89.0.** The step moves people and creatures, the picture poses them. [How](technical-architecture.md#a-step-moves-a-picture-poses). Nothing about play, saves or what is sent has changed.

**Battle Kettlewick**, measured, on the slow test computer, 26 December 2026. It has no graphics chip, so nothing was drawn: this is only what the computer has to work out. Each battle was run before and after, one at a time.

| | Before | Now |
| --- | ---: | ---: |
| 100 people, 100 hounds: a step | 33.3 ms | **4.3 ms** |
| Poses and the rest, for each picture | 4.7 ms | 37.6 ms |
| Pictures a second | 3 | **13** |
| 20 people, 20 hounds: a step | 10.2 ms | **1.8 ms** |
| Poses and the rest, for each picture | 1.1 ms | 3.7 ms |
| Pictures a second | 127 | **170** |

- **Where a step went before,** at 100 against 100: 17 ms to pose the other people, 8 to pose the hounds, about 3 to move everybody. Nearly a third of that for people was their name tags, which asked where the mouse was, once for each of them. Now it is asked once.
- **Joined with 0.89.0,** one more run of 100 against 100 each: 3 pictures a second on `main`, 11 with this, and a step went from 31.9 to 5.0 ms.
- **The world on the player's screen keeps its pace again.** At 3 pictures a second it had run in slow motion, a little over half as fast as it should.

**On the creator's M1 Air,** the same launcher at 1920 × 1080 with Metal, 27 December 2026, at `ecaa2856` (this change on 0.89.0). Before is [26 December](#on-the-mac-before-and-after), at `40a5be5e`. Frames a second:

| | Before | Now |
| --- | ---: | ---: |
| Open ground | 108 | 108 |
| 100 people, 100 hounds: Max · High · Medium · Low | 11 · 9 · 9 · 8 | **27 · 28 · 27 · 27** |
| A step there | 12.4 to 13.5 ms | **4.5 to 4.7 ms** |
| 20 people, 20 hounds: Max · High · Medium · Low | 72 · 84 · 84 · 87 | 72 · 83 · 83 · 86 |
| A step there | 6.2 ms | **2.3 ms** |

- **About three times as fast in the big fight.** 40 to 50 had been the guess, so the guess was too high.
- **The small fight gained no frames.** It hardly ever had to catch up. Its slowest pictures are a little quicker: 95 in 100 within 17 ms on Max, 21 before.
- **A picture of the big fight takes about 36 ms now:** some 10 for the steps that fell due meanwhile, 16 to pose and draw everybody, and 10 that these figures don't cover. On open ground 8 are not covered either. Waiting for the graphics chip is likely, but not shown: Metal gives no figure for it here. *Since 1 January the battle [tells them apart](#how-many-figures-a-computer-can-draw). On Linux, where nothing is drawn, much of it was joints.*
- **The level of detail still makes no difference** in the big fight.
- **Not quite alike:** this time the Mac ran on its battery, last time on mains. Open ground came out the same.
- **The private server beside it ran at 46 to 50 of 60 steps** in the big fight, with a hundred bots on the same Mac and without the native part. So everybody moved in slight slow motion. Real players have their server elsewhere.

`tests/poses.gd` is new. Twins go through the same movements, one posed on every step and one once a picture:

| Steps to a picture | Poses | Joints apart, walking | Standing |
| ---: | ---: | ---: | ---: |
| 1 | 175 of 175 | 0 | 0 |
| 2 | 88 | 9 cm, 3% of a stride | 0 |
| 4 | 44 | 5 cm | 0 |
| 8 | 22 | 3 cm | 0 |

That is somebody close by, whose cloak hangs up to 9 cm differently as well. Hounds, rodents, herons, spiders, seals and wisps are the same with a picture for every step, and within 18 cm with four or eight. What hunts in the Blackspruce, with its trunk and its thread, came with 0.89.0 while this was being made. It is moved the same way now: through two whole lives, down a trunk, hunting, hauling, up again and falling apart, every bone of it was exactly where `main` had it. With eight steps to a picture it is within 20 cm once their strides are lined up, and as high up the trunk to the centimetre. Its hands may set out up to half a stride later. It also holds the game itself up, and sees that all the steps it missed go into one pose.

**Linux, Godot 4.7.2, isolated saves, 26 December 2026, joined with 0.89.0.** 0 failures in the seven core suites, `life.sh`, `online.sh`, `shared.sh`, `tools/shun.sh`, `tools/dragged.sh`, accounts, sharing, `select -- client`, `chat -- client`, `company -- client`, respawn, dragged, shun, grafted_start, content, scribe, steady, wire, danger, wild, tempers, creatures, archery, care, clothes, stall, chunking, daze, training, system, landmarks, tone, splash, display, tiles, cabin, ember, voyage, hive, folk, hearths, outlook, raising, muse, night, coach, carriage, moonlight, tibb, felling, fishing, blows, facing, delivery, smooth, lagoon, water, walks, haul, picture, thunder, wisp, fauna_art and the new `poses`.

- **`draw -- client` and `forge`** passed before it was joined with 0.89.0, and were not run again.
- **`archery` failed on `main` too.** It shot every kind of creature and wanted an answer, and the one in the Blackspruce is a stone while it is folded up. Now it shoots one that is up, and sees that the stone gives nothing away. The game itself was right.
- **`hands` fails one check here,** with this change and without it: ten people at eight works should add under 0.3 ms to the server's step, and add 0.42 on this slow computer.
- **`hive_fights` was stopped** after 200 seconds, with nothing failed until then.

**Joined with 0.90.0, 27 December 2026,** and run again on Linux with 0 failures: the seven core suites, `life.sh`, `shared.sh`, `online.sh`, `tools/shun.sh`, `tools/dragged.sh`, accounts, sharing, `select`, `chat` and `company -- client`, poses, respawn, dragged, shun, grafted_start, content, fauna_art, creatures, blows, tone, wisp, daze, tempers, danger, wild, hive, care, clothes, stall, chunking, training, system, landmarks, facing, delivery, smooth, scribe, steady, wire, archery, lagoon, water, walks, haul, picture, moonlight, night, coach, splash, display, tiles, cabin, ember, voyage and folk. The Moon's blue light on what hunts in the Blackspruce is eased the same way as the flame's, and with a picture for every step it is exactly as in 0.90.0.

## How many figures a computer can draw

**A test only, 1 January 2027.** Nothing in the game has changed, nor its version. It is all in `tests/battlefield.gd`, and **Battle Kettlewick.command** offers it as `n`. [Why](decisions.md#1-january--only-the-nearest-drawn)

It draws everybody, then only the nearest 100, 60 and 40, then nobody, then everybody again. Whoever is left out is neither posed nor drawn, but is still told of, moves, bites and stands in the way. So the numbers say what a cheaper figure in their place could save at most.

**On the Mac, about three minutes.**
1. Double-click **Battle Kettlewick.command**. Press Return twice, for 100 against 100.
2. Type `n` and press Return. Touch nothing until the window closes. Hounds and people will vanish while it measures. That is the test.
3. Copy everything that begins with "Battle" and send it. The table at the end is what counts.

**Reading the table.** Milliseconds for one picture, where 16.7 is 60 a second:

| It says | It is |
| --- | --- |
| steps | Moving everybody, for as many steps as fell due |
| told | Taking in what the server says |
| poses | Working out what everybody looks like |
| joints | Godot moving every joint to fit, which it does after everything else |
| drawing | Godot's drawing, with any waiting for the graphics chip |
| rest | What none of these cover |

If the first and the last line differ much, the Mac grew hot meanwhile, and the lines between are a little too slow.

**Measured on Linux,** Godot 4.7.2, 100 against 100, zoom 22, four seconds a line where the Mac gets ten. No graphics chip, so nothing was drawn:

| Drawn | People, hounds in view | Pictures a second | A picture | Steps | Told | Poses | Joints | Rest |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Everybody | 100, 91 | 17 | 58.5 ms | 13.4 | 2.5 | 32.1 | 5.6 | 5.0 |
| The nearest 100 | 83, 16 | 30 | 33.5 ms | 8.1 | 1.4 | 17.4 | 3.6 | 3.0 |
| The nearest 60 | 55, 3 | 49 | 20.2 ms | 4.8 | 0.7 | 10.6 | 2.3 | 1.9 |
| The nearest 40 | 39, 0 | 73 | 13.7 ms | 3.2 | 0.6 | 6.9 | 1.7 | 1.3 |
| Nobody | 0, 0 | 204 | 4.9 ms | 1.2 | 0.2 | 2.0 | 0.7 | 0.8 |
| Everybody again | 100, 94 | 18 | 54.6 ms | 12.3 | 2.3 | 29.9 | 5.3 | 4.8 |

- **The hounds go first.** People stand closest to people, so of the nearest 60 only 3 were hounds.
- **The whole fight is on one screen.** In an earlier run 197 of 200 were in view, and the hundredth nearest stood 7.3 m away.
- **The server gains nothing.** It ran at 26 to 36 of 60 steps here whatever was drawn, beside the game on the same four cores and without the native part.

**Tried:** the launcher from start to end with `n` and with `m`, with a stand-in that opens the window unseen. Pictures of 40 against 40 with everybody, the nearest 40 and nobody: whoever is left out leaves no name, bar or shadow behind. Drawn in software with 12 against 12, draw calls fell from about 600 to 255 with nobody, and the drawing was counted where it belongs. The game's own suites were not run, because no file of the game changed. **Not tried on a Mac,** which is the point of it.

## A canoe to try

**Solo.** From `game/`: `XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 60 -s tests/canoe.gd`. Half a minute. It says "failures 0", and checks:

- **The feel:** no more than its top speed, slow to gather way, a glide of about 21 m from full speed, about in five seconds and an arc.
- **What stops it:** straight at the large islet from twelve sides and away again, ten blind minutes along the shores without once leaving the lake or sticking, the running water in the south-west from three sides, the edge of the land in the north.
- **Every body** in the game, sitting: both hands on the paddle, the blade in the water when it pulls.
- **Getting out of it in every way:** ashore, onto an islet, F9, falling, R, quitting, a lake that freezes. Afterwards the traveller is as before: walking, torch, hands and all that hangs on them.

`tests/canoe_views.gd` makes pictures and films of it. How is written at its top.

**Linux, Godot 4.7.2, 28 December.** 0 failures in each of these, on the version without the canoe and again with it: route, combat, traveler, replay, hunt, `life.sh`, landmarks, content, tone, water, weather, walks, smooth, stride, steady, display, voyage, archery, daze, moonlight, wisp, leaks, poses, plots and fishing.

- **`shared.sh` was run only with the canoe,** with 0 failures.
- **After the wake was made smaller,** which is five numbers in `trip.gd`, the canoe's own test, route, combat, traveler, replay, hunt, plots and fishing were run once more. The rest were not.
- **Joined with 0.92.0 the same day,** run again with 0 failures: the canoe's own test, route, combat, traveler, replay, hunt, `life.sh`, `shared.sh`, landmarks, content, tone, voyage, fishing, walks, water and archery.
- **Not run:** accounts, sharing, select and `online.sh`.
- **Not tried on a Mac:** how it feels under a real hand, how smoothly it runs and the colours by Metal. Nobody has heard the sounds yet, not even here.

## 0.91 · Born to it, together

Version 0.91.0, protocol 82, archive 30 as before. The creator, after trying the peoples alone: "Feels good. Lets merge it". `online` in peoples.json is `true`.

**Linux, Godot 4.7.2, isolated saves, joined with main 22581525: 0 failures** in the seven gameplay suites and `life.sh`, accounts, sharing, select, born, voyage, chunking, wire, picture, scribe, identity, care, ember, giving, kindling, training, teachers, untraining, raising, first_ranks, halfway, leaning, balance, group, hive, hive_fights (all three parts), prey, shun, grafted_seen, dragged, three, daze, fishing, moonlight and some forty more, and in `born.sh`, `shared.sh`, `online.sh`, `ember.sh`, `chest.sh`, `coach.sh`, `moon.sh`, `wisp.sh`, `shun.sh`, `dragged.sh`, `forge.sh`, `fishing.sh`, `snow.sh`, `returning.sh`, `tibb.sh` and `hands.sh`.

- **Nobody from before changes.** Every number training gives, for 1,200 mixtures and for seventeen travellers of the 0.62 game in eight bodies each, is the same to the last digit as with 0.90.0.
- **A fault found on the way, only in the two windows of Kettlewick.command.** They put a newcomer ashore at once, and did the same to somebody who had asked Tarn for one more crossing: back as a Human, with the one crossing spent. Now whoever sails again may choose. `born.sh` failed on it before and holds now.
- **Three tests knew only travellers with 100 Health** or an empty log and were put right: `shared.sh`, `moonlight.gd` and `born.sh`, which no longer has to turn births on.
- **Three embers beside two and a Healer,** all of one people: [the rule holds for all seven](peoples.md#three-embers-or-two-fighters-and-a-healer), and three Knotts come nearest.
- **Not run:** `melee`, which needs the native part built (it does no sums a birth changes), and `walls`, `relief` and `expedition`, known to fail.

**Needs the Mac.** Two people of different peoples together, and whether Tarn's words are plain enough.

## 0.92 · Bait and lures

Version 0.92.0, protocol 83, archive 30 as before. The creator, of fishing with skill, the ash rod and the lower prices: "it's good enough to work on progression with". [What was measured](crafting/fishing.md#bait-and-lures).

- **`tests/fishing.gd` has a part `tackle`:** what **Q** does and doesn't do in the middle of a cast or a fight, what is used up and when, that nobody without a rod is offered any, that Tarn refuses a lure to a beginner and a full satchel is told so before paying, and that the hook is remembered at the next water.
- **`-- waters place=river hour=22 able=30 hook=bait minutes=20`** compares what comes to each hook. It runs only when named.
- **`tools/fishing.sh`:** with a real server Mara changes to bait with **Q**, and Thorn sees it on the float.
- **Pictures of all three floats, the satchel and Tarn's window** were looked at, on Linux.
- **Tarn's two new answers were too long for the window.** The test that measures them said so, and they are shorter now.
- **A rod you have already goes to the end of Tarn's goods,** so what you come back for is on the first page.

**Linux, Godot 4.7.2, isolated saves, 28 December 2026.** Before, on 0.90.0, and after: 0 failures in the seven core suites and `life.sh`. Joined with 0.91.0, the whole [automatic run](#tests-that-run-by-themselves) on GitHub was green: every suite, every script with two players, and the native part.

- **`hands` misses its speed limit on the slow cloud computer,** with this and without it: five turns each on 0.90.0 and on this gave 330 to 341 and 329 to 363 microseconds a step, where 300 is the limit. On GitHub it passes.

**Needs the Mac.** Whether **Q** is easy to find, whether the colours of the float read at a glance, whether losing a lure is a sting or a nuisance, and the whole [route](crafting/fishing.md#mac-route).

## 0.94 · The woods go on

Version 0.94.0, protocol 85, archive 31, tile check `26aca9ccfc54`. Everything about it is on [its spoiler page](deep-forest.md).

`tests/deep.gd` is new: every place can be reached, nobody gets out at the far side or behind a curtain, no ground is cut off, the lanes can be walked, and how many wake in a pack. `tests/deep_views.gd` draws pictures.

**Linux, Godot 4.7.2, isolated saves, 28 December 2026.** 0 failures in the seven core suites (route, combat, traveler, hunt, replay, settlement, respawn), `life.sh`, `shared.sh`, `online.sh`, `tools/shun.sh`, `tools/torches.sh`, accounts, sharing, `select -- client`, deep, dragged, shun, torches, tiles, chunking, workshop, content, creatures, roads, danger, folk, needs, tone, wire, shared, named, weapons, night, satchel, relief, reach, expedition, hands and balance. The bake: 1026 tiles, 0 problems.

**Not tried on a Mac.** Nobody has heard its sounds, and nobody knows how smoothly it runs there.

## 0.93 · Torches burn out

Version 0.93.0, protocol 84, archive 31. [What was decided](decisions.md#28-december--torches-burn-out) · [How it works](technical-architecture.md#093--torches-burn-down)

`tests/torches.gd` is new: how long it lasts against the length of a night, that it burns only when lit and only while somebody is there, each line once, the next one from the last, the save after a crash and after signing out, older saves and spoilt numbers, what each client is told, the belt, Nib and those who give one away, what minds the light, the key that hurries it, and the game itself with its light and smoke. `sh tools/torches.sh` plays it with a real server and two clients: both see the same of one torch, a client that claims a fresh one gets nothing by it, and it comes back as far burned as it was. `tests/torch_views.gd` draws it.

![Fresh, two thirds burned, low, guttering, out, as a Mac draws it](art/torches/strip.jpg)

**With a fresh torch nothing has changed** for what minds one. `tests/shun_fights.gd -- light company` before and after, the same nights: every figure in all twelve rows is the same.

**Linux, Godot 4.7.2, isolated saves, 28 December 2026.** 0 failures in the seven core suites (route, combat, traveler, hunt, replay, settlement, respawn), `life.sh`, `online.sh`, `shared.sh`, `tools/shun.sh`, `tools/dragged.sh`, `tools/torches.sh`, accounts, sharing, `select -- client`, torches, night, picture, wire, content, satchel, shared, chunking, weather, moonlight, dragged, shun, chest, bar, clothes, weapons, archery, system, untraining, training, needs, named, kindling, fishing, forge, hands, born, ember, embers, care, coach, crowd, voyage, hearths, indoors, tavern, roofs, halfway, lagoon, wisp, earth, granary, signs, scribe, tone, teachers, toll, tibb, mayors_house, cabin, lighthouse, guise, giving, blows, daze, delivery, atlas, worn, hive, barrow, poses and creatures.

- **`expedition` fails nine checks,** and the same nine without this change. It is one of the three that are left out until somebody moves them to today's land.
- **Expectations changed on purpose.** A new traveller has three torches. Nib's stall has a second thing for sale, so what he buys begins at number 3, four goods to a page.
- **Joined with 0.91.0 the same day,** and all thirteen groups of the [tests that run by themselves](#tests-that-run-by-themselves) are green on `689f274c`, the native part and `tools/torches.sh` among them.
- **Not run:** throng and battle, which only measure.
- **Not tried on a Mac.** The pictures were drawn on Linux, both ways the game can draw. Nobody has heard the crackling yet, and nobody has played a whole night with one torch.

## 0.95 · Something borrowed

Version 0.95.0, protocol 86, archive 32, tile check `26aca9ccfc54` as in 0.94. [What was decided](decisions.md#28-december--something-borrowed) · [How it works](technical-architecture.md#095--borrowing) · [Who teaches it, with spoilers](teachers.md#borrowing-from-next-door)

`tests/loan.gd` is new: how long, how much, what is owed and for how long, that falling, signing out and a crash don't get round it, spoilt and older saves, what lives in the Blackspruce, a healer's hand with and without Spirit, two healers on one friend, both teachers, a shared world, the bar, and Shift+B with nothing of it saved. `sh tools/loan.sh` plays it with a real server and two clients. One claims a gift they never learned and gets nothing. Each sees the other's. One signs out with it on them and comes back owing all of it. `tests/loan_views.gd` draws pictures.

![A Fighter who has borrowed, by day and by night, and a healer whose friends go on mending](art/borrowing/strip.jpg)

**Is it worth it?** `tests/borrowing.gd`: two Fighters and a healer, all bots, on the real server world. Forty hard fights a row, each after an easy one, with a minute's rest after every fight. What is owed is still owed in the next. *Never* is without it, *free* as soon as they are in a fight and owe nothing, and *needed* when somebody is below half (Fighters) or two are hurt and one of them badly (the healer). Won means everything was felled, clean that all three were standing. In the last column a Fighter's blows are two fifths heavier and not half.

| Ranks | Against | Never: won, clean | Free | Needed | Needed, at 0.4 |
| ---: | --- | ---: | ---: | ---: | ---: |
| 500 | three lichen mossbacks | 16, 16 | 2, 2 | 40, 40 | 36, 36 |
| 500 | three brown bears | 7, 5 | 5, 3 | 29, 27 | 27, 25 |
| 1,000 | four lichen mossbacks | 24, 24 | 26, 26 | 40, 39 | 39, 38 |
| 1,000 | four brown bears | 21, 15 | 23, 20 | 36, 28 | 34, 29 |
| 2,000 | five lichen mossbacks | 32, 32 | 28, 28 | 39, 37 | 38, 36 |
| 2,000 | six brown bears | 12, 10 | 14, 11 | 27, 22 | 28, 23 |
| | **of 240** | **112, 102** | **98, 90** | **211, 193** | 202, 187 |

- **It is right by the measure that was set:** waiting for the moment wins clearly more, and pressing it whenever one can wins no more than never. At 500 ranks that even loses fights.
- **It is strong when it's kept.** From about half of the hard fights to nearly nine in ten.
- **Two fifths in place of half hardly changes that.** So if it is too strong, the size of a Fighter's part is not the number to change.
- **At 2,000 ranks the price is still felt:** *free* won 42 of 80 there, and *never* 44.
- **Alone at 500 ranks,** sixteen fights each: a brown bear was felled twice without it and eight times with it. A lichen mossback took 18.7 seconds without and 13.1 with it.
- **With hard fights back to back,** nothing easy between, *free* and *needed* are the same thing, and whoever borrows in one goes into the next owing. Measured at 60 to 400 ranks, before the creator set it at 500, that could lose more than it won.
- **These are bots.** They never step back, and they press at exactly the right moment. The fights were chosen so that a company without it loses about half.

**No standing still the first time.** Counted with Mesa on Linux: without the loading screen the first press has 10 programs to work out, and with it none.

**Drawn both ways on Linux,** with OpenGL and with `--rendering-method mobile` on a software Vulkan, on a bare ground: the colours agree. By night the air about somebody is a little stronger with Mobile.

**Linux, Godot 4.7.2, isolated saves, 28 December 2026.** GitHub ran every suite, all the scripts with a server and two players, `tools/loan.sh` among them, and the native part. The first time two expectations failed, which still named 0.94's protocol and archive. With those put right all thirteen groups are green, last on `0d5f75ed`.

- **Expectations changed on purpose.** What waits for a place on the bar now has two more in it.
- **Not tried on a Mac.** Nobody has felt it in a fight yet, and it has no sound of its own.
- **Not measured:** groups of more than three, Travellers in a company, and what lives in the Blackspruce beyond a blow by itself.

## 0.96 · Somebody found the way

Version 0.96.0, protocol 87, archive 33, tile check `26aca9ccfc54` as in 0.94. [What was decided](decisions.md#28-december--somebody-found-the-way) · [How it works](technical-architecture.md#096--the-healers-errand) · [What it is, with spoilers](teachers.md#what-a-healer-does-first)

`tests/strays.gd` is new: that all three ways can be walked, what is said and to whom, everything that can go wrong on the way, two healers at once, how far the animals make way, older and spoilt saves, a shared world, and Shift+E with nothing of it saved. `sh tools/strays.sh` plays it with a real server and two clients. One claims to have done all of it and gets nothing. Each sees the other's. One signs out half way and finds everything as it was at the beginning of that walk, and the other gets there by nothing but what their own client is told. `tests/strays_views.gd` draws pictures.

**Can it be done?** `tests/stray_walks.gd`: bots of 500 ranks on the real server world with everything that lives there, by night, with nothing lit and no hand raised. They know nothing but what somebody would see. The walks are named by their length.

| | 831 m | 1,088 m | 1,253 m |
| --- | ---: | ---: | ---: |
| A healer alone, before the animals made way | 8 of 8 | 2 of 8 | 4 of 8 |
| A healer alone, as it is now | 5 of 5 | 10 of 10 | 5 of 5 |
| Time at a run | 129 s | 167 s | 198 s |
| Worst Health on the way | 100% | 100% | 96% |

With two Fighters beside them, before the 60 metres were set, it was 10 of 10 on each. The Fighters are bitten there, as anywhere.

- **Expectations changed on purpose.** Without an ember the Moon's teacher says so before anything else, and each of the two gifts has its own switch.
- **Not tried on a Mac.** No person has walked any of the three. Bots don't get lost by looking the wrong way.

## 0.97 · And for Fighters

Version 0.97.0, protocol 88, archive 34, tile check `749682fc1d70`. [What was decided](decisions.md#28-december--and-for-fighters) · [How it works](technical-architecture.md#097--the-fighters-errand) · [What it is, with spoilers](teachers.md#what-a-fighter-does-first)

`tests/sunfire.gd` is new: what is said and when, where it begins and at which hours, everything that ends it and what doesn't, sharing it, that the way is marked and can be walked, the end of it by day and by night, older and spoilt saves, a shared world, and Shift+E with nothing of it saved. `sh tools/sunfire.sh` plays it with a real server and two clients. One claims to have done all of it and gets nothing. One signs out in the middle and comes back with it. One takes it from the other. Both see the end. `tests/sunfire_views.gd` draws pictures.

**Can it be done?** `tests/sunfire_walks.gd`: bots of 500 ranks on the real server world. They know the way, fight what comes at them, and never rest or eat. This is the last part, from the fort's gate on.

| | Got there | Health left | And home again |
| --- | ---: | ---: | ---: |
| Alone by day, the wolves where they were | 8 of 8 | 15 to 73% | |
| Alone by day, as it is now | 8 of 8 | 46 to 100% | 2 of 4 |
| Alone by night, as it is now | 8 of 8 | 45 to 100% | 8 of 8 |
| Two Fighters and a healer by night, the wolves where they were | 3 of 3 | 68 to 93% | |

- **The whole way** is 6.4 km and took 17 minutes at a run, 13 of them to the fort. Alone by day, as it is now, 3 of 3 got there with 62 to 98% Health.
- **Going home by day two of four fell,** both to the bristlebacks by the gate. By then it is done.
- **The night is no harder than the day,** and that wasn't the plan. Something does come. Whoever keeps moving with a light is hardly touched.
- **Expectations changed on purpose.** Both gifts can be earned now. `tests/deep.gd` had never looked at how far the animals range, because none had its den far enough in. Now one has, and it does.
- **Not tried on a Mac.** No person has gone the way.

## 0.112 · The Long Think

Version 0.112.0, protocol 103, archive 34, tile check `d86ef9b6f557`. [What was decided](decisions.md#1-january--the-long-think) · [How it works](technical-architecture.md#0112--the-gaol)

**Mac route, three minutes, alone (F5).**
1. **Shift+F12, Go to a place…, "Fort Rostock, the gaol".** You stand before the door. Does it look like a gaol from there?
2. **Walk in, past the bars and into a cell.** Does the roof open in good time, and is it easy to find the way through the bars?
3. **Talk to Gunda, Quill and Sorrel.**
4. **Come back after dark.** Is there light enough inside?

**With two, five minutes, `Kettlewick.command`.** In the Terminal window type 4, so that Mara is a game master.
1. **In Mara's window press Shift+F12, choose Thorn,** and under **The gaol at Fort Rostock** press **30 minutes**, with **Behind bars** lit. Does the question before it say enough?
2. **In Thorn's window:** do they know what happened, who did it and for how long? Walk about in there, then out at the gate. Is being put back clear, or does it look like a fault?
3. **Mara: In solitary, 30 minutes.** Thorn tries to walk out, and says something.
4. **Mara: Go to them.** She stands in the cell, hears Thorn, and can leave by **Go to a place…**
5. **Let them out.** Thorn is back where they were.

**On a real server** the same goes in its window: `jail NAME 2 testing`, or `solitary NAME 2 testing`. Mara's buttons for that one are grey then.
- Stand outside the door: you shouldn't hear them. Stand in the passage: you should.
- After two minutes they should be back where they were by themselves.
- *To judge:* is it a place to cool down, or only annoying? Is half an hour right when no time is given? Should a friend be able to visit, as now?

- **`tests/gaol.gd`:** every open cell can be walked into and out of, and no shut one. The shut cells are where the server thinks they are. What counts as a length of time. Somebody is put in from wherever they stood, with cause and time told, and comes back there. Running at the walls in sixteen directions doesn't get them out, nor a teleport, a fall, changing places with somebody at the door, signing out, another traveler on the same account or a restart. More people than cells. Somebody who has fallen is fetched when they are up again. Whoever walked with them in their sleep wakes up. What is said inside isn't heard outside. A spoilt file counts as none. Behind bars: free to go about in the cells and the passage, put back past the gate and told so once, never as far as the front door; fetched again after a fall; from one kind to the other and back; a visitor left alone; whoever sat there already is kept like the rest and told when they can go; nine at once without standing on each other. The four commands with the server running and stopped.
- **`tests/gm.gd`:** a game master shuts somebody in and lets them out; who is told what, and what the log says; none of their other powers takes anybody out; a visit to a cell; not themselves, not another game master, not somebody who isn't there, and no other length of time; and one whom the host has shut in has no way out of their own, seen or unseen. Both kinds of cell, and a line of its own for somebody who is down. A game master can neither shorten, change nor end what the host decided.
- **`tests/dev_panel.gd`** has the six new buttons, and **`tools/gm.sh`** presses them with a real server and two clients. Thorn walks out of the open cell and through the gate, gets three metres, and is put back; then into the wall of a shut one. Thorn's tampered client asks to jail Mara, and nothing happens.
- **`tools/online.sh`** has the console's side over a real encrypted connection: a client that asks for `jail` and `free` gets nothing, and the host's command through the admin tool puts its traveler in and out while it stays connected.
- **Looked at in renders on Linux:** the front by day and at dusk, the guard room, both kinds of cell.
- **The [travel map](world-map.md) isn't drawn again.** A dot on it is 2.7 metres, the whole fort lies under its own marker, and the map leaves houses out of its outline. The ways and times are as they were.
- **Found by GitHub and put right:** the gaol kept the world from ever being freed, which failed `hands`, the native part and a dozen scripts at their end, and two of the keepers stood where nobody could walk up to them (`settlement`).
- **Linux, Godot 4.7.2, isolated storage, 0 failures on the finished change:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), gaol, gm, dev_panel, teleport, roofs, landmarks, torches, signs, cast, content, tone, training, hands, chunking, accounts, sharing and select, with `tools/gm.sh`, `life.sh`, `shared.sh` and `online.sh`. GitHub runs the rest.
- **Not tried on a Mac,** and nobody has played it.

## After 0.111 · Names that are spoken for

Version, protocol, archive and tile check as in 0.111. [What was decided](decisions.md#1-january--names-that-are-spoken-for)

**Mac route, two minutes, signed in to a server that runs this.**
1. **Make a traveler called Lull,** then Plash, then Pebblewick. Each should say that the name is spoken for.
2. **Make one called Tarna.** That should work.

- **`tests/accounts.gd`:** who is kept and who is free, every name in `game/data` against the list, and a traveler from before who has such a name still gets in.
- **`tests/online.gd`:** a real server refuses "lull", "GM" and "Pebblewick".
- **On the code before,** the new `accounts` fails on every name that was free, and on nothing else.
- **Linux, Godot 4.7.2, 0 failures, before and after:** the seven core suites, accounts, sharing, select, content, tibb, voyage, guise and wire. After only: online, life and shared. [GitHub's whole run](https://github.com/jssblngr/mmoconcept/actions/runs/53211416612) passed on `26cd7dc2`, as it had on the `main` it was made from.
- **Not tried on a Mac,** and nobody has typed these names at the gate by hand.

## After 0.111 · Backups that outlast a crash

Version, protocol, archive and tile check as in 0.111. No change for players. [What is kept](host-guide.md#7-backups)

**What was wrong.** A server makes a backup at every start and then kept only the newest 30. On Linux it starts again by itself after a crash, so one that fell over after every start filled all 30 within a quarter of an hour, and every good one from before was gone.

**Tried on a real server,** killed with `kill -9` right after its backup, five times over, with `backup_keep=4` to be quicker and 20 good backups of the five days before:

| | Good ones left, before | Now |
| --- | ---: | ---: |
| After 3 starts | 1 | 5 |
| After 5 starts | none | 5, the last of each day |

**`tests/accounts.gd`** has it with the usual 30: an hour of crashes, twelve days of them, a server that only ever had backups from its starts and was then off for a month, an afternoon of stopping and starting, and that a quiet server keeps what it always kept. Before the change four of these failed with nothing good left. With either half of the rule taken out it fails as well.

**Linux, Godot 4.7.2, 0 failures:** accounts, steady, sharing, select, the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, care), `online.sh`, `returning.sh`, `life.sh` and `shared.sh`. Everything else runs on GitHub. There is nothing to try on a Mac.

## After 0.111 · A map to keep in sight

Version, protocol, archive and tile check as in 0.111. [What was decided](decisions.md#1-january--a-map-to-keep-in-sight) · [How it works](technical-architecture.md#after-0111--the-loose-map)

**Mac route, three minutes, alone (F5).**
1. **Press M, and drag the map by its top** to the upper left, under the gauges. Pull its lower corner until it is small.
2. **Move the slider** to about two thirds, and run to the North Farms with it open. Two fingers on the trackpad move the painting, and the wheel or a pinch zooms.
3. **Steer across it, and click on it to stop.** Then drag the painting while you run.
4. **Speak to somebody, press I, press Esc.** It should stay through all of it. Then **M** twice.
5. **Make it large and faint,** and run with it over the middle of the screen.
6. **Quit and start again.** It should open where it was.
- *To judge:* is a click that goes through to the world what you expect, standing still as well? Is 15% faint enough? Do you ever lose it or close it by mistake?

- **`tests/map_window.gd`,** with real mouse events sent through the viewport: taken by the top and by every edge, never off the screen and never too small for its buttons; the slider; what closes it and what doesn’t; steering over it, a course held while it is dragged, clicks and the bow’s button through it; F4, a lost connection, a map bought meanwhile; five shapes of screen; what is kept and what is not believed.
- **Expectations changed on purpose:** `tests/atlas.gd` said that dragging the map stops you. Now you run on.
- **Renders** at 1280 × 720 on Linux, in the row and loose, solid and faint ([one of them](art/map/loose.jpg)). `tests/atlas_views.gd` makes them again (`row`, `loose-corner`, `loose-large` and so on).
- **Two starts of the real game, one after the other,** because a test writes nothing down: the second opens the map where the first left it, as large and as faint.
- **Linux, Godot 4.7.2, 0 failures,** with 0.110 merged in: the seven core suites, nine more around what changed, and life. Shared failed once in three on "authority patrols away from players", which fails by chance now and then on `main` too (see the notes of 0.60), and passed twice after. GitHub runs the rest.
- **What it costs to leave it open:** about half a millisecond a picture in the scripts, on the Linux machine used here, with every map owned. What a graphics card makes of it was not measured.
- **Not tried on a Mac,** and nobody has played it. Trackpad gestures in particular are untried.

## 0.111 · Who a game master is

Version 0.111.0, protocol 102, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#1-january--who-a-game-master-is) · [How it works](technical-architecture.md#0111--who-a-game-master-is)

**Mac route, three minutes, solo.**
1. **Shift+F12** (perhaps fn+Shift+F12) **and Next body,** until the panel says you play as the game master. They are the last in the list. You come up out of the ground.
2. **Walk, stop and turn round.** Are the hands bright enough by day? Is it too much?
3. **Go to a place…** and see yourself arrive there. Turn the sound on: there is a low ring.
4. **Set the hour to night** on the same panel and walk again.
5. **Next body** once more, and the evening folds up where you stand.
6. **Look under the hood** of the plain one aboard ship, with a new traveler.

**Mac route, three minutes, `Kettlewick.command`.** This is what the others see.
1. **Type 4 in the Terminal window,** so that Mara is a game master. In Mara's window, with Thorn near, press Shift+F12 and **The cloak**. Watch it in Thorn's window.
2. **Unseen,** and once more. To Thorn the ground takes her, and gives her back. In her own window she is pale meanwhile.
3. **Go to a place…** with Mara, and then **Go to them** to come back to Thorn.
4. **Close Mara's window,** and open it again. In Thorn's window she goes, and comes.
- *To judge:* is it too long, at three seconds? Is it grand, or a bit much? Would it frighten somebody new? And does the game stay smooth while the ground is open?

- **`tests/hooded.gd`,** a few seconds: nothing under either hood takes light or throws a shadow; only a game master's hands shine, and stop when the look comes off; motes stay where the hands were, and not across the land.
- **`tests/passing.gd`,** a quarter of a minute, the real client on the real world: who was there already hasn't just come; they begin under the ground, only ever come up, and stand there after a second and a half; set down elsewhere, they go here and come there; signing out; the look given and taken; going unseen and being seen again; oneself, without the view going down; no more than six at once; nobody else has any of it; and nothing of it is left when the world goes.
- **Pictures** of both figures from every side and under the hood, by day and by night, standing, walking, coming and going (`tests/hooded_views.gd`).
- **Linux, Godot 4.7.2: 0 failures** here in route, combat, traveler, hunt, replay, settlement, accounts, sharing, select, hooded, passing, voyage, chat, crowd, smooth, tone and dev_panel, and in `life.sh`, `shared.sh`, `online.sh`, `lucid.sh` and `wisp.sh`. GitHub runs these and all the rest for the branch.
- **Joined with [the game master's panel](#0110--the-game-masters-panel)** of 0.110: **The cloak** there gives this figure, and takes it off again. `tests/gm.gd`, `tests/dev_panel.gd` and `tools/gm.sh` were run on both together.
- **Another old fault of Tibb's,** which turned GitHub's tests red once. When somebody stood on the bend he was making for, near it was near enough, and from there he could cut through the corner of a wall. He looks out for that on all of his way now. `tests/tibb.gd` sets it up on purpose: 33 steps inside the wall before, none since.
- **Not tried on a Mac.** How smoothly it runs there while the ground is open, and how it sounds, nobody knows yet.

## 0.110 · The game master's panel

Version 0.110.0, protocol 101, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#1-january--the-game-masters-panel) · [How it works](technical-architecture.md#0110--the-game-masters-panel)

**Mac route, fifteen minutes, `Kettlewick.command`.**
1. **In the Terminal window type 4 and press Return.** Mara is told that she is a game master.
2. **In Mara's window press Shift+F12** (perhaps fn+Shift+F12). Is it plain what each button does before you press it?
3. **Nothing hurts,** then find something that bites. The health bar is gold, and it leaves Mara alone.
4. **Choose somebody…, and pick Thorn.** The panel comes back with Thorn's name on it. Walk Mara well away, then **Bring them here**. In Thorn's window: do they know what happened, and who did it?
5. **Send them to a place…,** still with Thorn. The list says "Send Thorn to…". Then bring Thorn back, stand near, and do the same under **Everybody near you**.
6. **Unseen,** with the two side by side. Mara is pale in her own window and gone from Thorn's. Say something as Thorn: does Mara read it? Walk through Thorn. Press it again: does she appear as if nothing had been?
7. **Storm,** and then **As it comes**. Both windows have the same sky.
8. **Say something to all…** Does it stand out enough from ordinary speech?
9. **Send them away…** Then type 2 in the Terminal window: Thorn is told to wait.
10. **Type 4 again.** It is over at once, and the panel has only what every development server has.

- *To judge:* is anything missing that you would want on the first evening? Is there anything you would rather not have in somebody else's hands? Should the cloak go on by itself? Is 15 metres what you would call a group?

- **`tests/gm.gd`,** a few seconds, with real accounts and the real world: whoever isn't one can do none of it, and the log says so once; only the console makes one, and it is in the account's file; each thing on the list, and when it is refused; nothing learned, passed on or left behind while nothing can hurt them, and a minute after; the sky and the hour let go by themselves; sent away is kept out at the gate; eleven kinds of nonsense; and everything is over when the host ends it. Creatures: one that is after them turns to the next person, and no blow, arrow or challenge of theirs brings it back. Unseen: not in what anybody else is sent, on no list, no footprints, in nobody's way, heard by nobody; ten things they may not do; gone and back without a word; their own screen still shows them as they are. Sent off: one, or everybody near and nobody else, and only to places on the list. Broken on purpose in twenty-one places, it noticed each.
- **`tests/teleport.gd`** now also sends a full server of 24 to every place on the list.
- **`tests/dev_panel.gd`** has the list: what is on it, what is lit, what needs somebody chosen, what asks first, and that every name fits.
- **`tools/gm.sh`,** under a minute: a real server and two real clients. Mara is made one in the console while she plays and presses the buttons. Thorn's client is then tampered with to open the same panel, and nothing it asks for happens. Mara goes unseen, hears Thorn, walks straight through them, signs out and in, and Thorn's client is looked at every step meanwhile: there is no sign of her. Then she sends everybody near to the font. The log has every line.
- **`tools/online.sh`:** the hostile client asks a production server for the same things, and gets nothing but strikes.
- **Here on Linux:** 34 suites before the two last versions of `main` were merged in, and 25 on the finished version, with `tools/gm.sh`, `life.sh`, `lucid.sh`, `fallow.sh`, `online.sh` and `shared.sh`. Everything else runs on GitHub. The panel was looked at in pictures, alone and once in a window on a real server. Nobody has used it on a Mac.

## After 0.125 · Books left lying about

Protocol 118, archive 37, tile check `e5a53a0fd4b9`, version 0.125.0 as before. **Spoilers.** [What was decided](decisions.md#2-january--books-left-lying-about) · [Where each lies](lore.md#the-seventeen-books)

**Mac route, ten minutes, alone (F5).** Shift+F12 opens the development panel, and *Go to a place…* saves the walking.

1. **West Pier.** There is something on Tarn's crate. Read it. Is the handwriting easy to read at your window's size?
2. **South along the beach** from there, just above the sand. Would you have seen the boots? The book?
3. **The mayor's house, upstairs.** Look at the desk, then go down again: it must not hang in the air below.
4. **The Fallow.** Three of them, in the dark. Is that too hidden, or right?
5. **Fort Rostock.** The gaol, the third open cell.
6. **The Dawn Watch,** in the Blackspruce, if you dare. Should there be words out here at all?
7. **Close the game** and open `clearing-v1.json` in `~/Library/Application Support/Godot/app_userdata/The Clearing` with a text editor. Under `"read"` stand the ones you have read to the end, and not those you only opened. Nothing in the game should have said so.

- *To judge:* does each lie where it makes you smile? Is any of them too plain, or never to be found?

- **`tests/books.gd`,** half a minute: every page of all twenty fits; each is read when its last page lies open and not before; the map has each of them once; from the font to every one on foot, without skill or hidden way; each from many sides, on its own floor, and read to the end; all seventeen kept and not shown. And the server: not from afar, not from another floor, not by somebody who has fallen, once only, by somebody unseen too, without a word to anybody; saved, read back, and spoiled in seven ways without losing the traveler.
- **`tests/wire.gd`:** what somebody has read is in no message to them.
- **`tools/books.sh`,** a quarter of a minute: a real server and two real clients. Mara reads one to the end and another halfway. Thorn's client claims all twenty without going anywhere. In the saves afterwards stands one book, in Mara's.
- **`tests/books_views.gd`** draws every opening.
- **What ran:** everything on GitHub, all thirteen jobs green on `a63c31c9`, which has *Two new child faces* in it as well. Here on Linux 36 suites, the seven among them, and `tools/life.sh`, `online.sh`, `shared.sh` and `books.sh`. Every hiding place was looked at in a picture.
- **Not tried:** on a Mac or a phone, and by anybody who didn't know where to look.

## After 0.125 · Two new child faces

It changes no protocol, archive, tile or save. [What was decided](decisions.md#2-january--two-new-child-faces)

**Mac route, five minutes, alone (F5).** The first start brings the new pictures in.
1. **Shift+F12, Go to a place…,** *The schoolhouse, its door*. Set the hour to ten in the morning and go in.
2. **Zoom in on the four by the windows,** then on Dot and Fitch across the room. Are they six children?
3. **Speak to Ilse, then to Mina.** It is one face at two sizes. Does it show?
4. **Speak to Fitch and Osbert.** Do they look younger than the rest?
5. **Dot has Tibb's face still.** Would the girl's be better?

- **`tests/school.gd`** wants three faces among the seven, each a child's, and no more than three children with the same one.
- **`tests/cast.gd`** puts each of them together and looks at who it became, hair and all.
- **Looked at:** both heads bald, all seven whole and close to, the two new ones from the front, the side and behind, and a lesson at the distance one plays at.
- **Linux, Godot 4.7.2, 0 failures:** route, combat, traveler, hunt, replay, settlement, school, cast, content, folk, crowd, books, indoors, tibb, turning and training, together with what had come to `main` that day. Everything else, respawn and life included, is GitHub's to run.
- **Not tried on a Mac or a phone.**

## After 0.125 · You can't be both

Protocol 117, archive 37, version 0.125.0 as before. [What was decided](decisions.md#2-january--you-cant-be-both) · [How it works](technical-architecture.md#after-0125--turning)

**Mac route, fifteen minutes, alone (F5).** Copy `clearing-v1.json` from `~/Library/Application Support/Godot/app_userdata/The Clearing` first: an older version can't open it once it has been saved here. Shift+F12 opens the development panel. It has *Go to a place…*, *Learn a lesson* and *Learn ten*, for whatever you are training. Those are yours for good.

*As a Healer, which needs nothing else:*
1. **Talk to Orla.** Are the red edges and *Wears away what you know* plain enough? Ask for Force. Would you have understood what you are about to do?
2. **Say no,** then ask again and say yes. Open the ledger (**L**) and press **Train** on Force. Read both lines at the bottom. Then *Train anyway*.
3. **Look at the ledger while it goes on,** with a set of Mending in it too, and at the book at the lower right. Hover over the book.
4. **Learn a lesson** three or four times, then *Learn ten*. Does the log say what has gone, at the right time? Too often?
5. **Mend somebody and hit something.** Do you miss your Spirit? Do you hit any better? It should be worse for the one and hardly better for the other.
6. **Train Mending again.** Everything red should be gone.

*As a Fighter:*
1. **Without an ember,** talk to Tovin. Is it clear what you would need?
2. **With one,** if your traveler has it: look at it in your hand by night, and mend somebody. Is it as useless as you meant? Then ask Tovin for Mending, as above.

*Online, with friends:*
1. **With a friend's lucid:** a Fighter who brings a Healer, and a Healer who brings a Fighter. Is there ever a moment in which you wish you had learned the other thing yourself?
2. **In company:** a Healer, and a Fighter who began to heal, side by side on the same friend.

- **`tests/turning.gd`:** how far apart lessons are and what each costs; that nobody forgets anything at home; turning all the way round, both ways; to and fro three hundred times; that nobody who turned is ahead of somebody who always was; forty lives of anything in any order, adding up and opening again after every step; how bright an ember is for whom; a Healer who learns to fight; the amulet, Ommet and thanks; old saves, and saves somebody has changed; what a client hears; the warning, and every way past it; and an ember that is only a glow.
- **`tests/turning_views.gd`** draws the teachers and the ledger.
- **`tests/pairs.gd`** measures somebody with a friend's lucid, and `tests/embers.gd` groups of three. Neither passes or fails anything. [What they found](teachers.md#three-embers-or-two-fighters-and-a-healer)
- **`tests/lucid.gd`** has a friend who learns to fight and is brought along for six nights: nothing of theirs fades until they are awake.
- **Older tests that changed,** because they held to the old rule: `halfway`, `beckon` and `ember_peers` (how bright a Fighter's ember is), `training` (every teacher takes everybody), `identity` (a Healer grows by healing), `chunking` (the protocol). `kindling` and `wire` compare whole rows of the ledger, which are longer.
- **What ran:** everything on GitHub, all thirteen jobs green on `0ab4bf0f`: every suite, the scripts with two players and the native part. Before the change the seven suites and `life` by hand. The first run had found six tests in red. Five held to the old rule. The sixth, `shared`, asks a creature to wander more than three metres by chance, and it had gone just three.
- **What the bots found and the tests hadn't:** a Healer with a few lessons from Orla hunted alone as well as a Fighter. Hence `grasp`.
- **Not tried:** on a Mac, and by anybody who didn't know what to look for. How it feels to forget something is the real question, and no bot can say.

## After 0.125 · Google Play

Version 0.125.0, protocol 116, as before. [What was decided](decisions.md#2-january--one-button-for-a-release)

**With an Android phone,** ten minutes: [what only a phone can tell](android.md#what-only-a-phone-can-tell).

| Test | What it looks at |
| --- | --- |
| `touch` | Also since: the phone's way back closes the window that is open, leads to the System window when none is, and never closes the game |
| `touch_together` | Also since: on Android the gate sends you to Google Play, elsewhere to TestFlight |
| `tools/releasing.sh` | Also since, against a pretend Google: the sign-in, the whole bundle in pieces, a piece that breaks off and is taken up again, internal testing and nowhere else, a draft, and that nothing is published when Google says no |
| `sh tools/android.sh bundle` | Builds it, on Linux too. Two and a half minutes |

**Looked at on 2 January, on Linux:** the finished bundle is 953 MB, 922 of them in the install-time pack. Package `org.mmoconcept.kettlewick`, for Android 10 to 16, 64-bit ARM, and the only permission is the internet. Google's bundletool finds nothing wrong with it. Nothing of the tests or of anybody's world is in it. It was signed with a key made for the purpose and thrown away.

**Not tried:** any Android phone, `sh tools/android.sh` with one plugged in, Google itself, and the keys on GitHub.

## After 0.125 · What people say of the four

Version, protocol, archive and tiles as in 0.125.0. [What was decided](decisions.md#2-january--what-people-say-of-the-four), which is spoilers.

**Mac route, five minutes, alone (F5).**
1. **Ask Sella,** at the font, *Whose are the orphans?* Twice.
2. **Say hello to Orris, Vey, Varn and Tarn,** a few times each. Is it sad enough, and is it too often?
3. **Shift+F12, Go to a place…,** Fort Rostock. Ask Oswin what the pencil is for, and Brin at the east gate whether anybody waits there. Would you have put it together?
4. **Credits,** before signing in to a world: the licence is at the end. Is it in the way of the rest?

- **`tests/school.gd`** reads what everybody in the world says of the four. Six people in Pebblewick have something to say, nobody gives the reason away, and the pencil on Oswin's list comes to four.
- **`tests/books.gd`** wants the font's licence in the credits word for word, all of it to be read in the game, and the credits in every kind of download.
- **Looked at:** the windows of Sella, Oswin and Brin, with room for the new question in each.
- **Linux, Godot 4.7.2, 0 failures:** route, combat, traveler, hunt, replay, settlement, books, school, content, folk, needs, barley, mayor, moonlight, tall_tales, touch and wire. Everything else is GitHub's to run.
- **Not read on a Mac,** nor by the creator yet.

## After 0.125 · The Dwarf man's shoulders and his chin

Looks only, no new version. On `main` since 2 January. [What was wrong](clothing.md#the-dwarf-mans-shoulders-and-his-chin)

**Creator feedback, 2 January,** with a picture of him in the sun tabard: "i think there's a problem with the dwarf face in your test sheets", "see his mouth area where clothing/armor clips through". Of his shoulders, before seeing them beside the painting: "5cm is a lot".

**Mac route, ten minutes,** alone (F5).
1. **Start a new traveler, a Dwarf man,** and go to the mirror. Look at a few of his faces, one or two of them **Clean-shaven**. Is this how you meant him to stand?
2. **On deck, in the plain shirt,** zoom right in, from the front, both sides and behind. Then take the shirt off. Is his neck right, or still too short for you?
3. **Shift+F12, All clothes.** Plate, mail, leather, the quilted coat, the fine shirt and the sun tabard, one after the other. Run, turn hard and swing. Does anything come through?
4. **A cloak over two of those.** Do you like seeing what he wears in the opening? If so, would you want it on everybody?
5. **His long beards,** over the tabard, over plate and on his bare chest. Do they lie on him, seen from the side? [More about those](#after-0125--long-beards-on-clothes)
6. **The sun tabard on two or three others,** over the plain shirt and the fine one. Do the straps lie on the shoulder?
7. **Long hair:** Waves, Locs, Forge plaits and Twin ridges, over the shirt, over plate and in a cloak.

**Here on Linux,** Godot 4.7.2, all pass with the beards, the straps and `main` as it was that afternoon joined in: the seven gameplay suites, `tools/life.sh`, `tools/shared.sh`, and clothes, hair, guise, beards, worn, poses, emotes, picture, chunking, cast, crowd, hooded, folk, character_studio, voyage, select, grafted_seen and content. The rest runs on GitHub. Nobody has seen it on a Mac yet.

**Four checks are new,** beside `beards`. `clothes` wants every face of every body to keep its jaw: with the old Dwarf man it failed for all eight of his, which had lost 16 to 27 % of it, where the other 104 lose 5 % at the most. It also wants no shoulder higher than the end of the head. `worn` wants nothing worn to stand inside a chin, and a tabard's straps on the shoulder: on the old ones that fails twelve times.

**Looked at in pictures,** before and after: his eight faces shaved and as they come, bare and in every one of his garments, from all sides, above and below. In five cloaks over five garments, still, running and swinging. Four long beards and eight long hairstyles over the shirt, tabard, plate, mail and a cloak. And all fourteen bodies in the plain shirt with every face: nobody else has his chin.

**A trap for whoever makes such pictures:** set `geared` on a traveler before it joins the scene, or call `wear_gear(true)`. Set afterwards, the clothes hang on the bones of the painted figure, whose head is up to 5 cm away.

## After 0.125 · Long beards on clothes

Looks only, no new version. On `main` since 2 January, with [his shoulders](#after-0125--the-dwarf-mans-shoulders-and-his-chin). [How a beard lies](art/looks/beards/README.md#how-it-hangs-together)

**What was asked,** 2 January: "a Dwarf man's long beard disappears into the sun tabard below the chin and comes out again lower on the chest. Make long beards lie whole on top of it."

**Mac route, five minutes,** alone (F5).
1. **A Dwarf man at the mirror,** Canny, with the beard he comes with (To the belt). **Shift+F12, All clothes**, and put on the sun tabard. Zoom right in, from the front and both sides. Is it one beard from lip to belt?
2. **Jovial** (Forked), then the two plaits, the Door knocker and Ring-bound. Is any plait or ring pulled out of shape?
3. **Run, turn hard, swing, and drink something.** Does the beard go into the cloth, or stand off it?
4. **Take the tabard off,** then plate, mail, the plain shirt, a cloak. It should settle anew each time, and lie close.
5. **With a cloak** the beard now lies over the strap and the brooch, where the strap used to cut across it. Is that how you want it?
6. **From your usual distance:** is anything different that you didn't want?

**Here on Linux,** Godot 4.7.2. Before and after, all pass: the seven gameplay suites, `tools/life.sh`, and guise, clothes, worn, hair, cast, crowd, hooded, folk, character_studio, voyage, select, grafted_seen, indoors, leaks, company, emotes, poses, lucid, display and steady.

- **New: `tests/beards.gd`,** half a minute. It looks at each man from the front as a camera would and counts how much of his beard is behind cloth or steel: each long beard on twelve outfits, and the Dwarves on the tabard with the beards they come with, standing and with the head bent. At most 1 in a hundred may be hidden, or 5 with the head bent. On `main` as it is it fails 232 times. It also changes clothes and beards and asks what the beard was told it lies on.
- **Measured more finely,** from five sides and on 27 outfits: [before and after](art/looks/beards/README.md#measured). On the tabard half of a long beard could be hidden, and five sixths with the head bent. Now 0.3 and 3.9 in a hundred at most.
- **Together with the Dwarf man's mended mouth and the new hair,** which reached `main` the same day (0.123): with `main` at 0.124 joined in, all of the above passes again, and in pictures both lips and beard are whole.
- **Looked at in pictures:** his eight faces on the tabard from the front, three quarters and the side, standing and bent. Long beards on plate, Requited, mail, leather, the plain shirt and four cloaks. Running, swinging, drinking, leaning, and as small as in play. The Zo and the Halfling man as well. Pictures of beards on clothes: `wear` in a job of [beard_shot.gd](../tools/looks/beard_shot.gd).
- **Not tried on a Mac,** and the frame rate isn't measured. A beard has up to twelve shapes more than before, of which two are ever in use.

## 0.125 · A school by the pier

Version 0.125.0, protocol 116, archive 36, tile check `0a83e933adc7`. [What was decided](decisions.md#2-january--a-school-by-the-pier) · [How it works](technical-architecture.md#0125--books-and-beds)

**Mac route, ten minutes, alone (F5).** Shift+F12, **Go to a place…**, *The schoolhouse, its door*. Set the hour there too.
1. **From the road,** about (1361, 3930), at ten in the morning. Does it look like a school before you read the sign? Walk in, and out, and in again.
2. **Look at it from all three views (V).** Is anything in the way of the blackboard, the books or the door?
3. **The manual, by the board.** **E**, then the arrow keys. Is it easy to read at the size you play at, and on a Retina screen? Does it read like a manual?
4. **The other two:** the islands at the far end of the room, the story by the stove. Is the warning stark enough?
5. **Walk off with a book open.** It closes. Open it again: it is where you left it. Press **M** with it open.
6. **Ask Comfrey and Bolt everything.** Would it have helped you on your first day? Is anything missing?
7. **Speak to the children,** and listen for a while. Too many of them? (They have [three faces](#after-0125--two-new-child-faces) between them since.)
8. **Just after eight in the evening,** and again at night: who goes where? Go into the bunkhouse. Then set the hour to half past five in the morning and look behind it.
9. **In company,** if somebody is about: both open the same book.

- **`tests/books.gd`:** every page of every book fits, with its pictures there; each book opens, turns to its end and back and opens again where it was left; every key it has no use for is the game's; and a book goes down when its reader walks off.
- **`tests/school.gd`:** from the road up the path and in, to each of the three books, held by the walls, across the yard and into the bunkhouse, and nobody walks onto a bed. Then a whole day of it: the four in bed at night, out before breakfast, all six at their desks in the morning and after lunch, two home in the evening, somebody sitting up, and a teacher in the school at every hour. The name of the order, the Blackspruce and the dead are not spoken of there.
- **Two older tests changed.** `folk` jumped nine hours in one tick and looked for Orris in the same one. With eight more residents it takes two ticks, so it gives them some. `relief` walked straight over every level floor, and these two houses have only one door, so there it goes in and out again.
- **Found while checking:** one could squeeze in between two of the beds, and Comfrey hardly moved all day. Both put right. A birch stood before the school, and is west of it now.
- **On a phone:** what the teachers say of keys is said of fingers there, which `touch` checks for everybody's every line, and a tap turns the page. Looked at once in a picture, with a mouse for a finger.
- **Looked at:** both houses from the road by day and at dawn, a lesson, the bunkhouse at night, the talk windows, and every page of every book. The views turned with V only inside the school.
- **Before the change,** on `main` as it was: route, combat, traveler, hunt, replay, settlement and life. Respawn was spoilt here by files changing under it, and had passed on GitHub.
- **After it, Linux, Godot 4.7.2, 0 failures:** the seven, with books, school, cast, folk, tibb, content, crowd, roofs, indoors, tavern, mayors_house, tiles, chunking, landmarks, relief, workshop, accounts, sharing, select, wire, signs, needs, night, walls and system. With a server and two players: online, shared, life and tibb. `settlement` stood south of everybody to speak to them, which for a pupil is the next pupil's lap. It looks for a place beside them now, and `school` walks along the desks. Everything runs on [GitHub](#tests-that-run-by-themselves) as well.
- **Together with 0.122 to 0.124 and the phone,** the same machine: the seven again, with books, school, touch, cast, folk, tibb, content, crowd, expedition, roofs, indoors, tiles, chunking, landmarks, relief, accounts, sharing, select, wire, needs, barley, ailing and dev_panel. With a server and two players: life, shared and online.
- **Two tests GitHub found red, and neither was the game.** `crowd` timed a step at noon, when the school lets six children out at once and they look for their way. It times one at half past nine now, when nobody is due anywhere. `expedition` compares the index of what stands in the way with trying everything by hand, but the other side had an index too and pushed twice, which shows where two walls meet. It is done by hand now, and the two agree to the millimetre.
- **Not tried on a Mac or a phone,** nor by anybody's hand.

## After 0.124 · One button for a release

Version 0.124.0, protocol 115, archive 36 and tile check `d86ef9b6f557`, all as before. [What was decided](decisions.md#2-january--one-button-for-a-release)

**On the phone, ten minutes.** Plug it in, then `sh tools/ios.sh` on the Mac.
1. **Play alone.** Are Activity and Emotes far enough left, and is anything under the camera? Turn the phone round and look again.
2. **Open Emotes and wave.** Then Activity, and drag in it to read back.
3. **Fish from the West Pier** (Tarn lends you a rod). When it bites, hold a finger on yourself until the ring is full, then follow the fish. Is your finger in the way?
4. **Borrow Linnet's bow** from the bar and shoot, with a second finger.
5. **Join a world** with a friend, or your own server. Open Chat, tap Speak, write a line. Does the keyboard leave it in sight?
6. **Look at the gate** before you sign in: is everything large enough for a finger?

**The release, without releasing anything.** On GitHub: Actions, Release, Run workflow, with **Only a rehearsal** ticked. All of it should be green. Then [the iPhone's four things](releasing.md#the-iphone-once), and `sh tools/ios.sh testflight`.

**On the Mac, two minutes** (F5): fish, talk to Linnet, open the map and the satchel, write a line. Nothing should be different from before.

| Test | What it looks at |
| --- | --- |
| `touch` | Also since: windows one at a time, the emotes and the log in line with the gauges on three phones and an iPad, a fish hooked and followed by finger, and that no line anybody says names a key or the cursor |
| `touch_together` | Also since: chat and activity each behind a button, Speak, every screen of the gate in sight, and what it says when the server has moved on |
| `tools/online.sh` | Also since: a later fix is let in; one with other lists, another protocol, another map or another middle number isn't |
| `tools/updates.sh` | Also since: a server that calls itself the same and still refuses doesn't have the game open for ever; a fix nobody published, or one that would take the whole game, keeps nobody out; what is only for phones is a small update |
| `tools/releasing.sh` | New, under a second, on a pretend repository: which number a release gets, when a fix is refused, its notes, and what is written where |
| `sh tools/ios.sh project` | Makes the Xcode project of this version on Linux |

**Rehearsed on GitHub,** on 2 January with 0.123.0, in 40 minutes: every test, all five downloads, and the iPhone's as an unsigned archive by Xcode 26.6. The update from 0.115.0 was 294 MB, because all the hair and many faces are new.

**Not tried:** the creator's Mac and phone since the merge, signing, sending to Apple, and publishing with the button.

## 0.124 · A hand in the barley

Version 0.124.0, protocol 115, archive 36, tile check `d86ef9b6f557`. Spoilers for Healers. [What was decided](decisions.md#2-january--a-hand-in-the-barley)

**Mac route, ten minutes alone** (F5), with a Healer whose ember is lit.
1. **Stand by the font** in Pebblewick and do something else meanwhile. A small light should turn up within eight minutes, often sooner. Is that too long to hang about, or right for something that happens by itself?
2. **Press E beside it, and follow it.** It is a walk of one to two minutes. Is that pleasant, or a chore you'd skip the third time? Did anything on the way bite you badly?
3. **Raise whoever lies there.** Press into them as into a fallen friend. Read what they say, then talk to them: they tell you once how it happened.
4. **Go back to the font and wait again.** No light should come for you before the next day of the world.
5. **Walk through both farms and the woods by day,** and talk to a few of the ten. Do they belong? [Who they are](art/looks/npcs/README.md#the-farms-and-the-woods-since-0124)
6. **As a Fighter, or with the ember out,** nobody should fall and there should be no light.

**With friends, two or three Healers at once.** Each should have a light of their own before long. Then follow one of them together and raise the same person: both should learn from it, and both have had theirs for the day.

![Dunstan is back on his feet](art/healing/fallen-farmer-up.jpg)

- **`tests/ailing.gd`,** eighteen seconds: that none of the ten teaches, sells, keeps an inn or is part of anything else; that each place is open ground a Healer can come up to, and the whole way there is walkable; how long the first fall takes with one Healer waiting and with three, forty times each; never more fallen than Healers waiting, and never more than six with forty of them; never where somebody would see it; that a Fighter's hand does nothing; a new Healer raising all ten at both of their places; once a day each, whatever a client says and after signing in again; two at once; the neighbours; what is said of it; and solo play.
- **`tests/beckon.gd`,** the lights: what it asked of one in 0.122, and that three Healers standing in one spot each get another light, are led to three places at once, and can let theirs go; that six can be told from each other; somebody else being quicker; and every one of the twenty ways on foot. The longest takes 124 seconds, and the light is never more than 6 m off.
- **Is it safe?** A script that isn't kept sent a Healer of ten ranks, who never fights back, along all twenty ways in the living world. By day the worst left 60 of 104 Health, by night 15, on the way to Gorse past three stoats and a bristleback. The ways go wider round those now, and Gorse's first place was moved. With that everybody arrives, and the worst is 81 of 104 by day and 76 by night. Nothing comes near anybody who stands at any of the places for two minutes.
- **Found on the way:** the ten had nothing to say to somebody who came back, which `folk` caught. And online a Healer's own game went on offering **E** at a light after they had had theirs, for the server to refuse: a client is never told which day a mark is from.
- **Expectations changed on purpose:** `cast` (up to twelve of a people, where it was ten, now that there are 79 residents), `content` (the new file), `chunking` (the version), and `tools/wisp.sh` (it passes over as many lights of the village's own as there are).
- **Looked at** in pictures: three lights by the font, Dunstan in his barley with his light over him and on his feet again, and all ten people.
- **Known:** Mirel's cap sits on her like a bowl. Every hat is too wide on a Halfling. It is being put right separately.
- **Not tried on a Mac,** and nobody has played it.

## 0.123 · Five more for each people

Version 0.123.0 and protocol 114: host and players update together. Archive 36 and tile check `d86ef9b6f557` as they were. [What was made](art/looks/hair/README.md#five-more-for-each-people)

**Mac route, ten minutes alone** (F5).
1. **Plash's mirror, as a Dwarf man.** The five new ones are the last in the row. Try Bristle and War plait. Do the pictures still fit the page, and can you tell them apart?
2. **Twin ridges, then the old Forge plaits,** and walk about in a shirt. The plaits should lie on his back and not sink into the collar.
3. **A Halfling with Stub plaits.** Run and stop. Too silly, or silly enough?
4. **A Knott with Ram coils, then Standing tail.** Look from in front at the usual zoom.
5. **An Alder woman with Falling plait or Temple cords,** hood up and down, and in a cloak.
6. **A Frosk woman's five new crowns.** Bulrushes should nod as she walks.
7. **Put a poppy, a comb or a ribbon** in one of the new styles.
8. **Which of them would you never choose?** That is the most useful thing to know.

- **On Linux with Godot 4.7.2,** 0 failures here: the seven gameplay suites and `tools/life.sh`, before and after, and hair (4,424 checks), guise (22,000), clothes, worn, cast, crowd, hooded, folk, character_studio, chunking, voyage and select after. GitHub runs everything else, playing together included.
- **The tests caught four things on the way:** a Temple cords of 9,432 triangles, where 9,000 is the most. Fine plaits squashed at the rim of a Knott's crown. The Dwarf man's first mirror page running off the end, which is why beards are on the second now. And each style's ornaments, which the mirror and the gate must agree on.
- **`tests/guise.gd` expects nineteen hairstyles for each woman,** where it expected fourteen, and looks at every page of the mirror with every kind of beard, where it looked at the first.
- **Together with the eight faces of 0.120:** the hair each of the thirty later faces came with, and all twenty-five new styles on each of them, were looked at from the front and the side. They sit as they do on the first five. The mirror's pictures of faces and beards, and the boards of them, are taken again with this hair.
- **An older version was tried with the new numbers:** nothing breaks. It shows and keeps the hair the face came with.
- **Looked at in pictures:** every new style on both bodies, from the front, the side and behind, in dark and light hair. What hangs, over a shirt, plate, a tabard, mail and the painted cloak. Running, swinging, hooded and under a helm. The mirror, as a Human, a Dwarf, a Knott and a Frosk.
- **Not seen:** anything on a Mac, and the frame rate there.

## 0.123 · Hair like hair

Only looks. [What was made](art/looks/hair/README.md#hair-by-hair)

**Mac route, five minutes alone** (F5).
1. **Your own traveller first.** Zoom in and turn round slowly. Does it look like hair? Does the shine move with you?
2. **Plash's mirror.** Try Long and loose, Loose waves and Tight coils. Then a Halfling woman with the Kerchief, which is what her first face comes with.
3. **Run, turn hard and stop,** with long hair. Does it stay on the shoulders? Does anything come through the cloak?
4. **Raise the hood and lower it.**
5. **Stand where there are most people** and watch the frame rate (F8, if you like numbers). Hair has nearly twice the triangles it had, and this is the one thing Linux can't tell.
6. **Zoom right out.** Can you still tell who has which hair?

- **On Linux with Godot 4.7.2,** [GitHub's full run](https://github.com/jssblngr/mmoconcept/actions/runs/53278111308) is green: every suite and playing together. Here as well, 0 failures: the seven gameplay suites, hair, guise, clothes, worn, cast, crowd, hooded, folk, tibb, character_studio, water, voyage and select, and `tools/life.sh`. Before the change: GitHub's full run on `main`.
- **`crowd` went red on the way, and was right.** The Frosk crowns have a shader of their own now, and nobody wore it behind the loading screen, so the first Frosk in sight would have cost a hitch. One does now (`firsts.gd`).
- **`tests/cast.gd` allows a townsperson 32,000 triangles,** where it allowed 30,000. Seren, Rook and Ansel need it. That is a choice, and not a fault put right: [why](decisions.md#2-january--hair-like-hair).
- **`tests/clothes.gd` asks for loose hair to lie all the way down on plate,** and plaits part of the way. **`tests/hair.gd`** also checks that every hair says which way it runs, in both places it is written. 3,144 checks.
- **Looked at in pictures:** every style on every body from the front, three-quarters, the side and behind. Long hair and plaits over a shirt, a coat, a cloak, mail, plate and a tabard. Running, swinging, hooded and under a helm. At the size of play. All ten pages of the mirror.
- **Not seen:** anything on a Mac. It draws hair another way than Linux does here, and the gloss most of all. Frame rate in a crowd.

## 0.122 · Heard anything?

Version 0.122.0, protocol 113, archive 36, tile check `d86ef9b6f557`. Spoilers. [What was decided](decisions.md#2-january--heard-anything)

**Mac route, fifteen minutes alone** (F5), with a Healer if you have one.
1. **Ask Orris: "Heard anything?"** Would you go and look? Ask again, then press **K**.
2. **Go where he said** (Shift+F12, **Go to a place…**). Is it good to find, or did he give it away?
3. **With a Healer, talk to Sella.** She says who is hurt in the village. Find them, press into them and stay. Is it clear what to do, and does it take the right time?
4. **Or look for the small light** near the font, as a Healer with the ember lit. Press **E**, and follow it. Is it ever too far ahead, or too near? Stop: does it wait? Walk the other way: does it come back soon enough, and is it clear what it wants? Then pass it as a Fighter: nothing should give it away.
5. **Stand near them without mending** for a minute. Is what they mutter funny or a nuisance?
6. **Down to the Upper Runs** (Go to a place…, **Nothing hurts** on), then to Corrie at **The mouth**. Corrie has to have thanked you for the first job, or you only get to say what you saw. Is the talk worth the trip?
7. **With a rod, press K** after a walk round the village. Does somebody want a fish you could catch?
8. **Talk to Linnet about the short sword.** Do you still want it once she has said what it is?
9. **With a new traveler,** come ashore and do nothing. Is the line at the foot of the screen a help after a minute, or in the way?

**With friends:** two Healers on the same person. Both should learn from it. While the light leads one of them, the other shouldn't be able to ask it. And if three of you have ever killed the Queen, tell Corrie.

**The question for a newcomer,** the next day: "If you come back, what will you do first?"

- **`tests/ailing.gd`,** twelve seconds: who is hurt on which day, that everybody has their turn, that each can be reached at every hour; a real hand on them, alone and by two; one lesson's worth once a day; that it goes again; that what they say fits its box on twenty days, and that what had to wait is said later; and solo play.
- **`tests/beckon.gd`,** the small light: when it is there; who can ask it and who can't, whatever a client says; that it is told of as any other light is; that it can be left be; that it brings a Healer on foot to each person in the village at several hours; that it is never more than 6 m from them, even when they run the other way, waits for as long as they stand, comes back to their side when they go any of three wrong ways, and sets off again; what ends it; and solo play.
- **The light from anywhere.** A script that isn't kept had a Healer follow it from 2,408 places in and round the village, at any hour, 355 of them by the one wall where it used to get stuck, and the last 744 with the leash in. It brought them there every time, and was 5.4 m ahead at most.
- **`tests/hearsay.gd`,** nine seconds: that every rumour is told by somebody, about somewhere more than 150 m off; that nobody hears of a place beyond them, of one they know, or twice; one a day each; finding it, in the world and in solo play; saves, with nonsense in them; and the key items.
- **`tests/supper.gd`,** eight seconds: both tables in turn, said once a day, a fish for thanks and nothing more, over at midnight, and a newcomer's first direction after five minutes.
- **`tests/barley.gd`** has the floors and the Queen now: everybody who took part, nobody who looked on, and whoever was there in an older version.
- **How long a Healer takes,** alone, with the ember lit: 98 seconds and one rest at 10 ranks, 18 at 50, 12 at 170, 8 at 400.
- **Found on the way:** what Kest said about a knee ran out of its box when what Kest teaches and the shrine came on top. The first cure then left out Sella's word that an ember is dark, which `ember` caught.
- **Expectations changed on purpose:** `atlas` and `refuge` (an innkeeper has one question more), `weapons` (Linnet speaks before she sells), `fishing` (the purse is remembered) and `chunking` (the version).
- **Looked at** in pictures of the real windows: the light by day and by night, what **E** asks, and it leading; Kest on the ground with a hand on that knee, what Kest says, Orris before and after, and the key items with all of it at once. Two lines there were cut off, and aren't now.
- **Not tried on a Mac,** and nobody has played it.

**Here on Linux.** With everything in: beckon, ailing, hearsay, supper, barley, content, picture, wire, wisp, strays, folk, coach, care, grip, cast, chunking, key_items, atlas, needs, ember, refuge, weapons, teachers, fishing, route, combat, traveler, hunt, replay, settlement, accounts, sharing, select, chat and gm, with `tools/life.sh`, `shared.sh` and `online.sh`: all pass. Before the small light also respawn, training, satchel, tidings, earth, mayor, moonstone, loan, tibb, halfway and leaks. "Before" is GitHub's full run on `main`, which was green. `accounts` failed once on the way and was right: in these files a `name` is somebody's, whom no player may be called after, and the light is nobody. It has a `title` now.

**Again with the fishing ring of 0.121 merged in:** fishing, chunking, content, picture, wire, ailing, beckon, supper, key_items, route, accounts, sharing and select, all pass. GitHub's full run then had one failure, in `tools/wisp.sh`, where two real players expected one light in the village and there are two now. The test asks the same of the fallen player's light as before, and no longer takes the village's own for it.

## 0.121 · Hooked in the ring

Version 0.121.0, protocol 112, archive 36, tile check `d86ef9b6f557`. [How it plays, and the numbers](crafting/fishing.md) · [What was decided](decisions.md#2-january--hooked-in-the-ring)

**Mac route, five minutes, alone (F5).** F3 shows the coordinates.
1. **Get a rod from Tarn,** on the West Pier by day, about (1300, 3927), or in the tavern after seven. Go to the beach just north of it, about (1315, 3944). **E** at the water, point at it, **E** to cast.
2. **The first bite.** Leave the cursor out at the float. Do you see at once what the ring wants? Is filling it too long, too short, or right?
3. **The first arrow.** Is your cursor where it should be? That was the thing to put right.
4. **Ten fish.** Can you tell up from up and right without thinking? A little harder than before, or too much?
5. **Rest the cursor on yourself** while you wait. The fish hooks itself. Restful, or too easy?
6. **Click by mistake,** with a fish on. Nothing should happen. Then **Esc**, which should stop it.
7. **Turn the view** and catch one more. Then one with the arrow keys, and one on a trackpad.
8. **A bigger one,** if you are ready for it: an eel after dark, or a pollock off the end of the pier at high water.

- **`tests/fishing.gd`:** the ring fills, runs back, and waits for whoever is in it; E doesn't hook; every kind is landed by so many right answers, no two the same running, and all eight ways come up; the way across, the next way to it, or nothing at all loses every kind; and in the game itself, in each of the three views, that all eight arrows mean what they show, for the cursor with 20 degrees to spare on either side and for the arrow keys, that the fish goes where the arrow points, that a click walks nobody off, and a mackerel from cast to satchel.
- **Simulated anglers** now have a cursor that takes time to get somewhere, and two of them go round in circles, fast and at a crawl. Those caught every fish at first. They now catch nothing, and about one in eleven.
- **Before the change,** on `main` as it was: fishing, hands, edges, combat, hunt, replay, route, settlement, tools, traveler and respawn. 11 of 11.
- **After it, Linux, Godot 4.7.2, 0 failures:** route, combat, traveler, hunt, replay, settlement, respawn, fishing, hands, tools, chunking, content, accounts, sharing, select, wire, amulet, dev_panel, refuge, upper_marks, mayor, muse, water, lake_animals, edges, forge, bar, stride and system. With a server and two players: fishing (also with `NETEM="80 25 0.03"`), life, shared, online, hands and forge.
- **Then `main` was joined in twice,** with [0.119.0](#0119--there-was-a-whole-hill) and [0.120.0](#0120--three-more-of-everybody), which took the versions this had, so it is 0.121.0. After the first the seven gameplay suites and 20 more were run again, and fishing, life, shared, online and hands with a server. After the second, which changed only looks, those seven and 14 more, and the same five with a server. 0 failures. Everything runs on [GitHub](#tests-that-run-by-themselves) as well.
- **Found while checking:** Tarn still told everybody who borrowed a rod to press E again. They now say what the ring is for, in the five lines their window has room for.
- **Looked at:** the ring and all eight arrows from each view, two by day and one by night (`tests/fishing_views.gd -- ring arrows`), and a film of a mackerel from cast to satchel with a real cursor.
- **Not tried on a Mac,** nor by anybody's hand.

## 0.120 · Three more of everybody

Version 0.120.0, protocol 111, archive 36, tile check `d86ef9b6f557`. [Who they are](art/looks/faces/README.md#who-they-are) · [What was decided](decisions.md#2-january--eight-faces)

**Mac route, ten minutes,** alone (F5).
1. **Start a new traveler and go to the mirror.** Take each people in turn, man and woman, and look at the last three faces. Are they people you would play? Is anybody too much like one of the first five?
2. **Are eight pictures in a row easy to choose from,** or too small?
3. **The three new Dwarves:** do their beards suit them? And Prim's pearls, and Generous's curled horns?
4. **On deck, in the plain shirt,** zoom right in on two or three of them. Look at the neck from the front, both sides and behind. Then take the shirt off.
5. **Shift+F12, Next look** steps through them. Put a hood up, and a helm on.
6. **Load somebody you had.** Is it still the face you chose?

**Here on Linux.** 26 suites, with `tools/life.sh`, `shared.sh`, `online.sh` and `emotes.sh`: all pass. The same 18 suites and three scripts passed before. Two checks in `guise` failed on the way and were the checks' own fault: one took face 7 for somebody who cannot exist. `guise` looks now that every face has its head, its pictures and hair its body can wear, and that there is none after the last.

**Looked at in pictures,** all forty-two: in the plain shirt from the front and the side, in the clothes they came in, and hooded. Most of them also bare, from behind, and in helm, coif and hat. The mirror for some of every kind. In numbers: no beard stands in a cheek by more than 0.8 %, and no face comes through a helm, coif or hat (`head_check.py`).

**Known.** The Frosk man's throat has a ragged edge over the collars of the quilted coat, the leather and the mail, old faces and new alike, as it had before. In the plain shirt and the fine one it is mended, and all eight were looked at in both. Nobody has seen any of this on a Mac.

### The Dwarf man's mouth

*After 0.120, looks only. On `main` since 2 January, with 0.123. His body was then [made again](#after-0125--the-dwarf-mans-shoulders-and-his-chin), which mends the same thing from the root.* [What it was](clothing.md#the-dwarf-mans-shoulders-and-his-chin)

**Creator feedback, 2 January,** with a picture of him in the sun tabard: "i think there's a problem with the dwarf face in your test sheets", "see his mouth area where clothing/armor clips through".

**Mac route, five minutes,** alone (F5).
1. **Start a new traveler, a Dwarf man,** and go to the mirror. Take a few of his faces, and **Clean-shaven** for one or two. Is the lower half of his face as you know it from the painted outfit?
2. **On deck, in the plain shirt,** zoom right in, from the front and both sides. Then take the shirt off.
3. **Shift+F12, All clothes.** Plate, mail, leather, the sun tabard, a cloak. Does anything come through his chin while he stands, runs, turns hard and swings?
4. **With a beard again.** Does it sit as it did?
5. **Your opinion:** his shoulders come up nearly to his ears. Is that how you want him, or should they be lower one day? It means making all his clothes again.

**Here on Linux,** Godot 4.7.2. Before and after, all pass: the seven gameplay suites, `tools/life.sh`, and guise, clothes, worn, cast, crowd, hooded, folk, hair, character_studio, voyage and select. Two checks are new. `clothes` wants every face of every body to keep its jaw: put on the old Dwarf man it fails for all eight of his faces, which had lost 16 to 27 % of it, and passes for the other 104, which lose 5 % at the most. `worn` wants nothing worn to stand inside a chin: he had 35 to 80 triangles of every collar in his, and has up to 10.

**Looked at in pictures:** his eight faces shaved and as they come, from the front, both sides, above and below. In the plain and the fine shirt, quilted coat, leather, mail, plate, Requited, tabard over shirt and plate, four cloaks, hood, helm, coif and hat. Running and swinging in each garment with a collar. In Plash's mirror. And all fourteen bodies in the plain shirt, every face: nobody else has it.

**A trap for whoever makes such pictures:** set `geared` on a traveler before it joins the scene, or call `wear_gear(true)`. Set afterwards, the clothes hang on the bones of the painted figure, whose head is up to 5 cm away, and a shelf of skin stands out behind the neck that the game never shows.

## After 0.119 · A new shirt, and faces for the Alder men

Looks only, no new version. [What was made](clothing.md#the-plain-shirt) · [The faces](art/looks/faces/README.md)

**Mac route, ten minutes,** alone (F5).
1. **Start a new traveler, an Alder man.** Look at all five faces at the mirror. Is there one you would play?
2. **On deck, in the plain shirt,** zoom right in. Look at his neck from the front, both sides and behind. Then take the shirt off.
3. **The same for a Human man and an Alder woman.** Shift+F12, **Next look** steps through them.
4. **A Halfling woman with Two plaits, then Shoulder plait and Loose waves.** Do they lie on her shoulders? Put on a cloak and look again. Run, and turn hard.
5. **Any woman in a shirt and the long skirt, then the short one** (**All clothes**). Is the shirt tucked in as you meant?
6. **A Frosk woman in both skirts.** Are both her hands there, standing and walking? Do anybody's arms look held out too far?
7. **A Frosk man in the plain shirt, then the fine one.** Does his throat sit well on the collar, on all eight faces?
- *If there is time:* a Knott man with long hair, which still spreads a little. And plaits over plate.

- **The whole run, 150 suites, on Linux with Godot 4.7.2:** 149 passed. `clothes` counted a Minou man's tail as skin showing through his clothes, and allows for the tail now. After that, and after the arms were moved, 31 suites once more, 0 failures: the seven gameplay suites, clothes, worn, hair, guise, poses, character_studio, crowd, voyage and the rest that has to do with bodies. `tools/life.sh` and `tools/shared.sh` as well. Before the change: GitHub's full run on `main`.
- **With 0.118 merged in,** 25 suites, `life.sh`, `shared.sh` and `emotes.sh`, 0 failures.
- **`tests/worn.gd` and `tests/clothes.gd` were changed with it:** a plain dye is a garment of its own now, so it no longer comes off to the painted tunic. New: the shirt goes into a skirt and out again, hair lies on a shirt and half-way on a cloak, and no hand is in the cloth. That last one fails without the change.
- **Looked at in pictures:** all fourteen in the new shirt from the front and behind, still and running. Every neck in several shirts, and under two cloaks. All seventy faces in the plain shirt, close up from three sides: the Frosk man's collar was found that way, after one face of each had been called enough. All seven women in both skirts. Plaits and loose hair over the shirt, three cloaks, plate and a tabard. Hands standing, walking, running, with a sword and a torch, on the Frosk and the Halfling woman.
- **With [the emotes](#0118--how-do-you-feel):** the old shirt was drawn up into spikes at the Human woman's hip when she raised an arm. This one isn't. Wave, no, cheer, clap and sit were looked at on eight bodies, and close up on the Human and the Frosk woman.

## 0.119 · There was a whole hill

Version 0.119.0, protocol 110, archive 36, tile check `d86ef9b6f557`. Spoilers. [What was decided](decisions.md#2-january--there-was-a-whole-hill)

**Mac route, ten minutes alone** (F5). Solo play has no beta bonus, which is as it should be here.
1. **Stand about by the Copper Kettle for two minutes.** Do you hear about the barley? Is it funny the second time? Look at the signs on the way: is it the Copper Kettle on all of them, and on the map (M)?
2. **Talk to Orris and ask what happened to the barley.** Would you know where to go, or that you shouldn't yet?
3. **Go to Corrie,** at the hole north of the farms (Shift+F12, Go to a place…, **The mouth**), and ask whether there is anything you can do. Then press **K**. Is it clear enough what would help, without a number?
4. **Fight a dozen of the red ones.** Ask Corrie how it goes after one, after five and after ten. Does it feel like a quest log, or like somebody counting?
5. **Tell Corrie.** Is the thanks worth the trip? Then go home and talk to Orris, Nib, Hale and Maud.
6. **With a new traveler:** help five people, then ask Sella about healing. One more should wake the coal the same day.
7. **After dark, take the coal to Cobb.** Does what he says make you wait, or go and do something else?
8. **Use up a set of training materials** (L), and kill one thing more. Is it clear what happened and what to do?

**With a friend:** fight them together and see that Corrie thanks you both. Does anybody mention it by name afterwards?

**The question to ask new players,** after their first evening: "What were you going to do next?"

- **`tests/barley.gd`,** six seconds: who can be asked, and what they say at 10, 40 and 320 ranks; that only redjaws count, only those that still teach, never for a game master whom nothing hurts, and for both who fight together; that what was done before asking counts; that the thanks are exactly one lesson in 24 states of somebody's lessons (none under way, under way, nearly over, over, with the amulet, in debt to the Earth, at 0, 3, 40 and 120 ranks) and the books agree after each; that it comes once; gossip, remarks and the key items; saves, seven spoiled ones among them; that a client is never told the count; the coal on 30 days; Cobb's night; Bram's rat; the inn's name in every data file; and solo play with its window.
- **`tests/training.gd`** has what the log says when a set runs out and when experience is lost for it: with and without something else in the ledger, for a skill that is mastered, and with the amulet, which loses nothing.
- **Found by it while building:** Bram would have said "one more rat" to somebody who had the practice and only hadn't begun a lesson.
- **Expectations changed on purpose:** `ember` (what Cobb says at night has how long it lasts in it), `earth` (what is said before going to ground), `atlas` (Orris always has the barley to be asked about, where he had nothing left once he had paid; GitHub found this one) and `chunking` (the version).
- **Before the change,** on a copy of `3138c6fb`: route, combat, traveler, hunt, replay, settlement, respawn, ember, needs, voyage, training and `life.sh` here, and everything on [GitHub](#tests-that-run-by-themselves). 0 failures.
- **After it, Linux, Godot 4.7.2, 0 failures:** barley, content, chunking, key_items, ember, needs, training, signs, voyage, born, earth, wire, amulet, gm, strays, fallow, named, sunfire, route, combat, traveler, hunt, replay, settlement, refuge, toll, halfway, hive, haul, loan, moonlight, satchel, tidings and folk. And with a server: life, shared and online. Everything else, `respawn` among it, runs on [GitHub](#tests-that-run-by-themselves).
- **Looked at** in pictures of the real windows: Orris, Corrie before and after, and the key items. There the line under the title ran off the card, so it is shorter now.
- **Not tried on a Mac,** and nobody has played it. Whether twelve is the right number is a guess from what they teach.

## 0.118 · How do you feel?

Version 0.118.0, protocol 109, archive 36, tile check `d86ef9b6f557`. [The spec](emotes.md) · [What was decided](decisions.md#2-january--emotes)

**Mac route, five minutes alone** (F5).
1. **By the font in Pebblewick, press T.** Is the panel where you look for it, and is it in the way of anything? Click all twelve. Can you tell them apart at your usual distance, without reading?
2. **Nod and shake your head** from far off. Those two are the smallest. Is it enough?
3. **Sit, and leave it so for a minute.** Wave from there. Then walk off.
4. **Dance.** All sixteen beats take seven seconds. Is it a joy, or is it too much for somebody in armour?
5. **Close it, run, hold T and press 1.** Can your hand do that while the other steers? Do the legs and the arm go together?
6. **With your sword and your torch in hand:** clap, wave, cheer.
7. **Leave the panel open** for a walk and a fight, with the satchel open beside it too. Is it ever in your way?

**Ten minutes with a friend.**
1. Select them, and wave. Do they turn up in each other's chat as they should, and is it welcome there or a nuisance?
2. Sit down together by the font, and talk. Does anything feel out of place?
3. Dance side by side. You should keep time.
4. One of you falls. The other weeps. Touching, or a mockery?
5. `/me` and whatever you like.

- **`tests/emotes.gd`,** about 20 seconds, in three parts that can run side by side (`-- rules`, `-- looks`, `-- keys`): what there is and every word for it; what a client may ask, with eleven kinds of nonsense, somebody too far off, and a game master whom nobody sees; what ends it, somebody who changes places with them and a dropped line among it, and a late step that doesn't; what others are told, both ways it goes over the wire, next to a torch and a tool; on all sixteen bodies, that seat and boots are on the ground, that no foot goes into it, that hands go up, and that nothing is left of it afterwards; that hands give back what they held; and the panel: T, its button, its cross and Esc, that it stays through a run, a blow and two windows beside it, that 1 is still the sword, T held with and without Shift, somebody who goes to another window with T down, and that it covers neither the log at its longest nor the bar.
- **`tools/emotes.sh`,** half a minute: a real server and two real clients. Mara waves with `/wave thorn`, Thorn bows back with T held, Mara sits, Thorn drops out and comes back and finds her sitting, and reads of nothing twice. Then Mara's client asks for five at once, and gets one. It passes with `NETEM="80 25 0.03"` as well.
- **`tests/emotes_views.gd`** makes the pictures, on figures as somebody is who has just landed. The first ones had the painted heads, which nobody has been able to have since 24 December: the tool set a body and no face. The creator saw it. Since then all twelve were looked at again on fourteen bodies from the front, and on half of them from behind, at play zoom, with sword and ember, at a run with sword and torch, and with faces, hair and clothes drawn by lot.
- **Hands over the face.** They were put so many arms' lengths from the head, and the Dwarf woman's ended up beside her cheeks, because her face is far ahead and her arms are short. The Human, Halfling, Frosk and Minou women had a little of it. Now they go by where the nose of each body is, and `tests/emotes.gd` measures that, and that both hands are in front of it. With the hands put deeper on purpose it fails on all fourteen.
- **The common dress,** which nobody can come by yet: arms go up in it without a crease. But who sits in it has no knees, because the skirt hangs as if they stood.
- **Expectations changed on purpose:** `dev_panel` (T did nothing, with Shift or without), `chat` (the row of buttons no longer says your name), `tools` and `picture` (a row has one more field) and `chunking` (the version).
- **Known, and older than this: clothes that hang on the arms.** With an arm raised (wave, no, cheer, clap) a Human woman's shirt is drawn up into spikes at the right hip, because some of it there follows the hand. Her belt pouch does the same on the left, and so do those of the Human man, the Alder woman and the Knott man. Nobody raised an arm so high before. **Her shirt is being made anew in another session, so nothing was done to it here.** Look at the new one with `-- bodies=human_f emotes=wave,no,cheer,clap cell=600`.
- **Before the change,** on `main` as it was at 0.115.1: 20 suites with the seven gameplay ones among them, and `life.sh`, `shared.sh`, `online.sh`, `gm.sh` and `born.sh`. All passed.
- **The first version,** with the keys in the bar's place: 23 suites and `tools/emotes.sh` here, and everything there is on [GitHub](#tests-that-run-by-themselves). 0 failures.
- **With the panel, 0.116.1 and the common dress, Linux, Godot 4.7.2, 0 failures:** emotes, route, combat, traveler, hunt, replay, settlement, accounts, sharing, select, picture, chat, wire, cast, tools, dev_panel, system, chunking, gm, bar, content, amulet, satchel, refuge, key_items, map_window, stride, clothes, worn, guise, hair, tidings and respawn. And with a server: emotes, life, gm, born, shared and online.
- **Then [holding on](#0117--holding-on) was joined in,** which took the version this had, so it is 0.118.0. All of that passed on [GitHub](#tests-that-run-by-themselves). [What stands across an edge](#after-0117--what-stands-across-an-edge) came after it, and everything runs there once more with that. Who mends somebody puts an end to an emote, and whose hand only rests on a friend who is well does not.
- **What it costs:** somebody who dances or sits takes 0.12 ms of a frame more than somebody who stands, on this Linux machine. Twenty at once would be 2.5 ms. Nobody has seen twenty at once.
- **Not tried on a Mac.**

## After 0.117 · What stands across an edge

Only the game itself changes, mostly in solo play: version, protocol, archive and tile check as in 0.117, no save, and nobody has to update together. How it works: [at an edge](technical-architecture.md#042--the-penobay-reach-stage-1) and [read ahead](technical-architecture.md#063--tiles-made-on-another-core)

**Mac route, three minutes, alone (F5).** There is little to see. What Linux can't tell is whether it runs as smoothly as before.
1. **Shift+F12, Go to a place…, Sinners Refuge,** under The Upper Lakes. Run off at once. Does it catch in the first seconds?
2. **Go in at the Overdue,** some 45 m to the north-east. The edge of a tile runs right through it. Walk round the table at its western end and along the dresser: you slide past both and never stand in them. So does Nance.
3. **Run along the lake for two minutes.** A tile's edge comes every 192 m. Is it as smooth as it was?

**What was wrong.** In solo play a tile was laid out for walking only when somebody asked about a place inside it. What stood on it and reached over its edge wasn't there until then. 1,443 things on 507 of the 1,302 tiles do reach over, by up to 8.74 m (a house at Sinners Refuge).

**Confirmed in the solo game,** with the code as it was:

| | Without a screen | In the drawn game |
| --- | --- | --- |
| A traveller, steered across the edge at the Overdue | 0.415 m into something | Saved by luck: the grass lays out what is within 60 m of them, some 26 ms after they come |
| Residents, on all 58 ways of Sinners Refuge | 6 lead through something, Nance from her table to the dresser by 0.871 m | 6 of 708 walks, Nance by 0.86 m and Fenn by 0.50. They walk while the traveller is up to 110 m away, and the grass only reaches 60 |
| The same now | 0.000 m, and 0 of 58 | 0 of 708 |

So whoever plays alone could see a resident walk through a corner from across the village, and hardly ever do it themselves.

**What is done.**
- **Nobody can miss it any more.** Before a place is looked over for the first time, every tile within 12 m of it is laid out. That holds for solo play, residents, creatures, arrows, and the server too.
- **And it is ready beforehand.** The nine tiles round the traveller are read and sorted on another processor core, one at a time, the nearest first ([ahead.gd](../game/world/ahead.gd)). They are there 0.1 to 0.2 seconds after arriving anywhere.
- **Laying out a tile got cheaper,** because the sorting is done once and not for each who walks there.

**What it costs,** on Linux at 2.1 GHz, twice each on a quiet computer, before and after:

| | Before | After |
| --- | --- | --- |
| A step on open ground | 3.15 to 3.27 µs | 3.19 to 3.27 µs |
| A step between the houses of Pebblewick | 9.11 to 9.34 µs | 9.12 to 9.23 µs |
| A step beside an edge | 3.38 to 3.40 µs | 3.34 to 3.39 µs |
| A step in the Overdue | 16.58 to 16.65 µs | 16.19 to 16.38 µs |
| Laying out a tile that has been read, on the main thread: middle, and worst of all | 0.60 and 4.9 ms | 0.17 and 1.45 ms |
| The same in the running game | | 0.29 and 0.59 ms |
| Reading a tile, working out what blocks, and now sorting it: middle, and worst of all | 4.6 and 13.4 ms, on the main thread unless the picture had read it | 5.5 and 16.8 ms, on another core |
| Nine tiles at once, as the server does when somebody arrives: middle, and worst | 55 to 56 and 94 ms | 57 and 94 ms |
| The heaviest step of a solo run over several edges | 1.92 to 2.20 ms | 1.81 to 1.87 ms |
| Looking whether anything is missing, each frame | | 0.015 ms, 0.09 at worst |
| Memory after that run, with 16 tiles laid out before and 33 after | 414 MB | 419 MB |

- **New, `tests/edges.gd`,** half a minute, 446 checks. Nothing on any tile reaches further than is allowed for. 415 walks toward what reaches over an edge, all over the map, each by somebody who has just come and by somebody who knows it all: the first gets no deeper into anything than the second. The solo game: the traveller at the Overdue, and the residents' ways there. Running over two edges without one tile laid out in a step. Arriving beside an edge. A neighbour that comes while a tile is being read. A tile that can't be read. **On the code as it was it fails 397 times:** 389 of the walks, the worst by 1.022 m, the traveller at the Overdue, four of Nance's ways, and the rest because the tiles aren't ready. (It had 442 checks then.)
- **Does it notice?** Four mistakes were made on purpose, one at a time: not looking over the edge, not reading ahead, looking only 6 m over the edge, and forgetting a neighbour that came meanwhile. Each failed it.
- **`tests/folk.gd` no longer lays everything out beforehand.** It had to, and that hid this fault.
- **On several cores,** with the picture's tiles and the ground's read in turn: 700 m walked three times, 0 failures, and every tile's lists as if made alone. Taking tiles in and out again leaves the same as starting afresh, over 2,640 cells.
- **Before the change, on 0.115, Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), crossings, workshop, plots, tibb, reach, smooth, expedition, relief, folk, care, leaks, walls, tiles and ways, `life.sh`, and with a server and two players `shared.sh` and `tibb.sh`.
- **After it, joined with 0.116, 0 failures:** the same again but crossings, workshop and relief, which passed with the change on 0.115. Also edges, banks, cabin, chunking, danger, doorway, haul, hive, roofs, stride, weather and wisp, and `online.sh`, `fallow.sh` and `snow.sh`. [GitHub](#tests-that-run-by-themselves) ran everything there is. Only `tibb` was red, by luck. Joined with 0.117 the quick ones again, here, and everything there.
- **Why `tibb` was red:** he was more than 45 m from home for a tenth of his nights, and the dice of his three days were thrown anew each time. With numbered dice he walks the very same way with the code from before this change, and of 52 sets of days that code fails one too. In that one he changes his mind on his way home, twice, and goes all the way back to the end of the pier. The days have a number now, as in `tests/folk.gd`. Whether a child may be out there at midnight once in some 150 nights is the creator's to say. Nothing about him was changed.
- **Left alone:** where two tiles meet on a shore, a few of the circles along the water are only known if the neighbour was read first: 1,472 of 244,176, on 393 tiles. It goes by the order in which they come, on the server too. Nobody gets into the water by it. They stop there where they would otherwise slide along. It is older than this.
- **Not tried on a Mac.** Not measured: a full server.

## 0.117 · Holding on

Version 0.117.0, protocol 108. Archive 36 and tile check `d86ef9b6f557` as in 0.116.1. [What was decided](decisions.md#2-january--holding-on) · [How it works](technical-architecture.md#0117--holding-on)

**Mac route, ten minutes,** alone (F5) and then with somebody.
1. **Three hurt friends.** Press **Shift+F12**, and **Borrowing** under To try, twice. You are a healer, and three friends stand before you. Run up to one and point right at them. Does it begin by itself, as you would expect?
2. **Point to one side of them,** further and further. Where do you slip off? Is that too late, or too early?
3. **Go over to the next one** without clicking. Does the hand leave when you want it to?
4. **Let go:** with a click, with the pointer on yourself, and by steering away. All three should feel as quick as before. Press Borrowing once more to be yourself again.
5. **Something that bites.** Press on a bristleback by the road and let the pointer wander. Then leave in the middle of it. Then run past one without stopping: it shouldn't catch you.
6. **With a friend,** one fighting and one mending, where there are three or more. The healer stays close and points at the fighter.
- *To judge:* does it ever hold you when you meant to go? Is the healer in the fighter's way? If it is too much or too little, `WIDE` in [grip.gd](../game/grip.gd) is the number.

- **`tests/grip.gd`, new, under a minute.** A creature: 35° to either side for four seconds and never off it, away at 75°, the middle stops, and a run past its side costs no speed. A friend: 50° to the side goes on mending and 80° doesn't; somebody who moves about at two metres a second is mended nine tenths of the time; a quarter of a second apart costs nothing and 0.6 seconds begins anew; click, middle and turning away end it; on somebody well the hand stays, and the next wound waits as long as the first; the next patient has to be meant; and round a creature to somebody hurt. A client 100 ms away beside a friend who walks off is put right by 13 cm at most. In the real scene the pointer right on a friend mends them, from all four sides.
- **No expectation was changed,** but for the version numbers in `tests/chunking.gd`. `tests/care.gd` and the seeded fights in `tests/replay.gd` pass as they stood.
- **Measured** with made-up players, old game and new, the same dice: [the table](decisions.md#2-january--holding-on). Alone, a fighter lands as many blows a minute as before (38.3 against three bristlebacks: Balance sets the pace).
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), care, giving, raising, coach, loan, lucid, facing, ember, blows, balance, picture, wire, smooth, canoe, voyage, wisp, daze, display, named, amulet, gm, fishing, chunking, select, accounts, sharing and shared. With `tools/life.sh`, and with a real server and players `shared.sh`, `online.sh`, `lucid.sh`, `coach.sh` and `ember.sh`. Most of it ran before 0.116.1 was joined in, and chunking, grip, care, combat, settlement and fishing again after. Before the change GitHub had passed everything on `main`. The rest runs on [GitHub](#tests-that-run-by-themselves).
- **A test that failed by luck:** `tests/creatures.gd` was red once on `main`, right after this was merged, and had nothing to do with it. It took two pictures of the world and compared them, and the first one settles whoever comes into view, so the second sometimes had a creature more at the edge. It compares one picture with itself as it arrives now. From beside each of the 11,467 creatures, with no difference.
- **And another:** in `tests/shun.gd` a grafted one bites one to three times within a few seconds, and one bite has to land. In 20 of 900 runs none did, as often before this version as after. Whether a bite is evaded was the one die in that file without a number. It has one now.
- **Not tried on a Mac,** and nobody has played it with a hand of their own.

## After 0.116.1 · A common dress

Looks only, no new version. [What was decided](decisions.md#2-january--a-common-dress) · [Known flaws](clothing.md#the-common-dress)

**Mac route, five minutes,** alone (F5), with a woman of any people.
1. **Shift+F12, All clothes.** Then the character page (**C**), **Shirt**, and the Common dress. Is the neck low enough, and the skirt the right length?
2. **The same in madder and in woad.**
3. **Run, turn, stop.** Does the skirt move like cloth? Is it a bother that a foot shows behind?
4. **Put on a mantle,** and look at the neck in its opening. Then draw the sword and swing.
5. **Take the dress off.** The trousers are still on.
- *If there is time:* a Frosk, a Dwarf and a Minou. They are furthest from the body it was painted on.

- **`tests/worn.gd`, 3,808 checks:** on all seven the dress ends at the ankles, nothing on the legs is drawn with it and all of it is back afterwards, boots and wraps end at its hem, and no man can put it on. Undyed it is darker than a healer's linen by half.
- **The hide boots** were found coming through it at a run, and through the long skirt too, which was older. Both are put right, and the test looks for it now.
- **Looked at in pictures:** all seven from three sides, running, and in the long ember cloak. Swinging a sword, in every other cloak and the sun tabard, and in leather boots, gloves and wraps, on two to four of them. In the village at noon, at play zoom.
- **The fine shirt and both skirts** come out of the tools exactly as before, on the bodies that were built again.
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), worn, clothes, content, satchel, wire, guise, hair, picture, `tools/life.sh` and `tools/shared.sh`. Before the change: GitHub's full run on `main`.

## 0.116.1 · Half for fish

Version 0.116.1, protocol 107, archive 36, tile check `d86ef9b6f557`. [What was decided](decisions.md#2-january--half-for-fish)

**Mac route, ten minutes,** alone (F5). Borrow the rod from Tarn, fish from the beach by the pier for five minutes, and sell to Nib. Ten small fish make a glint. Is it still worth stopping to fish, or does it feel like nothing?

- **Measured,** the same bots in the same five places as in 0.115.1, and two evenings of one and two hours: [half of what it was](crafting/fishing.md#measured) in each.
- **`tests/refuge.gd`** sold five chub by name. It asks how many are taken now, and still looks that nobody but Marl buys there.
- **Not measured:** Longreach, whose salmon, cusk and togue no bot fishes for.
- **Render** at 1280 × 720 on Linux: both pages of what Nib buys, with too few, just enough and some left over.
- **Linux, Godot 4.7.2, 0 failures:** before 0.116.0 was joined in, the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), fishing, refuge, satchel, content, chunking, `life.sh`, and with a server and two players `shared.sh`. Before the change GitHub had passed everything on `main`. The joined version runs on [GitHub](#tests-that-run-by-themselves).
- **Not tried on a Mac.**

## 0.116 · A moon for everybody

Version 0.116.0. Protocol 106, archive 36 and tile check `d86ef9b6f557` as in 0.115.1. [What was decided](decisions.md#2-january--a-moon-for-everybody)

**Mac route, ten minutes, on your own server.** Begin with [the one for 0.115](#0115--the-last-big-download): this is the first version your game can fetch by itself.
1. **Sign in with the traveler who had no amulet.** It is round their neck (**I**), and you are told.
2. **Make somebody new.** They have it as they come off the ship. Are they told too much at once?
3. **Stay a Traveller for a while.** Hunt before you have been to any teacher, then go to Bram. What you learned was saved.
- *To judge:* is the beginning too fast now to be any fun?

- **`tests/amulet.gd`, an expectation changed on purpose:** it said that nobody new has one. Now whoever is new has it on, it works before they have a path or a teacher, the pledge doesn't give another, and a Traveller from before finds theirs on coming in. Six lives of random hunting are a Traveller's now. Nothing they learned is lost, and every save opens again. **`tools/amulet.sh`** has the same with a real server and player.
- **On a real server:** a Traveller saved without an amulet came back to one, somebody new had it on the quay, and somebody who hadn't come back yet had none. A picture of what a newcomer is told: two lines, lower left, which stay under Activity.
- **The published 0.115.0 game on Linux** was in the world with a Traveller who had no amulet when its server went to 0.116.0. It fetched 0.8 MB, closed, opened again, and 24 seconds later the traveler was back with the amulet on. The old game speaks protocol 105 and the new server 106, and it still understood which version to fetch. The releases page was a pretend one.
- **Linux, Godot 4.7.2, 0 failures:** route, combat, traveler, hunt, replay, settlement, respawn, accounts, sharing, select, amulet, chunking, fallow, lucid, training, care, voyage and `tools/life.sh`. Before the change: GitHub's full run on 0.115.0.
- **Not tried on a Mac.**

## 0.115.1 · What things cost

Version 0.115.1, protocol 106, archive 36, tile check `d86ef9b6f557`. [What was decided](decisions.md#2-january--what-things-cost)

**Mac route, five minutes,** alone (F5).
1. **Tarn, on the West Pier by day.** Look through what they sell, with **More**. Do 200 and 800 glints for a pack look like something to save for, or like a mistake?
2. **Vey, in the village.** She has nothing to sell, and says why. Is it clear that the red wool is worth looking for?
3. **With a Halfling or a Frosk,** ask Tarn for the surf boots. The row says "Won't fit you", and so do they.
4. **A traveler with a mantle:** is it still there, and can you put it on and take it off?

- **`tests/satchel.gd`** asks for the boots as six kinds of people, and looks that no shop has a mantle. Both are new.
- **Expectations changed on purpose,** because they bought a mantle or paid the old prices: hunt, settlement, satchel, expedition, `life.sh` and `shared.sh`. Where a mantle was bought they buy a shirt or a circlet now, and the mantle is one from before.
- **A test that passed by luck:** `tests/expedition.gd` read a file back that it had never closed. It was empty once the lines above it changed. It closes it now.
- **Measured again:** fishing with bread and with bait, twenty minutes in five places ([numbers](crafting/fishing.md#bait-and-lures)).
- **Renders** at 1280 × 720 on Linux: every page of Tarn's goods as a Halfling, the refusal, and Vey before and after.
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), satchel, content, worn, clothes, chunking, refuge, fishing, tools, key_items, expedition, select, accounts and sharing, `life.sh`, and with a server and two players `shared.sh`. Before the change GitHub had passed everything on `main`. The rest runs on [GitHub](#tests-that-run-by-themselves).
- **Not tried on a Mac.**

## After 0.115 · Nobody cuts a corner

Only how residents walk changes: version, protocol, archive and tile check as in 0.115, no save. [How it works](technical-architecture.md#043--the-hour-the-residents-day-and-the-look)

`tests/folk.gd` was red once on GitHub, 2 January: the guard 21 mm inside something at (1452.913, 3945.463). It looked like paths being tried only every 12 cm. That can't be it: the smallest circle anywhere near the residents is 0.364 m, and between two looks 12 cm apart such a one reaches in 5 mm at most. Four things were wrong, all found by walking every way there is.

| What was wrong | How deep | Now |
| --- | --- | --- |
| From one post of the grid to the next nobody but Tibb was ever asked whether the way is clear, only whether the middle of it is | 22 mm for the guard. 41 for Marl at Sinners Refuge, with the next two besides | Every leg is asked |
| A bend counted as reached too early, 1 to 4 cm short of it in Pebblewick and up to 10 at Sinners Refuge, so the next leg began inside the bend | 38 mm for Osk | Within 2 mm, everywhere |
| Steps were added up. Each is rounded, far from the map's corner by a millimetre, and always the same way | 39 mm for Teague | Each step is measured back from the bend ahead |
| A way was looked at every 12 cm | 3 mm | Each circle and wall is asked how near the way comes to it (`clear_way` in [motion.gd](../game/motion.gd)) |

- **The guard, exactly as on GitHub:** he walks from the tavern step to the south lane in the evening while somebody stands in the road. The leg is (1453.05, 3945.60) to (1452.30, 3944.85). The test sets it up on purpose now.
- **The seed:** of 385 days walked with the old code, number 279 showed it, at six minutes past eight in the evening. The old test would have missed even that one, because it looked at every fifth step.
- **A day has a number.** `godot --headless -s tests/folk.gd -- 8` is another day than the usual 7. Setting the dice wasn't enough: everybody had thrown them once before, and who has the first turn in a step went by who had come there first, days ago. `Folk.load_dice` sees to all three.
- **The test is stricter than it was.** It allows 2 mm where it allowed 10, looks at every step of whoever walks, walks all 236 ways between spots at 60 steps a second, and compares `clear_way` with a look every 5 mm on 600 legs. Tibb's own rule allowed 20 mm, twice what the test did, so he could have turned it red by himself. Both are the same now.

**All 236 ways, walked before and after.** At 60 steps a second 8 of them led into something, at 15 steps 3. Now none does, not by a tenth of a millimetre. Apart from the test, `clear_way` was compared with a look every millimetre on some 8,700 legs, in crowded places, in the mayor's house and the lighthouse, by the sea, and in deep winter on a lake and along its shore. They never disagreed. Forty-three whole days in Pebblewick were clean at every step.

**What it costs,** measured twice on a quiet computer, before and after:

| | Before | After |
| --- | --- | --- |
| Finding a way by the lanes, 256 of them | 8.1 to 8.4 ms | 8.9 ms |
| The heaviest single step of that | 2.2 to 2.3 ms | 3.0 ms |
| Finding a way for Tibb, 96 of them | 15.6 to 16.8 ms | 12.7 to 12.8 ms |
| The heaviest single step of that | 7.3 to 8.1 ms | 3.4 to 4.2 ms |
| `folk.step` over two whole days in Pebblewick | 0.109 to 0.117 ms | 0.107 to 0.113 ms |
| Asking whether one leg is clear | 30 to 139 µs | 10 to 24 µs |

**Does it notice?** Each of the four was put back as it was, and the two halves of the dice as well, one at a time. Each failed the test, in words that say who and where.

- **Left alone then, and put right since:** in solo play what stands across a tile's edge wasn't there until something touched that tile ([after 0.117](#after-0117--what-stands-across-an-edge)).
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), care and `life.sh`, before and after. After it also folk, tibb, three, barrow, coach, carriage, cast, ember, mayor, mayors_house, moonlight, picture, refuge, stride, expedition, weather, walls, ways, leaks, danger, tavern and content, and with a server and two players `shared.sh` and `tibb.sh`.
- **Not tried on a Mac.** There is hardly anything to see: at Sinners Refuge people no longer brush through corners.

## 0.115 · The last big download

Version 0.115.0. Protocol 105, archive 36 and tile check `d86ef9b6f557` as in 0.114. [What was decided](decisions.md#2-january--games-that-update-themselves) · [How it works](technical-architecture.md#0115--updates) · [For hosts](host-guide.md#how-players-follow)

**It can only be tried from one published version to the next.** F5 in Godot never updates itself, and 0.115.0 is the first that knows how. So the real trial is the release after it.

**Mac route, five minutes, when the version after 0.115 is published.**
1. **Have the 0.115.0 download installed,** and sign in once.
2. **Stay in the world, and update the server with a few minutes' notice:** `sudo /opt/clearing/update.sh in 2`. Do you notice the message? Is it enough?
3. **Wait.** The server closes and comes back. Your game takes you to the sign-in screen, says that it fetches the new version, closes, and opens again by itself. **Does it open again?** That is the one thing Linux can't tell us about a Mac. If it doesn't, open it yourself: it should then be the new version. Try it with the app in Applications, and once straight from Downloads, where macOS runs an app from a hidden copy.
4. **Does macOS complain** about the app? It shouldn't, because nothing inside it has changed.
5. **Sign in.** You are where you were.
6. **Ask somebody with Windows** to do the same.

- **New,** `tools/updates.sh`, 31 checks in 46 seconds with a tiny pretend game and a pretend releases page: two versions in one go, a server that goes back and comes forward again without anything fetched twice, a newer download over older updates, a version that won't start, one that can't be an update, one nobody published, nonsense from a server, no way to the page, a damaged download, half a download, and a file damaged later. It runs on GitHub with the rest.
- **The real game on Linux:** a 0.115.0 as players get it met a server with a pretend 0.116.0 (a changed script, a new icon, a new picture: 5.5 MB). It fetched that, closed, opened again as 0.116.0, and Mara arrived in the world. Each screen at the gate was looked at, and the two lines under the loading bar.
- **Somebody in the world while the server changes version** has the new one and is back in it about 25 seconds after the server closed, at 60, 10 and 3 frames a second. Drawn by a computer without a graphics card, at about one a second, it once ended at the sign-in screen with nothing fetched: the server's reason and its hanging up had come in the same frame. Whoever lands there after losing the connection now asks once more. Ten more tries, some of them with the game frozen for seconds at a time, all went through with and without that, so the remedy has not been seen at work.
- **The warning,** `tools/hosting.sh warned`: two players on a pretend server hear how long they have, and again at 5 minutes and at 1. Ctrl+C and `cancel` both call it off, and they hear that too. With the connection broken it goes on. With nobody there it doesn't wait.
- **The published 0.113.0 to 0.114.0:** 770,980 bytes, 21 files.
- **Windows, Mac and Linux downloads hold the same 16,421 files,** compared byte for byte in the published 0.113.0. That is why one update does for all three.
- **Not tried:** a Mac, Windows, and fetching from GitHub itself by the game, which needs the first release with an update.

## After 0.114 · Glass on the run

Version, protocol, archive and tile check as in 0.114. [What was decided](decisions.md#2-january--glass-on-the-run) · [How it works](technical-architecture.md#after-0114--glass-on-the-run)

**Mac route, five minutes.**
1. **Alone (F5), press I and M,** and run about with both open. Steer to the right, under the satchel. Do you see enough of the world, and still enough of the map? Is the change from solid to glass gentle on the eyes?
2. **Click on something in the satchel while running.** You stop, and nothing else happens. Click again.
3. **Fight something with the satchel open,** the pointer on it, and press your numbers.
4. **Shift+F12, Sail in again,** then **Skip a step** seven times. The picture should stand perfectly still.
5. **With your server and a new traveler,** go as far as the rats. Do you hear them?
- *To judge:* do you miss using the satchel on the run?

**Feedback this came from,** the creator on the Mac, 2 January: the rats are silent, the picture shakes and gives a headache, and running stops steering over open windows.

- **The rats, found:** the ears went by being in the shared world, and nobody at sea is. `tests/voyage.gd` had always heard them, because it plays alone. **`tools/born.sh`** has a real client catch one aboard a real server now. Before the change it heard 0 blows, 0 squeals and no steps.
- **`tests/stride.gd`, an expectation changed on purpose:** it said that the pointer on the satchel holds the course. Now it steers through it, a real click on its cross ends the run and doesn't close it, the second of two quick clicks is spare, the next one closes it, the bar is left alone, and mending works on the run and not standing. In a conversation the course still holds.
- **`tests/voyage.gd`** looks that the picture doesn't move from falling asleep to waking. Two renders four seconds apart are the same but for the words.
- **Renders** at 1280 × 720 on Linux, solid and glass: satchel, character, both pages of the ledger, and the map with its slider at full and low ([two of them](art/interface/glass.jpg)). The first showed the painting of the map still solid, right over the traveler. `tests/interface_views.gd` makes `keys-map-running`.
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), stride, voyage, map_window, satchel, bar, key_items, select, content, atlas, system, blows, tools, archery, care, training, indoors, thunder, clothes, canoe, leaks, dev_panel, splash and `audio/trace.gd`, and with a server and two players `born.sh`, `life.sh` and `shared.sh`. Before the change GitHub had passed everything on `main`. The rest runs on [GitHub](#tests-that-run-by-themselves).
- **Not tried on a Mac.**

## 0.114 · A piece of the moon

Version 0.114.0, protocol 105, archive 36, tile check `d86ef9b6f557`. [What was decided](decisions.md#2-january--a-piece-of-the-moon) · [How it works](technical-architecture.md#0114--the-moonstone-amulet) · [How to run a beta](host-guide.md#a-closed-beta)

**Mac route, ten minutes, with a server.** Try it on a copy of world-data, or a new one.
1. **Put `beta_bonus=25`** under `[server]` in `server.cfg`, start the server, and come in with a new traveler.
2. **The amulet is round your neck** as you come ashore (since 0.116). Is what you are told clear? Train with Bram, then see Varn at the yard gate and become a Fighter.
3. **I, then the amulet.** Read its card. Does the picture look like a piece of the moon? Take it off and put it on.
4. **Get lessons from Kest and Orla,** press L and train one. Hunt for five minutes. Do the lessons come at a pace that is fun, or do they rush past you?
5. **Watch the ledger** go on to another skill by itself. Do you mind?
6. **Stop the server, `reset-ranks everyone`, start it again.** You are still a Fighter, with your things, and without a rank.
7. **Stop it, put `beta_bonus=1`, start it again.** The amulet is plain stone now. Is that how a keepsake should look?

**Only people can judge:** whether a week of this feels like a game or like a rush, and whether the numbers hold. After two and a half hours in a group of three with the amulet on, everybody should have about 200 to 250 ranks.

- **New suite,** `tests/amulet.gd`: who gets one and when, that it is multiplied once, after a debt and only while worn, twelve lives of random hunting with nothing lost and every save opening again, that nobody can pass it on, what a client is told, both ways of `reset-ranks`, among them a file that can't be read, which is left as it was, somebody who learns asleep, and somebody who sleeps in the Fallow.
- **New with a real server and client,** `tools/amulet.sh`: a pledge to Varn, the satchel and the ledger by their own buttons, the host taking ranks back while they play and after the server has stopped, and the same world once the beta is over.
- **Found by reading, when it met what had been built since:** what settles in the Fallow was multiplied twice, and ranks taken back could return from there. Both are put right, and the suite has them.
- **The old test for it clicked in a window that no longer listens:** the ledger has had its own since 0.109. It clicks there now.
- **Found by measuring, on 29 December:** the first build renewed the set in training for ever. A bot that never opened its ledger needed 45 hours to 500 ranks, not 9. That is why it goes on to another skill now.
- **Seen in pictures:** the amulet's card in all three states, the ledger, and the character page. `tests/amulet_views.gd` makes them. Its description is longer than any other, and would have been cut off on the character page. It goes in two lines now.
- **Before and after, Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), accounts, sharing, select, fallow, lucid, named and tools, each on 0.113 and on this. On this also amulet, worn, picture and chunking, and with a server and players `amulet.sh`, `life.sh`, `shared.sh`, `online.sh` and `fallow.sh`. The rest runs on [GitHub](#tests-that-run-by-themselves).
- **Not tried on a Mac,** and nobody has played with it.

## 0.113 · Both hands

Version 0.113.0, protocol 104, archive 35, tile check `d86ef9b6f557`. [What was decided](decisions.md#1-january--both-hands) · [How it works](technical-architecture.md#0113--tools)

**Mac route, ten minutes, alone (F5).**
1. **Press I.** If you had Tarn’s rod or Linnet’s bow, they are first in the satchel. Otherwise borrow them, on the West Pier and in the Fighters’ Yard.
2. **Choose the rod and press Take in hand.** Look at yourself, in the world and with **C**. Does a rod carried like that look right?
3. **Buy bait from Tarn, choose it and press Use.** Then press **C** and look under **Ammo**.
4. **Light a torch and press E by the water.** The torch goes out and you cast. Is it plain why?
5. **With a fish on, press 1.** The line is gone and your sword is out. Is that what you would expect?
6. **Fish after dark.** Is it too dark, or is it a reason to bring somebody?
7. **Ask Tarn to take the rod back,** and borrow it again.

**Together, `Kettlewick.command`.** Mara fishes and Thorn stands by with a torch. Can each see what the other holds?
- *To judge:* do eight spaces still feel like enough? Did you look for the ammo place where it is? Should the rod go away by itself when you walk off?

- **`tests/tools.gd`:** somebody saved before this, with room and without; that it is saved and read again, and a spoiled hook loses nobody; one pair of hands, for everything that can be in them; lending, giving back and buying, with a full satchel too; what a tampered client might ask for; what others see; what ends the fishing; the buttons, the double click and the ammo place; that no two places on a page touch; the bar.
- **It found one fault before anybody else could:** a client that asked to *wear* a rod stopped the server in the middle of that request. Now it is refused.
- **Read through once more by somebody who hadn’t written it** (another Claude). No way to lose or double anything from an ordinary save, and nothing for a tampered client. Three small faults in the satchel window and the version in `tests/chunking.gd` were put right. Left as it is: with a full satchel, a full chest and all three tools in an old save, the chest has 43 stacks and shows 42 until something is taken out.
- **Expectations changed on purpose** in archery, atlas, bar, chunking, fishing, gm, key_items, loan, picture, voyage, weapons, wire and peers: a loan is a thing in the satchel and no longer a mark, and a row is one longer. In `tests/fishing.gd` a better rod is in hand from the next time one begins, and no longer in the middle of a cast.
- **Renders** at 1280 × 720 on Linux: the satchel, the character page with each tool, the Abilities page, the rod carried and cast by day and at night ([three of them](art/interface/tools.jpg)).
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), accounts, sharing, select, and about 30 more around what changed. With a server and two players: `life.sh`, `fishing.sh`, `shared.sh`, `online.sh`, `gm.sh`, `loan.sh`, `hands.sh`, `forge.sh`, `chest.sh` and `torches.sh`. The rest runs on GitHub.
- **Not tried on a Mac,** and nobody has played it.

## 0.109 · Who wants what

Version 0.109.0, protocol 100, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#1-january--who-wants-what) · [How it works](technical-architecture.md#0109--windows-key-items-and-the-log)

**Mac route, five minutes, alone (F5).**
1. **Press K** in Pebblewick. There is nothing there, unless Tarn or Linnet has lent you something.
2. **Ask Tarn for a rod,** on the West Pier, and press **K** again. Then **I**: the bottom of the satchel says so too.
3. **Ask a few people whether they are missing anything.** Press **K**: each of them is there, with what they said. Pick one of the things up and look again.
4. **Press M with key items open.** Both stay. Press **L**: which of them closes, and is it the one you expected?
5. **Start a fight and watch the lower left.** Then click **Activity** and scroll.

**Together, `Kettlewick.command`.** Speak to Thorn with Enter while Mara fights rats. Click **Chat**, then **Activity**.
- *To judge:* do you miss the log where it was? Is the corner easy to read on the Air, and do the lines stay long enough? Do two windows cover too much of the middle? Does it bother you that a thing is fetched back after the second midnight?

- **`tests/key_items.gd`:** every thing anybody can miss has a picture and a colour of its own; no name is given away before its owner has spoken; who wants it is known past midnight; a client shows what the server knows; the coal; each loan; as many as there can be at once fit on the page; every two windows side by side, and the third, at four sizes of screen; the chest beside the satchel; Esc and the System window.
- **`tests/tidings.gd`** for the log alone, and **`tests/chat.gd`** for both together: what shows and for how long, that neither crowds out the other, the tabs, the wheel, a click through to the world, a fall told once, and room for two windows.
- **The tests that used one window** now use the one their page is in: satchel, atlas, bar, select, stride, system, leaning and training.
- **Expectations changed on purpose:** `tests/dev_panel.gd` said that K does nothing any more, because it was one of the old development keys. Now it looks that K opens the key items and nothing else, and that Shift+K and Ctrl+K still do nothing.
- **Renders** at 1280 × 720 on Linux of every page, alone and together ([key items and the map](art/interface/key-items.jpg)).
- **Linux, Godot 4.7.2, 0 failures:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), 40 more around what changed, and `tools/life.sh`, `tools/shared.sh` and `tools/online.sh` with a server and two players. The rest runs on GitHub.
- **Not tried on a Mac,** and nobody has played it.

## After 0.107 · Steadier running

**Creator, on the Mac, with a server of their own on it:** "slight hiccups when running still. [...] Every few seconds, the screen jerks a few pixels. I think we addressed this once before".

It looks like [the one of 0.36](#036-follow-up--smooth-frames), and its cure still holds. Three other things do the same to the eye.

**1. The engine's own smoothing of frame times,** on by default in Godot. It takes the display for a whole number of pictures a second and hands time out in whole pictures. Where that is not quite so, what is left over adds up, and then one picture moves on by two. Or the game runs ahead of the clock, and sends the server more steps than it may take. The engine's own code (`main_timer_sync.cpp`, 4.7.2), fed for five minutes with pictures as such displays show them:

| Pictures a second | With the smoothing | Without |
| --- | --- | --- |
| 60.00 | none | none |
| 59.94 | one jerk every 16 s | none |
| 59.79 | every 4.7 s | none |
| 60.20 | none, but 12 steps a minute too many | none |
| 70 to 80, as many as can be drawn | every 1.5 s | none |
| 74 to 76 | every 3 to 8 s | none |

It is off now (`run/delta_smoothing` in project.godot).

**2. A server never came back to a tick it had missed.** Two are taken in one frame at most, and the engine lets go of the rest. Each left one step waiting. Eight may wait, and from then on every further one put whoever was running back by 11 cm. Most of the eight were taken from the start: a game that is still loading sends several steps at once, and those waited ever after, which was also up to 0.13 s of delay on everything one did. Now a server takes the missed ticks a little later, one more at a time ([beat.gd](../game/server/beat.gd)), and what waits is taken up while somebody stands still.

**3. `--max-fps 60` in Kettlewick.command and Join Kettlewick.command** held the picture back with a second clock beside the display's. [display.gd](../game/display.gd) says why that loses one every so often. It is gone. A limit can still be chosen on the Graphics page.

**A real server and a real client** on the clock, encrypted, on Linux. The server was made to stand still for 130 ms every five seconds, and the client ran for 250 m:

| | Before | After |
| --- | --- | --- |
| Put back | 8 times, by 43 to 65 cm | never |
| Steps waiting | 4 to 7 | 1 |

Left alone, the server took 1.1 ms a tick and nobody was put back, before or after.

`tests/smooth.gd` has all three: the settings, a server that stands still, and a game that is still loading.

**Not tried on a Mac.** Which of the three it was there is not known. The first fits best, by the 70 to 80 pictures a second the creator's Mac has shown.

**Mac route, three minutes, the way you played when it jerked.** Start the server afresh as well.
1. **Press F3 and run in a long line** for a minute or two. *To judge:* does it still jerk?
2. **If it does, look at the last line of F3 as it happens.** "Put right … times in a minute" goes up with a jerk: it is the server. It doesn't, and "longest … ms" on the first line is well over 17: it is the drawing. Neither: say so, and it is something else.
3. **Type `status` in the server's window** and send the Load line with it.

## After 0.107 · The Marigold by night

Version, protocol, archive and tile check as in 0.107. [What was decided](decisions.md#1-january--the-marigold-by-night) · [How the picture was made](art/passage/landfall/README.md)

**Mac route, two minutes, solo.**
1. **Shift+F12, Sail in again.** You choose again who you are. What you have and know stays.
2. **Skip a step,** in the same panel, seven times. The last one is the sleep.
3. **Watch it to the end,** in the window and in full screen. *To judge:* is there time enough to look? Is the writing easy to read? (The slow drift gave the creator a headache. It [stands still](#after-0114--glass-on-the-run) now.)
4. **Up on deck, to the captain.** "When do we land?" is gone, and "Where does she go now?" is there.

- **`tests/voyage.gd`** has the captain both ways: before bed she is asked when they land and not where she goes, and in port the other way round, with the answer.
- **Looked at in renders on Linux,** at 1280 × 720, 1280 × 800 and 1720 × 720, with all three lines up. Nothing is cut off on the first two. On the wide one the top of the mainmast is.
- **`tests/voyage_views.gd`** no longer ran, because its travellers lacked the colours chosen at the barber's mirror, and runs again. `asleep=3,8` takes the picture while they sleep.
- **Linux, Godot 4.7.2, 0 failures:** route, combat, traveler, hunt, replay, settlement, training, content, tone, voyage, guise, hair, indoors, splash, accounts, sharing, born, select and `life.sh`. The full set runs on GitHub.
- **Not tried on a Mac.** What a graphics card makes of the drift, a software renderer can't show. *The creator's did: it shook.*

## On an iPhone or iPad

Made on 31 December, on `main` since 2 January. [What was decided](decisions.md#31-december--on-a-phone) · [How it works](technical-architecture.md#on-an-iphone-or-ipad)

| Test | What it looks at |
| --- | --- |
| `touch` | Real touches through the window, alone: the stick in eight directions, from two sides and from high up, coasting and braking, aiming with a stick, a second finger that shoots in four directions and how near the finger the arrow lands, zoom, windows, speaking, a work, a fall, and whether everything fits on three phones and an iPad. With the direction of the shot turned round on purpose it fails |
| `touch_together` | The same in shared play: the gate, speaking aloud, choosing somebody, shooting, a lost connection |
| `touch_views` | Pictures of all that, looked at |
| `sh tools/ios.sh project` | Makes the Xcode project, on Linux as well |

**Needs a Mac and a phone:** everything about Xcode, signing and installing; whether it starts, how much memory iOS lets it have, how fast and how warm; and how any of it feels. [A route for one evening](ios.md#what-only-a-phone-can-tell).

## 0.107 · The rest of the map

Version 0.107.0, protocol 98, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#1-january--the-rest-of-the-map) · [How it works](technical-architecture.md#0107--the-rest-of-the-map)

**Mac route, five minutes, solo.** You need about 20 glints.
1. **Shift+F12, Go to a place…, "The halfway fire".** Press **M**. The line under the map should name Mab.
2. **Buy the map from Mab** and press **M**. Does the fog lifting feel like something you paid for?
3. **Go to Chum's Toll and Fort Rostock.** Is the arrowhead about where you think you are?
4. **Go to Cedarhearth and press M.** It should name Aldous. Would you have gone back to the bridge for it?

*To judge:* are 8 to 14 glints too much or too little? Is it a pleasure that each map has its own seller, or a nuisance?

- **`tests/atlas.gd`:** each of the six is sold by the right person only, for the right price, once. 30 known places lie on the map that should show them, or on none. The line under the map names the right person in 14 cases, and fits. Mab sells over the server's own rules, and not from across the country.
- **Looked at in renders, Linux:** all six shop windows, all ten maps together, the marsh and the far north. `tests/atlas_views.gd` makes them again (`reach`, `east`, `marsh`, `north`, `far-shop`).
- **Expectations changed on purpose:** that test said Fort Rostock, Cedarhearth and Tamarak had no map, and that the line for Tamarak was "nobody has drawn this far".
- **Linux, Godot 4.7.2, isolated storage, 0 failures on the finished change:** the seven gameplay suites (route, combat, traveler, hunt, replay, settlement, respawn), atlas, content, chunking, select, accounts, sharing, halfway, landmarks, refuge, folk, satchel, delivery, wire, `tools/life.sh`, `tools/shared.sh`, `tools/online.sh` and `tools/upper.sh`. Before the change, GitHub had passed every test on the same game code as 0.106.0.
- **Not tried on a Mac,** and nobody has played it.

## 0.106 · Anywhere at once

Version 0.106.0, protocol 97, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#1-january--anywhere-at-once) · [How it works](technical-architecture.md#0106--anywhere-at-once)

**Mac route, three minutes, `Kettlewick.command`.**
1. **In Mara's window press Shift+F12** (perhaps fn+Shift+F12) and choose **Go to a place…**, then Cedarhearth. How long is it before the town looks finished?
2. **Send Thorn to the same place.** They stand side by side.
3. **Start a fight and leave it that way.**

**With friends, from the downloads.** Set `teleport=true` in server.cfg first ([host guide](host-guide.md#12-settings-servercfg)).
- *To judge:* does the download open on Windows and on a Mac with only the steps in How to play.txt? Is 800 MB too much to ask? Does anybody get lost by going everywhere at once?

- **`tests/teleport.gd`,** a few seconds: nobody is moved where it is off, nor to a place that isn't on the list; every place on it is open ground; not twice within three seconds; two at one place stand side by side; not for the fallen; and server.cfg with and without the setting.
- **`tools/online.sh`** has it over a real encrypted connection, refused before the restart and allowed after it.
- **The real client in a window,** on Linux, from the pier in Pebblewick to Cedarhearth: there 46 ms after the click, with the town drawn in the first picture.

## 0.105 · Lying fallow

Version 0.105.0, protocol 96, archive 34, tile check `e8e5334dd43e`. [What was decided](decisions.md#30-december--lying-fallow) · [How it works](technical-architecture.md#0105--lying-fallow)

**Mac route, five minutes, solo.**
1. **Shift+F12, Go to a place…, "the Fallow, the door"** in the column of Pebblewick and the coast. Look round first. Does the field look different from the ones beside it? Would you notice the hump by yourself?
2. **Go in.** Is it dark enough to feel like under the ground, and light enough to find Moll and the beds?
3. **Talk to Moll.** Is it plain how one stays there, and what for?
4. **Light a torch outside and carry it in.** It goes out on the last step.
5. **Come again at night.**

**Mac route, ten minutes, `Kettlewick.command`.** A day lasts five minutes there. Have Mara and Thorn walk together until Thorn can be brought along, as in [0.101](#0101--fast-asleep), steps 1 to 3.
1. **Hunt something with Thorn,** so that there is something to settle.
2. **Walk Thorn to the Fallow and close Thorn's window** down there.
3. **In Mara's window press O.** Thorn "lies fallow". Choose **Bring along**. What do you read?
4. **Go down as Mara.** One more bed is taken.
5. **After two or three minutes type 2 in the Terminal window** and press Return. What does Thorn read?
- *To judge:* is the walk from Pebblewick right, or a nuisance if somebody does it every evening? Is "lies fallow" plain to somebody who has never been there?

- **`tests/fallow.gd`,** six seconds: that the hump stands where the rules say and its inside is what is drawn as inside; on foot from the lane to a bed at the back and out again; that no creature goes in; torch, ember and glow; whom one can bring along and what one is told; a dream that ends as the friend lies down there, and at the door; what settles, for Fighters and Healers of 5 to 1,000 ranks who hunt a lot every day for twenty days, never over 300 in a day nor over a tenth in all; that signing in and out all day brings no more, nor a month away, nor a clock set back; somebody who owes the Earth; a lost connection; the server closing; a spoilt file; and that each remark is made once.
- **`sh tools/fallow.sh`,** a real server and two clients, half a minute: Thorn signs out down there, Mara's own client is told, looks for them, finds only earth and sees one more bed taken. Then Thorn is back with a little more, and the bed is free. *On 1 January it failed once on GitHub: Thorn had left again before Mara was told they were there. Now Thorn stays until she has seen them.*
- **Linux, Godot 4.7.2: 0 failures** in everything GitHub runs, the seven gameplay suites, accounts, sharing, select and `life.sh`, `shared.sh`, `online.sh`, `lucid.sh`, `fallow.sh` and `upper.sh` among them.
- **Pictures** by day and night, outside and in (`tests/fallow_views.gd`). They showed that the rooms were too dark to find anybody in, that the grass hid the shape of the hump, and that weeds grew on the floor. Later, that a root across the hall hid Moll's face.
- **An old fault of Tibb's,** which turned the tests red once: back from a step aside, tired of waiting for somebody, he could cut three centimetres through the corner of a wall. `tests/tibb.gd` now sets that up on purpose, and he looks for another way round.
- **An old fault of the settings file,** `client.cfg`, which turned them red once more: a second window of the game that opened while the first was writing it could read half of it, and keep only that. It is now written aside and swapped in whole. `tests/system.gd` reads it all the while it is written.
- **The travel map is redrawn.** The way to each place takes as long as before.
- **Not tried on a Mac,** and nobody has gone looking for it by themselves.

## 0.104 · Waking up

Version 0.104.0, protocol 95, archive 34, tile check `79607d6d04d4`. [What was decided](decisions.md#29-december--waking-up) · [How it works](technical-architecture.md#0104--waking-up)

**Mac route, ten minutes, `Kettlewick.command`.** There a lucid stays one minute instead of five. Bring Thorn along as in [0.101](#0101--fast-asleep), steps 1 to 3. Then in Mara's window:
1. **Hunt something together,** so that Thorn has learned something.
2. **Run for about half a minute** in one direction, away from where Thorn signed out.
3. **Type 2 in the Terminal window** and press Return. Thorn's window opens. What do they read? Is it plain that they learned something?
4. **Back to Mara's window.** She is told that Thorn is stirring. Watch the lucid for the minute. Do you see it grow pale? Is it plain that it will go?
5. **Once more, but have Thorn run to Mara** before the minute is over. The lucid is gone before the two can see each other.
6. **Once more, and close Thorn's window** within the minute. The lucid stays, with its colours back.
- *To judge:* are five minutes right? Is it a pity that the lucid goes when the friend is still 100 metres off?

- **`tests/lucid.gd`,** `waking`, `company` and `many`, six seconds: what either is told and when, to the second; that nothing is learned any more, and Mara keeps it; a lost connection; signing out again, with the save unchanged; a fight and somebody lying there when the time is up; whoever is turned away at the door. Then Thorn runs at Mara and the two are never nearer than 100 metres, is suddenly beside her, signs in beside her, and comes as another traveler of the same account.
- **Twenty who dream of one friend** (`many`), side by side, and hunt far more than anybody can in a day. The friend learns 600, as from one alone. Signing in and out and a new dreamer add nothing on that day. Somebody of 1,000 ranks learns 900, where it could have been 11,840 before.
- **`sh tools/lucid.sh`,** a real server and two clients: Thorn signs in again far from Mara, and from then on both clients fail the run if either ever has Thorn and the lucid in the world together. They don't, also when the server puts the two side by side.
- **Linux, Godot 4.7.2: 0 failures** in route, combat, traveler, replay, hunt, lucid, accounts, sharing, select, content, chunking, picture, leaks, draw, company, archery, bar, system, chat, dev_panel, landmarks, guise, worn, `life.sh`, `shared.sh`, `online.sh`, `lucid.sh` and `upper.sh`.
- **Pictures** by day and by night, fast asleep, half way and all but gone (`tests/lucid_views.gd`, with `waking`). They showed that hair kept its colour on a figure that was nearly white.
- **Not tried on a Mac,** and nobody has been woken up by hand.

## 0.103 · One key for all of it

Version 0.103.0, protocol 94, archive 34, tile check `79607d6d04d4`. [What was decided](decisions.md#29-december--one-key-for-all-of-it) · [How it works](technical-architecture.md#0103--the-development-panel)

**Older routes below name keys that are gone.** [Which button each one is now](dev-panel.md#which-key-is-which-button).

**Mac route, five minutes, solo.**
1. **Shift+F12,** or fn+Shift+F12 on a MacBook. Does it open? Point at a few buttons and read the line below.
2. **Press An hour on** until it is dark, then **Seasons and weather…** and choose something. Esc.
3. **Shift+F12, Go to a place…** Pick one. Is anything cut off?
4. **Run, and open the panel while running.** You should run on. Press **Nothing hurts** on the way.
5. **Next look** and **Next weapon,** a few times each. Can you see enough of yourself beside the panel? Then **All clothes**, and again for your own.
6. **Erase everything…,** and then **Keep them.** Is it plain enough what it would do?
7. **Press the old keys:** T, K, R, S, N. Nothing should happen.
- *To judge:* is anything missing, or in the wrong group? Is there one you press so often that it should have a key again?

- **`tests/dev_panel.gd`,** ten seconds: everything of the brief is on it once, every word fits, it stands clear of bar, prompt and dock at three window sizes, it takes turns with the other pages, the old keys do nothing alone with or without Shift and Ctrl, erasing asks and "twice on the same place" isn't yes, what works aboard, and what a real and a development server's players get. It also presses whatever isn't marked as kept and compares the save. **That found one:** All clothes was saved as "in their own clothes". Put right.
- **The tests that pressed the old keys** press the panel now, or call what the key called: route, landmarks, canoe, sunfire, strays, voyage, daze, wisp, peers, training, loan, torches, named, weapons, lagoon, archery, stride and system. None was taken out. `daze` tried that Ctrl+D is not D, and now that D is nothing.
- **`tests/system.gd`** also looks the other way round now: no key stands on the Keys page that nothing listens for.
- **Linux, Godot 4.7.2: 0 failures** before (27 suites and `life.sh`) and after, in route, combat, traveler, hunt, replay, landmarks, canoe, sunfire, strays, voyage, daze, wisp, training, loan, torches, named, weapons, lagoon, moonlight, stride, archery, bar, satchel, giving, select, display, atlas, worn, born, ember, accounts, sharing, company, content, chat, hands, system, chunking, `life.sh`, `shared.sh` and `online.sh`. In `shared.sh` a client changes its body by the panel on a real development server.
- **Pictures** at 1280 × 720 (`tests/dev_panel_views.gd`): beside the bar, asking, with the character page in its place and back, aboard, and on a development server.
- **Not tried on a Mac.** Whether macOS or the Godot editor keeps Shift+F12 for itself is unknown.

## 0.102 · At your word

Version 0.102.0, protocol 93, archive 34, tile check `79607d6d04d4`. [What was decided](decisions.md#29-december--at-your-word) · [How it works](technical-architecture.md#0102--orders-for-whoever-walks-with-you)

**Mac route, ten minutes, `Kettlewick.command`.** Bring Thorn along as in [0.101](#0101--fast-asleep), steps 1 to 3. Then in Mara's window:
1. **Look at the small row above your bar.** Is it plain what each of the four is for, without pointing at them?
2. **9, and walk off.** Thorn waits. Keep going: at about the edge of what you can see they give up and come after you.
3. **8, and walk into a creature.** Thorn keeps right behind you and strikes nobody. **7,** and they join in.
4. **0, and steer.** You are Thorn for 20 seconds. Does it feel sluggish next to steering yourself? Is it plain that Mara is standing there with nobody at home?
5. **Lead them round behind a house and press 9.** Walk to the other side and press 7. Do they find their way?
6. **Lead them while a creature is at Mara.** The first blow should bring you back.

- **`tests/lucid.gd`,** about 25 seconds: every order, by itself and in a fight, who may give one, the edge of how far one can be led, and everything that ends it.
- **Sent somewhere awkward and called from far off,** in the same suite. 54 times: led about at random from the font, inside houses, upstairs and at the doorways of the hive, told to wait, and left as far as Mara got, up to 35 metres. All 54 were with her again within 20 seconds. From the font, houses and upstairs, 27 of 30 came on foot. In the hive she was mostly through a doorway and too far off already before she called, and there they are simply with her.
- **`sh tools/lucid.sh`,** a minute and a half, a real server and two clients: by the keys, by a click and by Esc. While Thorn was led 13 metres, Mara didn't move and nothing had to be put right. This run found that a client could think the rest was over a moment before the server did.
- **Linux, Godot 4.7.2: 0 failures** in route, combat, traveler, replay, hunt, lucid, accounts, sharing, select, content, chunking, picture, leaks, draw, company, barrow, group, hands, teachers, coach, archery, bar, system, chat, wisp, canoe, `life.sh`, `shared.sh`, `online.sh`, `lucid.sh` and `wisp.sh`.
- **Pictures** of the row, while they wait, while they are led and beside an open page, and of the Keys page (`tests/lucid_views.gd`, with `orders`).
- **Not tried on a Mac,** and nobody has led one by hand. How it feels over a slow connection is unknown.

## 0.101 · Fast asleep

It comes with 0.102. [What was decided](decisions.md#29-december--fast-asleep) · [How it works](technical-architecture.md#0101--friends-who-walk-in-their-sleep)

**Mac route, ten minutes, `Kettlewick.command`.** A development server and two windows, Mara and Thorn. Nothing touches your own world.
1. **Stand the two together** for about ten seconds. On a real server it takes ten minutes.
2. **In Mara's window:** O, choose Thorn, **Befriend**. Then close Thorn's window and wait about ten seconds.
3. **O, choose Thorn, Bring along.** Is it plain at a glance that this isn't really Thorn? Too pale, or not enough?
4. **Run about with them,** through a door, around the houses, and stop suddenly. Do they get in your way?
5. **Go hunting.** Does it feel like company, or like a tool? Do they do anything foolish?
6. **Bring Thorn back:** type 2 in the Terminal window and press Return. The lucid leaves, and Thorn hears what they dreamt.

- **`tests/lucid.gd`,** a few seconds: who may come and who not, how strong they are, that no save is touched, that they count for nobody, what they learn and its measure for a day, following across country, through houses, over six flights of stairs, through all twenty doorways of the hive and after a leap, mending, raising, fighting, the milestones, and what outlasts a restart.
- **`sh tools/lucid.sh`,** a minute, a real server and two clients: they meet, one signs out and comes along by the button on the page, both hunt, and the friend comes back and has learned it. The client also asks for five it may not have, and gets none. Mara walked straight through her lucid and was never put right.
- **Bots, 30 to 40 fights each.** How often a bot won with one lucid, a Healer beside a Fighter or the other way round. About 15 points either way are chance.

| You | Against | A lucid like you | Of a veteran, 1,000 ranks | Of a newcomer, 20 ranks | Two like you |
| --- | --- | ---: | ---: | ---: | ---: |
| Fighter, 60 ranks | 3 holt hounds | 38% | 35% | 25% | 97% |
| Fighter, 150 ranks | 2 gloam hounds | 27% | 18% | 15% | 90% |
| Healer, 60 ranks | 3 holt hounds | 68% | 65% | 63% | not tried |
| Healer, 150 ranks | 2 gloam hounds | 43% | not tried | not tried | 100% |

- **Linux, Godot 4.7.2: 0 failures** in route, combat, traveler, replay, hunt, lucid, accounts, sharing, select, content, chunking, picture, leaks, draw, company, barrow, group, hands, teachers, coach, `life.sh`, `shared.sh`, `online.sh` and `lucid.sh`. After those only how a lucid follows through the hive and a reused name were changed, and the lucid suite was run again.
- **Pictures** of a lucid by day and by night and of the page (`tests/lucid_views.gd`).
- **Not tried on a Mac,** and no person has played with one. In the hive they have only followed there, and never fought.

## 0.100 · Further north

**Spoilers.** Version 0.100.0, protocol 91, archive 34, tile check `79607d6d04d4`. [What was decided](decisions.md#29-december--further-north) · [The design, with spoilers](upper-lakes.md) · [How it works](technical-architecture.md#0100--the-upper-lakes)

**Mac route, ten minutes, solo.** F9, then a stop under *The Upper Lakes*.
1. **The Put-Down.** Look at what people have left, then run north on the road for two minutes. Does it feel like the start of somewhere? Is it too quiet, or too busy?
2. **The Open Camp.** E lights the fire. Stand still beside it. A grey bird comes. Lay the fire again before you go.
3. **Sinners Refuge, towards evening.** Go in at the Overdue. Talk to Nance, to Una by the wall, and to Bartle, who is on the roof. **Watch how smooth it runs here,** with everybody at supper: it's the heaviest picture up there.
4. **The Kettles.** Step into a pool and stand still.
5. **The Three Rounds, by day.** Something goes round and round a hill. Walk at it, once. Then get below it.
6. **The Dark Shore, at night with a torch.** See what the torch draws. Then stand still, listen to the lake, and see whether you want to be there.
7. **The island in Mudpool, around midnight.** Stand still for half a minute.

**Only a person can judge:** the loons (nobody has heard them yet, nor the weeping, nor the beaver's slap: they were made in code), how the animals move, whether the voices in the Refuge land, and the frame rate in points 3 and 6.

**For two:** one at Say and one at Pardon, the two great stones on either side of Longreach. Say something.

**Linux, Godot 4.7.2, on the final land: 0 failures** in crossings (the Carry, the Downs and the Dark Shore), pockets and `reach.py` (4,275 places, none out of reach). On the land as it was one den earlier: reach, lake_animals, tall_tales, refuge, upper_marks (201 checks), canoe (449), landmarks, chunking, content, wild, respawn, draw, leaks, roofs, cast, atlas, tone, signs, elusive, creatures, banks and earth. **GitHub's full run on 29 December: all thirteen jobs green** (35e16e4), every suite, the native part and the scripts that play it through for two.

- **What the first full run found,** ten checks in all. Put right in the game: a frame of cords with no footprint said, a roof nobody had called dry, a pool in the wrong light, Marl's window too tall (she sells and buys, so what she sells is now the last page), Drury with a face that was taken (he's a Frosk now), and two roads too quiet.
- **Found by drawing the map:** the small picture of the whole land's heights was older than the tiles. The ground was up to 13 metres wrong in a strip north-west of Keg Lake. `--upper` writes that picture too now.
- **Checks that were changed on purpose,** because the world has new things in it:
  - *draw:* the Bailiff leaves something rare as well.
  - *respawn:* he and the slantbacks always come back to the same spot.
  - *wild:* swimmers may be in the water, moths over it, and the herd is only counted along while nobody is near.
  - *leaks:* the herd's way is read once and kept, so it's read before the counting starts.
  - *reach:* no creature that swims or flies needs firm ground, only its den does.
  - *walks:* 9.5 letters a tile, instead of 10,000 for the whole land.
  - *cast:* ten of one people, not nine. *earth:* one of her statues is allowed west of the toll bar. *elusive:* lights by the lakes as well.
- **Seen in pictures only:** each of the thirteen places by day, some at night, in mist and in snow, the herd on the road and by the lake, moths at a torch.
- **Heaviest pictures:** supper in the Overdue 405 draws and 1.05 million triangles, the Open Camp at night 374 and 0.9 million, the Put-Down 320 and 0.64 million. Cedarhearth, for comparison, 232 and 0.4 million.
- **Seen once and not looked into:** `meadow.gd` line 352, an index out of range, in a render script. Older than this work.
- **Not tried on a Mac.**

## 0.99 · The way to Keg Lake

Version 0.99.0, protocol 90, archive 34, tile check `aef23b23f904`. [What was decided](decisions.md#29-december--the-way-to-keg-lake) · [How it works](technical-architecture.md#the-banks-of-a-river)

**Mac route, five minutes, solo.** Nothing of the canoe is saved.
1. **F9, "A canoe by the way to Keg Lake", E** to get in. The mouth of the channel is just west of you.
2. **Up through it, north.** Trees on the right, a high bank on the left. Try to land at each. Then land on the grey shingle, on either side.
3. **On, straight out onto Keg Lake,** and don't stop. Does the mist feel like the lake, or like an edge? Does the canoe come round gently?
4. **Try to get past it** along either shore.
5. **Once more at night with a torch.** Does the fan stay as it was in the mist?

- **Bots on Keg Lake:** straight at the mist, slantwise, along both shores, drifting asleep and blind. None came nearer to the edge than 38 metres, most 45 to 50, and all got away again.
- **`tests/banks.gd`** goes over both waters. Of the channel 68 places in 100 are open, and both banks are nowhere shut at once. Whoever would wake inside something is looked for along every bank now, which had only been done for the first 800 metres of the river: 3.5 metres at most.
- **Linux, Godot 4.7.2, on the new land: 0 failures** in banks, canoe (442 checks), tiles, relief, chunking, landscape, landmarks, content, water, tone, roads, ways, strays, sunfire, deep, fishing, walks, route, combat, traveler, replay, hunt, tempers, plots, settlement, walls, lagoon, wisp, leaks, weather, accounts, sharing, `life.sh`, `shared.sh` and `online.sh`. `reach.py`: 3,814 places, none out of reach.
- **`tone` failed once** when four suites ran at a time, on files that take long to load, and passed twice by itself.
- **Not tried on a Mac.**

## 0.98 · The banks of the river

Version 0.98.0, protocol 89, archive 34, tile check `983cd55c3c01`. [What was decided](decisions.md#29-december--the-banks-of-the-river) · [How it works](technical-architecture.md#the-banks-of-a-river)

**Mac route, five minutes, solo.** Nothing of the canoe is saved.
1. **F9, "A canoe by the log bridge", E** to get in. You are standing by the first grey landing.
2. **Let the river take you, and keep near one bank.** The left one soon stands high: "Too high here." Then come close trees: "You'd never get it through those trees."
3. **Go on for about three minutes.** There is a long quiet reach, and after it both sides stand high.
4. **Land on the grey shingle just past that,** on either side, with E. Did you see it in good time?
5. **Walk back up into the trees by the water.** Can you always see yourself?
6. **Once more at night with a torch,** if there is time. Is the grey still easy to find? Does the fan stay as it was by the woods?

`tests/banks.gd` tries both banks every five metres by the canoe's own rule: every landing lets somebody in, no high bank does, 11 places in the woods do, and 73 in 100 are open over the whole river. It also looks for whoever would wake inside something, and at how water meets rock.

- **Linux, Godot 4.7.2, on the new land: 0 failures** in banks, canoe, tiles, relief, chunking, landscape, content, water, roads, ways, strays, sunfire, deep, fishing, walks, route, combat, traveler, replay, hunt, landmarks, tempers, plots, settlement, walls, lagoon, wisp, accounts, sharing, select, `life.sh`, `strays.sh`, `shared.sh` and `online.sh`. `reach.py`: 3,814 places, none out of reach.
- **`shared.sh` failed once,** when it ran beside another test with a server and never got a connection. By itself it passed.
- **The healer's three walks** still end where they did, two of them at this water: bots got home 12 of 12.
- **Bots in the canoe:** paddled from the lake to the end about 9 minutes, drifting about 20. Along both banks, blind, asleep on and off, against the current and pressed at the bridge as well: never off the water, 7.9 m/s at most, and free again from every bank. One, blindfolded, needed more than nine seconds to get away at the very end, where the river lets go.
- **Pictures** of six places by day and night. The sea's shores were compared with 0.97 and look the same.
- **Not tried on a Mac.** The drawing cost is counted in triangles, not in frames a second.

## Down the river

**Solo, on `main` since 28 December.** `tests/canoe.gd` as [before](#a-canoe-to-try), with 405 checks now: the river, both bridges and their trunks, the end of the ride, landings, ducking, and that nobody walks through the canoe.

- **The glide is what it was.** 14 outings on still water, 42,000 steps, compared before and after: the same to the sixth decimal.
- **Bots, from the lake to the end:** paddled down the middle about 9½ minutes, drifting about 20. Along the banks, blind, asleep on and off, against the current and pressed at the bridge: never off the water, 7.9 m/s at most, and free again from every bank and trunk. The river lets go at about (4502, 1915), beside open bank.
- **Linux, Godot 4.7.2, with the ride and the fixes: 0 failures** in route, combat, traveler, replay, hunt, `life.sh`, `shared.sh`, landmarks, content, tone, water, weather, walks, smooth, stride, steady, display, voyage, archery, daze, moonlight, wisp, leaks, poses, fishing, clothes, lagoon, satchel and torches. After that only `trip.gd`, one word in `glide.gd` and one number in the water shader changed, and the canoe's own test was run again.
- **Not run:** accounts, sharing, select and `online.sh`.
- **Not tried on a Mac,** and nobody has heard the river yet.
