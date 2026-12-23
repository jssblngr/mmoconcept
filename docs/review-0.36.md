# Review at POC 0.36

**Follow-up.** Recommendation 1 is built and awaiting Mac review ([lighting and colour](playtesting.md#036-follow-up--lighting-and-colour)). Recommendation 2 landed as [smooth frames](playtesting.md#036-follow-up--smooth-frames). Recommendations 3–5 are on the [roadmap](roadmap.md#creator-tools--accepted-direction-from-the-036-review), with the world workshop inside the Godot editor.

A focused outside review of the engine, graphics, tooling and vision fit after the first online playtest. Networking, storage and security were reviewed during 0.36 and are not covered here.

**How to read this.** **Verified** means I read it in the code, the docs or a committed render. **Proposal** means it is my recommendation and still needs testing. Godot isn't installed in this review environment, so I made no new renders and ran no tests. Every visual suggestion still needs checking on the Mac.

## Verdict

Keep Godot. The engine isn't what holds the game back. The networking, rules and tests are in better shape than most hobby online games reach. The real constraint is that **the whole world is written as code**. Every house, cobble, fence post and region boundary is a line of GDScript with typed-in coordinates and colours. That makes the graphics look blocky and evenly busy. It also means you can't build or replace the map without an engineer. Fixing that one thing improves both the look and your independence. Do it before you draw the real world. Meanwhile, a cheap lighting and colour pass and a fix for the frame pacing on the Mac would improve the game you already have within days. On vision, the social design is on target. The biggest gap is that departure is free, which makes rescue optional.

## Answers in brief

### 1. Engine: stay on Godot 4 and GDScript

**Verified numbers** (from [the 0.36 test results](playtesting.md#036--the-online-world)). The world tick takes 0.32 ms at 10 players and 5.85 ms at 100. Sending updates to 100 players spread across the map takes 15.6 ms. Sending to 100 in one crowd takes 65.6 ms, which is too slow for a 60-per-second tick. The cause is the design: each viewer's update is built separately. The planned fixes are a spatial grid, shared row encoding and delta updates. Another engine would need the same changes.

Concrete risks, none of which justifies switching:

- **Server CPU at 100.** After the planned fixes, if a hot loop is still too slow in GDScript, move just that loop to C# or a small C++ extension. Don't rewrite the game.
- **Server memory grows with the map.** The server builds the whole visual scene headlessly to get collision, which uses about 200 MB now ([architecture](technical-architecture.md)). A map ten times bigger could outgrow a cheap VPS. Separating map data from visuals (recommendation 3) fixes this too.
- **Mac rendering.** The Compatibility renderer uses OpenGL, which Apple has deprecated but still runs. Godot can route it through ANGLE onto Metal, or use its Mobile renderer on native Metal. Both are settings you can try. Neither needs a rewrite.
- **Size of the code.** About 8,000 lines, mostly loosely typed, and several files run past 500 lines (host, coast, shared). That's manageable because of the test suites. It becomes risky only if the tests stop being run.

A switch to Unity or Unreal would cost months of rewriting and would drop the shared rules, tests and server you've already proven. Unreal is also heavy for an M1 Air. I found no evidence that would justify that cost.

### 2. Graphics: why they feel lacking

**Verified causes:**

- **Everything is built from boxes and spheres in code.** Cobbles are individual boxes, roof slates are boxes and creatures are clusters of spheres ([landscape.gd](../game/landscape.gd), [beast.gd](../game/beast.gd)). Every edge is equally hard and every detail equally sharp. The concept art gets its painterly feel from the opposite: big soft shapes, lost edges, and detail only where it matters. [art.md](art.md) reached the same conclusion: a different renderer wouldn't fix this.
- **The ground fills most of every frame.** The camera looks down at 34° with a narrow 25° view, so the horizon never appears. In [the field capture](art/expedition/field.jpg) the ground is one even yellow-green, with grass tufts spaced evenly across it. The ground *is* the graphics in this game, and right now it has no large-scale variation in light, colour or wear.
- **The lighting is flat by default.** There is one sun, a flat blue ambient colour, and no tonemapping, colour grading, glow or fog ([coast.gd](../game/coast.gd)). Godot's default linear tonemap clips bright colours and tends to look harsh and over-saturated.
- **Nothing is grounded.** Buildings and creatures get no contact darkening, and the renderer doesn't support Godot's screen-space ambient occlusion (SSAO), so objects look as if they float.
- **The creatures and characters are small and simple.** The hero is about 8% of the screen height, and the creatures are blobs. In combat they're what you look at most.

**3D or 2D.** Stay in 3D. Clan Lord was 2D, but your layered clothing on a shared skeleton, the facing that combat relies on, and the V camera angles would each need hand-drawn sprites for every direction and outfit. That costs far too much for one person. The cheap hybrid is **3D characters and props over a painted ground**, which suits a fixed high camera well. The painted ground also doubles as the map-making tool (recommendation 3).

**Cheapest changes that should visibly help** (proposals, roughly cheapest first):

1. In the Environment, try the Filmic or AgX tonemap, slightly lower saturation, and a little glow on lamps and the healing light.
2. Add a soft shadow under each character and creature, and darken the ground around building bases (painted, or with a decal).
3. Add a large, gentle colour variation across the ground: worn earth, damp hollows, sun patches. Bunch the grass in clumps rather than spacing it evenly.
4. Give characters a faint rim light so their silhouettes read against the grass. A rim shader for healing already exists.
5. Later, bake lighting once the map lives in a scene. Godot's lightmap baking works in Compatibility from 4.4, and a world built in code at runtime can't be baked.

### 3. Tooling: can you build without an engineer?

**Not yet (verified).** The map, collision circles, ground height, the six sharing regions ([`Sharing.region`](../game/server/sharing.gd)), residents and dialogue ([residents.gd](../game/residents.gd)), and creature bodies are all written in GDScript. The docs say the editor scene tree "shows little". The good part is that props are already generated in Blender with a recorded source for each, and the Blender scripts in [tools](../tools) can rebuild them.

The tools that would speed you up most, in order:

1. **A world you can paint and place.** Paint the ground and terrain as images in a free app such as Krita. Place props, dens, residents and named regions by dragging them in the Godot editor. Load the same files on the server so collision and regions come from them. This is recommendation 3.
2. **Plain-text content files.** Keep each resident's lines, the items and clothing, and creature stats in one readable file each, so a change is "edit a line, press F5". Add a test that catches typos.
3. **A small prop library in Blender.** Build reusable rocks, trees, walls and buildings with painted textures. For creatures, rig a bristleback and a rat the same way as the traveler, or adapt a CC0 pack such as Quaternius after checking the style and recording the source.

## Top 5 recommendations, by impact against cost

| # | Recommendation | Impact | Cost | Smallest first step |
| --- | --- | --- | --- | --- |
| 1 | **Light and colour pass.** Tonemap, grading, glow, foot shadows and large-scale ground variation. | High, visible everywhere | 1–3 days | Render the same three spots (Kettlewick common, the eastern field, a fight) with three Environment presets, and choose on the Mac. |
| 2 | **Smooth Mac frame pacing.** Movement runs at a fixed 60 per second, but the Mac draws at 70–80 frames per second, so some frames repeat a position. Turn on Godot's physics interpolation (built in since 4.4), or limit the frame rate to the display. | High for movement feel, which you protect | Hours | Flip the project setting and compare at F3 on the Mac. Check that teleports and prediction corrections don't smear. |
| 3 | **Make the map data you author, not code.** Painted ground and height images, plus a Godot scene of markers for props, solid objects, dens, residents and regions. The server reads the same files. | Highest. Unlocks the real world, baked lighting, lower server memory and your independence. | About one milestone | Build one 60 × 60 m test valley this way, next to the current map. Don't port Kettlewick. Decide based on how fast you can build in it. |
| 4 | **Content in plain text.** Dialogue, items, clothing and creature stats. | Medium–high. You write the world's voice yourself. | 1–2 days | Move Orris's lines to a text file, change a line yourself and press F5. |
| 5 | **Modelled, animated creatures.** | Medium–high in combat, where attention is | Days per creature | Rebuild the bristleback in Blender with the traveler pipeline, and compare it at play zoom next to the sphere version. |

Do 1 and 2 now. Do 3 *before* drawing the final world, because every hour spent placing things in code is lost when the map is replaced.

## What to keep, and why

- **Godot 4.7.2, GDScript and the Compatibility renderer.** They're free, run on the M1 Air and on friends' PCs, and the headless server is already proven.
- **The authoritative server and the shared rules, with the headless test suites.** This is the hardest part of an online game, and it already works across the internet.
- **The fixed 34° camera with the player centred.** It gives readability and solid occlusion, and the feel of a world seen from a little above.
- **3D characters on one skeleton, with layered clothing.** This is the only affordable way to give characters identity through clothing.
- **Recorded sources and original generators for all art.** This keeps the world original and the builds free to share.
- **Sharing and fall news without coordinates.** It turns location into knowledge players pass on, which is the core of the vision.
- **Hidden numbers and qualitative feedback.** Practice, glow, the wound bar and trainer dialogue all follow this.

## Vision fit

**Matches the vision (verified):**

- No markers, minimap or world map. *(Since 0.55 there is [a world map](decisions.md#055--a-map-with-fog-on-it), by the creator’s decision.)* The fall region is coarse and delayed, and finer location is reserved for a Mystic.
- The healer's contact, Spirit and Health costs, the visible glow on both sides, and the S U S U distress signal arising from sharing.
- A permanent profession choice. Sharing pays nothing on its own, and veterans can't be fed by shares from rat-killers.
- A persistent world on the server, with the earlier saves carried over.

**Drift and gaps:**

- **Departure is free (verified).** `Services.depart` returns you to the start with 25 Health and keeps everything ([services.gd](../game/services.gd)). The vision marks the experience cost of voluntary departure as **Confirmed**. While departure is free, waiting for a healer is only a courtesy, so the rescue loop at the heart of the game has no stakes yet.
- **Player-made maps.** There is no in-game way to make notes or sketches (verified: no such code). The vision depends on players making their own maps, and today that happens outside the game. *Proposal:* decide whether a blank parchment players draw on themselves belongs in the game. It wouldn't show their position.
- **Scale of discovery.** The playable area is a few hundred metres across. Guides and passed-on knowledge only become valuable in a world big enough to get lost in, so how fast you can build content is the real limit. That again points to recommendation 3.
- **Regions are hard-coded (verified).** The six regions are fixed numbers in one function. They'll be wrong the moment the map changes, so they should be part of the map data.
- **Strangers' regions.** Anyone can share with anyone, so after three minutes online together a sharer can sense a stranger's region. This is already an open question. It matters more at 100 players.
- **Sound is deferred.** That's your decision. Much of the atmosphere people remember from games like this comes from sound, and CC0 ambience costs almost nothing. It may be part of why the world feels thin.

## Decisions for you

1. **How do you want to draw the world?** Painting images, placing objects in the Godot editor, or both? This decides what tool gets built in recommendation 3.
2. **The visual target.** Choose two or three frames, such as the [Clearing study](art/clearing.png) and the [Kettlewick common](art/common.jpg), as the bar to aim for at play zoom.
3. **Departure cost.** Turn on a candidate cost now, as an adjustable test value, so rescue matters in the next playtest? Or wait?
4. **Creatures.** Hand-build them in Blender, or start from a CC0 pack and restyle?
5. **Sound.** Keep it deferred, or allow a small CC0 ambience test?
6. **Player maps.** An in-game parchment, or leave map-making outside the game?
7. **First real region.** Its size and which part of your island to build first, for testing recommendation 3.

## Still to test on the Mac

- Every visual suggestion above.
- The frame-pacing fix.
- ANGLE or Mobile/Metal compared with the current OpenGL path.
- Frame rate at maximum zoom.
