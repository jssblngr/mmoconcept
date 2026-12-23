extends "res://making/work.gd"

# Fishing (docs/crafting/fishing.md). One work is a whole stretch of water:
# its banks and decks, what stands in it, the fish that live there and
# everybody with a line out. Several people share it, and a friend on the
# beach can lift out a fish for somebody up on the pier.
#
# The one rule of the fight: a line pulls the fish where the cursor points, and
# never pushes. Pull straight against a run and the line takes the whole
# weight of it. Pull across and the fish is turned.

const Fish = preload("res://making/fishing_fish.gd")
const Sea = preload("res://sea.gd")
const ROD := "rod"           # Tarn's mark on a traveller who has borrowed one (services.gd)
const ROOM := 6              # rods at one water
const NOTHING := 7           # no kind to be seen

# What a line is doing.
const READY := 0             # rod in hand, nothing out
const FLYING := 1
const WAITING := 2           # the float is on the water
const FIGHT := 3
const HOLDING := 4           # the fish is out, and they decide

# What the angler is told in a few words while they fish (mine).
enum {QUIET,DRY,DRAGGED,ON,TURNED,TURNING,RUNNING,SINGING,SLACK,ROUND,BOTTOM,LEAPING,COMING,TIRED,BEATEN,HEAVY,ARMS,END,THIEF,LOOSE,FREE,EDGE,FAR}
const WORDS := {
	QUIET:"",
	DRY:"That’s dry land",
	DRAGGED:"The line is tight. Cast again",
	ON:"It’s on!",
	TURNED:"You’ve turned it!",
	TURNING:"It’s about to run",
	RUNNING:"It’s running. Pull across",
	SINGING:"The line is singing. Ease off!",
	SLACK:"Slack. Pull it in!",
	ROUND:"It’s round something. Ease off, or walk round",
	BOTTOM:"It’s flat on the bottom. Pull from the side",
	LEAPING:"It’s jumping. Ease off!",
	COMING:"It’s coming. Pull it in",
	TIRED:"It’s tiring",
	BEATEN:"It’s beaten. Bring it in",
	HEAVY:"Too heavy to lift up here. Walk it to the beach",
	ARMS:"Your arms are giving out. Rest them",
	END:"That’s all the line there is",
	THIEF:"Something enormous wants your fish",
	FREE:"It’s come free. Pull it in",
	FAR:"There it goes! Lean across and let it run",
	EDGE:"It can’t come any nearer. Go to it",
	LOOSE:"The hook is working loose. Don’t pull against it",
}

class Line:
	var hand
	var slot := 0
	var phase := READY
	var clock := 0.0         # seconds in this phase
	var spot := Vector2.ZERO # the float, or the fish
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var tether := 0.0        # line let out by the cast
	var drawn := 0.0         # how fast the bait is being pulled along
	var lonely := 0.0        # seconds nothing has looked at it
	var fish                 # whose mind is on this bait, or who is on the hook
	var word := QUIET
	# The take.
	var stage := 0
	var left := 0
	var wait := 0.0
	var glide := Vector2.ZERO
	var open := 0.0          # seconds a strike will still hook it
	var sink := 0.0          # the float: -1 flat on its side, 0 upright, 1 under
	var dips := 0            # nibbles, counted
	var rocks := 0           # times something brushed past it, counted
	var splashes := 0        # counted
	# The fight.
	var tension := 0.0       # 1 is as much as it bears
	var strain := 0.0        # how near it is to parting, 0 to 1
	var slack := 0.0         # seconds
	var loose := 0.0         # how far the hook has worked out, 0 to 1
	var grace := 0.0
	var rubbing := false
	var tired := false
	var turned := 0.0        # seconds since it was turned, for the words
	var hard := 0.0          # how hard they held while it was in the air
	var stalled := 0.0       # seconds of pulling that got it no nearer
	var eased := 0.0         # seconds of ease while it was caught on something
	var free := 0.0          # seconds since it slipped off

var lines := {}              # hand -> Line
var shoal := []              # every fish of this water, here or not
var stock := []              # [its row, [its fish], how far along its path, which way]
var banks := []
var decks := []              # Rect2
var rim := PackedVector2Array()       # round the outside of them (outline)
var wet_from := 0            # which part of it has water at this tide
var wet_to := 0
var snags := []              # Vector3
var holes := []
var air := {}
var beat := 0
var hour := 12.0
var tide := .5

func ready():
	for bank in tuning.banks:
		banks.append(PackedVector2Array(bank.map(func(p): return Vector2(p[0],p[1]))))
	for d in tuning.decks:
		decks.append(Rect2(d[0],d[1],d[2]-d[0],d[3]-d[1]))
	if decks:
		rim = outline()
	for s in tuning.snags:
		snags.append(Vector3(s[0],s[1],s[2]))
	for h in tuning.holes:
		holes.append(Vector2(h[0],h[1]))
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

func deep(_p: Vector2) -> Vector2:
	return Vector2(tuning.open[0],tuning.open[1])

# Where a run from here would end that hits no boards and no shore: the longest
# way out, rather away from whoever has it than past them.
func open_water(p: Vector2,angler: Vector2,most: float) -> Vector2:
	var away_ := (p-angler).normalized()
	var best := -INF
	var found := p+deep(p)*3
	var turn_ := rng.randf()*TAU/16
	for i in 16:
		var way := Vector2.from_angle(turn_+i*TAU/16)
		var clear := 0.0
		while clear<most:
			var q := p+way*(clear+1.0)
			if out(q)<1.5 or beside(q)!=q or decks.is_empty() and snagged(q):
				break
			clear += 1.0
		var worth := clear+most*(.35*way.dot(away_)+.15*way.dot(deep(p)))
		if worth>best:
			best = worth
			found = p+way*maxf(clear,2.0)
	return found

# Something in the water here, or INF.
func snagged(p: Vector2) -> bool:
	return snags.any(func(s): return p.distance_to(Vector2(s.x,s.y))<s.z+1.0) or in_hole(p)

func in_hole(p: Vector2) -> bool:
	return holes.any(func(h): return p.distance_to(h)<1.2)

# The far side, as the angler sees it, of the nearest thing to hide behind.
func snag(p: Vector2,angler: Vector2) -> Vector2:
	var best := 13.0
	var found := Vector2.INF
	for s in snags:
		var here := Vector2(s.x,s.y)
		var d := p.distance_to(here)
		if d<best and d>1.6 and angler.distance_to(here)>3.5:
			best = d
			found = here+(here-angler).normalized()*(s.z+.7)
	return found

func hole(p: Vector2) -> Vector2:
	var best := INF
	var found: Vector2 = p+deep(p)*8
	for h in holes:
		if p.distance_to(h)<best:
			best = p.distance_to(h)
			found = h
	return found

# Whether a line from here to there lies against something standing in the
# water. From up on the boards it passes over what is near.
func rubs(a: Vector2,b: Vector2) -> bool:
	var length := a.distance_to(b)
	var clear := .45 if on_deck(a) else .12
	for s in snags:
		var here := Vector2(s.x,s.y)
		var q := Geometry2D.get_closest_point_to_segment(here,a,b)
		if q.distance_to(here)<s.z and a.distance_to(q)>length*clear and b.distance_to(q)>.25:
			return true
	return false

# Out from under the boards. A fight nobody can see is no fight, so a fish on a
# line keeps to the posts along the edge. The views look north and northwest
# (coast.gd VIEWS), so the boards also hide the water just past them (HIDDEN).
const HIDDEN := Vector2(1.9,2.5)
static func shaded(d: Rect2) -> Rect2:
	return d.grow(.35).expand(Vector2(d.position.x-HIDDEN.x,d.end.y+HIDDEN.y))
func beside(p: Vector2) -> Vector2:
	if not decks.any(func(d): return shaded(d).has_point(p)):
		return p
	var best := INF
	var found := p
	for i in range(wet_from,wet_to):
		var q := Geometry2D.get_closest_point_to_segment(p,rim[i],rim[i+1])
		if p.distance_squared_to(q)<best:
			best = p.distance_squared_to(q)
			found = q
	return found

# The outline of the boards and the water they hide, a point to the metre, from
# the shore on one side, round the head and back to the shore on the other.
func outline() -> PackedVector2Array:
	var whole := PackedVector2Array()
	for d: Rect2 in decks:
		var box := shaded(d)
		var four := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		whole = four if whole.is_empty() else Geometry2D.merge_polygons(whole,four)[0]
	# It is open where it meets the land: the side that lies farthest inland.
	var inland := -deep(Vector2.ZERO)
	var gap := 0
	var most := -INF
	for i in whole.size():
		var along := (whole[i]+whole[(i+1)%whole.size()]).dot(inland)
		if along>most:
			most = along
			gap = i
	var out_ := PackedVector2Array()
	for i in whole.size()-1:
		var from := whole[(gap+1+i)%whole.size()]
		var to := whole[(gap+2+i)%whole.size()]
		var steps := ceili(from.distance_to(to))
		for k in steps:
			out_.append(from.lerp(to,float(k)/steps))
	out_.append(whole[gap])
	return out_

# Pulled against the boards a fish follows their outline to where it is nearest
# to whoever has it, unless that is a long way round and here is near enough.
func slide(from: Vector2,next: Vector2,angler: Vector2) -> Vector2:
	if beside(next)==next or rim.is_empty():
		return next
	var here := 0
	for i in rim.size():
		if from.distance_squared_to(rim[i])<from.distance_squared_to(rim[here]):
			here = i
	var goal := here
	var least := INF
	for i in range(wet_from,wet_to+1):
		var worth := rim[i].distance_to(angler)+.35*absi(i-here)
		if worth<least:
			least = worth
			goal = i
	if goal==here:
		return beside(from)
	# Along it by as much as it was pulled.
	return beside(from.move_toward(rim[here+signi(goal-here)],from.distance_to(next)))

func water(p: Vector2) -> bool:
	return out(p)>.4 and beside(p)==p and not snags.any(func(s): return s.z>.8 and p.distance_to(Vector2(s.x,s.y))<s.z)

# ------------------------------------------------------------- the people

func offer(hand) -> String:
	var friend = liftable(hand)
	if friend:
		return "Lift out %s’s fish" % friend.hand.who
	return "Fish here"

func refuses(hand) -> String:
	if liftable(hand):
		return ""
	if ROD not in hand.book.visits:
		return "You need a rod. Ask Tarn at the West Pier."
	return "There’s no room for another line here." if hands.size()>=ROOM else ""

func join(hand):
	var friend = liftable(hand)
	if friend:
		lift(friend,hand)
		# Only a helping hand: they came for the fish, not to fish.
		hand.done()
		return
	var line := Line.new()
	line.hand = hand
	var taken := lines.values().map(func(l): return l.slot)
	while line.slot in taken:
		line.slot += 1
	lines[hand] = line
	hand.say("Point at the water. Farther casts farther.")

func part(hand,why: String):
	var line: Line = lines.get(hand)
	if not line:
		return
	if line.phase==HOLDING:
		decide(line,line.fish.kind!="old")
	elif line.phase==FIGHT:
		lose(line,{"threatened":"You drop the rod. The fish is gone.","walked":"You walk off. The hook falls out behind you."}.get(why,"You let the fish go, hook and all."))
	elif line.fish:
		line.fish.flee(line.spot,20)
	lines.erase(hand)

func says(hand) -> String:
	var line: Line = lines.get(hand)
	if not line:
		return ""
	match line.phase:
		READY:
			var friend = liftable(hand)
			return "Lift out %s’s fish" % friend.hand.who if friend else "Cast"
		WAITING: return "Strike"
		FIGHT:
			if near_enough(line) and beaten(line.fish):
				if not on_deck(hand.point) or line.fish.pounds<=tuning.lift:
					return "Land it"
				# They can try. It is no use, and until it is done for it will run.
				return "Haul it up" if line.fish.mode==Fish.SPENT else ""
		HOLDING:
			if line.fish.kind=="old":
				return "Let it go"
			return "Let the %s go" % name_of(line.fish) if toward_water(hand) else "Keep the %s" % name_of(line.fish)
	return ""

func name_of(fish) -> String:
	return fish.spec.title

func toward_water(hand) -> bool:
	return hand.heading.length()>.15 and out(hand.point+hand.heading.normalized()*5.0)>out(hand.point)+1.0

func press(hand):
	var line: Line = lines.get(hand)
	if not line:
		return
	match line.phase:
		READY:
			var friend = liftable(hand)
			if friend:
				lift(friend,hand)
			elif line.clock>.35:
				cast(line)
		WAITING:
			# E pressed twice for a cast is not a strike.
			if line.clock>.6 or line.fish:
				strike(line)
		FIGHT:
			if near_enough(line) and beaten(line.fish):
				if on_deck(hand.point) and line.fish.pounds>tuning.lift:
					line.strain += .4
					line.word = HEAVY
					hand.say("Too heavy to swing up. Walk it to the beach.")
				else:
					land(line,hand)
		HOLDING:
			# Whoever was hammering E should still get to choose.
			if line.clock>1.2:
				decide(line,not toward_water(hand) and line.fish.kind!="old")

# ------------------------------------------------------------- the cast

func cast(line: Line):
	var hand = line.hand
	if hand.heading.length()<.05:
		hand.say("Point at the water first.")
		return
	var along: Vector2 = hand.heading.normalized()
	var far := reach_of(hand.point,hand.heading,tuning,water)
	if far<=1.5:
		line.word = DRY
		line.turned = 0.0
		hand.say("That’s dry land. Point at the water.")
		return
	go(line,FLYING)
	line.from = hand.point
	line.to = hand.point+along*far
	line.spot = hand.point
	line.fish = null
	line.word = QUIET
	hand.turn(along)

# How far a cast goes: where the cursor says, or as near to it as there is
# water. The view asks the same thing to show where it would land.
static func reach_of(from: Vector2,heading: Vector2,tuning_: Dictionary,wet: Callable) -> float:
	var far := lerpf(tuning_.near,tuning_.far,minf(heading.length(),1))
	while far>1.5 and not wet.call(from+heading.normalized()*far):
		far -= .5
	return far

func go(line: Line,phase: int):
	line.phase = phase
	line.clock = 0
	line.sink = 0
	line.open = 0
	line.stage = 0
	line.drawn = 0

func flight(line: Line) -> float:
	return .45+line.from.distance_to(line.to)*.045

func splash(line: Line):
	go(line,WAITING)
	line.spot = line.to
	line.splashes += 1
	line.tether = line.hand.point.distance_to(line.to)+float(tuning.spare)
	line.lonely = 0
	line.word = QUIET
	# On their heads, and they scatter. Beside them, and they come and look.
	for fish in shoal:
		if fish.state in [Fish.HOME,Fish.CURIOUS] and fish.kind!="old":
			var d: float = fish.spot.distance_to(line.spot)
			if d<fish.spec.starts:
				fish.flee(line.spot,rng.randf_range(18,30))

func reel(line: Line):
	go(line,READY)
	line.fish = null
	line.word = QUIET

func strike(line: Line):
	var hand = line.hand
	line.splashes += 1
	var fish = line.fish
	if fish and fish.state==Fish.TAKING and line.open>0:
		hooked(line,fish)
		return
	if fish and fish.state==Fish.TAKING:
		hand.say(fish.spec.early)
		fish.flee(hand.point,rng.randf_range(12,20))
	elif fish:
		hand.say("Too soon. It was only looking.")
		fish.flee(hand.point,rng.randf_range(12,20))
	reel(line)

func hooked(line: Line,fish):
	go(line,FIGHT)
	line.fish = fish
	line.spot = beside(fish.spot)
	fish.spot = line.spot
	line.tension = .3
	line.strain = 0
	line.slack = 0
	line.loose = 0
	line.free = 0
	line.eased = 0
	line.stalled = 0
	line.grace = 1.0
	line.rubbing = false
	line.tired = false
	line.turned = 0
	line.word = ON
	fish.hook()
	line.hand.say("It’s on!")
	if fish.spec.shoals:
		# The rest of the shoal wants whatever it was. Good news for a friend.
		for other: Line in lines.values():
			if other.phase==WAITING and other.spot.distance_to(line.spot)<12:
				other.lonely += 6.0

func lose(line: Line,said: String):
	line.hand.say(said)
	line.splashes += 1
	if line.fish:
		line.fish.state = Fish.HOME
		line.fish.flee(line.hand.point,rng.randf_range(35,60))
	reel(line)

# ------------------------------------------------------------- landing it

func near_enough(line: Line) -> bool:
	return line.spot.distance_to(line.hand.point)<(tuning.gaff+.9 if on_deck(line.hand.point) else tuning.gaff)

# Tired enough to be lifted out as it lies there. Fresher than that it won't lie
# still within reach of anybody (mind).
const TIRED_OUT := .3
func beaten(fish) -> bool:
	return fish.mode==Fish.SPENT or fish.mode==Fish.REST and fish.life<TIRED_OUT

# Somebody else's fish that this person could lift out from where they are.
func liftable(hand):
	if on_deck(hand.point):
		return null
	for line: Line in lines.values():
		if line.hand!=hand and line.phase==FIGHT and beaten(line.fish) and line.spot.distance_to(hand.point)<tuning.gaff+.6:
			return line
	return null

func lift(line: Line,friend):
	var what: String = name_of(line.fish)
	friend.say("You lift out %s’s %s." % [line.hand.who,what])
	line.hand.say("%s lifts your %s out for you." % [friend.who,what])
	land(line,friend)

func land(line: Line,by):
	var fish = line.fish
	go(line,HOLDING)
	line.word = QUIET
	line.splashes += 1
	line.spot = line.hand.point
	var hand = line.hand
	hand.tow = Vector2.ZERO
	if fish.kind=="old":
		hand.say("%s. %s" % [fish.spec.title,weight(fish)])
		hand.say(fish.spec.lands)
		hand.tell("helped" if by!=hand else "landed",{"who":hand.who,"helper":by.who,"fish":fish.spec.title} if by!=hand else {"who":hand.who,"fish":fish.spec.title})
	else:
		hand.say(("An %s. %s" if fish.kind=="eel" else "A %s. %s") % [fish.spec.title,weight(fish)])

static func weight(fish) -> String:
	if fish.pounds<1:
		return "Not quite a pound."
	var pounds := roundi(fish.pounds)
	return "One pound." if pounds==1 else "%s pounds." % ({2:"Two",3:"Three",4:"Four",5:"Five",6:"Six",7:"Seven",8:"Eight",9:"Nine",10:"Ten"}.get(pounds,str(pounds)))

func decide(line: Line,keep: bool):
	var fish = line.fish
	if keep:
		line.hand.give(fish.spec.item)
		fish.leave(rng.randf_range(tuning.refill[0],tuning.refill[1]))
	else:
		line.hand.say(fish.spec.goes)
		line.splashes += 1
		fish.state = Fish.HOME
		fish.flee(line.hand.point,rng.randf_range(25,40))
	reel(line)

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
	var shy := beat%6==0
	for fish in shoal:
		if fish.state in [Fish.AWAY,Fish.HOOKED]:
			fish.clock = maxf(0,fish.clock-dt) if fish.state==Fish.AWAY else fish.clock
			continue
		fish.swim(dt,current(fish.spot) if shy or fish.way==Vector2.RIGHT else Vector2.ZERO)
		if shy:
			frighten(fish,dt*6)
	for line: Line in lines.values():
		line.clock += dt
		line.turned = maxf(0,line.turned-dt)
		match line.phase:
			READY:
				if line.clock>2 and line.word==DRY:
					line.word = QUIET
			FLYING:
				var t := clampf(line.clock/flight(line),0,1)
				line.spot = line.from.lerp(line.to,t)
				if t>=1:
					splash(line)
			WAITING: tempt(line,dt)
			FIGHT: fight(line,dt)
			HOLDING:
				line.spot = line.hand.point
				line.hand.tow = Vector2.ZERO
				if line.clock>tuning.dawdle:
					decide(line,line.fish.kind!="old")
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
	if rim:
		wet_from = 0
		wet_to = rim.size()-1
		while wet_from<wet_to and out(rim[wet_from])<.3:
			wet_from += 1
		while wet_to>wet_from and out(rim[wet_to])<.3:
			wet_to -= 1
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

# Running, wading and torchlight. Creeping is quiet.
func frighten(fish,dt: float):
	if fish.state==Fish.FLED or fish.kind=="old":
		return
	for hand in air.near.call(fish.spot,10.0):
		var d: float = fish.spot.distance_to(hand.point)
		var speed: float = hand.velocity.length()
		var noise := 0.0
		if speed>tuning.quiet:
			noise += (speed-tuning.quiet)*.9*clampf(1.0-d/9.0,0,1)
		if speed>.4 and not on_deck(hand.point) and out(hand.point)>.8:
			noise += 1.6*clampf(1.0-d/7.0,0,1)
		if hand.torch and between(hour,20.0,5.5):
			noise += .8*clampf(1.0-d/8.0,0,1)
		fish.fear += noise*float(fish.spec.wary)*dt
	if fish.fear>=1:
		var line = lines.values().filter(func(l): return l.fish==fish)
		fish.flee(fish.spot-fish.way,rng.randf_range(30,55))
		for l in line:
			l.fish = null
			l.sink = 0
			l.open = 0
			l.stage = 0

# ------------------------------------------------------------- the bait

# What the cursor does to the line: a direction and a strength, less what
# would push. angler to float.
func pull(line: Line) -> Vector2:
	var hand = line.hand
	var toward: Vector2 = hand.point-line.spot
	if toward.length()<.01:
		return Vector2.ZERO
	toward = toward.normalized()
	var p: Vector2 = hand.heading
	return p-toward*minf(0,p.dot(toward))

func tempt(line: Line,dt: float):
	var hand = line.hand
	var toward: Vector2 = hand.point-line.spot
	var before := line.spot
	hand.turn(-toward)
	var p := pull(line)
	var draw := smoothstep(.35,1.0,p.length())
	var held := false
	if not line.fish or line.fish.state!=Fish.TAKING:
		if draw>0:
			line.spot += p.normalized()*draw*1.3*dt
		var flow := current(line.spot)*float(tuning.drift)
		line.spot += flow*dt
		# At the end of the line it swings round toward the bank.
		var d := line.spot.distance_to(hand.point)
		if d>line.tether:
			line.spot = hand.point+(line.spot-hand.point).normalized()*maxf(line.tether,d-3.0*dt)
			held = flow.length()>.2 or hand.velocity.length()>.5
			if flow.length()>.2:
				line.tether = maxf(3,line.tether-.7*dt)
		line.drawn = lerpf(line.drawn,maxf(draw*1.3,.8 if held else 0.0),minf(1,dt*6))
	if not water(line.spot):
		if out(line.spot)<=.4 or on_deck(line.spot) or toward.length()<2:
			reel(line)
			hand.say("The bait comes in. Cast again.")
			return
		line.spot = before
	if toward.length()<1.4:
		reel(line)
		return
	line.word = DRAGGED if held and line.clock>2 else QUIET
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
	var best := INF
	for fish in shoal:
		if fish.state!=Fish.HOME or fish.fear>.5 or fish.spec.senses<=0 or lines.values().any(func(l): return l.fish==fish):
			continue
		if line.drawn>.15 and fish.spec.likes=="still":
			continue
		var senses: float = fish.spec.senses*(1.8 if line.drawn>.15 and fish.spec.likes=="moving" else 1.0)
		# Bread soaks and falls to pieces, and word gets round.
		senses += maxf(0,line.lonely-2.0)*2.5
		var d: float = fish.spot.distance_to(line.spot)
		if d<senses and d<best:
			best = d
			line.fish = fish
	if line.fish:
		line.fish.state = Fish.CURIOUS
		line.fish.clock = 12

# It has seen the bait and comes over, where you can watch it.
func come(line: Line,dt: float):
	var fish = line.fish
	if fish.state!=Fish.CURIOUS:
		line.fish = null
		return
	fish.clock -= dt
	var to: Vector2 = line.spot-fish.spot
	if (line.drawn>.5 and fish.spec.likes=="still" and to.length()<2.5) or fish.clock<=0:
		if fish.clock>0:
			line.hand.say("It turned away. The bait moved.")
		fish.state = Fish.HOME
		fish.fear = .6
		line.fish = null
		line.lonely = 0
		return
	fish.face(to,7*dt)
	var speed: float = fish.spec.comes*(1.0+to.length()*.25)+current(line.spot).length()*float(tuning.drift)
	fish.spot += to.limit_length(1.0)*speed*dt
	if to.length()<.4:
		fish.state = Fish.TAKING
		line.stage = 0
		line.open = 0
		line.wait = rng.randf_range(.5,1.4)
		line.left = rng.randi_range(int(fish.spec.teases[0]),int(fish.spec.teases[1]))

# The take. Every kind has its own way with the float, and what a false one
# looks like is never what the real one looks like (docs/crafting/fishing.md).
# A strike hooks it only while line.open is above 0.
func take(line: Line,dt: float):
	var fish = line.fish
	line.wait -= dt
	if line.open>0:
		line.open -= dt
		if line.open<=0:
			line.hand.say(fish.spec.late)
			fish.flee(line.hand.point,rng.randf_range(10,18))
			reel(line)
			return
	fish.spot = fish.spot.move_toward(line.spot,2.5*dt)
	var next := line.wait<=0
	match str(fish.spec.take):
		"nibble":
			# It trembles, it trembles, it stops. Then it goes under and stays.
			if line.stage==0 and next:
				if line.left>0:
					line.left -= 1
					line.dips += 1
					line.wait = rng.randf_range(fish.spec.beat[0],fish.spec.beat[1])
				else:
					line.stage = 1
					line.wait = rng.randf_range(.5,1.0)
			elif line.stage==1 and next:
				under(line,fish,1)
			if line.stage==2:
				line.sink = move_toward(line.sink,1,dt*float(fish.spec.sinks))
		"slide":
			# It leans and shuffles, and stops. Then it sets off and keeps going.
			if line.stage==0 and next:
				line.glide = Vector2.from_angle(rng.randf()*TAU)
				if line.left>0:
					line.left -= 1
					line.rocks += 1
					line.stage = 1
					line.wait = .45
				else:
					line.glide = (deep(line.spot)+line.glide*.7).normalized()
					line.stage = 3
					line.wait = .7
			elif line.stage==1:
				line.spot += line.glide*.5*dt
				if next:
					line.stage = 0
					line.wait = rng.randf_range(.8,1.5)
			elif line.stage>=3:
				line.spot += line.glide*.75*dt
				if line.stage==3 and next:
					line.stage = 4
					line.open = line.hand.patience(fish.spec.stays)
		"lift":
			# It comes up in the water, slowly, and lies down flat.
			if line.stage==0 and next:
				if line.left>0:
					# It rises under the bait and thinks better of it.
					line.left -= 1
					fish.rises += 1
					line.rocks += 1
					line.wait = rng.randf_range(1.0,1.8)
				else:
					line.stage = 1
					line.wait = 1.1
			elif line.stage==1:
				line.sink = move_toward(line.sink,-.55,dt*.5)
				if next:
					line.stage = 2
					line.open = line.hand.patience(fish.spec.stays)
			elif line.stage==2:
				line.sink = move_toward(line.sink,-1,dt*3)
		"snatch":
			# Something goes past and the float rocks. Then it's gone.
			if line.stage==0 and next:
				if line.left>0:
					line.left -= 1
					line.rocks += 1
					fish.spot = line.spot+Vector2.from_angle(rng.randf()*TAU)*1.6
					fish.way = (line.spot-fish.spot).normalized()
					line.wait = rng.randf_range(.8,1.7)
				else:
					line.glide = (deep(line.spot)+Vector2.from_angle(rng.randf()*TAU)*.8).normalized()
					under(line,fish,1)
			if line.stage==2:
				line.sink = move_toward(line.sink,1,dt*8)
				line.spot += line.glide*1.1*dt
	if not water(line.spot):
		line.spot -= line.glide*1.2*dt

func under(line: Line,fish,_way: int):
	line.stage = 2
	line.open = line.hand.patience(fish.spec.stays)
	line.splashes += 1

# ------------------------------------------------------------- the fight

func fight(line: Line,dt: float):
	var hand = line.hand
	var fish = line.fish
	fish.think(dt,hand.point,self)
	line.grace = maxf(0,line.grace-dt)
	var toward: Vector2 = hand.point-line.spot
	var d := maxf(toward.length(),.01)
	toward /= d
	hand.turn(-toward)
	# How hard they pull, and where. Backing off pulls, following gives line.
	var p := pull(line)
	if hand.active:
		p += toward*(hand.velocity.dot(toward)/6.5)*.35
	if line.tired:
		p *= .45
	var s := minf(p.length(),1.15)
	var along := p.normalized()
	if p.dot(toward)<-.05:
		s = 0.0
	var swims: Vector2 = fish.way*fish.effort
	var power: float = fish.spec.power*(.55+.45*fish.life)
	var against := maxf(0,-along.dot(fish.way))*s
	var across := absf(along.cross(fish.way))*s
	var leaving := clampf(-fish.way.dot(toward)*1.2+.4,0,1)
	# The line.
	var bears: float = s*fish.spec.weight+fish.effort*power*(.24*leaving+.95*against)
	bears -= .3*fish.effort*maxf(0,fish.way.dot(toward))
	if fish.mode==Fish.STUCK:
		bears = s*(.55+.38*maxf(0,along.dot(toward)))
	# The reel slips before the line takes the whole of it, so there is always a
	# moment to let go in, and longest when the old one sets off.
	bears = minf(bears,1.22 if fish.far else 1.5)
	var reached: float = tuning.line
	if d>reached:
		bears += (d-reached)*.6*minf(1,s+fish.effort)
	line.free = maxf(0,line.free-dt)
	line.rubbing = line.free<=0 and (rubs(hand.point,line.spot) or (fish.mode==Fish.HELD and in_hole(line.spot)))
	# Give it line, and it sinks and slips off whatever it was caught on.
	line.eased = line.eased+dt if line.rubbing and hand.heading.dot(toward)<.3 else 0.0
	if line.eased>1.2:
		line.eased = 0
		line.free = 4
	line.tension = lerpf(line.tension,maxf(0,bears),minf(1,dt*7))
	if line.grace<=0:
		if line.tension>1:
			line.strain += (.22+(line.tension-1)*.9)*dt
		elif line.tension<.9:
			# A frayed line stays frayed for a while.
			line.strain = maxf(0,line.strain-.09*dt)
		if line.rubbing and line.tension>.3:
			line.strain += (.1+line.tension*.28)*(.5 if fish.mode==Fish.SPENT else 1.0)*dt
	if line.tension<.1 and fish.mode not in [Fish.LEAP,Fish.HELD,Fish.SPENT] and not line.rubbing and line.free<3:
		line.slack += dt
	else:
		line.slack = maxf(0,line.slack-dt*2)
	# The arms.
	# Pulling at what can't come any nearer is no work.
	var idle: bool = fish.mode in [Fish.REST,Fish.SPENT] and (d<1.2 or line.stalled>.4)
	var cost: float = 0.0 if idle else tuning.effort*line.tension*s*dt
	if fish.mode==Fish.STUCK:
		cost *= absf(along.cross(toward))
	if not hand.spend(cost):
		line.tired = true
	elif hand.player.balance>25:
		line.tired = false
	# Where it goes: its own way, and yours.
	var held := .45*against
	var v: Vector2 = swims*float(fish.spec.speed)*(1.0-held)*(.65+.35*fish.life)
	if fish.far:
		v *= 1.0-.3*across
	if d<1.2:
		# As near as it comes: it lies there at their feet.
		s = 0.0 if along.dot(toward)>0 else s
		line.slack = 0
	var led: float = (1.0-.7*fish.effort)*(1.35 if fish.dazed>0 else 1.0)*(1.9 if fish.mode==Fish.SPENT else 1.0)
	# Fresh, it will not be led far.
	led *= 1.0-.4*fish.life
	if fish.mode==Fish.STUCK:
		led = .08
	elif fish.mode==Fish.HELD:
		led = .25
	v += along*s*float(fish.spec.leads)*led
	v += current(line.spot)*float(tuning.drift)*.5*(1.0 if fish.mode!=Fish.RUN else .3)
	if d>reached:
		if v.dot(toward)<0:
			v -= toward*v.dot(toward)
		v += toward*(d-reached)*2.0
	var next := line.spot+v*dt
	if out(next)<.25:
		# Aground: it slides along the edge, and never up the sand.
		next = line.spot+(v-v.project(deep(line.spot)))*dt
		if out(next)<.25:
			next = line.spot+deep(line.spot)*(1.5 if out(line.spot)<.2 else 0.0)*dt
	# A rock is in the way. A boat has water under it.
	for snag_ in snags:
		if decks.is_empty():
			var centre := Vector2(snag_.x,snag_.y)
			if next.distance_to(centre)<snag_.z-.2:
				next = centre+(next-centre).normalized()*(snag_.z-.2)
	next = beside(next) if fish.mode==Fish.RUN else slide(line.spot,next,hand.point)
	# The sand or the boards may hold it where it is.
	var gained: float = line.spot.distance_to(hand.point)-next.distance_to(hand.point)
	if fish.mode in [Fish.REST,Fish.SPENT] and p.dot(toward)>.2 and gained<.25*dt:
		line.stalled += dt
	else:
		line.stalled = 0
	line.spot = next
	fish.spot = next
	mind(line,fish,along,s,across,dt)
	if fish.state!=Fish.HOOKED:
		return
	# What breaks it, and why, in plain words.
	if line.strain>=1:
		lose(line,"The line sawed through. It lay against something." if line.rubbing else "The line parts. Too hard, against its run.")
		return
	if line.slack>tuning.slack+hand.delay:
		lose(line,"Slack too long. The hook fell out.")
		return
	if line.loose>=1:
		lose(line,"The hook worked loose. Turn it, don’t hold it.")
		return
	line.word = word_for(line,d)
	hand.tow = Vector2.ZERO
	if fish.spec.tow>0 and fish.mode==Fish.RUN and s>.3 and d>4:
		# Dragged a step, while they hold on.
		hand.tow = -toward*float(fish.spec.tow)*(clampf(line.tension-.45,0,1) if fish.far else clampf(line.tension-.6,0,1))

# What the pull does to its mind.
func mind(line: Line,fish,along: Vector2,s: float,across: float,dt: float):
	var hand = line.hand
	fish.life -= (fish.effort*.02+line.tension*.014)*float(fish.spec.tires)*dt
	# Held straight against it, the hook works loose. Turned, or given line, it doesn't.
	if fish.mode==Fish.RUN:
		line.loose += maxf(0,-along.dot(fish.way)-.35)*s*float(fish.spec.loosens)*dt
	elif fish.mode==Fish.STUCK:
		line.loose += maxf(0,along.dot((hand.point-line.spot).normalized())-.5)*s*float(fish.spec.loosens)*.6*dt
	match fish.mode:
		Fish.RUN:
			if fish.far:
				# Leaning on it is all there is to do, and it does tell.
				fish.life -= across*.022*dt
			if across>.12:
				var before: float = fish.way.angle()
				var angle := rotate_toward(before,along.angle(),float(fish.spec.turns)*across*(1.6-.6*fish.life)*dt)
				fish.turned += absf(angle_difference(before,angle))
				fish.way = Vector2.from_angle(angle)
			if fish.turned>1.0 and not fish.far:
				turn(line,fish)
		Fish.LEAP:
			line.hard = lerpf(line.hard,s,minf(1,dt*4)) if fish.clock<.95 else s*.5
			if fish.clock<=dt:
				line.splashes += 1
				if line.hard>.6:
					lose(line,"It threw the hook. Ease off when it jumps.")
					return
				fish.life -= .1
		Fish.STUCK:
			# From the side it comes unstuck. Straight back it does too, in the end, if
			# the hook holds that long.
			var toward: Vector2 = (hand.point-line.spot).normalized()
			fish.stuck -= (absf(along.cross(toward))*.45+maxf(0,along.dot(toward))*.12)*s*dt
			if fish.stuck<=0:
				line.splashes += 1
				line.turned = 1.3
				# That takes a lot out of a flounder.
				fish.life -= .33 if fish.spec.will=="flat" else .12
				fish.runs += 1
				fish.begin(Fish.REST,fish.seconds_of_rest())
				fish.dazed = 1.5
		Fish.HELD:
			if not line.rubbing:
				fish.begin(Fish.REST,1.6)
	if fish.life<=0 and fish.mode!=Fish.SPENT:
		fish.life = 0
		fish.begin(Fish.SPENT,tuning.breath)
		line.splashes += 1
	elif fish.mode==Fish.SPENT and s>.2:
		fish.clock = tuning.breath
	# Fresh, it won't come close to somebody without a fight about it.
	if fish.mode==Fish.REST and not beaten(fish) and fish.dazed<=0 and line.spot.distance_to(hand.point)<4.0:
		fish.go(hand.point,self)
	# One more when it sees who has been pulling.
	if not fish.saw and fish.mode in [Fish.REST,Fish.SPENT] and line.spot.distance_to(hand.point)<4.0 and fish.spec.shies>0:
		fish.saw = true
		fish.life = maxf(fish.life,.14)
		fish.goal = open_water(line.spot,hand.point,7.0)
		fish.begin(Fish.GATHER,Fish.WARNING)

func turn(line: Line,fish):
	fish.life -= fish.spec.turning
	# And the hook goes home again: late is forgiven, never is not.
	line.loose = maxf(0,line.loose-float(tuning.sets))
	fish.begin(Fish.REST,fish.seconds_of_rest()+.5)
	fish.dazed = 1.6
	line.turned = 1.3
	line.splashes += 1

func word_for(line: Line,d: float) -> int:
	var fish = line.fish
	if fish.mode==Fish.LEAP:
		return LEAPING
	if line.strain>.3 or line.tension>1.12:
		return ROUND if line.rubbing and line.tension<1.1 else SINGING
	if line.slack>.7:
		return SLACK
	if fish.mode==Fish.STUCK:
		return BOTTOM
	if line.tired:
		return ARMS
	if line.rubbing or fish.mode==Fish.HELD:
		return ROUND
	if line.turned>0:
		return TURNED
	if line.free>2.6:
		return FREE
	if line.loose>.55 and fish.mode==Fish.REST:
		return LOOSE
	if d>tuning.line-.5:
		return END
	if fish.mode==Fish.GATHER:
		return TURNING
	if fish.mode==Fish.RUN:
		return FAR if fish.far else RUNNING
	var done: bool = fish.mode==Fish.SPENT or beaten(fish) and near_enough(line)
	if done and on_deck(line.hand.point) and fish.pounds>tuning.lift:
		return HEAVY
	if line.stalled>.4 and not near_enough(line):
		return EDGE
	if done:
		return BEATEN
	if line.clock<1.2:
		return ON
	return TIRED if fish.life<.4 else COMING

# ------------------------------------------------------------- the old one

# It never takes bread. It takes what somebody has already caught, if that is
# small and comes near where it lies at high water.
func thieve(dt: float):
	for old in shoal:
		if old.kind!="old" or old.state in [Fish.AWAY,Fish.HOOKED,Fish.FLED]:
			continue
		var mark: Line
		for line: Line in lines.values():
			if line.phase==FIGHT and line.fish.kind!="old" and line.fish.pounds<tuning.mouthful and line.clock>2 and line.spot.distance_to(old.home)<tuning.lair:
				mark = line
		if not mark:
			if old.state==Fish.CURIOUS:
				old.state = Fish.HOME
				old.up = true
			continue
		old.state = Fish.CURIOUS
		var to: Vector2 = mark.spot-old.spot
		old.face(to,3*dt)
		old.spot += to.limit_length(1.0)*2.3*dt
		mark.word = THIEF
		if to.length()<.7:
			var small = mark.fish
			small.leave(60)
			hooked(mark,old)
			mark.grace = 3.0
			mark.hand.say("Something bigger took your %s." % name_of(small))

# ------------------------------------------------------------- what is told

# A line is two values: where its end is, which glides, and everything else in
# one whole number, a few bits each, so that a pier full of people still fits
# in a message. read() takes it apart again for the view and for tests.
const PACKED := [["slot",3],["phase",3],["mode",3],["angle",6],["size",4],["kind",3],["dips",3],["rocks",3],["splashes",3],["tension",6],["sink",5],["strain",4],["rubbing",1],["dazed",1],["effort",3]]
const KINDS := ["chub","mackerel","flounder","pollock","trout","eel","old"]
const SHAPES := {"eel":1,"flounder":2,"old":3}
const NEAR := Vector2(25.6,51.2)       # metres either side of the work a fish can be shown

func shown() -> Array:
	var out_ := []
	for line: Line in lines.values():
		var fish = line.fish
		var on: bool = fish!=null and line.phase>=FIGHT
		var seen: bool = on and (line.phase==HOLDING or fish.mode in [Fish.LEAP,Fish.SPENT])
		out_.append(line.spot)
		out_.append(pack({"slot":line.slot,"phase":line.phase,"mode":fish.mode if on else 0,
			"angle":turn_bits(fish.way,64) if on else 0,"size":roundi(fish.size()*15) if on else 0,
			"kind":KINDS.find(fish.kind) if seen else NOTHING,
			"dips":line.dips%8,"rocks":line.rocks%8,"splashes":line.splashes%8,
			"tension":clampi(roundi(line.tension*31),0,63),"sink":clampi(roundi(line.sink*15)+15,0,31),
			"strain":clampi(roundi(line.strain*15),0,15),"rubbing":int(line.rubbing),"dazed":int(on and fish.dazed>0),
			"effort":clampi(roundi(fish.effort*7),0,7) if on else 0}))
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
			line.tension /= 31.0
			line.sink = (line.sink-15)/15.0
			line.strain /= 15.0
			line.effort /= 7.0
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
	return [line.slot,line.word] if line else []

# The rod's name says whose line it is, so the view can start the line at the
# right tip without being told a name.
func pose(hand) -> Array:
	var line: Line = lines.get(hand)
	if not line:
		return []
	match line.phase:
		READY: return ["rod%d" % line.slot,.35,.30]
		FLYING: return ["rod%d" % line.slot,lerpf(1.0,.4,clampf(line.clock*2.5,0,1)),lerpf(-.0,.7,clampf(line.clock*2.5,0,1))]
		WAITING: return ["rod%d" % line.slot,.3,.55]
		HOLDING: return ["rod%d" % line.slot,.75,.35]
	return ["rod%d" % line.slot,clampf(.35+.35*pull(line).length(),0,1),.38]

static func problems(tuning_: Dictionary) -> Array:
	var wrong := []
	for key in ["near","far","line","spare","drift","gaff","lift","slack","effort","quiet","breath","dawdle","lair","mouthful","sets"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			wrong.append('tuning "%s" should be a number.' % key)
	for kind_ in KINDS:
		if not tuning_.get("kinds",{}).has(kind_):
			wrong.append('tuning "kinds" has no "%s".' % kind_)
	for row in tuning_.get("stock",[]):
		if row.get("kind") not in KINDS:
			wrong.append('stock: there is no fish "%s".' % row.get("kind"))
	return wrong
