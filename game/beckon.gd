extends RefCounted

# A small light in Pebblewick that wants something (0.121, data/ailing.json light). While
# somebody in the village is hurt (ailing.gd) it drifts about the font, and looks like anybody
# who has fallen and got up as a light (wisp.gd). A Healer whose ember burns can ask what it
# wants, and follow it or leave it be. It leads them to whoever it is, stops over them, and
# goes out when they are well. From everybody else it wants nothing. Nobody says whose it is.
#
# It leads from a few steps ahead and never further off than can be seen: it stops when they
# stop, comes back to their side when they go some other way, and looks for the way again from
# where they are once they have left it.
#
# One for the whole village, so it leads one Healer at a time. Decided where the record lives,
# on the server or in solo play. Everybody near is told that there is a light and where. Only
# its number says what it is about just now, so that a client knows when E does something; the
# server asks for itself (may).

const Residents = preload("res://residents.gd")
const Ailing = preload("res://ailing.gd")
const Strays = preload("res://strays.gd")
const Wisp = preload("res://wisp.gd")
static var DATA: Dictionary = Ailing.DATA.light
# What others tell it from another light by. Nobody who has fallen has one of these.
const FREE: int = Wisp.OURS          # it can be asked,
const YOURS: int = Wisp.OURS+1       # it leads whoever is told this,
const TAKEN: int = Wisp.OURS+2       # or somebody else, or is where it was going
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

enum {AWAY,DRIFTS,LEADS,STAYS,SINKS}

var folk
var ailing
var mode := AWAY
var at := Vector2.ZERO
var who := ""                # whom it leads
var id := ""                 # and to whom
var way := PackedVector2Array()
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

func _init(company,hurt):
	folk = company
	ailing = hurt
	rng.randomize()

# Whether it wants anything of them at all.
static func wants(book) -> bool:
	return book.profession=="Healer" and book.has_ember() and not book.dark

func out() -> bool:
	return mode!=AWAY

# Whether they are where they can ask it, and it isn't busy with somebody else.
func may(name_: String,book) -> bool:
	var m = book.fight.motion
	return (mode==DRIFTS or mode==LEADS and who==name_) and wants(book) and not book.spared and book.fight.player.health>0 and m.storey==0 and m.point.distance_to(at)<=REACH+1.0

# They follow it, or leave it be.
func ask(name_: String,book,key: String):
	if not may(name_,book):
		return
	if key=="follow" and mode==DRIFTS:
		mode = LEADS
		who = name_
		way.clear()
		_search = null
		wrong = 0.0
		still = 0.0
		_ahead = Vector2.INF
		book.errands.asked[Ailing.KEY+id] = ailing.day
		book.fight.log_event(DATA.joined)
	elif key=="leave" and mode==LEADS:
		book.fight.log_event(DATA.left)
		go_back()

# It hangs there for a moment and then drifts back to where it was, for the next who comes by.
func go_back():
	mode = DRIFTS
	who = ""
	way.clear()
	_search = null
	_wait = 2.0
	_to = font()

static func font() -> Vector2:
	return DATA.about

# Every step. people: where every living traveller is, out of doors. book: of whomever it
# leads, or null if they aren't here.
func step(dt: float,now: float,people: Array,book):
	time += dt
	_look -= dt
	if _look<=0:
		_look = GLANCE
		glance(now,people)
	match mode:
		DRIFTS: drift(dt)
		LEADS: lead(dt,book)
		STAYS: stay(dt,book)
		SINKS:
			at = at.move_toward(Residents.PEOPLE[id].place,dt*1.5)
			if time>=DATA.sinks:
				mode = AWAY

func glance(now: float,people: Array):
	if mode==AWAY:
		if not people.any(func(p): return p.distance_squared_to(font())<WATCHED*WATCHED):
			return
		id = somebody(now)
		if id:
			go_back()
			at = font()+Vector2.from_angle(rng.randf()*TAU)*DATA.round
			_to = at
	elif mode!=SINKS and not ailing.hurts(id,now):
		# They are well, whoever saw to it, or the day is over.
		var there: bool = at.distance_to(Residents.PEOPLE[id].place)<6.0
		mode = SINKS if there else AWAY
		time = 0.0
	elif mode==DRIFTS and not people.any(func(p): return minf(p.distance_squared_to(font()),p.distance_squared_to(at))<WATCHED*WATCHED):
		mode = AWAY

# Whoever is hurt in the village: those of whom Sella has a word.
func somebody(now: float) -> String:
	var all := Ailing.today(floori(now))
	for one in all:
		if all[one].has("word") and ailing.hurts(one,now) and folk.lives.has(one):
			return one
	return ""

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
func lost(book) -> bool:
	if book==null:
		go_back()
		return true
	var m = book.fight.motion
	if wants(book) and book.fight.player.health>0 and m.storey==0 and m.point.distance_to(at)<DATA.far:
		return false
	book.fight.log_event(DATA.gone)
	go_back()
	return true

func lead(dt: float,book):
	if lost(book):
		return
	var p: Vector2 = book.fight.motion.point
	var v: Vector2 = book.fight.motion.velocity
	var goal: Vector2 = Residents.PEOPLE[id].place
	if p.distance_to(goal)<=DATA.there:
		mode = STAYS
		time = 0.0
		book.fight.log_event(DATA.arrived.format({"who":Ailing.called(id)}))
		return
	_since += dt
	look_for(p,goal)
	still = 0.0 if v.length()>.5 else still+dt
	var to: Vector2 = p+p.direction_to(goal)*DATA.beside
	if way:
		var far := Strays.along(way,p)
		var on: Vector2 = Strays.place(way,far+2.0+Strays.place(way,far).distance_to(p))
		var right := p.direction_to(on)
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
			_ahead = Strays.place(way,far+d)
			if _ahead.distance_to(p)>=DATA.beside and folk.clear_line(p,_ahead):
				return _ahead
		# Close to a corner it waits at the corner.
		for i in range(8,0,-1):
			_ahead = Strays.place(way,far+i*.25)
			if _ahead.distance_to(p)>=NEAREST and folk.clear_line(p,_ahead):
				return _ahead
		# Something stands between them and the way: another, from where they are.
		_blind = true
		for i in range(3,20):
			_ahead = Strays.place(way,far+i*.5)
			if _ahead.distance_to(p)>=DATA.beside:
				break
	return _ahead

# The way there on foot, a little in every step (folk.gd Search). Again once they have left it,
# or whoever is hurt has gone to sit somewhere else.
func look_for(p: Vector2,goal: Vector2):
	if _search:
		if _search.found:
			if folk.straighten(_search):
				way = PackedVector2Array([_search.start])+_search.path+PackedVector2Array([goal])
				_search = null
				_ahead = Vector2.INF
				_blind = false
				_since = 0.0
		else:
			var state: int = folk.advance(_search,EFFORT)
			if state>0:
				_search.found = true
			elif state<0:
				# None on foot. Straight there, then, as a light would.
				way = PackedVector2Array([p,goal])
				_search = null
				_blind = false
				_since = -20.0
		return
	var off: bool = way.is_empty() or way[-1].distance_to(goal)>2.0 or Strays.place(way,Strays.along(way,p)).distance_to(p)>DATA.strayed
	if (off or _blind) and (way.is_empty() or _since>=AGAIN) and folk.motion.clear_spot(p,0):
		_search = folk.begin("",p,next_to(goal))
		_search.straight = true

# Open ground beside whoever is hurt: where they sit themselves, nobody else can stand.
func next_to(goal: Vector2) -> Vector2:
	for far: float in [1.2,1.8,2.4]:
		for i in 12:
			var q := goal+Vector2.from_angle(TAU*i/12)*far
			if folk.open_at(q) and folk.clear_line(goal,q):
				return q
	return goal

func stay(dt: float,book):
	if lost(book):
		return
	var over: Vector2 = Residents.PEOPLE[id].place+Vector2.from_angle(time*.8)*.7
	at = at.move_toward(over,dt*clampf(at.distance_to(over)*2.2,.6,QUICK))

# What whoever is there sees of it: [number, how far off], as wisp.gd about.
func about(name_: String,centre: Vector2,reach: float) -> Array:
	if mode==AWAY or at.distance_squared_to(centre)>reach*reach:
		return []
	return [[FREE if mode==DRIFTS else YOURS if mode==LEADS and who==name_ else TAKEN,at-centre]]

func seen(centre: Vector2,reach: float) -> bool:
	return mode!=AWAY and at.distance_squared_to(centre)<=reach*reach
