extends RefCounted

# What is in the hand, and what that does to a blow (docs/crafting/weapons.md).
# The weapons are in data/weapons.json. What somebody holds is in their book
# (wardrobe.gd wielded), and only whoever keeps the book works any of this out:
# a client is told what is in hand and how long a swing of it takes.

const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
static var DATA: Dictionary = Content.data("weapons")
static var ALL: Dictionary = DATA.weapons
static var CLUMSY: Dictionary = DATA.clumsy
static var CHANGING: float = DATA.changing
const PLAIN := "Sword"       # what travellers from before 0.76 have
const FIRST := "Dagger"      # and what everybody since comes ashore with
# Those somebody can have. Append only: whoever sees them is told a place in this
# list (picture.gd, protocol.gd), which has room for eight.
const OWNED := ["Sword","Dagger","Short"]

static func place(id: String) -> int:
	return maxi(0,OWNED.find(id))

static func at(n: int) -> String:
	return OWNED[n] if n>=0 and n<OWNED.size() else PLAIN

# What this resident sells, by id.
static func sold_by(who: String) -> Array:
	return OWNED.filter(func(id): return ALL[id].sold.has(who))

static func of(id) -> Dictionary:
	return ALL[id] if ALL.has(id) else ALL[PLAIN]

static func two_handed(id: String) -> bool:
	return of(id).hands==2

# Seconds until a blow of it is decided, or 0 for one that is as soon as it begins.
static func lag(id: String) -> float:
	return of(id).lands if of(id).commits else 0.0

# How well it sits with these lessons, and with what somebody was born with: 1 when it sits right, down to 0 at half of
# what it asks for, and below 0 when it can't be taken up at all.
static func fit(id: String,lessons: Dictionary,born:={}) -> float:
	var worst := 1.0
	var at := Training.with_birth(Training.effective(Training.levels(lessons)),born)
	for skill in of(id).asks:
		var wants: float = of(id).asks[skill]
		worst = minf(worst,2.0*at.get(skill,0.0)/wants-1.0)
	return worst

# After training.gd apply, which says what a swing of the plain sword would cost
# them (shot_cost: an arrow costs that too).
# hilt: Bram's heavy one, which goes on anything that is held in one hand.
static func apply(p,id: String,sits:=1.0,hilt:=false):
	var w := of(id)
	var short := clampf(1.0-sits,0,1)
	p.weapon = id
	p.interval = w.every*(1+CLUMSY.slower*short)
	p.force = w.blow*(1-CLUMSY.lighter*short)
	p.awry = CLUMSY.wide*short
	p.lag = lag(id)
	p.ready = w.ready
	p.better_on = w.better_on
	p.swing_cost = p.shot_cost+w.balance*(1+CLUMSY.dearer*short)-p.COST
	p.hilt = hilt and w.hands==1
	if p.hilt:
		p.swing_cost += 6.0
	# The one place that says whether somebody's blows are heavy ones.
	p.heavy = p.hilt or w.hands==2

# Only what a client needs to draw somebody's swing (prediction.gd pose).
static func show(p,id: String):
	p.weapon = id
	p.interval = of(id).every
	p.lag = lag(id)

# Something else is taken in hand. Whatever was on its way down never gets
# there, and nobody strikes sooner for having changed.
static func change(p):
	p.drawing = maxf(p.ready,p.cooldown)
	p.cooldown = 0.0
	p.raised = null

# How much of a blow it does to this creature.
static func force(p,definition: Dictionary) -> float:
	var much: float = p.force
	for cover in p.better_on:
		if definition.get("kind","") in DATA.covers.get(cover,[]):
			much *= 1+p.better_on[cover]
	return much
