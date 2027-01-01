# The hunting map · for the creator

**Spoilers.** [The map](pebblewick.jpg) belongs to [who hunts what, and where](../../hunting.md). Don't link either from the player guide.

Asked by the creator on 1 January 2027: *"a map of important landmarks in and around pebblewick, such as the fallow, the training yard, the lighthouse, the rat dens areas... in fact maybe some circles/colored overlays of leveling areas and how they progress."*

**Google Nano Banana painted the land and the village** (`gemini-nano-banana-3`, through the Gemini API), over the game's own chart. [pictures.json](pictures.json) holds every prompt and reference. The credit has to stay: Google's terms don't let anyone pass its pictures off as made by a person.

| File | What it is |
| --- | --- |
| [pebblewick.jpg](pebblewick.jpg) | The finished map |
| [land.jpg](land.jpg) | The country with no words on it: 750 to 2750 m east, 2700 to 5200 m north |
| [village.jpg](village.jpg) | The village with no words on it: 1278 to 1566 m east, 3860 to 4022 m north |
| [water.png](water.png) | Where the game has water, so that the rings stop at the shore |

**Nano Banana wrote no words and placed nothing.** `python3 tools/penobay/hunting_map.py` puts on the names, the rings and the rats.

**Draw it again** when dens move, or when the table of rings in [hunting](../../hunting.md#where-around-pebblewick) changes. The rat dens follow the game by themselves. The rings, the names and the three marked spots are written in the script. If the land itself changes, it has to be painted again.

**How true it is.** The painted shores were laid over the game's own and looked at, not measured. Buildings and trees are signs, drawn larger than life.

**Left off on purpose:** the hidden teachers, the hidden way into the hive and the hidden way at the ford.

**Fonts:** Alegreya and Open Sans, under the Open Font License ([licences](../classes/map/)).
