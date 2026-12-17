# The world workshop · building tiles in Godot

Since 0.38b, part of the world is built in the Godot editor without code. This page walks through opening a tile, placing props, painting ground, placing dens, residents, regions and the arrival point, adding a tile and playing it. The old Kettlewick map is still code and keeps working while you build.

![The test valley at the arrival marker, widest zoom](art/workshop-arrival.jpg)

*The test valley (tile 8_8) as the game draws it: cobbled path, Wenna the warden, the pond and the arch beyond. Linux software render, 1280 × 720.*

## How the world is cut up

The workshop world is a grid of **tiles**, each 64 × 64 m. A tile's name is its place on the grid: `8_8.tscn` is the 8th tile east and the 8th tile north. The examples are 8_8 (the test valley), 9_8 (east of it), 8_9 (north of it) and 9_9 (north-east). Their corner is at 512 m east and 512 m north, well away from the old map.

Each tile is three files in `game/world/tiles`:

| File | What it holds | Edit it with |
| --- | --- | --- |
| `8_8.tscn` | Props (rocks, trees, walls, the arch) and markers (dens, residents, regions, arrival) | Godot |
| `8_8_ground.png` | What the ground is: grass, earth, cobbles, sand, water, cliff | Any paint app |
| `8_8_height.png` | How high the ground is: black is low, white is 4 m higher | Any paint app |

When you press F5, the game writes a fourth file, `game/world/baked/8_8.json`. That is what the server reads. Don't edit it; commit it with the tile.

## 1. Open a tile

1. In Godot's **FileSystem** dock (bottom left), open `world` › `tiles` and double-click `8_8.tscn`.
2. The 3D view shows the tile's ground, its neighbours dimmed, and a yellow frame with the tile's name. North is up when you look from above (**Top view**: press 7 on the number pad, or the **Perspective** menu at the top left of the view › Top View).
3. Coloured posts are markers: red for dens, blue for residents, yellow for regions, green for the arrival point. Red rings on the ground show where a prop blocks walking. Orange rings are footprints you drew yourself.

## 2. Move and add props

- **Move a rock.** Click it in the view and drag the arrows, or change **Position** under **Transform** in the **Inspector** on the right. Only east and north matter for walking; height only matters for looks.
- **Add a tree.** In FileSystem open `props` › `trees` and drag `pine.tscn` into the view. It blocks walking at once; there is nothing else to set. If it floats or sinks, select it and press Page Down (**Snap Object to Floor**).
- **Turn and size.** Use the rotate tool (E) and the scale tool (R). The footprint turns and grows with the prop.
- **A wall.** Drag `props/walls/drystone.tscn` in, then set **Length** in the Inspector. Its row of blocking circles follows the length.
- **Something you can walk through.** Tick **Walk Through** in the Inspector, for this one copy only.
- **Your own footprint.** If the red rings are wrong, drag `world/markers/footprint.tscn` onto the prop in the **Scene** dock so it becomes the prop's child, move it and set its **Radius**. Once a prop has its own footprints, the red rings go away and only yours count. A footprint on its own, not under a prop, is an invisible blocker.
- **Keep props inside the 64 m square.** A prop past the edge is reported when you press F5. Put it in the neighbouring tile instead.

The props on the shelf are in `game/props` by kind: `rocks`, `trees`, `ruins`, `walls`. Every prop is listed in `game/props/props.json` with its footprint, triangle count, source and licence. The game fills that file in; if you add a new prop yourself, write where it came from in `source` and its licence in `licence`. [Prop list format](data-files.md#props).

## 3. Paint the ground

1. Open `game/world/tiles/8_8_ground.png` in a paint app that saves PNG without changing its size: Pinta and GIMP are free on the Mac. Zoom in a lot; the picture is 128 × 128 pixels.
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

**Height.** `8_8_height.png` works the same way in grey: black is the lowest ground, white is 4 m higher. Keep it gentle: a slope from black to white over 20 pixels (10 m) is already steep. Height is shown and used for drawing; walking speed doesn't change on slopes. Where tiles meet, the game averages the edge so there is never a step.

**Why half a metre.** A traveller is about half a metre wide, so a pixel is the smallest thing that matters for walking. A whole tile fits on screen at a comfortable zoom in any paint app, and the files stay tiny (about 1 KB). Finer ground would mean four times the painting for edges nobody can see from the game's camera.

**A new picture.** Copy `blank_ground.png` (all grass) and `blank_height.png` (all flat) and rename them for your tile. A tile without pictures is flat grass.

## 4. Dens, residents, regions and the arrival point

Drag a marker from `game/world/markers` into the tile, then choose in the Inspector. Rename the node in the Scene dock to something you'll recognise: the name appears in messages.

| Marker | Inspector | What it does |
| --- | --- | --- |
| `den.tscn` (red) | **Creature** from `data/creatures.json`, **Count** 1–12 | That many creatures live, roam and come back here, by the same rules as the old dens. |
| `resident.tscn` (blue) | **Resident** from `data/residents.json` | That resident stands here instead of their old place and can be talked to. A resident stands in one place only. |
| `region.tscn` (yellow) | **Region** from `data/names.json` | Names the area for rescue and fall messages. Every point on the tiles takes the nearest region marker. At least one is needed. |
| `arrival.tscn` (green) | none | Where F9 takes you. Keep exactly one across all tiles. |

A new region needs its words first: add a line under `"regions"` in `game/data/names.json`, for example `"mill": "by the old mill"`, then choose `mill` in the Inspector. A new resident needs an entry in `data/residents.json`; one placed by a marker doesn't need a `place`. [Editing data files](data-files.md).

## 5. Play it

1. Press **F5**. Godot saves your tiles, the game bakes the ones that changed (under a second) and starts.
2. Press **F9** to jump to the arrival marker. Press F9 again to go back to where you were on the old map. F9 works in solo play only.
3. Walk into the rock you moved: it should stop you. Walk round the pond. Find your den: its creatures appear near it within a moment and behave like the old ones.
4. Your solo save remembers where you were, so the next F5 starts in the workshop if you left it there.

To start straight in the workshop, add `--workshop` to **Project › Project Settings › Editor › Run › Main Run Args** (tick **Advanced Settings** to see it). Remove it to start in Kettlewick again.

![The ruin with rats, the arch and the cobbled path](art/workshop-ruin.jpg)

## 6. Add a tile

1. In FileSystem, right-click `9_9.tscn` › **Duplicate…** and name it for its place, for example `10_8.tscn` for the tile east of 9_8. Tiles only join up when they touch along an edge.
2. Open it, select the props you don't want in the Scene dock and press Delete.
3. Copy `blank_ground.png` and `blank_height.png` to `10_8_ground.png` and `10_8_height.png` and paint them (or leave them out for flat grass).
4. Press F5. The yellow frame shows the new tile's name and its neighbours' ground.

To remove a tile, delete its three files. The game deletes its baked file on the next F5. A traveller saved on a removed tile starts at the old map's spawn.

## When something is wrong

The world won't start while a tile has a mistake. Instead you see a page listing each problem, with the tile file and the marker or prop by name, for example:

- `world/tiles/8_8.tscn, den "RatsInTheRuin": creature "ratt" is not in data/creatures.json. Did you mean "rat"?`
- `world/tiles/9_8.tscn, prop "Rock2" is outside the tile (66.0 m east, 20.0 m north of its south-west corner). Move it back inside the 64 m square, or cut it and paste it into the neighbouring tile.`
- `world/tiles/8_8_ground.png is 256 × 256 pixels. It must be 128 × 128 (one pixel is half a metre). Start from world/tiles/blank_ground.png.`
- `world/tiles/8_9.tscn, den "Frogs" stands on water or cliff. Move it onto open ground.`
- `world/tiles: there are 2 arrival markers ("Arrival" in world/tiles/8_8.tscn, "Arrival" in world/tiles/9_9.tscn). Keep one.`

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

The tile scene is only for you and the game's drawing. The bake turns each tile into plain data: blocking circles from props and residents (in metres, including the traveller's own width), ground kinds, heights every metre, dens, residents, regions and the arrival point. The game, every client and the server read that data and run the same movement, combat, healing, pursuit and leash code as on the old map. The client draws tiles within about 70 m and frees them beyond about 135 m, more than the camera can see at its widest zoom. The server never opens the scenes. Players and the server must have the same tiles: a mismatch is refused with a message to get the matching download. More in [technical architecture](technical-architecture.md#038b--the-world-workshop).
