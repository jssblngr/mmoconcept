extends RefCounted

# One fish (making/fishing.gd). It is really somewhere, on the server, whether
# or not anybody can see it. Off the hook it keeps a place of its own, comes
# up where it can be seen and goes down again. On the hook fishing.gd moves it.

# Off the hook.
const AWAY := 0              # not here: caught, or it's the wrong hour
const HOME := 1              # about its own place
const CURIOUS := 2           # on its way to somebody's bait
const TAKING := 3            # at the bait
const FLED := 4              # got away, and gone to deep water
const HOOKED := 5

var kind := ""
var spec := {}               # its row under kinds in making.json
var entry := {}              # its row under stock
var rng: RandomNumberGenerator
var state := AWAY
var spot := Vector2.ZERO
var way := Vector2.RIGHT     # where its nose points
var home := Vector2.ZERO
var pounds := 1.0
var clock := 0.0             # seconds left of whatever it is doing
var up := false              # near enough the surface to be seen
var rises := 0               # rings it has left on the surface
var _surface := 0.0
var _aim := Vector2.ZERO

# How large it looks: 1 is the old one under the pier.
func size() -> float:
	return clampf(pow(pounds/42.0,.36),0,1)

func arrive(at: Vector2,from: Vector2):
	home = at
	spot = from
	pounds = snappedf(lerpf(spec.pounds[0],spec.pounds[1],pow(rng.randf(),1.6)),.1)
	state = HOME
	up = false
	_surface = rng.randf_range(1,4)
	_aim = at

func leave(seconds: float):
	state = AWAY
	clock = seconds
	up = false

func flee(from: Vector2,seconds: float):
	if state in [AWAY,HOOKED]:
		return
	state = FLED
	clock = seconds
	up = true
	rises += 1
	way = (spot-from).normalized() if spot.distance_to(from)>.1 else way
	_surface = .8

# A tick off the hook. current is the water's own movement here.
func swim(dt: float,current: Vector2):
	if state==AWAY or state==HOOKED:
		return
	if state==FLED:
		clock -= dt
		_surface -= dt
		if _surface>0:
			spot += way*4.0*dt
		else:
			up = false
			if clock<=0:
				# Back where it belongs, without anybody seeing it come.
				spot = home
				state = HOME
				_surface = rng.randf_range(2,5)
		return
	if state!=HOME:
		up = true
		return
	_surface -= dt
	if _surface<=0:
		up = not up
		_surface = rng.randf_range(spec.shows[0],spec.shows[1]) if up else rng.randf_range(spec.hides[0],spec.hides[1])
		if up and spec.rises:
			rises += 1
	if spot.distance_to(_aim)<.3 or rng.randf()<dt*.12:
		_aim = home+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*float(entry.roam)
	var to := _aim-spot
	spot += to.limit_length(1.0)*float(spec.idles)*dt
	# In a current it hangs with its nose into it. In still water it looks
	# where it is going.
	var nose := -current if current.length()>.6 else to
	face(nose,2.5*dt)

func face(toward: Vector2,most: float):
	if toward.length()>.05:
		way = Vector2.from_angle(rotate_toward(way.angle(),toward.angle(),most))
