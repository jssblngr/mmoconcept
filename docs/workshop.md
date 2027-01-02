# The world workshop · building tiles in Godot

Since 0.38c the whole world is built in the Godot editor without code: the west region, 19 × 19 tiles of grey box around the coastal town of Tallowquay. This page walks through finding a tile, opening it, placing props and the grey building blocks, painting ground, placing dens, residents, regions, the font and the arrival point, adding a tile at the edge and playing it. The old code-built Kettlewick map is gone.

![The west region with its tile grid, tile names and named regions](art/west-overview.png)

*The overview: every tile's name in yellow, named regions in white, residents blue, dens red, the font cyan. North is up. Redraw it after big changes with `sh tools/west.sh --overview` (see [below](#the-overview-picture)).*

## How the world is cut up

The world is a grid of **tiles**, each 64 × 64 m. A tile's name is its place on the grid: `4_9.tscn` is the tile 4 east and 9 north of the south-west corner. The region runs from `0_0` (south-west, open sea) to `18_18` (north-east, cliff and forest), so it is 1,216 m square. In metres, the tile `x_y` starts `x × 64` east and `y × 64` north: F3 in the game shows the same numbers, so divide by 64 and round down to find the tile you are standing on. Key tiles:

| Tile | What is there |
| --- | --- |
| 4_9 | Brassring, the town square, with the font at 300 east, 608 north, Sella beside it and most teachers |
| 3_9, 2_9, 2_8 | The Netting: Tallowquay harbour, the quay, the pier and the jetty |
| 4_10, 5_10 | Bellward: temple yard, bell tower, a grid of lanes |
| 4_8, 5_8 | Threadmarket: the market place and drill yard |
| 6_9 | Kilnside: the malt yard (rats), the town wall and the East Gate |
| about 3_11 to 9_16 | Ryebarrow farms (north), granary rats in 4_13 |
| about 7_7 to 9_10 | Lowfold paddocks (east) |
| about 3_1 to 9_6 | Sorrelmead walled fields (south) |
| about 10_10 to 13_16 | The Highsward, the dry northern half of the east field |
| about 10_2 to 13_8 | The Reedsward, the wet southern half |
| 14_9 | Tollboard Bridge over the Wend, on the East Road |
| 14_4 | Shingle Ford |
| 14_12 | Heron Steps, stepping stones behind a thorn bank |
| 15 to 17 east | Gloamholt forest; Iri's clearing in 15_10 |
| 2_15 | The north-shore lagoon, kept empty for the first shared encounter (0.40) |

Each tile is three files in `game/world/tiles`:

| File | What it holds | Edit it with |
| --- | --- | --- |
| `4_9.tscn` | Props (buildings, rocks, trees, walls, bridges) and markers (dens, residents, regions, the font, arrival) | Godot |
| `4_9_ground.png` | What the ground is: grass, earth, cobbles, sand, water, cliff | Any paint app |
| `4_9_height.png` | How high the ground is: black is low, white is 4 m higher | Any paint app |

When you press F5, the game writes a fourth file, `game/world/baked/4_9.json`. That is what the server reads. Don't edit it; commit it with the tile.

### The overview picture

[docs/art/west-overview.png](art/west-overview.png) is how you find which tile to open: look up the place, read the yellow name in its square, open that file. It is drawn from the committed tiles and bakes, not by hand. After moving many things, redraw it from the repository folder with `sh tools/west.sh --overview` (it runs `tools/west/overview.gd` headless and takes a few seconds).

## 1. Open a tile

1. In Godot's **FileSystem** dock (bottom left), open `world` › `tiles` and double-click `4_9.tscn` (the town square).
2. The 3D view shows the tile's ground, its neighbours dimmed, and a yellow frame with the tile's name. North is up when you look from above (**Top view**: press 7 on the number pad, or the **Perspective** menu at the top left of the view › Top View).
3. Coloured posts are markers: red for dens, blue for residents, yellow for regions, green for the arrival point, and the font's own mosaic. Red rings on the ground show where a prop blocks walking. Orange rings are footprints you drew yourself.

## 2. Move and add props

- **Move a rock.** Click it in the view and drag the arrows, or change **Position** under **Transform** in the **Inspector** on the right. Only east and north matter for walking; height only matters for looks.
- **Add a tree.** In FileSystem open `props` › `trees` and drag `pine.tscn` into the view. It blocks walking at once; there is nothing else to set. If it floats or sinks, select it and press Page Down (**Snap Object to Floor**).
- **Turn and size.** Use the rotate tool (E) and the scale tool (R). The footprint turns and grows with the prop.
- **A wall.** Drag `props/walls/drystone.tscn` in, then set **Length** in the Inspector. Its row of blocking circles follows the length.
- **A signpost (0.55).** Drag `props/village/fingerpost.tscn` in and fill in **Arms** in the Inspector, one line each: a place from names.json, the way the road leaves in degrees clockwise from north, and the minutes to run there, for example `ryebarrow 29 2`. Write `shut` for the minutes if nobody can get there. `python3 tools/penobay/signs.py --write` works all of them out from the roads, but it also puts back any you moved by hand. `tests/signs.gd` checks that every arm leads where it says.
- **Something you can walk through.** Tick **Walk Through** in the Inspector, for this one copy only.
- **Your own footprint.** If the red rings are wrong, drag `world/markers/footprint.tscn` onto the prop in the **Scene** dock so it becomes the prop's child, move it and set its **Radius**. Once a prop has its own footprints, the red rings go away and only yours count. A footprint on its own, not under a prop, is an invisible blocker.
- **Keep props inside the 64 m square.** A prop past the edge is reported when you press F5. Put it in the neighbouring tile instead.

The props on the shelf are in `game/props` by kind: `rocks`, `trees`, `ruins`, `walls` and `grey`, and since 0.40.1 the Poly Haven `wood`, `plants` and `goods` with more `rocks` ([props](props.md)). To see them all side by side, open `props/_shelf.tscn` and press F6. Every prop is listed in `game/props/props.json` with its footprint, triangle count, source and licence. The game fills that file in; if you add a new prop yourself, write where it came from in `source` and its licence in `licence`. [Prop list format](data-files.md#props).

### The grey building blocks

`game/props/grey` holds the plain blocks the west region is built from. They are drawn by the game (no model files), so they cost almost nothing and you can resize them freely in the Inspector: **Width** along the red arrow, **Depth** along the blue arrow, **Height** up, and **Shade** for a slightly different grey so a street of identical houses still reads as separate buildings. The footprint follows the size.

| Block | Default size (m) | Blocks walking |
| --- | --- | --- |
| `house_small`, `house_medium`, `house_large` | 6 × 5, 8 × 6, 11 × 8 | yes, the whole outline |
| `hall` | 18 × 10 | yes |
| `tower` | 5 × 5, 14 high | yes |
| `shed` | 10 × 5 | yes |
| `wall`, `hedge`, `fence` | a row; set **Width** for the length | yes, a row of circles |
| `stall` | a market stall | yes, one circle |
| `standing_stone` | a single stone | yes |
| `crops`, `reeds` | a strip of field or reeds | no, walk through |
| `grove` | a clump of a dozen trees | yes, each trunk |
| `bridge`, `pier`, `log`, `stepping_stones` | a deck over water; set **Length** and **Width** | no: the water under the deck becomes walkable, the water either side still blocks, so the edges act as rails. A pier also has **Above** (how high its boards stand over the beach), a **Gangway** down to the sand at the blue arrow's end, **Posts**, **Ropes** and a **Ladder** |

A bridge only works over painted water and must sit inside one tile. Travellers and creatures stand on its planks (the bake records the deck's height). Walls and hedges are rows of circles: walking into one nearly head-on stops you, at a glancing angle you slide along it.

## 3. Paint the ground

1. Open `game/world/tiles/4_9_ground.png` in a paint app that saves PNG without changing its size: Pinta and GIMP are free on the Mac. Zoom in a lot; the picture is 128 × 128 pixels.
2. Pick colours from `game/world/ground-colours.png` with the eyedropper:

| Colour | Ground | Walk? |
| --- | --- | --- |
| Green (90, 140, 50) | Grass | Yes |
| Brown (140, 95, 55) | Earth | Yes |
| Grey (160, 160, 160) | Cobbles | Yes |
| Pale yellow (230, 210, 140) | Sand | Yes |
| Blue (40, 80, 200) | Water | No, and it sits a little lower |
| Dark grey (60, 55, 50) | Cliff | No, and it sits a little higher |

3. One pixel is half a metre. The top of the picture is north. A path one pixel wide is half a metre; three or four pixels is a comfortable path.
4. Close colours count as the nearest one, so a soft brush is fine. Transparent pixels count as grass.
5. Save. Godot's view updates within a second.

**Height.** `4_9_height.png` works the same way in grey: black is the lowest ground, white is 4 m higher. Keep it gentle: a slope from black to white over 20 pixels (10 m) is already steep. Since 0.41 slopes change walking speed: uphill is slower, downhill a little faster ([how much](decisions.md#041--verticality)). Where tiles meet, the game averages the edge so there is never a step.

**Water that moves (0.45).** New painted water is a still pond at first. To give a changed coast its surf and tide, or a changed river bank its current, run `python3 tools/penobay/water.py` from the project folder (it needs Pillow, numpy and scipy) and commit `game/world/water.png`. A new river also needs a line in `RIVERS` at the top of that file, saying where it rises and leaves.

**Hills and valleys.** The tile's own height picture is for small things (a bank, a hollow, a mound). Big shapes live in one picture for the whole region, `game/world/relief.png`: 304 × 304 pixels, one pixel for every 4 m, top = north, black is the sea (0 m) and white is 64 m. Its height is added to every tile's own. It was drawn by `sh tools/west.sh --relief` ([preview](art/relief.jpg)). You can paint it in a paint app in plain grey (it is read as grey ÷ 255 × 64 m, so one grey step is 0.25 m), then press F5; every tile re-bakes, which takes under a minute. **Two cautions:** rocks, houses and residents do not follow a hand-painted change yet (they keep their old height and will float or sink; ask for the re-seat step if you start painting), and running the tool again paints over hand work.

**Stairs.** `game/props/grey/stair.tscn` is a straight flight you can walk up: set **Length**, **Width** and **Rise** in the Inspector. The low end is at the blue arrow's end; turn the prop to aim it. Railings on either side are on by default, and the ends can be closed too. Place it so its foot sits on the ground (or on a landing: a plain platform block) and keep it inside one tile. The Lookout tower in tile `12_12` is three flights and two landings round a block, if you want something to copy.

**Why half a metre.** A traveller is about half a metre wide, so a pixel is the smallest thing that matters for walking. A whole tile fits on screen at a comfortable zoom in any paint app, and the files stay tiny (about 1 KB). Finer ground would mean four times the painting for edges nobody can see from the game's camera.

**A new picture.** Copy `blank_ground.png` (all grass) and `blank_height.png` (all flat) and rename them for your tile. A tile without pictures is flat grass.

## 4. Dens, residents, regions, ways, the font and the arrival point

Drag a marker from `game/world/markers` into the tile, then choose in the Inspector. Rename the node in the Scene dock to something you'll recognise: the name appears in messages.

| Marker | Inspector | What it does |
| --- | --- | --- |
| `den.tscn` (red) | **Creature** (a kind from `data/creatures.json`), **Count** 1–12, **Variant** (since 0.39) | That many creatures live here and come back here after they fall, behaving by their kind's habit. **Variant** blank: each creature rolls the kind's usual mix. One variant id, such as `jack_hare`: only that one. A mix such as `field_hare: 6, jack_hare: 1`: mostly field hares, rarely a jack. Each creature rolls again every time it comes back, the same way on every computer. The marker's label shows the first variant's name. |
| `resident.tscn` (blue) | **Resident** from `data/residents.json` | That resident stands here instead of their old place and can be talked to. A resident stands in one place only. |
| `region.tscn` (yellow) | **Region** from `data/names.json` | Names the area for rescue, fall and bearing messages. Every point on the tiles takes the nearest region marker, so a large area has several markers with the same region. At least one is needed. **Next region** on the development panel visits one marker per region. |
| `font.tscn` | none | The font: where travellers rest, are healed by Sella and return when they depart. Keep exactly one; it is in 4_9. |
| `arrival.tscn` (green) | none | Where fresh and returning travellers appear. Keep exactly one, within 2.5 m of the font. |
| `way.tscn` (violet, since 0.40) | **Site** (blank for a Pathfinding way), **Rank**, **Length**, **Width** | A concealed way: a strip along the marker's red arrow that only a traveller with at least that much Pathfinding can walk, even over water. Everyone else and every creature stops at its edge. Both ends must be on ground anyone can stand on. With a **Site** (such as `lagoon`) it is instead opened for everyone by that shared discovery, and the start of the arrow is the shore end: anyone may always walk back that way. Adding a way needs no code. |
| `seam.tscn` (dark violet, since 0.49) | **To** (the name of the marker it leads to), **Width** | A doorway to somewhere else, such as the floor below. Whoever walks over the line along the arrow comes out at the other marker, still walking, and by turning round comes back. Make two, name each in the other’s **To**, give them the same width and point both arrows *out* of the place they stand in. Dig the tunnel on for eight metres past each line. No creature crosses. The bake says so if a pair doesn’t match. |
| `target.tscn` (since 0.57) | none | A straw target on legs, seen in play as it looks here. Its painted face looks along the marker's front, so turn it toward where people will stand. A bow reaches 9 m at most. Walkers go round it. Any arrow that would come within half a metre of its middle hits it, and the aiming ring lies round its feet. Adding one needs no code. |
| `site.tscn` (since 0.40) | **Site**, **Part** | A part of a shared discovery. The lagoon uses `stone` (stand on it to press it; two of them), `spring` and `centre` (where the water's response is drawn). The lighthouse uses `glass` (0.62): the middle of the tower. A new kind of discovery needs code. |

**Underground (0.49).** Tiles in column 64 and beyond lie under the ground. There, bare rock on the ground picture is solid earth, everything else is open floor, and the game builds the walls and the ceiling’s edge itself from the picture. The sky, the sea and the distant view are off. The hive’s tiles are written by `tools/penobay/build_hive.py`. Running it again **replaces any change made to them by hand**, so either move things in the script or stop running it.

A new region needs its words first: add a line under `"regions"` in `game/data/names.json`, for example `"mill": "by the old mill"`, then choose `mill` in the Inspector. A new resident needs an entry in `data/residents.json`; one placed by a marker doesn't need a `place`. [Editing data files](data-files.md).

## 5. Play it

1. Press **F5**. Godot saves your tiles, the game bakes the ones that changed (under a second) and starts.
2. You start where your solo save left you, or at the font. On the development panel (**Shift+F12**), **Go to a place…** opens a [list of landmarks](data-files.md#the-landmark-list); click one to go there. **Next region** jumps to the next named region (one marker per region, nearest the font first). Both work in solo play only and are never sent to a server.
3. Walk into the building you moved: it should stop you. Find your den: its creatures appear near it within a moment.

To start straight at a region, add `--at=netting` (or any region id from `data/names.json`, such as `wend` or `gloamholt`) to **Project › Project Settings › Editor › Run › Main Run Args** (tick **Advanced Settings** to see it). Remove it to start at your save again.

![Brassring, the square, with the font, Sella and Orris](art/west-town-centre.jpg)

## 6. Add a tile at the edge

The region's edge is closed by sea in the west, cliffs in the north and south and a cliff band under the forest in the east. To grow it, for example a 20th column east of the forest:

1. In FileSystem, right-click `18_9.tscn` › **Duplicate…** and name it `19_9.tscn`. Do the same for its two pictures (`19_9_ground.png`, `19_9_height.png`). Tiles only join up when they touch along an edge.
2. Open `19_9.tscn`, delete the props you don't want.
3. Open the ground pictures of **both** `18_9` and `19_9` and paint an opening through the cliff band where they meet, or players will never reach the new tile. Keep cliff or water along the new outer edge: past the last tile there is nothing, and the edge would otherwise stop players like an invisible wall in open grass.
4. Press F5. The yellow frame shows the new tile's name and its neighbours' ground. Walk in.
5. Redraw the overview (`sh tools/west.sh --overview`) and commit the tiles, pictures, bakes and overview together.

Negative numbers work too (`-1_9.tscn` is west of `0_9`), but the west is sea.

To remove a tile, delete its three files. The game deletes its baked file on the next F5. A traveller saved on a removed tile wakes at the font.

### How the region was first drawn

The first version of every tile was drawn by a script, `tools/west/generate.gd`, from a written plan (the roads, quarters, river course and field shapes are described at its top). It is kept so the plan can be read; it is not how the world is edited. It **never overwrites a tile that exists** unless run with `--force`, so it cannot destroy your edits by accident: `sh tools/west.sh` redraws only missing tiles. The committed tiles are the source of truth.

## When something is wrong

The world won't start while a tile has a mistake. Instead you see a page listing each problem, with the tile file and the marker or prop by name, for example:

- `world/tiles/4_13.tscn, den "GranaryRats": creature "ratt" is not in data/creatures.json. Did you mean "rat"?`
- `world/tiles/9_8.tscn, prop "Rock2" is outside the tile (66.0 m east, 20.0 m north of its south-west corner). Move it back inside the 64 m square, or cut it and paste it into the neighbouring tile.`
- `world/tiles/4_9_ground.png is 256 × 256 pixels. It must be 128 × 128 (one pixel is half a metre). Start from world/tiles/blank_ground.png.`
- `world/tiles/11_6.tscn, den "Frogs" stands on water or cliff. Move it onto open ground.`
- `world/tiles: there are 2 arrival markers ("Arrival" in world/tiles/4_9.tscn, "Arrival" in world/tiles/9_9.tscn). Keep one.`

Fix it, save and press F5 again. Godot's **Debugger** panel (Errors tab) at the bottom shows the same lines.

## Don't touch

- `game/world/baked/*.json`: written by the game. Commit them with your tile; the tests fail if they are out of date.
- In `props/props.json`, anything except `source` and `licence`.
- The tile's top node: don't move, turn or rename it, and don't change its script. Everything inside it is yours.
- Nodes whose names start with `_` (they are the editor's preview and aren't saved).
- The names of tile files, unless you mean to move the tile on the grid.
- The `game/world/*.gd` scripts and `ground.gdshader`.

## Committing

GitHub Desktop shows the tile, its pictures and its baked file as changed. Commit them together. If a test reports a baked file as out of date, press F5 once in Godot (or run `godot --headless -s world/rebake.gd` in `game`) and commit again.

## How it works, briefly

The tile scene is only for you and the game's drawing. The bake turns each tile into plain data: blocking circles from props and residents (in metres, including the traveller's own width), ground kinds, heights every metre, deck heights for bridges and piers, dens, residents, regions, concealed ways and discovery parts (since 0.40), the font and the arrival point. The game, every client and the server read that data and run the same movement, combat, healing, pursuit and leash code the old map used. F5 bakes only tiles whose scene, pictures, props or neighbours changed, and writes a file only if its text changed, so a start with nothing changed takes about a second and Git shows no changes. The client draws tiles within about 70 m and frees them beyond about 135 m, more than the camera can see at its widest zoom. The server never opens the scenes. Players and the server must have the same tiles: a mismatch is refused with a message to get the matching download. More in [technical architecture](technical-architecture.md#038b--the-world-workshop).

## Walk-in buildings

The tavern beside Orris in Pebblewick is the first working example. Compare the [approach](art/penobay/tavern_porch.jpg) and the [room](art/penobay/tavern_room.jpg). The whole room fits inside the existing footprint. From inside, the street is hidden but for a few steps at each door ([Indoors](#indoors)). Orris keeps his place outside so new arrivals can still find work.

- **Movement.** [The tavern script](../game/world/pieces/tavern.gd) supplies a level platform and rows of blockers in the prop’s local coordinates. They bake into the tile with its scale and rotation. Keep the aisle and the openings free. Normal steering, collision, saving, prediction and server movement work on the same ground. There is no room transition or extra interaction key.
- **View.** [Both buildings](../game/world/pieces/walk_in.gd) use the local camera’s focus. The tavern opens on either porch. A second check holds it open while the roof would hide the traveller behind it. A wider exit margin keeps the cutaway steady near the threshold. [The shader](../game/world/pieces/cutaway.gdshader) clips the exterior down over a fifth of a second. The interior is built once per loaded tile on first use, batched into a single mesh, and hidden again on exit. The server has no door state to synchronize.

### Books and beds

- **A book anywhere.** Drop `props/goods/reading_stand.tscn` on a tile and choose its **Book** in the Inspector. The list is [books.json](../game/data/books.json). Then bake.
- **One that somebody put down.** `props/goods/left_book.tscn` is the same without the stand, shut, and looks like what it is: boards, a sewn copy or folded sheets. It goes on a table, a crate or the ground, and nobody walks into it. Upstairs, set its **Storey**. Each of the seventeen lies in one place ([left_books.py](../tools/penobay/left_books.py)). Moving one changes the tile check, so host and players need the same version again. `tests/books.gd` says whether it can still be reached and read.
- **Somebody on a bench, in a chair or in bed.** Give them a spot in [routines.json](../game/data/routines.json) with a second point to look at, and `"bench"`, `"chair"` or `"bed"` after it. A bench is about 36 cm high and a chair 45. For a bed the spot is the floor at its foot, and the second point lies straight on from there, away from the pillow. `"still"` is for somebody who stands and doesn't turn round for anyone.

### Indoors

A walk-in house that fills in `doors` before it calls `prepare()` hides the street from whoever is inside. So far that is the [tavern](../game/world/pieces/tavern.gd), the [mayor's house](../game/world/pieces/mayors_house.gd), and since 0.125 the [school](../game/world/pieces/schoolhouse.gd) and its [bunkhouse](../game/world/pieces/bunkhouse.gd). Each door is a pair of points, its two ends, in the prop's own metres. Everything else is worked out in [walk_in.gd](../game/world/pieces/walk_in.gd), on the player's machine only.

- **How far in.** `amount` runs from 0 to 1 with the distance through the nearest door (`NEAR_DOOR`). Opening the roof for someone behind the house does not count. The stream keeps the house as `stream.house`, and `stream.hides(place)` says whether someone standing there is out of sight.
- **The dark** is [house_curtain.gdshader](../game/world/pieces/house_curtain.gdshader), drawn last over the whole view as the cave's is. `STREET` is how much shows round a door.
- **The light.** [roofing.gdshader](../game/world/pieces/roofing.gdshader) draws the closed house into the sun's shadow and nowhere else, leaving out whatever stands between the sun and a window or door. The windows are the `panes` listed for the prop in [lamps.gd](../game/lamps.gd), the same ones that glow at night. [shafts.gdshader](../game/world/pieces/shafts.gdshader) adds the faint beams.
- **The room's own light.** `ROOFED` in [daylight.gd](../game/daylight.gd) is how much of the sky's fill is left indoors. Lights listed as `within` in lamps.gd burn only for someone inside.
- **Floors.** In a house with several ([stacked.gd](../game/world/pieces/stacked.gd)) the doors count on the ground floor only (`ajar()`), each floor is lit by the windows between its own floor and the next (`band()`), and a cellar by none. Half way up a stair, where the rooms change over, all but the traveller is dark (`dip()`).
- **What stands outside** is put away once the dark is whole (`clear_view()`), so that no tree stands against it, and comes back as soon as it begins to lift. Lamps in the street are left out as well.
- **For another house:** list its doors and panes. A door has to be in a wall that faces the prop's ±z. Set `low`, `lintel`, `bar` and `thick` if its walls are not built like the tavern's. The shaders take up to 28 windows on a floor and 4 doors.
- **A round house** ([lighthouse.gd](../game/world/pieces/lighthouse.gd)) gives the curtain a `ring` in place of walls, has no roof to throw shadows, and opens on its gallery.
- **The ship** ([ship.gd](../game/voyage/ship.gd) `shut_in()`) uses the same three shaders with the line of her hull in place of walls. `shut()` says how far the sea is hidden, by floor and height.

Run `tests/indoors.gd` and `tests/voyage.gd`, and look with `tests/indoors_views.gd` (`at=mayor`) and `tests/voyage_views.gd`.

### Under a roof

Neither rain nor snow comes where [roofs.gd](../game/world/roofs.gd) says there is a roof. It lists, for each prop, one or more boxes in the prop's own metres: `[x, z, half width, half length, top]`. Inside a box and below its top it is dry.

- **For a new prop with a roof,** add a line there and rebake (F5). Turning and scaling the prop on a tile is taken care of.
- **Keep the top just under the roof itself,** or the roof loses its own snow. A slope takes two or three boxes, lower toward the eaves.
- **If you forget,** `tests/roofs.gd` fails with the prop's name and how many square metres can be stood in. If it is only an eave, a gateway or the crown of a tree, name it in `OPEN` instead.
- A cave works its own out from what is dug (`dry_boxes()` in [cave.gd](../game/world/pieces/cave.gd)).
- A tile can hold 24 boxes (`MOST`). The fullest has 17.

Look with `tests/weather_views.gd`, or `tests/indoors_views.gd` with `sky=winter,storm,30`.

### Stacked floors

The [mayor’s house](../game/world/pieces/mayors_house.gd) has three rooms occupying the same 12 × 14 m footprint. Stand at East 1424, North 3982 on each and press **F3**. The cellar is floor −1 at 0.72 m, the hall is floor 0 at 3.92 m and the study is floor 1 at 7.12 m.

To author another building, extend [stacked.gd](../game/world/pieces/stacked.gd). Keep the prop north-facing at unit scale inside one tile. Set the origin at the street entrance height. Use `automatic()` for the shared perimeter, with the door on the south side. Supply `floor_plan()` with the half extents, bottom and top floors, vertical spacing, stairs and walls. All coordinates in this plan are east and north relative to the building centre. The mesh uses negative Z for north.

- Each stair gives the lower floor, foot east/north, head east/north and width. It connects that floor to the next one up. Leave landing space at the ends. [FloorPlan](../game/world/floor_plan.gd) generates the side rails and closes the wrong end on each level.
- Each wall gives its floor, both endpoints and a radius. Include furniture. Keep stairwells on the same floor clear of each other and other walls.
- Call `prepare_levels()` with the half extents, roof height and spacing. Draw each floor with `build_level(level)`, including the flights meeting it and holes for downward stairs. The client caches each mesh on first use. The terrain shader opens a view into the cellar. Each tile supports one active ground cutaway at a time.

After changes, rebake and run `tests/tavern.gd` and `tests/mayors_house.gd` in isolated storage. Check the doors, rails and stairs from both directions.
