# One panel, for development and for a game master

**The solo panel is built,** in 0.103. **Everybody can have its list of places in shared play** since 0.106, if the host turns on `teleport` ([decision](decisions.md#1-january--anywhere-at-once)). **A game master has a list of their own** on the live server since 0.110 ([decision](decisions.md#1-january--the-game-masters-panel)).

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

## The game master's list

The creator decided on 1 January 2027 that some of this may go over the network. [What was decided](decisions.md#1-january--the-game-masters-panel) · [How it works](technical-architecture.md#0110--the-game-masters-panel) · [How a host makes one](host-guide.md#game-masters)

![The game master's panel](art/interface/gamemaster.jpg)

| Button | Does |
| --- | --- |
| Nothing hurts | Nothing can hurt them, and no creature minds them. They learn nothing meanwhile, and for a minute after. |
| Unseen | Nobody sees or hears them or is told that they are there. They can only look and go about. It lasts until it is pressed again. |
| Get up | Back on their own feet, where they fell |
| Go to a place… | The list of places, whether or not `teleport` is on |
| The cloak | The figure of a game master, one of [the Evenfolk](lore.md#the-evenfolk), so that everybody sees who is at work. Those near see them come and go. |
| An hour on / The right time | For the whole world. Less than a day, and back. |
| Clear, Fair, Cloudy, Drizzle, Storm, Thunder / As it comes | Holds the sky for the whole world, or lets it go |
| Choose somebody… | Opens the Travelers page. Whoever is picked there is who the buttons down to **Let them out** are for. |
| Go to them / Bring them here | To where they are, or to where the game master is |
| Send them to a place… | Opens the list of places for them. The game master stays. |
| Back on their feet | With all their health, where they lie |
| Get them unstuck | To the nearest font, from below ground too |
| Send them away… | Asks first. Signs them out, for ten minutes. |
| The gaol: Behind bars / In solitary | Which kind of cell the next three are for, since 0.112. Nothing happens yet. |
| 30 minutes / 2 hours / A day | Asks first. Puts them in the gaol at Fort Rostock for so long. Greyed for whoever the host has put there. [What it means for them](host-guide.md#sending-somebody-to-the-gaol) |
| Let them out | Out of the gaol, back to where they were. Not whom the host has put there. |
| Everybody near you: Send them all to a place… | The same for everybody within 15 metres, whose names it says |
| Say something to all… | One line that everybody who is signed in reads |

**Never on it:** accounts, invitations, passwords, backups, restoring, stopping the server and making somebody a game master.
