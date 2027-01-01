# The painted maps

Three maps, painted on 25 December 2026 and lettered by script, and a fourth laid over the first:

- [The Penobay Reach](../thrice-owed-reach.jpg): the whole region to scale, with what is still to be built.
- [How far a traveller can go](../../../travel-map-painted.jpg): only what is in the game, the rest under fog.
- [How long it takes](../../../travel-times.jpg): the Reach with a line for every minute from Pebblewick. Added on 1 January 2027.
- [The land so far](../thrice-owed-world.jpg): the Reach in a far bigger land, all of it fogged but what is built.

**Google Nano Banana painted them** (`gemini-nano-banana-3`, through the Gemini API), from the game's own chart and the project's own paintings. [pictures.json](pictures.json) holds every prompt and reference. The credit has to stay: Google's terms don't let anyone pass its pictures off as made by a person.

| File | What it is |
| --- | --- |
| [layout.png](layout.png) | The game's chart as Nano Banana was given it |
| [reach.jpg](reach.jpg) | The Reach with no words on it |
| [fog.jpg](fog.jpg) | The fog |

**Nano Banana wrote no words and placed nothing.** `python3 tools/penobay/painted_maps.py` puts on the names, the routes, the gold line and the fog, from the game's own coordinates. When more land opens, run `sh tools/penobay/travel_map.sh` first and then this: the fog moves back by itself. The last map also needs `private/land.jpg`, which the creator keeps and Git doesn't: it gives the world away.

**How true it is.** The painted shores were measured against the chart the game is built from:

| | Middle | 95% within |
| --- | --- | --- |
| Lakes and rivers | 4 m | 13 m |
| Marsh pools at Tamarak | 4 m | 43 m |
| Sea coast | 32 m | 128 m |

Buildings, trees and hills are signs, drawn far larger than life. The mountains in the east are the painter's shapes: only that there is high rock there is certain.

**Fonts:** Alegreya, under the Open Font License ([licence](../../../classes/map/)).
