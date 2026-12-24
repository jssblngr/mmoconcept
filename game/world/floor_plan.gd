extends RefCounted

# Baked coordinates are metres east/north from the centre of the building.
# Floor 0 meets the street. Each flight joins its lower floor to lower+1.
# A flight belongs to both floors, with a single continuous walking height.
var centre: Vector2
var bounds: Rect2
var base: float
var rise: float
var walls := {}
var stairs := []
var entrances := []
var open := -129           # a floor out under the sky (0.61), if there is one

class Flight:
	var low: int
	var foot: Vector2
	var run: Vector2
	var half_width: float

	func distance_along(p: Vector2) -> float:
		return (p-foot).dot(run)/run.length_squared()

	func contains(p: Vector2,storey: int) -> bool:
		if storey!=low and storey!=low+1:
			return false
		var t := distance_along(p)
		return t>=0 and t<=1 and p.distance_squared_to(foot+run*t)<=half_width*half_width

# Report authoring mistakes before indexing a flight on either floor.
static func problem(data: Dictionary) -> String:
	if data.bottom>0 or data.top<0 or data.bottom< -128 or data.top>127 or data.rise<=0:
		return "Choose a positive floor height and include street level (0)."
	var links := {}
	for line in data.walls:
		if line.size()!=6 or line[0]<data.bottom or line[0]>data.top or line[5]<=0:
			return "Check the wall level and radius."
	for spec in data.stairs:
		if spec.size()!=6 or spec[0]<data.bottom or spec[0]>=data.top or spec[5]<=0:
			return "Each stair needs a width and two adjacent floors."
		if Vector2(spec[1],spec[2]).distance_to(Vector2(spec[3],spec[4]))<1.0:
			return "The ends of a stair must be at least one metre apart."
		links[int(spec[0])] = true
	for level in range(int(data.bottom),int(data.top)):
		if not links.has(level):
			return "Missing stairs between floors %d and %d." % [level,level+1]
	return ""

func _init(data: Dictionary,body: float):
	centre = Vector2(data.at[0],data.at[1])
	base = data.at[2]
	rise = data.rise
	open = int(data.get("open",open))
	var half := Vector2(data.half[0],data.half[1])
	bounds = Rect2(centre-half,half*2)
	for storey in range(int(data.bottom),int(data.top)+1):
		walls[storey] = []
		# The perimeter blocks everyone. Close the street door off grade.
		if storey!=0:
			walls[storey].append(barrier(bounds.position,Vector2(bounds.end.x,bounds.position.y),body+.1))
	for line in data.walls:
		var a := centre+Vector2(line[1],line[2])
		var b := centre+Vector2(line[3],line[4])
		walls[int(line[0])].append(barrier(a,b,body+line[5]))
	for spec in data.stairs:
		var flight := Flight.new()
		flight.low = int(spec[0])
		flight.foot = centre+Vector2(spec[1],spec[2])
		var head := centre+Vector2(spec[3],spec[4])
		flight.run = head-flight.foot
		flight.half_width = spec[5]*.5
		stairs.append(flight)
		var side := flight.run.normalized().orthogonal()*flight.half_width
		for storey in [flight.low,flight.low+1]:
			var rails: Array = walls[storey]
			for offset in [side,-side]:
				rails.append(barrier(flight.foot+offset,head+offset,body+.1))
			# Only the landing at this floor's height can be entered.
			var closed := head if storey==flight.low else flight.foot
			rails.append(barrier(closed-side,closed+side,body+.1))
			if storey==0:
				var entry := flight.foot if storey==flight.low else head
				entrances.append(barrier(entry-side,entry+side,body+.1))

static func barrier(a: Vector2,b: Vector2,radius: float) -> AABB:
	return AABB(Vector3(a.x,a.y,radius),Vector3(b.x,b.y,0))

func flight_at(p: Vector2,storey: int) -> Flight:
	for flight in stairs:
		if flight.contains(p,storey):
			return flight
	return null

func height(p: Vector2,storey: int) -> float:
	var flight := flight_at(p,storey)
	if flight:
		return base+rise*(flight.low+flight.distance_along(p))
	return base+rise*storey

func level_at(p: Vector2,storey: int) -> int:
	var flight := flight_at(p,storey)
	if flight:
		return flight.low+int(flight.distance_along(p)>=.5)
	return storey

func clear(p: Vector2,storey: int) -> bool:
	if not walls.has(storey) or level_at(p,storey)!=storey:
		return false
	for s: AABB in walls[storey]:
		var a := Vector2(s.position.x,s.position.y)
		var b := Vector2(s.size.x,s.size.y)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<s.position.z-.001:
			return false
	return true
