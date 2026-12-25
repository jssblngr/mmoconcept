# Progress

*Kept by the planning session. Newest first. [The build spec](build.md) · [Back to the overview](README.md).*

| Package | State | Branch | On `main` |
| --- | --- | --- | --- |
| **M0** Hands | Built, reviewed | `claude/making-hands` | 0.50.0 |
| **M1** [Fishing](fishing.md) | Played by the creator, simplified. Skill and gear not built | `claude/determined-bell-i1xztb` | 0.52.0, 0.53.1. The simple one: 0.72.0 |
| **M2** [Felling and splitting](felling.md) | Played by the creator, simplified | `claude/determined-bell-i1xztb` | 0.53.0, 0.53.1. The simple one: 0.72.0 |
| **M3** [The forge](forge.md) | Played by the creator, simplified | `claude/determined-bell-i1xztb` | 0.51.0, 0.53.1. The simple one: 0.72.0 |
| **M4** Goods that remember | Built, reviewed, accepted. Held for M5 | `claude/making-goods` | Not yet, on purpose |
| **M5** and later | Wait for [the gate](build.md#the-gate) | | |

## Log

**25 December.** The creator played all three. Too hard, too complicated, and too clunky: [their words](../decisions.md#25-december--making-things-simpler). Rebuilt, and merged as 0.72.0, protocol 62, at their word, before anybody had tried it on a Mac. Felling is E and E. At the forge every hot blow helps. Fishing is cast, hook, and follow the arrows left and right. Their pages are rewritten to match.

**23 December.** *Added by the map’s session.* The creator had [the world map and signposts](../project-status.md) merged, as 0.55.0, protocol 46. The next merge is protocol 47. Nothing under `making/` changed. Goods for sale now turn by the page when a window would overflow, which Tarn’s did.

**23 December.** *Added by the water's session.* The creator asked for the [clear water](../project-status.md) to be merged with fishing in mind. Version 0.54.0 and protocol 45 stay. Nothing under `making/` changed. The same simulated anglers were run on `main` before and after, by day and by night, and the pictures compared at every sign an angler reads. Three things were changed for fishing: the scenery fish keep out of every fishing water, deep water is lighter after dark so that shadows show, and the moon in the water dims while your line is out. A new water in `making.json` clears itself of scenery fish. **For you to decide:** people can now see the bed, and `Water.depth` is a different depth from the one they see (`Sea.bed`).

**23 December.** *Added by the hive's session.* The creator had the Redjaw Hive merged, as 0.54.0, protocol 45. The next merge is protocol 46. Saves with fish and saves with redjaw goods now open in the same game, so the hive is no longer a reason to hold M4. Snapshots end with one more byte, for rare finds, and 8 more for each find in sight. **E** goes to a bundle first, then a rare find, a resident, and a work.

**23 December.** 0.53.1, protocol 44: all three activities, fairer to a first try. What the middling player and the films changed:
- **Fishing.** The old one makes for open water when it is hooked, 7 to 9 m that can't be turned, and has to be won back. Turning a fish sets the hook again, so somebody late but right lands about seven in ten of the mackerel they play out, where it was two in ten. A fresh fish bolts at your feet and a tired one can be landed. Fixed as well: at the inner corner of the pier head a fish could jump 20 m in an instant.
- **Felling.** The axe was ready before anybody could see where the next chip was, so only one blow in four could meet it. Blows are now at least 1.2 s apart. Leaning on the split slows it, so there is time to answer. Middling fells a tree in about 50 s instead of 82, and gets a true billet from 54 trees in 64 instead of 18 in 32. Careful takes 27 s, four longer than before.
- **The forge.** Long, lean bars had too little metal in the eye, and no blow could bring any there, so those bars ended badly whatever was tried. You can now strike the end of the bar, and it swells where it is brightest. Nobody's first bar is a lean one. After a heat that gained nothing the smith says what is wrong. Middling gets 0.64 of the way to the chalk on the first bar and 0.74 on the third, where it was 0.60 and 0.57.
Checked by the planning session on the merged code: the seven core suites, life, content, wire, night, chunking, folk, satchel, training, accounts, sharing, select, `hands`, `fishing`, `felling`, `forge`, `hands.sh`, `fishing.sh`, `forge.sh`, `online.sh` and `shared.sh`. Five people did nonsense at the forge for 60,000 ticks and at both waters for 90,000, before the last change to fishing's words, without a fault. Filmed and watched: a middling feller's whole tree, a middling smith's first bar to the quench and part of the second, and 75 seconds of the old one from the theft to *too heavy to lift up here*.
**Known:** a careful angler lands pollock more slowly at 150 ms, 6 where it was 8, which misses the target. None that were played out got away. Splitting is easier for careless players too: 11 trees in 18, where it was 2 in 21.

**23 December.** A new test for every activity: the **middling** player, with the right idea, half a second slow, a little off in aim and surprised now and then. The careful and careless robots had both looked fine in fishing, but this one lost four in five of the mackerel it hooked, nearly always because one surprised second worked the hook loose. It is the best guess there is at a person's first try, so it is now [part of what finished means](build.md#finished-means), with a film of a whole round. The forge and felling were then measured with it, and it found a real fault in each.

**23 December.** M2 Felling and splitting merged as 0.53.0, protocol 43. Four ash trees behind the tavern. Chase the loose chip round the notch, cut the back while the tree leans away, get clear, then open the log along its grain. Its builder's simulated players, 24 trees each: careful ones took 23 s, laid the tree 8° off and split all 24 true. Careless ones took 77 s, were 38° off and split two. With 150 ms of delay careful ones did as well.
Checked again by the planning session on the merged code: the seven core suites, life, content, wire, night, chunking, folk, satchel, training, accounts, sharing, `hands`, `forge`, `felling`, `shared.sh`, `online.sh`, `hands.sh`, `forge.sh` and `fishing.sh`. The `fishing` suite was run on it afterwards and passed. Five people did nonsense in the stand for 84,000 ticks over the two versions without a fault. A whole tree was filmed twice, before and after the changes below.
**What the first film changed.** At the distance a player is really at, the cut could hardly be seen. Now the camera comes near for whoever is cutting and draws back as the tree wakes, the trunk fades above the cut so you look down on the face of it, and the loose chip is bright and never hidden.
**Accepted changes to the design:** you stand at the tree and shuffle round it, the loose chip gives the rhythm, the back cut gapes and closes on the blade, and heaps of brushwood give you something to aim for.
**For the creator to judge:** those four trees fade and thin when they are in the way, which goes against [opaque scenery](../movement.md#experimental-camera-and-terrain). The chip is large and bright, more like a game piece than a splinter. During the split a neighbouring trunk can still cover you for a moment.

**23 December.** Two faults in fishing, found by watching more films after it was merged. A flounder can be pulled to your feet and lie there for eight seconds while the words say to pull and nothing happens. And the old one, once hooked, fights in one small patch beside the pier when it should take line. Its builder is repairing both.

**23 December.** M1 Fishing merged as 0.52.0, protocol 42. Three waters, six kinds of fish with four ways of biting, and one old one with habits to find out. The rule of the fight is that the fish goes where you pull, and you can only pull: straight against a run the line frays, across it the fish turns. Its builder's simulated anglers landed 99 fish playing carefully, 29 playing carelessly and none by hammering, and 96 carefully with 150 ms of delay.
Checked again by the planning session on the merged code: the seven core suites, life, content, wire, night, chunking, folk, satchel, training, accounts, sharing, `hands`, `forge`, `fishing`, `shared.sh`, `online.sh`, `hands.sh`, and `fishing.sh` with a real server and two clients. Five people did nonsense at both waters for 68,000 ticks, a quarter of them with a fish on, without a fault. Two catches were filmed in the running game: a mackerel from the beach, and the old one from the pier head.
**Accepted changes to the design:** pier and beach are one water, so that a fish can be walked ashore and a friend below can lift it out. The river spot is on the west bank. Holding straight against a run works the hook loose, because without that the dull way won. The old one takes a small fish you have hooked, not bread, and isn't yet a little wiser each time.
**Known:** a full pier costs the server more than anything else so far, 0.18 to 0.27 ms a tick with six fighting at once. That is fine for now, and the first place to look if a busy server slows. A save that holds one of the new fish can't be opened by the hive branch, which doesn't know them. Sell the fish to Nib before switching.

**23 December.** M2 Felling went back to its builder for one more round. The rules are accepted. Filmed at the distance a player is really at, the cut was hard to see: from the far side the trunk turned into a sieve in front of it, and the tree's own shadow hid the rest.

**23 December.** M3 The forge merged as 0.51.0, protocol 41. One bar, one axe head, nothing saved. Its builder measured careful smiths at 0.79 of the way to the chalk, careless ones at 0.25 and hammering at 0.
Checked again by the planning session on the merged code: the seven core suites, life, content, wire, night, chunking, satchel, `hands`, `forge`, `shared.sh`, and `forge.sh` with a real server and two clients, also with 75 ms each way and 3% lost. Five people did nonsense at it for 55,000 ticks without a fault. A whole bar was also filmed in the running game, played through a real cursor and the E key.
**Found by filming it:** the message box was made for short lines, so the teaching lines ran out of it and under the prompt. It now wraps, for the whole game, and long lines stay up for as long as they take to read. The steam of every quench ended in a white flash. That is gone too. The film tool is [in the repository](hands.md#films) for the next activities.
**Known:** `shared.sh` failed once in four runs on "authority patrols away from players". Creatures wander at random and one strayed too far. Felling's builder saw the same 6 times in 400 on untouched code.
**Accepted changes to the design:** the smith stands still, the forge stands on the open side of the yard and not at the old anvil, and the camera comes near while you work.

**23 December.** M4 brought up to date with 0.50.0 (`c049399c`), still held. Its builder found that a made thing a work handed to somebody with a full satchel would have been lost with the pile. It now comes back to them if nobody takes it. Before it merges at M5: run online, accounts, sharing and select again, test solo's side of a full satchel, and raise the protocol.

**23 December.** M0 merged as 0.50.0, protocol 40. Nothing new to see: `making.json` is empty until the first activity. Passed on the merged code: the seven core suites, life, content, lagoon, wire, night, satchel, its own suite, `shared.sh`, and `hands.sh` with a real server and two clients. A separate test had five people do random and nonsensical things at two works for 90,000 ticks without a fault. M1, M2 and M3 started, each in its own session.
**Already failing before any of this, and still:** the `relief`, `walls`, `west`, `expedition` and `delivery` suites, as both builders found on untouched code.

**23 December.** M4 accepted. A satchel can hold an axe that says who made it and how well. Passed: the seven core suites, life, shared, online, accounts, sharing, select, content, satchel, wire and its own. A separate test put three travellers through 12,000 random actions, and no made thing was lost or doubled. Held back from `main` because the hive branch can't open its saves and nothing uses it yet.
**Known gap:** a server that stops at exactly the wrong moment while a thing changes hands can leave two of it, never none. M7 closes it.

**23 December.** M0 and M4 started, each in its own session.

**23 December.** The build spec and [the game in each craft](play.md) are written. The seven core suites, `content`, `settlement`, `respawn`, `satchel` and `training` pass on the starting point (0.48.0).
