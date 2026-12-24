# Three new faces for the human man

**Art trial, 24 December.** The creator asked for two or three new faces, from different regions of the world, one of them an old man, to decide whether faces are good enough to offer in the game. Nothing in the game uses them yet.

[Heads from every side](heads.jpg) · [On the body, moving, and at play size](bodies.jpg) · [Bald, and close](close.jpg)

![The painted man and the three new ones](heads.jpg)

## Who they are

| File | Who | What sets him apart |
| --- | --- | --- |
| `human_m_1` | West African, about 35 | Broad forehead, high round cheekbones, wide soft nose, full lips, close beard shadow, a warm half smile |
| `human_m_2` | East Asian, about 45 | Wide cheekbones over leaner cheeks, square jaw, straight nose, folded lids, first lines at eyes and brow, a mole on the chin |
| `human_m_3` | A fisherman from the cold north, past 70 | Long bones, hooked nose, hooded pale eyes over bags, cheeks and jowls that hang over the folds, slack neck, long ears, age spots, broken veins, wiry white brows |

None is taken from a real person or a photograph.

## How they were made

1. **Bones.** Each man starts from MakeHuman's free (CC0) anatomy, with his own mix of thirty to forty shape controls, a mood and some asymmetry. The painted man's head is not used, so none of them can be his brother.
2. **Folds.** Wrinkles are sculpted into a surface of 880,000 faces as soft valleys with a fine crease at the foot. For the old man, a roll of skin hangs over the deepest ones.
3. **Skin.** Painted by script: blood in the cheeks, nose and ears, the yellower brow and greyer jaw, spots, veins, lips, thousands of single brow, lash and beard hairs.
4. **Light.** Lit in Blender with light that passes through skin, from the same upper side as the painted man, and saved into the picture.
5. **Brush.** Colour is matched to the painted man's own warmth, then laid down again in broad and fine strokes so all four look like one painter's work.
6. **Game model.** Thinned to the budget. The fine shape is kept as relief.

**The join.** The painted neck stands clear of the collar all round. The old head and neck are dropped (3,913 triangles of the body's 20,031) and the new neck goes down inside the collar. No cloth is touched. `old_head` in [face_shot.gd](../../../../tools/looks/face_shot.gd) is the whole rule.

## Measured

| | Triangles | Model | Colour, 1024 | Relief, 1024 |
| --- | --- | --- | --- | --- |
| `human_m_1` | 4,334 | 184 KB | 160 KB | 150 KB |
| `human_m_2` | 4,333 | 184 KB | 155 KB | 170 KB |
| `human_m_3` | 4,333 | 183 KB | 170 KB | 216 KB |

The painted head and neck they replace had 3,913 triangles, so a traveller gains about 400. Each head is one more surface to draw, with two pictures of its own, loaded only when someone wears it. Skinned by name to the existing `Head` and `Chest` bones. **Frame time on the M1 Air is not measured.**

Checked in Godot 4.7.2 on Linux, in the software renderer: still views, one moment each of a run and a sword swing, and the raised hood. Not checked: the game itself, other clips from start to finish, the conversation window, or a Mac.

## What is still wrong

- **Mouths, very close.** The line between the lips is a little ragged when a face fills the screen. The second man's shows it most.
- **They are cleaner than the painted man.** His face has loose, accidental brushwork that comes from a real painting. Theirs is regular when you look for it, most of all across foreheads and cheeks.
- **Bald crowns show corners** against a plain background. Hair hides them.
- **The old man's hands are young.** Only the head and neck change, so his hands and posture are still those of the painted man.
- **One expression each.** There is no jaw or eyelid bone, the same as the painted figures.
- **The review hair is simple**, with hard edges at the hairline. The raised hood is cut very close: the second man's knot pokes through it, and so do a few of the old man's hairs. Hairstyles will need an answer to that.

## What the game would need

- Drop the old head and hang the new piece (shown working in `face_shot.gd`).
- Match the hands and arms to the face. The boards use the existing skin mask and `painted_dyed.gdshader`. The skin colours are in [face_board.py](../../../../tools/looks/face_board.py).
- Let a chosen skin colour change the new faces. They have no mask yet, but the layout is the same for every man, so one mask would serve all of them.

## The other thirteen bodies

**Nine should work the same way:** the human woman, both elves, both dwarves, both halflings and both Zo. MakeHuman also has women's shapes, and pointed ears. Each body needs its own collar cut and colour matching, once. After that a new face is a list of bones, folds and skin, then rounds of looking and correcting. The dwarf man must wait for the beard work, because his beard is part of his face.

**Four will not:** both Thoom and both Fen. There is no free anatomy to start from. Their variety is better spent on colours, patterns and markings, which are already planned.

**If every human-like body had five faces,** that would be 40 new heads, 37 after these, or about 21 MB of files. On four processor cores the computer needs about five minutes for all three men together. The looking and correcting takes much longer than that.

**Suggested next step:** put these three into the game for the human man, look at them on the Mac, then do the human woman before promising anything for the rest.

## Rebuilding

    sh tools/looks/face_build.sh /tmp/faces
    GODOT=<4.7.2 editor> python3 tools/looks/face_board.py

[face_men.py](../../../../tools/looks/face_men.py) holds each man's bones and folds, [face_paint.py](../../../../tools/looks/face_paint.py) his skin. The first is where a fourth man would begin. Source files are pinned by checksum in [face_sources.json](../../../../tools/looks/face_sources.json), and the licence is in [CREDITS.md](../../../../game/CREDITS.md). The hair in `tools/looks/face_hair` is only for these pictures.
