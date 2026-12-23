# Characters · humans, elves, dwarves and halflings

Use the [14 front and rear character sheets](art/concepts/README.md#character-sheets) for silhouette, tailoring and motion reviews across all seven peoples. The build notes below cover the bodies currently implemented.

## Character studio

Open [character_studio.tscn](../game/character_studio.tscn) in Godot 4.7.2 and press **F6** (Fn+F6 on a Mac with media keys). From a checkout with Godot on PATH, run `sh tools/character-studio.sh`. Use **F5** for the normal game. It is a separate scene with its own traveller and no world, account or inventory writes.

- Choose one of the updated studies or seven original body options. Previous and Next keep compatible gear, the viewing angle and a paused pose. Full shows the bodies at a common scale. Game 18 and Game 11 use the coast camera's 34° pitch, 25° field of view and zoom distances.
- Toggle **Town** beside Turntable to preview on the path southwest of Pebblewick’s Font under the game’s daylight and shadows. The same pose, gear and camera carry over. Only the arrival tile loads, without residents or gameplay. Toggle it off to restore studio lighting.
- Drag to orbit, right-drag or Shift-drag to pan, scroll or pinch to zoom. Face, Shoulders and each hand follow the selected joint. Double-click or press Home to reset. Turntable rotates the camera independently of playback.
- Try each satchel garment and dye, including Healer linen. Concept and Alternate are preview cloaks. Lower the hood to see a circlet. Base layer uses the model's own clothing. The original Elf M has fixed clothing. His held items can still be toggled.
- Pick Idle, Walk, Run, Swing, Hit or Fall. Space toggles playback. Scrub the timeline or press the arrow keys to step at 60 samples per second. Stride, Strike and Fallen pause on example frames. Speed ranges from quarter to double.
- **Copy notes** copies the model, clothes, view and frame. **Save PNG** saves the entire window under the Godot user data directory and copies the file path to the clipboard. Paste the notes first if you want to keep both.

For a regression check run `godot --headless --path game -s tests/character_studio.gd` from the repository root.

## Painted travellers · solo preview

[Fourteen characters](art/painted-cast.jpg), a man and a woman of each of the seven peoples, built directly from the [character sheets](art/concepts/README.md#character-sheets). The Fen appear in the game for the first time. The first pass was accepted on 22 December 2026. They sit alongside the wardrobe models and change nothing about the existing bodies, saves, accounts, protocol or shared play.

- In solo play press **J** for the next painted traveller and **Shift+J** for the previous one. (It was N until the map took that key.) After the female Fen comes the standard human. **G** hides or draws the sword. **H** raises or lowers the hood on the Humans, Elves, Dwarves and Halflings. **I** shows the same figure in the satchel mirror. The moonstone appears once your traveller owns one.
- **Shift+G** changes between the outfit they were painted in and [your equipped gear](art/painted-gear.jpg). Putting something on or taking it off in the satchel also shows the gear. **[** steps through skin, scale or fur shades and **]** through hair or crest shades. **`\`** steps through [face shapes](art/painted-faces.jpg). All three work on either look.
- In [Character studio](#character-studio) they are listed first under each people, marked **Painted**. Every slot starts at **As painted**. Choose anything else in one slot and the figure changes into gear. **Looks** sets skin, hair and face. Sword, moonstone and hood switches work there too.

| | |
| --- | --- |
| Catalogue | [painted.gd](../game/painted.gd): title, height, stride and hand size. Files load only when a figure is first shown |
| Model | About 22,500 triangles with both props (male Fen 11,800), one skin, 50 to 63 bones with three joints per finger |
| Textures | One 2048 px colour and one relief map each, compressed on the graphics card. About 8 MB in memory per character |
| Gear | A second body in shirt, trousers and boots, a mask of which cloth is which, four cloaks cut for that figure, and a circlet. Loaded only when gear is shown |
| Clips | Idle, Walk, Run, Swing, Hit and Fall, plus `_Sword` and `_Stone` versions that only drive the right or left arm |
| Arms | The forearm takes up part of the wrist's turn, so the wrist does not pinch |
| Cloth | [drape_cloth.gd](../game/drape_cloth.gd) drives the capes of nine figures and the eight [raised hoods](art/painted-hoods.jpg). It adds 44 to 98 bones to those figures and costs at most 0.25 ms per frame on the Linux PC. Only the player's own previews use it |

**Weight in the cloth.** The long capes (both Elves, female Dwarf) hang as a loose net held at the collar. They fall under gravity, trail in a run, swing wide in a turn, rest against arms and legs, and settle at a stop. The shorter capes (Humans, male Dwarf, Halflings, female Thoom) keep their painted cut and add the same trailing and settling on top, because a fully loose net tore them apart in a sword swing. A raised hood is a separate piece. The brim is held at the brow and the slack grows toward the collar, so it does not flap or slip back. Hair and ears draw in underneath. The female Thoom has no hood because of her crest and eyes. The Zo, male Thoom and Fen wear cloth fixed to the body and have no live cape or hood.

**Torch.** All fourteen hold the [torch](art/painted-torches.jpg) in either hand. In the right it takes the sword's place in the same closed fist. The clips have no left fist, so [painted.gd](../game/painted.gd) mirrors the right one. The arm is raised by the same code as the standard bodies, and the forearm turns with the wrist.

**Two looks.** The approved painting stays one piece and is never cut up. The gear look is a second model of the same person without the painted cape, so shirts, trousers, boots, cloaks and the circlet can change. An empty slot keeps the painted cloth. Cutting the painted figures into pieces was tried first and dropped, because the paintings never show what is under a cape.

**Dyes.** [painted_dye.gdshader](../game/painted_dye.gdshader) recolours only the masked cloth and keeps the painted folds, wear and stitching. Belts, pouches, sashes and trim keep their own colour. Halflings and Thoom go barefoot, so boots do not show on them. A dye an alchemist makes only needs a colour.

**Skin and hair.** The same shader shifts [skin and hair](art/painted-shades.jpg) from the colour they were painted in to the chosen one, so blushes, freckles, stripes and strands stay. People have seven skin and eight hair shades, Thoom six scale and five crest shades, Fen six furs. Fen and the male Thoom have no hair to change. The shades are named in [painted.gd](../game/painted.gd). A baked texture for every colour was rejected: it would multiply the art and could not take a new dye.

**Face shapes.** People can be Slim, Broad, Round, Sharp or Strong. Thoom and Fen can be Slim, Broad, Long, Short or Strong. [face_shapes.gd](../game/face_shapes.gd) moves the points of the lower face once, when a shape is chosen (15 to 50 ms on the Linux PC), and the figure then draws like any other. The change fades out above the eyes, so hoods, hair and the circlet still fit. Blend shapes were rejected because they enlarge every file and cost time on each frame, and extra face bones because every body would need new weights and clips. A new shape is one line of numbers.

**Head sizes.** On 23 December the creator asked for slightly larger Fen heads and slightly smaller Thoom heads. They are drawn at 118% (male Fen), 114% (female Fen), 90% (male Thoom) and 93% (female Thoom). The numbers are in [painted.gd](../game/painted.gd). The [cast picture](art/painted-cast.jpg) still shows the earlier sizes.

**Cloaks in gear.** Fern and Tidekeeper are short capes. Ember and Vesper have a cape over the shoulders and a long back that hangs free. They are kept off the sleeves and hips, and the shirt draws in slightly underneath. The hood stays folded: only the painted look has a raised one. The male Fen keeps his shawl under a cloak.

**Why a separate catalogue.** Adding them to the shared body list would touch saves, accounts and the protocol, and would load every model at start on the M1 Air. Skin, hair, face and look are therefore not saved and nobody else sees them. Keeping a choice belongs with the character record and the newcomer's walk.

**Known flaws.** Painted look, in the shape of the model: sleeve and cape cloth stretches under the arms of both Elves at the widest point of a swing, ragged cape tips on the male Elf and coat hem on the female Dwarf, slits in the female Thoom's coat, frayed curls on the Halflings, a ragged hem and a dark gap in the right sleeve of the male Fen mid-swing, a slight kink in the female Fen's tail. Gear look: an elbow can show through a cape at the end of a swing, most on the Dwarf, Halflings and male Zo, and a few edges at collars and the female Fen's skirt keep the old colour under a strongly contrasting dye. The third pass evened out stray colours in hair, smears on faces and necks, pink hands, hot glints on dark cloth and the far eye of the female Thoom.

**Source record.** Each body was generated on the creator's own PC from the project's character sheet with TRELLIS.2 (MIT licence), then rebuilt: the generated hands were replaced with the project's own hand meshes, the sheet was projected back onto the model, and rig, weights and clips were made in Blender 5.3.1. Sword and moonstone are the project's. The gear bodies come from the same sheets with the painted capes removed and the hidden shirt painted in by script. The cloaks were cut and draped in Blender for each figure and their cloth is drawn by script. The masks and circlets are made by script too. No outside pictures or models were added. The Blender files and build scripts are kept outside this repository in the creator's character work folder.

## Human character standard

The creator chose the human models as the reference for future playable character work. Fern is the first approved model, based on the [male human sheet](art/concepts/characters/human-male.png). Tide is the playable study based on the [female human sheet](art/concepts/characters/human-female.png). Both are solo previews. The original human remains the default.

### Character review status

**Zo M / Flint and Zo F / Cairn — art pass complete.** Preserve their approved silhouettes, separate cuffs, arm motion and fitted gear as regression references. Cairn’s braid response is the reference for long hair. Mac frame pacing still needs a device check.

**Human M / Fern — second pass approved.** Compare the short, flared mantle, gold shoulder pin and embroidered back in Town at Game 18 and 11. The shoulder panels share edge positions and weights with the back. A second skin projection blends the portrait into the neck on both sides. The cuffs follow the forearms and the chest lacing crosses the old texture seams. Both humans and both Zo use the fitted two-arm roll, relaxed fingers and swing correction. The first 28 sword samples now peak at 22.6° on Fern, down from 63.1°. Individual finger stops and the two prop profiles are unchanged. A single damped spring follows the crown for the loose hair tips. The hood hides them and clears their motion. The concept outfit and sword now use 20,770 triangles on one surface before the moonstone. Check the added geometry on the M1 Air.

**Human F / Tide — second pass approved.** Check the tied curls and sea-green ribbon from behind, the loose temple curls in profile and the wave embroidery in Town at Game 11 and 18. The shoulder panels use a common wool sample across the side seams. The round pin sits on the front panel. The sleeves follow the forearms and end in separate patterned cuffs. Tide now shares Fern’s arm roll and peaks at 22.6° across the first 28 Swing frames. Blender checked 89 poses against the sword and moonstone.

**Thoom M / Reed and Thoom F / Ripple — second pass approved.** Both keep 80% human stature. Compare Reed’s lifted snout and broad feet with Ripple’s narrow neck, coral crest and star chart. The continuous eyelid folds blend into the cheeks. Inspect both profiles in motion. Both throats belong to the Face mesh. Reed’s throat blends from Chest to Head, and Ripple’s flares into the collar. The tunics and Ripple’s capelet and Yoke have cut openings. When fitting gear, inspect the collar by itself for any skin painted into the cloth and check the exposed throat during head turns. Check the lateral pupils under the hood and the ankle wraps at full stride. Ripple’s crest uses the human hair spring at its tips and tucks away under the hood. The skin markings follow the rest mesh. All three webs fan out with the resting fingers, then converge on the sampled grip by 12% curl. The thumb stays free. Both use the human and Zo forearm roll and strike correction.

**Human review checklist**

1. **Arms and hands first.** With the concept outfit and sword, sample Swing frames 0–27 at 60 Hz. The baseline peak between elbow–wrist and wrist–middle knuckle was 63.1° on both humans and 24.1° on both Zo. Verify upper arm, elbow and wrist rest offsets against the sleeve openings. Prototype the Zo arm roll and strike alignment on human bone axes, then fit Tide independently. Check the shared Fern hand binds before splitting them. Aim for the existing under-30° Zo check while preserving blade reach and the strike arc. Test empty hands, sword, moonstone and both together through draw and release. Keep the opposing thumb, separate finger stops and orb band clearance. Rerun the 89-pose contact checks.
2. **Skin and tailoring.** Match face, ears, neck, exposed forearm and knuckles under both lights. Keep wrist anatomy continuous under separate sleeve edges. Check cuffs, lacing, split hems, belt pouch and boot tops for stretched textures and flicker across consecutive frames.
3. **Mantles and hoods.** Keep the shared shoulder springs and pinned hood crown. Fit short green fern and blue wave hems to the sheets. Compare the Elf and Dwarf shoulder weights on longer cuts, fixing any floating clasp, rigid shoulder or trailing trim with weights first. Inspect both elbows through stride and strike, then test turns, stops and falls. Check hood folds at the neck, circlet clearance, dyes and removal on every cut.
4. **Hair.** Preserve Fern’s short tousled outline. Only test a slight response at loose tips if visible in play. Recover Tide’s face-framing curls, tied cluster and ribbon from the earlier detailed study. Pin the roots and test a small damped chain from the tie to the ends against the moving collar. Tuck and reset under the hood. Avoid simulating each curl.
5. **Review before integration.** Show front, side and back close-ups next to the sheets, matched Town captures at Game 18 and 11, and motion with both hands occupied. Compare all six clips and the satchel mirror. Check equipped triangle and surface counts against the field builds below, retest both Zo, and measure M1 Air frame pacing before expanding the motion system.

### How to review a new model

1. **Start with the character sheet.** Match the front and back silhouette, stance, complexion, hair and clothing layers. Show a close-up and a capture from The Clearing’s camera before changing an established design. Get the creator’s visual approval before integrating a new human.
2. **Check the play view first.** Capture the same location and viewport at the default zoom of 18 and closest zoom of 11. Turn the character around. The player should be able to pick out the head, mantle, hands and direction of travel against the path and nearby residents. Use the satchel mirror to check likeness, cloth seams, hair, fastenings and hand contact.
3. **Keep equipment interchangeable.** A character keeps their identity across clothing changes. Test the basic layers, dyes, a different mantle, hood up and down, and gear removal. Ensure the mirror matches the player. Fit the hood around the brow, hair and mantle collar. Preserve empty slots and saved choices when previewing gear.
4. **Fit the hands to the items.** Use independently weighted digits and a relaxed empty hand. Give each held item a wrist-relative grip and a contact shape. Follow [Fitting held items](#fitting-held-items) to check the thumb, fingers and palm through the transition. Inspect the other side of the hand during a swing.
5. **Preserve movement and scale.** Check idle, walk, run, hit, swing and fall. Look for foot sliding, cloth intersections, drifting attachments and changes to weapon reach. Record the equipped triangle count and draw surfaces with the outfit named. Use Fern’s [measurements](#asset-notes) for comparison and check frame pacing on the M1 Air.

### Mantle movement

Keep the shoulder folds, clasp and hood seated on the chest and arms. Weight the loose rear panel and its edging together to the existing **Cape** bone. The walk, run and attack clips supply the main lift. [Mantle motion](../game/mantle_motion.gd) adds a damped response to movement and turns after the clip is sampled. Ember and Dusk use full motion. The shorter cuts use 38% as a starting point. The standard cuts gain their extra folds when the outfit is assembled, with no extra draw surface.

The outer shoulders have independent damped springs driven by arm swing and turns. A slower spring follows the back of the cape. Both garment shaders use [the same offsets](../game/art/mantle_motion.gdshaderinc). Vertex alpha stores the region and strength on mantle pieces. Keep it at 1 on rigid parts and the hood. The attachment at the neck and the gameplay bones stay on the original animation.

This is a local visual effect. It has no collision solver. Check the nape, elbows and heels in a tight turn and a sudden stop. Repeat with the hood raised, then switch to the other length and remove it. Test frame pacing on the M1 Air at zoom 11 and 18.

### Raised hoods

[Hood motion](../game/hood_motion.gd) fits each raised hood once in bind space. For a new playable body provide a separate Hood mesh with four weights per vertex, named Head and Chest binds, and a Face (original bodies use Skin) whose highest point is the bare scalp. Keep hair and accessories separate. The original hoods have a raised seam, so their outer peak gets 15 mm of extra clearance. Bracken and Aster share a narrower opening and a lower shoulder roll for their oversized donor hood.

The crown follows Head directly. Two damped springs drive four child joints in the loose side folds, with gravity, acceleration, drag and turn response. Only a raised hood runs the solver. Lowering it or scrubbing resets the motion. No physics state is saved or sent over the network. The bind fit assumes a human-like head and an authored collar. Check unusual eyes, ears and crests separately in Studio. Thoom’s side openings turn back behind his eyes. With a hood up, fold the Elf ears back under a rounded patch bound to Head. Lowering the hood restores their full span. Review the brow in profile and the collar from behind through a full turn, stop and attack. The solver limits travel without simulating cloth collision.

## Fern Traveller · solo human playtest

Launch solo in Godot 4.7.2. Press **Shift+F7** (add **Fn** on a Mac using media keys). Open **I** for the satchel mirror. Repeat Shift+F7 to compare twenty-one views.

1. **Fern concept mantle** shows the male human sheet's short green mantle even with an empty mantle slot. The basic outfit keeps its natural colours. No item is granted.
2. **Fern equipped gear** shows the real mantle slot and clothing dyes. Try taking off the mantle, swapping shirts and raising a hood. Shirts, pants and boots use colour variants on the same geometry. Removing them returns to base layers.
3. **Tide concept mantle** shows the female human with her embroidered mantle, tied curls and natural linen.
4. **Tide equipped gear** uses the same inventory as Fern. Try removing the mantle, then fitting a circlet and switching between Tide and another mantle.
5. **Zo concept** wears the plaid and brooch at 120% of human height. In Character Studio select **Zo M / Flint** and toggle **Cuffs** to inspect the bare wrists. Reset outfit restores the bands. During playback, toggle Sword and Moonstone separately to check the shoulder and forearm turn on both sides. Pause to see the settled grip. Inspect the crown from above and watch the tunic below the belt at Game 11 and Game 18 for flicker.
6. **Zo equipped gear** uses the real mantle, hood, circlet and dyed clothing slots.
7. **Thoom concept** (Thoom M / Reed) wears the sailor collar at 80% of human height. Check both side-facing eyes with the hood raised.
8. **Thoom equipped gear** keeps the webbed toes visible. The boot dye changes his ankle wraps. Try swapping all four mantles and opening both hands.
9. **Male Elf concept** wears Stars, the split cloak.
10. **Male Elf equipped gear** uses the satchel slots and dyes.
11. **Female Elf concept** wears Rust, the orange cloak.
12. **Female Elf equipped gear** uses the same inventory.
13. **Male Dwarf concept** wears Bracken, the short fern-embroidered mantle.
14. **Male Dwarf equipped gear** uses the actual mantle slot and clothing dyes.
15. **Female Dwarf concept** wears Aster, the long split cloak with embroidered stars.
16. **Female Dwarf equipped gear** uses the same satchel.
17. **Female Zo concept** shows Cairn’s checked shoulder wrap, braids and pleated kilt at 120% scale. In Character Studio select **Zo F / Cairn** in the Zo group. Inspect the brooch in profile during Run and check both braid tips when stopping. Toggle **Cuffs** for the bare wrists, then **Sword** and **Moonstone** while playing.
18. **Female Zo equipped gear** keeps her wrist guards and uses the satchel mantle.
19. **Female Thoom concept** shows Ripple’s coral crest and star chart at 80% scale. Raising the hood tucks the crest away.
20. **Female Thoom equipped gear** dyes her ankle wraps and keeps her webbed feet visible.
21. **Standard human** restores the normal model. Plain F7 still steps through the existing bodies. The preview stays out of saves and shared play.

In any of the twenty preview views, press **G** to hide or draw the sword. This is a visual test only and leaves combat unchanged. Healers can use **Stow stone** and **Equip moonstone** with the satchel closed. Test each hand independently. In any concept view with an empty mantle slot, press **H** to raise or lower the concept hood. With a mantle equipped, use the satchel hood button.

Please check the sword grip in a swing, the hem and purse when running, and hood clearance in the mirror. The fitted grips, painted shadows and weighted cloth are approximations. Watch for intersections, especially in falls. Check frame pacing on the M1 Air.

### Elf cloaks

Press **Shift+C** in either Elf concept view to try the other cloak, remove it, then restore the original. In equipped view the cycle goes from the inventory slot to Stars, Rust, no cloak and back to the inventory slot. Switch views to clear the override. These previews grant no items. The satchel mirror follows the same controls.

The [male](art/concepts/characters/elf-male.png) and [female](art/concepts/characters/elf-female.png) project sheets provide the painted maps for the original Blender meshes. The hands, sword, fitted hood and circlet reuse project geometry. The assets remain under the project's existing terms. No external asset pack was used.

Both Elves use Fern’s 46 joints plus two lower cloak joints parented to Cape. Keep the same bind order on both exports so either cloak can use the other skeleton. The shoulders follow the torso while a damped spring bends the hem through strides and turns. This is an approximation without cloth collision. Check the backs of the boots at full stride, turns and falls. Each native concept outfit uses one merged surface before the moonstone. Borrowing the other cloak adds a second surface for its painted map.

### Dwarf cloaks

In either concept view, **Shift+C** tries the other Dwarf cloak, removes it and restores the original. In equipped view it cycles from your inventory mantle through Bracken, Aster, no cloak and back. This visual override resets on switching views. Use **I** to inspect the mirror. Compare a high step and a tight turn with both cloaks, then try the hood and circlet separately. The beard stays visible under the hood.

On the male Dwarf, Ember uses Bracken’s fitted shoulder folds and a longer back panel. On the female Dwarf, Ember follows Aster’s crossed shawl, gold piping and split train. Fern reaches the elbows with saffron edging. Tidekeeper’s cape is shorter and squarer. Vesper tails have a split indigo train and pale stars. All four inventory mantles use the fitted shoulders and existing cloak joints on both Dwarves. Shader dye IDs 8–11 tint Aster’s painted folds and 12 adds the stars on Bracken’s Vesper hem. Check that the male Dwarf’s braids sit outside the collar with the hood up and down.

The original Blender studies and the project’s [male](art/concepts/characters/dwarf-male.png) and [female](art/concepts/characters/dwarf-female.png) Dwarf sheets supply the geometry and painted maps. The generated hair, wool and leather colours are baked into the meshes. The articulated hands, grips, sword, fitted hood and circlet derive from existing project assets under the same terms. No outside assets were added.

These solo studies use the 48-joint preview rig at 0.8 scale with wider arm offsets and matching inverse binds. The shoulders follow the arms while the long cloak blends thigh and cape motion along its side folds. The two cloak panels share the existing damped motion. There is no cloth collision simulation. Test the purse, beard and hem during fast turns and falls. The original F7 bodies still use their own animation rig.

### Fitting held items

Each held item needs a grip location relative to the wrist and a shape that describes the part touching the hand. The [grip profiles](../game/art/character/fern_grips.json) use millimetres. The sword profile describes its handle along local Z, between the guard and pommel. The moonstone profile describes both the sphere and its tilted band. The two hands have separate starting rotations. The current grips cover these two items only.

When changing a prop, update the mesh and matching dimensions. After changing the hand, rotations or profile, run this from the repository root with Blender 5.3.1.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py
```

Commit the resulting `fern_contacts.json` with the updated inputs. Blender measures the skinned surfaces at 89 steps and checks the combined pose for hand intersections, sword overlap and moonstone clearance. Godot uses the measurements to stop each digit separately and show the prop once the hand clears it. A different grip axis or an irregular object needs its own measurements and validation. Always inspect the transition from the game camera and in the satchel. Sampling cannot rule out contact between steps.

### Arm review for each race

Use both Zo rigs as references for motion. Fit each body to its own limb lengths and grip axes. The angles and timing below are Zo tuning.

1. In Character Studio, play Idle and toggle each hand separately. Watch the shoulder, inside elbow and cuff from the front and side. Spread the turn along the upper arm and forearm using the fitted bone positions. Let the wrist finish the motion. Check that the opposite grip stays put, including when reversing the toggle.
2. Pause to settle the hands. The moonstone follows the palm as soon as its clearance check passes. The sword appears later. Keep those contact thresholds independent of the arm animation.
3. Step through Swing at 60 Hz, especially the wind-up, crossing and follow-through at 0.10, 0.20 and 0.27 seconds. Measure the angle from elbow to wrist to the base of the middle finger, with zero meaning straight. Both Zo rigs stay below 30° in the standing swing. Check for a soft elbow and a continuous blade path from both sides. Check again with cuffs hidden and with the inventory mantle.
4. Inspect the swing at Game 11 and Game 18. Keep adjustments on the visual rig. Combat timing and hit tests remain independent of the sword tip.

### Zo and Thoom

On both Zo rigs, each arm and hand is a continuous skin mesh from shoulder to fingers. Both wrist bands are in the separate Cuffs piece. Studio can hide them independently of the sword and moonstone. Solo play includes them by default. The empty hands use a relaxed wrist angle and progressively curled fingers. Each hand returns to its sampled grip as its item appears. The 2048×2048 male Zo atlas keeps the original sheet alongside separate swatches for skin, plaid, trousers and leather. Check the collar and the areas above the boots and below the tunic at full zoom for streaks.

The rigged outfits use the project’s [Zo](art/concepts/characters/ghorak-zo-male.png) and [Thoom](art/concepts/characters/thoom-male.png) sheets as cloth maps, original Blender meshes and the project's existing animation clips. The models share Fern’s finger rotations and grip profiles. Each has its own arm lengths, wrist placement, inverse binds and fitted hood. Thoom's three membranes on each hand blend between adjacent finger joints. His thumb remains free to oppose the fingers. Scale changes the visible model, held items and stride cadence. Combat, collision, save data and shared body choices stay the same.

With the concept outfit, hood down and sword drawn, Flint has 45,082 triangles with cuffs, Reed has 43,440 and Ripple has 49,752. Each draws in one merged surface before any moonstone. Inventory mantles on Flint and Reed add a second surface. Test the shoulder seams while turning, especially on the broader cuts. Check the side view of the hood and the long toes on steps.

Cairn and Ripple use the project’s [female Zo](art/concepts/characters/ghorak-zo-female.png) and [female Thoom](art/concepts/characters/thoom-female.png) artwork and the existing hand and hood assets. Cairn shares Zo’s wrist and finger bind positions, with her own arm contours. Her 2048×2048 atlas uses the project’s leatherwork and skin swatches, linen, woven checks and the brooch from her concept. The tapered three-strand braids follow the head, chest and hips. The hair shader filters strand detail at distance. Compare both Zo in Flax and Ember at Game 18 and Game 11 to check the fitted silhouette. Each front braid has four coupled springs from the ear to the loose end. Five more carry the rear braid from nape to tail. The roots stay pinned. Head and chest motion, leaning and turning drive the strands. Ember and Dusk use CapeHair so the rear braid rides the moving train. The fitted resting curve limits inward travel, so check the profile on new mantle shapes. These offsets are visual only and reset when the hood goes up. With the hood down, the front braids sit over the wrap and brooch (DrapedPlaits) or rest on the tunic (LoosePlaits) when the mantle is removed. The kilt blends across both thighs. Her concept outfit with braids, cuffs and sword uses 57,718 triangles in one surface before the moonstone. Check both braids at full stride and test frame pacing on the M1 Air. Ripple has three moving webs per hand and a free thumb. In both models, the fitted shoulder piece (Yoke) takes the wool dye. Ember and Dusk also add a pleated Train weighted to Chest and Cape. All four mantles merge into the outfit. Review in Character Studio with the Run clip paused at the highest knee lift.

Fern and Tide share a shorter forearm fit. Their wrist offsets come from Fern’s imported rest pose so the weapon and stone follow the hand through each clip. Test Tide with Fern’s sword.

Run these checks after changing a mesh or the shared grip profiles. They test the sword mesh, orb and band against the hands through 89 sampled poses using the existing stops. The wrist guards and membranes overlap the skin by design, so the non-Fern checks skip hand self-contact.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py -- zo
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py -- thoom
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py -- cairn
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py -- ripple
blender -b --factory-startup --python-exit-code 1 -P tools/fern_contacts.py -- tide
```

### Asset notes

Each human GLB contains a fitted `Hood` with gathered shoulder folds. The crown follows the head and weights blend toward the torso at the collar. On the matching concept mantle, raising the hood swaps in `RaisedMantle` so the lowered hood does not show through. With the sword drawn and hood raised, Fern has 14,522 triangles and Tide has 16,086, each on one surface. Other mantle cuts use a second surface with the neckline tucked under the hood when raised. Lowering restores the original hair and clothing. Test both directions in the mirror and check shoulder clearance while swinging.

Tide’s revised concept outfit with curls and sword uses 37,852 triangles on one surface before the moonstone, up from 19,822. Check frame time with several copies on the M1 Air. Other mantle cuts add a second surface. The fitted circlet replaces the standard circlet mesh. The roots stay pinned to the skull. The two temple clusters and the tied curls with their ribbon use the first links of Cairn’s three damped chains. Raising the hood hides the hair and resets the chains. Shoulder and back motion use the shared mantle spring. Check the hem during long strides and the collar when swapping mantles.

Tide uses the creator’s female concept sheet for the outfit and a generated portrait texture based on that sheet. Both maps are project art for this playtest. Her hands share Fern’s CC0-derived geometry, weights and contact measurements with a different skin tone. Both models use the same 46 bindings, original six clips and fitted props. Keep their hand geometry and bind order in sync when rebaking grips.

The Fern Field study was made in Blender for this project. The first field build with hair and Fern mantle had 11,909 triangles before the 712-triangle sword, or 12,621 equipped. Its eight base pieces use the existing human's 16 joint bindings and six clips plus 30 finger joints. The raised hood replaces the hair. The painted body and fitted sword draw in one surface, with a second for standard accessories. The existing human, Human New and NPC models are unchanged. The GLB contains the rig and weights. The animation player comes from the original human at runtime.

The hands and forearms come from the same CC0 MakeHuman source as the original human. In Blender 5.3.1 the hand pass used the project's human sword grip, a deeper left finger curl and extended forearms under the cuffs. Each digit has three weighted joints. The open hand is the bind pose. The local rotations in `fern_grips.json` close the fingers over 0.19 seconds, with a slight bend left in an empty hand. Changes reverse from the current curl. Fern uses a smaller luminous moonstone with a narrow band. The fitted sword has a rounded grip, swept guard and a tip aligned with the original combat arc. Items appear as the fingers close to avoid passing through the open hand. Switch previews with it equipped to check both the player and satchel mirror. Reach, swing timing and item effects stay the same.

The maps are UV crops of the [creator's male human concept](art/concepts/characters/human-male.png) and a generated portrait study based on that reference. The head uses the project's CC0 MakeHuman base described below. The project artwork is for this playtest, with no separate third-party redistribution licence asserted. No new motion library or downloaded character pack is included.

## 0.37 · Human New solo trial

Press **F7** once from the original human, or launch with `-- --human_new`. Open the satchel with **I**. The fixed outfit follows the player and mirror. Clothing choices still apply when switching back. The six human clips and movement rules are unchanged.

The creator’s son supplied the Krea and AccuRIG character in `Human-20261216T210611Z-1-001.zip`. The project owner confirmed permission to share the converted model and texture on public main for this trial. No broader reuse license is asserted. The original FBX stays outside the project.

To rebuild from the project root, run `blender -b --python-exit-code 1 -P tools/human_new.py -- "/path/to/Human Rigged.fbx"` with Blender 4.3.2 and reimport in Godot. The conversion fits the arms, folds the AccuRIG weights onto the human rig and reduces the texture to 2048 square. The open hand is an approximation.

**Measured on the trial branch.** [Human New beside the elf trial](art/characters/trial-bodies.jpg) · [heads](art/characters/trial-heads.jpg), same script and light. He is 29,674 triangles with one 2048 px colour map and no bump or roughness map. The source FBX marks every face sharp, so the first conversion split every triangle's corners: 86,788 vertices and a faceted face up close. On the branch the script drops those marks. The branch file was converted with Blender 5.3.1 as a Python module, not 4.3.2. The same mesh is then 17,065 vertices, the GLB falls from 4.9 MB to 1.1 MB and the faceting is gone. Main still has the faceted file. His light and shadow are painted into the colour map, which is much of why he reads as a painting. The cost is that the paint doesn't turn with the sun, and the mantle's colour disagrees between front and back. The material name in the FBX shows the mesh came from Tripo. No Krea, Tripo or AccuRIG terms are recorded here yet, only the owner's permission above.

## Trial · a male elf with painted maps (branch only)

![Concept sheet beside the Godot render](art/characters/fine-elf-sheet.jpg)

One character built to see how close the game as it is can come to its [concept sheet](art/concepts/characters/elf-male.png) and to [The Tidal Gate](art/concepts/scenes/tidal-gate.png). [The face against the sheet, before and after the second pass](art/characters/fine-elf-face.jpg) · [Heads: the current human against the trial](art/characters/fine-elf-heads.jpg) · [Cloth and boots](art/characters/fine-elf-cloth.jpg) · [The six clips](art/characters/fine-elf-motion.jpg) · [In the real coast at three zooms, beside the painting](art/characters/fine-elf-world.jpg). The sheet and close-ups are lit by a soft key from the front left, as the concept sheets are. The coast captures use the game's own sun and sky.

He is an eighth body, `elf_m`, reachable only in solo play with **F7** or `-- --elf_m`. He is one fixed outfit and ignores the wardrobe. Saves, the network, the six wardrobe bodies and their files are unchanged.

**Why the six look sloppy up close, and what the trial does instead.**

| | Six wardrobe bodies | Trial |
|---|---|---|
| Colour of cloth, leather, hair | one flat dye per vertex, with a tiling weave | painted in a 2048 px atlas at real size: weave, figure, trim, stitches, wear |
| Bump | one shared 256 px detail texture | a normal map from the same painting: folds, seams, nubs, braids |
| Contact shadow | a shade per vertex | ambient occlusion of the assembled figure, baked into the colour (Cycles, 96 samples) |
| Hairline | where the polygons of the hair end | painted on the scalp and feathered; the hair over it starts behind that line and its edge is cut into strands by alpha |
| Loose hair | none | alpha-cut locks by the ears and nape, a modelled plait |
| Garments | cut from MakeHuman helper meshes | even grids wrapped on the posed body, so a trim band follows a hem exactly |
| Face | about 3k triangles | about 5k, same paint method at the same 1024 px |

**Second pass, after the creator found the face "still a little off".** Skin and hair were rendering at more than twice the sheet's brightness, which washed the painted features out; both are now matched to the sheet as the cloth already was. The face is leaner, with a narrower jaw and nose, narrower eyes and a longer neck (seven more pinned targets). Its planes are painted in from the mesh's own normals, with shade in the sockets, beside the nose and under the lip. The brows are heavy, straight and low, the eyes hazel, the mouth closed and fuller. The hairline is lower by about 2 cm and there are three more loose locks a side.

**What is still short of the sheet.** The face is nearer but is still a morphed MakeHuman face, not a sculpted likeness; beside [Human New](art/characters/trial-heads.jpg) it is plainly the weaker face. The hair is a smooth shell with painted locks, so from behind at full-figure size it can read as a cap, and it has less loose volume than the painting. Folds are mostly painted, so the cowl and coat hang stiffer than the drawn wool. The hands are thinned MakeHuman hands at rest, half closed. The hem and cuffs are regular where the painting is hand-made.

**Cost.** 24,938 triangles against the 8–12k budget, in one draw. Two 2048 px maps without VRAM compression, about 45 MB of video memory with mipmaps, against about 5.6 MB for a wardrobe body's atlas. 11.9 MB in the repository against about 1.2 MB a body. About a third of the triangles are hidden under other cloth and could be removed. None of this has been run on a Mac.

**What the painting asks of the camera.** Figures in The Tidal Gate stand about a third of the screen high. In play a 1.86 m figure is a tenth of the screen at the starting zoom of 18 and a sixth at the closest zoom of 11, so most of what the trial adds cannot be seen in play today. The world capture at zoom 6 matches the painting's scale. Whether the camera should come that close is a design question, not part of this trial.

**Source and terms.** No new source. He is the same CC0 MakeHuman hm08 base at the same commit, with 19 more target files pinned in [makehuman.json](../tools/makehuman.json) (122 in all, earlier hashes unchanged). Clothing, hair, textures and code are original project work.

**Rebuild.** From the repository root, after `tools/makehuman.py`:

```sh
/tmp/bpyenv/bin/python tools/fine.py -- /tmp/makehuman            # into game/art/character/fine, about 2.5 minutes
/tmp/bpyenv/bin/python tools/fine.py -- /tmp/makehuman out --draft # no baked shadow, about 40 seconds
```

[fine.py](../tools/fine.py) assembles and exports. [finegeo.py](../tools/finegeo.py) wraps grids on the body, [finepaint.py](../tools/finepaint.py) paints the atlas and the face, [finecloth.py](../tools/finecloth.py) is the outfit and [finehair.py](../tools/finehair.py) the hair. In Godot the two PNGs import lossless with mipmaps, the second with `process/fix_alpha_border=false`; the GLB imports without generated LODs. [character_fine.gdshader](../game/art/character_fine.gdshader) draws him. Review renders: `godot --audio-driver Dummy --resolution 1122x1402 -s tests/fine.gd -- <folder> <sheet|face|close|turn|play|motion|world> [body]` from game/ on a display.

## 0.37 follow-up · Halflings, and a sharper workflow

![Human, elf, halfling man and halfling woman](art/characters/halfling-lineup.jpg)

Two new bodies, a halfling man and a halfling woman, built by the same scripts as the human and the elf. [Heads](art/characters/halfling-heads.jpg) · [Shirts, linen, Ember, Fern](art/characters/halfling-looks-a.jpg) · [Vesper tails, Tidekeeper, hood, circlet](art/characters/halfling-looks-b.jpg) · [Healer linen on all four](art/characters/halfling-healer.jpg) · [Motion: Ember](art/characters/halfling-motion-ember.jpg), [Vesper tails](art/characters/halfling-motion-dusk.jpg), [linen, hood and Fern](art/characters/halfling-motion-linen.jpg) · [Play zoom](art/characters/halfling-play.jpg) · [In Kettlewick and the satchel mirror](art/characters/halfling-game.jpg)

**Bodies.** The man stands 1.12 m and the woman 1.07 m, a little under five heads tall. They are adults, not children: the head is the human's size on a short, sturdy body, with a deep chest, a soft belly on him and full hips on her, short limbs, broad hands and feet. Both have round cheeks, a short upturned nose, a wide mouth that turns up at the corners, freckles and small leaf-pointed ears that stand out from the head. He has tight chestnut curls with sideburns; she has a copper curly bob that hangs behind the ears. A beard piece exists for him and is unused so far. These are prototype choices of mine for you to react to; height, build, faces, hair and colours are each a few numbers in the scripts.

**Their own skeleton and clips.** Halflings don't play the human's clips. Scaling a human run down to this leg gives a slow-motion giant. The same 16 bones are fitted to the halfling man, and the six clips are baked again for his leg: every distance in a clip scales with leg length, and the strides are his own (0.9 m a walk cycle, 2.5 m a run cycle, against 1.38 m and 3.15 m). The woman is fitted to his skeleton and drawn at 0.955, as the elf is fitted to the human's. The server still decides speed, and it is the same for everyone, so at 6.5 m/s a halfling takes about five steps a second where the human takes four. That reads as a sprint, not a scurry, in the frames; judge it in motion on the Mac.

**Clothing.** Every garment is cut for both bodies from the same patterns: flax and madder shirts, the Healer's linen, belt, breeches, boots, four mantles, hood, circlet and a sword scaled to the hand. Item ids, the Healer-only white, Ember ownership and the hood option are untouched.

### What changed in the workflow

Every improvement below was first switched on only for the halflings, so the approved human and elf stayed byte-identical. The creator then asked for them on the human and elf too. They now apply to the human, the elf and both halflings. The switch (`refined` in [bodies.py](../tools/bodies.py)) is on unless a body turns it off, and the dwarves, made on main at the same time, turn it off to keep the cut that was reviewed there.

**What that changed on the human and elf.** [Heads before and after](art/characters/refined-heads.jpg) · [Hooded linen in motion, before and after](art/characters/refined-motion-linen.jpg) · [Shirts, linen, Ember, Fern](art/characters/refined-looks-a.jpg) · [Vesper tails, Tidekeeper, hood, circlet](art/characters/refined-looks-b.jpg). Bodies, proportions, faces, hair, colours, skeleton and clips are the same. The neck no longer shows seam lines, and the lips are painted where the mouth is (the human's sat off-centre and the elf's read as a pink bar). Tunic and linen skirts fall straight instead of belling in under the seat, hems, cuffs and the waist are level, and the smudge across the back of the shirts is gone. Mantles stand a little fuller over the shoulders and upper back, which is the one change to the silhouette. The sleeve through the cape and the breeches through the linen in the walk and run are gone. The images in the 0.37 section below show the bodies as they were then.

* **A body is a table entry.** A recipe of MakeHuman targets, a rig entry (landmark heights, girths, limb lengths) and a motion entry make a new body. Patterns are written against landmarks (`body.z()` maps a human height to this body's) instead of fixed metres, so the same garment code cut the halflings.
* **Faces keep their triangles.** Before thinning, the mesh is magnified around the face and shrunk back afterwards, so Blender's decimation spends its budget there. The face reads cleanly at the same total (about 3,000 skin triangles).
* **One skin, no seams.** The skin is welded into one surface with UVs per corner. Vertices on atlas seams are pinned during thinning and the UVs are carried across afterwards, chart by chart. The atlas gives the face a chart up to 3.6 times larger, and unpainted texels are filled with skin tone, so mipmaps can't bleed white.
* **Paint follows the mesh.** The lip line is measured from the real mouth instead of a landmark box, so lips sit where the mouth is. Only vertices near the mouth are measured, since other skin can share that corner of MakeHuman's UV map (it does on the elf). Freckles, liner and blush are per-body numbers.
* **Curly hair.** A new generator builds sculpted curls on a geodesic sphere with a hairline curve per body, alongside the swept shells.
* **Cloth that stays outside the body.** Skirts fall straight from their fullest point. The belt is fitted to the shirt it sits on. Skirts and the breeches hidden under them share one set of weights, so a raised thigh can't come through. Mantles sit higher on the shoulders and the cloth behind each upper arm follows that arm; the hood's cape takes the same weights. This removes the two faults the 0.37 human and elf showed: a sleeve through the cape in the walk and run, and breeches through the linen in the run. A skirt's whole lower edge is brought onto the hem, which cured a ragged corner on the human's and elf's long linen where the base mesh's rows step.
* **Stride belongs to the body.** [character.gd](../game/character.gd) holds, per body, the ground covered by a walk and run cycle, the sword's point, the swing's reach and the hand's size. tests/traveler.gd now checks that a planted boot passes under each body at the speed of travel. That check found the elf's feet sliding 3.5%, because she is drawn 1.035 larger on the human's stride; her stride constant is corrected.
* **Faster iteration.** `--only=halfling_m,halfling_f` rebuilds two bodies in about 40 s (all six take about three minutes); `--quick` skips the clips. [sheet.py](../tools/sheet.py) tiles review frames into the contact sheets linked here.

### In the game

**F7** in solo play steps through human, Human New, elf, male dwarf, female dwarf, halfling man and halfling woman. Launching with `-- --elf`, `-- --dwarf_m`, `-- --halfling_f` and so on starts as that body. As before it is a development toggle: not saved, not sent, and the server never sees it. No protocol, save or account change.

[traveler.gd](../game/traveler.gd) mounts the model for the body's skeleton and swaps it when the body changes skeleton. The footing shade, the healing halo and ripple, the hand stone and the swing streak scale with the body, and the satchel mirror steps closer to a small traveller without hiding that they are small. Unchanged, and worth your judgement: movement speed, melee range and collision are the same for every body, so a halfling's sword visibly reaches about 0.9 m where the human's reaches 1.4 m, while hits land at the same range. Name tags, companions and remote players are still drawn as humans.

### Cost

| Measured on Linux, Godot 4.7.2, Compatibility, llvmpipe | Human | Elf | Halfling man | Halfling woman |
| --- | --- | --- | --- | --- |
| Flax shirt, Ember, sword (sum of pieces) | 11,105 | 12,125 | 11,775 | 11,896 |
| The same before the refinements | 10,823 | 11,839 | | |
| GLB on disk | 1.00 MB (with clips) | 0.94 MB | 1.03 MB (with clips) | 0.93 MB |
| Skin atlas | 0.20 MB | 0.17 MB | 0.23 MB | 0.19 MB |

24 travellers at play zoom, 96 draw calls each time: human and elf 805,125 primitives (11,183 triangles a character, 12,270 at most), against 784,701 (10,899 / 11,986) before the refinements; all seven models 812,697 (11,288 / 12,005 in that mix); halflings only 825,519 (11,466 / 12,005). The refinements cost the human and elf about 280 triangles each (2.6% in the crowd), from the denser face and from hands that keep their atlas seams. That puts the elf, whose long hair is the heaviest piece, 1–2% over the 12k budget whenever she wears a mantle. Software rendering can't measure M1 frame time; check F3 on the Mac.

### Known compromises

* Curls are a sculpted shell like the other hair, so they don't move.
* The halfling woman shares the man's skeleton at 0.955, so her hands and stride are his scaled, not her own.
* The run's longest stride opens the linen's front slit over the raised knee. It reads as cloth, not as a fault, in the frames.
* The elf in a mantle is 12,125–12,270 triangles, just over the 12k budget. Thinning her hair or hands a little would bring her back under; I left the look alone until you have seen it.
* Mantles on the human and elf are a little fuller at the shoulders than the ones you approved.

**Six bodies, one pipeline.** The halflings and the dwarves were made at the same time on two branches and are merged here. [Line-up of all six](art/characters/six-lineup.jpg). The dwarves are tailored at human size and carried onto their skeleton afterwards; the halflings are reshaped first and tailored at their own size. Both routes stay, since each body's files depend on its route.


## 0.37 · Dwarves

![Male and female dwarf in Fern and Vesper](art/characters/dwarves.jpg)

[Four bodies in flax](art/characters/dwarf-line.jpg) · [Faces](art/characters/dwarf-faces.jpg) · [Rear view](art/characters/dwarf-back.jpg) · [Hoods](art/characters/dwarf-hoods.jpg) · [Six clips slowed for review](art/characters/dwarves.mp4)

In solo play, **F7** cycles human → Human New → elf → male dwarf → female dwarf → halfling man → halfling woman → human. The satchel mirror follows the choice. Start directly with `-- --dwarf_m` or `-- --dwarf_f`. As with the elf, the choice lasts for the solo session. It stays out of saves and network messages.

The dwarves stand about 1.39 m tall including hair. Both have broader shoulders, short legs, full-size feet and round ears. He has a copper beard with two bound plaits and a swept moustache. She has temple braids and a coiled knot held by a brass pin. The hood replaces scalp hair, leaving the beard. A wide leather belt with a diamond buckle and studs ties the two outfits together.

**Building a second rig.** [makehuman.py](../tools/makehuman.py) uses the same verified CC0 inputs with two additional physique and face recipes. The generator first tailors the garments around each body at the original working height. [dwarves.py](../tools/dwarves.py) maps the joints and dressed vertices together, shortening the shins and thighs more than the torso while preserving the face. The hand prop moves rigidly. Shirt sleeves are selected by arm weights below the waist. The skirt panels move with the thighs below the belt. The back of the mantle has extra clearance for the buckle band.

The two rigs have the same 16 bone names and hierarchy. The dwarf pair shares six clips baked against its own joint positions in dwarf_m.glb. The female GLB holds her fitted pieces and inverse binds. Since the merge with the halflings, switching to a body on another skeleton mounts that skeleton's model with its own clips ([traveler.gd](../game/traveler.gd), `mount`), and the per-body numbers live in [character.gd](../game/character.gd). The walk and run cycles cover 1.04 and 2.32 metres. The animation solver softens the landing and lifts the toes early, and the driver advances phase by distance. Movement and combat rules stay the same.

**Rebuild just this pair** with Blender 4.3.2 and NumPy from the repository root. The committed dwarf GLBs came from Blender 4.3.2; bpy 5.3.1 gives the same vertices, weights and clips in a file that differs by bytes.

```sh
python3 tools/makehuman.py /tmp/makehuman
blender -b --factory-startup --python-exit-code 1 -P tools/characters.py -- /tmp/makehuman game/art/character --dwarves
godot --headless --path game --import
godot --headless --path game -s tests/traveler.gd
godot --headless --path game -s tests/route.gd
```

Omit `--dwarves` to rebuild all six. With a display, use the review script below with mode `dwarves` at 1100×760 for stills or `dwarf_reel` at 960×540 for frames at 24 fps. The reel shows Idle, Walk, Run, Swing, Hit and Fall. It stretches short clips to make clothing and contact easier to inspect.


## 0.37 · Rebuilt from one skeleton

![Old traveller, new human and new elf](art/characters/lineup.jpg)

The 0.26–0.36 traveller is replaced by a new human and a new elf. Both are built from a script, share one skeleton and the six clips, and wear every garment in their own cut. [Healer linen on both](art/characters/healer.jpg) · [Shirts](art/characters/shirts.jpg) · [Mantles](art/characters/mantles.jpg) · [Hood and circlet](art/characters/headwear.jpg) · [Close range: cloth, leather, hood](art/characters/materials.jpg) · [Heads](art/characters/heads.jpg) · [Motion: Ember](art/characters/motion-ember.jpg), [Vesper tails](art/characters/motion-dusk.jpg), [linen, hood and Fern](art/characters/motion-linen.jpg) · [Residents](art/characters/residents.jpg) · [24 in a crowd](art/characters/crowd.jpg) · [Silhouette proof](art/characters/proof-lineup.jpg)

**Bodies.** The human is 1.76 m and about seven heads tall. The elf is slimmer and drawn at 1.035 scale, about 1.82 m. She has a defined waist and hips, a modest bust and long leaf ears that point sideways, as the creator asked, so they read at play zoom. Heads are 12% larger than life for a little MMO stylisation, then each body is scaled back to its height. Faces, hands, hair and skin are separate pieces. The human has short tousled hair. The elf has silver hair swept back and tied with leather. A short beard is a separate piece, so far worn only by Orris and Bram.

**Clothing.** Shirts, breeches and boots are cut from each body's own fitted MakeHuman helper meshes, so the same item follows his straighter frame and her waist and hips. Shirts have a scooped neckline with a short laced opening on the upper chest, cuffs and a hem band in a darker trim, a belt with a brass buckle, and riding slits front and back so each half follows its leg. The Healer's white is a separate, longer **Linen** cut in pale unbleached linen. Mantles are shaped around the posed body with a rolled collar, a brass brooch at the right shoulder, folds that deepen toward the hem and a sharp trim band. Ember keeps its long copper drape behind. Fern falls to the elbow with a saffron selvage. Vesper tails have two swallow tails and a pale starred border. Tidekeeper's cape is short and boxy with a gold border. The hood is a deep wool cowl with a short shoulder cape. It closes over the forehead with a centre seam, and its brim sits on the eyebrow line and stands about 3 cm forward, so the eyes are in its shade. It covers the hair and the folded Elf ears. The circlet is a thin brass band with a lacquered stone and two swept pins. The traveller carries a plain arming sword through the right fist, blade forward as before, so the swing arc keeps its anchor.

**Motion and clearance.** Weights carry the clothes: shirts and breeches keep the helper's own weights, skirts move from the hips at the waist to their own leg at the hem, and mantles use Chest at the collar, the Cape bone for the drape and the arms for the side panels. The long drapes hang between the arms, so swinging arms pass beside them. There is no cloth simulation. Boots are cut level at the top, with a slightly flared cuff that is part of the boot itself, so it follows the leg all the way round. Under every skirt and inside the boots the breeches are drawn in and the skirt follows its own leg more closely, so a raised thigh no longer pushes through the white linen in the run or the swing. Remaining compromises: sleeves fold at a full elbow bend, and the run's front thigh can still touch the tunic hem in one frame.

### What each character is made of

One skinned mesh and one material per character. [character.gd](../game/character.gd) merges the chosen pieces from human.glb or elf.glb into a single surface and paints every vertex from its colour slot: skin, hair, eyes, shirt, shirt trim, pants, boots, mantle, mantle trim, metal, leather, dark and accent. Each vertex stores its slot and a fold shade in UV2. A 1024 px painted atlas per body holds the faces, hands, eyes and lips. Built meshes are cached by body, pieces and palette.

**Surfaces.** The material is [character.gdshader](../game/art/character.gdshader). For each vertex character.gd also writes a surface kind (in UV2.y) chosen by slot and piece: painted skin, glossy eyes and gems, wool for mantles and the hood, homespun for the flax and madder shirts, finer linen for the Healer's white, twill for the breeches, leather for boots, belts and straps, brass and steel for metal, and hair. For the cloth kinds the bind-pose position goes in UV and UV2.x, so the weave is projected onto the cloth at rest and never slides when it moves. [fabric.py](../tools/fabric.py) writes one 256 px tiling detail texture, [fabric.png](../game/art/character/fabric.png): a wool twill, a linen weave, pebbled leather grain and a soft wear layer. Cloth is fully matte with a faint fuzzy sheen at grazing light; leather has a soft polish that is brighter where it rubs and dull in the creases; metal is metallic. The weave and grain also bend the lighting. Threads finer than about half a pixel fade to their average colour, so at play zoom cloth reads through its colour, wear and dullness rather than shimmering threads. The inside of hoods and cloaks is darkened as a lining in shadow. When the hood is up, character.gd darkens the face from the brow down to the mouth: up to 58% at the eyes, fading out by the chin. The Elf ears stay covered while the hood is raised.

[traveler.gd](../game/traveler.gd) keeps its old interface: `dress(cut, head, shirt, pants, boots, hood)`, `outfit_from(book)`, the healing overlay, `dye`, `show_stone` and `arc_anchor`. It adds `set_body("elf")`, `beard`, `hooded` and `wearing`, the list of pieces worn. Item ids, the Healer-only white shirt, Ember ownership and the hood option are unchanged, so saves need nothing new.

**Playing as the elf.** In solo play press **F7** to switch through all seven models. It isn't saved or sent anywhere. Launching with `-- --elf` starts as the elf. A networked race choice needs a field in the character record, the character screen and protocol.gd with config/version. That's a small change, but it touches accounts, so I propose it for the next milestone. Ula, the salt dyer, is now an elf, so the race appears in the world.

**What a character creator would need next.** Each of these is a colour or a piece swap, not a new model. A creator would need: body choice; skin, hair and eye colour from a curated palette; two or three more hair pieces per body built by the same generator (a braid, cropped hair, loose long hair); beard on or off; and perhaps one face variant per body made from MakeHuman's own face targets. It also needs a save field and the networked race field above. Height and build sliders would need a new skeleton fit per character, so I'd leave those out.

### Source record

All body inputs are from MakeHuman (makehumancommunity/makehuman) at commit a8bc2d54ff0ac92e78ff71431b1023eda42bf482, Data Collection AB, Joel Palmius and Jonas Hauquier. [tools/makehuman.py](../tools/makehuman.py) downloads 103 files (76 before the halflings) and checks each against the SHA-256 in [makehuman.json](../tools/makehuman.json): the hm08 base mesh, macro and detail targets (gender, muscle, weight, height, proportions, breasts, face, ears, and for the halflings cheeks, chin, nose, mouth, head shape, hips and stomach), the default skeleton and its weights. The 27 added targets come from the same commit under the same CC0 terms; the 76 earlier hashes are unchanged.

* **Licence.** The repository's [LICENSE.md](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md) places the base mesh and targets under CC0 1.0 (sections C and D). The skeleton and weight files state CC0 in their own headers. CC0 allows modification, commercial use and redistribution without attribution. Nothing from MakeHuman's community asset downloads is used.
* **Changes.** Morphed into six bodies, posed into the game's rest pose, heads enlarged, elf and halfling ears reshaped, halfling limbs and trunk reproportioned, dwarves carried onto a shorter skeleton after tailoring, decimated, re-weighted onto the game's 16 bones and split into pieces. Skin, eyes, lips and brows are painted by script. Hair, beard, clothing, sword, colour slots and clips are original project work by Codex under creator direction.
* **Credit.** None is required. A courtesy credit, "Bodies based on MakeHuman (CC0)", is welcome but optional. No public licence for the project's own work is implied.

No other third-party assets, textures, motion libraries or references are included.

### Rebuild

Blender 5.3.1 as the `bpy` module from PyPI (Python 3.13), which needs no window or GPU. From the repository root:

```sh
python3 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy==5.3.1 numpy
python3 tools/makehuman.py /tmp/makehuman
/tmp/bpyenv/bin/python tools/characters.py -- /tmp/makehuman game/art/character
godot --headless --path game --import
```

Add `--quick` after the output folder to skip baking the clips while iterating, and `--only=halfling_m,halfling_f` to rebuild just the named bodies. `--dwarves` is short for `--only=dwarf_m,dwarf_f`. The generator writes human.glb, dwarf_m.glb and halfling_m.glb (each with its six clips), elf.glb, dwarf_f.glb and halfling_f.glb (pieces only; each plays the clips of the body whose skeleton it shares) and a skin atlas for each. Editable sources are the scripts: [bodies.py](../tools/bodies.py) (morph, pose, skeleton fit), [pieces.py](../tools/pieces.py) (skin, eyes, brows, hair, beard), [garments.py](../tools/garments.py) (clothing, sword), [paintskin.py](../tools/paintskin.py) (atlas) and [characters.py](../tools/characters.py) (Blender export and clips). Then run `python3 tools/fabric.py game/art/character/fabric.png` (NumPy only) for the detail texture. Two builds into fresh folders gave byte-identical GLBs and PNGs, matching the committed files (human.glb 9e2f2a9b…, elf.glb 801ae18c…, halfling_m.glb 62883fa9…, fabric.png d0e58557…); the dwarf files are the exception described above. The character textures import with mipmaps and without VRAM compression.

**Review renders.** From game/, with a display: `godot --audio-driver Dummy --resolution 1280x720 -s tests/characters.gd -- <folder> <mode>`, where mode is heads, bodies, motion, lineup, healer or residents. Add `who=halfling_m,halfling_f` (any bodies, comma separated) to choose who is rendered; tests/crowd.gd takes the same argument. `tests/crowd.gd` puts 24 dressed travellers on screen at play zoom and prints the cost.

### Cost

Budget: 8–12k triangles for a dressed character, one material, the 1024 px atlas per body and one shared 256 px detail texture.

| Measured on Linux, Godot 4.7.2, Compatibility, llvmpipe | Old traveller (main) | New |
| --- | --- | --- |
| Human, flax shirt, Ember, sword | 11,624 | 10,860 |
| Elf, flax shirt, Ember, sword | — | 11,877 |
| 24 mixed travellers: mean / largest per character | 13,632 / 20,360 | 10,937 / 12,024 |
| 24 travellers: draw calls / primitives (shadows included) | 141 / 981,552 | 96 / 787,437 |
| GLB on disk | 10 outfit GLBs, 0.5 MB each | human 0.88 MB, elf 0.81 MB, atlases 0.30 MB |

Hooded or circleted characters were separate draws before; now everything is one mesh. The largest character is the hooded elf, just over 12k. Across the twelve light_views scenes the counts moved slightly: draw calls +0 to +6 and primitives between −4% and +7%, because residents now have full heads and the elf uses her own material. The surface shader adds no draws or triangles, but cloth now takes up to six texture reads per pixel instead of one. Characters cover few pixels at play zoom, so this should be cheap, but software rendering can't measure M1 frame time, so check F3 on the Mac.

## History · the first traveller (0.26C–0.36)

The sections below describe the retired traveller. Its generator (tools/traveler.py), ten outfit GLBs and material were removed in 0.37 and remain in Git history.

### POC 0.26C · The first rigged traveler

### Production plan

1. Read the [cavern figure](art/cavern.png) from the hair down. Aim for 1.76 m, just over seven heads, hip at 0.94 m, shoulders at 1.43 m. Compare against the oversized round head and cone of [351b606](art/eclipse.png). At 720p and zoom 18 we get about 40 pixels per metre before foreshortening. Reserve a dark gap between boots, a broken line of gold at the hem and an uninterrupted orange back. Open the front into two triangles over a teal coat. Leave the waist clear per the creator’s mid-trial direction. No bag or strap. Keep the face and hair a provisional casting study.
2. Establish the silhouette in Godot. Use fitted ring sections, soft joint weights, vertex washes and a single material. Spend geometry on the profile, folds and contact poses. Compare a free anatomical base against drawing the head entirely from ellipsoids.
3. Bake paired strides and action clips. Check the feet against the road and the moving mantle against the arms. Measure the cost and verify reset, contact and replay before asking for Mac review.

### Source record

MakeHuman Team, hm08 [base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj), Data Collection AB, Joel Palmius and Jonas Hauquier (2020). The file header explicitly dedicates the mesh to CC0. [Project license, sections C and D](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md). CC0 1.0 permits modification, commercial use and redistribution in source and builds without attribution. Only the head region is needed. Do not infer rights to community downloads from the bundled mesh license.

Codex cropped the head, reduced the mesh, reshaped it to fit, added vertex shading, eyes, brows and original hair. The source file stays outside the repository. The bundled anatomical base saves work around the nose, mouth and ears. The covered body would cost more to fit, prune and weight than the exposed parts justify. Blender’s built-in Rigify could speed hand posing for an animator. Its control rig would still need a deform-only export and a retarget pass for this short stride and timed attack. No Rigify code, motion library, third-party clothes, reference pixels or other external character assets are included.

The character design, clothing geometry, washes, skeleton, baked poses, integration and capture code are original project work by Codex under creator direction. No extra attribution or royalty is due for distributing this character in project source or commercial builds. No public license for the project's original work is implied. The CC0 source retains its own terms.

### Actual Godot review

![Matched before and after crops](art/comparison.png)

| 1280 × 720 | Spawn | First contact |
| --- | --- | --- |
| B.2 archive | [Approach](art/eclipse.png) | [Swing](art/first-swing.png) |
| 0.26C | [Approach](art/traveler.jpg) | [Swing](art/traveler-swing.jpg) |

[Gameplay, nine seconds](art/journey.mp4) · [Six clips, six seconds](art/motion.mp4) · [Eight angles](art/turnaround.png)

The comparison crops come from fresh runs of tests/views.gd before and after. The full new frames are JPEGs. The motion sheet samples each imported clip at 32 positions and repeats actions for inspection. The close gameplay pass advances four 60 Hz simulation ticks per frame at 15 fps. It includes a walk, run, turn, fight and withdrawal. It was captured before the final fallen boot correction and material sharing cleanup. There is no fall in that route. The motion sheet includes the corrected fall. None of these videos measure frame delivery.

![Traveler in Godot](art/turnaround.png)

The [cavern reference](art/cavern.png) gives its traveler a high warm collar, two diagonals down to a quieter waist and long uninterrupted boots. From behind the heavy shoulder fold and dipping hem now carry the identity. The silhouette is narrower than the old cone and the legs separate at a run. Watch the change from copper to brown just before the ring. The front offers less continuous orange than the back. Deep shade and the furthest zoom are the hardest reads.

The figure is still more uniform and polished than the illustration. Hair forms chunky locks, the hands have a fixed grip, the face has little expression and the buckle and boots look new. The repeated folds lack cloth tension at the clasp. One rough surface and vertex washes separate colors better than they distinguish leather, metal and wool. The next worthwhile artistic intervention would be to sculpt the clasp folds and hair by hand in Blender, soften the sleeve transitions and paint an asymmetrical wear mask in Krita. Compare at game size first. More procedural ridges would amplify the striping.

### Rig, motion and revisions

* The early export read as white under Compatibility. The shared [material](../game/art/traveler.tres) explicitly reads vertex color. The first sleeve broke through the shoulder. Lowering the cap and blending outside panels toward the arm bones improved that. The bag and strap were removed and the source split into named selection groups.
* The first moving pass exposed a pelvis translation in bone coordinates, a vertical attack and lateral boot wander. Compose poses in model axes, convert to the bone basis and bake. A two-link solve follows a backward contact path and a curved return. Offset lateral motion against hip sway and yaw. During the seated fall, bend the knees around the planted feet before sliding the heels forward. The last frame holds until R.
* [Traveler](../game/traveler.gd) drives Godot's AnimationTree manually. Distance advances a shared phase over 1.38 m walk and 3.15 m run cycles. Displacement stops at a blocker even if combat intent continues. Movement blends from idle and into run between 1.85 and 4.6 m/s. Yaw still eases toward travel or the active swing. The cape is driven by one secondary bone and neighboring arm weights. There is no cloth solver, terrain IK, turn-in-place clip or root travel.
* A rising damage flash triggers Hit. Swing blends over it from the existing cooldown. The arc still appears at 0.08–0.25 s on hits and misses and now follows the hand. Simulation outcomes precede presentation. Whole-body clips can suppress a flinch during a swing and pull the feet toward idle when attacking on the move. Abrupt reversals pivot on sliding boots. The mantle can pinch at the armpits, the hem can overlap the thighs in a high stride and the back can sink into sloping ground on defeat. Check these before adding outfits.

### Rebuild and cost

From the root with Blender 4.3.2, download the pinned CC0 input once. The script checks its SHA-256 and overwrites the runtime GLB. F5 needs only the committed game files and standard Godot 4.7.2.

```sh
curl -fL https://raw.githubusercontent.com/makehumancommunity/makehuman/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj -o /tmp/hm08.obj
blender -b --factory-startup --python-exit-code 1 -P tools/traveler.py -- /tmp/hm08.obj
godot --headless --path game --import
```

[Generator](../tools/traveler.py) uses metres, ground origin, Blender +Y forward and +Z up. Godot faces −Z. To edit interactively run the script in a fresh Blender process without -b, then save a working .blend outside game/. It resets Blender to an empty scene. Select **Part Mantle**, **Part Tunic**, **Part Sleeves**, **Part Boots** or another Part group on Outfit in Edit Mode. Keep the 16 deform bone names, joint positions and foot origin. The named selections are for authoring only. The export joins all sections into one surface. Boots replace feet and sleeves cover most of each arm. An open garment needs skin beneath it. Test one alternate cut with all six clips before promising arbitrary combinations.

| Linux asset | Measured cost |
| --- | --- |
| GLB / imported scene | 465,556 / 226,306 bytes. Two exports matched SHA-256 7a45317162066eb73a28b68f950d6b8f4110bd1705f0d448baf2c242427c1e15 |
| Exported mesh | 5,387 vertices, 10,270 triangles, one double-sided material, no image maps, up to three nonzero bone influences |
| Rig | Hips, Chest, Head, Cape and two chains each of three arm and three leg bones |
| 30 Hz baked clips | Idle 96 intervals, Walk 30, Run 18, Swing 13, Hit 8, Fall 30. Godot retains 17 tracks per clip |
| CPU sample | Manual pose calls for 1 and 20 independent actors at 3 m/s in a headless tree took 14 and 281 microseconds median per batch, 16 and 458 at the 95th percentile. 20 warm-ups, 600 samples using Time.get_ticks_usec. Excludes rendering, deferred work and simulation |

A recolor or hem change can reuse every action. A second build with the same proportions should mainly cost fitting and six-clip inspection. A new body type needs joint placement, grip, foot cadence and clipping work again. Twenty visible copies at full geometry would submit about 205,400 triangles before shadows and culling. Benchmark real animated groups on target hardware before investing in LODs or per-slot materials. A single prototype cannot establish a reliable hours-per-character budget.

### POC 0.26C.1 · portrait and stride

![Godot portrait comparison, original above and revision below](art/portrait.jpg)

[Matched walk, run and swing](art/stride.mp4) · d559b49 above, revision below. Each column samples 32 evenly spaced poses over one clip, played over two seconds for inspection. To repeat the portrait pass from game/ use `godot --audio-driver Dummy --resolution 480x460 -s tests/turntable.gd -- --portrait`. The sheet uses portrait0 through portrait2 at the same idle time in each build. The earlier turnaround and movies above show the original.

The old profile exposed the eyes in front of the lids. The new head retains more of the CC0 face, sets the eyes beneath a curved upper lid and softens the contrast around the sockets and mouth. A low side part and shorter swept locks replace the raised fringe and long spikes. The expression is fixed. Judge the gaze up close and the outline from behind in play.

The boot now approaches contact toe-up. The run brings the rear elbow closer in and the mantle follows the torso with a slight delay. Broader folds break up the vertical stripes. The shoulder cap blends toward the chest. Removing the disks inside the tunic edging and matching its bend lines to the cloth removes the bright wedges across the raised thigh in Run12. Some teal still shows along the shoulder at full extension. Check sharp turns and high strides before approving a replacement garment.

The revised GLB is 515,232 bytes with 6,129 vertices and 11,624 triangles on one surface. Imported scene size was 255,662 bytes on Linux. The rig, six clip lengths and gameplay driver are unchanged. The earlier asset table describes d559b49.

### POC 0.26C.2 · rear cloak clearance

[Rear comparison in Godot](art/mantle.mp4) shows 6409ade above and the correction below. Left to right are Walk, Run and Swing, each stretched to two seconds. From game/ run `godot --audio-driver Dummy --resolution 360x320 -s tests/turntable.gd -- --rear` for 32 rear views per clip.

The rear panels lost arm influence just where the elbows pushed back. The revised cut adds up to 65 mm of room behind the elbows and carries the side panels with the sleeves, fading toward the collar and spine. The central drape still follows Cape. The Blender generator now checks deformed triangles before export. This adds no runtime simulation or bones.

### 0.26D · Tidekeeper’s cape

[Six Godot clips with the circlet](art/tide.mp4) show Idle, Walk, Run above Swing, Hit and Fall. Each clip spans 32 samples in two seconds for comparison. Generate the short cape and the uncovered tunic by inserting `tide` or `tunic` between `--` and `/tmp/hm08.obj` in the rebuild command above. Capture with `godot --audio-driver Dummy --resolution 320x300 -s tests/turntable.gd -- --tide` from game. The new cuts reuse the same CC0 head, original body, coordinates, arm weights and skeleton. The scalloped shoulder folds rise over a plum tunic. Alternating gold stitches follow the shortened hem.

A Mantle item selects a fitted whole-body mesh and Skin pair. An empty slot selects the tunic. Export without actions for replacement cuts. Keep all 16 inverse binds, the Outfit name and ground origin. Cache one resource pair per cut and swap them on the existing MeshInstance3D. The original animation tree and current phase persist. This trades duplicated body geometry on disk for a single skinned surface per visible character. It does not support arbitrary mix-and-match sleeves. Rigid accessories use a BoneAttachment3D with offsets in bone space. The circlet follows Head. Check every new cut against all six clips and mixed transitions.

### 0.31 · Clothing and residents

The new long fern mantle carries a saffron border. The second cut has a raised central notch, twin tails and contrasting stitches. Each passed the Blender clearance check against arms in 396 sampled poses. [Fern reel](art/fern.mp4) shows Idle, Walk, Run, Swing, Hit and Fall. Inspect mixed transitions separately on the Mac. All new skins use the same pinned CC0 face above, original clothed body, vertex colors and skeleton. Commercial redistribution and modification of the face remain permitted under CC0.

Use the same Blender command with one argument before the OBJ path. The new arguments are `fern`, `dusk`, `host`, `loom`, `reed`, `factor` and `care`. Five residents omit the carried blade. The guard wears the plain tunic. Scaled proportions, different wool, hair and complexion palettes, head attachments and offset idle phases differentiate the cast. They share facial topology and stay at their stations. Test each new player cut with the turntable script and its matching flag, using a separate output directory per cut.
