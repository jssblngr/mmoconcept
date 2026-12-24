# Looks · how a traveller is made their own

**Creator direction, 24 December.** The barber aboard the Marigold lets you choose. Skin colour, hair style, hair colour, and beard and its colour for men. Thoom may have odd skin colours. Fen have a wide range of furs and different fur patterns, and Thoom something of their own. Five faces for every people and sex, and 5 to 10 hairstyles from short to long. Dwarves have extra long beards nobody else can match. Male Thoom heads a bit smaller, both Fen heads larger.

**Agreed order.** 1. Colours, patterns, markings, head sizes and the barber's mirror. 2. Hair and crests. 3. Beards. 4. Faces, if the trial of new ones is good enough. Then a barber ashore.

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
| face | Which face. 0 is the painted one |
| skin | Skin colour, or a Fen's coat colours |
| hair | Hairstyle, or a Thoom's crest |
| tone | Hair or crest colour |
| beard | Beard style |
| beard_tone | Beard colour. 0 follows the hair |
| pattern | A Fen's coat pattern, a Thoom's markings |
| eyes | Eye colour |
| mark | Freckles, scars, age. Not used yet |

**Files.** Everything is beside the figure it belongs to in `game/art/painted`, named from the body: `<body>_mask.png` red for the cloak, green for hair or crest, blue for skin or fur. Hairstyles go in `game/art/painted/hair`, faces in `game/art/painted/faces`.

**Who owns what while three sessions work.**

| Session | Owns |
| --- | --- |
| Colours, patterns, head sizes, mirror | `game/guise.gd`, `game/data/guises.json`, the painted shader and masks, wardrobe, archive, protocol, server, voyage |
| Hair and crests | `game/hair.gd`, `game/art/painted/hair`, `tools/looks/hair*` |
| Faces trial | `game/art/painted/faces`, `tools/looks/face*` |

## Tools

`tools/looks/shot.sh` renders any figure close up from a list of jobs. The other scripts there are the throwaway studies behind the picture above. `bpy` 5.3.1, `trimesh`, SciPy, NumPy and Pillow come from pip. Godot 4.7.2 comes from its GitHub release.
