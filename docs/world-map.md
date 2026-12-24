# Maps

## The painted map

![The Penobay Reach, labelled concept painting](art/concepts/maps/penobay-reach.png)

The newest drawn map of the world, and the look to aim for. The [unlabelled painting](art/concepts/maps/penobay-reach-unlabeled.jpg) is the map players open with **M** in the game, under fog. It is not to scale: the painting gives places room by how much they matter. It also shows country that isn't built yet. [What each place is meant to be](penobay-reach.md).

## The lie of the land

[![Chart of the whole region](art/penobay-overview.png)](art/penobay-overview.png)

The whole region to scale, for judging sizes and distances. It shows the shape of the land, rivers, roads and forest, and how large each lake is.

- **The faint grid** marks what is built. Each square is a tile 192 m across.
- **Outside the grid** is drawn at its true size but can't be reached yet: Crosswind, Mudpool and Longreach, the rock in the east, and the far south.
- **It keeps itself up to date.** Every full build of the world (`tools/penobay/build_world.py`) draws it again.

## How far you can go today

[![Everywhere a traveller can walk](art/travel-map.jpg)](art/travel-map.jpg)

The world as built in 0.58.0, seen from straight above. The game drew it from its own tiles, trees and buildings. Everything bright inside the gold line can be walked on the first day, about 25 km².

| From Pebblewick to | Running, by the shortest line |
| --- | --- |
| Tamarak | 9.9 minutes |
| Cedarhearth | 10.4 minutes |
| Fort Rostock, by Chum's Toll | 10.8 minutes |
| Fort Rostock, without paying | 14.3 minutes |
| The farthest spot, in the southeast | 22.0 minutes, or 16.0 by the toll |

The game's own movement code ran each of these, slopes included, with no creatures in the way. By road it is a little longer.

- **The edge is always cliff or water.** Nobody meets an invisible wall.
- **Known fault:** the woods stop along two straight lines, one east of the farms and one where the southern forest begins. They are to be blended.
- **Not built yet:** Crosswind, Mudpool and Longreach, the land past the eastern cliffs, and the forest beyond the southern edge.

**Redraw it when the land changes** with `sh tools/penobay/travel_map.sh`. It takes about six minutes on Linux, and the script says what it needs.

## Maps that give things away

These show hidden ways and how to open them. Players may want to find those for themselves.

- [How far you can go, with the secrets](art/travel-map-secrets.jpg): what Pathfinding and a second pair of feet open, and every floor of the hive.
- [The Redjaw Hive](art/concepts/maps/redjaw-hive.jpg), painted: chambers, creatures and doorways.
- [The hive as a plan](art/hive/plan.jpg): who is where.

## Closer in, and earlier

- [Pebblewick](art/concepts/maps/pebblewick.jpg), the village as painted, and [as built](art/penobay/pebblewick_plan.jpg).
- [The world's design in the concept gallery](art/concepts/README.md#world-and-village-maps).
