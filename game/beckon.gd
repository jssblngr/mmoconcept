extends RefCounted

# A small light in Pebblewick that wants something (0.122, data/ailing.json light). It belongs to
# somebody who lies in the farms or the woods (ailing.gd) and has come to fetch help: one for each
# of them since 0.124 (beckons.gd). It drifts about the font, and looks like anybody who has
# fallen and got up as a light (wisp.gd). A Healer whose ember burns, and who has raised nobody
# today, can ask what it wants, and follow it or leave it be. It leads them to where its owner
# lies, stops over them, and goes home when they get up. From everybody else it wants nothing.
# Nobody says whose it is, but Sella, who knows them all.
#
# It leads from a few steps ahead and never further off than can be seen: it stops when they
# stop, and comes back to their side when they go some other way. The way is the same every time
# (ailing.json way), clear of walls and wide of what bites. For somebody who is off it, it looks
# for a way back to where it goes on from there.
#
# Each leads one Healer at a time. Decided where the record lives, on the server or in solo play.
# Everybody near is told that there is a light and where. Only its number says what it is about
# just now, so that a client knows when E does something; the server asks for itself (may).

const Residents = preload("res://residents.gd")
const Ailing = preload("res://ailing.gd")
const Strays = preload("res://strays.gd")
const Wisp = preload("res://wisp.gd")
static var DATA: Dictionary = Ailing.DATA.light
# What its number says of it (wisp.gd OURS): three for each light. Nobody who has fallen has one.
const FREE := 0                      # it can be asked,
const YOURS := 1                     # it leads whoever is told this,
const TAKEN := 2                     # or somebody else, or is where it was going
const WHO := "@light"                # as whoever it is that one talks to (conversation.gd)
const VERB := "light"
const REACH := 2.6                   # metres from which it can be asked
const WATCHED := 70.0                # with nobody this near the font it isn't there
const SLOW := 1.3                    # metres a second as it drifts about,
const HOMING := 4.0                  # on its way back there,
const QUICK := 10.0                  # and at most, faster than anybody runs
const EFFORT := 24                   # posts looked at in a step while it looks for a way
const GLANCE := .25
const NEAREST := .3                  # metres, nearer than which it never waits
const AGAIN := 1.0                   # seconds from one way to looking for the next
const JOINS := 9.0                   # metres further on that they come back to the way
const SHOWS := 45.0                  # how much of the way is gone through at every step

enum {AWAY,DRIFTS,LEADS,STAYS,SINKS}

var folk
var slot := 0                # which of them it is (beckons.gd)
var bed                      # whose it is (ailing.gd Bed)
var mode := AWAY
var at := Vector2.ZERO
var who := "":               # whom it leads
	set(value):
		who = value
		bed.led = value
var way := PackedVector2Array()
var part := PackedVector2Array()     # the stretch of it that they are on
var wrong := 0.0             # seconds for which they have been going some other way
var still := 0.0             # and for which they have stood
var time := 0.0
var rng := RandomNumberGenerator.new()
var _to := Vector2.ZERO      # where it drifts to next
var _wait := 0.0
var _look := 0.0
var _ahead := Vector2.INF
var _search = null
var _blind := false          # nothing on the way is within a straight walk of them
var _since := 0.0            # how long it has had this way
var _rest := PackedVector2Array()    # what comes after what it is looking for
var _off := 0.0              # how far off the way they are

func _init(company,whose,number: int):
	folk = company
	bed = whose
	slot = number
	rng.randomize()

# Whether it wants anything of them at all.
static func wants(book,on: int) -> bool:
	return Ailing.waits(book,on)

# What the number of such a light says, and which of them it is.
static func says(number: int) -> int:
	return (number-Wisp.OURS)%3

static func which(number: int) -> int:
	return number-says(number)

func out() -> bool:
	return mode!=AWAY

# Whether they are where they can ask it, and it isn't busy with somebody else.
func may(name_: String,book,on: int) -> bool:
	var m = book.fight.motion
	return (mode==DRIFTS or mode==LEADS and who==name_) and wants(book,on) and book.fight.player.health>0 and m.storey==0 and m.point.distance_to(at)<=REACH+1.0

# They follow it, or leave it be.
func ask(name_: String,book,key: String,on: int):
	if not may(name_,book,on):
		return
	if key=="follow" and mode==DRIFTS:
		mode = LEADS
		who = name_
		clear()
		wrong = 0.0
		still = 0.0
		Ailing.tell(book,bed.id,on)
		book.fight.log_event(DATA.joined)
	elif key=="leave" and mode==LEADS:
		book.fight.log_event(DATA.left)
		go_back()

# It hangs there for a moment and then drifts back to where it was, for the next who comes by.
func go_back():
	mode = DRIFTS
	who = ""
	clear()
	_wait = 2.0
	_to = font()

func clear():
	way.clear()
	part.clear()
	_search = null
	_blind = false
	_ahead = Vector2.INF

static func font() -> Vector2:
	return DATA.about

# Every step. people: where every living traveller is, out of doors. book: of whomever it
# leads, or null if they aren't here. on: the day of the world.
func step(dt: float,people: Array,book,on: int):
	time += dt
	_look -= dt
	if _look<=0:
		_look = GLANCE
		glance(people)
	if bed.up and mode in [DRIFTS,LEADS,STAYS]:
		home(book)
	match mode:
		DRIFTS: drift(dt)
		LEADS: lead(dt,book,on)
		STAYS: stay(dt,book,on)
		SINKS:
			at = at.move_toward(Residents.PEOPLE[bed.id].place,dt*1.5)
			if time>=DATA.sinks:
				mode = AWAY

func glance(people: Array):
	if mode==AWAY and not bed.up:
		if people.any(func(p): return p.distance_squared_to(font())<WATCHED*WATCHED):
			go_back()
			at = font()+Vector2.from_angle(rng.randf()*TAU)*DATA.round
			_to = at
	elif mode==DRIFTS and not people.any(func(p): return minf(p.distance_squared_to(font()),p.distance_squared_to(at))<WATCHED*WATCHED):
		mode = AWAY

# Its owner is on their feet, whoever saw to it: into them, if it is there, and out if it isn't.
func home(book):
	if who and who not in bed.by and book:
		book.fight.log_event(DATA.before.format({"who":Ailing.called(bed.id)}))
	mode = SINKS if at.distance_to(bed.at)<6.0 else AWAY
	time = 0.0
	who = ""
	clear()

func drift(dt: float):
	if _wait>0:
		_wait -= dt
		at += Vector2(sin(time*.9),cos(time*1.3))*dt*.12
		return
	at = at.move_toward(_to,dt*(SLOW if at.distance_to(font())<DATA.round+2.0 else HOMING))
	if at.distance_to(_to)<.05:
		_wait = rng.randf_range(1.5,6.0)
		_to = font()+Vector2.from_angle(rng.randf()*TAU)*DATA.round*sqrt(rng.randf_range(.1,1.0))

# Whether it goes on leading them. It lets go of whoever falls, leaves, goes in somewhere,
# lets their ember go out or is suddenly somewhere else.
func lost(book,on: int) -> bool:
	if book==null:
		go_back()
		return true
	var m = book.fight.motion
	if wants(book,on) and book.fight.player.health>0 and m.storey==0 and m.point.distance_to(at)<DATA.far:
		return false
	book.fight.log_event(DATA.gone)
	go_back()
	return true

func lead(dt: float,book,on: int):
	if lost(book,on):
		return
	var p: Vector2 = book.fight.motion.point
	var v: Vector2 = book.fight.motion.velocity
	if p.distance_to(bed.at)<=DATA.there:
		mode = STAYS
		time = 0.0
		book.fight.log_event(DATA.arrived.format({"who":Ailing.called(bed.id)}))
		return
	_since += dt
	look_for(p)
	still = 0.0 if v.length()>.5 else still+dt
	var to: Vector2 = p+p.direction_to(bed.at)*DATA.beside
	if part:
		var far := Strays.along(part,p)
		_off = Strays.place(part,far).distance_to(p)
		var right := p.direction_to(Strays.place(part,far+2.0+_off))
		# Going some other way, and for how long. A step round somebody isn't.
		if v.length()>.5:
			wrong = clampf(wrong+(dt if v.normalized().dot(right)<DATA.right else -2.0*dt),0.0,1.0)
		elif still>=DATA.rests:
			wrong = 0.0
		if wrong>=DATA.doubts:
			to = p+right*DATA.beside
			_ahead = Vector2.INF
		else:
			to = ahead(p,far)
	# As fast as they go, and faster the further it has to catch up.
	var next := at.move_toward(to,dt*clampf(at.distance_to(to)*2.2+v.length(),.6,QUICK))
	# Never further than it can be seen, whichever way they run: it comes along, as on a leash.
	if next.distance_to(p)>DATA.most:
		next = at.move_toward(p,minf(dt*QUICK,at.distance_to(p)-DATA.most)) if at.distance_to(p)>DATA.most else at
	at = next

# A few steps on along the way, and round no corner that they haven't come to. Where the way
# doubles back it is never so near to them that they have come to it already, or they would
# both stand there and wait for the other.
func ahead(p: Vector2,far: float) -> Vector2:
	if _ahead==Vector2.INF or _look==GLANCE:
		for d: float in [DATA.ahead,DATA.ahead*.7,DATA.ahead*.45]:
			_ahead = Strays.place(part,far+d)
			if _ahead.distance_to(p)>=DATA.beside and folk.clear_line(p,_ahead):
				return _ahead
		# Close to a corner it waits at the corner.
		for i in range(8,0,-1):
			_ahead = Strays.place(part,far+i*.25)
			if _ahead.distance_to(p)>=NEAREST and folk.clear_line(p,_ahead):
				return _ahead
		# Something stands between them and the way: another, from where they are.
		_blind = true
		for i in range(3,20):
			_ahead = Strays.place(part,far+i*.5)
			if _ahead.distance_to(p)>=DATA.beside:
				break
	return _ahead

# The way there, which is known, and how to come to it from wherever they are: on foot, looked for
# a little in every step (folk.gd Search), to a little further on than they have come.
func look_for(p: Vector2):
	if _search:
		if _search.found:
			if folk.straighten(_search):
				take(PackedVector2Array([_search.start])+_search.path+_rest,p)
		else:
			var state: int = folk.advance(_search,EFFORT)
			if state>0:
				_search.found = true
			elif state<0:
				# None on foot. Straight there, then, as a light would.
				take(PackedVector2Array([p])+_rest,p)
				_since = -20.0
		return
	if way and _look==GLANCE:
		show(p)
	if way.is_empty() or (_off>DATA.strayed or _blind) and _since>=AGAIN:
		var whole: PackedVector2Array = bed.spot.way
		var far := Strays.along(whole,p)+JOINS
		_rest = after(whole,far)
		if p.distance_to(_rest[0])<JOINS*2 and folk.clear_line(p,_rest[0]) and not _blind:
			take(PackedVector2Array([p])+_rest,p)
		elif folk.motion.clear_spot(p,0):
			_search = folk.begin("",p,_rest[0])
			_search.straight = true

func take(new_: PackedVector2Array,p: Vector2):
	way = new_
	_search = null
	_ahead = Vector2.INF
	_blind = false
	_since = 0.0
	show(p)

# Of a way, what is further along it than this.
static func after(whole: PackedVector2Array,far: float) -> PackedVector2Array:
	for i in range(1,whole.size()):
		var leg := whole[i-1].distance_to(whole[i])
		if far<leg:
			return PackedVector2Array([whole[i-1].lerp(whole[i],maxf(far,0)/leg)])+whole.slice(i)
		far -= leg
	return whole.slice(whole.size()-1)

# The stretch of it that they are on, so that not all of it has to be gone through at every step.
func show(p: Vector2):
	var best := INF
	var from := 1
	for i in range(1,way.size()):
		var d := Geometry2D.get_closest_point_to_segment(p,way[i-1],way[i]).distance_squared_to(p)
		if d<best:
			best = d
			from = i
	var to := from
	var long := 0.0
	while to<way.size()-1 and long<SHOWS:
		to += 1
		long += way[to-1].distance_to(way[to])
	part = way.slice(maxi(0,from-2),to+1)
	_off = sqrt(best)

func stay(dt: float,book,on: int):
	if lost(book,on):
		return
	var over: Vector2 = bed.at+Vector2.from_angle(time*.8)*.7
	at = at.move_toward(over,dt*clampf(at.distance_to(over)*2.2,.6,QUICK))

# What whoever is there sees of it, as wisp.gd about.
func number(name_: String) -> int:
	return Wisp.OURS+slot*3+(FREE if mode==DRIFTS else YOURS if mode==LEADS and who==name_ else TAKEN)
