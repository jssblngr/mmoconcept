# New faces

**Creator direction, 24 December.** On the trial of three new faces for the Human man: "These came out better than I expected. Let's put these three in." Then five new faces for each body by the same method, the Halflings first, because "their tilted painted face is detailed, but the tilt makes it very broken and ugly."

| Body | Faces | Pictures |
| --- | --- | --- |
| Human man | 3, in the game | [Heads](human_m.jpg) · [On the body](human_m-worn.jpg) · [With the new hairstyles](human_m-hair.jpg) |

![The painted Human man and the three new ones](human_m.jpg)

## Who they are

None is taken from a real person or a photograph.

| File | In the mirror | Who | What sets them apart |
| --- | --- | --- | --- |
| `human_m_1` | Genial | West African, about 35 | Broad forehead, high round cheekbones, wide soft nose, full lips, close beard shadow, a warm half smile |
| `human_m_2` | Watchful | East Asian, about 45 | Wide cheekbones over leaner cheeks, square jaw, straight nose, folded lids, first lines at eyes and brow, a mole on the chin, a low knot |
| `human_m_3` | Weathered | A fisherman from the cold north, past 70 | Long bones, hooked nose, hooded pale eyes over bags, cheeks and jowls that hang over the folds, slack neck, long ears, age spots, wiry white brows |

## In the game

- **Chosen in the barber's mirror**, first row, by likeness. 0 is still the painted face, so nobody's traveller changes.
- **Skin, hair and eye colours work on them.** Left alone, each face keeps its own, and the hands follow it.
- **Every hairstyle fits every face of a body.** All of them share the skull, hairline and ear places of the hair session's `<body>_bald.glb`. Hairstyle 0 is the face's own hair.
- [face.gd](../../../../game/face.gd) leaves out the triangles of the old head and neck (`<body>_cut.png` marks them) and hangs the new piece on the same `Head` and `Chest` bones. No cloth is touched.

## How they are made

1. **Bones.** Each starts from MakeHuman's free (CC0) anatomy, with a mix of thirty to forty shape controls, a mood and some asymmetry. The painted head is not used, so none can be its sibling.
2. **Skull.** Fitted to the body's shared skull. Each ear moves in one piece.
3. **Folds.** Wrinkles are sculpted into a surface of 880,000 faces as soft valleys with a fine crease at the foot.
4. **Skin.** Painted by script: blood in the cheeks, nose and ears, the yellower brow and greyer jaw, spots, veins, lips, thousands of single brow, lash and beard hairs.
5. **Light.** Lit in Blender with light that passes through skin, from the same upper side as the painted figures, and saved into the picture.
6. **Brush.** Matched to the painted figures' warmth, then laid down again in broad and fine strokes.
7. **Game model.** Thinned to about 4,300 triangles. The fine shape is kept as relief.

## Measured

A face with its hair is about 1.2 MB of files, and about 400 triangles more than the painted head it replaces. It adds two surfaces to draw, with their own pictures, loaded only when someone wears it. **Frame time on the M1 Air is not measured.**

## What is still wrong

- **Mouths, very close.** The line between the lips is a little ragged when a face fills the screen.
- **They are cleaner than the painted figures,** whose faces have the loose brushwork of a real painting. Theirs is regular when you look for it, most of all across foreheads and cheeks.
- **The old man's hands are young,** and so is his posture. Only the head and neck change.
- **One expression each.** There is no jaw or eyelid bone, the same as the painted figures.
- **Their own hair is simple,** with a hard edge at the temple. The hairstyles are better.

## Rebuilding

    sh tools/looks/face_build.sh /tmp/faces human_m
    godot --headless --import --path game
    cd game; godot --rendering-driver opengl3 -s ../tools/looks/face_portraits.gd -- human_m
    GODOT=<4.7.2 editor> python3 tools/looks/face_board.py human_m

[face_men.py](../../../../tools/looks/face_men.py) holds each one's bones and folds, [face_paint.py](../../../../tools/looks/face_paint.py) the skin. Source files are pinned by checksum in [face_sources.json](../../../../tools/looks/face_sources.json), and the licence is in [CREDITS.md](../../../../game/CREDITS.md). For a body's first face, read its skull with `face_skull.py`, give it a rule in `face_cut.py` and a line in `face_bodies.py`.

**Four bodies can't be done this way:** both Thoom and both Fen. There is no free anatomy to start from. The Dwarf man waits for the beard work, because his beard is part of his face.
