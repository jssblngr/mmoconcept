extends RefCounted

# Sitting in the Kettles (docs/upper-lakes.md). Whoever stands still in one of the pools
# sits down in it, and gets up when they move. Only a picture: every client works it out
# from where people are, for its own traveller and for everybody else's, and nothing is sent.

const Sitting = preload("res://sitting.gd")
const GROUP := "kettles"         # the pools placed now (world/pieces/refuge.gd)
const MIDDLE := Vector2(5870,9783)
const ROUND := 24.0
const SETTLES := 1.1             # seconds of standing about in it first

static func into(actor,p: Vector2,moved: bool,dt: float,up:=true):
	var seat = actor.acting if actor.acting is Sitting else null
	if p.distance_squared_to(MIDDLE)>ROUND*ROUND and seat==null or not actor.painted:
		return
	var still: float = 0.0 if moved or not up or actor.fallen>0 else actor.get_meta("soaks",0.0)+dt
	actor.set_meta("soaks",still)
	if seat:
		if still<=0:
			seat.rise()
		elif still>SETTLES:
			seat.sat = true
	elif still>SETTLES and actor.acting==null and pool_at(actor,p):
		seat = Sitting.new()
		seat.idle = true
		seat.begin(actor)

static func pool_at(actor,p: Vector2) -> bool:
	return actor.is_inside_tree() and actor.get_tree().get_nodes_in_group(GROUP).any(func(pool): return Vector2(pool.global_position.x,-pool.global_position.z).distance_to(p)<pool.length-.1)
