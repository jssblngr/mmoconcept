extends RefCounted

# SPOILERS. What round the Upper Lakes answers somebody (data/upper.json): the fire at the
# Open Camp, the two stones on either side of Longreach, and what lies in Mudpool. All of it
# is decided here, on the server or in solo play. Nothing is saved: a new world finds the
# fire laid.
#
# How the fire stands and how far the eye is open reach a client in the one byte that says how
# high the kneeling company's fire burns (world.gd extras): no two of them can be seen from
# one place, and which it is follows from where one is (told).

const Content = preload("res://content.gd")
static var DATA: Dictionary = Content.data("upper")
const STONE := "The stone"        # who says it. Nobody can be called that (world.gd valid_name)
const SEEN := 90.0
const REACH := 2.6                # of the fire, to do anything about it
const FADES := 70.0               # seconds the fire takes to burn down at the end
const ASHES := .02                # told of a fire that is out and not laid again
const ALIGHT := .06               # and from here on it burns
const MIDNIGHT := .6              # hours before and after it
const RUNS := 2.2                 # m/s
const RESTS := 400.0              # seconds before it looks again
const VERB := "tend"

var laid := true
var burns := 0.0
var high := 0.0
var eye := 0.0                    # how far it is open, 0 to 1
var quiet := 0.0
var looked := 0.0
var rests := 0.0
var _words := 0

# ---------------------------------------------------------------- the fire

static func camp() -> Vector2:
	return DATA.camp.at

func fire() -> float:
	return lerpf(ALIGHT,1.0,high) if high>0 else 0.0 if laid else ASHES

# What can be done about it by somebody standing there, from what a client is told: "light",
# "lay" or nothing.
static func offer(p: Vector2,storey: int,told_: float) -> String:
	if storey!=0 or p.distance_to(camp())>REACH:
		return ""
	return "light" if told_<=0 else "lay" if told_<ALIGHT else ""

# Does it, and returns what is to be said about it, or nothing.
func tend(p: Vector2,storey: int,what: String) -> String:
	if not what or offer(p,storey,fire())!=what:
		return ""
	_words += 1
	if what=="light":
		laid = false
		burns = DATA.camp.burns
		high = .08
		return DATA.camp.lit[_words%DATA.camp.lit.size()]
	laid = true
	return DATA.camp.laid[_words%DATA.camp.laid.size()]

# ---------------------------------------------------------------- the stones

# Where what is said here comes out as well, or INF.
static func across(p: Vector2,storey: int) -> Vector2:
	if storey==0:
		for k in 2:
			if p.distance_to(DATA.stones.at[k])<=DATA.stones.stands:
				return DATA.stones.at[1-k]
	return Vector2.INF

static func hears(p: Vector2,stone: Vector2) -> bool:
	return stone.is_finite() and p.distance_to(stone)<=DATA.stones.hears

# ---------------------------------------------------------------- the island

static func island() -> Vector2:
	return DATA.island.at

# Whether anything here has to be worked out at all.
func busy() -> bool:
	return burns>0 or high>0 or eye>0 or rests>0 or quiet>0

# people: [where, how fast] for whoever is about in Mudpool, awake or not.
func step(dt: float,hour: float,people: Array):
	burns = maxf(0.0,burns-dt)
	high = move_toward(high,minf(1.0,burns/FADES),dt*.35)
	rests = maxf(0.0,rests-dt)
	var here := people.filter(func(one): return one[0].distance_to(island())<DATA.island.near)
	var calm: bool = not here.is_empty() and here.all(func(one): return one[1]<RUNS)
	var night := absf(wrapf(hour,-12.0,12.0))<MIDNIGHT
	quiet = quiet+dt if calm and night and rests<=0 else 0.0
	if quiet>=DATA.island.waits and looked<DATA.island.looks:
		looked += dt
		eye = move_toward(eye,1.0,dt*.22)
		if looked>=DATA.island.looks:
			rests = RESTS
			quiet = 0.0
	else:
		# Shut at once when somebody runs, and slowly when it has seen enough.
		eye = move_toward(eye,0.0,dt*(1.6 if not calm else .2))
		if eye<=0:
			looked = 0.0

# ---------------------------------------------------------------- what is told

# For whoever sees from there.
func told(p: Vector2) -> float:
	if p.distance_to(camp())<SEEN:
		return fire()
	if p.distance_to(island())<SEEN:
		return eye
	return 0.0

# Whether that byte is about one of these, for somebody there.
static func about(p: Vector2) -> bool:
	return p.distance_to(camp())<SEEN or p.distance_to(island())<SEEN
