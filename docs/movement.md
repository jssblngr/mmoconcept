# Movement and contact combat

## Confirmed controls

One primary click in the world engages continuous steering. A second releases steering and the character coasts to rest. Support both external mouse and built-in trackpad without requiring a held button. Keep the character centered under a fixed elevated camera. The cursor gives direction continuously. Greater distance from the character increases speed smoothly up to a maximum.

With an appropriate weapon equipped, directing movement into a hostile creature triggers automatic attacks. **Releasing steering alone does not end engagement.** While momentum carries the character toward the creature, attacks remain eligible at their ordinary cadence until that momentum runs out. Centering the cursor on the character or steering even slightly away lets the player deliberately avoid another attack.

**Turning and aiming (0.56, online since 0.57).** The right button, held, stops the character dead and turns them away from the cursor. With a bow in hand it aims, and letting go shoots. Steering stays engaged throughout. Space does the same, so a trackpad needs no held click. [Decisions](decisions.md#056--a-bow-to-try).

**No key breaks your stride (0.59.1).** The creator: "pressing a button, such as accessing your inventory, or E to pick something up, or to talk to someone, shouldn't cancel mouse tracking movement." A click ends a run, and so does Esc with nothing open. What is done standing still ends it too: resting, starting a work, the System window. Full screen and leaving the game's window also stop you, because the pointer is no longer where it was. [Decisions](decisions.md#0591--keep-running).

**Holding on (0.117).** Steering to one side of whoever you press on no longer slides you off them so soon. The creator: "we need to make fighting and healing a bit more sticky." Up to about 35° to the side you stay where you are, at 45° you slip off in a fifth of a second, and from 60° nothing holds you. Before, the hold on a creature was whole up to 15° and gone at 37°, and there was none on a friend. **So "slightly away" above is now "clearly away".** Centering and clicking let go at once, as before, and a run past a creature is not caught. Pointing at somebody you fight or mend presses on them, where it used to mean a crawl. The center of the screen still stops you. [Decisions](decisions.md#2-january--holding-on).

## Proposed interpretation for testing

Treat forward effort and visible displacement separately. A creature can block the player's feet while the player continues pressing toward it. Measuring only distance traveled would stop attacks at the instant of contact. On release, decay the remaining forward effort even when collision blocks travel. Never grant a free swing on toggle.

While steering, centering should brake and suppress new attacks immediately. Steering away should suppress them even during the turn animation. After release, preserve the last direction for the coast. Test whether cursor motion during the coast should also cancel attacks. A trackpad user should be able to lift a finger without accidentally changing direction.

Use a small central dead zone. Scale steering distances with the viewport so display resolution does not change control feel. UI clicks must not toggle movement. Propose stopping on focus loss, with an explicit click to resume.

## Playtest cases

Run each case with both devices at 30 and 60 FPS. Record stopping distance, time to rest and attack events. Use the same initial approach speed and attack readiness when comparing runs.

| Situation | Expected result |
| --- | --- |
| Move the cursor outward slowly, then back | Smooth transition from slow walk to maximum speed and back to rest |
| Press into a blocking enemy | Repeated eligible attacks even when collision prevents displacement |
| Release just before a swing becomes ready | Swing can begin if forward momentum and contact remain |
| Release with recovery longer than the remaining coast | No extra swing after rest |
| Center or steer clearly away before the next swing | No new attack against that enemy |
| Stand idle while an enemy approaches | No automatic retaliation from proximity alone |
| Click a panel while stationary | No accidental steering |

## Experimental camera and terrain

Use 34 degrees above horizontal with a narrow perspective lens, with the character around 8% of viewport height. Test 6–13% character height across the zoom range. Keep foreground scenery opaque. The traveler can disappear behind trees and arches while the camera stays centered on them. Try gentle slopes and sliding along rocks before adding overlapping floors. Defer jumping and climbing.

## Combat decisions

The [current prototype](combat.md) commits and spends Balance immediately. It favors the best aligned target with a small preference for the current opponent.

Open questions

- Does contact healing coast like an attack, given the healer's personal cost? So far it doesn't: a click ends it.
- Where should friendly collision allow defensive lines, and where should it yield to prevent trapping?

## 0.32 · Friendly contact

The creator requires solid bodies so a traveler can block a path and a later healer can recognize contact. Walking into another traveler stops the blocked step. Back away to disengage or press P to exchange positions, at a run if you like (0.59.1). No automatic push, swap or healing on contact. Try approaching from each side of the bridge and against an inn stool. See [shared rules](multiplayer.md).
