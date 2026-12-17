@tool
extends RefCounted

# Footprint circles taken from the base of a model, so a dropped prop blocks
# movement without anyone drawing collision. Circles are (x, z, radius) in
# metres in the prop's own space, without the traveller's body radius.
#
# The bottom slice of the model (12% of its height, 0.1 to 0.5 m) is drawn
# onto a 25 cm grid, holes are filled, and each separate patch becomes one
# circle, or a row of circles when it is long (a wall, a log). An arch gets
# one circle per pillar and an open middle.

const GRID := .25
static var _cache := {}

# Node3D transform of node relative to root, without needing the scene tree.
static func relative(node: Node,root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n and n!=root:
		if n is Node3D:
			t = n.transform*t
		n = n.get_parent()
	return t

static func meshes(root: Node) -> Array:
	var found := []
	for m in root.find_children("*","MeshInstance3D",true,false):
		if m.mesh and not String(m.name).begins_with("_"):
			found.append([m.mesh,relative(m,root)])
	for m in root.find_children("*","MultiMeshInstance3D",true,false):
		if m.multimesh and m.multimesh.mesh:
			var base := relative(m,root)
			for i in m.multimesh.instance_count:
				found.append([m.multimesh.mesh,base*m.multimesh.get_instance_transform(i)])
	return found

static func triangles(root: Node) -> int:
	var total := 0
	for entry in meshes(root):
		var mesh: Mesh = entry[0]
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var index = arrays[Mesh.ARRAY_INDEX]
			total += (index.size() if index else arrays[Mesh.ARRAY_VERTEX].size())/3
	return total

static func cached(path: String,root: Node) -> Array:
	if path and _cache.has(path):
		return _cache[path]
	var circles := footprint(root)
	if path:
		_cache[path] = circles
	return circles

static func footprint(root: Node) -> Array:
	var tris := []
	var low := INF
	var high := -INF
	for entry in meshes(root):
		var mesh: Mesh = entry[0]
		var t: Transform3D = entry[1]
		for s in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var placed := PackedVector3Array()
			placed.resize(v.size())
			for k in v.size():
				placed[k] = t*v[k]
				low = minf(low,placed[k].y)
				high = maxf(high,placed[k].y)
			var index = arrays[Mesh.ARRAY_INDEX]
			if index:
				for k in range(0,index.size()-2,3):
					tris.append([placed[index[k]],placed[index[k+1]],placed[index[k+2]]])
			else:
				for k in range(0,placed.size()-2,3):
					tris.append([placed[k],placed[k+1],placed[k+2]])
	if tris.is_empty():
		return []
	var top := low+clampf((high-low)*.12,.1,.5)
	# Clip each triangle to the slice, keep it in plan (x, z).
	var shapes := []
	var lo := Vector2(INF,INF)
	var hi := Vector2(-INF,-INF)
	for tri in tris:
		if tri[0].y>top and tri[1].y>top and tri[2].y>top:
			continue
		var poly := clip(tri,top)
		if poly.size()<2:
			continue
		var plan := PackedVector2Array()
		for p in poly:
			plan.append(Vector2(p.x,p.z))
			lo = lo.min(Vector2(p.x,p.z))
			hi = hi.max(Vector2(p.x,p.z))
		shapes.append(plan)
	if shapes.is_empty():
		return []
	lo -= Vector2.ONE*GRID*2
	hi += Vector2.ONE*GRID*2
	var w := int(ceil((hi.x-lo.x)/GRID))+1
	var h := int(ceil((hi.y-lo.y)/GRID))+1
	var filled := PackedByteArray()
	filled.resize(w*h)
	for plan in shapes:
		mark(plan,filled,w,h,lo)
	fill_holes(filled,w,h)
	var circles := []
	for patch in patches(filled,w,h):
		circles.append_array(fit(patch,lo))
	return circles

# The part of a triangle at or below the slice top.
static func clip(tri: Array,top: float) -> Array:
	var out := []
	for k in 3:
		var a: Vector3 = tri[k]
		var b: Vector3 = tri[(k+1)%3]
		if a.y<=top:
			out.append(a)
		if (a.y<=top)!=(b.y<=top):
			out.append(a.lerp(b,(top-a.y)/(b.y-a.y)))
	return out

static func mark(plan: PackedVector2Array,filled: PackedByteArray,w: int,h: int,lo: Vector2):
	# Edges, so walls seen edge-on still count.
	for k in plan.size():
		var a := plan[k]
		var b := plan[(k+1)%plan.size()]
		var steps := int(ceil(a.distance_to(b)/(GRID*.5)))+1
		for s in steps+1:
			var p := a.lerp(b,float(s)/steps)
			var c := Vector2i(floori((p.x-lo.x)/GRID),floori((p.y-lo.y)/GRID))
			if c.x>=0 and c.y>=0 and c.x<w and c.y<h:
				filled[c.y*w+c.x] = 1
	if plan.size()<3:
		return
	var box_lo := Vector2(INF,INF)
	var box_hi := Vector2(-INF,-INF)
	for p in plan:
		box_lo = box_lo.min(p)
		box_hi = box_hi.max(p)
	for y in range(maxi(0,floori((box_lo.y-lo.y)/GRID)),mini(h,floori((box_hi.y-lo.y)/GRID)+1)):
		for x in range(maxi(0,floori((box_lo.x-lo.x)/GRID)),mini(w,floori((box_hi.x-lo.x)/GRID)+1)):
			if Geometry2D.is_point_in_polygon(lo+Vector2(x+.5,y+.5)*GRID,plan):
				filled[y*w+x] = 1

# Anything not reachable from the outside is inside the model.
static func fill_holes(filled: PackedByteArray,w: int,h: int):
	var outside := PackedByteArray()
	outside.resize(w*h)
	var queue := [0]
	outside[0] = 1
	while queue:
		var k: int = queue.pop_back()
		var x := k%w
		var y := k/w
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var nx: int = x+d.x
			var ny: int = y+d.y
			if nx<0 or ny<0 or nx>=w or ny>=h:
				continue
			var n := ny*w+nx
			if not outside[n] and not filled[n]:
				outside[n] = 1
				queue.append(n)
	for k in w*h:
		if not outside[k]:
			filled[k] = 1

static func patches(filled: PackedByteArray,w: int,h: int) -> Array:
	var seen := PackedByteArray()
	seen.resize(w*h)
	var out := []
	for start in w*h:
		if not filled[start] or seen[start]:
			continue
		var cells := []
		var queue := [start]
		seen[start] = 1
		while queue:
			var k: int = queue.pop_back()
			cells.append(Vector2i(k%w,k/w))
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var nx: int = k%w+d.x
				var ny: int = k/w+d.y
				if nx<0 or ny<0 or nx>=w or ny>=h:
					continue
				var n := ny*w+nx
				if filled[n] and not seen[n]:
					seen[n] = 1
					queue.append(n)
		out.append(cells)
	return out

# One circle for a roundish patch, a row for a long one.
static func fit(cells: Array,lo: Vector2) -> Array:
	var points := PackedVector2Array()
	var centre := Vector2.ZERO
	for c in cells:
		var p := lo+(Vector2(c)+Vector2(.5,.5))*GRID
		points.append(p)
		centre += p
	centre /= points.size()
	var xx := 0.0
	var xy := 0.0
	var yy := 0.0
	for p in points:
		var d := p-centre
		xx += d.x*d.x
		xy += d.x*d.y
		yy += d.y*d.y
	var angle := .5*atan2(2*xy,xx-yy)
	var axis := Vector2.from_angle(angle)
	var side := axis.orthogonal()
	var t_lo := INF
	var t_hi := -INF
	var s_lo := INF
	var s_hi := -INF
	for p in points:
		var d := p-centre
		t_lo = minf(t_lo,d.dot(axis))
		t_hi = maxf(t_hi,d.dot(axis))
		s_lo = minf(s_lo,d.dot(side))
		s_hi = maxf(s_hi,d.dot(side))
	var length := t_hi-t_lo+GRID
	var width := s_hi-s_lo+GRID
	if length<=width*1.6:
		var reach := 0.0
		for p in points:
			reach = maxf(reach,p.distance_to(centre))
		return [round_circle(centre,(reach+GRID*.5)*.92)]
	var middle := centre+side*(s_lo+s_hi)*.5
	var radius := width*.5
	var first := t_lo-GRID*.5+radius
	var last := t_hi+GRID*.5-radius
	var count := int(ceil((last-first)/(width*.75)))+1
	var out := []
	for k in count:
		var t := lerpf(first,last,float(k)/(count-1))
		out.append(round_circle(middle+axis*t,radius))
	return out

static func round_circle(p: Vector2,r: float) -> Vector3:
	return Vector3(snappedf(p.x,.01),snappedf(p.y,.01),snappedf(maxf(r,.1),.01))
