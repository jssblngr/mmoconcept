# What Kettlewick should inherit from Clan Lord

**Design review of The Clearing, POC 0.32 · Proposals for discussion**

See also [our notes on two stories from the Clan Lord manual](manual-inspiration.md), on getting lost, looking for a friend and making a world.

Keep the first healer next. Change what counts as success by the first expedition. **A player should be able to come home with something another player will want to ask them about.** A way home, a useful diagnosis, a trick for crossing a dangerous place or the name of someone who knows more would all count. Then test whether that knowledge survives the original party logging off.

The [vision](https://github.com/jssblngr/mmoconcept/blob/main/docs/vision.md) already says discovery should change what people can do together. The [roadmap](https://github.com/jssblngr/mmoconcept/blob/main/docs/roadmap.md) asks whether companions make a risky journey easier. Two attackers killing the same spider faster could pass that test. It would tell us very little about the part of Clan Lord worth inheriting.

## The most useful story in the archive

Read *Trillbane* alongside *PathfindingPath* and *AlchemistsFolly*. Players had encountered a teacher through books before meeting him. Mystics located him on earlier trips. An account dated 48 Winter, 568 describes two groups, EAT and PAG, securing a hut and reviving him. He explained where the scattered books came from, led accomplished explorers along a path they had missed, disparaged the town's libraries and taught advanced students in town.

That last detail about the libraries matters. Someone who thinks the town barely qualifies as a town has a life and standards outside the player's advancement. And a book found weeks earlier has become a piece of somebody's biography. An explorer, a healer and a student who stayed in town could each tell a different true part of the same story.

The encyclopedia itself extends the game. The editor of *AlchemistsFolly* describes a night opening and a maze ending in rubble, expresses doubt about an exit requirement and directs the reader to Yor. *Yor* identifies an expedition organizer, then gives space to Pauly's account of their exile. **The reference manual points to a person.** Preserve room for that exchange even when players have published the map. Give a guide something to observe today, explain and demonstrate. Keep controls, danger warnings and the consequences of permanent choices clear.

These accounts don't tell us how much was scripted, improvised by staff or embellished in retelling. A small team can reproduce the connection between discoveries with a few authored world states. Continuous live staffing would be a dangerous assumption.

## What the other entries change

| Evidence from the ZIP | Design implication for The Clearing |
|---|---|
| *RedHealingSalve* distinguishes who can make a treatment, apply it and benefit while fallen. A healer can bring a severe injury within reach. *BunchOfDarkBerries* describes poisoning that interferes with ordinary healing. | Separate recognizing a problem, improving it and completing a rescue. Start with injury alone. A novice who recognizes a limit can still organize help. Avoid adding opaque exceptions until ordinary care reads clearly. |
| *LuminescentSalve* ties a cure to the rescue of Fat Alice. The same preparation could be given away or sold. | Let an expedition change what the town knows how to do. Leave players free to turn a valuable service into a gift. Paying automatically for every kindness would remove that choice. |
| *Suncrystal* makes clan communication an object with a history. *SunstoneTuning* describes specialist costs, a more expensive wandering provider and a cost-sharing guild that became largely inactive. | A service can create an institution, and institutions can fade. At 20–100 concurrent players, retain a dependable alternative. Keep basic speech and calls for help accessible. The entries quote different prices for related services, so they offer no reliable exchange rate. |
| *ShelkasWell* connects a caretaker's name to two approaches and danger for the young. *MysticAcademy* remembers a move, a landslide and repairs. | Revisit the blue well and malt house before building another settlement. Let a later route reveal why someone maintains the well. Leave a visible repair behind so an old resident can explain it to a newcomer. |
| *BlindAmphibia* distinguishes noticing prey at close range from resisting injury. *Dews* says some creatures grow after killing exiles. *EtherealIncursion* describes recurring trouble that can become temporary passage. | Make field observation useful. Start with one readable behavior and a safe way to test it. Save changing threats for later. Escalation after deaths could make the rescue party face a runaway problem. |
| *MatMagond* offers a reversible refusal to skin creatures even at financial cost. *Erthron* records a community judgment that other instructors made his lessons unattractive. | Let teachers express values and habits as well as efficiency. Check whether Bram's alternatives produce different decisions in the field. Treat the editor's opinion about popularity as testimony, not telemetry. |
| *OrderOfTheWhiteElephant* records votes, rescue work and a regular open hunt. *HelTreeOrder* welcomes unprofessioned explorers and recognizes outside friends. *OtherGroups*, *BlackUnicorn* and *SilverDrake* document informal groups, elaborate internal roles and a split over governance. | Support a recurring invitation and a guest before designing guild ranks. A friend should be able to lead tonight's walk without changing allegiance. Leave group governance open. |
| *Azriel* is known for maps and a journal. *Tonle* is a ranger remembered for music. *EighthCircleHealers* records names and dates. *SuperChicken* describes a foot-grabbing custom and a donated, horn-tooting monument. | Give people ways to be known outside profession or power. Preserve an odd local custom alongside serious achievements. A dated first crossing is easy to record. A joke worth commemorating has to come from the players. |

## Proposed first expedition · The sound under the malt house

An original experiment using the [existing playtest route](https://github.com/jssblngr/mmoconcept/blob/main/docs/project-status.md). All new geography, dialogue and rules below are proposals.

**On the common.** Sella hears the well knock twice whenever the old mill channel drains. Nib insists the noise is coming from beneath the ruined malt house. Both have heard the same thing from opposite ends. Give each one a practical concern. Sella wants the water clear, Nib wants to know why the old sieve keeps catching blue thread. Let the player walk away without accepting a quest.

**On the way out.** A wet line on the masonry visibly recedes as the knocking sounds. A short crossing opens under the malt house. A longer bank route remains available. Show the state in sound, motion and text. For testing, let the host set either state. Avoid making people wait for a clock. Anyone can recognize the crossing. A later pathfinding lesson could let someone hold it open for the last traveler. A beginner watching the water can be useful to a veteran.

**When something goes wrong.** A companion hurt near the northern approach can be tended in the field. A lightly fallen traveler can be raised once that feature exists. For a severe fall, show both players the same practical verdict and let the novice relay the nearest landmark. Test a one-use dressing that improves a borderline injury once. A deeply injured traveler still needs advanced care or departure. Never strand the party behind a closed crossing. No compulsory injury, designated party leader or third player.

**On return.** The party finds a sieve frame patched with the same blue thread. After they show it to Nib, Sella hangs the repaired frame by the well. Someone arriving later can inspect the repair, hear Sella's account and go investigate the channel themselves. The first party gets a story. Later parties keep the discovery and a reason to go. Prototype this with one shared flag and two lines of dialogue. Defer durable attribution until identity is trustworthy.

**A second visit.** Switch the water state. Ask yesterday's novice to take a stranger across. A memorized instruction to turn left should be less useful than knowing what the waterline means. If both routes feel equivalent, change exposure or travel time before offering a special reward.

## Development order and tests

1. **0.32 baseline.** Keep the approved movement feel and solo F5. Try describing the way from the common to the spider while steering and speaking. Record where a listener gets lost. Improve a landmark before adding navigation UI.
2. **0.33 first healer.** Keep the server in charge of intent, contact and cost. Compare passing a healthy neighbor, helping an injured one, pressing P beside them and breaking contact. Both screens should agree on who helped, what changed and why care stopped. Check that crowding the inn cannot spend Health or Spirit accidentally. Keep Sella useful for safe recovery. A wound-only prototype is enough here.
3. **0.34 identity.** Offer a reversible practice encounter before the permanent profession decision. Let a Traveller learn the water cue. Compare a Fighter protecting space with a Healer spending personal resources. Ask each player what the other did that changed their own decision. Preserve the existing reset rules.
4. **0.35 expedition.** Try the two routes with a pair, then a solo traveler. Stage light and severe falls separately once raising exists. With nobody else online, check the way home and explicit departure. Keep the current free return as a control before introducing the confirmed eventual experience cost. Do not tune a penalty around time spent waiting for an unavailable healer.
5. **0.36 discovery.** Add the repair and run the second visit. Compare a group given a screenshot of the route with one taught the water cue. Can both recover when conditions change? Can a late arrival explain why the frame hangs there?
6. **0.37 economy.** Test a voluntary contribution of dusk silk toward a spare field dressing. Compare selling it to Nib for four glints with giving it up for a future trip. Supply the first practice dressing independently. The [economy](https://github.com/jssblngr/mmoconcept/blob/main/docs/economy.md) currently gives one shared bundle to the first gatherer, with a 22% silk chance per bristleback. Five kills still give about a 29% chance of no silk. A mandatory drop would confound the rescue test. Start with a direct hand-in and no resale. Watch who controls the bundle and whether the healer bears every cost.
7. **0.38 community.** Try an open walk departing from the well with a named host and one guest. Ask who they would seek out again and why. Only add a persistent notice board if arranging a repeat trip proves difficult. Require consent for public credit and defer permanent firsts until 0.39 identity work.

### A test that can disprove the idea

Run three short sessions with rotating roles. First let two strangers hunt normally. Then give them the crossing and a wounded companion with the same combat rewards. Finally replace the experienced player with a newcomer and change the water. Observe unprompted warnings, changes of route, offers of help and whether the returning player teaches the cue. Ask afterward what each person remembers about the other. Record failures as well as good stories.

If everyone follows the strongest fighter, give the observer a better view of the cue. If everyone deliberately takes damage for practice, credit meaningful support once per encounter and test idle proximity, overhealing and repeated trivial injury. If players only interact because the route locks them out, reopen the alternative. If the experience is memorable without a special payout, build another place with its own history before expanding the reward system.

## Evidence and limits

I indexed all 762 HTML files by filename and extracted their text for searching. 740 are Entry pages, including lists and stubs. Three yielded no body words and 23 had fewer than ten, including those three. I selected 25 for closer reading. The separate working CSV identifies them with “focus”, gives paths in the supplied ZIP, inferred original addresses, page modification labels and outgoing entry references. References can point beyond this download. Modification dates are not capture dates. No replay URLs were established for this ZIP.

The project's [earlier research](https://github.com/jssblngr/mmoconcept/blob/main/docs/puddleopedia.md) covers Moonstone, Healing Messages and Trainer Messages. Those standalone entries are absent here. This sample adds treatment options, teacher choices and social history. It does not settle self-healing costs, injury formulas, repeated damage while fallen, departure losses, untraining penalties or experience sharing. Keep those decisions separate from historical claims. The archive also cannot establish that no later MMO offered similar mechanics. Its strongest evidence is how these particular people connected them.
