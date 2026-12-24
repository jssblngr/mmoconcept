# Hair and crests

> **The crests are gone.** The Thoom became the Frosk. Their women choose [crowns](../faces/README.md#the-frosk) with the same numbers, and the men have none. What is said of crests below is how it was.

**For the creator's review, 24 December, second round.** Hairstyles for the ten haired travellers and crests for both Thoom. They can be chosen in the barber's mirror. Beards are not part of this.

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
| 21 | Thinning | short | m | m | m | m | |

Ten for the Human, Elf, Dwarf and Halfling men, nine for the women, seven for the Zo man. The Zo keep their bald crown in every style but Tight coils and Cornrows.

**One more, that is not in the mirror's row.** The Human man's own curls from his painting are number 2 on his body. They are for the new face made from him, which can come with them (`"faces"` in `STYLES`). His list stays at ten.

![His curls on the new face, beside the painting, then still, running and hooded](curls.jpg)

| | Crest | Thoom man | Thoom woman |
| --- | --- | --- | --- |
| 30 | No crest | that is style 0 for him | yes |
| 31 | Low ridge | yes | yes |
| 32 | Sail | yes | yes |
| 33 | Spines | yes | yes |
| 34 | Swept back | yes | yes |

![Thinning, on painted and new heads](thinning.jpg)

**Thinning** is for older men: bare from the brow to the crown, a few strands combed back over it, short round the sides. The rows are the painted Human man, a new face, the painted Elf and Halfling, the Grizzled Halfling, and the painted Dwarf with his beard in the same grey. Each is seen still, running, and with the hood up.

## In the barber's mirror

![The mirror's two pages](mirror.jpg)

Hairstyles and crests are chosen from small pictures in Plash's mirror. There are two pages: hair or crest with its colour, and faces and beards where there are any, then skin, markings and eyes. The arrow keys run on from one page to the next. "Surprise me" picks hair too. The first picture is the hair you came with: the painted head's or, with a new face on, that face's own. The other pictures always show the painted head. A Thoom's crest colour is only shown when there is a crest.

The choice is the third number of the guise ([docs/looks.md](../../../looks.md)). `Guise.offers(body, HAIR)` asks [hair.gd](../../../../game/hair.gd), whose `STYLES` says whom each style fits, so there is one list to keep. A new style needs its line there, its pieces, and new pictures from `tools/looks/hair_portraits.gd`.

```gdscript
const Hair = preload("res://hair.gd")

Hair.wear(skeleton, body, style, colour, paint)  # on a painted head. 0 gives the painting back
Hair.bare(skeleton)                              # the same, by name
Hair.piece(body, style, colour)                  # only the hair, for a new face with its own skull
Hair.tuck(skeleton, away)                        # under a hood or a helm
Hair.move(skeleton, travel, yaw, dt)             # once a frame after the clip, beside the cape
Hair.styles(body)                                # what this body is offered, 0 first
Hair.NATURAL[body]                               # the colour that means "as painted"
```

`guise.gd` `wear()` calls the first. `paint` is what the figure is coloured with, or null for as it came. A painted head with a hairstyle is in two parts with a paint each, so its `material_override` is empty and the colours are on its surfaces. A new face (`face.gd`) takes the painted head away, so `bare()` always comes before one.

`traveler.gd` calls `tuck` when a hood is raised, for bodies that have one, and `move` beside the cape. On a new face, `face.gd` `groom()` hangs `piece()` itself and moves it to fit. `wear()` shares one material between everybody with the same colour. `piece()` gives a material of its own, because `groom()` recolours it.

![The same styles on painted and new heads: still, running and hooded](travellers.jpg)

Rows from the top: three new Human men, a new Halfling man, two new Halfling women, then the painted Elf woman, Dwarf man and Zo woman.

**Colours.** The hair and crest colours are `hairs` and `crests` in `data/guises.json`, the same as for the painted hair. All eighteen hair colours were set beside the painted hair on the human and elf men and were close, but for silver and white, which were too warm. Those were cooled, and seven colours set side by side again on the human man and both elves now sit well together.

**Skin colours.** The clean head and the cloth mended under a lifted plait share one picture, so each has a small map beside it that says which is which: `<body>_scalp_look.png` for the mirror's shader and, for the two humans, `<body>_scalp_mask.png` for the residents'. Without them the mended cloth turned the colour of the skin. The Thoom woman's map also holds her skin's light, and she has a scalp picture for each marking, so they run on across the skull.

![Every body in pale and dark skin, front and back](skins.jpg)

**The painted shaders.** `Hair.scalp()` copies whatever material the figure wears and sets `picture`, `relief`, `look` or `mask`, and `pattern` by name. If those names change, it needs to know. If a figure's own `_look.png` or a marking changes, run step 1 again for the Thoom woman, whose maps are made from hers.

**Even heads.** The painted skulls are lopsided and the new faces are not. Turning the hair to match is enough for some, but it stood up to 8 mm off one side of the Zo man, 11 of the Human woman and 16 of the Elf woman, and on the Halfling man it sank in and let skin through. The Dwarf man, Dwarf woman and Zo woman are even on top, but the painted neck is wider or narrower behind one ear, by 7 to 9 mm. Pieces for those seven have a second shape, `Even`, worked out from the faces themselves. `Hair.piece()` puts it on and `Hair.wear()`, for the painted head, leaves it off. When a body gets its first new face, or its faces' skull changes, build its hair again (step 2 below): the builder decides whether it is needed, on top and behind the ears, and `UNEVEN` in `tests/hair.gd` says which have it. It needs the body's face files to be there: built without them, a piece loses the shape and the test says so.

That shape also tidies two styles for the Dwarf man's shaved faces. In Tousled a loose curl lay on the painted beard. On a bare cheek it was a stray, so it goes away under the hair. In Tied tail the locks at the temple lie flatter. The painted head keeps both as they were.

![The first new Dwarf man in all ten styles, then a Dwarf woman and a Zo woman](dwarf-heads.jpg)

![All five Zo men, and a Halfling man cropped: both sides, front and back](even-heads.jpg)

**The Zo's bare crown.** Near its rim the hair lies on the skin and rises over about five centimetres, and a band of stubble thins out beyond it. Only hair on the head above the ears is laid down: plaits that hang from the temples are left alone.

![Both Zo in every style, down to the chest](zo-to-the-chest.jpg)

**The clean heads are shared.** Every new face is fitted to its body's `_bald.glb`. If `c`, `line` or `ear` in `hair_heads.py` changes, the faces have to be made again. `neck` only moves the skin below the hairline: the skull that hair is shaped on stays as it was. The Halflings' are cut from their levelled faces.

## How they are made

`tools/looks/hair*.py`, with Python, `bpy` 5.3.1, SciPy, NumPy and Pillow. Every number that was judged by eye is in `hair_heads.py` and `hair_styles.py`.

1. **The clean head.** `python3 hair_head.py bald <body>` cuts the painted hair away along an outline drawn by hand for each head, and closes it with one smooth skull. The skin round the edge is carried on across it. Eight get a new ear; the elves keep theirs. Tails, plaits and ribbons painted over the clothes are taken off and the cloth beneath is made from the cloth to either side.
2. **The hair.** `python3 hair_build.py human_m:1,7` grows a style on a body. Each style is a form the hair makes as a whole, then rings of locks combed along it, the last over the ones before. The form comes from that body's skull, ears, shoulders and cape, so one description fits every people. `hair_paint.py` paints the sheet of locks.
3. **The crests.** `python3 hair_crest.py thoom_m thoom_f`, along the middle line of the head.
4. **Pictures.** `python3 hair_board.py out.jpg human_m --styles 1,7`, and `python3 hair_review.py` for the four boards that compare them. The boards only show the head: look at long styles down to the chest as well, front and back.

Step 1 leaves a map of each skull in `/tmp` that steps 2 and 3 read, so on a fresh machine run it first. Then import once with `godot --headless --path game --import`.

The skull curve and one ear start from the MakeHuman base mesh, which is CC0. It is recorded in [the credits](../../../../game/CREDITS.md). Everything else is the project's own.

## Measured

| | |
| --- | --- |
| Pieces | 93 of hair, 864 to 3,481 triangles, and 8 crests, 104 to 680 |
| Pictures | one 1024 sheet of locks shared by all hair, one 512 sheet shared by all crests, one 1024 scalp for each body |
| Draws | two more than the painted figure: the scalp and the hair |
| Files in the repository | 35 MB |
| Added to a Mac download | about 29 MB zipped |

| Body | Triangles as painted | With the clean head | With its heaviest style |
| --- | --- | --- | --- |
| Human man | 20,031 | 19,524 | 22,999 (+15%) |
| Human woman | 19,784 | 17,241 | 20,560 (+4%) |
| Elf man | 20,027 | 19,369 | 22,816 (+14%) |
| Elf woman | 19,657 | 20,833 | 24,186 (+23%) |
| Dwarf man | 20,112 | 19,884 | 23,365 (+16%) |
| Dwarf woman | 19,194 | 17,687 | 20,966 (+9%) |
| Halfling man | 19,347 | 13,470 | 16,903 (-13%) |
| Halfling woman | 19,551 | 13,231 | 16,376 (-16%) |
| Zo man | 19,502 | 20,432 | 23,386 (+20%) |
| Zo woman | 19,369 | 21,192 | 24,436 (+26%) |
| Thoom woman | 19,459 | 18,330 | 19,010 (-2%) |

The halflings get cheaper even in their heaviest style. The others cost up to about a quarter more, the elf and Zo women most, because the cloth and skin under their long plaits had to be made.

`godot --headless -s tests/hair.gd` from `game` passes: 2,213 checks, no failures. It checks that every style loads, fits its skeleton, stays in budget, tucks, swings and settles, that 0 leaves the figure alone, that no mended cloth counts as skin, and that plaits and locs stay round. `tests/traveler.gd` passes too. The pictures are from Linux with software drawing. **Frame rate on the M1 Air has not been measured**, and only the mirror has been seen in the running game, on Linux.

## Known flaws

- **Long and loose, Loose waves and Bob** are still the weakest, though much better than at first: the light now rolls over the whole head and the ends fall in points. Seen close they are still strips, plainest at the temples and where the Zo man's hair turns over his shoulders.
- **Tight coils on the elf woman** in her pale colour look like wool. In dark colours they are among the best.
- **The elves' own ears** stop short in front, where painted hair covered them. Pulled-back styles show it from the side.
- **Mid-swing,** a sliver of the human woman's folded hood shows through her long hair.
- **At the collar** of both elves, the Dwarf woman, the halflings and the human woman there are small ragged edges where a painted tail was lifted off. Short styles show them from behind, close up. Scraps of her painted ribbon are left on the human woman's hood. The mended shawl on the Zo woman's back is softer than the cloth round it, and a small gap shows inside her shawl in front. Her neck was open under her painted plaits: it now has skin behind the join, and the join itself can still be seen close up.
- **On the human woman's neck** there are a few tiny chips where a dark smudge was painted out.
- **Thinning on a painted head** has a faint shadow on the bare crown, where the painted man's hair was. New faces do not.
- **The kerchief** goes under the curls in places.
- Hair does not collide with anything as it swings. In a hard turn a tail can pass through a raised arm.
- On today's painted human woman, her ponytail comes through the back of the raised hood. That is as it was and has not been touched. Her new styles do not.

## Not made

- A style that belongs only to humans. Theirs are all shared.
- More than seven for the Zo man.
- Beards, and hair for the residents and soldiers, who all wear the painted heads.
