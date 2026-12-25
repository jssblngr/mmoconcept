# Astra body study

Branch `astra/bodies` starts at `43847102`. The ten bodies with removable layers are Alder, Dwarves, Halflings, Knott and Humans. Their heads, hands, worn outfits, skeletons and animation clips come from that commit. The Minou and Frosk have no separate underbody in this build.

[Original and revised fronts](art/clothing/astra-fronts.jpg) · [Five views of each body](art/clothing/astra-bodies.jpg) · [Motion and customisation](art/clothing/astra-motion.jpg)

The pictures use the live traveller in Godot 4.7.2. On the five-view sheet each row shows the front, side, back, trousers alone and shirt alone. The pairs from top to bottom are Alder, Dwarf, Halfling, Knott and Human, male first in each pair. Each body fills its own frame. Height in the world still comes from `game/painted.gd`.

## How the fit works

[under_fit.py](../tools/looks/under_fit.py) fits the surface to the shoulder, hip, knee and ankle landmarks of each build. Separate curves set the width of the pelvis, waist and ribs. The arm and leg sections follow the joints on each side. The generator bakes soft shadows and fabric detail into the existing colour, relief and tint maps. The extra work happens when making the assets.

[under.py](../tools/looks/under.py) keeps the original hand boundaries and fits each neck to five faces. The Halflings use continuous legs and broad bare feet in the removable layer. Fully dressed travellers keep the original mesh. [under.gd](../game/under.gd) tucks the linen under the shirt and the calves inside the measured boot openings. It compensates for the difference between the head and clothing rigs at the exposed collar. A face swap restores the outfit mesh, so it must also restore the current garment cuts. These fits are cached per body, visible face and clothing state.

The body source is the project's [pinned MakeHuman anatomy](../tools/makehuman.py), CC0 1.0 at `a8bc2d54ff0ac92e78ff71431b1023eda42bf482`. See [source notes](traveler.md). No additional third-party art is included.

## Checks and limits

The ten meshes have 12,017 to 12,203 triangles each. Their joints and inverse bind matrices match `43847102`. Godot on Linux passed the clothing, guise, hair and character studio suites and the 400 combinations below. The clothing suite logged the same resource leak messages at exit on the starting commit and this branch.

The reference paintings leave more room to change the silhouettes than these rigs do. The original hands, head sizes and joint positions constrain the proportions, particularly on the short builds. Close views can still show the wrist and neck joins and the original uneven tunic hems. The Mac playtest is still open.

## Reproduce

From the repository root with Python, NumPy, SciPy, OpenCV and Pillow, run the first two lines only to regenerate the committed assets. A normal checkout can start at the import.

```sh
python3 tools/makehuman.py /tmp/makehuman
OPENBLAS_NUM_THREADS=1 python3 tools/looks/under.py /tmp/makehuman
godot --headless --path game --import
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --path game -s tests/clothes.gd
XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --path game -s ../tools/looks/under_check.gd
godot --path game --audio-driver Dummy --rendering-driver opengl3 -s ../tools/looks/under_board.gd -- /tmp/bodies.png
```

The last line needs a display. On Linux without one, prefix it with `xvfb-run -a`. Append body IDs such as `elf_m dwarf_f` to capture a subset. The extra test switches faces with the shirt off and checks all eight shirt, trouser and boot combinations for each face, with custom skin, hair and beard choices. It checks which geometry and colours are active. It cannot judge intersections.

For a playtest, select the wearable outfit with **Shift+G** if necessary. Open **C**, remove the shirt, trousers and boots, and switch faces at the mirror. Check the wrist and neck during a swing, run with boots and trousers, then restore the shirt alone and turn around. Compare in the mirror and from the normal play camera.
