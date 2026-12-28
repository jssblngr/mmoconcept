extends Node3D

# Development, solo only (coast.gd try_loan): three friends who stand in front of a
# healer and are hurt, to try by oneself what otherwise takes four. A little after all
# of them are well they are hurt again.

const Encounter = preload("res://encounter.gd")
const Loan = preload("res://loan.gd")
const LOOKS := [
	{"body":"human_m","guise":[1,0,0,0,7,0,0,0,0,0],"cloth":{"outer":"4a4f58","under":"8a7b5e"}},
	{"body":"human_m","guise":[2,0,0,0,3,0,0,0,0,0],"cloth":{"outer":"6a4b3a","under":"9a8f74"}},
	{"body":"human_m","guise":[3,0,0,0,5,0,0,0,0,0],"cloth":{"outer":"3f5548","under":"8a8468"}}]
const APART := 1.7           # metres from one to the next, and from the healer
const HURT := [12.0,30.0,45.0]
const AGAIN := 4.0           # seconds they stay well
var coast
var friends := []            # [their fight, the figure]
var _well := 0.0

func gather():
	var facing: Vector2 = coast.fight.player.facing
	var here: Vector2 = coast.motion.point
	for i in LOOKS.size():
		var at := Vector2.INF
		# In a row before them, or wherever there is room about them.
		for k in 24:
			var spot: Vector2 = here+facing*APART+facing.orthogonal()*APART*(i-1) if k==0 else here+facing.rotated(k*TAU/23)*APART*(1+k%3*.5)
			if coast.motion.clear_spot(spot) and friends.all(func(f): return f[0].motion.point.distance_to(spot)>1.2):
				at = spot
				break
		if at==Vector2.INF:
			continue
		var fight = Encounter.new(preload("res://motion.gd").new(),false)
		fight.motion.storey = coast.motion.storey
		fight.motion.point = at
		fight.player.facing = at.direction_to(here)
		var figure = preload("res://traveler.gd").new()
		figure.play(LOOKS[i])
		add_child(figure)
		figure.position = Vector3(at.x,coast.motion.height_at(at),-at.y)
		friends.append([fight,figure])
	hurt()

func hurt():
	_well = 0.0
	for i in friends.size():
		friends[i][0].player.health = HURT[i]

func fights() -> Array:
	return friends.map(func(f): return f[0])

func places() -> Array:
	return friends.map(func(f): return f[0].motion.point) if friends and friends[0][0].motion.storey==coast.motion.storey else []

func step(dt: float):
	for f in friends:
		f[0].care.advance(f[0].player,dt)
		Loan.grow(f[0],dt)
	_well = _well+dt if friends.all(func(f): return f[0].player.health>=f[0].player.vitality) else 0.0
	if _well>AGAIN and coast.book.loan.on=="":
		hurt()
		coast.fight.log_event("Development · your friends are hurt again")

func show_them(dt: float):
	for f in friends:
		f[1].visible = f[0].motion.storey==coast.motion.storey
		f[1].borrow(Loan.growing(f[0]))
		f[1].pose(Vector2.ZERO,dt,f[0].player,false)
