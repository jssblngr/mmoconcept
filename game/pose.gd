extends RefCounted

# What a creature's body is doing, over and above walking, winding up and
# striking (0.48). The server decides it and every client draws it, because
# each one is a tell: a head coming up, a hoof raking the ground.

const EASY := 0      # nothing in particular
const FEED := 1      # head down: grazing, rooting, picking at the tide line
const WATCH := 2     # head up and still, looking at whoever is near
const WARN := 3      # last warning: raking the ground, rearing, bristling
const CHARGE := 4    # head down and committed
const DAZED := 5     # missed and paying for it
const FLY := 6       # off the ground
const REST := 7      # lying down
const CALL := 8      # howling, whistling, summoning
const HIDE := 9      # under the water, in the burrow, or faded by daylight
const STALK := 10    # low and slow
const CLIMB := 11    # coming down a trunk, head first
const MOUNT := 12    # and going up it again, backwards
const HAUL := 13     # crawling with something in tow (dragged.gd)
const COUNT := 14
