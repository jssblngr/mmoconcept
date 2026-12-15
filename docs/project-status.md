# The Clearing · POC 0.35 · The First Expedition

**Ready for a second Mac pass.** [Play with a trusted friend](friend-playtest.md). Kettlewick and Gullcross share one continuous coast. The east road opens into two approaches to the river. The playable world ends in the first belt of Thornwood. See [design references](0.35-world-geography.md), [tuning](economy.md), [implementation](technical-architecture.md) and [Linux checks](playtesting.md#035--the-first-expedition).

![Gullcross tide clock and the four approaches](art/expedition/gullcross.jpg)

[Salt Head](art/expedition/clifftop.jpg) · [High road](art/expedition/ruin.jpg) · [Town approach](art/expedition/arrival.jpg) · [Granary](art/expedition/rats.jpg) · [Farm fork](art/expedition/farm.jpg) · [Southern fields](art/expedition/cart.jpg) · [Wind pump](art/expedition/pump.jpg) · [Split willow](art/expedition/willow.jpg) · [Field care](art/expedition/field.jpg) · [Hood and satchel](art/expedition/hood.jpg)

## Mac walkthrough

1. Pull main with GitHub Desktop. Import game/project.godot in standard Godot 4.7.2. F5 uses its own solo character. For shared play, stop F5 and double-click **Kettlewick.command**. Keep Terminal open. Two humans on a [trusted LAN](multiplayer.md) are best for sustained steering. Switching windows stops steering.
2. Reopen existing characters, then compare fresh names. Each newcomer can take a rat east of the well and choose a permanent path at Sella. Check the Healer’s white shirt, stone, glow and self-care. Check any existing mantles, circlets, studies and injuries. Try I to turn the portrait and change pieces independently. A raised hood covers a circlet.
3. Ask Vey about the carriers. Take the lantern road south past Bram. On the diagonal, south is down-left and east is down-right. Use B for bearings, V to compare angles and F4 for a clean shot. Take separate paths after the cut and meet at the Gullcross clock. Time the trip and try to describe where you parted. Three rats earn a one-time payment at the inn that buys all three alternatives at Tarn’s.
4. Walk east together. Split briefly in the farms, then try to find each other by describing what you see. Enter speaks only nearby. Record what you called the meeting spot. Watch a den through a full patrol. At a bristleback, press the Fighter forward and steer the Healer into their back. Break off together if Spirit runs low. Save the notch for a light fall. The Healer can raise by pressing into the fallen player. A deep fall needs E to return wounded.
5. Find the red wool and talk to its keeper. Each traveler should ask for themselves. Try a different crossing on the way back. Tell Vey what you learned and compare both clients with a hood up and down. F6 and sign back in, then close the windows, type **q** and Return in Terminal, relaunch and check both outfits and positions.
6. Repeat with a third person using only a player-made sketch or description. Time the first walk, guided return and rescue separately. Record the first wrong turn, any obscured bites and F3 frame rates at normal and maximum zoom after 1 and 30 minutes. Keep the route spoiler below for a second attempt.

<details>
<summary>Guide’s notes and discovery spoilers</summary>

The wind pump marks the northern wooden span. Save time to regroup across it. The stone bridge by the split willow leads to a quieter bank. Look for [two pale cairns](art/expedition/gap.jpg) in the thorn bank between the two broad routes. The second hedge has a long southern end. [Iri’s drying frames](art/expedition/madder.jpg) stand beyond it. Learn the source of the dye and bring the news to Vey in Kettlewick. Existing Ember owners keep their original mantle and unlock the other cuts without receiving a duplicate.

</details>

## Creator feedback

**0.35 first pass** — The farms, eastern exploration and white shirt worked well. Gullcross felt too close, stationary enemies too easy to avoid and rats slightly too small. [Rescue communication and selection recollections](decisions.md#rescue-communication-for-discussion) are recorded separately from the implemented changes.

**Milestone handoff** — The creator confirmed 0.33 and 0.34 complete and playtested. Preserve the diagonal, motion, contact, facing, continuous care and blue glow. Sound and PvP stay deferred.


**0.34 Mac review** — The creator liked the glow intensity and requested a slightly slower pulse. Both layers now pulse every 1.12 seconds, up from 0.90 seconds.

**0.34 paired play** — The Healer sometimes appeared to face away on their own screen while the other player saw them facing the wound. The creator wants facing to remain trustworthy for directional damage and a prominent blue pulse on both participants. Self-care should light the Healer alone. Sound stays deferred.

**0.34 follow-up** — Continuous companion healing is slower than the well. Self-care is continuous by experiment. During overlap, add Spirit costs and double the personal Health drain. Both roles keep their ordinary outfit. See [clothing plans for 0.35](roadmap.md).

**During 0.34** — Requested a small red bar only while wounded and a smaller stone in the hand. Both changes are in the linked renders.

**Creator feedback on 0.31** — Approved in full, including Kettlewick, smaller passive rats, wider bristleback awareness, randomized respawns while camping and the default 30° view. The diagonal is substantially closer to the concept art. Preserve the feel and the single-player F5 workflow.

**Creator feedback on 0.32** — Multiplayer works on Mac. The chat entry extended below the window. The creator requested speech bubbles and steering while typing.
