# On an iPhone or iPad

**Creator direction, 31 December.** "want to build an ios client as a proof of concept? may need to make some small sacrifices on resolution or lighting, but probably not much." And: "i think the controls would translate well to mobile".

**A proof of concept, on `claude/kind-keller-t3zvda`.** Built and tested on Linux. **It has not been built with Xcode or run on a phone yet,** so nothing here says how it feels, how warm the phone gets or how fast it is. Version and protocol are unchanged: a phone and a Mac can be in the same world.

## Try it on the Mac first

Double-click **Phone Kettlewick.command**. It opens the game as an iPhone shows it, with the mouse for a finger. For an iPad: `./"Phone Kettlewick.command" pad`. It plays alone, with the save F5 uses. A mouse is only one finger, so aiming a bow needs a real phone.

## Put it on a phone

Once:

1. **Xcode, Settings, Accounts:** sign in with your Apple ID. A free one will do. Then **Manage Certificates, +, Apple Development**.
2. **Godot, Editor, Manage Export Templates:** download those for 4.7.2, if they aren't there.
3. **On the phone:** plug it in, unlock it, tap Trust. Turn on **Developer Mode** in Settings, Privacy & Security. It restarts.

Then, each time:

```
sh tools/ios.sh
```

It packs the game, builds it, installs it and opens it. The first time the phone asks you to trust yourself: Settings, General, VPN & Device Management. The game is about 1.2 GB, and building it needs about 5 GB free on the Mac for a while, in `dist/ios`, which can be deleted afterwards.

**With a free Apple ID the app stops opening after seven days.** Run the script again, and the save is still there. Giving it to friends through TestFlight takes Apple's paid membership, $99 a year. That is outside the zero budget and not needed to find out whether this is any good.

**As it opens it asks:** *Play alone*, a world of your own on the phone, or *Join a world*, where you type your server's address. The phone asks whether the game may find devices on your network. Without a yes it can't reach a server at home.

## Fingers

| Do this | And |
| --- | --- |
| Hold or drag on the ground | They run toward your finger. Lift it, and they coast to a stop |
| Tap the ground | They run on that way by themselves. Tap again to stop |
| **Put a second finger down** | They stop and aim at it. Wait for the line to get there. Lift it to loose, and they run on after the first |
| Second finger back on the traveller, then lift | Nothing is shot |
| First finger resting on the traveller | They stand, so that you can aim without a step |
| Tap a resident | Speak to them |
| Tap another traveller | Select them |
| Two fingers put down together | Nearer and farther, over the map too |
| Tap the button above the bar | What E does |
| Tap beside a window | Close it |

**Creator direction for the second finger, 31 December:** "one tap drag - character follows your finger. put another finger down to act as a right click and aim towards that second finger". With a mouse a bow is drawn away from the cursor, like a string. Here it goes to the finger. How far it can go, how long the drawing takes and what it costs are the same, and so is what the server is told.

**The arrow lands under the finger,** if that is between 2.5 and 9 metres off, which is how far the bow goes. That is a choice made in building it. With the Mac's rule, where only the distance on the screen counts, it landed beyond the finger to the sides and short of it up and down, because the camera looks at the ground aslant.

**To compare:** System, Settings, Steering has **Toward it**, as above, and **Thumb stick**, where a thumb anywhere on the screen counts from where it was put down. The first is what the Mac does. The second keeps a hand out of the picture. Only a phone can say which is better. Then one of them can go.

## What is different on a small screen

- **The bar, the button and the bars at the top are up to 1.8 times as large.** A place on the bar is 41 to 44 points high, and Apple advises 44.
- **Health and Balance are in the very corner,** clear only of the screen's rounding (creator, 31 December). What is told under them keeps clear of the camera.
- **Whoever walks with you has their orders at the lower right.** On a Mac the row stands between the bar and the button for E. Here that pushed the button up over the traveller, and an order was too small for a finger. On a small phone without a rounded screen an order is 33 points, and could be larger.
- **How many arrows are left** is a small arrow and a number under the satchel, while the bow is in hand. On a Mac it is over the satchel. Gold at nothing (creator, 31 December).
- **An open window takes the place of the buttons,** and the traveller stays in sight beside it.
- **Rows in windows are small,** about 20 points high. Making them larger means laying out the windows anew, which is worth doing only if the rest is a yes.
- **On an iPad** everything is as large as on a Mac.

## What is given up in the picture

It uses the same renderer as on the Mac, with the same light, shadows and water.

| | Mac | Phone, until you choose otherwise |
| --- | --- | --- |
| Detail | Max | High: shadows a little softer |
| Drawn at | Every pixel | 1920 × 1080, enlarged to the screen |
| Frames per second | As the screen | 60 |

All three are in System, Graphics, on the phone as well.

## What only a phone can tell

1. **Does it start at all?** iOS closes an app that takes too much memory. That is the likeliest thing to go wrong, above all on a phone with 4 GB.
2. **How long the first start takes,** while the shaders are made.
3. **How fast it is** in the square, in rain and in the hive, and after fifteen minutes, when the phone is warm. System, Settings, *Frame rate and position* shows it.
4. **Whether a finger is in the way,** and which steering is better.

**Smallest experiment:** one evening, one phone, playing alone. Run about Pebblewick, speak to Linnet and borrow her bow, shoot the straw, kill a rat at the malt yard, open the map, fish from the pier. If that is fun, windows made for fingers are next. If it isn't, little is lost.

## Known gaps

- **Some people still name keys** when they talk: "Press L to train", "Press M to look at it". On a phone that is the button at the top right.
- **There are no notes for whatever you point at,** since a finger can't point without pressing.
- **The game stops when you leave the app.** Alone it is saved. In a shared world you drop out, and should come back in by yourself if it wasn’t long.
- **Putting a torch in the other hand** (Shift) is only on the Abilities page.

## How it is made

[touch.gd](../game/touch.gd) turns fingers into the clicks and the cursor the game already knows, and lays things out for a small screen. It exists only where there are fingers, or with `-- touch`. [way.gd](../game/client/way.gd) asks how to play. [display.gd](../game/display.gd) has the three choices above (`PHONE`). The export is the preset *iOS*, and [ios.sh](../tools/ios.sh) does the rest. Your Apple team is found on your Mac as it runs and is never written into the project.

The icon, [game/ios/icon.png](../game/ios/icon.png), is Gawky and the moon cut out of the game's own loading picture ([splash.png](../game/art/splash.png)). Nothing was added from elsewhere.
