extends "res://making/work.gd"

# The example in docs/crafting/hands.md, and what tests/hands.gd proves the
# seam with. Never in the game: only tests put it in the world.
#
# An old post rocks to and fro. Point the way you want it to go and press E as
# it swings that way: it loosens. Press against the swing and it settles again.
# Loose enough, it comes down the way it was pushed, lies there a while, and
# somebody sets it up again.

# As it would stand in data/making.json, but for the script.
const BLOCK := {
	"about":"An old post that rocks.",
	"script":"res://tests/making/post",
	"reach":3.0,"leash":6.0,"sight":40.0,
	"news":{},
	"tuning":{"turn":4.0,"gain":0.3,"loss":0.3,"effort":14.0,"tall":4.0,"fall":1.6,"lies":20.0,"hurt":20.0,"grain":2,"tow":0.0,"keeps":false,"once":0},
	"works":{
		"near_post":{"at":[1656,3940],"stand":[1654,3940]},
		"far_post":{"at":[1670,3940],"stand":[1668,3940]},
	},
}

const STANDING := 0
const FALLING := 1
const LYING := 2

var state := STANDING
var clock := 0.0             # seconds in this state
var loose := 0.0             # 0 firm to 1 falling
var lean := Vector2.ZERO     # how far the top hangs over, metres
var way := Vector2.RIGHT     # where it was last pushed
var pushes := 0
var parted := []             # why people stopped, for the tests

# The rocking: out one way for half a turn, then back.
func swing() -> float:
	return sin(clock*TAU/tuning.turn)

func away(point: Vector2) -> float:
	return point.distance_to(at)

func offer(_hand) -> String:
	return "Rock the post" if state==STANDING else ""

func refuses(hand) -> String:
	if state!=STANDING:
		return "It is down already."
	return "Two are at it. There is no room." if hands.size()>=2 else ""

func says(_hand) -> String:
	return "Push" if state==STANDING else ""

func join(hand):
	hand.say("You put your shoulder to the post.")
	if tuning.once==1:
		hand.done()

func part(hand,why: String):
	parted.append(why)
	if why=="threatened":
		hand.say("You let go of the post.")

func keeps(_hand) -> bool:
	return tuning.keeps

func press(hand):
	if tuning.once==2:
		hand.done()
	if state!=STANDING or hand.heading.length()<.2 or not hand.spend(tuning.effort):
		return
	pushes += 1
	way = hand.heading.normalized()
	# With the swing it gives. How well is how near the middle of it.
	var with := swing()*signf(way.dot(Vector2.RIGHT)+.001)
	loose = clampf(loose+(tuning.gain*with if with>0 else tuning.loss*with),0,1)
	if loose>=1:
		state = FALLING
		clock = 0
		hand.say("It goes.")
		hand.give("grain",tuning.grain)
		hand.tell("felled",{"who":hand.who})

func step(dt: float,at_it: Array,air: Dictionary):
	clock += dt
	for hand in at_it:
		hand.turn(at-hand.point)
		hand.tow = way*tuning.tow
	if state==STANDING:
		lean = Vector2.RIGHT*swing()*(.05+.25*loose)
	elif state==FALLING:
		lean = way*tuning.tall*smoothstep(0,tuning.fall,clock)
		if clock>=tuning.fall:
			state = LYING
			clock = 0
			for hand in air.near.call(at+way*tuning.tall*.5,tuning.tall):
				if hand.point.distance_to(Geometry2D.get_closest_point_to_segment(hand.point,at,at+way*tuning.tall))<.8:
					hand.hurt(tuning.hurt,"The post comes down on you.",5)
	elif clock>=tuning.lies:
		stand_up()

func stand_up():
	state = STANDING
	clock = 0
	loose = 0
	lean = Vector2.ZERO

func wake(seconds: float):
	if state!=STANDING and seconds>tuning.lies:
		stand_up()

# A log as soon as it starts to go, so it is solid by the time it lies there.
func solids() -> Array:
	return row(at,at,.2) if state==STANDING else row(at,at+way*tuning.tall,.2)

func shown() -> Array:
	return [state,lean,loose,way,pushes]

func mine(hand) -> Array:
	return [hand.player.balance]

func pose(hand) -> Array:
	return ["pole",.35+.4*hand.heading.length(),.5]

static func problems(tuning_: Dictionary) -> Array:
	for key in ["turn","gain","loss","effort","tall","fall","lies","hurt","grain","tow"]:
		if not tuning_.get(key) is float and not tuning_.get(key) is int:
			return ['tuning "%s" should be a number.' % key]
	return []
