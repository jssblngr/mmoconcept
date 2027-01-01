# Maps

## The painted map

[![The Penobay Reach, painted to scale](art/concepts/maps/thrice-owed-reach.jpg)](art/concepts/maps/thrice-owed-reach.jpg)

The whole region, painted over the game's own chart. Every shore, river, lake, road and village is where it is in the world. Buildings, trees and hills are drawn far larger than life. It also shows country that isn't built yet. [What each place is meant to be](penobay-reach.md), and [how it was painted and measured](art/concepts/maps/painted/README.md).

**The map under M in the game is still [the older painting](art/concepts/maps/penobay-reach.png).** That one isn't to scale: it gives places room by how much they matter.

## The lie of the land

[![Chart of the whole region](art/penobay-overview.png)](art/penobay-overview.png)

The whole region to scale, for judging sizes and distances. It shows the shape of the land, rivers, roads and forest, and how large each lake is.

- **The faint grid** marks what is built. Each square is a tile 192 m across.
- **Outside the grid** is drawn at its true size but can't be reached yet: the north half of Longreach and what lies past it, the rock in the east, and the far south.
- **It keeps itself up to date.** Every full build of the world (`tools/penobay/build_world.py`) draws it again.

## How far you can go today

[![Everywhere a traveller can walk, painted](art/travel-map-painted.jpg)](art/travel-map-painted.jpg)

The world as built in 0.100. Everything inside the gold line can be walked on the first day, about 30 km². Fog covers what isn't in the game yet. The gold line, the routes and the minutes come from the game itself. [The same map, seen from straight above in the game](art/travel-map.jpg).

| From Pebblewick to | Running, by the shortest line |
| --- | --- |
| Tamarak | 9.9 minutes |
| Cedarhearth | 10.4 minutes |
| Sinners Refuge | 20.5 minutes, past Cedarhearth and up the Long Carry |
| Fort Rostock, by Chum's Toll | 10.8 minutes |
| Fort Rostock, without paying | 14.3 minutes |
| The farthest spot, on the east bank of Longreach | 24.1 minutes |

The game's own movement code ran each of these, slopes included, with no creatures in the way. By road it is a little longer.

- **The edge is always cliff or water.** Nobody meets an invisible wall.
- **Not built yet:** what lies past Longreach, the land past the eastern cliffs, and the forest beyond the southern edge.

**The woods beyond Fort Rostock are left in the fog on purpose.** The map leaves them out by itself, by the outline they are built from.

**Redraw it when the land changes** with `sh tools/penobay/travel_map.sh`. It takes about ten minutes on Linux, and the script says what it needs. Then `python3 tools/penobay/painted_maps.py` moves the fog on the painted one, and the lines on the one below.

## How long it takes

[![The Reach with a line for every minute's run from Pebblewick](art/travel-times.jpg)](art/travel-times.jpg)

The same painting, with the minutes laid over it, as built in 0.106. Each red line is five more minutes from Pebblewick, each thin one a single minute. The table in the corner goes from town to town.

- **On foot, by the shortest line,** with no canoe, no creatures in the way and nothing that Pathfinding opens. By road it is a little longer.
- **East of Aroo's River the lines go by Chum's Toll.** That costs 12 glints, or nothing for anyone the soldiers think strong enough. Coming back is free.
- **The game ran every route in the table.** From Pebblewick it is the way out. Between the others it is the middle of there and back, which are never more than 12 seconds apart.
- **The lines are the distance at the usual pace,** 2.6 minutes for a kilometre. Against 31 runs to places picked at random they were out by 2 seconds as a rule, and by 11 at most.

## The land so far

[![The Penobay Reach, and fog over everything beyond it](art/concepts/maps/thrice-owed-world.jpg)](art/concepts/maps/thrice-owed-world.jpg)

There is far more land than the Reach. Fog covers all of it except what is in the game, and it lifts as the world grows.

## Maps that give things away

These show hidden ways and how to open them. Players may want to find those for themselves.

- [How far you can go, with the secrets](art/travel-map-secrets.jpg): what Pathfinding opens, what opens only now and then, and every floor of the hive.
- [The Redjaw Hive](art/concepts/maps/redjaw-hive.jpg), painted: chambers, creatures and doorways.
- [The hive as a plan](art/hive/plan.jpg): who is where.

## Closer in, and earlier

- [Pebblewick](art/concepts/maps/pebblewick.jpg), the village as painted, and [as built](art/penobay/pebblewick_plan.jpg).
- [The world's design in the concept gallery](art/concepts/README.md#world-and-village-maps).
