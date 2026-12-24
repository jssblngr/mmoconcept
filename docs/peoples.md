# Building the peoples, in small steps

*Plan, 24 December 2026, asked for by the lore session. Nothing here is built. What it means to be born a Knott or a Halfling, with all the numbers, is [part A of the class spec](classes.md#a-the-peoples), accepted by the creator.*

## In two minutes

**Nobody wakes up weaker.** Being born to a people only counts for somebody who has said yes to it, knowing what it means. Everybody who is in the game before this exists stays exactly as they are today, to the last number, for as long as they like.

- **Newcomers** are told aboard the Marigold what each people is good at, before they choose. They go down the gangway as what they chose.
- **Whoever is here already** can ask Tarn at the pier for one more crossing. They keep everything they own and know, and choose again. Or they never ask, and nothing ever changes for them.

*Changed from part A:* there, somebody who said no would have got the birth of the body they have. A Halfling who only wanted the face would have woken up with a quarter less Health.

| | Step | What a player notices | Size |
| ---: | --- | --- | --- |
| 1 | The game can reckon with less than nothing | nothing | small |
| 2 | The save knows who was born | nothing | small |
| 3 | **Newcomers in solo play are born,** and the seven say what they're good at | the first evening differs | middling, mostly words |
| 4 | The same online | the same | small |
| 5 | One more crossing for those who are here | Tarn has a question to answer | small to middling |

**It waits for** Spirit, whose numbers it was made for. *Checked on the Spirit branch today: all seven come out as in part A.* It doesn't need the first build or the pull, and neither needs it.

**The creator tries it at step 3:** one new Halfling and one new Knott, twenty minutes each.

## The steps

### 1. Less than nothing

- The numbers of [tools/peoples.json](../tools/peoples.json) go into `data/`. `content.gd` checks that every people has 40 ranks of gifts and 20 of shortfalls, and a Human 20 and none.
- `Training.apply` and `raise_depth` take one thing more, what somebody is born with, and nobody is given any yet. The rest is [in part A](classes.md#for-whoever-builds-it): where it's added, the floors, and what must be left alone.
- **Done when** somebody born with nothing has the same 15 values as before, for a Traveller, a Fighter and a healer with four different trainings each. [peoples.gd](../tools/peoples.gd) does that already, in `sure`.

### 2. The mark

- **One word in `visits`,** `"born"`, beside the other things somebody has done once. Without it they're born with nothing, whatever they look like. So every save there is today is right as it stands.
- `birth()` in `wardrobe.gd` gives what they were born with: by the people chosen aboard while they're still on the ship, by their body once they have the mark, by `under` for a cloaked game master, and otherwise nothing.
- **The archive** has to ask it too. A Frosk's Spirit is larger than their lessons say, and today it would refuse such a save.
- **Take the next free archive number,** so that an older game leaves these saves alone instead of calling them broken.
- **Done when** every old save gives the same values as before, for every body, and a born Frosk with a full bar opens again.

### 3. Newcomers in solo play

- Going down the gangway sets the mark, in `land()`. A switch keeps it to solo and development play.
- **The words** are written: [the seven answers](classes.md#what-follows-from-it) to "What are we good at?", in `voyage.json`. And one line for a blow that lands and does nothing: "It hardly noticed."
- **They feel it in the hold,** where falling to the five rats costs nothing.
- **Done when** all seven beat one mill rat nearly always and a bristleback at least seven times in ten, untrained. Two travellers with the same lessons and different peoples learn the same from the same creature. "It hardly noticed." never comes for somebody with no shortfall in Force.
- **A playtest route:** begin anew as a Halfling. Rats in the hold, one mill rat, then two. Begin anew as a Knott, the same. *Does the Halfling feel nimble or only weak?* That's the one thing no measurement can say.

### 4. Newcomers online

- The switch goes. The server decides, as it does for everything at the gangway: a client says which body, and nothing else.
- Whoever is aboard at that moment hasn't chosen for good yet, and lands as one of the born. The seven tell them.
- **Done when** `online.sh` lands somebody of each people, and a client that lies about what it was born with changes nothing.

### 5. One more crossing

- **At the pier, not on the screen.** Somebody who has no mark hears once, when they come in: "The Marigold's in, and Hesper Rudd is asking after you." Then Tarn has one more question: "Could I sail with her again?"
- **He says what it means, and asks twice.** *Draft:* "She'll take you round the bay and bring you back. You keep everything. But you'll come down that plank as whoever you are by then, and she only does it once."
- **Asking him at the pier** has a second reason: they land there anyway. Somebody who said yes in the mountains would find themselves by the sea.
- It does what the host's `sail NAME` does today, and lands them the same way. The captain doesn't pay twice.
- **The question stays** until they've used it. Nobody has to decide in a hurry, and nobody is asked again.
- **Done when** somebody with 300 ranks, a full satchel, a debt, an open book and a lit ember sails and lands with all of it. Signing out aboard and coming back leaves them aboard. Nobody can sail twice, or out of a fight.

## What could go wrong

| | What helps |
| --- | --- |
| **Somebody chooses a Halfling again and is sorry** | They heard Tansy say it: "Don't ask us to knock anything down. And don't get hit." The host can still use `sail NAME` |
| **Somebody waits until they know which people is best for their path** | They may. After 300 ranks it's worth a sixth at most, after 1,000 a twentieth |
| **Birth is laid on twice, or lost at the next lesson** | It lives in `Training.apply` and nowhere else |
| **Two Halflings in the same company differ,** one born and one from before | True, and nobody can see it. It goes away by itself |
| **Spirit changes again** | Three of the peoples have gifts in it. Run `tools/peoples.gd first` again and compare with part A |

## How it was checked

- `tools/peoples.gd first` on `claude/lore-spirit` at a0dbb07a: the same Health, Balance, Spirit and first fights as part A's tables for all seven.
- **Not checked:** anything in play or on a Mac. No code of these steps exists.
