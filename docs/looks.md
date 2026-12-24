# Looks · how a traveller is made their own

**Creator direction, 24 December.** The barber aboard the Marigold lets you choose. Skin colour, hair style, hair colour, and beard and its colour for men. Thoom may have odd skin colours. Fen have a wide range of furs and different fur patterns, and Thoom something of their own. Five faces for every people and sex, and 5 to 10 hairstyles from short to long. Dwarves have extra long beards nobody else can match. Male Thoom heads a bit smaller, both Fen heads larger.

**Built so far.** Step 1, in 0.60: [status and playtest route](project-status.md#060--plashs-mirror--24-december). Five new faces each for both Humans, both Halflings, both Elves, the Dwarf woman and the Zo man are in the mirror too. The Zo woman's are being made. The Dwarf man's wait for the beards, because his is one piece with his face. Hair and crests are in the mirror as well, on the painted heads and the new ones.

**Agreed order.** 1. Colours, patterns, markings, head sizes and the barber's mirror. 2. Hair and crests. 3. Beards. 4. Faces. Then a barber ashore. The creator saw the first three new faces on 24 December, found them "better than I expected", and asked for five for each body. So faces go ahead beside hair, and beards come after both.

## What the first tests showed

![Colour, faces and hair, tried roughly on today's figures](art/looks/customising-tests.jpg)

- Every painted figure is one welded surface with one picture. Hair, face, ears and beard are not separate pieces. There is one Head bone (Fen also have EarL and EarR), and no jaw or neck bone.
- Recolouring by mask keeps the painted look.
- Reshaping one head gives brothers and sisters, not different people. **The creator found these the most disappointing of the tests.**
- Hair can be taken off and another figure's put on, but the hairline and edges need real work.
- At the normal zoom (18) on a 1080 line window a human head is about 13 pixels tall, and 22 at the closest (11). In a conversation or the mirror it fills the frame.

## The shared contract

A traveller's looks are nine small whole numbers, in this order, saved and sent together. **0 always means "as painted"**, so everyone from before looks as they did. The lists are append only.

| Field | What it picks |
| --- | --- |
| face | Which face. 0 is the painted one. The rest are [new heads](art/looks/faces/README.md) |
| skin | Skin colour, or a Fen's coat colours |
| hair | Hairstyle, or a Thoom's crest. 0 is the painted hair, or the style a new face comes in |
| tone | Hair or crest colour |
| beard | Beard style |
| beard_tone | Beard colour. 0 follows the hair |
| pattern | A Fen's coat pattern, a Thoom's markings |
| eyes | Eye colour |
| mark | The colour of a Fen's or Thoom's markings. 0 matches the coat or skin |

**Files.** Everything is beside the figure it belongs to in `game/art/painted`, named from the body: `<body>_look.png` red for hair or crest, green for skin or fur, blue for the iris. Its fourth channel is the beard on the Dwarf man. On Thoom and Fen it is the skin's or fur's own light with the painted markings lifted out. `<body>_<pattern>.jpg` is dark for a marking, mid grey for the coat, white for its pale parts. `looks.json` holds each part's painted colour. (The older `human_?_mask.png` belong to the residents.) Hairstyles go in `game/art/painted/hair`, faces in `game/art/painted/faces`: `<body>_<n>` for the head, `<body>_<n>_hair` for its own hair (the first three men only), `<body>_cut.png` for what of the painted figure it replaces, `<body>_portraits.jpg` for the mirror, and `<body>.json` for each one's colours and hair.

**Rules that keep saves and players in step.**

- A choice is stored as its place in its list in [guises.json](../game/data/guises.json). Add at the end. Never take one out or move it. To stop offering one, take it out of `offers`.
- `Guise.tidy(body,guise)` is the only gate. Anything a body isn't offered becomes 0. Use it on every guise from a client or a file.
- `Guise.carry(from,to,guise)` keeps what means the same on both bodies.
- A client sends a guise as one line of text (`Guise.spell`, `Guise.read`), because its messages may hold no lists.
- **One skull for each body.** Every face of a body has the skull, hairline and ear places of `hair/<body>_bald.glb`, and every hairstyle is cut to them. Change that skull and both have to be made again.
- With a new face on, `Face.wear` hangs the hairstyle and moves it to fit the even skull. `Hair.wear` and the bald figure are only for the painted face.
- The Compatibility renderer works in the picture's own colour space throughout. Don't add a gamma step to the shader.
- The look pictures import with `compress/high_quality` on and `fix_alpha_border` off. Without the first, brows and hairlines turn blocky.

**Room it takes.** A figure somebody has recoloured needs one more picture of 1.4 MB on the graphics card, and 0.7 MB for a pattern. They load when first shown. The files are about 16 MB in all.

**Who does what while several sessions work.** They meet on the branch `claude/zealous-hamilton-fny8lc`, which also has the weather from `main`. Nothing goes to `main` until the creator says so. On 24 December the creator found the first new Halfling "promising" and asked for two or three more sessions, each on its own people, using the same method.

| Session | Does | Files it may change |
| --- | --- | --- |
| Colours and mirror | Joins the branches, tests the whole, reviews the others' work and recommends | Protocol, version, archive, server, wardrobe, the painted shader and masks |
| Hair and crests | The pieces, crests, hair on the painted heads, the hairstyle row in the mirror | `game/hair.gd`, `game/art/painted/hair`, `tools/looks/hair*`, `mirror.gd` |
| Faces, the lead | The builder. Both Halflings, the Dwarf woman, the rest of the Human men. Hair on the new faces | `game/face.gd`, `game/art/painted_face.gdshader`, `tools/looks/face*`, its own bodies' files |
| Faces: Human woman | Five faces | Only that body's own files |
| Faces: Elves | Five for each | Only those bodies' own files |
| Faces: Zo | Five for each | Only those bodies' own files |

The Dwarf man's faces wait for the beards. Thoom and Fen need another approach, because there is no free anatomy to start them from. The Human woman, Elf and Zo sessions opened on 24 December, once the lead had pushed the builder, the guide and ten Halflings. **Each new session makes one face and has it looked at before the other four.** A fault in the builder goes to the lead, so that nobody works from a builder of their own.

**What the creator thinks of the painted faces,** 24 December: "they're detailed, but yes - editing them made them poor. Lets see how the new method with the new face dev does." So don't cut or patch the painted heads any further. New faces are built from anatomy, as the first three men were, and aim for the painting's detail. Whether the painted faces are ever retired waits until the creator has seen the new ones. *Recommended:* make one of each body's five the painted person remade.

**Built since:** new faces arrive in one of the shared hairstyles, not in hair of their own, which halves what each one weighs. Stubble is a layer of its own, so that a beard can replace it. The first three Human men still have their own hair until the lead remakes them.

**Hair in the mirror.** On the night of 24 December the creator left it to the coordinating session whether hair should go into Plash's mirror at once or wait. It went in that night, made by the hair session on top of the new faces.

## Tools

`tools/looks/shot.sh` renders any figure close up from a list of jobs. `masks.py` writes the look pictures from hairlines and eyes traced in `heads.py`, `patterns.py` draws the coats and markings, and `straighten.py` levelled the Halflings. `faces.py`, `hair.py`, `maps.py` and `probe.py` are the throwaway studies behind the picture above. `game/tests/guise_views.gd` takes pictures of the mirror and of everybody on deck. `bpy` 5.3.1, `trimesh`, SciPy, NumPy and Pillow come from pip. Godot 4.7.2 comes from its GitHub release.

## Small flaws, known

- Dwarf man: his beard's colour runs onto the cloak at one shoulder, as his painted beard does.
- Dwarf woman, one loose strand, and Halfling man, some curls by the jaw: they take the skin's colour.
- Halfling woman: her kerchief takes the hair's colour.
- Elf woman, the braid at her neck, and Human woman, a patch on the bun: they stay partly as painted.
- Thoom: a little of the painted olive shows at the neck in pale skins.

Those in the hair go when the new hairstyles replace it.
