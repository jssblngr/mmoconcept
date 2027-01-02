# Beards

**Creator direction, 24 December.** "Male characters get different beard types, but dwarves have custom special extra long beards that no other race can match." The barber lets you choose "beard color for men". Then: "Dwarves get special dwarf beards, but the other races can probably share some generic beard options?"

Nine for the men of five peoples, counting Clean-shaven and Stubble. Six more that only Dwarves may have. They grow on all eight new faces of each body. The painted faces keep what they were painted with.

![What only Dwarves may have](dwarves.jpg)

![The nine that five peoples share](shared.jpg)

![On the sun tabard: the eight Dwarves with the beards they come with, from the front, from the side and with the head bent](on-the-tabard.jpg)

*On the sun tabard, 2 January, on the Dwarf man's [lower shoulders](../../../clothing.md#the-dwarf-mans-shoulders-and-his-chin). [Before and after](on-the-tabard-before.jpg), on the shoulders he had.*

Also: [the Dwarves as they come, beside the painted one](arrive.jpg), [on the move](moving.jpg), [as small as in play](play-size.jpg), [in all eighteen colours on the palest and darkest skin](colours.jpg), [in the mirror](mirror.jpg).

## The list

The number is what gets saved. 0 is what the face comes with. The list only ever grows at the end.

| | Beard | Who | Ends | Triangles |
| --- | --- | --- | --- | --- |
| 1 | Clean-shaven | all five peoples | no model | |
| 2 | Stubble | all five | no model, only the skin | |
| 3 | Moustache | all five | past the corners of the mouth, a little up | 224 |
| 4 | Goatee | all five | 7 cm below the chin, cheeks bare | 792 |
| 5 | Side whiskers | all five | at the jaw, chin and lip bare | 772 |
| 6 | Trimmed | all five | a finger's breadth, all along the jaw | 916 |
| 7 | Full | all five | three fingers below the chin | 1,228 |
| 8 | Long | all five | the collarbone | 1,456 |
| 9 | Two plaits | Dwarves | the belly, through two gold rings: his painting's | 2,084 |
| 10 | Great plait | Dwarves | the belt, as thick as a wrist, bound with cord | 1,588 |
| 11 | Forked | Dwarves | the breastbone, in two horns that turn outward | 1,572 |
| 12 | To the belt | Dwarves | the belt, loose, as wide as his chest | 2,128 |
| 13 | Ring-bound | Dwarves | the belt, one rope with five gold rings | 2,348 |
| 14 | Door knocker | Dwarves | two plaits that part and meet again in one great ring | 1,860 |
| 15 | Tight curls | all five | two fingers below the chin, close and full, for hair in coils and locs | 1,144 |

The mirror shows them in the order of the list in `beard.gd`, where 15 stands after 8.

**How the Dwarves arrive** (`COMES` in [beard.gd](../../../../game/beard.gd)). *Recommended, for the creator to change:* Dour the two plaits, since he is the man in the painting. Eager, the youngest, the Door knocker. Canny, past 70, white to the belt. Proud bound with gold. Jovial forked. The Great plait is nobody's, so that there is one more to find. Of the three who came on 2 January, Stolid has a Long beard, Scrappy Side whiskers and Sage white Tight curls, so none of them takes what one of the first five is known by. The other peoples' faces arrive as they were approved.

![The Dwarves as they come](arrive.jpg)

## In the mirror

![The mirror](mirror.jpg)

On the first page, below the hair: a row of pictures of every beard on the very face being worn, and a row of colours. While a Dwarf's beard is being chosen the glass moves back to show all of it. The colours go away when there is nothing to colour. "Surprise me" picks beards too, and leaves about one man in three without, and a Dwarf seldom.

## How it hangs together

- **One file for each style and body**, 41 in all, and not one for each face. It is grown on a man with an even jaw, the mean of that body's first five, and holds a shape for each of its eight: `Face1` to `Face8`. The game turns one on. Every point is carried by the skin nearest to it, found by its place in the picture that all new heads share. [beard_check.py](../../../../tools/looks/beard_check.py) measures it: with the shapes off, up to a quarter of a close beard sinks into the widest faces. With them on, nothing does but 0.8% of one.
- **It hangs on two bones,** Head above and Chest below, going over from one to the other between 3 and 15 cm below the chin. It never takes hold of the cloak. Two more shapes help: `HoodTuck` draws the sides in under a hood, and `Nod` brings it forward when the head is bent, or it would be pressed into the chest. A long one swings a little, to the sides and outward.
- **It lies on what is worn.** Every beard was laid on the chest of the painted outfit, cloak and all. In clothes the head stands up to 3 cm further back over the chest, and a tabard or a breastplate comes up to 5 cm further out, so a long beard went in under the chin and came out again below. Now each beard has two more shapes for each kind of thing it can lie on, one standing and one that takes the place of `Nod`: `Shirt`, `Mail`, `Plate`, `Tabard`, `TabardIn` (a tabard drawn in on a thin shirt) and `Cloak`. [beard.gd](../../../../game/beard.gd) `over()` picks the kind when clothes or beard change. In the painted outfit it lies as it was made, and on a bare chest too, but for the Dwarf man's: he has a shape `Skin`. His chest lies lower and further back than the one he is painted with, so his beards [swing in](../../../clothing.md#the-dwarf-mans-shoulders-and-his-chin) before they are laid. [beard_lie.py](../../../../tools/looks/beard_lie.py) works them out from the figures the game really shows, all that lies one over another together, so that a plait stays a plait. Only the Dwarf, Zo and Halfling men have them. On the Human and the Elf next to nothing was hidden.
- **Colour** is made by the hair's own steps (`beard.gdshader` follows `hair.gdshader`), so a beard and the hair beside it agree. It follows the hair until it is given a colour. Coils and locs lie so deep in their own shadow that a black beard beside them came out half as light again, so each hairstyle has a number for how dark a beard of its colour must be (`DEPTH`), measured from pictures. A beard is now within about a tenth of the hair beside it, and black Tight curls are a sixth darker. From as far as the game is played, strands and small shadows fade out of it, and the shape is left.
- **The skin beneath** gets its shadow from one small picture, `undergrowth.png`, that fits every new head: lip, chin, jaw and throat, each as much as the beard has. Stubble is the same picture and nothing else. The first three Human men had no stubble of their own and get it from here too. This is the one change to `painted_face.gdshader`.
- **The gate** is `Guise.tidy`, as for everything else. A painted face has no beard number, and numbers 9 to 14 become 0 on anybody but a Dwarf man.

```gdscript
const Beard = preload("res://beard.gd")

Beard.styles(body)                       # what this body is offered, 0 first
Beard.worn(body,face,style)              # what is really on this face: the choice, or what it comes with
Beard.wear(skeleton,body,face,style,colour)      # face.gd wear() calls it
Beard.tuck(skeleton,away)                # under a hood
Beard.move(skeleton,travel,yaw,dt)       # once a frame, beside the hair (traveler.gd)
```

## How they are made

Nothing is cut or traced from a painting, and nothing here is by anybody else. Every strand is painted by script. Every number judged by eye is in [beard_styles.py](../../../../tools/looks/beard_styles.py).

| Step | Command, from `tools/looks` | Takes |
| --- | --- | --- |
| 1. The sheet of strands, and the shadow in the skin | `python3 beard_paint.py` | 30 s, once |
| 2. The beards | `python3 beard_build.py dwarf_m:9,12 zo_m` (all: no words after it) | half a second each |
| 3. Import | `godot --headless --path ../../game --import` | 5 s |
| 4. Look | `sh beard_shot.sh jobs.json out.png` ([what a job may say](../../../../tools/looks/beard_shot.gd)) | 1 to 2 s a picture |
| 5. Measure | `python3 beard_check.py` | 11 s |
| 6. Lay them on clothes: [beard_worn.gd](../../../../tools/looks/beard_worn.gd) writes down how each is worn, `beard_lie.py` makes the shapes, then import again | from `game`: `godot --headless -s ../tools/looks/beard_worn.gd -- FOLDER dwarf_m,zo_m,halfling_m`, then `python3 ../tools/looks/beard_lie.py FOLDER` | 1 to 2 min |
| 7. Measure that, after writing it down again | `python3 beard_worn.py FOLDER` | 1 min a body |
| 8. The mirror's pictures, then import again | `beard_portraits.gd -- dwarf_m`, from `game` | 1 to 3 min a body |
| 9. These boards | `python3 beard_board.py` | 4 min |

It needs `pip install bpy==5.3.1 numpy scipy pillow numba opencv-python-headless`. A beard is a form first (how far it hangs, how wide, how far forward), then a dark closed body inside it so that nothing shows through, then tufts laid like tiles from the bottom up, then short hairs along the cheek. The left half is made and mirrored, so it is even.

**To add one:** a function in `beard_styles.py` and its number in `STYLES`, a line at the end of `STYLES` in `beard.gd`, then steps 2 to 8. If a body's faces change, run 2 to 8 for it again. If a chest garment changes its shape or a new one comes, 6 and 7 are enough, and a new kind needs a name in `KINDS`, in `beard.gd` and in [beard_worn.py](../../../../tools/looks/beard_worn.py). `beard_build.py` makes a beard without these shapes: `tests/beards.gd` fails until step 6 is done.

## Measured

| | |
| --- | --- |
| Pieces | 41, from 224 to 2,348 triangles |
| Draws | one more than the same man shaven |
| Pictures | one 1024 sheet shared by every beard, one 512 shadow shared by every face. The mirror's pictures load with the mirror |
| Files in the repository | about 10 MB, 2.5 of them for lying on clothes |

`tests/guise.gd` puts every beard on every face, and checks its colour, its bones, its size, the hood, the bent head, the swing, who may have it, and that the mirror's page fits with nothing over anything: 10,988 checks in all, no failures.

**On clothes,** how much of a long beard is hidden from the front by what is worn, in hundredths, the worst of the Dwarf's seven (8 to 14) on everything of that kind:

| | Standing, before | now | Head bent, before | now |
| --- | --- | --- | --- | --- |
| Shirts | 6.6 | 0.0 | 16.9 | 0.2 |
| Mail | 13.8 | 0.0 | 40.7 | 0.0 |
| Plate | 34.5 | 0.3 | 68.7 | 2.2 |
| Sun tabard | 52.0 | 0.3 | 85.1 | 3.9 |
| Cloaks | 12.0 | 0.3 | 27.7 | 0.0 |

`tests/beards.gd` measures it again at every change, on twelve outfits, for the three bodies, and that nothing hangs more than 4.5 cm off in the middle.

Two are over the 1,200 suggested for a shared beard: Full by 28 and Long by 256. Pictures are from Linux with software drawing. **Nothing has been tried on a Mac, and frame rate is not measured.**

## Known flaws

- **Dour's orange plaits lie on an orange tunic,** as in the painting, so from the ordinary view they are the hardest of all to make out. The others are told by their outline.
- **The plaits are more regular than the painted ones,** though a few hairs have come loose and the rings are dented.
- **Tight curls are one dark shape** in black hair, unless you come close: the curls show in the light.
- **Close up, tufts have corners.** They are flat strips, bent. It shows when a face fills the screen, not in the mirror.
- **On the tabard with the head bent, Side whiskers** still lose up to a seventh at the lower edge. They were four fifths gone.
- **A cloak's strap lies under the beard,** so with the head bent over it a long beard stands off the shirt below, as it would.
- **In the widest part of a swing** his brooch comes through one side of the Door knocker.
- **A head turned far over the shoulder** wrings the plaits thin, and the top ring of Ring-bound goes flat. No traveller does this today, only the ship's crew.
- **Watchful and Genial** have a beard's shadow painted into their skin, so they still show a little of it when clean-shaven.
- **The mirror's hairstyle pictures** still show the Dwarf's painted beard, since they show the painted head.
- Beards do not collide with arms, and a hand that comes to the mouth goes through a long one.
