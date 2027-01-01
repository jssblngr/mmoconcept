# The bar and the Abilities page

*24 December 2026, on `main` since the same day, at the creator's word, before anybody had played it. What is above [Proposed](#proposed-not-built) is **built**. **Spoilers:** this page is for the creator and whoever builds it. Don't link it from anything players read.*

**Creator direction.** "Should be able to hotkey items to swap them. That way I can quickly equip a torch or a sword or my solar ember as needed without taking my mouse away from movement." Customizable, with actions and skills on it. "Some current actions should be moved to an actions or abilities pane anyway, to make the way for other abilities." And the question: "How do you determine which hand the item gets equipped to?"

![A Healer's bar, with a torch in the right hand and the ember in the left](art/interface/bar.jpg)

## Which hand

**Press for what you want in your hand. Whatever is in the way goes away.** Each thing has its own hand, so there's nothing to choose:

| | Hand | If something is there |
| --- | --- | --- |
| **Sword** | Right | A torch moves to the left if that's free, and goes out if it isn't. A bow is put away |
| **Sun ember** | Left | A torch there moves to the right, and the sword is put away |
| **Torch** | The free one: left, so the sword stays out. Right if an ember has the left | Nothing. It never takes the ember's place by itself |
| **Bow** | Both | Everything is put by |
| **Fishing rod** | Both | Everything is put by. Not on the bar at first, because **E** by the water takes it out. It comes by itself to a place that is really free |

- **Press again to put it away.** The sword too, since 0.67 on `claude/clothing-and-equipment`. It comes out by itself for the first blow, so nobody is caught without it.
- **Shift and the number: the other hand.** Only a torch can change.
- **A torch for one hand only.** The Abilities page has a small torch marked L and one marked R. Put one of those on the bar, and that key always means that hand, even if the ember has to go.
- **The bar shows your hands.** What you hold is lit, with an L or an R in its corner.

These are the rules the game had already. The torch was on F, the bow on Q, and the ember was a button for the mouse. New is only what the sword does.

## The bar

- **Six places, on 1 to 6,** at the bottom of the screen. One hand reaches those while the other steers. Seven and up don't work without looking down.
- **It begins with** sword, torch, ember, bow, mend yourself, and an empty sixth.
- **Nobody sees what they don't have.** Somebody who isn't a Healer has an empty third place. The day they become one, the ember is there.
- **In a conversation the numbers are answers,** as before, and the bar is away.
- **To change it,** open **Abilities (A)**. Drag something to the bar, or point at it and press a number. Two things change places. Drag it off to clear a place. This works only while that page or the satchel is open, so nobody drags their sword away in a fight.
- **Kept on your computer,** for each traveler by themselves. On another computer it starts as it was at first.

**What moved.** The two buttons under the Spirit bar, for the ember and mending, are gone. Both are on the bar and the page now. Mending is on **5**, where it has been since 0.56 (M is the map). Changing places (**P**) and "Where am I?" (**B**) are on the page too, so they can go on the bar. **F** and **Q** still work.

![The Abilities page](art/interface/abilities.jpg)

## Why not a bar like World of Warcraft's

- **It would be mostly empty.** Our game has five things to put on it, and fighting is steering. You also want [one or two abilities for a class at most](decisions.md#24-december--the-bar-and-the-abilities-page).
- **A long bar pulls the eye down,** away from the feet and the creature. Six you know by heart.
- **What it does well we kept:** any order you like, dragging, a key on every place, and a page that lists what you have.

## Proposed, not built

**For the classes.** Agreed with the session that works on them. The proposals are its own, and the creator has decided none of them yet. Its spec is `docs/classes.md` on the branch `claude/lore-classes`.

- **Six is enough.** Nobody it foresees needs more than two abilities, and most need none. The sixth place is empty, and any other can be given up too.
- **An ability is switched on and lasts** until it's switched off or Spirit runs out. One meant for somebody goes where you're steering, as mending does. So a press is always enough. Things to throw are taken in hand from the bar and aimed like the bow.
- **The page is the "book of spells or abilities"** the creator spoke of. Nothing planned needs a book in the world.
- **No cost or countdown on the bar.** A place has three looks: ready, on, and can't be used now, with the reason in words.
- **Nothing hints at what's to come.** The empty place has no label, and no page for players says that anything may go there.

**Weapons that need training.** The creator wants training to decide which weapons somebody can use (`docs/arms.md` on the same branch). One you own but can't use yet would stay on the bar, pale, and say why. The bar can do that already.

**Pairs.** One key for both hands at once, such as sword and torch. It saves a press only for Healers who go from bow to ember and torch. *I'd wait* until somebody misses it.

**F and Q.** They do the same as 2 and 4 now. Once the bar has proved itself they could be freed for something else.

**Changing which key a place is on.** Useful for keyboards where the numbers need Shift, such as French ones. Not much work, and worth doing before strangers play.

**What a change of hands costs.** Nothing, as before. But one key makes it easier, and holding a torch is *meant* to cost you a hand. If people flick between sword, ember and torch all through a fight, that price is gone. The smallest cure is a short moment for changing hands, decided by the server. The classes session will propose one. Until then nothing promises players that it stays free. *Worth watching for when you play.*

## For whoever adds an ability

[abilities.gd](../game/abilities.gd) holds the list and answers four questions about each: does this traveller have it, is it on, can it be used now (if not, why, in words), and what happens. [bar.gd](../game/bar.gd) is the bar, and [satchel.gd](../game/satchel.gd) draws the page. Nothing there decides anything. Each asks what its own key always asked, and the server answers.

In the code the ember is still called `stone`. One that has gone dark can be held, is grey on the bar, and mending says why it can't.
