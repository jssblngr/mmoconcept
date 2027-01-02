# Sound · first pass

**First feedback from the Mac (22 December).** The creator didn't like the healing bells, so healing and raising now have a low moonstone hum ([why](#choices-and-their-reasons)). The new hum was measured, not heard, before it was handed over; nothing has been said about the other sounds yet.

**The first pass.** Merged into 0.40.1 and [re-fitted to the Penobay Reach](#what-was-verified-linux-godot-472) on 22 December: the beds, surf, place sounds, footfalls and creature voices follow the current map (below). Everything below was chosen, cut and mixed by reading descriptions, spectra and loudness meters in a Linux container with no speakers. The wiring is tested; the mix needs your ears on the Mac before it is trusted. Use the [listening route](#mac-listening-route) and the listening room (`game/audio/audition.tscn`, F6 in the editor).

**Second feedback (23 December).** "Every swing sounds like it wiffs and misses." It did: a hit and a miss measured almost the same. A hit now has a [blow of its own](#choices-and-their-reasons). It too was measured and not heard.

**Creator direction (17 December).** Add sounds now if assets fit the game and vision, with freedom for creative choices. Sound should make the world feel inhabited and help players read what happened without a HUD. Restraint over coverage: if a sound does not clearly fit, leave it out. The [0.36 review](review-0.36.md) noted that much of the remembered atmosphere of games like this comes from sound.

## What you should hear

| Where or when | What plays | Trigger the soundscape watches |
| --- | --- | --- |
| Open country: the meadows, North and South Farms, the lanes, beside the Wend and the Aroo, Moonpool, the frontier woods | Wind over open ground (`bed_country`), a bird call now and then, somewhere 9–22 m away; birds a little more often at the three frontiers | Everywhere that is not one of the rows below; birds every 6–15 s at full density, thinner in the village and by the sea, most at dawn, almost none after dark |
| Pebblewick | The same wind, darker, as if behind walls (`bed_town`), and hardly any birds. A sign creaking by the font | Distance from the green's marker (`square`): all of it within 70 m, none beyond 130 m. The grain sheds are on the fading edge |
| The Fighter's Yard | A hammer on the anvil in short bursts, from 6 to 19 by the world's hour | Within 40 m of the villagers' `anvil` spot |
| The West Pier | The surf, with a little of the village's wind behind it, and ropes and boats creaking | Distance from the pier's marker (`netting`): 45 to 90 m. The creak is at the `pier middle` spot, heard within 30 m |
| The beaches, the pier, Smuggler's Rest and Ebbrock | Surf (`bed_coast`) | Water the ocean reaches within 48 m: full within 16 m. Rivers, ponds and Moonpool bring no surf |
| Seren's islet in Moonpool | Country wind and fewer birds | Within about 34 m of the lagoon's centre marker |
| The Wickless | Near silence: every bed drops to a tenth and no bird calls. Your own steps and any fight stay as loud as outside | The rock overhead that darkens the cave (0.46), growing over the first several steps in |
| Walking and running | Footfalls on soft ground (grass, earth, sand), on cobbles (stone) and on the pier and any other boards laid over water (wood) | The stride phase of your traveller passing each foot's landing, and the painted ground under that foot; louder when running. Companions' footfalls are 6 dB quieter |
| Swinging | `swing`, a breath of air, when the blow meets a creature. `miss` (longer, airier, louder) when it meets nothing | Your Balance cooldown starting a new swing; whether that swing struck a creature |
| Your blade lands | `strike` on the creature, 0.12 s into the swing, when the blade is in front of you. A friend's blade too | A creature's hit flash and who is nearest behind it (`landing` in `blows.gd`) |
| A bite or an arrow lands | `hit`, at once | A traveller's hit flash, or a creature's when no blade was near |
| Rats, mill rats, hares, stoats, foxes and marmots | A squeak when struck, a smaller one when one falls | The creature's kind in `data/creatures.json`, its flash and health |
| Striders, bristlebacks, hounds, mossbacks and wolves | A low hiss when one notices you, a snarl on each lunge, a collapse when it falls. An evaded bite gives a quick scuff of cloth (`glance`) | Kind, alert, lunge, health; a lunge that draws no flash on you |
| Bears | A real bear's growl when one notices you and on each lunge, a lower one when it falls | Kind, alert, lunge, health |
| Crabs, redjaws, boar, deer, moose, seals, toads, grouse, pipers, gulls, herons and marsh lights | Only the blows. Nothing in the library fits them | Each is written down as silent in `VOICES`, so that `audio/trace.gd` fails on a new kind nobody has thought about |
| Rain | `bed_rain`, louder the harder it falls. Fewer birds call, and none in a downpour | `weather.gd`, eased by `skies.gd`. Under a roof less than half as loud |
| A hard storm, rain or snow | `bed_blow`, a low rush of wind | The same |
| A lake about to thaw, for whoever is out on it | `ice_groan` every 6 to 15 seconds, then `ice_crack` every 1 to 3 in the last 75. `ice_break` when it goes. They come from round about on the lake | The server's own lines (`GROANS`, `CRACKS` in `weather.gd`) |
| Walking in snow | `step_snow`, a dry crunch, instead of the ground under it | `motion.underfoot` |
| Stepping in a puddle | `step_wet`: six steps cut from three recorded splashes, [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx) by rubberduck (CC0 1.0, checked 24 December 2026), by `tools/puddle_sounds.py`. Three sets made from noise came first. The creator heard "not splashy", then "almost musical", then "crunchy snow" | `skies.puddle_at` |
| Thunder, in some summer storms | `thunder_near`, a crack and then a roll, within 700 m. `thunder_far`, a roll alone, beyond. Three seconds after the flash for each kilometre, quieter with distance, and quieter again indoors, in a cellar and most of all in a cave | `skies.claps()` |
| Falling | A soft body thud | Health reaching zero |
| An ember mending somebody | A low, slow *wub, wub, wub*, almost a hum, a little more than one a second, with something faint and far off drifting over it. It swells while the gold glow lasts and fades after | The care glow on you or on a companion within 14 m |
| A traveller is raised by an ember | The same voice climbing an octave in three wubs, once, whether one Healer raised them or several pressing together | Health returning while the glow is on. A Healer who cannot reach ("Nearly…") plays nothing |
| You give your own Health, or somebody gives theirs to you (0.68) | A heart: two soft low thumps, *lub-dub*. One for each bit of Health that goes, about three in two seconds, louder as the giver grows pale and twice as often near the end. Softer for whoever has it. The ember's hum sinks away beneath it. Nobody else hears it | The heartbeats the server counts (`care.gd`), the same for both |
| Something being lit in the lighthouse (0.62) | The same hum, a little lower and barely there, from the warm spot on the floor. It grows as the light does its work | `lighthouse_view.gd being_lit`, for whoever is in the hall. Light on the floor alone is silent |
| Satchel, ledger, conversation | Leather for the satchel, a book opening and closing for the ledger, one page turn when a conversation starts (any resident, teacher or Ommet) | The panels opening and closing |
| A lesson completes | One soft low ring, no fanfare, nothing to count | The ledger's line "… lesson completed." in the message log, solo or from the server |
| Untraining | Nothing beyond Ommet's page turn. Losing lessons does not chime; the walk home is silent | |

No music. There is no looping gameplay music, and no CC0 piece was found that clearly fits the sign-in gate (the candidates were synthesised renders), so the gate has only the wind.

## Choices and their reasons

- **Healing is the signature, so it is made, not picked.** No CC0 "heal" sound fitted: the candidates were harp arpeggios or game chimes, which read as rewards. The first version, built from two slowed bells, went the same way: the creator heard "the weird bell sound" and asked for a low, slow "wub wub wub, almost a hum", eerie, "like something coming from a moon... or a moonSTONE" (22 December). It is now synthesised in `tools/sounds.py` with no recording behind it. A hum on a low D opens and closes 18 times in a sixteen-second loop, and two quiet voices far behind it slide between notes a semitone apart, which is where the eeriness comes from. Each heal starts at the beginning of a wub. The raise is the same voice stepping root, fifth and octave at the same pace, so a rescue sounds like care completing rather than a separate effect.
- **A heartbeat must not be taken for a bite** (0.68). The creator asked for "a sound indicating they're taking damage" when a Healer goes on with their own Health. It is made from sines by `tools/heart_sound.py`. It lies low, around 145 Hz, with nothing above 1 kHz, where a bite lies near 2 kHz and a blow near 400 Hz, and it swells in where those start at once. Its overtones are strong because a laptop can't play the lowest part of a heart: about half of it lies above 150 Hz. *Measured, never heard.* `python3 tools/heart_sound.py look` prints the comparison. **Listen on the Mac's own speakers and with headphones:** can you hear it on the speakers at all? Is it a heart, or a drum? Does it still stand apart from the hum, which is a slow beat itself? Is it loud enough to worry you near the end, and soft enough for the friend? How loud is `HEART` and `HEARTS` at the top of `soundscape.gd`.
- **An ember hums only while it heals** (the creator, 24 December: "solar embers should only hum when healing someone. Don't need it humming all the time when standing around"). In a hand it is silent. That is what the hum did already, so the voice made for the moonstone stayed, note for note, and now belongs to the ember. It is one small piece, [hum.gd](../game/audio/hum.gd): give it a place and how loud, and it swells, stays and dies away. Anything else that should hum the same way needs only one more of them.
- **The low note has to survive a laptop.** The M1 Air's speakers carry little of a 73 Hz note, so a gentle overdrive adds overtones the ear hears it by. Through a filter standing in for small speakers, the wub keeps its full depth (about 12 dB between open and shut) and the loop measures 3 dB quieter than the bells did, so its volume went up 2 dB.
- **Birds are placed, not baked.** The bird calls are six short phrases played at random points around you, so they thin out in the village and by the sea, and follow the hour: most at dawn, almost none after dark. One line in `soundscape.gd` (`density` in `birds()`) controls it.
- **The village has no hens and no busy bed.** No CC0 hen recording was found. Pebblewick is the country wind filtered as if heard between walls, with two place sounds: a hammer at the anvil in the Fighter's Yard, and a creak (a sign by the font, ropes and boats at the pier). The hammer stops in the evening, when Orla and Hale leave the yard; nobody is shown swinging it yet.
- **Where you are comes from the workshop's own data.** The village and the pier reach a set distance from their region markers, surf follows the [water chart](technical-architecture.md#045--rivers-surf-and-tides), and place sounds stand at villagers' spots in `data/routines.json`. Nothing is a coordinate in code, so moving a marker or a spot moves its sound. After repainting water, run `tools/penobay/water.py` as usual and the surf follows.
- **A settlement needs a reach.** Until 22 December the bed followed the *nearest* marker. The Reach has few markers, so Pebblewick's walled wind covered the meadows for 330 to 520 m around. A new town is open country until its region id and reach are added to `TOWN` at the top of `soundscape.gd`.
- **Surf is built from four recorded waves.** The longer coastal recordings on OpenGameArt are either non-commercial, river water, or city-park ambience. Four clean single waves are layered at irregular intervals with a quieter, slowed, low-passed layer underneath, so the wash never drops out. Listen for repetition.
- **Footsteps follow the painted ground.** Cobbles sound as stone; deck (piers, bridges, logs and stepping stones, which the bake lays over water) as wood; grass, earth and sand as soft ground (the grass takes were recorded on sand). In Pebblewick only the green is cobbled, so the earth lanes are soft. The floors of the tavern and the mayor's house also sound soft, because the ground painted under them is; they should be boards.
- **A hit has to be the loudest thing in the swing.** The whoosh plays at your ear and the blow a step away at the creature's feet, about 10 dB quieter, so a hit and a miss came out within 2 dB of each other with nearly the same tone. The whoosh of a hit is now 9 dB lower, a miss 3 dB lower, and `strike` layers a punch, a blow on meat and the edge of a chop. In the game's own output a hit is now about 2 dB louder than a miss, with about 10 dB more of the low thump and of the bite above 800 Hz.
- **A blow is heard when the blade gets there.** The rules settle a swing as it begins, but the blade needs 0.12 s to come round. Sound, blood and the creature's flinch all wait for it.
- **Creature voices are the weakest part, and now stretched over eleven kinds.** The squeaky rat is a real rat recording edited by qubodup; it also stands in for mill rats, hares, stoats, foxes and marmots. The bristleback's hiss, lunge and collapse are from rubberduck's creature pack, pitched down; they now also voice striders, hounds, mossbacks and wolves, by kind, so a hound or a wolf sounds like a bristleback. Bears are real recordings of bears. Twelve kinds are silent apart from the blows. These are the first sounds to replace, or to give a pitch per kind, once you have heard them. Voices go by the kind in `data/creatures.json`, never by display name or variant, and a new kind is silent until it is added to `VOICES`.

## Library and provenance

29 sounds, 62 Ogg Vorbis files (mono for positional sounds, stereo for the three beds), 2,469,996 bytes. `care` and `raise` are original to this project. Every other source is CC0 1.0 as shown on its own OpenGameArt page, checked on 17 December 2026, the date fetched (23 December for the blows and the bear). Kenney asks for optional credit; nobody requires it. The manifest `game/audio/sounds.json` carries the same fields per sound (title, author, page, URL, licence, SHA-256, date fetched, changes).

| Sound | Takes | Source | Changes |
| --- | ---: | --- | --- |
| `bed_country` | 1 | [Park ambiences](https://opengameart.org/content/park-ambiences) · Thimras | 56 s excerpt from 0:20 (the calmest stretch, no gust more than 3 dB above the average), high-passed at 170 Hz (removes microphone wind rumble, 97% of the raw energy), low-passed at 7 kHz and presence cut, 6 s equal-power loop crossfade, loudness normalised. |
| `bed_town` | 1 | [Park ambiences](https://opengameart.org/content/park-ambiences) · Thimras | 48 s excerpt from the start (a calm stretch), high-passed at 150 Hz and low-passed at 2.4 kHz so it reads as wind heard from behind buildings, 6 s loop crossfade, loudness normalised. |
| `bed_coast` | 1 | [Beach Ocean Waves](https://opengameart.org/content/beach-ocean-waves) · qubodup | 48 placements in all of the four recorded waves at irregular 2.3-3.3 s intervals over 40 s (some re-pitched by up to 6%), panned, with a second, quieter and denser layer of the same waves slowed 10% and low-passed at 900 Hz for distant surf, so the wash never drops out; tails wrapped across the loop point so the seam is continuous; loudness normalised. No gulls: no CC0 gull recording with clear provenance was found. |
| `bird` | 6 | [Ambient Bird Sounds](https://opengameart.org/content/ambient-bird-sounds) · isaiah658 | Six call phrases cut from the recording with 60 ms fades, high-passed at 900 Hz, mono, each normalised. |
| `step_grass` | 6 | [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) · qubodup | Low-passed at 7 kHz, mono, normalised. |
| `step_stone` | 6 | [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) · qubodup | Low-passed at 7 kHz, mono, normalised. |
| `step_wood` | 5 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Low-passed at 6 kHz, mono, normalised. |
| `swing` | 4 | [Swish - bamboo stick weapon swhoshes](https://opengameart.org/content/swish-bamboo-stick-weapon-swhoshes) · qubodup | Four unclipped takes, high-passed at 160 Hz to remove breath on the microphone, low-passed at 8 kHz, normalised. |
| `miss` | 3 | [Swish - bamboo stick weapon swhoshes](https://opengameart.org/content/swish-bamboo-stick-weapon-swhoshes) · qubodup | Three longer unclipped takes, high-passed at 200 Hz, low-passed at 7 kHz, normalised. |
| `strike` | 4 | [Punch](https://opengameart.org/content/punch) and [Impact](https://opengameart.org/content/impact) · qubodup, [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Four takes, each three recordings begun together: a punch for the weight, a blow on meat (high-passed at 350 Hz, three of them re-pitched) and the first 50 ms of a chop for the edge. Low-passed at 8.5 kHz, peaks held down, faded out by a third of a second, normalised. |
| `hit` | 3 | [Thwack Sounds](https://opengameart.org/content/thwack-sounds) · AntumDeluge (Jordan Irwin) | Low-passed at 5 kHz to soften the slap, normalised. |
| `glance` | 2 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | High-passed at 120 Hz, normalised. |
| `fall` | 1 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Dropped leather pitched down three semitones and low-passed at 4 kHz so it reads as a body settling, normalised. |
| `rat_hurt` | 1 | [Squeaky Rat](https://opengameart.org/content/squeaky-rat) · qubodup | Low-passed at 9 kHz, normalised. |
| `rat_die` | 1 | [Squeaky Rat](https://opengameart.org/content/squeaky-rat) · qubodup | Low-passed at 9 kHz, normalised. |
| `bristle_stir` | 1 | [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) · rubberduck | Pitched down about four semitones, low-passed at 6 kHz, normalised. |
| `bristle_bite` | 1 | [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) · rubberduck | Pitched down about three semitones, low-passed at 6.5 kHz, normalised. |
| `bristle_die` | 1 | [80 CC0 creture SFX #2](https://opengameart.org/content/80-cc0-creture-sfx-2) · rubberduck | Pitched down about three and a half semitones, low-passed at 5 kHz, normalised. |
| `bear_growl` | 2 | [Bear Growls](https://opengameart.org/content/bear-growls) · U.S. Fish & Wildlife Service, published by AntumDeluge | Low-passed at 6 kHz, normalised. |
| `bear_die` | 1 | [Bear Growls](https://opengameart.org/content/bear-growls) · U.S. Fish & Wildlife Service, published by AntumDeluge | Pitched down about four semitones, low-passed at 4 kHz, faded out, normalised. |
| `care` | 1 | Synthesised for this game by `tools/sounds.py` | Three slightly detuned hums on a low D (73 Hz) through a filter that opens and closes 18 times in 16 s, gentle overdrive, two far voices drifting by a semitone in a 3.5 s echo, seamless by construction, loudness normalised. |
| `raise` | 1 | Synthesised for this game by `tools/sounds.py` | The care voice, one wub each on the root, fifth and octave, the filter opening a little wider each time, the far voices rising behind, 2.2 s fade, normalised. |
| `lesson` | 1 | [4 Metal Dings/Rings](https://opengameart.org/content/4-metal-dingsrings) · StarNinjas | Pitched down a fifth, strike softened with a 40 ms fade-in, low-passed at 3.5 kHz, faded out, normalised. |
| `ui_satchel` | 2 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | High-passed at 100 Hz, normalised. |
| `ui_ledger_open` | 1 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | High-passed at 100 Hz, normalised. |
| `ui_ledger_close` | 1 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | High-passed at 100 Hz, low-passed at 6 kHz, normalised. |
| `ui_page` | 1 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Band-limited to 200 Hz to 8 kHz, normalised. |
| `town_hammer` | 1 | [Blacksmith's Hammer](https://opengameart.org/content/blacksmiths-hammer) · VishwaJai | Low-passed at 3.8 kHz with a faint 90 ms reflection so it sits at a distance, normalised. |
| `town_creak` | 2 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Low-passed at 4.5 kHz, normalised. |

| Source key | Original file | Author | SHA-256 |
| --- | --- | --- | --- |
| park_wind | [park_ambience_wind.wav](https://opengameart.org/sites/default/files/park_ambience_wind.wav) | Thimras | `5c381856745b4706e7eba55eb9271a61a530e90c05df8126adb2db89ecfa6c5a` |
| birds | [birds-isaiah658_0.ogg](https://opengameart.org/sites/default/files/birds-isaiah658_0.ogg) | isaiah658 | `359e4e3f9da9d75aac64cede511c7e3ef8b461f9d9f8c230f8f80e44c4b3e35f` |
| wave1 | [wave_01_cc0-18363__jasinski__alkaibeach.flac](https://opengameart.org/sites/default/files/wave_01_cc0-18363__jasinski__alkaibeach.flac) | qubodup, extracted from jasinski (freesound 18363, CC0) | `fcfca178eca2eac536e8c2a4ed5cf8096e44c921acd587047b3d9f1d7845435c` |
| wave2 | [wave_02_cc0-18363__jasinski__alkaibeach.flac](https://opengameart.org/sites/default/files/wave_02_cc0-18363__jasinski__alkaibeach.flac) | qubodup, extracted from jasinski (freesound 18363, CC0) | `53b5c28c0edc36f049e77e65f2cf8a86135103328c44c1507c416e6469d18096` |
| wave3 | [wave_03_cc0-18363__jasinski__alkaibeach.flac](https://opengameart.org/sites/default/files/wave_03_cc0-18363__jasinski__alkaibeach.flac) | qubodup, extracted from jasinski (freesound 18363, CC0) | `fc795f95f352b354867d69a587daecb8815334e28e3b56a7798c5f3005349054` |
| wave4 | [wave_04_cc0-18363__jasinski__alkaibeach.flac](https://opengameart.org/sites/default/files/wave_04_cc0-18363__jasinski__alkaibeach.flac) | qubodup, extracted from jasinski (freesound 18363, CC0) | `3c490e736365fdd617ce8405470d8878fc6146d9a8dba448d622addb01cfff3b` |
| fantozzi | [Fantozzi-footsteps.7z](https://opengameart.org/sites/default/files/Fantozzi-footsteps.7z) | qubodup, sliced from Fantozzi (freesound pack 10338, CC0) | `415d360e0911c1c1c5355ee94023b772e6f4044f59b9b580610e7dbffd1840fd` |
| kenney_rpg | [RPGsounds_Kenney.zip](https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip) | Kenney | `3ae398ad63e293f9c450bda22d5d81c3af69c74df66fc1400f33c012c0bbc231` |
| swoshes | [swoshes.7z](https://opengameart.org/sites/default/files/swoshes.7z) | qubodup | `2d55b26f918a4d8042e2c97a4db81392757195f5aaac9039f5ec2c557b6f11f2` |
| thwack | [thwack-1.0.zip](https://opengameart.org/sites/default/files/thwack-1.0.zip) | AntumDeluge (Jordan Irwin) | `8edb002735a01369ef4d6259573be4885f9fe32c9a9efa89dfbbb14067c8c8e5` |
| rat | [qubodupSqueakyRat.7z](https://opengameart.org/sites/default/files/qubodupSqueakyRat.7z) | qubodup, from Zabuhailo and moneykube (freesound, CC0) | `966649ba0e136ec2d473623e15d11710b7fcc8f73a30897758453e8d43bb75a7` |
| creature1 | [80-CC0-creature-SFX_0.zip](https://opengameart.org/sites/default/files/80-CC0-creature-SFX_0.zip) | rubberduck | `5d4002eea42f278e76543bb36e8ddd2cb978588a13271984191d8228f5d26768` |
| creature2 | [80-CC0-creature-sfx-2.zip](https://opengameart.org/sites/default/files/80-CC0-creature-sfx-2.zip) | rubberduck | `6d251aeaaaa9c2fffed8fc2f64bab3104725ceabf9259a8441994e7a20cfe22f` |
| impacts | [qubodupImpact.7z](https://opengameart.org/sites/default/files/qubodupImpact.7z) | qubodup, from his own freesound 54849 and 127449 | `98d72b55d6f78a32072439ed4d052fc43fdd80b8b409d18a9bb3150fc2ccd97b` |
| punches | [qubodupPunch.7z](https://opengameart.org/sites/default/files/qubodupPunch.7z) | qubodup, from his own freesound 53985 | `757795e8778acc377abacea902052c2dc707583c69d00b8baa2e76b670a02398` |
| bear | [bear.zip](https://opengameart.org/sites/default/files/bear.zip) | U.S. Fish & Wildlife Service, published by AntumDeluge (Jordan Irwin) | `7fbcc09b292019926e00a460831267fc55ae658e3265bb3c1d4e806920699723` |
| hammer | [blacksmithhammer.wav](https://opengameart.org/sites/default/files/blacksmithhammer.wav) | VishwaJai | `a26c2e964e468fb7e68c8adf2b1c1d6e6778fe6e5ef4842463ae211e55ec7ae2` |
| dings | [ding_-_starninjas.zip](https://opengameart.org/sites/default/files/ding_-_starninjas.zip) | StarNinjas | `2da62025a7eb90c91a62f68b6b25a7c54e632ccb82bca9446f6eda7110a6ebe2` |


**Left out.** Gulls (the only CC0 gull pack is cut from a YouTube video whose uploader is not the author, and the other is a synthesiser imitation), hens, sand footsteps, music, Still North Media's medieval weapon library (CC0 and good, but 175 MB of downloads for a swing), the Park ambiences birds track (a dense flock, not sparse birdsong), the AMB Morning and AMB Outside recordings (traffic rumble and a steady high whine), and every CC BY, CC BY-SA and OGA-BY asset.

## Loudness and checks

Each file is normalised before mixing: beds and the care loop to an integrated loudness (ITU-R BS.1770), short sounds to the loudness of their loudest 100 ms, all with true peaks kept below −1 dBTP by turning down (never limiting). Very transient sounds (footsteps, clicks) stop at the peak ceiling and land 1–6 dB below their target; the manifest's `volume_db` then sets the mix. Loops are made by an equal-power crossfade of the recording into itself and filtered as if repeating forever, so the seam has no step. `seam` is the jump across the loop point divided by the 99th-percentile sample-to-sample step: below 1.1 everywhere, so no click.

```
id               file                       sec     dBTP LUFS-I  M-max     seam
bed_country      bed_country.ogg          56.00    -4.88  -20.2  -15.1     0.69
bed_town         bed_town.ogg             48.00    -6.37  -22.2  -16.1     1.09
bed_coast        bed_coast.ogg            40.00    -4.31  -20.2  -13.1     0.01
bird             bird_1.ogg                4.55    -5.42  -24.3  -16.1         
bird             bird_2.ogg                4.30    -5.51  -23.4  -16.2         
bird             bird_3.ogg                4.70    -9.93  -27.0  -16.3         
bird             bird_4.ogg                2.70    -7.20  -24.3  -16.0         
bird             bird_5.ogg                1.80    -7.07  -20.9  -16.5         
bird             bird_6.ogg                3.50    -7.87  -23.1  -16.1         
step_grass       step_grass_1.ogg          0.44    -1.52  -22.3  -17.1         
step_grass       step_grass_2.ogg          0.43    -1.23  -23.7  -20.3         
step_grass       step_grass_3.ogg          0.32    -1.74  -23.8  -18.2         
step_grass       step_grass_4.ogg          0.34    -1.67  -25.6  -21.7         
step_grass       step_grass_5.ogg          0.31    -0.98  -24.7  -20.5         
step_grass       step_grass_6.ogg          0.34    -1.59  -21.3  -16.6         
step_stone       step_stone_1.ogg          0.37    -2.77  -21.9  -16.4         
step_stone       step_stone_2.ogg          0.35    -1.71  -21.0  -16.2         
step_stone       step_stone_3.ogg          0.33    -3.92  -21.4  -16.3         
step_stone       step_stone_4.ogg          0.32    -1.97  -20.7  -16.3         
step_stone       step_stone_5.ogg          0.33    -3.71  -21.2  -16.3         
step_stone       step_stone_6.ogg          0.34    -1.88  -19.5  -16.3         
step_wood        step_wood_1.ogg           0.27    -1.22  -24.1  -18.1         
step_wood        step_wood_2.ogg           0.26    -1.39  -25.0  -19.2         
step_wood        step_wood_3.ogg           0.32    -0.96  -23.2  -17.3         
step_wood        step_wood_4.ogg           0.26    -0.71  -23.4  -17.4         
step_wood        step_wood_5.ogg           0.25    -1.15  -22.0  -16.0         
swing            swing_1.ogg               0.32    -2.71  -21.8  -16.1         
swing            swing_2.ogg               0.25    -3.69  -21.6  -16.0         
swing            swing_3.ogg               0.42    -6.21  -21.7  -16.0         
swing            swing_4.ogg               0.38    -3.19  -21.8  -16.1         
miss             miss_1.ogg                0.71    -2.67  -21.3  -16.0         
miss             miss_2.ogg                0.74    -5.35  -21.7  -16.0         
miss             miss_3.ogg                0.49    -7.24  -21.0  -16.0         
strike           strike_1.ogg              0.34    -3.93  -20.8  -16.2         
strike           strike_2.ogg              0.34    -3.93  -19.8  -16.3         
strike           strike_3.ogg              0.34    -4.76  -20.5  -16.2         
strike           strike_4.ogg              0.34    -3.90  -20.1  -16.3         
hit              hit_1.ogg                 0.21    -1.50  -25.4  -19.4         
hit              hit_2.ogg                 0.35    -1.40  -21.7  -16.0         
hit              hit_3.ogg                 0.41    -0.78  -22.1  -16.8         
glance           glance_1.ogg              0.66    -1.71  -23.7  -20.0         
glance           glance_2.ogg              0.41    -0.84  -22.0  -17.9         
fall             fall.ogg                  0.49    -3.97  -21.3  -16.1         
rat_hurt         rat_hurt.ogg              0.15    -9.17  -21.9  -16.2         
rat_die          rat_die.ogg               0.40    -9.89  -18.5  -16.1         
bristle_stir     bristle_stir.ogg          0.83    -3.95  -23.2  -16.1         
bristle_bite     bristle_bite.ogg          0.42    -2.04  -22.2  -16.3         
bristle_die      bristle_die.ogg           0.97    -6.18  -22.3  -16.3         
bear_growl       bear_growl_1.ogg          1.07   -10.81  -19.2  -16.0         
bear_growl       bear_growl_2.ogg          1.19    -7.25  -18.3  -16.0         
bear_die         bear_die.ogg              1.52    -7.26  -18.9  -16.0         
care             care.ogg                 16.00    -8.00  -20.0  -16.2     0.75
raise            raise.ogg                 4.80    -7.21  -20.2  -16.0         
lesson           lesson.ogg                3.25    -6.06  -24.7  -16.0         
ui_satchel       ui_satchel_1.ogg          0.34    -0.78  -24.4  -18.7         
ui_satchel       ui_satchel_2.ogg          0.30    -1.22  -23.7  -18.1         
ui_ledger_open   ui_ledger_open.ogg        0.15    -1.66  -24.5  -18.5         
ui_ledger_close  ui_ledger_close.ogg       0.23    -1.26  -25.1  -19.1         
ui_page          ui_page.ogg               0.43    -1.66  -26.4  -23.5         
town_hammer      town_hammer.ogg           0.59    -7.43  -21.1  -16.0         
town_creak       town_creak_1.ogg          0.66    -7.59  -21.9  -16.0         
town_creak       town_creak_2.ogg          0.83    -6.70  -22.6  -16.1         

62 Ogg files, 2.47 MB
```

## Rebuild

```sh
sudo apt install ffmpeg p7zip-full      # or brew install ffmpeg p7zip
pip install numpy scipy
python3 tools/sounds.py                 # fetches originals into ~/.cache/mmoconcept-sounds, checks hashes, writes game/audio
python3 tools/sounds.py --only=care,raise  # rebuilds just the moonstone sounds; no downloads or 7z needed
python3 tools/sounds.py --verify        # re-measures the committed files
cd game && godot --headless --import
```

Change a sound by editing `tools/sounds_sources.json` (cuts, filters, gains, volumes, pitch spread) and rebuilding. For the moonstone, `wubs` is how many fit in `length` seconds, `root` the pitch in Hz, `open` how bright each wub gets, and the `gain_db` of the two `ghosts` how much of the eerie layer you hear. Every original's SHA-256 is checked; a changed upstream file stops the build. The build is deterministic on one machine.

## Mute and volume

**F8** sound on and off, **F1** quieter, **F2** louder (3 dB steps, −30 to +6 dB). The event log confirms each press. The System window (**Esc**, or the cog) has the same two settings. They were F9 and F10 on the sound branch; F9 and F10 are free since 0.103. The keys do nothing while you type in chat. The choice is kept in `user://client.cfg` under `[sound]`, the same preferences file the online client uses, so it survives restarts in solo and online play. On a Mac keyboard the F keys may need **fn**.

## How it fits the game

`game/audio/soundscape.gd` is one node, added as a child of the Clearing in `coast.tscn` (still the client's world scene: `boot.tscn` changes to it). It reads the manifest and every step it compares what the scene shows with what it showed last step: the stride phase, Balance cooldown, hit flashes, health and care glow of you and nearby travellers; creature flashes, lunges, alertness, health and kind; whether the satchel, ledger or a conversation is open; and new lines in the message log. Four times a second it asks the map (`world/map.gd`, which the client already holds) how far the markers are and the water chart (`sea.gd`) for ocean nearby; each footfall asks for the painted ground. It changes nothing, draws from its own random stream and sends nothing, so seeded results, saves and the protocol are untouched. It removes itself on a dedicated server (the `server` argument or a server package), in headless runs and when Godot falls back to the Dummy audio driver. It listens from just above your traveller, turned with the camera, so left and right match the screen.

It reads eleven names from `coast.gd` (`fight`, `hero`, `motion`, `land`, `camera`, `book`, `panel`, `talk`, `net`, `clock`, `sea`). Since 0.40 an online client is not told its lesson counts, so the lesson cue listens for the ledger's own line instead of counting lessons. If that line is ever removed (a question in [decisions](decisions.md#040--teachers-and-a-shared-discovery)), the lesson ring falls silent with it.

`game/CREDITS.md` and the Oggs are in every export (`include_filter` adds `CREDITS.md`; the Oggs and `sounds.json` are resources). Optionally, the three server presets could add `audio/*` to `exclude_filter` to leave 2.4 MB of sound out of server downloads.

## What was verified (Linux, Godot 4.7.2)

**Blows and voices (23 December, on 0.58.0).** `audio/trace.gd` reported 16 failures on 0.58 and reports none now.

| What the 16 failures were | Count | What was done |
| --- | ---: | --- |
| Kinds nobody had given a voice, or marked as silent | 15 | Four have voices (wolf, bear, fox, marmot). Eleven are written down as silent |
| A listening place by the Aroo that is no longer dry ground | 1 | Moved two metres |

Measured from the game's own output, loudest moment of a swing, before and after:

| | Hit | Miss |
| --- | ---: | ---: |
| Before | −12.6 to −13.2 LUFS | −14.0 to −14.5 LUFS |
| After | −14.3 to −15.0 LUFS | −16.6 to −17.3 LUFS |

Two faults made some hits play as misses outright, and are fixed: any blow on the largest creatures and, from reading the code, any landed blow of a friend online. The trace now checks that a strike follows its swing and is the louder of the two. `tests/blows.gd` covers the timing, and `tests/voyage.gd` hears a whole rat hunt aboard ship. That was alone. In shared play nothing was heard aboard until 2 January 2027, and `tools/born.sh` listens there now.

**Re-fit to the Penobay Reach (22 December, on 0.45.0).** `godot --headless -s audio/trace.gd` (from `game/`, with `XDG_DATA_HOME` set to a fresh folder): 134 checks, 0 failures. Before the change it reported 13 failures. With the old faults put back in a scratch copy, the new trace fails 12 checks.

**Merged with 0.46 and 0.47 (22 December).** 142 checks, 0 failures. Satchel and ledger still sound from the new window. Its Character and Travelers pages open with the satchel's leather, and turning from page to page is silent. 0.46 meant to leave the wind at the Wickless' mouth, but the code that plays the beds never asked how much rock was overhead, so it blew at full strength inside, with birds. Both now stop there, and eight new checks walk in and out. The two that matter fail on the code as it was.

| What the 13 failures were | Count | Checks |
| --- | ---: | --- |
| Faults you would have heard, fixed | 2 | Mill rats had no voice. The hammer had nowhere to play |
| Old test places, moved to today's map | 11 | The north shore, the lagoon (it was compared with that shore), Gloamholt, the Netting quay, Tollboard Bridge, the cobbled streets, two routes to the Highsward, and the footfalls, birds and beds measured there |

Two larger faults were hidden behind the old places, and are fixed too:

- **Pebblewick's walled wind covered the meadows** for 330 to 520 m around the font, with almost no birds. It now fades between 70 and 130 m. The fainter wind behind the pier covered the shore for hundreds of metres; it now fades by 90 m.
- **Moonpool and the Aroo had ocean surf**, over about 11 hectares of bank with no sea near. No beach was missing its surf.

The trace now also checks that every region and spot the soundscape names is on the map, that Moonpool's beach and both rivers have no surf, that the town is left behind along the shore, that a mill rat squeaks in a real fight, that nobody hammers at 23:00, and that the traveller reached each place alive before listening there. It takes its places from map markers, dens and villagers' spots where it can; the banks of the Wend and the Aroo and the walk over the green are coordinates.

Two passes gave: 13 stone footfalls across the green; the hammer 4 and 6 times in a minute in the yard and never by the font; the sign 3 and 5 times in a minute by the font; 24 wooden footfalls along the pier and its ropes 4 times in a minute; soft footfalls every 14–15 frames when running; 4 birds in a minute in the meadow, 210 m east of the font. The place lookup costs about a third less than before.

**From the 0.40.1 merge, not repeated since.**
- **Server.** Started with the `server` argument and the soundscape forced on, the node still removes itself. The dedicated server from source listened normally, opened no sound device and held 254 MB resident 12 s after listening, the same as main without the sound (254 MB).
- **Exported pack.** `--export-pack "Linux client"` holds `CREDITS.md`, `audio/sounds.json` and all 55 imported Oggs.
- Suites: see [the project status](project-status.md) for 0.40.1 with assets.

**Moonstone hum, 22 December.** Two builds gave identical files. In `audio/trace.gd` the care loop starts and fades with the glow and the raise plays once; the listening room plays both.

**An ember’s hum, 24 December (0.62).** In `audio/trace.gd` a held ember is silent, mending hums and stops, light on the lighthouse floor alone is silent, the warm spot hums while a coal is being lit and can’t be heard outside. It is 6 to 13 dB quieter than mending. Nobody has heard it yet: is the warm spot loud enough to notice at all?

**Not verified.** None of this was heard while it was built, and the new fit to the Reach has not been heard since. No Mac, Apple audio or Windows run. Companion footsteps, companion care and a real online raise or lesson were not exercised (the trace is solo; the server's lesson line was emulated by calling the same `log_event`). CPU cost was measured only on Linux; the node uses at most 18 positional and 6 flat voices, the care loop and three streaming beds, and about 300 ground lookups four times a second.

## Mac listening route

Pull `main` in GitHub Desktop and press **F5**. About 12 minutes, solo. Headphones first, then the laptop speakers. **F3** shows your position. On the development panel (**Shift+F12**) are **An hour on**, **Go to a place…** and **Nothing hurts**. Start by day.

1. **By the font, half a minute.** The walled wind, a sign creaking now and then, hardly a bird. Walk across the cobbles: stone underfoot. Is the wind steady, without hiss?
2. **East to the Fighter's Yard**, (1487, 3927). A hammer in short bursts, up to 50 seconds apart. Too often? Too loud? Press **An hour on** until about 20: it should stop. Go on to the next morning.
3. **On east along the road to the meadow**, (1650, 3936). The wind should open out as you pass the last fence, and birds begin. Is the change gradual, and in the right place?
4. **Back to the grain sheds**, (1519, 3995). Turn on **Nothing hurts**, then swing at a mill rat, and at the air beside it. Can you tell a hit from a miss with your eyes shut? Is the blow too wet, too heavy, too loud after the twentieth? It squeaks when hit and when it falls. Is a rat's squeak too small for it?
5. **West to the pier**, (1330, 3928), and out to its end at (1289, 3928). The surf rises over the village's wind, the boards sound as wood, ropes creak. Is this surf too lively for a harbour? Stay a minute: can you hear the four waves repeating?
6. **Go to Moonpool Basin.** Still water, so no surf, only wind and birds. Is that right, or does the shore want a quiet lapping of its own?
7. **Go to the Wickless, the cave mouth.** Press **F** for the torch and walk in. The wind should die away over the first several steps, with no birds inside, and come back as you leave. Is near silence right, or does the cave want a sound of its own?
8. **On foot, the east road beyond the fields**, (2260, 3910). With **Nothing hurts** still on, walk east to the hounds at (2311, 3904). They still have the bristleback's voice. Acceptable or wrong?
9. **F8, F1, F2**, then restart. The setting should survive.

**If you have longer.** Become a Healer at Sella and press **5**. The low wub should swell and fade with the glow. Is it slow and low enough? Eerie, or just gloomy? Can you still hear it on the laptop's own speakers, and does it wear on you over a long heal? Finish a lesson: does the ring feel like the ledger, or like a game reward? Online, let a Healer friend raise you, alone and then two together: the raise should sound once, climbing in three wubs.

Tell me which sound to replace first, which to turn up or down, and whether anything should go entirely.
