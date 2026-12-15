extends RefCounted

# Map coordinates are east and north. Obstacles are circles expanded by body radius.
const PITCH := 34.0
const START := Vector2(50,22)
var point := START
var velocity := Vector2.ZERO
var walls: Array[Rect2] = []
var obstacles: Array[Vector3] = []
var max_speed := 6.5
var acceleration := 24.0
var friction := 13.0
var brake := 46.0

func steer(offset: Vector2, height: float) -> Vector2:
	var distance := offset.length()/height
	var heading := Vector2(offset.x, -offset.y/sin(deg_to_rad(PITCH))).normalized()
	return heading * clampf((distance-0.027)/0.21,0,1)

func step(heading: Vector2, active: bool, dt: float):
	var rate := acceleration if active else friction
	if active and heading.is_zero_approx():
		rate = brake
	velocity = velocity.move_toward(heading*max_speed if active else Vector2.ZERO, rate*dt)
	point = constrain(point, point + velocity*dt)

func constrain(origin: Vector2, next: Vector2) -> Vector2:
	for o in obstacles:
		var diff := next - Vector2(o.x,o.y)
		if diff.length_squared() < o.z*o.z:
			next += diff.normalized()*(o.z-diff.length())
	for wall in walls:
		if wall.has_point(next):
			if origin.x<=wall.position.x:
				next.x = wall.position.x-.001
			elif origin.x>=wall.end.x:
				next.x = wall.end.x
			elif origin.y<=wall.position.y:
				next.y = wall.position.y-.001
			else:
				next.y = wall.end.y
	# Keep the channel solid except on the deck. Slide along the bank or rail.
	if abs(next.y-55)<4.3 and abs(next.x-50)>1.23:
		if abs(origin.y-55)>=4.3:
			next.y = origin.y
		else:
			next.x = origin.x
	return next.clamp(Vector2(9,4), Vector2(96,96))

func clear_spot(p: Vector2) -> bool:
	if p!=p.clamp(Vector2(9,4),Vector2(96,96)) or (abs(p.y-55)<4.3 and abs(p.x-50)>1.23):
		return false
	for wall in walls:
		if wall.has_point(p):
			return false
	for o in obstacles:
		if p.distance_to(Vector2(o.x,o.y))<o.z-.001:
			return false
	return true

func resume(p: Vector2) -> Vector2:
	if clear_spot(p):
		return p
	for ring in range(1,33):
		for i in 24:
			var candidate := p+Vector2.from_angle(i*TAU/24)*ring*.25
			if clear_spot(candidate):
				return candidate
	return START

# Keep contact solid even at a wall. A blocked step retains forward effort.
const BODY := .78
func block(origin: Vector2,neighbors: Array):
	if point==origin:
		return
	for other in neighbors:
		if point.distance_squared_to(other)<BODY*BODY and point.distance_squared_to(other)<origin.distance_squared_to(other):
			point = origin
			return
