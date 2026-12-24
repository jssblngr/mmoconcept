extends RefCounted

# Somebody who has fallen and got up as a small light. The body stays where it
# fell, with everything that is theirs (world.gd Guest, player.gd), and this is
# only where the light is. The same step moves it on the server, in solo play
# and in a client's prediction.
#
# It goes over water, rock and walls alike, but only where its owner has walked
# alive (walks.gd). It touches nothing: it is in no list that a creature, a
# blade, a resident or a guarded gate looks at. While nobody is one, none of
# this runs.
#
# What its owner is told of is only what is warm and near: people. What others
# are told is that there is a light, and where. Never whose.

const Content = preload("res://content.gd")
const Walks = preload("res://walks.gd")
const Hollow = preload("res://world/hollow.gd")
static var DATA: Dictionary = Content.data("wisp")
static var WORDS: Dictionary = DATA.words
static var TOP: float = DATA.faster*preload("res://motion.gd").new().max_speed
const ROUND := 3                      # squares to each side that its owner is told of
const WIDE := ROUND*2+1
const SKIN := .05

var point: Vector2
var velocity := Vector2.ZERO
var home: Vector2                     # where they lie
var level := 0                        # and on which floor
var walks                             # walks.gd: where it may go
var landed := true                    # whether they have been where only a hidden way leads
var number := 0                       # what others tell it from another light by, new each time

func _init(at: Vector2,floor_: int,known,n:=0):
	point = at
	home = at
	level = floor_
	walks = known
	number = n

func open(s: Vector2i) -> bool:
	if hidden().has(s):
		return landed and walks.knows_square(s)
	# The square they lie in is always theirs, however they came to be there.
	return walks.knows_square(s) or s==Walks.square(home)

func may(p: Vector2) -> bool:
	var s := Walks.square(p)
	if open(s):
		return true
	# Out of such a square again, but no further over than they lie.
	var way = hidden().get(s)
	return way!=null and s==Walks.square(home) and (p-home).dot(way[1])<=.5

# SPOILERS (docs/teachers.md). A square is 32 m wide, and one on this shore may
# reach over to a place that only a hidden way leads to (map.ways, those with a
# site). Such squares, and all beyond them, are shut to whoever has never been
# over there, alive, so that a light never shows them what they haven't found.
# Whoever falls in one can go back the way they came.
const OVER := 200.0           # metres past the end of such a way that count as over there
static var _hidden: Dictionary = {}
static var _looked := false
static func hidden() -> Dictionary:
	if not _looked:
		_looked = true
		for way in preload("res://world/map.gd").shared().ways:
			if not way.site:
				continue
			var along: Vector2 = way.a.direction_to(way.b)
			var from: Vector2 = way.a.lerp(way.b,.75)
			var mid := Walks.square(way.b)
			var r := ceili(OVER/Walks.SIDE)
			for y in range(-r,r+1):
				for x in range(-r,r+1):
					var s := mid+Vector2i(x,y)
					var middle := (Vector2(s)+Vector2(.5,.5))*Walks.SIDE
					var reach := (absf(along.x)+absf(along.y))*Walks.SIDE*.5
					if (middle-from).dot(along)+reach>0 and middle.distance_to(way.b)<OVER:
						# Whether a step in it can only be a step over there.
						_hidden[s] = [(middle-way.b).dot(along)>0,along]
	return _hidden

static func been_over(known) -> bool:
	return hidden().keys().any(func(s): return hidden()[s][0] and known.knows_square(s))

# How fast it may still go that way: the mist holds it more the nearer it is to
# ground its owner has never walked.
func held(along: int,by: float) -> float:
	var s := Walks.square(point)
	var beyond := s
	beyond[along] += 1 if by>0 else -1
	if open(beyond):
		return by
	var edge: float = (s[along]+(1 if by>0 else 0))*Walks.SIDE
	var left := maxf(0,absf(edge-point[along])-1.0)
	return signf(by)*minf(absf(by),TOP*left/DATA.thickens)

func drift(map,heading: Vector2,active: bool,dt: float):
	var goal := heading.limit_length()*TOP if active else Vector2.ZERO
	velocity = velocity.move_toward(goal,(DATA.gathers if active else DATA.settles)*dt)
	if velocity.is_zero_approx():
		return
	for along in 2:
		if velocity[along]!=0:
			velocity[along] = held(along,velocity[along])
	var next := point+velocity*dt
	# Two known squares that meet at a corner only are not a way through.
	if not may(next):
		var east := Vector2(next.x,point.y)
		var north := Vector2(point.x,next.y)
		next = east if may(east) and absf(velocity.x)>=absf(velocity.y) else north if may(north) else east if may(east) else point
	# The ways down into the hive and between its decks.
	if map.seams:
		var beyond: Vector2 = map.through(point,next)
		if beyond!=next and open(Walks.square(beyond)):
			next = beyond
	point = next

# A voice out of the mist would say who stands in it.
func hears(from: Vector2) -> bool:
	return from.distance_to(point)<=16 and open(Walks.square(from))

func at_home() -> bool:
	return point.distance_to(home)<=DATA.rejoins

# ------------------------------------------------------------ on the server

# The one thing somebody who lies there can ask besides being taken home.
static func ask(world,g,key: String):
	if key=="on" and not g.light and g.fight.player.lain>=DATA.catches_breath:
		var n := randi()%256
		while world.adrift.values().any(func(o): return o.light.number==n) and world.adrift.size()<256:
			n = randi()%256
		g.light = new(g.fight.motion.point,g.fight.motion.storey,g.book.walks,n)
		g.light.landed = been_over(g.book.walks)
		world.adrift[g.who] = g
		g.fight.log_event(WORDS.risen)
	elif key=="off" and g.light and g.light.at_home():
		end(world,g)
		g.fight.log_event(WORDS.lain)
		# Now they can tell again whether anybody near could raise them.
		g.fight.player.fall = 0

# Raised, home by the font, or gone from the world.
static func end(world,g):
	g.light = null
	world.adrift.erase(g.who)

# Everybody else's lights near enough to see: [number, how far off east and
# north], in no order that says who. Nothing at all while nobody is one.
static func about(world,viewer,centre: Vector2,reach: float) -> Array:
	var out := []
	for g in world.adrift.values():
		if g!=viewer and g.light.point.distance_squared_to(centre)<=reach*reach:
			out.append([g.light.number,g.light.point-centre])
	out.sort()
	return out

# What reaches somebody who is a light. The mist is not a picture laid over what
# they were sent: they are sent only people who are near and stand on ground
# they know, and of themselves where they lie and the squares about them.
static func veil(world,viewer,frame: Array) -> Array:
	var light = viewer.light
	var seen := func(p: Vector2) -> bool:
		return p.distance_squared_to(light.point)<=DATA.sees*DATA.sees and light.open(Walks.square(p))
	var players := {}
	for who in frame[1]:
		if who==viewer.who or (frame[1][who][26]==0 and seen.call(frame[1][who][0])):
			players[who] = frame[1][who]
	var row: Array = players[viewer.who]
	row[0] = light.point
	row[1] = light.velocity
	row[26] = 0
	row[12] = -1
	row[19] = 0
	frame[1] = players
	frame[3] = {}
	frame[4] = 0.0
	frame[6] = false
	frame[8] = frame[8].filter(func(r): return seen.call(r[1]))
	frame[10] = {}
	frame[12] = []
	frame[13] = 0.0
	frame.append({"lights":about(world,viewer,light.point,DATA.sees).filter(func(l): return seen.call(light.point+l[1])),"own":[light.home,light.level,light.squares()]})
	return frame

# The squares round the light, a bit each, from the south-west.
func squares() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(ceili(WIDE*WIDE/8.0))
	var mid := Walks.square(point)
	for i in WIDE*WIDE:
		if open(mid+Vector2i(i%WIDE-ROUND,i/WIDE-ROUND)):
			out[i>>3] |= 1<<(i&7)
	return out

# A client's own memory of the land is only what it has been told of this way.
static func learn(known,centre: Vector2,bits: PackedByteArray):
	var mid := Walks.square(centre)
	for i in WIDE*WIDE:
		if bits[i>>3]>>(i&7)&1:
			known.add(mid+Vector2i(i%WIDE-ROUND,i/WIDE-ROUND))

# Which way to go for a place that may lie down in the hive or up out of it:
# the place itself, or the first doorway on the way there.
static func lead(map,from: Vector2,to: Vector2) -> Vector2:
	var here := deck(map,from)
	var there := deck(map,to)
	if here==there or not map.seams:
		return to
	var tried := {here:true}
	var ways := [[here,Vector2.INF]]
	while ways:
		var way: Array = ways.pop_front()
		for seam in map.seams:
			if seam.shift==Vector2.ZERO or deck(map,seam.at-seam["in"]*2.0)!=way[0]:
				continue
			var next := deck(map,seam.at+seam.shift+seam["in"]*2.0)
			if tried.has(next):
				continue
			tried[next] = true
			var first: Vector2 = seam.at if way[1]==Vector2.INF else way[1]
			if next==there:
				return first
			ways.append([next,first])
	return to

static func deck(map,p: Vector2) -> String:
	return Hollow.deck(map.key_at(p)) if Hollow.Ground.under(p) else ""
