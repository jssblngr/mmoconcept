# How the world looks · review for 0.43, updated for 0.54

22 December. The creator asked why the world feels lacking beside the new character models, and whether the fixed camera is still the right choice. This compares renders of the game at play zoom with the character models and with [The Tidal Gate](art/concepts/README.md). "Done" is in 0.43 or 0.44 as marked. Everything under "Next" and "Ideas" is a proposal.

## What was wrong

The characters have fine shapes and painted detail. The ground they stood on had neither. Six things did most of the damage:

1. **Bare ground.** One blurred meadow painting stretched over everything. No blades, flowers or stones. The Tidal Gate is packed with them.
2. **Smeared edges.** Roads, sand and shore were painted in one-metre squares and blurred together, so nothing had a clear edge.
3. **Still, flat water.** No foam and almost no movement.
4. **Faceted trees.** Four plain models make every wood, and their flat faces clash with the characters.
5. **Near-black shadows,** which hide the characters who walk through them.
6. **No sky.** The sky was built in 0.41 but sat beyond the distance at which the camera stops drawing, so it was never seen. High places showed flat grey above the sea.

![The green before and after](art/alive/green-before-after.jpg)

## Done in 0.43

| Change | Costs |
| --- | --- |
| Grass, flowers and dune grass around the traveller. They sway, part as you walk, thicken along paths and never grow on roads or floors. They lie down round creatures and dropped goods, and dens show as trodden ground. | About 12 more draws and 17,000 triangles |
| Clear, natural edges between grass, road, cobbles, sand and water. Pebbles, moss between cobbles, sand ripples. | More work per pixel. This is the change to watch on the M1 Air. |
| Moving water with breaking foam and pale shallows | Included above |
| Leaves on all four trees, tinted from their own colours | One more draw for each nearby tree |
| Softer daytime shadows | None |
| A working sky: clouds, stars, a moon, and a sun that sets into the sea with its light on the water | Only drawn when the view opens |

On the green this went from 154 draws to 170. No downloaded assets were added. Plants and leaves use the project's own `art/sprays.png`.

## Done in 0.44

| Change | Costs |
| --- | --- |
| Moving fire for campfires, torches and the tavern hearth: flames, embers, smoke and glow | One draw for each fire |
| Firelight that flickers, with shadows from the nearest fire after dark | The dearest thing here. At Bram's fire 103 draws become 204 at night. If the Mac struggles, shadows are the first thing to drop. |
| Vey's cottage, built in code from a kit with settings for size, shutters, lean-to and dormer | From the south, 124 draws by day and 218 at night for the whole scene |
| Rock walls, coves, fallen blocks and sea stacks at the three viewpoints | 73 to 97 draws with the view open |
| Plants lit from above, as the ground is | None |

![Vey's cottage by day and night](art/alive/vey-cottage.jpg)

No downloaded assets were added. What building the cliffs taught us:

- **A cliff must face the camera to be seen.** The view looks north-west, so only walls facing south or east show. A cliff that drops away from you is all edge and no rock. The two northern headlands therefore curl round a cove, and you look across at their inner wall.
- **The ground under a cliff can hide the player.** Close beneath rock to the south-east, the camera would be inside it. That ground is broken rock you can't walk on, marked by fallen blocks. A test checks this for all three camera angles.
- **The south bluff is the quietest of the three.** It looks out to a sea stack rather than across a cove.

## Done in 0.45

| Change | Costs, in the software renderer |
| --- | --- |
| Rivers that run, with boulders, wakes and white water | A view full of river takes about 20% longer to draw |
| Surf that breaks and runs up the beach, wet sand, weed at the tide line | 2 to 4% |
| Tides, twice a day | None |
| Boats that float, travellers who wade, ripples | A few small draws near wading travellers |
| A timber pier in place of the slab and eleven loose sets of boards | Fewer draws: two for the pier |

![The pier](art/alive/pier-day.jpg)
![Low and high tide at the pier](art/alive/tide-low-high.jpg)
![The Wend among its boulders](art/alive/wend-rapids.jpg)

No downloaded assets were added.

## Done in 0.54

| Change | Costs, in the software renderer |
| --- | --- |
| Clear water over a real bed, moving waves, mirrored sky, clouds, lamps and moon, soft foam | A view full of sea takes 24 to 35% longer to draw. Land costs nothing extra. |
| Live ripples round waders, boats and piles | Included above. Rests when nothing stirs |
| Fish | One draw, and their shadows |

![Before and after](art/alive/water-before-after.jpg)
![The full moon in the surf](art/alive/water-moon.jpg)

The old water was pixelated for a simple reason: its foam and light came from a small noise picture stretched over many metres. Nothing in the new water is stretched that way without being smoothed. The one new picture, `art/foam.png`, is original. The pebbles on the bed are the [shingle](icons-and-textures.md) already in the library (CC0).

## The camera

**Recommendation: keep it fixed.** Chasing the mouse works because the ground under the pointer always means the same thing. A free camera would also show the back of every house, cliff and tree, which all need finishing, and would draw far more at once on the M1 Air. It would cost the most and help the least of anything here.

**The view you described didn't exist, and now does.** The camera only lifted on hills standing 22 m above their surroundings. No natural hill in the Reach passes about 13 m, so no cliff ever showed the horizon. Now, if you stop where the land ahead falls away, the view opens after a moment. It closes when you walk on or a creature engages you, so the chase never changes. About one twentieth of the open ground has such a view. No town does.

![Sunset from the bluff](art/alive/viewpoint-sunset.jpg)
![Sunset from the south bluff](art/alive/south-bluff-sunset.jpg)

The usual view looks north-west, so the sun sets there. Three good places, as east and north on the **F3** readout: the bluff at (1030, 4313), about 560 m north-west of the font; the [north cliff](art/alive/cliff-last-light.jpg) at (907, 5157), also good [by moonlight](art/alive/cliff-moon.jpg); and the south bluff at (1033, 1994).

**Doors on hidden sides.** The usual view shows south and east walls. In order of cost:

1. Put doors people need on the south or east side. This is a rule for building towns, not code.
2. Where a door must face away, show it from the front: a worn path leading round, a sign or porch roof that sticks out, lamplight on the ground at night.
3. Open the walls as you approach, as the tavern does. Best for a few important buildings.

**Seeing south, and the spyglass.** The spyglass is a good idea if it is a scouting tool rather than a camera setting:

- Stand still on open high ground and hold a key. The view swings toward the pointer, in any direction, south included.
- It answers questions worth asking: which pack is on the road, whether the Moonpool stones are bare, whose camp smoke that is.
- The price is that you can't move or see what is behind you. A friend keeping watch makes it safe, which suits this game.
- It could belong to Pathfinding, with better glasses or longer sight as you train.

The catch: the server only tells each player about creatures within 50 m, partly to prevent cheating. A spyglass needs the server to send a small distant patch instead, and only while it is raised. **Smallest experiment:** a fixed spyglass on the bluff that shows scenery only. If people stop to use it, build the scouting version.

## Next, in order of value

1. **Dress more houses.** Vey's cottage shows up its neighbours. The kit can dress the other Pebblewick cottages with different sizes, colours and extras. *The two cottages nearest the green would change the village most.*
2. **Rock on other coasts.** The three viewpoints have cliffs. The rest of the coast is still grassy slope, which is fine where nobody stops to look.
3. **Ground things in place.** Trodden earth at doors, longer grass against walls and fences, leaves under trees. The meadow can do most of this.
4. **More kinds of tree.** One broad old oak and one dead tree would break the repetition more than twenty new small props.
5. **More that moves.** Gulls over the pier, a turning sign, moths round lanterns. *(Fish came in 0.54, under the water.)*
6. **The font's water** is a flat cyan. A darker pool with a soft glow would suit the most-seen object in the game. Left alone because the healing glow was approved as it is.
7. **Weather.** Mist at dawn is nearly free. Rain is not.

## What to check on the Mac

- Frame rate on the green and at the bluff at full screen. If it drops, tell me where. The ground shader is the first thing to simplify.
- Whether rats and dropped goods are as easy to spot as before. In one early render a rat was almost lost in flowers, which is why plants now lie down round them.
- Whether the opening view feels like a reward or an interruption, and whether 0.7 seconds is the right pause.
