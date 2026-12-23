extends RefCounted

# One fish (making/fishing.gd). It is really somewhere, on the server, whether
# or not anybody can see it. Off the hook it keeps a place of its own, comes
# up where it can be seen and goes down again, takes fright and gets over it.
# On the hook it has a will: each kind wants to be somewhere, and tries to get
# there in its own way. fishing.gd works out what the line does about it.

# Off the hook.
const AWAY := 0              # not here: caught, or it's the wrong hour
const HOME := 1              # about its own place
const CURIOUS := 2           # on its way to somebody's bait
const TAKING := 3            # at the bait
const FLED := 4              # frightened, and gone to deep water
const HOOKED := 5

# On the hook.
const REST := 0              # it lies there, or lets itself be led
const GATHER := 1            # it has turned to where it wants to go, and is about to
const RUN := 2
const LEAP := 3              # out of the water
const STUCK := 4             # flat on the bottom
const HELD := 5              # behind a post or a rock, and staying there
const SPENT := 6             # on its side

const WARNING := 1.0         # seconds it gathers itself before it goes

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
var fear := 0.0              # 0 easy to 1 gone
var up := false              # near enough the surface to be seen
var rises := 0               # rings it has left on the surface
var _surface := 0.0
var _aim := Vector2.ZERO

# The fight.
var mode := REST
var life := 1.0              # what it has left
var effort := 0.0            # how hard it swims, 0 to 1
var goal := Vector2.ZERO
var turned := 0.0            # how far it has been pulled off its run, radians
var dazed := 0.0             # seconds it is easy to lead after being turned
var stuck := 0.0             # how firmly it sits on the bottom
var runs := 0
var age := 0.0
var side := 1.0
var saw := false             # it has seen who is holding the rod
var far := false             # the run it is on is the long one, for open water

# How large it looks: 1 is the old one under the pier.
func size() -> float:
	return clampf(pow(pounds/42.0,.36),0,1)

func arrive(at: Vector2,from: Vector2):
	home = at
	spot = from
	pounds = snappedf(lerpf(spec.pounds[0],spec.pounds[1],pow(rng.randf(),1.6)),.1)
	state = HOME
	fear = 0.0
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
	fear = 1.0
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
				fear = .35
				_surface = rng.randf_range(2,5)
		return
	fear = maxf(0,fear-dt*.07)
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

# ------------------------------------------------------------- on the hook

func hook():
	state = HOOKED
	life = 1.0
	runs = 0
	age = 0.0
	dazed = 0.0
	saw = false
	far = false
	side = 1.0 if rng.randf()<.5 else -1.0
	begin(REST,.7)

func begin(what: int,seconds: float):
	mode = what
	clock = seconds
	effort = {REST:.12,GATHER:.05,RUN:1.0,LEAP:.4,STUCK:0.0,HELD:.35,SPENT:0.0}[what]
	turned = 0.0
	if what!=RUN and what!=GATHER:
		far = false

# What it does next. angler is who has it, water answers what is out there:
# water.snag(point, from) the post it could get behind, water.deep(point) the
# way out, water.open_water(point, from, metres) the end of a run that hits nothing, water.current(point), water.hole(point).
func choose(angler: Vector2,water):
	var from := (spot-angler).normalized()
	side = -side
	match str(spec.will):
		"plain":
			# It isn't much of a fighter: two or three short tugs, then round.
			goal = spot+from.rotated(side*rng.randf_range(.9,1.4))*4
			begin(GATHER,WARNING)
		"dart":
			# Everywhere at once, and now and then straight at you.
			var at_them: bool = runs>1 and rng.randf()<.3
			goal = angler if at_them else spot+from.rotated(side*rng.randf_range(.1,.85))*6
			begin(GATHER,WARNING*.8)
		"flat":
			if life<.62 and stuck<=0 and runs<1:
				goal = spot+water.deep(spot)*4
				begin(GATHER,WARNING)
			else:
				begin(REST,2.0)
		"posts":
			# For open water first, then for something to get round.
			var post: Vector2 = water.snag(spot,angler)
			goal = post if post.is_finite() and runs%3!=0 else water.open_water(spot,angler,8.0)
			begin(GATHER,WARNING)
		"leap":
			if runs>0 and rng.randf()<.45 and spot.distance_to(angler)>3.5:
				goal = spot+from.rotated(side*.8)*3
				begin(GATHER,WARNING)
				turned = -1.0      # it's going up, not along
			else:
				var stream: Vector2 = water.current(spot)
				goal = spot-(stream.normalized() if stream.length()>.3 else -from)*7
				begin(GATHER,WARNING)
		"hole":
			goal = water.hole(spot)
			if goal.distance_to(spot)<1.5:
				goal = spot+from*4
			begin(GATHER,WARNING*.8)
		"old":
			# It has seen who has it, and it goes. After that it has to be won
			# back, and lies on the bottom or gets round a post on the way.
			# Brought near, it goes again (go).
			if runs==0:
				go(angler,water)
				return
			if runs%2==1:
				stuck = 1.0
				begin(STUCK,30)
				return
			var post: Vector2 = water.snag(spot,angler)
			goal = post if post.is_finite() else water.open_water(spot,angler,8.0)
			begin(GATHER,WARNING*1.3)

# Away from whoever has it, to where there is water to run in. The old one goes
# a long way, and there is no turning it, only leaning on it.
func go(angler: Vector2,water):
	far = str(spec.will)=="old"
	goal = water.open_water(spot,angler,15.0 if far else 8.0)
	begin(GATHER,WARNING*(1.3 if far else 1.0))

func seconds_of_run() -> float:
	if far:
		return rng.randf_range(5.0,6.0)
	return rng.randf_range(spec.run[0],spec.run[1])*(.6+.4*life)

func seconds_of_rest() -> float:
	return rng.randf_range(spec.rest[0],spec.rest[1])*(1.4-.4*life)

# A tick of its own mind. Where it goes is worked out with the line.
func think(dt: float,angler: Vector2,water):
	age += dt
	clock -= dt
	dazed = maxf(0,dazed-dt)
	match mode:
		REST:
			if clock<=0:
				choose(angler,water)
		GATHER:
			face(goal-spot,5.0*dt)
			if clock<=0:
				if turned<0:
					begin(LEAP,1.0)
				else:
					way = (goal-spot).normalized() if goal.distance_to(spot)>.2 else way
					begin(RUN,seconds_of_run())
				runs += 1
		RUN:
			if far:
				# Pulled aside, it comes back to where it was going.
				face(goal-spot,.8*dt)
				if clock<=0 or goal.distance_to(spot)<1.0:
					# It lies out there and gets its breath: win it back.
					begin(REST,rng.randf_range(7,9))
				return
			if str(spec.will)=="hole":
				# Not fast. Heavy, slow heaves, and it doesn't stop for breath.
				effort = .72+.28*sin(age*5.0)
			if str(spec.will)=="flat" and (clock<=0 or goal.distance_to(spot)<.6):
				stuck = 1.0
				begin(STUCK,30)
			elif goal.distance_to(spot)<.6:
				if water.snagged(spot):
					begin(HELD,14)
				else:
					begin(REST,seconds_of_rest())
			elif clock<=0:
				begin(REST,seconds_of_rest())
		LEAP:
			if clock<=0:
				begin(REST,seconds_of_rest())
		SPENT:
			# Left to itself it gets its breath back.
			if clock<=0:
				life = .16
				begin(REST,.6)
