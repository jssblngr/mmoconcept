# One panel for development, and later for a GM

A brief for whoever builds it. **Nothing of this is built yet.** Written on 29 December, at 0.101. The key list was read from `_unhandled_input` in [coast.gd](../game/coast.gd).

## What the creator asked for

"We need to clean up the interface and actions. So many random keybinds and button presses, especially for our solo dev mode. Can we please move all of the dev actions into a single organized panel under one button [...] that same dev menu will become a gm menu on the live server and allow gm powers."

- **The key is Shift+F12.** It was to be Insert at first, which Mac laptops don't have. The key above Tab stays free for something players can do. On a MacBook it is probably fn+Shift+F12. Nothing in the game uses F12.
- **It is work for a session of its own.**

## What moves in

Everything here is solo play only, unless it says otherwise. Once the panel has it, its key should go.

| Group | Now on | What it does |
| --- | --- | --- |
| Time and weather | T, Shift+T | An hour on, or back |
| | Y, Shift+Y | The moon's next phase, or the last |
| | W | Season, weather, snow and hour ([forecast.gd](../game/forecast.gd), a panel already) |
| Places | F9, Shift+F9 | The list of places ([landmarks.gd](../game/landmarks.gd), a panel already), or the next region |
| | N | Sail in again. Aboard, it skips a step ([voyage.gd](../game/voyage/voyage.gd)) |
| Yourself | K | Nothing hurts you |
| | X | Fall where you stand |
| | S, Shift+S | Learn one lesson, or ten. **Kept in the save** |
| | R | Start again at full strength |
| | Ctrl+Shift+R | **Erases the whole save.** The panel should ask first |
| To try | Shift+E | The errands |
| | Shift+B, Shift+F3 | What is borrowed, and what the hill gives |
| | Shift+L | A torch burns down in a minute |
| | D, Shift+D | Dazed, and another kind |
| | Shift+K | Creatures with a name fall at one blow and leave their part |
| | F10, Shift+F10 | A helper stands here, or is badly hurt |
| | Shift+W | The Blackspruce animals side by side |
| Looks | F7, Shift+F7, J, Shift+J | Bodies and painted looks. F7 works on a development server too |
| | U | Every garment there is |
| | Z, Shift+Z | Each weapon |
| | G, H, Shift+C | A look's sword, hood and cloak |
| The picture | F3 | Frame rate and position. Online too, and in System already |
| | F4 | Hides the interface. Online too |

- **S and U** mean something else online, where they share and stop sharing. With the development keys gone they mean one thing.
- **F3 and F4** are useful to players as well. Whether they stay on keys is a choice.
- **The Keys page** ([system.gd](../game/system.gd) `COLUMNS`) loses its Development half, and `tests/system.gd` checks that every key is listed.
- **Tests press these keys:** landmarks, canoe, sunfire, voyage, daze, wisp, peers and training. They should then ask the panel, or call what the key called.

## The part that needs a decision first

[AGENTS.md](../AGENTS.md) says: "Keep every gameplay decision on the server and admin commands off the network." A GM menu on the live server puts some of them on the network. So the creator has to change that rule knowingly before anything of it is built. The solo panel needs no such decision and can come first.

**Proposed for the live server, not decided:**
- **Being a GM is given on the server's own machine,** in its console, to an account by name. Nothing a client sends can make anybody one.
- **The server sends the list of what a GM may do,** and the panel shows only that. It checks every request again. A changed client gets nothing by asking.
- **Every use is written into the server's log,** with who, what and when.
- **What stays in the console:** accounts, invitations, passwords, backups, restoring and stopping the server.
- **A small list to begin with:** say something to everybody, hour and weather, go to somebody or fetch them, put somebody back on their feet, get somebody unstuck, send somebody away. Giving experience or things comes last, if at all, because it touches everybody's saves.
- **How a GM looks is there already:** `cloak NAME` in the server window gives them the hooded figure ([host guide](host-guide.md)). It gives no powers.
- **Play and work apart.** A GM who learns or wins something with these powers cheapens it for the others. Either the powers belong to a traveler of their own, or using one ends what could be learned for a while.

**The smallest step to try it:** the panel in solo play, filled from a list. Then the same panel on the private development server with two or three commands, since that server is nobody's real world.
