# Building it

*Implementation spec, started 23 December 2026. [Progress](progress.md) says what is done. **Spoilers.** [Back to the overview](README.md).*

The [overview](README.md) says what the crafting system is and [the game in each craft](play.md) says how it should feel. This page turns them into pieces of work that separate sessions can build without getting in each other's way.

## How the work is run

- **One planning session** owns this page, the order, the shared contracts, version numbers and `main`. It reviews every branch and is the only one that merges.
- **One builder session for each package.** It gets a brief, works on its own branch, and reports back when it is finished or stuck.
- **The creator** plays what reaches `main` and decides whether it is good. Nothing is stacked on a mechanic that nobody has enjoyed yet: see [the gate](#the-gate).

## Packages

| | Package | Needs | What the creator can do afterwards |
| --- | --- | --- | --- |
| **M0** | [Hands](#m0--hands), the shared groundwork | – | Nothing new to see |
| **M1** | [Fishing](#m1--fishing) | M0 | Catch, fight and land fish at three waters |
| **M2** | [Felling and splitting](#m2--felling-and-splitting) | M0 | Drop a tree where they want it, and split it |
| **M3** | [The forge](#m3--the-forge) | M0 | Beat a bar into an axe head |
| **M4** | [Goods that remember](#m4--goods-that-remember) | – | See who made a thing, and how well |
| | **The gate:** the creator plays M1, M2 and M3 | | |
| **M5** | The first proof: benches that remember, the axe as a second weapon, the cage lantern, whetstones | M1–M4, the gate | Make an axe with a friend, use it, dull it, sharpen it |
| **M6** | The hearth: one shared pot, salt, rations. Fish finally get eaten | M5 | Eat together before setting out |
| **M7** | Town shelf, notice board, safe exchanges (SQLite) | M5 | Sell to someone who isn't there |
| **M8+** | The guilds, one at a time, in the [agreed order](README.md#order-of-work) | M7 | |

M1 to M4 can be built at the same time. M0 comes first and is deliberately small.

### The gate

M5 and everything after it build on the feel of M1 to M3. **They wait until the creator has played those three.** If the tenth tree is dull we change the tree, not the plan around it.

## The rules of the seam

These are the contracts that let packages be built apart. Changing one is the planning session's decision.

### One activity, one file, three users

The rules of an activity live in one class that knows nothing of nodes, drawing or the network, as `lagoon.gd` does today. The server runs it in shared play. The solo game runs the same class. Tests run it directly. **A client never decides anything:** it sends steering and presses, and draws what it is told.

```
game/making/
  work.gd         base class: one place where something is being done
  hands.gd        finds, runs and ends works; used by world.gd and coast.gd
  <activity>.gd   the rules of one activity, extends work.gd
  <activity>_view.gd   how it looks and sounds on a client
game/data/making.json   where the works are, and their tuning
```

A **work** is a thing in the world that anyone near can see and several people can have their hands on: one tree, one anvil, one stretch of water. It is not a private window.

**The exact calls are in [M0 · Hands](hands.md#the-calls)**, with a complete small example that the tests run. That page is the contract now. In short:

- A **work** says what E would do (`offer`, `says`), who may start (`refuses`), takes presses, steps every tick with everyone at it, says which circles block walking (`solids`), what anyone may see (`shown`) and what only one person is told (`mine`).
- A **hand** is one person: where they are, where the cursor pulls and how hard, whether they are walking, their Balance and Health. A work changes a person only through its calls: `say`, `give`, `spend`, `hurt`, `turn`, `tell`, `tow`.
- **`air`** is the world just now: hour, moon, tide, the current and depth of water, and everyone near a place.
- **`heading` arrives even when the person is standing still.** Steering packets already carry it with its length. That is how aim and strength reach the server with no new messages.
- **Once somebody is at a work, E belongs to it.** Before that, piles and residents come first.

### The wire

- Client to server: the existing request, `verb = "work"`, `id` = the work, `key` = `begin`, `press` or `leave`. Nothing else, and no positions, results or timings from the client.
- Server to client: one new message, `S_WORK`, ten times a second to anyone with a work within sight: the tick, `shown()` for each work near and `mine()` for their own. **The snapshot layout doesn't change.** It travels in a datagram of its own and must fit one in a busy place (`Protocol.DATAGRAM`), so a work stays under 200 bytes.
- A moment that needs an answer stays open for at least 1.0 s on the server, plus the person's measured delay up to 0.25 s.
- Works end cleanly when someone walks off, is attacked, falls, disconnects or the server restarts.

### Places come from data, not tiles

Works stand where `making.json` puts them. **Don't edit world tiles**: other sessions are changing them, and a changed tile changes the digest that clients and server must agree on. Check that every place is reachable in `tests/content.gd`.

### Goods

- **One tree, patch, catch or batch gives one grade.** Creatures drop sound goods. Measured in M4: with every good in three grades, a satchel of eight holds a third of what it does today.
- **Fishing, felling and the forge add plain goods only.** Grades, leanings and makers arrive with M4.

### Numbers

| Belongs to the planning session | |
| --- | --- |
| `config/version` and `PROTOCOL` | Crafting uses versions from **0.50** and protocols from **40**, so the hive branch could keep counting from 22. It merged on 23 December as 0.54.0, protocol 45, and there is one count again. Set at merge. Builders leave both alone |
| Save version | Only M4 changes it, to **14** |
| `project-status.md`, `roadmap.md`, `decisions.md`, `player-guide.md`, `README.md` pages | Builders don't edit these. Each writes its own page, `docs/crafting/<package>.md`: what was built, how to tune it, what was tested, the Mac route, what is missing |

### Who may touch what

Shared files are where parallel work collides, so each has one owner.

| Files | Owner |
| --- | --- |
| `game/world.gd`, `coast.gd`, `shared.gd`, `protocol.gd`, `server/host.gd` | M0. Afterwards: ask the planning session |
| `game/wardrobe.gd`, `archive.gd`, `satchel.gd` | M4 |
| `game/services.gd` | M1, for Tarn's loan only |
| `game/making/<activity>*`, its tests, its own block in `making.json` | That activity's builder |
| `game/data/items.json`, `residents.json`, `voices.json`, `hints.json` | Anyone may add rows. Never reorder or rename |
| `game/art/water*`, `sea.gd`, `world/tiles/`, `world/baked/`, `world/water.png` | Other sessions. Read only |

## Finished means

Every package, before it reports:

1. The seven core suites and `sh tools/life.sh` pass **before and after**, `tests/content.gd` passes, and `sh tools/shared.sh` passes for anything that runs in shared play.
2. Its own suite, `game/tests/<package>.gd`, passes. For an activity it includes four simulated players:
   - **careful**, who reads the state and answers it;
   - **careless**, who answers late and too hard;
   - **hammering**, who presses and pulls flat out;
   - **middling**, who stands in for a person's first evening: the right idea, but half a second slow, somewhat off in aim, and surprised now and then.

   *Since the creator's first play on 25 December this holds only where a thing is meant to test skill. Gathering and materials must be easy to do many times over: everybody who takes part gets there, and paying attention is only quicker ([decision](../decisions.md#25-december--making-things-simpler)).*

   Careful must do at least **1.5 times** as well as careless or hammering, and lose no more than a tenth of that at 150 ms delay. Middling must succeed more often than not at the first and easiest thing the activity offers, and whenever it fails the screen must have said why. Where it falls short, reward the right idea rather than making everything softer. Report the measured numbers.
3. **A film** of a whole round in the running game, at a player's distance ([films](hands.md#films)), watched before reporting. And **real pictures** at play zoom of every state a person has to read, looked at before reporting, and kept under `docs/art/making/`, a few at most.
4. No new errors in the logs. Script `.uid` files are committed. No editor caches, saves, keys or passwords.
5. Cost: a busy scene adds under 0.3 ms a tick on the server here. The M1 Air has little to spare, so say how many extra draw calls and lights a view uses.
6. Its own page is written, says plainly what was *not* tested, and gives a Mac route of a few minutes with F3 coordinates.
7. Assets are original, CC0 or CC BY, with source and terms recorded as [assets](../assets.md) asks.

**Review.** The planning session reads the whole difference, runs the suites itself on the branch merged with the newest `main`, looks at the pictures, and plays the rules with its own bad behaviour: walking off in the middle, disconnecting, two people at once, pressing constantly. Then it merges or sends it back.

---

## M0 · Hands

*Built, and on `main` as 0.50.0: [what was built and how to use it](hands.md).*

**Goal.** The seam above, and nothing more, with one tiny test work so it can be proven.

- `work.gd`, `hands.gd`, `making.json` with its loader and checks.
- `world.gd` steps works for travellers and `coast.gd` for solo play. `shared.gd` sends the presses and hands `S_WORK` to the views. `host.gd` sends it.
- **E** begins and presses when a work is the nearest thing to do, after piles and residents. **Esc** leaves. The prompt line says what E will do, in the work's own words.
- While at a work, contact combat with creatures is unchanged: being attacked ends the work.
- `solids()` block walking identically on the server, in prediction and solo.
- `air`, with `current()` and `water()` read from the picture of the water that `sea.gd` uses, on the server too, headless and in an exported build. `sea.gd` itself stays untouched.
- Views: when a work comes within sight its `<activity>_view.gd` is created, given `shown` and `mine` ten times a second with smoothing between, and freed when it is out of sight. A traveller at work can be posed: a hook for what is in their hand and one simple gesture is enough.
- The test work exists only in tests, never in the shipped data.
- Development, solo only: a key or argument to go straight to a named work.

**Out of scope:** any real activity, saving works, quality, practice.

## M1 · Fishing

**Goal.** [Fishing](play.md#fishing), first build: six kinds, one old fish, three waters.

- Shoals and single fish live on the server and move by tide, hour, moon and current. Nothing about a hidden fish is sent beyond what a person could see: a shadow, a ring, a swirl.
- The line is solved on the server: tension, slack, the angle between pull and run, snags as circles or lines in the water, tiredness, Balance.
- Tarn lends the rod: a mark on the traveller, like the other errands, not an item yet. It is in the hand only while fishing. Rod, line, float and splash can be read at play zoom from both camera angles, by day and by night.
- Fish are new goods that Nib buys. The old fish never enters a satchel. Landing it becomes news through `remember()`.
- **Another session is improving the water** and may draw fish under it for decoration. Fish you can catch must look different enough to be told apart, or replace them within a fishing water. *(Settled in 0.54: the scenery fish keep out of every fishing water in `making.json`.)* Tell the planning session if they fight each other.
- Measure: seconds from cast to take, length of a fight, share landed by each simulated player, for each kind.

## M2 · Felling and splitting

**Goal.** [Felling and splitting](play.md#felling-and-splitting), first build: four ash trees near Pebblewick.

- A tree is girth, lean, a hollow side, the wind and a ring of cuts. Its fall is worked out from those, slowly enough to walk clear of.
- Several people can cut one tree. Being under it costs Health, but cannot kill anyone who was healthy.
- A standing trunk and a fallen log both block walking, and nobody can be shut in by one.
- Splitting follows the grain. The result is one or two hafts, each supple, stiff or plain, shown to the maker in words. Nothing goes in the satchel until M4 is merged.
- Measure: how close the fall is to where the simulated player wanted it, and how many billets are true.

## M3 · The forge

**Goal.** [The forge](play.md#the-forge), first build: one bar, one axe head, at the Fighter's Yard anvil.

- The bar is a short row of pieces, each with a thickness and a heat. Heat fades, flows along the bar and comes from the fire. Blows move metal and never create it.
- The shape on screen is drawn from those numbers. The aim is a chalk outline, not a score.
- The result says, in words, what the shape makes it: keen or stout, light or heavy, and how sound it is.
- A second person can work the bellows or strike.
- Measure: nearness to the outline, heats used and cracks, for each simulated player.

## M4 · Goods that remember

*Built and accepted, waiting on its branch. An older build can't open its saves, and the hive is being tested on one, so it goes to `main` when M5 needs it. For M5: crafts get a curve of their own, and a haft is an ordinary stacking good with one id for each lean.*

**Goal.** A satchel can hold *this* axe, made by *these* people, and not only "2 × silk".

- **Raw and worked goods** get a grade by a mark on the end of the id: `ash_haft` is sound, `ash_haft-` rough, `ash_haft+` fine. Counting, stacking, piles and selling keep working, because each mark is its own stack. Everything that looks up an item goes through one function that ignores the mark.
- **Made things** are kept one by one: pattern, grade, up to two leanings, makers' names, care (true, settled, tired, worn) and, for singular ones, a name. They take a space each, can be set down, picked up and handed over, and are shown in the satchel in words, never numbers.
- **Craft practice**: its own record for each of the seven crafts beside the ledger, never part of combat standing or `practice`, and shown in words. Half is earned on finishing and half on use, so a finished thing remembers whom it still owes.
- Save version 14. Every older save opens and loses nothing, today's goods become sound, and a damaged record is refused as it is now. Interrupted writes are tested as in 0.31.
- The account of who made what records the **account** on the server for the three-account rule and never sends it to a client.
- Development, solo only: a way to be given an example of each so the creator can look at the satchel.

**Out of scope:** any recipe, benches, wear from use.
