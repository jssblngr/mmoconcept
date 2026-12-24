extends RefCounted

# SPOILERS (docs/teachers.md). The pool on the hill above the lagoon. At night,
# under a moon, whoever stands still in it with nothing burning in their hands
# or near them comes out with its light on them (moonlight.gd). The eggs brighten,
# and soon the blue climbs with them. Nothing says so. With a light in their hands
# or beside them the eggs only try, and shrink back.
#
# Decided where the world lives: the server (world.gd) or the solo game
# (coast.gd), never a client. With nobody near, nobody asks it anything.

const Moonlight = preload("res://moonlight.gd")
const STILL := .12           # m they may be nudged and still be standing still
const SETTLES := 1.0         # seconds before standing about counts as standing still
const EBBS := 2.0            # how much faster it goes back down than it came up
const EASE := 2.5            # seconds for the eggs to come up or go dark, at the most
# When there is a light in the way: how bright they dare to get (much less is lost
# in the light of a torch), how many seconds somebody stands still before they
# try, how long they take to come up, and how often.
const DARE := .65
const WONDER := 3.0
const TRY := 2.4
const AGAIN := 7.0

var centre := Vector2.INF
var bathing := {}            # who -> [seconds so far, where they stand, how long there]
var eggs := 0.0              # how bright they are, 0 to 1

func _init(map):
	centre = place(map)

static func place(map) -> Vector2:
	var keeper: Dictionary = map.residents.get(Moonlight.POOL.keeper,{})
	return keeper.at+Vector2(Moonlight.POOL.beside[0],Moonlight.POOL.beside[1]) if keeper else Vector2.INF

func present() -> bool:
	return centre.is_finite()

func within(p: Vector2,metres: float) -> bool:
	return p.distance_squared_to(centre)<metres*metres

# night: whether this is a night for it. people: [who, where, may, warm, empty] for
# everybody on the ground near the pool. may: they are alive and nothing of its
# light is left on them. warm: they carry a light that others see by. empty:
# their hands are. Returns whoever has just been given some.
func advance(dt: float,night: bool,people: Array) -> Array:
	var given := []
	var dim := not people.any(func(p): return p[3] and within(p[1],Moonlight.POOL.spoils))
	var next := {}
	var bright := 0.0
	for p in people:
		var so_far: Array = bathing.get(p[0],[0.0,p[1],0.0])
		if so_far[1].distance_to(p[1])>STILL:
			so_far = [so_far[0],p[1],0.0]
		so_far[2] += dt
		var wades: bool = night and p[2] and within(p[1],Moonlight.POOL.reach)
		if wades and dim and p[4]:
			# Shifting their feet only holds it up.
			if so_far[2]>=SETTLES:
				so_far[0] += dt
		else:
			so_far[0] = maxf(0.0,so_far[0]-dt*EBBS)
			if wades:
				bright = maxf(bright,dare(so_far[2]))
		if so_far[0]>=Moonlight.POOL.waits:
			given.append(p[0])
		elif so_far[0]>0 or within(p[1],Moonlight.POOL.reach):
			next[p[0]] = so_far
	bathing = next
	for so_far in bathing.values():
		bright = maxf(bright,woken(so_far[0]))
	eggs = move_toward(eggs,bright,dt/EASE)
	return given

# How bright the eggs are after so many seconds: soon a little, and then more to
# the very end.
static func woken(seconds: float) -> float:
	return pow(clampf(seconds/Moonlight.POOL.waits,0.0,1.0),.6)

# How bright the eggs get for somebody they would like to and daren't, who has
# stood there for so many seconds: slowly up, and at once back down.
static func dare(still: float) -> float:
	var since := fposmod(still-WONDER,AGAIN)
	return DARE*smoothstep(0.0,TRY*.8,since) if still>=WONDER and since<TRY else 0.0

# How far the blue has come up somebody who stands in it.
func climbed(who) -> float:
	return clampf(remap(bathing[who][0],Moonlight.POOL.climbs,Moonlight.POOL.waits,0.0,1.0),0.0,1.0) if bathing.has(who) else 0.0

func busy() -> bool:
	return eggs>0 or not bathing.is_empty()
