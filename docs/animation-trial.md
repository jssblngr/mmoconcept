# Animation library trial (branch only)

Is it worth taking clips from a free CC0 animation library instead of scripting every clip? This was a contained experiment on `claude/animation-trial`. No character, clip or game file changed, and nothing under `game/` is new. It ran while character development was paused, at the creator's request.

## Recommendation

**Adopt only for new motions the game lacks, and keep the library as reference otherwise.** Don't replace the walk or the timed swing.

* **Walk.** The library walk retargets cleanly and is a fair walk. It is not better than the tuned one, and it is worse at what the game checks: feet stay flat for a third as long and roll more. Its arm swing waves the carried sword up in front of the body. On the halfling it becomes a high-stepping march.
* **Swing.** The library attack is the wrong motion for this game. It is a 1.5 s overhead-to-ground lunge that steps 31 cm. It can be squeezed into the game's 0.43 s window and passes the existing wind-up and cross checks. But the blade then runs from 1.9 m overhead to the ground while the game's arc is drawn at chest height. With a mantle on, the deep crouch tips the cape out like a board.
* **Kneel.** This is where the library earns its keep. A kneel-and-reach with believable weight shift came out of the pack in minutes. Two automatic fixes made it usable on the plain shirt (lift the knee out of the ground, keep the boots on top of it). It still needs work: the hands reach 5 cm into the ground, the sword must be hidden, and the long mantle turns into a rigid tent. That last fault is the real cost, and it is the same one the attack shows.

The pattern: retargeting is now cheap and reusable. What costs is everything the library doesn't know about this game. That means the carried sword, the mantle on one Cape bone, the arc effect and timing, and short bodies. Those costs land hardest on the motions the game already does well.

## Provenance and licence

| | |
| --- | --- |
| Pack | Quaternius, *Universal Animation Library*, Standard (free) version, 45 of the 120+ clips |
| Pack page | https://quaternius.com/packs/universalanimationlibrary.html: “Free to use in personal, educational and commercial projects. (CC0 License)”, licence field links CC0 1.0 |
| Downloaded from | https://opengameart.org/content/universal-animation-library, uploaded by the author's own account `quaternius` on 16 April 2025, licence CC0, linking back to the pack page. The pack page's download goes through itch.io, which this environment cannot reach. |
| File | `universal_animation_librarystandard.zip`, 14,541,205 bytes, SHA-256 `18ff1a7215f4852b320203e8aaf02a1578b5c8eef9027fbaedfcedc7b85a3ac2`, fetched 17 December 2026 |
| Bundled licence | `License.txt`: “CC0 1.0 Universal (CC0 1.0) Public Domain Dedication”, “Models by @Quaternius” |
| Used | `Godot/AnimationLibrary_Godot_Standard.glb` (SHA-256 `1b7bf678…eee5c`): Walk_Loop, Sword_Attack, Fixing_Kneeling |

**One caution.** quaternius.com also has a site-wide licence page, the *Quaternius Asset License v1.0* (“last updated 8/28/2026”). It is not CC0: it allows use in games but forbids redistributing the assets “as assets”, even modified. Its §7 says changes do not apply to assets already obtained under an earlier version. The pack page, the author's upload and the bundled file all say CC0, so this copy is CC0. If the project adopts clips, keep this record and the bundled `License.txt` text with them. Re-check the terms before fetching a newer version.

The pack is not in the repository and nothing derived from it is either. No retargeted GLB is committed: the videos and sheets below are renders. `tools/animation_trial.sh` rebuilds everything from the zip.

## Method

1. **Retarget in Blender** (bpy 5.3.1, [animation_trial.py](../tools/animation_trial.py)). The game rigs are read from the committed `human.glb` and `halfling_m.glb`, which are only read, never changed. The library rig is Rigify-style, rests in a T-pose and faces −Y. The game rig has 16 bones, rests with arms down and faces +Y. For each of the 16 bones the script copies the library bone's rotation away from its own rest, in world space. Beforehand, one fixed rotation per bone lines up the two rest poses along each limb segment. The game has no clavicles, neck, toes or fingers, so those fold into the bone above. Its Cape bone has no counterpart, so it follows the chest. The hips follow the library's hips, scaled by leg length (1.035 for the human, 0.523 for the halfling man).
2. **Automatic clean-up**, the same for every clip:
   * re-solve each leg so the ankle lands where the scaled library ankle is;
   * lift the ankle until no point of the rigid boot is underground. The scripted clips do the same with their toe lift;
   * when kneeling, lift the body until the knee rests on the ground instead of in it.
3. **Per-clip choices**, made by hand:
   * Walk: phase 0 at the left heel strike and one cycle squeezed into the game's 1 s clip. Both are found automatically. The stride the game must use is measured from the clip: 1.449 m (human) and 0.728 m (halfling), against 1.38 and 0.90. The cape sway is borrowed from the scripted walk.
   * Swing: the sword point's right and left extremes are found automatically and pinned to 0.09 s and 0.245 s, so the sweep falls inside the arc the game draws from 0.08 to 0.25 s. The wind-up runs 4.5× faster, the sweep 1.3× and the recovery 4.9×. A second variant keeps both boots on the stance instead of stepping.
   * Kneel: kept at its own 5.2 s.
4. **Measure** the dressed meshes in Blender (ground, cloth inside the body, blade through the body). Then measure in the game's own driver, using a scratch copy of `game/` with one line added to `traveler.gd` so a clip can carry its own stride ([probe](../tools/animation_trial_probe.gd)). Foot checks repeat `tests/traveler.gd`.
5. **Render** in Godot 4.7.2 (Compatibility, llvmpipe under Xvfb) with the game's sun and the game's swing streak, on a 0.5 m grid so a sliding boot shows ([render](../tools/animation_trial_render.gd), [assembly](../tools/animation_trial_assemble.py)).

## Side by side

Each video has the plain flax shirt on the left and the Ember mantle with the hood on the right. The three-quarter view is on top. Below is the play camera at zoom 18 (34°, 25° lens), at 720p pixels shown 2× (upper figure scripted, lower library). In the sheets the left figure of each cell is scripted and the right is the library.

| Motion | Video | Sheet |
| --- | --- | --- |
| Walk 1.4 m/s, human | [walk.mp4](art/animation-trial/walk.mp4) | [walk-sheet.jpg](art/animation-trial/walk-sheet.jpg) |
| Swing, two in real time then one at a quarter speed | [swing.mp4](art/animation-trial/swing.mp4) | [swing-sheet.jpg](art/animation-trial/swing-sheet.jpg) |
| Kneel to tend (scripted Idle beside it) | [kneel.mp4](art/animation-trial/kneel.mp4) | [kneel-sheet.jpg](art/animation-trial/kneel-sheet.jpg) |
| Walk 1.2 m/s, halfling man | [halfling-walk.mp4](art/animation-trial/halfling-walk.mp4) | [halfling-walk-sheet.jpg](art/animation-trial/halfling-walk-sheet.jpg) |
| All four at play zoom | | [play-zoom.jpg](art/animation-trial/play-zoom.jpg) |

What the renders show:

* **Walk.** Close in, both read as a walk. The library's has a livelier knee lift and a bigger heel roll. Its forearm comes up on each swing, so the rigidly held sword rises to near vertical in front of the chest; this still shows at play zoom. The mantle and hood behave about as well as on the scripted walk.
* **Swing.** The library attack crouches into a lunge and slashes down to the ground on the left. The game's streak appears overhead in one frame and at the ground in the next, instead of around the body. The 0.05 s blend from idle into the attack's ready stance shows as a jolt. With the mantle, the cape follows the bent-over chest and stands out behind as a stiff sheet. It is the most visible thing in the play-zoom frames.
* **Kneel.** On the plain shirt this is a convincing kneel. The figure reaches to the ground with the free hand and shifts weight onto one knee. The sword lies along the ground through the hand. With the mantle, the cape becomes a rigid tent over the back.
* **Halfling.** The same walk on the short body is a high-stepping march, with the sword waving even higher relative to the body. Compare it with the scripted halfling's short quick steps.

## Measurements

**Feet in the game's driver** (Ember mantle; the planted boot is the sole under the ankle within 1 cm of the ground):

| Walk | Speed | Planted boot vs travel | Slip median / worst tenth | Flat-boot samples (suite wants >140) | Stance-width wander |
| --- | --- | --- | --- | --- | --- |
| Human scripted | 1.4 m/s | +0.4% | 0.007 / 0.048 m/s | 350 | 4 mm |
| Human library, cleaned up, own stride | 1.4 m/s | +0.7% | 0.012 / 0.41 m/s | 125 | 16 mm |
| Human library, no clean-up | 1.4 m/s | +3.9% | 0.14 / 0.42 m/s | 129 | 16 mm |
| Human library at the scripted stride | 1.4 m/s | +5.7% | 0.080 / 0.51 m/s | 128 | 16 mm |
| Halfling scripted | 1.2 m/s | +0.3% | 0.005 / 0.017 m/s | 340 | 4 mm |
| Halfling library, cleaned up, own stride | 1.2 m/s | +2.8% | 0.034 / 0.55 m/s | 126 | 6 mm |
| Halfling library at the scripted stride | 1.2 m/s | −17.5% | 0.22 / 0.23 m/s | 117 | 6 mm |

The library walk does not slide when the game's stride constant is set from the clip. Dropped in at the tuned stride, it slides 6% on the human and 17% on the halfling. The "worst tenth" figure comes from the heel and toe rolling while the ankle is low. The scripted clip keeps the boot flat, and the game's boot has no toe joint to roll on. On the current suite the library walk passes the slip, plant, lift and stance checks. It fails the flat-boot count. At 2.8 m/s, where the game blends walk into run, the library walk against the scripted run slips 0.18 m/s median, against 0.064 for the scripted pair. A run would have to come from the same library for the blend to match.

**Swing timing** (sword point in the game's own `arc_anchor`, human):

| | Point at 0.10 s (wind-up check > 0.7 m) | At 0.24 s (cross check < −0.7 m) | Point height while the arc shows | Boot wander |
| --- | --- | --- | --- | --- |
| Scripted | 1.17 m | −1.00 m | 0.97 to 1.36 m | 45 mm |
| Library | 0.86 m | −1.27 m | −0.07 to 1.92 m | 311 mm (a step) |
| Library, boots pinned | 0.86 m | −1.27 m | −0.07 to 1.92 m | 0 |

Yes: the contact can be aligned to the game's hit timing, and both checks pass. But only by compressing the wind-up and recovery 4.5–4.9×, and the blade's path still doesn't match the arc. The halfling shows the same pattern (0.54 m, −0.89 m, −0.12 to 1.21 m).

**Meshes** (Blender, every frame at 30 Hz; "inside" counts vertices more than 1 cm inside the body, arms or hands beyond those already inside in the approved Idle pose):

| Human | Boot below ground | Lowest hand | Mantle vertices inside (worst frame / mean) | Mantle hem lowest | Blade through body |
| --- | --- | --- | --- | --- | --- |
| Walk scripted | 2.7 mm | 0.67 m | 1 / 0.35 | 0.46 m | 0 |
| Walk library, cleaned up | 0 | 0.65 m | 1 / 0.13 | 0.59 m | 0 |
| Walk library, no clean-up | 26.9 mm | 0.65 m | 1 / 0.13 | 0.59 m | 0 |
| Swing scripted | 0.9 mm | 0.67 m | 14 / 2.1 | 0.48 m | 0 |
| Swing library | 0 | 0.33 m | 9 / 2.9 | 0.25 m | 0 |
| Kneel library | 0 (knee 3.6 mm above) | **−50 mm** | 31 / 5.8 | 0.06 m | 0 |

The halfling walk is similar: the library is cleaned up to 0 mm below ground, with 3 mantle vertices inside in the worst frame. This count misses the visible mantle fault in the attack and the kneel: the cape is not *inside* anything there, it is rigidly *wrong*. The renders are the evidence for that. Incidentally, the scripted halfling walk dips its boot toes 36 mm into the ground, and its sword point touches the ground at the back of the stride. This is in the existing clip, not the trial; it is not visible at play zoom.

**Clip lengths and size.** The library clips are baked at 30 Hz like the scripted ones, so per second they are the same size. In GLB keyframe bytes: Walk 8,992 (scripted 8,944), Swing 4,272 (3,768), Kneel 40,856 for 5.2 s. That is about 9 KB per looping cycle and 8 KB per second of one-off motion, per skeleton. The library walk is in place (0 m root travel). Sword_Attack also comes as a root-motion variant, but even the in-place one steps and returns. The library's own lengths are Walk 1.33 s, Sword_Attack 1.53 s and Fixing_Kneeling 5.2 s, against the game's 1.0 s walk and 0.43 s swing. The pack itself (6.7 MB GLB, 14.5 MB zip) never enters the game.

## Cost

Wall time in this session, for an agent working with no human in the loop:

| Step | Time |
| --- | --- |
| Licence check and download | about 5 minutes |
| Writing the retarget, clean-up and measurements (three passes until the numbers were trustworthy) | about 25 minutes |
| Running it: both bodies, all clips, every mesh check | 17 s (the retarget itself is under 0.1 s a clip) |
| Godot probe and render scripts | about 20 minutes |
| Rendering 16 shots / assembling | 8 minutes / 75 s |

**Reusable automation** (done once): the bone map and rest alignment for this rig family, leg re-solve, boot and knee ground clamps, loop phase alignment, stride measurement, size accounting, and the probe and review renders. **A second body cost nothing extra**: the halfling used the same code, with leg scale and stride measured automatically.

**Still per clip, and not solved here:**

* the sword's angle in the hand. A per-clip wrist correction, or hide the sword;
* the mantle. One Cape bone that follows the chest cannot hang from a bent-over body. Each such clip needs its own cape rule; a gravity-aware Cape is the general fix;
* time warps and a decision on stepping for actions;
* a stride constant in `character.gd` and a check of the walk/run blend for locomotion;
* hands reaching into the ground, where the library's proportions differ from ours.

My estimate, not measured: once the sword and cape rules exist, an extra looping clip is under an hour of review per body. A one-off action is a few hours each, mostly spent on the cape and the sword. Without those rules, any clip that bends the torso is not shippable with a long mantle.

**Each additional body** on the 16-bone rig adds no code. It does need a review of every adopted clip, because proportions change the read (the halfling march), and its own stride constant.

## Trade-offs in plain language

* **Feel of the tuned stride.** The scripted walk is built around the game's rule that distance drives the feet. It plants flat and long, and it already matches each body's stride. The library walk can be made not to slide, but it rolls heel to toe on a boot that can't bend. It is livelier but less grounded. Swapping it in gains nothing the player asked for.
* **Feel of the timed attack.** The game's swing is a short, flat cut timed to the 0.85 s rhythm and the arc. The library attack is a cinematic 1.5 s lunge. Squeezed to fit, it turns into a jolt and a jump-cut. A library would only help if it had a short horizontal cut.
* **Style.** Quaternius motion is clean, broad and game-like: a high knee lift and a big lunge. The painterly-realism direction and the grounded bodies suit restraint better. That gap is wider on the halfling.
* **Short bodies.** Uniform scaling makes a march, not a halfling. The tuned per-body clips stay better.
* **Cloth.** The library assumes no long cloth. Any library clip that bends the torso will need cape work. That cost is the same whichever source the motion comes from, so solving it once (a hanging Cape) would help both scripted and library clips.
* **Maintenance.** A library clip is a baked asset; its look can't be retuned by changing a number in `characters.py`. But it can be re-baked from the pack with one script, and it adds no runtime cost.

## What needs the Mac and the creator's eyes

* Whether the library walk's livelier gait reads as better or worse at play zoom, in motion at 60 fps, beside the scripted run.
* Whether the raised sword in the library walk bothers you in play, or only up close.
* Whether a kneel like this is the motion you want for tending someone. Fixing_Kneeling works on the ground; it does not touch a person.
* How the attack's jolt feels when you are the one swinging, if you want to see it at all.
* None of the renders measure frame time. Clips add no draw calls, but the Mac is untested.

## Smallest next step, if you want to go further

Take **one** new motion through to play. I'd use Sitting_Idle_Loop for the inn stool, or Fixing_Kneeling for care, on the human only, in the plain shirt, with the sword hidden. That is a single new clip in `human.glb` and a key to trigger it in solo play, about an hour. In parallel, try a Cape that hangs with gravity instead of following the chest, on the existing scripted clips. That one change decides whether any bending motion, scripted or library, can be worn with a long mantle.

## Rebuild

```sh
python3 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy==5.3.1 numpy
# Download universal_animation_librarystandard.zip from the author's OpenGameArt page above.
GODOT=/path/to/Godot_v4.7.2 sh tools/animation_trial.sh /path/to/universal_animation_librarystandard.zip /tmp/animation-trial docs/art/animation-trial
```

The script checks the zip's SHA-256 and copies `game/` into the work folder before touching anything. It writes measure.json and probe.json in `<work>/trial`, frames in `<work>/frames`, and the sheets and videos in the last argument. `game/` and the seven gameplay suites are untouched by this trial, so the suites were not rerun.
