# Hair and crests

**For the creator's review, 24 December, second round.** Hairstyles for the ten haired travellers and crests for both Thoom. Nothing is chosen in the game yet: the pieces are ready for the barber's mirror to use. Beards are not part of this.

Every style on every body, from the front, three-quarter, side, back and above, with the painted figure first:

| | Men | Women |
| --- | --- | --- |
| Human | [board](human_m.jpg) | [board](human_f.jpg) |
| Elf | [board](elf_m.jpg) | [board](elf_f.jpg) |
| Dwarf | [board](dwarf_m.jpg) | [board](dwarf_f.jpg) |
| Halfling | [board](halfling_m.jpg) | [board](halfling_f.jpg) |
| Zo | [board](zo_m.jpg) | [board](zo_f.jpg) |
| Thoom | [board](thoom_m.jpg) | [board](thoom_f.jpg) |

Also: [the best and the weakest, closer](best-and-weakest.jpg), [walking, running, swinging and hooded](motion-and-hoods.jpg), [at the size they are played](play-size.jpg), [in other colours](colours.jpg).

## What there is

The number is what gets saved. 0 is always the figure exactly as painted. The list only ever grows at the end.

| | Style | Length | Human | Elf | Dwarf | Halfling | Zo |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Cropped | short | m | m | m | m | m f |
| 2 | Tousled | short | | | m | m | |
| 3 | Swept back | short | m | m | | m | |
| 4 | Shaved sides | short | m | m | m f | | |
| 5 | Bob | medium | f | f | f | f | |
| 6 | Loose waves | medium | m f | m f | m f | m f | |
| 7 | Long and loose | long | m f | m f | m f | | m f |
| 8 | Tied tail | long | m | m | m f | m f | m f |
| 9 | Topknot | medium | f | m f | m | | |
| 10 | Tight coils | medium | m f | f | f | m f | m f |
| 11 | Locs | long | m f | m | m | m | m f |
| 12 | Plait crown | long | f | f | f | f | |
| 13 | Two plaits | long | | f | f | f | f |
| 14 | Cornrows | long | m f | | | m | m f |
| 15 | Low knot | long | f | f | | f | f |
| 16 | Half up (elves only) | long | | m f | | | |
| 17 | Forge plaits (dwarves only) | long | | | m f | | |
| 18 | Mop of curls (halflings only) | medium | | | | m f | |
| 19 | Kerchief (halfling women only) | medium | | | | f | |
| 20 | Mountain plait (Zo only) | long | | | | | m f |

Nine for each body, seven for the Zo man. The Zo keep their bald crown in every style but Tight coils and Cornrows.

| | Crest | Thoom man | Thoom woman |
| --- | --- | --- | --- |
| 30 | No crest | that is style 0 for him | yes |
| 31 | Low ridge | yes | yes |
| 32 | Sail | yes | yes |
| 33 | Spines | yes | yes |
| 34 | Swept back | yes | yes |

## For the session that joins it to the saved choice

All in [hair.gd](../../../../game/hair.gd). No other game file was changed.

```gdscript
const Hair = preload("res://hair.gd")

Hair.styles(body)            # [0, 1, 3, …] what the mirror offers this body, in order
Hair.STYLES[id].title        # its name; .length is short, medium, long or none
Hair.fitting(body, saved)    # a saved number made safe: itself, or 0 where it is not offered
Hair.NATURAL[body]           # the hair colour that means "as painted" (tone 0)
```

**Dressing.** In `traveler.gd` `dress()`, once the figure's own material is on its `Outfit` and before `raise_hood(hood_up)`:

```gdscript
Hair.wear(skeleton, painted, style, colour)   # colour is a plain Color, not a multiplier
```

It does nothing for 0. Otherwise it swaps in the clean head, copies your dyed material on to the scalp and hangs the piece under the skeleton as `Hair`. Calling it again changes the style or the colour. To go back to 0, dress the figure afresh. Files load when a style is worn and go when nothing wears them.

**Hood and helm.** One line in `raise_hood()`, and `true` after `kit.gd` sets `HoodTuck` for a helm:

```gdscript
Hair.tuck(skeleton, raised)
```

**Movement.** Once a frame after the clip is sampled, with the same `travel` and `yaw` that `cape_cloth.advance()` gets:

```gdscript
Hair.move(skeleton, travel, yaw, delta)
```

It is one spring for the whole head, so it can be skipped for anyone far off. Without it the hair still follows the head and, below the nape, the cape.

**Colours.** `colour` is meant to come from the same lists as the painted hair: `hairs` and `crests` in `data/guises.json` on the mirror's branch. All eighteen hair colours were set beside the painted hair on the human and elf men and were close, but for silver and white, which were too warm. Those were cooled, and seven colours set side by side again on the human man and both elves now sit well together. 0 is `Hair.NATURAL[body]`.

**The painted shader.** `Hair.scalp()` copies whatever material the figure wears and sets `picture` and `relief` by name, and the map that says what is skin: `mask` for the residents' shader, `look` for the mirror's. If those names change, it needs to know.

**With one of the new faces on.** A new face brings its own skull, so use only `Hair.piece(body, style, colour)` and leave the bald figure out. `wear()` is for the painted face. The two both swap the `Outfit` mesh, so they must not be used together. The faces are fitted to each body's clean head: please rebuild them if `c`, `line` or `ear` in `hair_heads.py` ever changes.

**The Halflings' clean heads are cut from their levelled faces** (`ae971949`, on the mirror's branch). This branch still has the older, tilted figures, so on it alone a new hairstyle also levels the face. Joining the branches puts that right. To rebuild those two heads, use the levelled files.

## How they are made

`tools/looks/hair*.py`, with Python, `bpy` 5.3.1, SciPy, NumPy and Pillow. Every number that was judged by eye is in `hair_heads.py` and `hair_styles.py`.

1. **The clean head.** `python3 hair_head.py bald <body>` cuts the painted hair away along an outline drawn by hand for each head, and closes it with one smooth skull. The skin round the edge is carried on across it. Eight get a new ear; the elves keep theirs. Tails, plaits and ribbons painted over the clothes are taken off and the cloth beneath is made from the cloth to either side.
2. **The hair.** `python3 hair_build.py human_m:1,7` grows a style on a body. Each style is a form the hair makes as a whole, then rings of locks combed along it, the last over the ones before. The form comes from that body's skull, ears, shoulders and cape, so one description fits every people. `hair_paint.py` paints the sheet of locks.
3. **The crests.** `python3 hair_crest.py thoom_m thoom_f`, along the middle line of the head.
4. **Pictures.** `python3 hair_board.py out.jpg human_m --styles 1,7`, and `python3 hair_review.py` for the four boards that compare them.

Step 1 leaves a map of each skull in `/tmp` that steps 2 and 3 read, so on a fresh machine run it first. Then import once with `godot --headless --path game --import`.

The skull curve and one ear start from the MakeHuman base mesh, which is CC0. It is recorded in [the credits](../../../../game/CREDITS.md). Everything else is the project's own.

## Measured

| | |
| --- | --- |
| Pieces | 88 of hair, 864 to 3,481 triangles, and 8 crests, 104 to 680 |
| Pictures | one 1024 sheet of locks shared by all hair, one 512 sheet shared by all crests, one 1024 scalp for each body |
| Draws | two more than the painted figure: the scalp and the hair |
| Files in the repository | 30 MB |
| Added to a Mac download | about 23 MB zipped, beside about 150 MB unzipped for the painted figures already there |

| Body | Triangles as painted | With the clean head | With its heaviest style |
| --- | --- | --- | --- |
| Human man | 20,031 | 19,524 | 22,999 (+15%) |
| Human woman | 19,784 | 17,241 | 20,560 (+4%) |
| Elf man | 20,027 | 19,369 | 22,816 (+14%) |
| Elf woman | 19,657 | 20,833 | 24,186 (+23%) |
| Dwarf man | 20,112 | 19,884 | 23,365 (+16%) |
| Dwarf woman | 19,194 | 17,224 | 20,503 (+7%) |
| Halfling man | 19,347 | 12,952 | 16,385 (-15%) |
| Halfling woman | 19,551 | 12,485 | 15,630 (-20%) |
| Zo man | 19,502 | 20,432 | 22,812 (+17%) |
| Zo woman | 19,369 | 20,898 | 23,590 (+22%) |
| Thoom woman | 19,459 | 18,330 | 19,010 (-2%) |

The halflings get cheaper even in their heaviest style. The others cost up to about a quarter more, the elf and Zo women most, because the cloth under their long plaits had to be made.

`godot --headless -s tests/hair.gd` from `game` passes: 1,859 checks, no failures. It checks that every style loads, fits its skeleton, stays in budget, tucks, swings and settles, and that 0 leaves the figure alone. `tests/traveler.gd` passes too. The pictures are from Linux with software drawing. **Frame rate on the M1 Air has not been measured**, and nothing has been seen in the running game.

## Known flaws

- **Long and loose, Loose waves and Bob** are still the weakest, though much better than at first: the light now rolls over the whole head and the ends fall in points. Seen close they are still strips, plainest at the temples and where the Zo man's hair turns over his shoulders.
- **Tight coils on the elf woman** in her pale colour look like wool. In dark colours they are among the best.
- **Mid-swing,** a sliver of the human woman's folded hood shows through her long hair.
- **At the collar** of both elves, the halflings and the human woman there are small ragged edges where a painted tail was lifted off. Short styles show them from behind, close up. Scraps of her painted ribbon are left on the human woman's hood. The mended shawl on the Zo woman's back is softer than the cloth round it.
- **On the human woman's neck** there are a few tiny chips where a dark smudge was painted out.
- **The kerchief** goes under the curls in places.
- Hair does not collide with anything as it swings. In a hard turn a tail can pass through a raised arm.
- On today's painted human woman, her ponytail comes through the back of the raised hood. That is as it was and has not been touched. Her new styles do not.

## Not made

- A style that belongs only to humans. Theirs are all shared.
- More than seven for the Zo man.
- Beards, and hair for the residents and soldiers, who all wear the painted heads.
