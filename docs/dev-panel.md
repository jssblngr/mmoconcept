# One panel for development, and later for a GM

**The solo panel is built,** in 0.103. **Everybody can have its list of places in shared play** since 0.106, if the host turns on `teleport` ([decision](decisions.md#1-january--anywhere-at-once)). **The GM's part is a proposal,** and nothing of it is built or decided.

![The panel, beside the bar](art/interface/development.jpg)

## What the creator asked for

"We need to clean up the interface and actions. So many random keybinds and button presses, especially for our solo dev mode. Can we please move all of the dev actions into a single organized panel under one button [...] that same dev menu will become a gm menu on the live server and allow gm powers."

- **The key is Shift+F12.** It was to be Insert at first, which Mac laptops don't have. The key above Tab stays free for something players can do. On a MacBook it is probably fn+Shift+F12. Nothing in the game uses F12.

## Which key is which button

For older routes and notes that still name the keys. Everything here is solo play only, unless it says otherwise. **K** by itself opens the [key items](decisions.md#1-january--who-wants-what) since 0.109, and no longer keeps anybody from being hurt.

| Group | Was on | Button |
| --- | --- | --- |
| Time and weather | T, Shift+T | **An hour on**, **An hour back** |
| | Y, Shift+Y | **Next moon**, **Previous moon** |
| | W | **Seasons and weather…** ([forecast.gd](../game/forecast.gd)) |
| Places | F9 | **Go to a place…** ([landmarks.gd](../game/landmarks.gd)). In shared play too, where the host allows it |
| | Shift+F9 | **Next region** |
| | N | **Sail in again**, *kept*. Aboard it is **Skip a step**, on a development server too |
| Yourself | K | **Nothing hurts** |
| | X | **Fall down** |
| | R | **Start again at full strength** |
| | S, Shift+S | **Learn a lesson**, **Learn ten**, *kept* |
| | Ctrl+Shift+R | **Erase everything…**, *kept*. Asks first |
| To try | Shift+E | **The errands** |
| | Shift+B | **Borrowing** |
| | Shift+W | **Wood creatures** |
| | Shift+K | **Named ones**. The part they leave is *kept* |
| | D, Shift+D | **Dazed**, **Another kind** |
| | F10, Shift+F10 | **A helper here**, **A hurt helper** |
| | Shift+L | **Quick torch** |
| | Shift+F3 | **The hill's light** |
| Looks | F7 | **Next body**. On a development server too, where it is *kept* |
| | Shift+F7 | **Next study** |
| | J, Shift+J | **Next look**, **Previous look** |
| | Z, Shift+Z | **Next weapon**, **Own training** |
| | U | **All clothes** |
| | G | **Hide the sword** |
| | H | **Raise the hood** |
| | Shift+C | **Next cloak** |
| The picture | F3, F4 | **Frame rate**, **Hide all this**. Both keys stay, online too |

*Kept* means kept in the save, and has an orange mark on the panel. S and U mean one thing now: to share with somebody online, and to stop.

**How it is made** and how to add to it: [technical architecture](technical-architecture.md#0103--the-development-panel). **A route to try it:** [playtesting](playtesting.md#0103--one-key-for-all-of-it).

## The part that needs a decision first

[AGENTS.md](../AGENTS.md) says: "Keep every gameplay decision on the server and admin commands off the network." A GM menu on the live server puts some of them on the network. So the creator has to change that rule knowingly before anything of it is built.

**Proposed for the live server, not decided:**
- **Being a GM is given on the server's own machine,** in its console, to an account by name. Nothing a client sends can make anybody one.
- **The server sends the list of what a GM may do,** and the panel shows only that. It checks every request again. A changed client gets nothing by asking.
- **Every use is written into the server's log,** with who, what and when.
- **What stays in the console:** accounts, invitations, passwords, backups, restoring and stopping the server.
- **A small list to begin with:** say something to everybody, hour and weather, go to somebody or fetch them, put somebody back on their feet, get somebody unstuck, send somebody away. Giving experience or things comes last, if at all, because it touches everybody's saves.
- **How a GM looks is there already,** since 0.110 with a figure of their own: `cloak NAME` in the server window gives it ([host guide](host-guide.md)), and everybody near sees them come and go. It gives no powers. In the world they are [the Evenfolk](lore.md#the-evenfolk). The name is decided, and the story is a proposal.
- **Play and work apart.** A GM who learns or wins something with these powers cheapens it for the others. Either the powers belong to a traveler of their own, or using one ends what could be learned for a while.

**The smallest step to try it:** the panel is filled from a list already, and has a short list of its own on the private development server. Two or three commands could be tried there next, since that server is nobody's real world.
