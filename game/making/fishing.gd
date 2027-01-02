extends "res://making/work.gd"

# Fishing (docs/crafting/fishing.md). One work is a whole stretch of water:
# its banks and decks, the fish that live there and everybody with a line out.
#
# E casts, and the float goes under. The cursor held on themselves for a moment
# hooks it, so that every fight begins from the middle. Then the fish pulls one
# of eight ways, and the angler answers the same way, a few times, until it is out.
#
# What is on the hook decides who comes, and how soon. Bread is always there and
# costs nothing. Bait and lures are goods in the satchel. Q changes them, and so
# does using one from the satchel (tools.gd).

const Fish = preload("res://making/fishing_fish.gd")
const Sea = preload("res://sea.gd")
const Angling = preload("res://angling.gd")
const Tools = preload("res://tools.gd")
const ROD := Angling.LOAN    # the one Tarn lends
const ROOM := 6              # rods at one water
const NOTHING := 7           # no kind to be seen
const HOOKS := ["bread","bait","lure"]   # what can be on one. All but the first are goods (items.json)
const BREAD := Tools.BREAD

# What a line is doing.
const READY := 0             # rod in hand, nothing out
const FLYING := 1
const WAITING := 2           # the float is on the water
const FIGHT := 3
const HOLDING := 4           # the fish is out, for everyone to see

# What the angler is told in a few words while they fish (mine).
enum {QUIET,BITE,ON,GOOD,MISSED,THIEF,STRONG,HEAVY,FRAYS}
const WORDS := {
	QUIET:"",
	BITE:"Bite! Cursor in the ring",
	ON:"It’s on! Follow the arrows",
	GOOD:"Good!",
	MISSED:"Missed it. The line’s fraying",
	THIEF:"Something enormous wants your fish",
	STRONG:"It’s a strong one. Follow the arrows",
	HEAVY:"It’s heavier than anything you’ve held",
	FRAYS:"Good! But the line’s going",
}

const WAYS := 8              # how many ways a fish can pull, evenly all round
const HOLD := .2             # seconds the right way that make an answer,
const STEADY := .975         # and held there, within 13 degrees: a cursor that only goes round and round answers nothing
const LEAN := .3             # how far off the cursor has to be
const NEARLY := .85          # and how near the right way: within 32 degrees, so two arrows side by side overlap a little
const CENTRE := .2           # a cursor that is on themselves pulls no harder than this
const SWING := 2.0           # metres it darts
const TELLS := .25           # wear at a pull from which they are told that a fish is strong

class Line:
	var hand
	var slot := 0
	var phase := READY
	var clock := 0.0         # seconds in this phase
	var spot := Vector2.ZERO # the float, or the fish
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var fish                 # who is coming to this bait, or is on the hook
	var word := QUIET
	var hook := BREAD        # one of HOOKS, as it was cast. Ask hook_of()
	var splashes := 0        # counted
	# The bite.
	var lonely := 0.0        # seconds nothing has looked at it
	var wait := 0.0
	var left := 0            # trembles still to come
	var dips := 0            # and how many there were, counted
	var open := 0.0          # seconds it will still wait for the cursor
	var ring := 0.0          # how long the cursor has been on them, 1 when that hooks it
	var sink := 0.0          # the float: 0 upright, 1 under
	# The fight.
	var pull := 0            # which way it pulls: 1 to 8 (course), 0 in a lull
	var last := 1
	var time := 0.0          # seconds left of this pull, or this lull
	var held := 0.0          # seconds they have answered it,
	var aim := Vector2.ZERO  # and the way they pointed as they began to
	var done := 0            # pulls answered
	var needs := 1           # and how many bring it in
	var strain := 0.0        # what the line has taken: 1 for a missed pull, and wear for one answered
	var wear := 0.0          # more than nothing when the fish is above them (angling.gd)
	var limit := 3.0         # and what it can take
	var beyond := false      # nobody as good as they are could hold this one with this rod

var lines := {}              # hand -> Line
var shoal := []              # every fish of this water, here or not
var stock := []              # [its row, [its fish], how far along its path, which way]
var banks := []
var decks := []              # Rect2
var snags := []              # Vector3, boats and rocks
var air := {}
var beat := 0
var hour := 12.0
var tide := .5

func ready():
	for bank in tuning.banks:
		banks.append(PackedVector2Array(bank.map(func(p): return Vector2(p[0],p[1]))))
	for d in tuning.decks:
		decks.append(Rect2(d[0],d[1],d[2]-d[0],d[3]-d[1]))
	for s in tuning.snags:
		snags.append(Vector3(s[0],s[1],s[2]))
	for row in tuning.stock:
		var kept := []
		for i in int(row.n):
			var fish = Fish.new()
			fish.kind = row.kind
			fish.spec = tuning.kinds[row.kind]
			fish.entry = row
			fish.rng = rng
			kept.append(fish)
			shoal.append(fish)
		stock.append([row,kept,0.0,1.0])

# ------------------------------------------------------------- the place

# Whether fish that can be caught live near here, so that fish drawn only for
# their looks can leave these waters to them.
static func fished(p: Vector2) -> bool:
	for w in preload("res://content.gd").data("making").get("kinds",{}).get("fishing",{}).get("works",{}).values():
		var off: Vector2 = (p-w.at).abs()
		if off.x<NEAR.x and off.y<NEAR.y:
			return true
	return false

func on_deck(p: Vector2) -> bool:
	return decks.any(func(d): return d.has_point(p))

func away(p: Vector2) -> float:
	var best := INF
	for d: Rect2 in decks:
		best = minf(best,p.distance_to(p.clamp(d.position,d.end)))
	for bank in banks:
		for i in bank.size()-1:
			best = minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,bank[i],bank[i+1]))-5.0)
	return maxf(0,best)

func out(p: Vector2) -> float:
	return air.out.call(p) if air else 1.0

func current(p: Vector2) -> Vector2:
	return air.current.call(p) if air else Vector2.ZERO

# The boards, and the water just past them that they hide: the views look north
# and northwest (coast.gd VIEWS). A fight nobody can see is no fight.
const HIDDEN := Vector2(1.9,2.5)
static func shaded(d: Rect2) -> Rect2:
	return d.grow(.35).expand(Vector2(d.position.x-HIDDEN.x,d.end.y+HIDDEN.y))

# Where a float or a fish on a line can be.
func water(p: Vector2) -> bool:
	return out(p)>.4 and not decks.any(func(d): return shaded(d).has_point(p)) and not snags.any(func(s): return p.distance_to(Vector2(s.x,s.y))<s.z)

# ------------------------------------------------------------- the people

func offer(_hand) -> String:
	return "Fish here"

func refuses(hand) -> String:
	if not Angling.rod(hand.book):
		return Tools.wanting(hand.book,Tools.ROD)
	return "There’s no room for another line here." if hands.size()>=ROOM else ""

func tool(hand) -> String:
	return Angling.rod(hand.book)

func join(hand):
	var line := Line.new()
	line.hand = hand
	var taken := lines.values().map(func(l): return l.slot)
	while line.slot in taken:
		line.slot += 1
	line.hook = hand.on_hook()
	lines[hand] = line

func part(hand,_why: String):
	var line: Line = lines.get(hand)
	if not line:
		return
	if line.phase==HOLDING:
		keep(line)
	elif line.phase==FIGHT:
		lose(line,"You let it go, hook and all.")
	elif line.fish:
		line.fish.flee(line.spot,10)
	lines.erase(hand)

func says(hand) -> String:
	var line: Line = lines.get(hand)
	if not line:
		return ""
	match line.phase:
		READY: return "Cast" if choices(hand).size()<2 else "Cast, with %s        Q    Change" % told(line)
		WAITING:
			return "" if line.fish else "Reel in"
	return ""

func press(hand):
	var line: Line = lines.get(hand)
	if not line:
		return
	match line.phase:
		READY:
			if line.clock>.35:
				cast(line)
		WAITING:
			if line.open>0:
				hand.say("Hold your cursor on yourself to hook it.")
			elif line.fish and line.fish.state==Fish.TAKING:
				hand.say("Not yet. Wait until the float goes under.")
			elif not line.fish and line.clock>1.0:
				go(line,READY)
		HOLDING:
			if line.clock>.5:
				keep(line)

# ------------------------------------------------------------- the hook

func choices(hand) -> Array:
	return HOOKS.filter(func(id): return id==BREAD or hand.held(id)>0)

# What is on it now: bread, once they have no more of the other. Until it is cast that
# is whatever they have put on it, here or from the satchel.
func hook_of(line: Line) -> String:
	if line.phase==READY:
		return line.hand.on_hook()
	return line.hook if line.hand.held(line.hook)>0 else BREAD

# In words, with how many are left.
func told(line: Line) -> String:
	var id := hook_of(line)
	var words: String = tuning.hooks[id].title
	return words if id==BREAD else "%s (%d left)" % [words,line.hand.held(id)]

func swap(hand):
	var line: Line = lines.get(hand)
	if not line or line.phase!=READY:
		return
	var have := choices(hand)
	hand.chosen = have[(have.find(hook_of(line))+1)%have.size()]
	line.hook = hand.chosen

# How much a kind cares for it: 1 as for bread, more and it comes from farther
# off, less and only when there is nothing else.
func draws(line: Line,kind_: String) -> float:
	var row: Dictionary = tuning.hooks[hook_of(line)]
	return row.get("draws",{}).get(kind_,row.get("others",1.0))

# While it lies there, those of its own kind that are away from these waters come
# back sooner. Their hours and the tide still hold (restock).
func call_in(line: Line,dt: float):
	for fish in shoal:
		if fish.state==Fish.AWAY and fish.clock>0 and draws(line,fish.kind)>1:
			fish.clock = maxf(0,fish.clock-dt*(tuning.calls-1))

# It is gone: eaten, or away with a fish. Which of the two uses up which is under
# hooks in making.json.
func used(line: Line,how: String):
	var id := hook_of(line)
	var row: Dictionary = tuning.hooks[id]
	if id==BREAD or row.gone!=how:
		return
	line.hand.use(id)
	var said: String = row.last if line.hand.held(id)<1 else row.get("another","")
	if said:
		line.hand.say(said)

# ------------------------------------------------------------- the cast

func cast(line: Line):
	var hand = line.hand
	line.hook = hook_of(line)
	go(line,FLYING)
	line.from = hand.point
	line.to = lands(hand.point,hand.heading,tuning,water)
	line.spot = hand.point
	hand.turn(line.to-line.from)

# Where a cast comes down: where the cursor says, or as near to it as there is
# water. Pointed at dry land it goes to the nearest way that has some. The view
# asks the same thing to show it.
static func lands(from: Vector2,heading: Vector2,tuning_: Dictionary,wet: Callable) -> Vector2:
	var way := heading.normalized() if heading.length()>.05 else Vector2(tuning_.open[0],tuning_.open[1])
	var far := lerpf(tuning_.near,tuning_.far,minf(heading.length(),1))
	for aside in [0,1,-1,2,-2,3,-3,4,-4,5,-5,6,-6,7,-7,8]:
		var along := way.rotated(aside*TAU/16)
		var d := far if aside==0 else maxf(far,8.0)
		while d>1.5:
			if wet.call(from+along*d):
				return from+along*d
			d -= 1.0
	return from+way*far

func go(line: Line,phase: int):
	line.phase = phase
	line.clock = 0
	line.sink = 0
	line.open = 0
	line.ring = 0
	line.pull = 0
	line.word = QUIET
	if phase in [READY,FLYING]:
		line.fish = null

func flight(line: Line) -> float:
	return .45+line.from.distance_to(line.to)*.045

func splash(line: Line):
	go(line,WAITING)
	line.spot = line.to
	line.splashes += 1
	line.lonely = 0

# ------------------------------------------------------------- the bite

func tempt(line: Line,dt: float):
	var hand = line.hand
	hand.turn(line.spot-hand.point)
	if line.spot.distance_to(hand.point)>tuning.far+4:
		hand.say("You reel in.")
		if line.fish:
			line.fish.flee(line.spot,6)
		go(line,READY)
		return
	if line.fish:
		if line.fish.state==Fish.TAKING:
			take(line,dt)
		else:
			come(line,dt)
		return
	line.sink = move_toward(line.sink,0,dt*3)
	line.lonely += dt
	if line.lonely<.8 or beat%6:
		return
	call_in(line,dt*6)
	# The nearest fish that notices, where one that likes what is on the hook
	# counts as nearer than it is. The longer it lies there, the farther off
	# they do, so something always comes.
	var best := INF
	for fish in shoal:
		if fish.state!=Fish.HOME or fish.spec.senses<=0 or lines.values().any(func(l): return l.fish==fish):
			continue
		var d: float = fish.spot.distance_to(line.spot)/draws(line,fish.kind)
		if d<fish.spec.senses+line.lonely*tuning.soaks and d<best:
			best = d
			line.fish = fish
	if line.fish:
		line.fish.state = Fish.CURIOUS
		line.fish.clock = 12

# It has seen the bait and comes over, where you can watch it.
func come(line: Line,dt: float):
	var fish = line.fish
	fish.clock -= dt
	if fish.state!=Fish.CURIOUS or fish.clock<=0:
		if fish.state==Fish.CURIOUS:
			fish.state = Fish.HOME
		line.fish = null
		return
	var to: Vector2 = line.spot-fish.spot
	fish.face(to,7*dt)
	fish.spot += to.limit_length(1.0)*float(fish.spec.comes)*(1.0+to.length()*.6)*dt
	if to.length()<.4:
		fish.state = Fish.TAKING
		line.wait = rng.randf_range(.4,.9)
		# What it came for it doesn't look at twice.
		line.left = 0 if draws(line,fish.kind)>1 else rng.randi_range(0,2)

# It noses the float, which trembles. Then the float goes under and stays there
# until they have had the cursor on themselves for a moment. While it is there
# the fish waits, and when it slips off the ring runs back as it filled.
func take(line: Line,dt: float):
	var fish = line.fish
	fish.spot = fish.spot.move_toward(line.spot,2.5*dt)
	if line.open>0:
		line.sink = move_toward(line.sink,1,dt*8)
		if centred(line.hand.heading):
			line.ring += dt/tuning.fills
			if line.ring>=1:
				used(line,"eaten")
				hooked(line,fish)
			return
		line.ring = maxf(0,line.ring-dt/tuning.fills)
		line.open -= dt
		if line.open<=0:
			line.hand.say("Too late. It let go of the hook.")
			used(line,"eaten")
			fish.flee(line.hand.point,rng.randf_range(10,18))
			line.fish = null
			line.lonely = 0
			line.ring = 0
			line.word = QUIET
		return
	line.wait -= dt
	if line.wait>0:
		return
	if line.left>0:
		line.left -= 1
		line.dips += 1
		line.wait = rng.randf_range(.5,.9)
	else:
		line.open = line.hand.patience(tuning.stays)
		line.splashes += 1
		line.word = BITE

func hooked(line: Line,fish):
	go(line,FIGHT)
	line.ring = 1            # full, for as long as it is on
	line.fish = fish
	line.from = line.spot if water(line.spot) else line.to
	line.spot = line.from
	fish.spot = line.spot
	fish.state = Fish.HOOKED
	# As near as it can be brought and still be in the water.
	line.to = line.from
	var toward: Vector2 = (line.hand.point-line.from).normalized()
	while line.to.distance_to(line.hand.point)>2.2 and water(line.to+toward*.5):
		line.to += toward*.5
	line.done = 0
	line.strain = 0
	var odds := Angling.fight(fish.spec,Angling.skill_of(line.hand.book,tuning),Angling.spare(Angling.rod(line.hand.book)),tuning)
	line.needs = odds.needs
	line.wear = odds.wear
	line.limit = odds.limit
	line.beyond = odds.beyond
	line.time = 1.8 if line.beyond else 1.1
	line.last = rng.randi_range(1,WAYS)
	line.word = HEAVY if line.beyond else STRONG if line.wear>=TELLS else ON

func lose(line: Line,said: String):
	line.hand.say(said)
	used(line,"lost")
	line.splashes += 1
	line.fish.state = Fish.HOME
	line.fish.flee(line.hand.point,rng.randf_range(20,35))
	go(line,READY)

# ------------------------------------------------------------- the fight

# The way of a pull in the world: 1 is east, 3 north, 5 west, 7 south, and the even
# ones between. Everybody sees the fish go there. Whoever has it on sees an arrow
# beside them that way on their own screen, however it is turned (fishing_view.gd).
static func course(pull: int) -> Vector2:
	return Vector2.from_angle((pull-1)*TAU/WAYS) if pull else Vector2.ZERO

# Whether they answer it: the cursor off that way, or the arrow keys.
static func answers(heading: Vector2,pull: int) -> bool:
	return pull>0 and heading.length()>=LEAN and heading.normalized().dot(course(pull))>=NEARLY

# Whether the cursor is on themselves.
static func centred(heading: Vector2) -> bool:
	return heading.length()<=CENTRE

func fight(line: Line,dt: float):
	var hand = line.hand
	var fish = line.fish
	hand.turn(line.spot-hand.point)
	line.time -= dt
	if line.pull==0:
		if line.time<=0:
			# Any way but the last one, or the cursor would be there already.
			line.pull = 1+posmod(line.last-1+rng.randi_range(1,WAYS-1),WAYS)
			line.last = line.pull
			line.time = hand.patience(fish.spec.window)
			line.held = 0
			line.word = QUIET
	else:
		hold(line,hand.heading,dt)
		if line.held>=HOLD:
			line.done += 1
			line.word = GOOD if line.wear<TELLS else FRAYS
			lull(line)
			if line.done>=line.needs:
				land(line)
				return
			line.strain += line.wear
		elif line.time<=0:
			line.strain += 1
			line.word = MISSED
			lull(line)
		if line.strain>=line.limit-.0001:
			lose(line,parted(line))
			teach(hand,fish.spec,tuning.skill.lost*line.done/line.needs)
			return
	# Nearer with every pull answered, and off its own way while it pulls, as far as there is water.
	var goal: Vector2 = line.from.lerp(line.to,float(line.done)/line.needs)
	var off := course(line.pull)
	var aside := 0.0
	while line.pull and aside<SWING and water(goal+off*(aside+.4)):
		aside += .4
	goal += off*aside
	line.spot = line.spot.lerp(goal,1-exp(-dt*(5.0 if line.pull else 2.5)))
	fish.spot = line.spot
	fish.face(off if line.pull else line.spot-hand.point,9*dt)

func hold(line: Line,heading: Vector2,dt: float):
	if not answers(heading,line.pull):
		line.held = 0
		return
	var aim := heading.normalized()
	if line.held<=0 or aim.dot(line.aim)<STEADY:
		line.held = 0
		line.aim = aim
	line.held += dt

# Why it is gone, in words.
func parted(line: Line) -> String:
	var spec: Dictionary = line.fish.spec
	if line.fish.kind=="old":
		return "The line parts. It was never going to be easy."
	if line.beyond:
		var better := Angling.fight(spec,Angling.skill_of(line.hand.book,tuning),Angling.best_spare(),tuning)
		return "The line parts. That was %s, and too strong for you yet.%s" % [named(line.fish),"" if better.beyond else " A better rod might have held it."]
	if line.needs-line.done==1:
		return "The line parts. One more pull and the %s was yours." % spec.title
	return "The line parts. The %s is gone." % spec.title

# What a fish has to teach, or this much of it.
func teach(hand,spec: Dictionary,share:=1.0):
	var before: int = hand.book.craft(Angling.CRAFT)
	var points := roundi(Angling.lesson(spec,Angling.skill(before,tuning),tuning)*share)
	if points<=0:
		return
	hand.learn(Angling.CRAFT,points)
	for said in Angling.news(Angling.skill(before,tuning),Angling.skill(before+points,tuning),Angling.spare(Angling.rod(hand.book)),tuning):
		hand.say(said)

func lull(line: Line):
	line.pull = 0
	line.splashes += 1
	line.time = rng.randf_range(tuning.lull[0],tuning.lull[1])

# ------------------------------------------------------------- landing it

func land(line: Line):
	var fish = line.fish
	var hand = line.hand
	go(line,HOLDING)
	line.splashes += 1
	line.spot = hand.point
	if fish.kind=="old":
		hand.say("%s. %s" % [fish.spec.title,weight(fish)])
		hand.say(fish.spec.lands)
		if not fish.spec.get("quiet",false):      # Tarn only speaks of his own
			hand.tell("landed",{"who":hand.who,"fish":fish.spec.title})
			hand.recall(Angling.SEEN)
	else:
		hand.say("%s. %s" % [named(fish).left(1).to_upper()+named(fish).substr(1),weight(fish)])
	teach(hand,fish.spec)

static func named(fish) -> String:
	return ("an " if fish.spec.title.left(1) in ["a","e","i","o","u"] else "a ")+fish.spec.title

static func weight(fish) -> String:
	if fish.pounds<1:
		return "Not quite a pound."
	var pounds := roundi(fish.pounds)
	return "One pound." if pounds==1 else "%s pounds." % ({2:"Two",3:"Three",4:"Four",5:"Five",6:"Six",7:"Seven",8:"Eight",9:"Nine",10:"Ten"}.get(pounds,str(pounds)))

# Into the satchel. The old one goes back: nobody keeps it.
func keep(line: Line):
	var fish = line.fish
	if fish.spec.item:
		line.hand.give(fish.spec.item)
		fish.leave(rng.randf_range(tuning.refill[0],tuning.refill[1]))
	else:
		line.hand.say(fish.spec.goes)
		fish.state = Fish.HOME
		fish.flee(line.hand.point,60)
	go(line,READY)

# ------------------------------------------------------------- the tick

func step(dt: float,_hands: Array,air_: Dictionary):
	air = air_
	hour = air.hour
	tide = air.tide
	beat += 1
	if beat%30==1:
		restock()
	for row in stock:
		if row[0].has("path"):
			travel(row,dt)
	for fish in shoal:
		if fish.state==Fish.AWAY:
			fish.clock = maxf(0,fish.clock-dt)
		elif fish.state!=Fish.HOOKED:
			fish.swim(dt,current(fish.spot) if beat%6==0 or fish.way==Vector2.RIGHT else Vector2.ZERO)
	for line: Line in lines.values():
		line.clock += dt
		match line.phase:
			FLYING:
				var t := clampf(line.clock/flight(line),0,1)
				line.spot = line.from.lerp(line.to,t)
				if t>=1:
					splash(line)
			WAITING: tempt(line,dt)
			FIGHT: fight(line,dt)
			HOLDING:
				line.spot = line.hand.point
				if line.clock>(4.0 if line.fish.kind=="old" else float(tuning.shows)):
					keep(line)
	thieve(dt)

func wake(_seconds: float):
	for fish in shoal:
		if fish.state!=Fish.HOOKED:
			fish.leave(0)
	beat = 0

# ------------------------------------------------------------- who lives here

# Between two hours, over midnight or not.
static func between(h: float,from: float,to: float) -> bool:
	return h>=from and h<to if from<=to else h>=from or h<to

func rising() -> bool:
	return fposmod(hour-Sea.HIGH,12.0)>6.0

func wanted(row: Dictionary) -> int:
	var suits := true
	if row.has("hours"):
		suits = false
		for pair in row.hours:
			suits = suits or between(hour,pair[0],pair[1])
	if row.has("tide") and (tide<row.tide[0] or tide>row.tide[1]):
		suits = false
	if row.has("rising") and not rising():
		suits = false
	return int(row.n) if suits else int(row.get("always",0))

func place_of(row: Dictionary,i: int,along: float) -> Vector2:
	if row.has("path"):
		var left := along
		for k in row.path.size()-1:
			var a := Vector2(row.path[k][0],row.path[k][1])
			var b := Vector2(row.path[k+1][0],row.path[k+1][1])
			if left<=a.distance_to(b):
				return a.lerp(b,left/a.distance_to(b))
			left -= a.distance_to(b)
		return Vector2(row.path[-1][0],row.path[-1][1])
	var h: Array = row.homes[i%row.homes.size()]
	return Vector2(h[0],h[1])

func restock():
	for entry in stock:
		var want := wanted(entry[0])
		var here: Array = entry[1].filter(func(f): return f.state!=Fish.AWAY)
		if here.size()<want:
			for i in entry[1].size():
				var fish = entry[1][i]
				if fish.state==Fish.AWAY and fish.clock<=0 and here.size()<want:
					var at_ := place_of(entry[0],i,entry[2])
					fish.arrive(at_,at_+Vector2.from_angle(rng.randf()*TAU)*rng.randf()*float(entry[0].roam))
					here.append(fish)
		elif here.size()>want:
			for fish in here:
				if fish.state==Fish.HOME and not fish.up:
					fish.leave(4)
					break

# A shoal works its way along the shore and back.
func travel(entry: Array,dt: float):
	var length := 0.0
	for k in entry[0].path.size()-1:
		length += Vector2(entry[0].path[k][0],entry[0].path[k][1]).distance_to(Vector2(entry[0].path[k+1][0],entry[0].path[k+1][1]))
	entry[2] += entry[3]*float(entry[0].pace)*dt
	if entry[2]<0 or entry[2]>length:
		entry[3] = -entry[3]
		entry[2] = clampf(entry[2],0,length)
	var here := place_of(entry[0],0,entry[2])
	for fish in entry[1]:
		fish.home = here

# ------------------------------------------------------------- the old one

# It never takes bread. It takes what somebody has already caught, if that is
# small and comes near where it lies at high water.
func thieve(dt: float):
	for old in shoal:
		if old.kind!="old" or old.state in [Fish.AWAY,Fish.HOOKED,Fish.FLED]:
			continue
		var mark: Line
		for line: Line in lines.values():
			if line.phase==FIGHT and line.fish.kind!="old" and line.fish.pounds<tuning.mouthful and line.from.distance_to(old.home)<tuning.lair:
				mark = line
		if not mark:
			if old.state==Fish.CURIOUS:
				old.state = Fish.HOME
				old.up = true
			continue
		old.state = Fish.CURIOUS
		var to: Vector2 = mark.spot-old.spot
		old.face(to,3*dt)
		old.spot += to.limit_length(1.0)*3.2*dt
		if to.length()<1.0:
			var small = mark.fish
			small.leave(60)
			hooked(mark,old)
			mark.time = 2.4
			mark.word = THIEF
			mark.hand.say("Something bigger took your %s." % small.spec.title)

# ------------------------------------------------------------- what is told

# A line is two values: where its end is, which glides, and everything else in
# one whole number, a few bits each, so that a pier full of people still fits
# in a message. read() takes it apart again for the view and for tests.
const PACKED := [["slot",3],["phase",3],["pull",4],["angle",6],["size",4],["kind",3],["dips",3],["splashes",3],["done",4],["needs",4],["strain",4],["sink",4],["hook",2]]
const KINDS := ["chub","mackerel","flounder","pollock","trout","eel","old"]
const SHAPES := {"eel":1,"flounder":2,"old":3}
const NEAR := Vector2(25.6,51.2)       # metres either side of the work a fish can be shown

func shown() -> Array:
	var out_ := []
	for line: Line in lines.values():
		var fish = line.fish
		var on: bool = fish!=null and line.phase>=FIGHT
		out_.append(line.spot)
		out_.append(pack({"slot":line.slot,"phase":line.phase,"pull":line.pull,
			"angle":turn_bits(fish.way,64) if on else 0,"size":roundi(fish.size()*15) if on else 0,
			"kind":KINDS.find(fish.kind) if on and line.phase==HOLDING else NOTHING,
			"dips":line.dips%8,"splashes":line.splashes%8,"done":mini(line.done,15),"needs":mini(line.needs,15),
			"strain":clampi(roundi(15.0*line.strain/line.limit),0,15) if on else 0,
			"sink":clampi(roundi(line.sink*15),0,15),"hook":HOOKS.find(hook_of(line))}))
	# Only what is near enough the surface to be seen from the bank.
	var pair := 0
	var half := false
	for i in mini(shoal.size(),15):
		var fish = shoal[i]
		if fish.state in [Fish.AWAY,Fish.HOOKED] or not fish.up:
			continue
		var off: Vector2 = (fish.spot-at+NEAR)/.2
		if off.x<0 or off.x>255 or off.y<0 or off.y>511:
			continue
		var bits: int = (i+1) | SHAPES.get(fish.kind,0)<<4 | clampi(int(fish.size()*4),0,3)<<6 | (fish.rises%4)<<8 | turn_bits(fish.way,16)<<10 | int(off.x)<<14 | int(off.y)<<22
		if half:
			out_.append(pair | bits<<31)
			pair = 0
		else:
			pair = bits
		half = not half
	if half:
		out_.append(pair)
	return out_

static func turn_bits(way: Vector2,of: int) -> int:
	return posmod(roundi(way.angle()/TAU*of),of)

static func pack(values: Dictionary) -> int:
	var bits := 0
	var shift := 0
	for field in PACKED:
		bits |= int(values[field[0]])<<shift
		shift += field[1]
	return bits

# {"lines": [{spot, slot, phase, ...}], "fish": [{id, shape, size, rises, way, spot}]}
static func read(shown_: Array,at_: Vector2) -> Dictionary:
	var out_ := {"lines":[],"fish":[]}
	var i := 0
	while i<shown_.size():
		if shown_[i] is Vector2 and i+1<shown_.size() and shown_[i+1] is int:
			var line := {"spot":shown_[i]}
			var bits: int = shown_[i+1]
			for field in PACKED:
				line[field[0]] = bits & ((1<<field[1])-1)
				bits >>= field[1]
			line.way = Vector2.from_angle(line.angle*TAU/64)
			line.size /= 15.0
			line.sink /= 15.0
			line.strain /= 15.0
			out_.lines.append(line)
			i += 2
			continue
		if shown_[i] is int:
			for bits in [shown_[i] & 0x7fffffff,shown_[i]>>31]:
				if bits:
					out_.fish.append({"id":bits&15,"shape":bits>>4&3,"size":(bits>>6&3)/4.0,"rises":bits>>8&3,
						"way":Vector2.from_angle((bits>>10&15)*TAU/16),"spot":at_-NEAR+Vector2(bits>>14&255,bits>>22&511)*.2})
		i += 1
	return out_

func mine(hand) -> Array:
	var line: Line = lines.get(hand)
	return [line.slot,line.word,line.ring] if line else []

# The rod's name says which rod and whose line it is, so the view can start the line at the
# right tip without being told a name.
const PLAIN := "rod"
const FINE := "ashrod"
func pose(hand) -> Array:
	var line: Line = lines.get(hand)
	if not line:
		return []
	var rod := (FINE if Angling.spare(hand.tool)>0 else PLAIN)+str(line.slot)
	match line.phase:
		READY: return [rod,.35,.30]
		FLYING: return [rod,lerpf(1.0,.4,clampf(line.clock*2.5,0,1)),lerpf(0.0,.7,clampf(line.clock*2.5,0,1))]
		WAITING: return [rod,.3,.55]
		HOLDING: return [rod,.75,.35]
	return [rod,.65 if line.pull else .5,.38]

static func problems(tuning_: Dictionary) -> Array:
	var wrong := []
	for key in ["near","far","soaks","calls","stays","fills","shows","lair","mouthful"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			wrong.append('tuning "%s" should be a number.' % key)
	for kind_ in KINDS:
		var spec: Dictionary = tuning_.get("kinds",{}).get(kind_,{})
		if spec.is_empty():
			wrong.append('tuning "kinds" has no "%s".' % kind_)
		elif spec.get("pulls",0)<1 or spec.get("pulls",0)>15 or spec.get("misses",0)<1 or spec.get("window",0)<=0:
			wrong.append('kinds "%s" needs pulls from 1 to 15, misses and a window.' % kind_)
	wrong.append_array(Angling.problems(tuning_))
	for id in HOOKS:
		var row = tuning_.get("hooks",{}).get(id)
		if not row is Dictionary or not row.get("title") is String:
			wrong.append('hooks has no "%s" with a title.' % id)
			continue
		if id==BREAD:
			continue
		if row.get("gone") not in ["eaten","lost"] or not row.get("last") is String:
			wrong.append('hooks "%s" needs "gone", which is "eaten" or "lost", and "last", what they read when it was the last one.' % id)
		for n in [row.get("others",1.0)]+row.get("draws",{}).values():
			if not (n is float or n is int) or n<=0:
				wrong.append('hooks "%s": "others" and every number under "draws" should be above 0.' % id)
		if row.has("asks") and (row.asks not in KINDS or not row.get("refused") is String):
			wrong.append('hooks "%s": "asks" should be a fish they are ready for, with "refused", what is said until then.' % id)
		for kind_ in row.get("draws",{}):
			if kind_ not in KINDS:
				wrong.append('hooks "%s" draws "%s", and there is no such fish.' % [id,kind_])
	for row in tuning_.get("stock",[]):
		if row.get("kind") not in KINDS:
			wrong.append('stock: there is no fish "%s".' % row.get("kind"))
	return wrong
