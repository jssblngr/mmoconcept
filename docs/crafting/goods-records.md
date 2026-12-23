# Goods that remember · M4

*Built 23 December 2026 on `claude/making-goods`. Save version 14. [The brief](build.md#m4--goods-that-remember) · [Back to the overview](README.md)*

A satchel can now hold *this* axe, made by *these* people. There are three parts: a grade on ordinary goods, things kept one by one, and a record of practice at each craft. Nothing in the game makes any of them yet. That comes with the crafts.

![The satchel with graded goods and made things](../art/making/goods-satchel.jpg)

## Have a look

Solo only: press **Shift+I**. You are lent an axe by two makers, a singular axe with a name, a rough lantern, barley and silk of other grades, and some practice at two crafts. Press **I** for the satchel and **C** for the crafts. **Shift+I** again takes it all away.

They go into your own solo save until you do. If you have spent some of the lent goods, it takes what is left.

## For whoever builds the next part

The rules are in [things.gd](../../game/things.gd), and the traveller's side in [wardrobe.gd](../../game/wardrobe.gd). `book` below is a traveller's Wardrobe. All of it runs only where the record lives: on the server, or in the solo game.

| To | Call |
| --- | --- |
| Give graded goods | `book.add("silk+")`. `+` is fine, `-` is rough, no mark is sound |
| Look up any item by id | `Things.item(id)`. `{}` if there is no such thing. **Never index `ITEMS` with an id from a bag or a pile** |
| Name it in words | `book.title_of(id)`: "Fine dusk silk", "Woodcutter's axe" |
| Count a good of any grade, and use it up | `book.holds("silk")`, then `book.use_up("silk",3)`. The roughest go first |
| Finish a thing | `Things.make(pattern, grade, leanings, hands, name)` |
| Put it in a satchel | `book.room_for(thing)`, then `book.receive(thing)` |
| Give either from a work | `hand.give("silk+", 2)` or `hand.give_made(thing)` in [hand.gd](../../game/making/hand.gd). What doesn't fit lands at their feet, and a made thing there is still theirs |
| Look at one | `book.thing(id)`, then `Things.title`, `manner`, `makers`, `care` |
| Hand it straight over | `giver.hand_over(id, taker)`. Save the taker first, then the giver |
| Credit its makers when it is used | `Things.use(thing, books)` with everybody present. Save the holder first, then the books it returns |
| Teach a craft without a thing | `book.practise("Woodworking", 12)` |
| Count the accounts behind it | `Things.accounts(thing)`, for the three-account rule |

```gdscript
var axe := Things.make("axe","",["stout","supple"],[
	{"book":mara,"part":"head","craft":"Blacksmithing","teaches":40},
	{"book":thorn,"part":"haft","craft":"Woodworking","teaches":40}])
if axe:                       # {} when any of it makes no sense, and nobody learns
	mara.receive(axe)
```

- **Leanings** come from four pairs (keen or stout, light or heavy, supple or stiff, quick or lasting), at most two and never both of a pair. The second reads "a little".
- **Names** are only for fine work, up to 24 letters, with spaces, hyphens and apostrophes. Check a typed one with `Things.good_name`.
- **Care** is a word on the thing: `true`, `settled`, `tired` or `worn`. Nothing changes it yet.
- **New patterns** go under `patterns` in [items.json](../data-files.md), with a picture in `PICTURES` in vellum.gd.
- A made thing in a pile is the thing itself, not an id. Goods in the same pile are still ids.

## What the save holds

Version 14 always writes three more fields: `made` (things carried), `laid` (things set down that nobody has taken yet) and `crafts` (practice for each craft). Graded goods are ordinary entries in `bag`.

Each thing keeps an id of its own, its pattern, grade, leanings, care and name, and for each maker their name, account, part, craft and what the thing still owes them. **Accounts, amounts owed and amounts of practice never leave the server.** A client gets names, parts and words.

Versions 1 to 13 open and lose nothing. Their goods are sound. A record with an unknown pattern, a grade on clothing, one thing listed twice or anything else out of place is refused and left untouched, as before.

A new solo traveller has no name, so their work says "by you". Bringing them to a server signs it with their name and account.

## Setting a made thing down

While it lies there it stays in the record of whoever set it down, marked as laid. It leaves that record only when somebody else has it.

| What happens | Result |
| --- | --- |
| The satchel picking it up is full | It stays where it is |
| Two people press E in the same tick | The first has it. The other gets nothing |
| Ninety seconds pass | It goes back to whoever set it down, even into a full satchel. Ordinary goods are gone, as before |
| Whoever set it down leaves the world | It goes with them |
| The server stops while it lies there | It is in their satchel when they return |
| The server stops during one save | The old record or the new one, whole |
| **The server stops between the taker's save and the giver's** | **Both have it. See below** |

**What one file for each traveller can't guarantee.** Passing a thing on changes two files. The taker's is written first, so a stop between the two leaves a copy and never a loss. The same can happen if one of the two files is damaged and its older copy is used: then a thing may be doubled, or in the opposite case lost. If a disk is so full that the taker's save fails and the giver's doesn't, a stop before the next save loses the thing. Ordinary goods have always had these gaps, and theirs also vanish from the ground when the server stops.

Copies share an id, so the later package can find them all. Until then, if both copies reach one traveller they become one again. Paying makers has the same gap, and is ordered so that a lesson could be lost but not paid twice. A copied thing could pay a second time.

One fault in the saving itself was found and fixed. If the very last rename of a save failed, the only copy of the newest record sat under its temporary name, and the next save wrote straight over it.

## Is a satchel of eight still comfortable?

**Not if everything comes in three grades.** This is how many goods fit before the first one is refused, with two spare garments carried. It is the middle of 2,000 simulated fillings, with every kind equally likely.

| Goods found | Satchel, 8 | Canvas pack, 14 | Hide pack, 20 |
| --- | ---: | ---: | ---: |
| Four kinds, all sound (today) | 24 | 54 | 84 |
| Four kinds, one in four rough or fine | 12 | 36 | 65 |
| Four kinds, three grades alike | 8 | 36 | 69 |

So creatures should go on dropping sound goods, as they do. A patch or a batch should give one grade at a time, not a mixture. If that still pinches, raising `stack` in items.json helps every bag at once.

## Choices to confirm

- **Nib pays the same for every grade**, so a fine good can be sold to him by mistake at the plain price.
- **A maker who uses their own work learns from it.** Otherwise the solo game would never pay the second half.
- **A maker who is away is paid at the next use that finds them in the world.** Something eaten up can't wait that long. `Things.owes` says whether anyone is still unpaid, and cooking will need somewhere to keep that.
- **Craft ranks follow the lessons' curve**, so a hand is 4,800 practice and a master 886,200. The crafts should set how much they teach with that in mind, or bring a curve of their own.
- **Ommet's untraining leaves crafts alone.**
- **A made thing can't be got rid of**, only given away. Setting it down brings it back. Taking apart or selling is for a later package.
- **A worked good has a grade but no leaning.** [Felling](build.md#m2--felling-and-splitting) gives hafts that are supple or stiff. In M5 a haft must either become a made thing, which takes a space each, or have an id for each kind.

## Tested

`XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/goods.gd`, about 20 seconds. It covers every row in the table above, a save of each version from 1 to 13, about 180 writes cut off at different points, and every new field removed or replaced with nonsense. The one known gap is in the test by name. Eight faults were put into the code on purpose, and the suite caught each of them.

Pictures: `tests/goods_views.gd`, at 1280 × 720 and 800 × 450. At the smaller size the count and grade on a space are hard to read, as the count already was. The card below says both.

**Results**, Linux, Godot 4.7.2. Before and after, with no failures: the seven core suites (route, combat, traveler, hunt, replay, settlement, respawn), `tools/life.sh`, `tools/shared.sh`, `tools/online.sh`, accounts, sharing, select, satchel, content, wire, training, untraining, care, teachers, identity, departure, night, chunking, raising, group, chat and workshop. Five of them needed the new save version written in place of the old one, and content and wire gained checks.

**Already failing before this work, and still:** `west` (223 failures), `expedition` (the same 13) and `delivery` (exits cleanly, with thousands of script errors from companion.gd).

**After merging 0.50.0:** the seven core suites, goods, satchel, content, wire, hands, life, shared and `tools/hands.sh` pass.

**Not tested:** anything on a Mac, two people passing a thing on over a real connection (the test runs the server's world directly), and a full disk or a real power cut.

## Mac route, three minutes

1. F5, solo. Press **Shift+I**, then **I**. Select each axe, the lantern and the rough silk. Is it plain who made what, and how well?
2. Set an axe down and press **E** to take it back. Set it down again, walk away and wait ninety seconds. It should return, and the log should say so.
3. Set one down, quit, and press F5 again. It should be in the satchel.
4. Visit Nib at 1415, 3922, a short walk west of the font. Each grade has a row of its own.
5. Press **C** and read the crafts under Learning. **Shift+I** clears everything.
