# Looks · how a traveller is made their own

**Creator direction, 24 December.** The barber aboard the Marigold lets you choose. Skin colour, hair style, hair colour, and beard and its colour for men. Thoom may have odd skin colours. Fen have a wide range of furs and different fur patterns, and Thoom something of their own. Five faces for every people and sex, and 5 to 10 hairstyles from short to long. On 2 January: "I'd like you to add 3 new faces for each race and gender, for a total of 8 options for each." Dwarves have extra long beards nobody else can match. Male Thoom heads a bit smaller, both Fen heads larger.

**Built so far.** Step 1, in 0.60: [status and playtest route](project-status.md#060--plashs-mirror--24-december). Seventy new faces, five for each body, are in the mirror too, and since 0.120 [forty-two more](art/looks/faces/README.md#who-they-are), eight for each. The Dwarf men had two more rounds, which gave Dour his frown and his weather, and the Minou one, which opened their eyes. The Frosk's ten came last, in three kinds of frog, with crowns for the women. Hair is in the mirror as well, on the painted heads and the new ones. So are [beards](art/looks/beards/README.md), on the new ones.

**Agreed order.** 1. Colours, patterns, markings, head sizes and the barber's mirror. 2. Hair and crests. 3. Beards. 4. Faces. Then a barber ashore. The creator saw the first three new faces on 24 December, found them "better than I expected", and asked for five for each body. So faces go ahead beside hair, and beards come after both.

## What the first tests showed

![Colour, faces and hair, tried roughly on today's figures](art/looks/customising-tests.jpg)

- Every painted figure is one welded surface with one picture. Hair, face, ears and beard are not separate pieces. There is one Head bone (Fen also have EarL and EarR), and no jaw or neck bone.
- Recolouring by mask keeps the painted look.
- Reshaping one head gives brothers and sisters, not different people. **The creator found these the most disappointing of the tests.**
- Hair can be taken off and another figure's put on, but the hairline and edges need real work.
- At the normal zoom (18) on a 1080 line window a human head is about 13 pixels tall, and 22 at the closest (11). In a conversation or the mirror it fills the frame.

## The shared contract

A traveller's looks are ten small whole numbers, in this order, saved and sent together. **0 always means "as they came"**, but there is no face 0 to choose: `Guise.tidy` gives anybody without a new face the one in `Guise.plain`, the person of the painting made again. A figure with no guise at all (an empty list) is still drawn as painted, for the residents and shipmates until they have new looks. The lists are append only.

| Field | What it picks |
| --- | --- |
| face | Which [new head](art/looks/faces/README.md), 1 to 8 |
| skin | Skin colour, or a Fen's coat colours |
| hair | Hairstyle, or a Frosk woman's crown. 0 is the style the face comes in |
| tone | Hair or crown colour. A crown matches the skin until it is given one |
| beard | Beard style, for the new faces. [The list](art/looks/beards/README.md#the-list) |
| beard_tone | Beard colour. 0 follows the hair |
| pattern | A Fen's coat pattern, a Thoom's markings |
| eyes | Eye colour |
| mark | The colour of a Fen's or Thoom's markings. 0 matches the coat or skin |
| ornament | Something worn in the hair. `adorned` in guises.json says which bodies have which. A look saved with nine numbers gets a 0 here |

**Files.** Everything is beside the figure it belongs to in `game/art/painted`, named from the body: `<body>_look.png` red for hair or crest, green for skin or fur, blue for the iris. Its fourth channel is the beard on the Dwarf man. On Thoom and Fen it is the skin's or fur's own light with the painted markings lifted out. `<body>_<pattern>.jpg` is dark for a marking, mid grey for the coat, white for its pale parts. `looks.json` holds each part's painted colour. (The older `human_?_mask.png` belong to the residents.) Hairstyles go in `game/art/painted/hair`, faces in `game/art/painted/faces`: `<body>_<n>` for the head, `<body>_<n>_hair` for its own hair (the first three men only), `<body>_cut.png` for what of the painted figure it replaces, `<body>_portraits.jpg` for the mirror, and `<body>.json` for each one's colours and hair.

**Rules that keep saves and players in step.**

- A choice is stored as its place in its list in [guises.json](../game/data/guises.json). Add at the end. Never take one out or move it. To stop offering one, take it out of `offers`.
- `Guise.tidy(body,guise)` is the only gate. Anything a body isn't offered becomes 0, and a face the first one. Use it on every guise from a client or a file.
- `Guise.carry(from,to,guise)` keeps what means the same on both bodies.
- A client sends a guise as one line of text (`Guise.spell`, `Guise.read`), because its messages may hold no lists.
- **One skull for each body.** Every face of a body has the skull, hairline and ear places of `hair/<body>_bald.glb`, and every hairstyle is cut to them. Change that skull and both have to be made again.
- With a new face on, `Face.wear` hangs the hairstyle and moves it to fit the even skull. `Hair.wear` and the bald figure are only for the painted face.
- The shaders paint in the picture's own colours, as the Compatibility renderer does. Don't add a gamma step to one. Macs draw by another renderer, and the words from `art/tone.gdshaderinc` at the end of each shader see to that. [How](technical-architecture.md#macs-draw-by-metal)
- The look pictures import with `compress/high_quality` on and `fix_alpha_border` off. Without the first, brows and hairlines turn blocky.

**A Thoom's or a Fen's new head brings its colours along.** A person's face sets the colour of their hands. A Thoom's or Fen's comes with a hide or coat, markings, eyes and perhaps a crown, and hands, feet and tail wear the same (`Guise.full`). Whatever the player picks comes first. The game is ready for these heads. None is made yet: it was tried with the painted heads cut out as stand-ins.

- In `game/art/painted/faces`, for each face: `<body>_<n>.glb` (one mesh, on Head, Chest and a Fen's EarL and EarR), `_color.jpg`, `_relief.jpg` and `_look.png`. The look has the same four channels as the painted figure's, and the same shader colours both.
- For each body: `<body>_cut.png`, `<body>_portraits.jpg`, and `<body>_face_<pattern>.jpg` for all eight patterns, which all its faces share.
- `<body>.json` has for each face what `looks.json` has for the figure: `skin`, `eyes`, `mark`, `pale`, and `shade` (Thoom) or `tones` (Fen). `hang` may move the crown. `comes` says what it brings, by number from [guises.json](../game/data/guises.json): `{"skin": 5, "pattern": 3, "mark": 0, "eyes": 9, "hair": 32, "tone": 4}`. Leave out what stays as painted.
- The painted Fen man's glass eyes and whiskers are hidden under a new head, which has its own.

**Room it takes.** A figure somebody has recoloured needs one more picture of 1.4 MB on the graphics card, and 0.7 MB for a pattern. They load when first shown. The files are about 16 MB in all.

**When the branches meet.** The lore session's work (stars that everyone shares) is on `main` as 0.60.1, protocol 55. The ember is on `main` too, as 0.62.0, protocol 56, archive 17. The next free numbers are protocol 57 and archive 18. The work against stutter is on `main` as 0.63.0. It gave `Stand.parts(kind, self)` a second argument: an old call joins without a conflict and fails only when it runs. The residents' new looks, Tibb, Chum and the supply road are 0.67.0.

**Who does what while several sessions work.** They met on the branch `claude/zealous-hamilton-fny8lc`. On 24 December the creator said "Put it on main", and it went there as one commit, because the branches hold about 420 MB of drafts and the finished files are 143 MB. **Never merge a `claude/looks-*` branch, or a branch made from one, into `main`:** the drafts would come along. Bring its changes over instead. On 24 December the creator found the first new Halfling "promising" and asked for two or three more sessions, each on its own people, using the same method.

| Session | Does | Files it may change |
| --- | --- | --- |
| Colours and mirror | Joins the branches, tests the whole, reviews the others' work and recommends | Protocol, version, archive, server, wardrobe, the painted shader and masks |
| Hair and crests | The pieces, crests, hair on the painted heads, the hairstyle row in the mirror | `game/hair.gd`, `game/art/painted/hair`, `tools/looks/hair*`, `mirror.gd` |
| Faces, the lead | The builder. Both Halflings, the Dwarf woman, the rest of the Human men. Hair on the new faces | `game/face.gd`, `game/art/painted_face.gdshader`, `tools/looks/face*`, its own bodies' files |
| Faces: Human woman | Five faces | Only that body's own files |
| Faces: Elves | Five for each | Only those bodies' own files |
| Faces: Zo | Five for each | Only those bodies' own files |

The Human woman, Elf and Zo sessions opened on 24 December, once the lead had pushed the builder, the guide and ten Halflings, and are finished.

**The last five bodies.** Later on 24 December, having seen the forty-five, the creator asked for three more sessions: "dwarf faces, thoom faces, and fen faces", and that the first "understands that beards will be customizable but built in a different session". All three started from this branch.

| Session | Does | How |
| --- | --- | --- |
| Faces: Dwarf man | Five clean-shaven faces | The same builder. First it mends the clothes that his painted beard covers. It writes down where a beard may take root |
| Faces: Thoom | Five for each | There is no free anatomy to start from, so it makes a head of its own first |
| Faces: Fen | Five for each | The same, and fur |

**So far.** The Dwarf man's five are joined, with the mended clothes and hair fitted to his shaved head. The ten Fen are joined too ([how they are made](art/looks/faces/README.md#the-minou)). Ten Thoom were finished and are set aside, for the reason below. While the Fen were being shaped the creator asked: "lets make the male fen's jaw wider, or some way to be able to visually differentiate between male and female". All five new men have it. The painted man keeps his jaw unless the creator says otherwise.

**The Thoom become the Frosk, a frog people.** The creator, 24 December: "I don't want it to get handicapped or held up because of being accused of copying Clan Lord's work." Then, on the name: "I think I prefer Frosk. 'It smells a little Frosky in here, don't you agree?' Lets go with that." [The decision](decisions.md#24-december--new-names-for-the-peoples). The Zo become the Knott too, the Fen the Minou and the Elves the Alder. Players already read the new names. Files, code and older notes still say `thoom`, `zo`, `fen` and `elf`, until the heads are done and everything is renamed at once. Three rough heads were drawn, different in kind: a common frog, a bullfrog and a horned frog. **The creator, the same day: "Use all three kinds".** The ten are joined. Horns and crests became [crowns, for women only](decisions.md#24-december--new-names-for-the-peoples). The painted Thoom head is set aside: nobody can choose it, and anybody saved with it gets the first new face (`SET_ASIDE` in guise.gd). The branch `claude/looks-faces-thoom` carries heavy files in its history, so it is never to be merged. Only the finished Frosk files were brought over. *Proposed:* the kinds are families and never mean rank or trade.

**Must keep.** On the young deckhand among the set-aside Thoom, whose eyes look two ways: "keep the one male face with the eyes pointing in different directions. I absolutely adore that detail". One of the Frosk men has it.

*For whoever draws them:* [Clan Lord's manual](https://deltatao.com/clanlord/manual/what_to_do.html) gives its Thoom wide-set eyes, slack wrinkled green or brown skin and throat sacs, names them for the noise they make, and makes them sailors and scholars. So a new name isn't enough. *Recommended:* a real frog's flat head and wide mouth, eyes on top, smooth damp skin, no snout, and a trade of their own.

**Beards.** The creator, 24 December: "Dwarves get special dwarf beards, but the other races can probably share some generic beard options?" A session of its own started on them that day, on the branch `claude/looks-beards`. They go on the new faces of the Human, Alder, Halfling, Knott and Dwarf men. *Recommended:* about eight shared ones, none lower than the collarbone, and about six long ones for Dwarves alone. All fifteen are built, joined and [listed](art/looks/beards/README.md), nine shared and six for Dwarves. The ninth has tight curls, for men with coiled hair.

**For women.** The creator asked what women should get where men get beards, and thought of makeup, more hairstyles or breast size, while "the game camera is so small". Hair shows best from there, so the creator chose more hairstyles and things worn in the hair. They are [built and joined](art/looks/hair/README.md#the-womens-hair): fourteen hairstyles for each woman with hair, and twelve ornaments, eight for each. A look has a tenth number for the ornament, and `Ornament.goes` decides which goes with which hair. The hair colour dyes the headscarf, and the mirror calls that row "Scarf colour". The Knott women keep their bare crown but in Tight coils, Cornrows and Headscarf: "the bald crown for most hairstyles is fine as it stands currently, with a few options that cover the whole head". *Not recommended:* breast size, which would hardly show, and every painted outfit would have to be fitted again. A slimmer or sturdier build for everybody could be tried later.

**Nothing worn in the hair may get in the way of a hood or a hat.** The creator, 24 December, to the session that made them: "need to be careful with some of these accessories that they don't impact hoods or other hats/helmets/headgear in the future." Every ornament goes away whole while something is on the head, and all hair draws in to 13 mm or less. Tests hold both. Whoever makes the first hat calls `Face.tuck(skeleton, true)`, keeps it true while a hood or a hat is on (`raise_hood` in traveler.gd knows only the hood), makes a second tuck shape so that hair below the rim isn't ragged at the nape, and tries the Frosk women's crowns under it.

**For the beard session.** [Where a beard may take root](art/looks/faces/README.md) names ten places in the picture layout that all the new heads share. The chest is whole under a beard of any length.

**Each new session makes one face and has it looked at before the other four.** A fault in the builder goes to the lead, so that nobody works from a builder of their own.

**What the creator thinks of the painted faces,** 24 December: "they're detailed, but yes - editing them made them poor. Lets see how the new method with the new face dev does." So don't cut or patch the painted heads any further. New faces are built from anatomy, as the first three men were, and aim for the painting's detail. One of each body's five is the painted person made again.

**The painted faces are out of the mirror, in 0.60.2.** The creator, 24 December, having seen the new ones: "the new face models are so good that the painted ones are definitely out of place. lets remove the painted ones from the character creator." And of everybody else: "replaces every NPC with a new model that it gets to customize and choose how they look". That is the NPC builder's work, on `claude/looks-npcs`. Once it is joined nothing draws a painted head but the Frosk's hands and feet, and the code for hair on painted heads (`Hair.wear` on a bald figure, `has_chin`, the dyeing of painted hair and beard) can go, with its files.

**Built since:** new faces arrive in one of the shared hairstyles, not in hair of their own, which halves what each one weighs. Stubble is a layer of its own, so that a beard can replace it. The first three Human men still have their own hair until the lead remakes them.

**Hair in the mirror.** On the night of 24 December the creator left it to the coordinating session whether hair should go into Plash's mirror at once or wait. It went in that night, made by the hair session on top of the new faces.

## Tools

`tools/looks/shot.sh` renders any figure close up from a list of jobs. `masks.py` writes the look pictures from hairlines and eyes traced in `heads.py`, `patterns.py` draws the coats and markings, and `straighten.py` levelled the Halflings. `faces.py`, `hair.py`, `maps.py` and `probe.py` are the throwaway studies behind the picture above. `game/tests/guise_views.gd` takes pictures of the mirror and of everybody on deck. `bpy` 5.3.1, `trimesh`, SciPy, NumPy and Pillow come from pip. Godot 4.7.2 comes from its GitHub release.

## Small flaws, known

- Dwarf man: his beard's colour runs onto the cloak at one shoulder, as his painted beard does.
- Dwarf woman, one loose strand, and Halfling man, some curls by the jaw: they take the skin's colour.
- Elf woman, the braid at her neck, and Human woman, a patch on the bun: they stay partly as painted.
- Halfling woman: her painted kerchief takes the hair's colour.
- Dwarf man, new faces: close up, a dark speck shows at the corners of some mouths, as on other new faces.
- Frosk: hands and feet are still the painted ones, in the new skin.

Those in the hair go when the new hairstyles replace it.
