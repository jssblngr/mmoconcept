# Combat rhythm, Balance and recovery

**Confirmed.** The central decision is whether to spend another swing or preserve enough Balance to survive the reply. See [movement and inertia](movement.md) for how the player engages and disengages.

## Rhythm and training

Each swing spends Balance, including a miss. For a given setup the interval stays fixed as Balance falls. Exhaustion prevents further swings until Balance regenerates. Trainers can change capacity, recovery rate and cost per swing. A lesson can improve one capability while slowing recovery or increasing expenditure.

Equipment should feel distinct through reach, cost and rhythm. **Experimental.** Try different fixed intervals by equipment type. **Deferred.** Advanced training could speed up or slow down that baseline, including a possible faster rogue discipline. Test one source of speed changes at a time.

[Gorvin's fighter calculator](http://gorvin.50webs.com/CLRev/dps.html) models maximum Balance, recovery per tick and cost separately. It derives cost from offense and checks for enough Balance to cover a swing. This is a community reference. Our coefficients and timing remain open.

## Defense and position

**Confirmed.** High Balance increases the chance to evade and reduces damage when a hit lands. Independent defensive training also matters. Relative position affects both sides of an encounter.

**Proposed.** Use the fraction of Balance remaining for the defensive bonus. Preserve a baseline from defensive training at exhaustion. Compare front, flank and rear using the defender's facing when the hit resolves. Apply the positional advantage once per exchange to avoid counting the same angle twice. Make facing readable from the fixed camera.

## Health

**Confirmed.** Natural Health recovery is negligible. A dedicated teacher offers self-recovery that takes substantial investment and remains less efficient than a healer. Balance recovers independently of Health.

**Proposed.** Offer care from a resident in the starting settlement so a solo beginner can recover between trips. Keep it local so a healer still determines how long an expedition can stay out.

## Proposed timing rules for M1

- Require the full cost at commitment. Charge once. A miss consumes the same opportunity. Keep the commitment point within the animation open for testing.
- Start the next swing as soon as the interval has elapsed, enough Balance has returned and directional contact remains eligible. Never bank missed opportunities or reset the timer on a toggle, target change or equipment swap.
- Regenerate Balance during engagement. Disengaging lets the reserve rebuild because spending stops. Prevent any usable starter setup from costing more per swing than its entire reserve.
- Show a subtle mark on the Balance bar for the next swing's cost. Keep exact values in development tools.

## Future playtests

| Situation | Check |
| --- | --- |
| Same setup at high and low affordable Balance | Equal swing spacing until the next swing becomes unaffordable |
| Recovery reaches the exact cost after the interval | One swing if still pressing forward, none if the coast has ended |
| Increase capacity alone | Longer opening burst without changing the recovery rate |
| Increase recovery alone | Shorter exhaustion pauses without faster baseline swings |
| Repeat identical incoming attacks at high and low Balance | Compare evasion and damage per landed hit separately, then compare total Health lost |
| Repeat from front, side and rear with roles reversed | Both players and creatures benefit predictably from positioning |
| Disengage before exhaustion versus maintaining contact | Withdrawal can preserve Health without becoming mandatory after every swing |
| Solo beginner returns wounded | Can resume exploration without waiting for passive regeneration or another player to log in |

## POC 0.2 playtest

Two bristlebacks wait beside the road. They chase directly and return home when the player escapes. They do not plan routes around walls. Each resets its Health on arriving home. The player begins equipped, and a swing commits immediately when contact, direction, time and Balance allow it. The best aligned creature receives the swing, with a small preference for the current target. While steering into contact, small sideways deviations are absorbed. Turning sideways, braking or retreating releases that assistance. Every committed swing shows a short arc, including misses. Only bites currently model directional defense. Only the font near spawn restores Health. The two wearable slots are cosmetic. Trained defenses remain deferred.

Developer tuning lives in game/encounter.gd. The initial interval is 0.85 seconds with a cost of 31 and continuous recovery of 12 per second. Starting with full Balance, four consecutive swings are affordable before a pause. The goal is to feel the pause and decide whether to disengage earlier. R restarts this test without a penalty.
