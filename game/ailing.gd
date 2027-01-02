extends RefCounted

# Who lies hurt in the farms and the woods (0.124, data/ailing.json), so that a Healer has
# somebody to raise. Until 0.122 it was somebody in the village, and two a day for everybody.
#
# Now only farmers and hunters fall, whom nobody needs for anything else: nobody who teaches,
# sells or keeps an inn. They fall at no set time, where they work, when nobody is looking, and
# lie there until a Healer brings them back. Their own light goes to the font for help meanwhile
# (beckons.gd).
#
# How many: never more than there are Healers waiting for one, and the more of them wait the
# sooner the next one falls. Each Healer raises one of them a day of the world, which is an hour
# and forty minutes, and learns from it what their next lesson takes (wardrobe.gd thank). Whoever
# lays hands on the same one together has each raised them. After that they are not waiting any
# more, no light wants anything of them, and their hands pass over whoever else lies there. So
# nobody can take all of them, and with nobody waiting nobody falls.
#
# While anybody is within sight they have a body to lay a hand on, as Barrow has (coach.gd).
# Nothing bites them. Whoever lies there too long is fetched in by the neighbours, unseen.
#
# Decided where the record lives: on the server online, here in solo play. Nothing of it is
# saved but, with the traveller, that they have raised somebody today (needs.gd errands).

const Content = preload("res://content.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const Care = preload("res://care.gd")
const Needs = preload("res://needs.gd")
const WHO := "@ailing "         # as wounds and hands know them. No traveller can be called that
const KEY := "ailing "          # before whom, among what a Healer has been told of today
const DONE := KEY+"done"        # that they have raised one of them today,
const ENOUGH := KEY+"enough"    # and been told why they can't raise another
const WATCHED := 90.0           # with nobody this near they have no body
const UNSEEN := 75.0            # and with nobody this near they can fall, or be fetched in
const GLANCE := .5
const LATER := 10.0             # seconds until another try, when somebody is looking everywhere
const TOUGH := 100.0
const EASY: float = preload("res://coach.gd").EASY      # as deep a fall as any Healer can raise
static var DATA: Dictionary = Content.data("ailing")

# One who lies there, with what world.gd asks of anybody a Healer has raised.
class Bed:
	var who := ""
	var peer := 1
	var dirty := false
	var fight = null            # their body, or null
	var fall := {}
	var sores := []
	var id := ""
	var row := {}               # who they are,
	var spot := {}              # and where and how they fell (ailing.json falls)
	var at := Vector2.ZERO
	var since := 0.0            # the time of the world then
	var led := ""               # whom their light is bringing (beckons.gd)
	var up := false             # no longer lies there,
	var by := []                # and who saw to it. Nobody: the neighbours

var folk                        # folk.gd
var land                        # motion.gd of the world
var beds: Array = []
var day := 0
var rests := {}                 # id -> the time of the world until which they are well
var tales := {}                 # id -> [how they fell, the time of the world until which they tell of it]
var waiting := 0                # Healers who have raised nobody today
var wait := 0.0                 # seconds until the next of them falls, for one who waits
var idle := 0.0                 # seconds for which nobody has waited
var changed := []               # whose record is no longer as it was told them
var rng := RandomNumberGenerator.new()
var _look := 0.0
var _last := {}                 # id -> where they last fell

func _init(company,ground):
	folk = company
	land = ground
	rng.randomize()
	wait = gap()

static func row(id: String) -> Dictionary:
	for one in DATA.people:
		if one.who==id:
			return one
	return {}

func gap() -> float:
	return rng.randf_range(DATA.when.gap[0],DATA.when.gap[1])

func bed(id: String) -> Bed:
	for b in beds:
		if b.id==id:
			return b
	return null

# For whoever talks to people (services.gd): who lies there, and who tells of having done.
func report(now: float) -> Dictionary:
	var out := {"lie":beds.map(func(b): return b.id),"tell":{}}
	for id in tales:
		if now<tales[id][1]:
			out.tell[id] = tales[id][0]
	return out

# Everybody with a body, for whoever lays hands on them.
func bodies() -> Array:
	return beds.filter(func(b): return b.fight!=null)

# people: where every living traveller is, out of doors. healers: asked for every traveller who
# is a Healer and here, by name, and only now and then.
func step(dt: float,now: float,people: Array,healers: Callable):
	_look -= dt
	if _look<=0:
		_look = GLANCE
		day = floori(now)
		glance(now,people,healers.call())
	for b in beds:
		if b.fight:
			var p = b.fight.player
			b.fight.care.advance(p,dt)
			p.lain += dt
			folk.lives[b.id].person["mending"] = p.mending>0

# Who could raise one of them. It goes by their ember and not by what they call themselves
# (training.gd bright): a Healer who has turned to fighting can't any more, and a Fighter
# who has become a healer can.
static func able(book) -> bool:
	return book.has_ember() and (book.fight==null or book.fight.player.ember>=Care.EMBER.raises_from)

# Whether they are one for whom somebody may fall.
static func waits(book,on: int) -> bool:
	return able(book) and not book.dark and not book.spared and not learned(book,on)

func glance(now: float,people: Array,healers: Dictionary):
	waiting = 0
	for name_ in healers:
		if waits(healers[name_],day):
			waiting += 1
		if forget(healers[name_]):
			changed.append(name_)
	idle = 0.0 if waiting else idle+GLANCE
	var short: int = mini(waiting,DATA.when.most)-beds.size()
	if short>0:
		wait -= GLANCE*short
		if wait<=0:
			wait = gap() if somebody_falls(now,people) else LATER
	for b in beds.duplicate():
		var near := INF
		for p in people:
			near = minf(near,p.distance_squared_to(b.at))
		if not b.fight and near<WATCHED*WATCHED:
			appear(b)
		elif b.fight and near>(WATCHED+10)*(WATCHED+10):
			b.fight = null
		if not b.led and near>UNSEEN*UNSEEN and (idle>DATA.when.alone or now-b.since>DATA.when.stays):
			up(b,[],now)

# One of them, where nobody sees it happen: not the last place again, if there is another.
func somebody_falls(now: float,people: Array) -> bool:
	var unseen := func(p: Vector2): return not people.any(func(q): return q.distance_squared_to(p)<UNSEEN*UNSEEN)
	var could := []
	for one in DATA.people:
		var id: String = one.who
		if folk.lives.has(id) and not bed(id) and now>=rests.get(id,-1e9) and unseen.call(Residents.PEOPLE[id].place):
			var falls: Array = one.falls.filter(func(f): return unseen.call(f.at))
			if falls.size()>1:
				falls = falls.filter(func(f): return f.at!=_last.get(id))
			if falls:
				could.append([one,falls[rng.randi()%falls.size()]])
	if could.is_empty():
		return false
	var it: Array = could[rng.randi()%could.size()]
	lay(it[0],it[1],now)
	return true

func lay(one: Dictionary,spot: Dictionary,now: float) -> Bed:
	var b := Bed.new()
	b.id = one.who
	b.who = WHO+b.id
	b.row = one
	b.spot = spot
	b.at = spot.at
	b.since = now
	beds.append(b)
	_last[b.id] = b.at
	tales.erase(b.id)
	folk.fell(b.id,b.at,Vector2.from_angle(rng.randf()*TAU))
	Residents.PEOPLE[b.id]["hurt"] = true
	return b

func appear(b: Bed):
	b.fight = Encounter.new(Motion.new(),false)
	b.fight.motion.share_map(land)
	b.fight.motion.point = b.at
	b.fight.motion.storey = 0
	var p = b.fight.player
	p.vitality = TOUGH
	p.health = 0.0
	p.sinks = false
	p.blow = EASY

# On their feet. by: whoever raised them, or nobody, and then they are back where they belong.
func up(b: Bed,by: Array,now: float):
	b.up = true
	b.by = by
	b.fight = null
	beds.erase(b)
	rests[b.id] = now+DATA.when.rests
	var me: Dictionary = Residents.PEOPLE[b.id]
	me["hurt"] = false
	me["mending"] = false
	folk.got_up(b.id,by.is_empty())
	if by:
		folk.said.append([b.id,b.spot.up])
		tales[b.id] = [b.spot,now+DATA.when.rests]

# A hand has brought them back (world.gd offer, coast.gd tend). healers: name -> book of everybody
# who had a hand in it. Returns what it taught each of them.
func raised(b: Bed,healers: Dictionary,now: float) -> Dictionary:
	var out := {}
	for name_ in healers:
		out[name_] = teach(healers[name_],b.id,floori(now))
	up(b,healers.keys(),now)
	return out

# ------------------------------------------------------------ what a Healer has of it

static func told(book,id: String) -> bool:
	return book.errands.asked.has(KEY+id)

static func tell(book,id: String,on: int):
	book.errands.asked[KEY+id] = on

# Whether they have raised one of them today already. A client hears that, and never which day.
static func learned(book,on: int) -> bool:
	return book.errands.asked.get(DONE,-1) in [on,Needs.HERE]

static func teach(book,id: String,on: int) -> int:
	if learned(book,on):
		return 0
	book.errands.asked[DONE] = on
	book.fight.log_event(DATA.thanks.format({"who":called(id)}))
	var gain: int = book.thank()
	book.fight.log_event(DATA.done)
	return gain

# Of whoever no longer lies there. Whether there was any.
func forget(book) -> bool:
	var any := false
	for key in book.errands.asked.keys():
		if key.begins_with(KEY) and key not in [DONE,ENOUGH] and not bed(key.substr(KEY.length())):
			book.errands.asked.erase(key)
			any = true
	return any

# They press towards somebody who is for another Healer. Once a day they are told so.
func enough(book,point: Vector2,heading: Vector2,on: int) -> bool:
	if book.errands.asked.get(ENOUGH,-1)==on:
		return false
	for b in beds:
		if b.at.distance_to(point)<Care.REACH+1.0 and heading.dot(point.direction_to(b.at))>.7:
			book.errands.asked[ENOUGH] = on
			book.fight.log_event(DATA.enough.format({"who":called(b.id)}))
			return true
	return false

static func called(id: String) -> String:
	return Residents.PEOPLE[id].title.get_slice("  ·  ",0)

# How it happened, from whoever has just been raised: once to each who asks, and before anything
# else, even to somebody they have never met.
static func tale(book,id: String,context: Dictionary) -> String:
	var all: Dictionary = context.get("ailing",{})
	if not all.get("tell",{}).has(id) or book.heard.get(id+"/ailing",[])==[context.get("day",0)]:
		return ""
	book.heard[id+"/ailing"] = [context.get("day",0)]
	return all.tell[id].tale

# What somebody says of it before what they would say otherwise. Sella, to a Healer, of whoever's
# light is there.
static func on_their_mind(book,id: String,context: Dictionary) -> String:
	var all: Dictionary = context.get("ailing",{})
	if all.is_empty() or not context.has("day"):
		return ""
	if all.tell.has(id):
		return tale(book,id,context)
	if id==DATA.teller and waits(book,context.day):
		for other in all.lie:
			if not told(book,other):
				tell(book,other,context.day)
				return row(other).word
	return ""

# Whom a Healer has heard of and not raised: [[id, row]].
static func wanted(book,on: int) -> Array:
	if not able(book) or learned(book,on):
		return []
	return DATA.people.filter(func(one): return told(book,one.who)).map(func(one): return [one.who,one])
