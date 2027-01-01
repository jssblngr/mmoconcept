extends RefCounted

# Whether the world has fallen behind the clock. The engine lets go of whatever time a
# long frame leaves over (host.gd, max_physics_steps_per_frame), and never comes back to
# it. Everybody's own game goes on meanwhile, and sends a step for each sixtieth of a
# second. The steps the world has not taken wait (world.gd MAX_PENDING), and once as many
# wait as may, each further one is left out, and whoever took it is put back by 11 cm.
# So the world takes the ticks it missed a little later, one more at a time, and until it
# has, as many more steps may wait.
const TICK := 1000000.0/60
const LETS := 2              # so many late is only how ticks fall into frames
const MOST := 20             # a third of a second. What is later than that is let go
const QUICK := 7000          # microseconds: two such ticks still fit between two frames

var _since := -1.0           # when the first one was due, in microseconds
var _ran := 0

# One tick begins now.
func ran(now: int):
	if _since<0:
		_since = now
	_ran += 1

# How many there should have been by now and were not.
func late(now: int) -> int:
	if _since<0:
		return 0
	var out := floori((now-_since)/TICK)+1-_ran
	if out>MOST:
		_since += (out-MOST)*TICK      # gone for good
		return MOST
	return maxi(0,out)

# Whether to take one more, after one that took so many microseconds. A server with too
# much to do goes on running slow: more of it would not help.
func again(now: int,took: int) -> bool:
	return took<QUICK and late(now)>=LETS
