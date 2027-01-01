# Maps for sale · a proposal

**Spoilers, for the creator. Nothing on this page is in the game yet.** 1 January 2027.

**Creator direction.** *"who are our map vendors throughout the world"*, and *"we discussed maps that could be purchased that remove the fog of war from the player's in game map. we should spec out where to buy these"*. The first direction, for 0.55: *"a world map with a fog of war that's lifted for specific regions by purchasing maps or getting them as quest rewards"* ([decision](decisions.md#055--a-map-with-fog-on-it)).

## What is there today

| Map | From | Price |
| --- | --- | ---: |
| Pebblewick | everybody starts with it | – |
| North Farms | Orris, with the first pay | – |
| South Farms | Ula | 4 glints |
| North Beach, with Moonpool | Ula | 8 glints |

**Ula is the only person in the world who sells maps.** Tamarak, Cedarhearth, Fort Rostock, the Southern Forest and everything north of Cedarhearth can be walked, but lie in fog for good.

## The proposal

[![Six new maps, where each is sold, and what it shows](art/maps-for-sale.jpg)](art/maps-for-sale.jpg)

**The last friendly face before new country sells the map of it.** So a map is there when you need it, every settlement has one thing nobody else has, and "where did you get that?" is a question worth asking a friend.

| | Map | Sold by | Why them | Shows | Price |
| ---: | --- | --- | --- | --- | ---: |
| 1 | Map of the East Road | **Mab**, at the halfway fire | "I keep the kettle on for people who've just realised how far it is." The fog begins at the fire | Chum's Toll, the mill, Fort Rostock | 8 |
| 2 | Map of the Timber Road | **Aldous**, at Saint Jonn's Bridge | Is already asked the way to Cedarhearth | Cedarhearth, the logging camp, Talon Bend, Keg Lake | 10 |
| 3 | Map of the Marsh | **Dov**, at the edge of Tamarak | Stands at the western edge, where you come in | Tamarak, the Cattail Shallows, the Low Meads | 10 |
| 4 | Map of the Southern Forest | **Wynn**, by the charcoal fire | Draws it in charcoal | The forest, as far as it is built | 12 |
| 5 | Map from the Tower | **Tam**, at Cedarhearth's tower | Looks at it all day | The North Moor, the north wood, the Notch, Crosswind, the Bald Downs, the Jam | 14 |
| 6 | Somebody's map of Longreach | **Marl**, in Sinners Refuge | "It was all somebody's, and now it's for sale." | Sinners Refuge, Mudpool, Longreach | 14 |

**Two don't follow the rule.** Only Moll lives on the way to Tamarak, under the ground, and is no trader, so Dov sells the marsh at its edge. Marl sells the country you are already in. Drury, on the Jam, would be the last face before it, but then Sinners Refuge would be on a map before anybody had been there.

### What a price means

By the drop rates of today, and selling everything: 8 glints are about 11 hounds, 10 are about 11 bristlebacks, and 14 are about 7 boar. Chum's Toll costs 12. All ten maps together cost 80 glints.

### Left in fog on purpose

- **The deep woods past Fort Rostock.** They are left off every map already. Oswin could have a line about it: "A map? I've a list. It's people who went to draw one."
- **Smuggler's Rest and Ebbrock.** Hidden places are on no map and no sign.
- **The crack into the hive and the hidden way at the ford.** No map gives a hint of them.
- **Old Marrow.** Wynn's map shows the forest and says nothing about a bear.

### Draft words

| Map | Under its name in the shop | As it changes hands |
| --- | --- | --- |
| East Road | From the halfway fire to the gate of Fort Rostock. | "There's the bar at Chum's Toll, there's the mill, there's Fort Rostock. The brown ring is this kettle. You're in it." |
| Timber Road | Cedarhearth, the logging camp and the first two lakes. | "That's the way to Cedarhearth, and the camp past it. Jonn's own, copied fair. He'd marked it all as 'straight on'." |
| Marsh | Tamarak, the shallows and the Low Meads. | "It's the marsh as the eels have it. The pale parts hold you. The dark parts I left dark." |
| Southern Forest | Drawn in charcoal. Don't rub it. | "That's the wood, and the smudge is my thumb. I can't be drawing everything that moves in there." |
| Tower | The moor, the north wood and the lakes, as far as Tam can see. | "That's everything I can see from up there. Where it stops, I'd have to stand on the rail." |
| Longreach | Sinners Refuge and the long lake. Folded by another hand. | "It was somebody's. They got here, so they didn't need it." |

## Tried on a scratch copy

[![The map under M with all ten, the East Road alone, and the far north](art/maps-for-sale-tried.jpg)](art/maps-for-sale-tried.jpg)

*Linux, 1 January, in a copy that was thrown away. Not tried in shared play, nor on a Mac.*

- **All six sell with no new code.** Each refuses somebody who is too poor, sells once, and can't be bought from the wrong person. The fog lifts where it should.
- **Five checks in `tests/atlas.gd` fail,** as they should: they say that Fort Rostock, Cedarhearth and Tamarak have no map. They would be rewritten to expect the new ones.
- **The shop pages themselves weren't looked at.**

**What building it takes:**
1. Six entries and their names in [maps.json](../game/data/maps.json), and six areas on `regions.png`.
2. **One small change in code.** The line under the map sends everybody to Ula, even in Sinners Refuge. It should name whoever sells the part you stand in.
3. The checks above, the [player guide](player-guide.md), and a new version, because host and players need the same data. Old saves keep the maps they have.

**The painting under M isn't to scale,** and it is roughest in the far north. Sinners Refuge isn't drawn on it at all, so only its name would show.

## The smallest experiment

**Build the first two, the East Road and the Timber Road,** and watch a few friends play. Do they buy before they set out, or after they get lost? Does anybody ask where a map came from? If nobody misses a map until they are lost, the price is wrong or the seller stands in the wrong place, and four more would have the same fault.

## For the creator to decide

1. **Who sells them.** *Proposed:* the six above. The other way is that Ula sells all of them. That is simpler to find, but then nobody has a reason to look for a map anywhere else.
2. **The prices.** *Proposed:* 8 to 14, rising with the distance.
3. **Whether Sinners Refuge is on a map.** *Proposed:* yes, because signposts name it already. But only from Marl, so that nobody sees it before they have been there.
4. **Maps as pay.** The first direction also names quest rewards. Today only Orris can give one. Another giver needs a little code, and a job to give it for.
