extends RefCounted

# Who has hurt themselves today (0.122, data/ailing.json). A Healer who plays alone had
# nobody to mend but Sella's sore hand and Barrow, and so learned next to nothing
# (docs/review-0.120-hundred-hours.md). Now somebody in the village is always hurt, and so is
# somebody further off.
#
# Who and how is worked out from the day of the world alone, the same for everybody. They sit
# down where they are and say so, and are mended as a friend is: by a hand with an ember in
# it, and Spirit (care.gd). While somebody is within sight they have a body to lay a hand on, as
# Barrow has (coach.gd). Nothing bites them, and they never fall.
#
# Once they are well they get up. Some time later it goes again, so that there is something
# left for the next Healer. Each Healer learns from it once a day at most, what their next
# lesson takes (wardrobe.gd thank), whoever it was and however often: a day of the world is an
# hour and forty minutes.
#
# Decided where the record lives: on the server online, here in solo play. Nothing of it is
# saved but, with the traveller, that they have learned from it today (needs.gd errands).

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const Supper = preload("res://supper.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const WHO := "@ailing "         # as wounds and hands know them. No traveller can be called that
const KEY := "ailing "          # before whom, among what a Healer has been told of today
const DONE := " done"
const WATCHED := 90.0           # with nobody this near they have no body
const ALONE := 20.0             # seconds after the last of them has gone
const GLANCE := .5
const SITS := 6.0               # seconds they are made to sit for at a time
static var DATA: Dictionary = Content.data("ailing")

# One of them, with what world.gd asks of anybody a Healer has mended.
class Bed:
	var who := ""
	var peer := 1
	var dirty := false
	var fight = null            # their body, or null
	var fall := {}
	var sores := []
	var id := ""
	var row := {}
	var gave := {}              # healer -> Health they have put in
	var alone := 0.0

var folk                        # folk.gd
var land                        # motion.gd of the world
var beds: Array = []
var day := -1
var rests := {}                 # id -> the time of the world until which they are well
var well := []                  # [bed, [healers]] of whoever has just been mended, for the world to see to
var _look := 0.0

func _init(company,ground):
	folk = company
	land = ground

static func today(on: int) -> Dictionary:
	return Supper.drawn(DATA.tables,on,31)

# Whether they are hurt at this moment, whoever is near.
func hurts(id: String,now: float) -> bool:
	return today(floori(now)).has(id) and now>=rests.get(id,-1e9)

# For whoever talks to people (services.gd): who is hurt, and how.
func report(now: float) -> Dictionary:
	var out := {}
	var all := today(floori(now))
	for id in all:
		if hurts(id,now):
			out[id] = all[id]
	return out

# Everybody with a body, for whoever lays hands on them.
func bodies() -> Array:
	return beds.filter(func(b): return b.fight!=null)

# people: where every living traveller is, out of doors. held: who is being spoken to (folk.gd).
func step(dt: float,now: float,people: Array,_held: Dictionary):
	if floori(now)!=day:
		for b in beds:
			vanish(b)
		day = floori(now)
		beds.clear()
		rests.clear()
		var all := today(day)
		for id in all:
			if Residents.PEOPLE.has(id) and folk.lives.has(id):
				var b := Bed.new()
				b.id = id
				b.who = WHO+id
				b.row = all[id]
				beds.append(b)
	_look -= dt
	var look := _look<=0
	if look:
		_look = GLANCE
	for b in beds:
		var me: Dictionary = Residents.PEOPLE[b.id]
		if look:
			b.alone = 0.0 if people.any(func(p): return p.distance_squared_to(me.place)<WATCHED*WATCHED) else b.alone+GLANCE
			if not b.fight and b.alone==0.0 and hurts(b.id,now):
				appear(b)
			elif b.fight and b.alone>ALONE:
				vanish(b)
		if b.fight:
			lie_in(b,dt,now,me)

func appear(b: Bed):
	b.fight = Encounter.new(Motion.new(),false)
	b.fight.motion.share_map(land)
	b.fight.player.vitality = float(DATA.vitality)
	b.fight.player.health = DATA.vitality*DATA.left
	b.fight.player.sinks = false
	b.gave.clear()
	# What they mutter to themselves about it (folk.gd).
	Residents.PEOPLE[b.id]["sore"] = b.row.mutters
	if rests.erase(b.id):
		folk.said.append([b.id,b.row.again])

func vanish(b: Bed):
	if b.fight:
		b.fight = null
		var me: Dictionary = Residents.PEOPLE[b.id]
		me["hurt"] = false
		me["mending"] = false
		me.erase("sore")

func lie_in(b: Bed,dt: float,now: float,me: Dictionary):
	var p = b.fight.player
	b.fight.motion.point = me.place
	b.fight.motion.storey = 0
	b.fight.care.advance(p,dt)
	if p.health<p.vitality:
		me["hurt"] = true
		me["mending"] = p.mending>0 or not p.grows.is_empty()
		# They sit down where they are, as soon as they have got there.
		var life = folk.lives[b.id]
		if life.seated<1.0 and life.path.is_empty() and not me.walking and not me.sits:
			folk.sit(b.id,SITS)
		return
	well.append([b,b.gave.keys().filter(func(h): return b.gave[h]>=DATA.gave)])
	rests[b.id] = now+DATA.rests
	folk.lives[b.id].seated = minf(folk.lives[b.id].seated,.6)
	folk.said.append([b.id,b.row.mended])
	vanish(b)

# A hand has given them so much.
func given(b: Bed,healer: String,amount: float):
	if amount>0:
		b.gave[healer] = b.gave.get(healer,0.0)+amount

# ------------------------------------------------------------ what a Healer has of it

static func told(book,id: String,on: int) -> bool:
	return book.errands.asked.get(KEY+id,-1) in [on,Needs.HERE]

static func mended(book,id: String,on: int) -> bool:
	return book.errands.asked.get(KEY+id+DONE,-1) in [on,Needs.HERE]

# Whether they have already learned from somebody today.
static func learned(book,on: int) -> bool:
	return book.errands.asked.keys().any(func(key): return key.begins_with(KEY) and key.ends_with(DONE) and book.errands.asked[key]==on)

# They have mended this one. What it taught them, if anything.
static func teach(book,row: Dictionary,on: int) -> int:
	var first := not learned(book,on)
	book.errands.asked[KEY+row.who+DONE] = on
	if not first:
		return 0
	book.fight.log_event(filled(DATA.thanks,row))
	return book.thank()

static func filled(line: String,row: Dictionary) -> String:
	return line.format({"who":called(row.who),"what":row.what})

static func called(id: String) -> String:
	return Residents.PEOPLE[id].title.get_slice("  ·  ",0)

# What they say to somebody who comes by: a Healer hears it every time, and everybody else
# once in a while. And Sella, who sends a Healer to the one in the village.
static func on_their_mind(book,id: String,context: Dictionary) -> String:
	var all: Dictionary = context.get("ailing",{})
	var healer: bool = book.profession=="Healer" and book.has_ember()
	if all.has(id):
		if healer:
			if context.has("day") and not mended(book,id,context.day):
				book.errands.asked[KEY+id] = context.day
			return all[id].says+" "+all[id].asks
		if book.heard.get(id+"/ailing",[])==[context.get("day",0)]:
			return ""
		book.heard[id+"/ailing"] = [context.get("day",0)]
		return all[id].says
	if healer and id==DATA.teller and context.has("day"):
		for other in all:
			if all[other].has("word") and not told(book,other,context.day) and not mended(book,other,context.day):
				book.errands.asked[KEY+other] = context.day
				return all[other].word
	return ""

# Whom a Healer has heard of today and not seen to: [[id, row]].
static func wanted(book,on: int) -> Array:
	if book.profession!="Healer":
		return []
	var all := today(on)
	return all.keys().filter(func(id): return told(book,id,on) and not mended(book,id,on)).map(func(id): return [id,all[id]])
