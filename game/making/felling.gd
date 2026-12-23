extends "res://making/work.gd"

# One ash: felled, worked free if it hangs, and split (docs/crafting/felling.md).
#
# Where somebody stands is where the axe goes in. Pointing beside the trunk
# shuffles them round it, pointing at it swings. Every blow leaves a loose chip
# standing to one side, and that is where the next one belongs. The cuts, the
# lean, the wind and any shoulder against the trunk decide which way it goes
# and when. Nothing here is rolled at the moment it matters: what will happen
# can be read off the tree beforehand.
#
# Angles are of the ground, 0 east and counted toward north. Depths are shares
# of the trunk's radius, so 1 is the heart.

const STANDING := 0
const FALLING := 1
const HUNG := 2
const LYING := 3
const SPLIT := 4             # the billets lie there
const GROWING := 5

# What a blow was.
const PLAIN := 0
const CHIP := 1              # it met the loose chip
const WEDGED := 2            # the same spot again
const PINCHED := 3           # the cut closed on the blade
const TOGETHER := 4          # a chip, in time with somebody else's blow

const RING := 24             # places round the trunk a cut is kept for
const STEP := TAU/RING
const TALL := 9.0            # metres to the top
const TRUNK := 5.6           # of it a log
const BUTT := .9             # the log lies this far from the middle of the stump
const GIRTH := .40
const STANCE := 1.05         # feet from the middle of the trunk
const BESIDE := 1.0          # feet from the middle of a log
const COMPASS := ["east","north-east","north","north-west","west","south-west","south","south-east"]

var state := STANDING
var clock := 0.0             # seconds in this state
var since := 0.0             # seconds since it came down
var age := 0.0               # seconds this tree has been watched, for its sway
var look := 0                # 0 to 255: its shape and its grain, the same for all who see it
var lean := Vector2.ZERO
var hollow := -1             # which place round the trunk is rotten, or -1
var deep := PackedFloat32Array()
var wind := Vector2.ZERO
var pull := Vector2.ZERO     # what the cuts, lean, wind and shoulders add up to
var tilt := Vector2.ZERO     # how far the top hangs over, metres
var load_ := 0.0             # 1 and it goes
var alarm := 0               # 1 it ticks, 2 it creaks, 3 it shivers
var told := 0
var heart := NAN             # the middle of the notch being cut
var last := NAN              # where the last blow went in
var loose := NAN             # where the loose chip stands
var blows := 0
var blow_kind := PLAIN
var blow_by := ""
var blow_at := -10.0         # age at the last blow
var knocks := 0
var dull := false
var doing := {}              # who -> what their hands and feet are doing

var way := Vector2.RIGHT     # the way it falls or lies
var angle := 0.0             # 0 upright, PI/2 down
var speed := 0.0
var roll := 0.0              # hung: which way it is rolled, 1 and it comes off
var rolling := 0.0
var against := ""            # the tree it hangs in
var crashes := 0
var whole := 2               # the log: 2 sound, 1 cracked across something, 0 torn
var bedded := false
var billets := 0
var feel := 0                # 0 plain, 1 supple, 2 stiff
var fellers := {}            # who cut at it

var opened := false          # the split has been opened
var flip := false            # and runs from the top down
var along := 0.0
var off := 0.0               # -1 to 1 across the log
var bend := 0.0
var path := PackedFloat32Array()
var from_middle := 0.0
var from_grain := 0.0
var curve := 0.0
var measured := 0

func ready():
	grow_new()

func grow_new():
	state = STANDING
	clock = 0
	since = 0
	look = rng.randi()%256
	lean = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(tuning.lean[0],tuning.lean[1])
	hollow = rng.randi()%RING if rng.randf()<tuning.hollow else -1
	deep.resize(RING)
	deep.fill(0)
	alarm = 0
	told = 0
	load_ = 0
	heart = NAN
	last = NAN
	loose = NAN
	angle = 0
	speed = 0
	roll = 0
	rolling = 0
	billets = 0
	opened = false
	fellers.clear()
	doing.clear()
	pull = lean
	tilt = lean*tuning.hang

# ---------------------------------------------------------------- the seam

func log_from() -> Vector2:
	return at+way*BUTT

func log_to() -> Vector2:
	return at+way*TRUNK

func away(point: Vector2) -> float:
	if state==LYING:
		return minf(point.distance_to(at),point.distance_to(Geometry2D.get_closest_point_to_segment(point,log_from(),log_to())))
	return point.distance_to(at)

func offer(_hand) -> String:
	match state:
		STANDING: return "Fell this ash"
		HUNG: return "Work it free"
		LYING: return "Split this log"
	return ""

func refuses(_hand) -> String:
	if state!=STANDING and state!=HUNG and state!=LYING:
		return "Not just now."
	if hands.size()>=(2 if state==LYING else 4):
		return "There is no room for another."
	return ""

func says(hand) -> String:
	var d := doings(hand)
	if state==STANDING:
		if d.push:
			return "Take up the axe"
		return "Put your shoulder to it" if half_through() else "Knock on the trunk"
	if state==LYING and not d.split:
		return "Split this log"
	return ""

# Once it has ticked it stays so, though the load comes and goes with the wind.
func half_through() -> bool:
	return told>=1

func doings(hand) -> Dictionary:
	if not doing.has(hand.who):
		doing[hand.who] = {"cool":.5,"wind":0.0,"power":0.0,"stuck":0.0,"vel":0.0,"was":NAN,"travel":0.0,"wedges":0,"push":false,"swap":0.0,"split":false,"side":0.0,"lean":0.0}
	return doing[hand.who]

func join(hand):
	doing.erase(hand.who)
	var d := doings(hand)
	if state==STANDING:
		hand.say("You take up the axe. Point beside the trunk to step round it, and at it to strike.")
	elif state==HUNG:
		hand.say("It is caught fast. Rock it: push the way it rolls, and again as it comes back.")
	elif state==LYING:
		begin_split(hand,d)

func part(hand,_why: String):
	doing.erase(hand.who)

func keeps(hand) -> bool:
	return state==STANDING or state==HUNG or (state==LYING and doings(hand).split)

func press(hand):
	var d := doings(hand)
	if state==STANDING:
		if (half_through() or d.push) and age>=d.swap and d.wind<=0:
			d.push = not d.push
			d.swap = age+.7
			d.wind = 0.0
			hand.say("You put your shoulder to the trunk." if d.push else "You take up the axe again.")
		elif not half_through():
			knock(hand)
	elif state==LYING and not d.split:
		if away(hand.point)>reach:
			hand.say("Walk up to the log first.")
		elif hands.filter(func(h): return doings(h).split).size()<2:
			begin_split(hand,d)

# The trunk rings, or on its hollow side it doesn't.
func knock(hand):
	knocks += 1
	dull = soft((hand.point-at).angle())
	hand.say("A dull sound. It is hollow on this side." if dull else "It rings. Sound wood on this side.")

func soft(theta: float) -> bool:
	return hollow>=0 and absf(angle_difference(theta,hollow*STEP))<deg_to_rad(40)

func step(dt: float,at_it: Array,air: Dictionary):
	clock += dt
	age += dt
	wind = breeze(air.hour,air.moon)*tuning.wind
	if state!=STANDING:
		since += dt
	for hand in at_it:
		hand.tow = Vector2.ZERO
	match state:
		STANDING: stand_there(dt,at_it,air)
		FALLING: fall(dt,air)
		HUNG: hang(dt,at_it,air)
		LYING: split(dt,at_it)
		SPLIT:
			if clock>tuning.lies:
				set_state(GROWING)
		GROWING:
			if since>=tuning.regrow:
				grow_new()

func set_state(to: int):
	state = to
	clock = 0
	for d in doing.values():
		d.wind = 0.0
		d.push = false

func wake(seconds: float):
	if state==STANDING:
		if seconds>tuning.regrow:
			grow_new()
		return
	since += seconds
	if since>=tuning.regrow:
		grow_new()
	elif seconds>tuning.lies and state!=GROWING:
		set_state(GROWING)

# The wind of this hour, the same for the whole stand.
static func breeze(hour: float,moon: float) -> Vector2:
	var turn := hour*.7+1.9*sin(moon*2.1+hour*.35)
	return Vector2.from_angle(turn)*(.6+.4*sin(hour*2.3+moon))

# ---------------------------------------------------------------- the axe

func stand_there(dt: float,at_it: Array,air: Dictionary):
	var shoulders := Vector2.ZERO
	for hand in at_it:
		var d := doings(hand)
		var inward: Vector2 = (at-hand.point).normalized() if hand.point!=at else Vector2.UP
		feet(hand,d,inward,dt)
		if d.push:
			hand.turn(inward)
			if braced(hand,inward):
				shoulders += inward*hand.heading.length()
		else:
			axe(hand,d,inward,dt)
	reckon(shoulders,dt)
	warn(air)
	if load_>=1:
		topple(air)

func braced(hand,inward: Vector2) -> bool:
	return hand.heading.length()>.3 and inward.dot(hand.heading.normalized())>.7 and hand.point.distance_to(at)<STANCE+.4

# Round the trunk, a little at a time. Pointing at it holds still. How far
# beside it is how quickly they go.
func feet(hand,d: Dictionary,inward: Vector2,dt: float):
	var out: Vector2 = hand.point-at
	var beside := inward.angle_to(hand.heading) if hand.heading.length()>.15 else 0.0
	var want: float = signf(beside)*smoothstep(deg_to_rad(12),deg_to_rad(60),absf(beside))*tuning.shuffle*minf(1.0,hand.heading.length()*1.5)
	if absf(beside)>deg_to_rad(80):
		want *= 1.5
	# They find their place rather than slide past it: by the chip, and across
	# from the way it means to go, where a back cut belongs.
	var place_ := absf(angle_difference(out.angle(),loose)) if not is_nan(loose) else PI
	if load_>.4:
		place_ = minf(place_,absf(angle_difference(out.angle(),pull.angle()+PI)))
	want *= lerpf(.35,1.0,smoothstep(deg_to_rad(6),deg_to_rad(24),place_))
	if d.wind>0:
		want = 0.0
		# Feet settle under the blow.
		if not is_nan(loose):
			var slip := angle_difference(out.angle(),loose)
			if absf(slip)<deg_to_rad(20):
				want = -clampf(slip*3.0,-.35,.35)
	if d.stuck>0:
		want *= .3
	d.vel = move_toward(d.vel,want,9.0*dt)
	var sideways := inward.rotated(PI*.5)
	hand.tow = sideways*d.vel-out.normalized()*clampf((out.length()-STANCE)*5.0,-2.0,2.5)
	hand.turn(inward)
	var theta := out.angle()
	if not is_nan(d.was):
		d.travel += absf(angle_difference(d.was,theta))
	d.was = theta

func axe(hand,d: Dictionary,inward: Vector2,dt: float):
	d.cool = maxf(0,d.cool-dt)
	if d.stuck>0:
		# Stepping aside works it loose sooner than waiting does.
		var aside: bool = absf(inward.angle_to(hand.heading))>deg_to_rad(25) and hand.heading.length()>.3
		d.stuck -= dt*(2.5 if aside else 1.0)
		return
	if d.wind>0:
		d.wind -= dt
		if d.wind<=0:
			blow(hand,d)
		return
	var aim := absf(inward.angle_to(hand.heading))
	if d.cool>0 or hand.heading.length()<.3 or aim>deg_to_rad(32) or hand.point.distance_to(at)>STANCE+.3:
		return
	# Two people strike by turns, never at once.
	if age-blow_at<.35 and blow_by!=hand.who or hands.any(func(h): return h!=hand and doings(h).wind>0):
		return
	d.power = hand.heading.length()
	if hand.spend(tuning.effort*lerpf(.6,1.0,d.power)):
		d.wind = tuning.windup
		d.cool = tuning.rhythm

func depth(theta: float) -> float:
	var i := fposmod(theta,TAU)/STEP
	var a := int(i)%RING
	return lerpf(deep[a],deep[(a+1)%RING],i-floorf(i))

# The deepest cut within so many places of here.
func deepest(theta: float,reach_:=3) -> float:
	var best := 0.0
	var i := roundi(fposmod(theta,TAU)/STEP)
	for k in range(-reach_,reach_+1):
		best = maxf(best,deep[posmod(i+k,RING)])
	return best

# How the cut on this side gapes, 1, or closes, -1, as the tree sways.
func gape(theta: float) -> float:
	return -swaying()*cos(angle_difference(theta,pull.angle()))*smoothstep(.45,.9,load_)

func swaying() -> float:
	return sin(TAU*age/tuning.sway)

func blow(hand,d: Dictionary):
	var theta: float = (hand.point-at).angle()
	var notch := deepest(theta)
	var begun: bool = not is_nan(last) and absf(angle_difference(last,theta))<deg_to_rad(75)
	var open := gape(theta)+shouldered(theta)
	var bite: float = tuning.bite
	var from := depth(theta)
	var beat := age-blow_at
	var other: bool = blow_by!=hand.who and beat<tuning.rhythm*1.2
	blow_kind = PLAIN
	if begun and not is_nan(loose) and absf(angle_difference(loose,theta))<deg_to_rad(tuning.near):
		blow_kind = CHIP
		from = maxf(from,notch)
		bite = tuning.chip*lerpf(1.15,.75,absf(angle_difference(loose,theta))/deg_to_rad(tuning.near))
		if other:
			blow_kind = TOGETHER
			bite *= 1.25
	elif begun and absf(angle_difference(last,theta))<deg_to_rad(10):
		blow_kind = WEDGED
		bite *= 1.15
	elif begun:
		# Beside the chip it glances: the wood there still stands together.
		bite *= .5
	if open<-.45:
		blow_kind = PINCHED
		bite *= .3
		d.stuck = 1.6
	elif open>0:
		bite *= 1.0+.4*minf(open,1.0)
	bite *= lerpf(.55,1.1,d.power)*(1.0-.35*minf(notch,1.0))
	if soft(theta):
		bite *= 1.6
	cut(theta,minf(from+bite,1.05))
	# A step into the blow puts your weight behind it, and costs less.
	if blow_kind==WEDGED:
		d.wedges += 1
		hand.player.balance = maxf(0.0,hand.player.balance-3.0)
		if d.wedges>=2:
			d.stuck = 1.1
			if d.wedges==2:
				hand.say("The blade is wedged. Shift your feet and strike beside it.")
	else:
		d.wedges = 0
		if (d.travel>deg_to_rad(10) and blow_kind==CHIP) or blow_kind==TOGETHER:
			hand.player.balance = minf(hand.player.capacity,hand.player.balance+tuning.effort*.45)
	if blow_kind==PINCHED:
		hand.say("The cut closes on the blade. Wait for the tree to lean away.")
	d.travel = 0.0
	blows += 1
	blow_by = hand.who
	blow_at = age
	fellers[hand.who] = true
	if begun:
		heart += angle_difference(heart,theta)*.05
	else:
		heart = theta
	last = theta
	loosen(theta)

# Where the next chip stands: to one side of this blow, mostly back across the
# middle of the notch. Not always, so it pays to look.
func loosen(theta: float):
	var over := angle_difference(theta,heart)
	var side := signf(over) if absf(over)>deg_to_rad(6) else (1.0 if rng.randf()<.5 else -1.0)
	if rng.randf()<tuning.turnabout:
		side = -side
	var next := theta+side*deg_to_rad(rng.randf_range(20,44))
	if absf(angle_difference(heart,next))>deg_to_rad(42):
		next = theta-side*deg_to_rad(rng.randf_range(20,40))
	loose = fposmod(next,TAU)

# A cut is flat, as an axe leaves it: the rest of the trunk stands behind a
# straight line across it.
func cut(theta: float,to: float):
	for i in RING:
		var beside := absf(angle_difference(theta,i*STEP))
		if beside<deg_to_rad(80):
			deep[i] = clampf(maxf(deep[i],1.0-(1.0-minf(to,.98))/cos(beside)),0,1.05)
	var mid := roundi(fposmod(theta,TAU)/STEP)%RING
	deep[mid] = maxf(deep[mid],to)

# A friend's shoulder on the far side holds the cut open.
func shouldered(theta: float) -> float:
	var held := 0.0
	for h in hands:
		if doings(h).push and h.heading.length()>.3:
			held = maxf(held,cos(angle_difference(theta,(h.point-at).angle())))
	return held*.7

# ---------------------------------------------------------------- the tree

# What the cuts, the lean, the wind and the shoulders come to.
func reckon(shoulders: Vector2,_dt: float):
	var cuts := Vector2.ZERO
	for i in RING:
		cuts += Vector2.from_angle(i*STEP)*pow(maxf(deep[i],0),3)
	pull = cuts+lean+wind+shoulders.limit_length(2.0)*tuning.push
	if hollow>=0:
		pull += Vector2.from_angle(hollow*STEP)*.05
	var toward := pull.angle()
	var strong := 1.0
	if hollow>=0:
		strong = .94
	var help := (lean+wind).dot(pull.normalized())
	var cut_through := deepest(toward,1)+1.25*deepest(toward+PI,2)
	load_ = cut_through/(tuning.stands*strong)*(1.0+.35*help) if cut_through>.05 else 0.0
	if cut_through>.5:
		load_ += .16*shoulders.dot(pull.normalized())+.02*swaying()
	if deepest(0,RING/2)>=1.0:
		# Cut to the heart from anywhere, nothing holds it.
		load_ = maxf(load_,1.0)
	tilt = (lean+wind*.4)*tuning.hang+pull*(1.5*load_*load_)
	tilt = (tilt+pull.normalized()*swaying()*(.05+.4*smoothstep(.4,1,load_))).limit_length(1.9)

func warn(air: Dictionary):
	alarm = 3 if load_>.88 else 2 if load_>.72 else 1 if load_>.55 else 0
	if alarm>told:
		told = alarm
		var line: String = ["","A tick, deep in the trunk.","It creaks. It means to go %s." % compass(pull),"The crown shivers. It is going %s. Mind yourself." % compass(pull)][alarm]
		for hand in (air.near.call(at,TALL+2) if alarm==3 else hands):
			hand.say(line)

static func compass(v: Vector2) -> String:
	return COMPASS[posmod(roundi(v.angle()/(TAU/8)),8)]

func topple(air: Dictionary):
	var toward := pull.angle()
	# Uncut wood at the back tears, and drags it off toward its lean.
	var hinge := smoothstep(.10,.28,deepest(toward+PI,2))
	var sags := lean+wind
	toward += (1.0-hinge)*clampf(angle_difference(toward,sags.angle()),-deg_to_rad(60),deg_to_rad(60))
	whole = 2 if hinge>=.5 else 0
	go(Vector2.from_angle(toward),asin(clampf(tilt.length()/TALL,.03,.25)),air)

func go(toward: Vector2,from: float,air: Dictionary):
	way = toward.normalized()
	angle = from
	speed = 0.0
	set_state(FALLING)
	for hand in air.near.call(at,TALL+3):
		hand.say("It’s going, to the %s! Click and run." % compass(way) if hand in hands else "Timber! To the %s." % compass(way))

# Another tree in the way, or "".
func in_the_way(toward: Vector2) -> String:
	var best := INF
	var found := ""
	for w in works.values():
		if w==self or w.kind!=kind or w.state!=STANDING:
			continue
		var to: Vector2 = w.at-at
		var far := to.dot(toward)
		if far>1.5 and far<TALL-.8 and absf(to.cross(toward))<tuning.catch and far<best:
			best = far
			found = w.id
	return found

# How far over it can go: down, or into the crown of another.
func rest_angle(other: String) -> float:
	return PI*.5 if other=="" else atan2(works[other].at.distance_to(at),5.2)

func fall(dt: float,air: Dictionary):
	# Slowly at first, while the last of the wood lets go.
	speed += tuning.weight*sin(angle)*lerpf(.08,1.0,smoothstep(0.0,3.6,clock))*dt
	angle += speed*dt
	var other := in_the_way(way)
	var stop := rest_angle(other)
	if angle<stop:
		return
	angle = stop
	crashes += 1
	if other:
		var tree = works[other]
		if tree.load_>.6:
			# It was half cut through already, and goes over with this one.
			tree.whole = 0
			tree.go(way,.12,air)
			angle = stop-.02
			speed *= .3
			return
		against = other
		roll = 0.0
		rolling = 0.0
		set_state(HUNG)
		for hand in air.near.call(at,TALL+3):
			hand.say("It hangs in the next tree.")
		return
	land(air)

func land(air: Dictionary):
	set_state(LYING)
	since = 0.0
	along = 0.0
	off = 0.0
	bend = 0.0
	opened = false
	path.clear()
	from_middle = 0.0
	from_grain = 0.0
	curve = 0.0
	measured = 0
	bedded = near_line(tuning.bed,1.1)
	var struck := false
	for w in works.values():
		if w.kind!=kind:
			continue
		for rock in w.tuning.get("rocks",[]):
			struck = struck or near_line(rock,rock[2]*.7+.25)
		if w!=self and w.state==LYING:
			struck = struck or Geometry2D.segment_intersects_segment(log_from(),log_to(),w.log_from(),w.log_to())!=null
	if struck and whole==2:
		whole = 1
	var by: Array = fellers.keys()
	for hand in air.near.call(at+way*TALL*.55,TALL):
		var q := Geometry2D.get_closest_point_to_segment(hand.point,at+way*.6,at+way*TALL)
		var side: float = q.distance_to(hand.point)
		var far: float = (hand.point-at).dot(way)
		if side<.75:
			hand.hurt(tuning.crush,"The tree comes down on you.",10.0)
			hand.tell("under_tree",{"who":hand.who})
		elif far>TRUNK*.75 and side<1.7:
			hand.hurt(tuning.swipe,"The branches come down on you.",10.0)
		elif hand.who in by:
			hand.say(verdict())
			if bedded and whole==2 and hand.who==by[0]:
				hand.tell("tree_bedded",{"who":hand.who})

func near_line(place: Array,within: float) -> bool:
	var p := Vector2(place[0],place[1])
	return Geometry2D.get_closest_point_to_segment(p,at+way*1.5,log_to()).distance_to(p)<within

func verdict() -> String:
	if whole==0:
		return "The trunk tore as it went: nothing was cut behind it. It lies split and ragged."
	if whole==1:
		return "It came down across something hard, and the trunk cracked."
	return "It lies along the brushwood bed, sound from end to end." if bedded else "It lies on the grass, sound."

# ---------------------------------------------------------------- hung up

# Caught, it rolls like a pendulum. Push the way it is moving and it swings
# wider. Two people move it twice as far.
func hang(dt: float,at_it: Array,air: Dictionary):
	var across := way.rotated(PI*.5)
	var push := 0.0
	for hand in at_it:
		var side := 1.0 if across.dot(hand.point-at)>=0 else -1.0
		var spot: Vector2 = at+way*1.1+across*side*1.25
		hand.tow = ((spot-hand.point)*4.0).limit_length(2.5)
		hand.turn(-across*side)
		var by: float = clampf(across.dot(hand.heading),-1,1)
		# Leaning on a tree wears nobody out for long.
		if absf(by)>.2 and hand.spend(14.0*absf(by)*dt):
			push += by
	var turn: float = TAU/tuning.roll
	rolling += (-turn*turn*roll-2*.09*turn*rolling+push*tuning.heave)*dt
	roll += rolling*dt
	if works[against].state!=STANDING:
		# What held it up has gone.
		angle = maxf(angle-.02,.1)
		speed = .2
		set_state(FALLING)
	elif absf(roll)>=1.0 or clock>tuning.hangs:
		var side := signf(roll) if roll else 1.0
		var to: Vector2 = works[against].at-at
		way = to.normalized().rotated(side*(asin(clampf((tuning.catch+.1)/to.length(),0,1))))
		speed = .3
		set_state(FALLING)
		for hand in air.near.call(at,TALL+3):
			hand.say("It rolls off, to the %s!" % compass(way))

# ---------------------------------------------------------------- splitting

# The grain across the log at x, 0 the end the split starts from to 1. From the
# tree's look alone, so what is drawn is what the split follows.
static func grain(look_: int,x: float) -> float:
	var wide := .10+.38*fposmod(look_*.6180,1.0)
	var phase := TAU*fposmod(look_*.3719,1.0)
	var waves := .55+.65*fposmod(look_*.7549,1.0)
	return wide*(sin(TAU*waves*x+phase)-sin(phase)*(1-x)*(1-x))

func begin_split(hand,d: Dictionary):
	d.split = true
	if not opened:
		flip = hand.point.distance_to(log_to())<hand.point.distance_to(log_from())
		opened = true
		along = 0.0
		off = grain(look,0)
		if whole<2:
			off = (.3 if whole else .5)*(1.0 if look%2 else -1.0)
	d.side = 1.0 if way.cross(hand.point-at)>=0 else -1.0
	# Whoever comes walking up is not walking off: they stand first.
	hand.rested = false
	if hands.any(func(h): return h!=hand and doings(h).split):
		hand.say("You take the other half.")
	else:
		hand.say("The split runs to the thinner side. Point where you want it to go.")

func split_way() -> Vector2:
	return -way if flip else way

func split_at(x: float) -> Vector2:
	return log_to().lerp(log_from(),x) if flip else log_from().lerp(log_to(),x)

func split(dt: float,at_it: Array):
	if clock>tuning.lies:
		set_state(GROWING)
		return
	var at_log := at_it.filter(func(h): return doings(h).split)
	if at_log.is_empty():
		return
	clock = 0
	var ahead := split_way()
	var left := ahead.rotated(PI*.5)
	var drive := 0.0
	var want := 0.0
	var ready_ := false
	for hand in at_log:
		var d := doings(hand)
		var spot: Vector2 = split_at(along)-ahead*.2+way.rotated(PI*.5)*BESIDE*d.side
		hand.tow = ((spot-hand.point)*3.0).limit_length(2.8)
		hand.turn(split_at(along)-hand.point)
		ready_ = ready_ or hand.point.distance_to(spot)<1.2 or d.cool<=-2.0
		d.cool -= dt
		drive = maxf(drive,ahead.dot(hand.heading))
		want += left.dot(hand.heading)
	if not ready_:
		return
	var length := log_from().distance_to(log_to())
	bend = move_toward(bend,clampf(want/at_log.size()*(1.0 if at_log.size()<2 else 1.1),-1.1,1.1),dt*5.0)
	# Leaning takes from the driving: it slows, and there is time to answer.
	var pace: float = lerpf(tuning.creep,tuning.run,clampf(drive,0,1)*(1.0-.75*minf(absf(bend),1.0)))
	var run := pace*dt/length
	var slope := (grain(look,minf(along+.01,1))-grain(look,along))/.01
	var wild: float = tuning.wild*(.75 if bedded else 1.0)*(1.25 if whole==0 else 1.0)
	if at_log.size()>1:
		# Each holds a half, and the log lies steadier for it.
		wild *= .65
	off += slope*run+wild*off*run*length+bend*tuning.lever*run*length
	along += run
	var g := grain(look,minf(along,1))
	from_middle += off*off
	from_grain += (off-g)*(off-g)
	curve += g*g
	measured += 1
	while path.size()<RING and path.size()<=along*RING:
		path.append(clampf(off,-1,1))
	if absf(off)>=.9 or along>=1:
		finish(at_log)

func finish(at_log: Array):
	var m := maxi(measured,1)
	var middle := sqrt(from_middle/m)
	var followed := sqrt(from_grain/m)
	var curved := sqrt(curve/m)
	var through := along>=1 and absf(off)<.9
	billets = (2 if whole==2 else 1) if through else (1 if along>.35 and whole>0 else 0)
	feel = 1 if curved>.15 and followed<.13 else 2 if middle<.15 else 0
	var line := ""
	if not through:
		line = "The split runs out through the side%s" % (" and leaves one billet." if billets else ". Firewood.")
	elif billets==2:
		line = "Two true billets."
	else:
		line = "One true billet. The rest was cracked."
	if billets:
		line += [" Plain, honest ash."," Split with the grain: supple, and they spring back."," Straight down the middle, and stiff as a rule."][feel]
	for hand in at_log:
		hand.say(line)
		hand.done()
	set_state(SPLIT)

# ---------------------------------------------------------------- what is told

func solids() -> Array:
	var stump := Vector3(at.x,at.y,GIRTH-.04+BODY)
	match state:
		FALLING:
			# In time to be solid when it lies there, and not while it is overhead.
			if in_the_way(way)=="" and angle>.42:
				return [stump]+row(log_from(),log_to(),.32)
		HUNG:
			return [stump]+row(log_from(),at+way*2.2,.32)
		LYING:
			return [stump]+row(log_from(),log_to(),.32)
	var out := [stump]
	for rock in tuning.get("rocks",[]):
		out.append(Vector3(rock[0],rock[1],rock[2]+BODY))
	return out

# Six depths to a number, five bits each.
static func pack(values: PackedFloat32Array) -> Array:
	var out := []
	for i in range(0,RING,6):
		var n := 0
		for k in 6:
			n |= clampi(roundi(values[i+k]*31) if i+k<values.size() else 0,0,31)<<(k*5)
		out.append(n)
	return out

static func unpack(numbers: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for n in numbers:
		for k in 6:
			out.append(((n>>(k*5))&31)/31.0)
	return out

static func turn_byte(theta: float) -> int:
	return -1 if is_nan(theta) else posmod(roundi(theta/TAU*256),256)

func shown() -> Array:
	if state==STANDING:
		return [state,look,tilt,wind]+pack(deep)+[turn_byte(loose),blows,turn_byte(last),blow_kind,alarm,-1 if hollow<0 else hollow,knocks,int(dull)]
	var halves := PackedFloat32Array()
	for y in path:
		halves.append((y+1)*.5)
	return [state,look,way,wind]+pack(halves)+[angle,roll,along,off,whole,crashes,billets,feel,int(bedded),int(flip),clampi(int(100*since/tuning.regrow),0,100),path.size()]

func mine(hand) -> Array:
	var d := doings(hand)
	return [d.stuck>0,d.push]

func pose(hand) -> Array:
	var d := doings(hand)
	if state==STANDING:
		if d.push:
			return ["",.45,.9]
		if d.stuck>0:
			return ["axe",.3,.9]
		if d.wind>0:
			return ["axe",lerpf(.35,1.0,clampf(d.wind/tuning.windup*1.6,0,1)),lerpf(1.0,.1,clampf(d.wind/tuning.windup*1.6,0,1))]
		var ready_: float = clampf(1.0-d.cool/tuning.rhythm,0,1)
		return ["axe",lerpf(.3,.85,ready_),lerpf(.95,.35,ready_)]
	if state==HUNG:
		return ["pole",.45,.7]
	if state==LYING and d.split:
		return ["maul",.35+.25*absf(sin(age*3.0)),.75]
	return ["axe",.1,.5]

static func problems(tuning_: Dictionary) -> Array:
	for key in ["hollow","hang","wind","push","shuffle","effort","rhythm","windup","bite","chip","near","turnabout","sway","stands","weight","catch","crush","swipe","roll","heave","hangs","creep","run","wild","lever","lies","regrow"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			return ['tuning "%s" should be a number.' % key]
	if not tuning_.get("lean") is Array or tuning_.lean.size()!=2:
		return ['tuning "lean" should be [least, most].']
	if not tuning_.get("bed") is Array or tuning_.bed.size()!=2:
		return ['tuning "bed" should be [east, north].']
	for rock in tuning_.get("rocks",[]):
		if not rock is Array or rock.size()!=3:
			return ['every one of "rocks" should be [east, north, radius].']
	return []
