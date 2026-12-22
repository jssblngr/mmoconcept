# Sound · first pass

**First feedback from the Mac (22 December).** The creator didn't like the healing bells, so healing and raising now have a low moonstone hum ([why](#choices-and-their-reasons)). The new hum was measured, not heard, before it was handed over; nothing has been said about the other sounds yet.

**The first pass.** Merged into 0.40.1 and re-fitted to the west region: the beds, footfalls and creature voices now follow the region's markers, painted ground and creature kinds (below). Everything below was chosen, cut and mixed by reading descriptions, spectra and loudness meters in a Linux container with no speakers. The wiring is tested; the mix needs your ears on the Mac before it is trusted. Use the [listening route](#mac-listening-route) and the listening room (`game/audio/audition.tscn`, F6 in the editor).

**Creator direction (17 December).** Add sounds now if assets fit the game and vision, with freedom for creative choices. Sound should make the world feel inhabited and help players read what happened without a HUD. Restraint over coverage: if a sound does not clearly fit, leave it out. The [0.36 review](review-0.36.md) noted that much of the remembered atmosphere of games like this comes from sound.

## What you should hear

| Where or when | What plays | Trigger the soundscape watches |
| --- | --- | --- |
| Open country: the farms (Ryebarrow, Lowfold, Sorrelmead), the Highsward and Reedsward, beside the Wend, Gloamholt | Wind over open ground (`bed_country`), a bird call now and then, somewhere 9–22 m away; birds a little more often in Gloamholt | Your nearest region marker; birds every 6–15 s at full density, thinner in town and on the shore |
| Tallowquay: Brassring, Bellward, Threadmarket, Kilnside | The same wind, darker, as if behind walls (`bed_town`). A hammer on an anvil in short bursts in Kilnside's malt yard and in Threadmarket; a sign creaking by the font | Your nearest region marker is one of the four quarters. Each spot sits at the middle of that region's markers |
| The Netting | The town's wind with the harbour's surf over it, and rigging creaking | The Netting's markers, and harbour water nearby |
| The north and south shores, the harbour | Surf (`bed_coast`) | Water that belongs to a shore region (the Netting, the north and south shores) within 48 m: full within 16 m. The Wend and the field ponds bring no surf |
| The lagoon (tile 2_15) | The surf drops to a murmur inside the ring of the pool, and fewer birds | Within about 34 m of the lagoon's centre marker |
| Walking and running | Footfalls on soft ground (grass, earth, sand), on cobbles (stone) and on bridges, piers, the jetty and stepping stones (wood) | The stride phase of your traveller passing each foot's landing, and the painted ground under that foot; louder when running. Companions' footfalls are 6 dB quieter |
| Swinging | `swing` when the blow meets a creature, `miss` (longer, airier) when it meets air | Your Balance cooldown starting a new swing; whether a creature flashes within three steps |
| A blow lands | `hit` on the creature, and on you when bitten | A creature's or traveller's hit flash |
| Rats, hares and stoats | A squeak when struck, a smaller one when one falls | The creature's kind (`rat`, `hare`, `stoat` in `data/creatures.json`), its flash and health |
| Striders, bristlebacks, hounds and mossbacks | A low hiss when one notices you, a snarl on each lunge, a collapse when it falls. An evaded bite gives a quick scuff of cloth (`glance`) | Kind, alert, lunge, health; a lunge that draws no flash on you |
| Crabs | Only the blows: no voice in the library fits a crab | |
| Falling | A soft body thud | Health reaching zero |
| Moonstone care | A low, slow *wub, wub, wub*, almost a hum, a little more than one a second, with something faint and far off drifting over it. It swells while the blue glow lasts and fades after | The care glow on you or on a companion within 14 m |
| A traveller rises by moonstone | The same voice climbing an octave in three wubs, once, whether one Healer raised them or several pressing together | Health returning while the glow is on. A Healer who cannot reach ("Nearly…") plays nothing |
| Satchel, ledger, conversation | Leather for the satchel, a book opening and closing for the ledger, one page turn when a conversation starts (any resident, teacher or Ommet) | The panels opening and closing |
| A lesson completes | One soft low ring, no fanfare, nothing to count | The ledger's line "… lesson completed." in the message log, solo or from the server |
| Untraining | Nothing beyond Ommet's page turn. Losing lessons does not chime; the walk home is silent | |

No music. There is no looping gameplay music, and no CC0 piece was found that clearly fits the sign-in gate (the candidates were synthesised renders), so the gate has only the wind.

## Choices and their reasons

- **Healing is the signature, so it is made, not picked.** No CC0 "heal" sound fitted: the candidates were harp arpeggios or game chimes, which read as rewards. The first version, built from two slowed bells, went the same way: the creator heard "the weird bell sound" and asked for a low, slow "wub wub wub, almost a hum", eerie, "like something coming from a moon... or a moonSTONE" (22 December). It is now synthesised in `tools/sounds.py` with no recording behind it. A hum on a low D opens and closes 18 times in a sixteen-second loop, and two quiet voices far behind it slide between notes a semitone apart, which is where the eeriness comes from. Each heal starts at the beginning of a wub. The raise is the same voice stepping root, fifth and octave at the same pace, so a rescue sounds like care completing rather than a separate effect.
- **The low note has to survive a laptop.** The M1 Air's speakers carry little of a 73 Hz note, so a gentle overdrive adds overtones the ear hears it by. Through a filter standing in for small speakers, the wub keeps its full depth (about 12 dB between open and shut) and the loop measures 3 dB quieter than the bells did, so its volume went up 2 dB.
- **Birds are placed, not baked.** The bird calls are six short phrases played at random points around you, so they thin out in town, on the shore and at the lagoon, and could thin at dusk if a time of day is ever added (there is none now). One line in `soundscape.gd` (`density` in `birds()`) controls it.
- **The town has no hens and no busy bed.** No CC0 hen recording was found. Tallowquay is the country wind filtered as if heard between walls, with two place sounds: a hammer (Kilnside's malt yard and Threadmarket, the working quarters) and a creak (a sign by the font, rigging in the Netting). There is no smithy yet; the positions are the middle of each region's markers, so moving markers moves them. Change the regions in `SPOTS`.
- **Where you are comes from the workshop's own data.** Beds follow the nearest region marker (the regions in `data/names.json`), surf follows painted water near a shore region, the lagoon's quiet follows its centre marker. Nothing is a coordinate in code, so editing tiles and markers in the workshop moves the sound with them. A new region counts as open country until it is added to a list at the top of `soundscape.gd`.
- **Surf is built from four recorded waves.** The longer coastal recordings on OpenGameArt are either non-commercial, river water, or city-park ambience. Four clean single waves are layered at irregular intervals with a quieter, slowed, low-passed layer underneath, so the wash never drops out. Listen for repetition.
- **Footsteps follow the painted ground.** Cobbles sound as stone; deck (bridges, piers, the jetty, logs and stepping stones, which the bake paints as deck) as wood; grass, earth and sand as soft ground (the grass takes were recorded on sand). The stepping stones at Heron Steps therefore sound wooden; a stone deck would need a ground kind the workshop does not have.
- **Creature voices are the weakest part, and now stretched over eight kinds.** The squeaky rat is a real rat recording edited by qubodup; it also stands in for hares and stoats. The bristleback's hiss, lunge and collapse are from rubberduck's creature pack, pitched down; they now also voice striders, hounds and mossbacks, by kind, so a hound sounds like a bristleback. Crabs are silent apart from the blows. These are the first sounds to replace, or to give a pitch per kind, once you have heard them. Voices go by the kind in `data/creatures.json`, never by display name or variant, and a new kind is silent until it is added to `VOICES`.

## Library and provenance

26 sounds, 55 Ogg Vorbis files (mono for positional sounds, stereo for the three beds), 2,404,056 bytes. The whole `game/audio` folder, with import files, scripts, the manifest and the listening room, is 2.49 MB. `care` and `raise` are original to this project. Every other source is CC0 1.0 as shown on its own OpenGameArt page, checked on 17 December 2026, the date fetched. Kenney asks for optional credit; nobody requires it. The manifest `game/audio/sounds.json` carries the same fields per sound (title, author, page, URL, licence, SHA-256, date fetched, changes).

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
| `hit` | 3 | [Thwack Sounds](https://opengameart.org/content/thwack-sounds) · AntumDeluge (Jordan Irwin) | Low-passed at 5 kHz to soften the slap, normalised. |
| `glance` | 2 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | High-passed at 120 Hz, normalised. |
| `fall` | 1 | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) · Kenney | Dropped leather pitched down three semitones and low-passed at 4 kHz so it reads as a body settling, normalised. |
| `rat_hurt` | 1 | [Squeaky Rat](https://opengameart.org/content/squeaky-rat) · qubodup | Low-passed at 9 kHz, normalised. |
| `rat_die` | 1 | [Squeaky Rat](https://opengameart.org/content/squeaky-rat) · qubodup | Low-passed at 9 kHz, normalised. |
| `bristle_stir` | 1 | [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) · rubberduck | Pitched down about four semitones, low-passed at 6 kHz, normalised. |
| `bristle_bite` | 1 | [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) · rubberduck | Pitched down about three semitones, low-passed at 6.5 kHz, normalised. |
| `bristle_die` | 1 | [80 CC0 creture SFX #2](https://opengameart.org/content/80-cc0-creture-sfx-2) · rubberduck | Pitched down about three and a half semitones, low-passed at 5 kHz, normalised. |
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

55 Ogg files, 2.40 MB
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

**F8** sound on and off, **F1** quieter, **F2** louder (3 dB steps, −30 to +6 dB). The event log confirms each press. They were F9 and F10 on the sound branch; since 0.38c those keys are the solo region jump and (0.40) the development helper. The keys do nothing while you type in chat. The choice is kept in `user://client.cfg` under `[sound]`, the same preferences file the online client uses, so it survives restarts in solo and online play. On a Mac keyboard the F keys may need **fn**.

## How it fits the game

`game/audio/soundscape.gd` is one node, added as a child of the Clearing in `coast.tscn` (still the client's world scene: `boot.tscn` changes to it). It reads the manifest and every step it compares what the scene shows with what it showed last step: the stride phase, Balance cooldown, hit flashes, health and care glow of you and nearby travellers; creature flashes, lunges, alertness, health and kind; whether the satchel, ledger or a conversation is open; and new lines in the message log. Four times a second it asks the region's map (`world/map.gd`, which the client already holds) for the nearest region marker and for painted water nearby; each footfall asks for the painted ground. It changes nothing, draws from its own random stream and sends nothing, so seeded results, saves and the protocol are untouched. It removes itself on a dedicated server (the `server` argument or a server package), in headless runs and when Godot falls back to the Dummy audio driver. It listens from just above your traveller, turned with the camera, so left and right match the screen.

It reads nine names from `coast.gd` (`fight`, `hero`, `motion`, `land`, `camera`, `book`, `panel`, `talk`, `net`); all still exist in 0.40.1. Since 0.40 an online client is not told its lesson counts, so the lesson cue listens for the ledger's own line instead of counting lessons. If that line is ever removed (a question in [decisions](decisions.md#040--teachers-and-a-shared-discovery)), the lesson ring falls silent with it.

`game/CREDITS.md` and the Oggs are in every export (`include_filter` adds `CREDITS.md`; the Oggs and `sounds.json` are resources). Optionally, the three server presets could add `audio/*` to `exclude_filter` to leave 2.4 MB of sound out of server downloads.

## What was verified (Linux, Godot 4.7.2)

**Re-fit to 0.40.1.**
- **Triggers.** `godot --headless -s audio/trace.gd` (from `game/`, with `XDG_DATA_HOME` set to a fresh folder): 98 checks, 0 failures. A headless scene drops the soundscape; forced on, it walks the west region solo. Beds: the font all town; the north shore 0.96 surf; the Netting quay full surf with the town behind it; the lagoon's centre 0.3 surf; the Highsward, Ryebarrow, the Wend bank and Gloamholt all country with no surf (the river brings none). Every creature kind in `data/creatures.json` has a voice entry and every creature in the west has a kind. Surfaces: cobbles by the font stone, Tollboard Bridge's deck wood, the Highsward soft. The walk to the Kilnside malt yard gave 29 stone and 37 soft footfalls; four rats gave four hits, four swings and four death squeaks, never a bristleback sound; a minute in the malt yard, Kilnside's hammer 5–6 times and no birds; a minute by the font, the sign 4–6 times and no hammer; satchel, ledger and conversation in order; a solo lesson and two server-style lesson lines gave one cue each, another log line none; the care loop starts and fades; untraining (Ommet's two steps) unpicked the lessons and sent the traveller home without a lesson, fall or footfall sound; the farm-edge bristleback hissed, snarled on each lunge, landed bites and the weakened traveller fell once; a fall beyond reach plays nothing, the rise plays the raise once; Tollboard Bridge gave 7 wooden footfalls; soft footfalls every 14–15 frames when running; 3–5 birds in a minute on the Highsward.
- **Server.** Started with the `server` argument and the soundscape forced on, the node still removes itself. The dedicated server from source listened normally, opened no sound device and held 254 MB resident 12 s after listening, the same as main without the sound (254 MB).
- **Exported pack.** `--export-pack "Linux client"` holds `CREDITS.md`, `audio/sounds.json` and all 55 imported Oggs.
- Suites: see [the project status](project-status.md) for 0.40.1 with assets.

**Moonstone hum, 22 December.** Two builds gave identical files. In `audio/trace.gd` the care loop starts and fades with the glow and the raise plays once; the listening room plays both. Thirteen other checks in that script fail, the same ones with and without this change: they expect the old west region's places, and `mill_rat` has no entry in `VOICES`.

**Not verified.** None of this was heard while it was built. No Mac, Apple audio or Windows run. Companion footsteps, companion care and a real online raise or lesson were not exercised (the trace is solo; the server's lesson line was emulated by calling the same `log_event`). CPU cost was not measured; the node uses at most 18 positional and 6 flat voices, the care loop and three streaming beds, and about 300 ground lookups four times a second.

## Mac listening route

Pull, press F5. Headphones first, then the laptop speakers. North is up on the [overview](art/west-overview.png). F9 jumps between named regions in solo play if you want to skip a walk.

1. **Stand by the font in Brassring for half a minute.** The walled wind, a sign creaking now and then, no birds. Is the wind steady without hiss?
2. **Walk about 100 m east along the East Road into Kilnside** and stand in the malt yard south of the road. A hammer in short bursts. Too frequent? Too loud? Hunt the granary rats: swing, hit, squeak. Wait for a miss.
3. **West through Threadmarket to the Netting** (the harbour). Cobbles under your feet should sound as stone; on the quay the surf rises over the town's wind; the pier and jetty planks sound as wood. Does the harbour sound like a harbour, or too much like open sea?
4. **North along the shore to the lagoon** (tile 2_15). The surf should be full on the beach and drop to a murmur inside the pool's ring. Wait a minute on the beach: can you hear the four waves repeating?
5. **East through the Ryebarrow farms to the Highsward.** Open wind, birds every so often, soft footfalls. Strike a reed stoat in the Reedsward or let a grey strider chase you: stoats squeak; a strider hisses when it sees you and snarls as it lunges. Do these fit, or do they sound like a person voicing a creature?
6. **The East Road to Tollboard Bridge.** Wooden steps on the bridge; the Wend beside you brings no surf. Look at the mossback across the bridge from a safe distance: a hiss when it turns to you.
7. **Into Gloamholt.** Birds a little more often under the trees. A hound's voice is the bristleback's: acceptable or wrong?
8. **Become a Healer at Sella, equip the stone, press M.** The low wub should swell and fade with the glow. Is it slow and low enough? Eerie, or just gloomy? Can you still hear it on the laptop's own speakers, and does it wear on you over a long heal?
9. **Press I, L, then speak to a teacher. Finish a lesson.** Are the interface sounds quiet enough? Does the lesson ring feel like the ledger, or like a game reward?
10. **Online, with a Healer friend:** fall to the Holt hounds and let the Healer raise you, alone and then two Healers together. The raise should sound once, climbing in three wubs, as care completing. Finish a lesson online: the ring should still come.
11. **F8, F1, F2.** Check the setting survives a restart, and that F9 and F10 still jump and place the helper.

Tell me which sound to replace first, which to turn up or down, and whether anything should go entirely.
