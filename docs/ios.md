# On an iPhone or iPad

*[On Android](android.md) it is the same game, with the same fingers.*

**Creator direction, 31 December.** "want to build an ios client as a proof of concept? may need to make some small sacrifices on resolution or lighting, but probably not much." And: "i think the controls would translate well to mobile".

**Part of the game since 2 January.** It began as a proof of concept on 31 December, and the creator has played that on an iPhone 16 Plus. What has come to `main` since then, newer windows, chat, emotes and fishing with the ring, was fitted to fingers and tested on Linux. **That version hasn't been on a phone yet.** A phone and a Mac can be in the same world.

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

**With Apple's paid membership, which the creator has, the app opens for up to a year,** and friends could have it through TestFlight. With a free Apple ID it stops opening after seven days. Run the script again, and the save is still there.

**As it opens it asks:** *Play alone*, a world of your own on the phone, or *Join a world*, which goes to the friends' world unless you type another address under **Server**. The phone asks whether the game may find devices on your network. Without a yes it can't reach a server at home.

## Through TestFlight

So that it updates like any other app, and friends can have it:

```bash
sh tools/ios.sh testflight
```

It builds the game, signs it and sends it to Apple. Some minutes later it is in TestFlight on your phone. [The release button](releasing.md) does the same on GitHub's Mac. **Apple needs a few things from you once, before the first:** [what they are](releasing.md#the-iphone-once).

**The one from the cable and the one from TestFlight are the same app,** so the second takes the place of the first. The save should stay, but that hasn't been tried.

**The game can't update itself on a phone,** as it does on a computer: Apple doesn't allow it. When the server has moved on, the gate says so and has a button that opens TestFlight.

## Fingers

| Do this | And |
| --- | --- |
| Put a thumb down anywhere on the ground | A stick appears under it. Push it, and they run that way on the screen, the farther the faster |
| Ease back to the middle | They stop short |
| Lift the thumb | They coast to a stop, as on a Mac |
| **Put a second finger down, with a bow in hand** | They stop and aim at it. Wait for the line to get there. Lift it to loose, and they run on if the thumb still pushes |
| Second finger back on the traveller, then lift | Nothing is shot |
| Thumb resting, without a push | They stand, so that you can aim without a step |
| Tap a resident | Speak to them |
| Tap another traveller | Select them |
| Two fingers put down together | Nearer and farther, over the map too |
| Tap the button above the bar | What E does |
| Tap **Chat**, **Activity** or **Emotes** under the bars | Open it, or close it again. One at a time, for want of room |
| Tap **Speak**, in a shared world | Write a line. Return sends it, a tap elsewhere puts it away |
| Hold a finger on yourself when a fish bites | The ring fills. Then follow the fish with it, whichever way it pulls |
| Tap beside a window | Close it |

**Creator direction, 31 December,** after trying it on an iPhone 16 Plus: "a typical mobile movement joystick that appears under your thumb anywhere on the screen for the movement", with "a second finger down and archery points that that second finger". The first try, where they ran toward the finger as they do toward a cursor, "didn't translate as well as I would have liked", and is gone.

**To compare, since 1 January:** System, Settings, *Aiming a bow* has **At finger**, as above, and **Stick**. With the stick the second finger goes down anywhere and is dragged: which way it goes is where the arrow goes on the screen, and how far it goes is how far the arrow does, from 2.5 metres to 9. Eased back to the middle, nothing is shot. So no finger is over what is aimed at, but the ring has to be steered onto it. It is 72 points to the edge, half as long again as the stick for running, to aim more finely. How long the drawing takes and what it costs are the same. Once the creator has tried both, one of them goes.

**A tap never moves or shoots.** It is for people, windows and buttons, with either hand and on the run.

**The stick's middle comes along** when a thumb goes past its edge, so that turning round is always a short way. It is 48 points to the edge, and full speed comes at four fifths of that. Prototype tuning, in [touch.gd](../game/touch.gd).

**The arrow lands under the finger,** if that is between 2.5 and 9 metres off, which is how far the bow goes. That is a choice made in building it. With the Mac's rule, where only the distance on the screen counts, it landed beyond the finger to the sides and short of it up and down, because the camera looks at the ground aslant.

## What is different on a small screen

- **The bar, the button and the bars at the top are up to 1.8 times as large.** A place on the bar is 41 to 44 points high, and Apple advises 44.
- **Health and Balance are in the very corner,** clear only of the screen's rounding (creator, 31 December). What is said and done hangs under them, because a thumb wants the lower left. It begins where they do (creator, 2 January), and the words inside it make room for the camera. On a phone with a notch, which is as tall as half the screen, all of it does.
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

1. **Does it start at all?** On an iPhone 16 Plus it does, and runs "better than I expected" (creator, 31 December). iOS closes an app that takes too much memory, so a phone with 4 GB is still an open question.
2. **How long the first start takes,** while the shaders are made.
3. **How fast it is** in the square, in rain and in the hive, and after fifteen minutes, when the phone is warm. System, Settings, *Frame rate and position* shows it.
4. **How the stick feels:** "works great!" (creator).
5. **Whether a finger is in the way of the bow:** it is, a little, and the creator takes that as a fair trade. Whether a stick is better is still to be tried.

**Smallest experiment now:** [one evening with what is new](playtesting.md#after-0124--one-button-for-a-release), over the cable. Then TestFlight.

## Known gaps

- **What people say about keys** is said for fingers on a phone ("Press L" becomes the button's name). The notes in the log too. Whoever writes a new line with a key in it has to look at `KEYED` in [touch.gd](../game/touch.gd), and a test says so.
- **There are no notes for whatever you point at,** since a finger can't point without pressing.
- **The game stops when you leave the app.** Alone it is saved. In a shared world you drop out, and should come back in by yourself if it wasn’t long.
- **Nobody runs on by themselves.** On a Mac one click does that for a long road. Here a thumb has to stay down.
- **Turning on the spot without a bow** (the right button) is a small push of the stick.
- **Putting a torch in the other hand** (Shift) is only on the Abilities page.

## How it is made

[touch.gd](../game/touch.gd) turns fingers into the clicks and the cursor the game already knows, and lays things out for a small screen. It exists only where there are fingers, or with `-- touch`. [way.gd](../game/client/way.gd) asks how to play. [display.gd](../game/display.gd) has the three choices above (`PHONE`). The export is the preset *iOS*, and [ios.sh](../tools/ios.sh) does the rest. Your Apple team is found on your Mac as it runs and is never written into the project.

The icon, [game/ios/icon.png](../game/ios/icon.png), is Gawky and the moon cut out of the game's own loading picture ([splash.png](../game/art/splash.png)). Nothing was added from elsewhere.
