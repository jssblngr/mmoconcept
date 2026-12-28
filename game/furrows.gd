extends RefCounted

# What a body leaves in the needles where it is dragged (dragged.gd): a line that shows a
# friend the way and is gone after some minutes. The server keeps them, or solo play. A
# client is told only of what could be seen from where it stands. They are not saved.

const Shun = preload("res://shun.gd")
const LASTS := 240.0         # seconds
const STRIDE := .6           # metres from one point to the next
const SEES := 44.0           # by day
const MOST := 12             # in the world; the oldest go first
const LONG := 240            # points to one

class Line:
	var who
	var points: Array[Vector3] = []       # east, north, and when

var lines: Array[Line] = []

func press(who,p: Vector2,now: float):
	var line: Line = null
	for l in lines:
		if l.who==who:
			line = l
	# Taken up again somewhere else: another one.
	if line and line.points and Vector2(line.points[-1].x,line.points[-1].y).distance_to(p)>STRIDE*4:
		line.who = null
		line = null
	if line==null:
		line = Line.new()
		line.who = who
		lines.append(line)
		if lines.size()>MOST:
			lines.pop_front()
	if line.points.is_empty() or Vector2(line.points[-1].x,line.points[-1].y).distance_to(p)>=STRIDE:
		line.points.append(Vector3(p.x,p.y,now))
		if line.points.size()>LONG:
			line.points.pop_front()

func tidy(now: float):
	for l in lines.duplicate():
		while l.points and now-l.points[0].z>LASTS:
			l.points.pop_front()
		if l.points.is_empty():
			lines.erase(l)

# What shows from p, in unbroken pieces: [[east, north, how old from 0 to 1], ...].
func about(p: Vector2,now: float,sight: Shun.Sight) -> Array:
	var out := []
	for l in lines:
		var piece := []
		for q in l.points:
			var at := Vector2(q.x,q.y)
			if at.distance_to(p)<=SEES and (not sight.night or in_light(at,p,sight)):
				piece.append(Vector3(q.x,q.y,clampf((now-q.z)/LASTS,0,1)))
			else:
				if piece.size()>1:
					out.append(piece)
				piece = []
		if piece.size()>1:
			out.append(piece)
	return out

static func in_light(at: Vector2,p: Vector2,sight: Shun.Sight) -> bool:
	return at.distance_to(p)<=maxf(Shun.DARK_SIGHT,Shun.MOONSIGHT*sight.moon) or sight.fires.any(func(f): return f[0].distance_to(at)<Shun.PALE*f[3])

# u8 pieces, then for each: u8 points, f32 east and north of the first, and for each
# further one i8 east and north from the one before in GRAIN, u8 its age.
const GRAIN := .02
static func pack(pieces: Array) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	pieces = pieces.slice(0,MOST)
	s.put_u8(pieces.size())
	for piece: Array in pieces:
		piece = piece.slice(-255)
		s.put_u8(piece.size())
		var at := Vector2(piece[0].x,piece[0].y)
		s.put_float(at.x)
		s.put_float(at.y)
		s.put_u8(roundi(piece[0].z*255))
		for k in range(1,piece.size()):
			var x := clampi(roundi((piece[k].x-at.x)/GRAIN),-127,127)
			var y := clampi(roundi((piece[k].y-at.y)/GRAIN),-127,127)
			at += Vector2(x,y)*GRAIN
			s.put_8(x)
			s.put_8(y)
			s.put_u8(roundi(piece[k].z*255))
	return s.data_array

static func unpack(bytes: PackedByteArray) -> Array:
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	var out := []
	for i in s.get_u8():
		var n := s.get_u8()
		var at := Vector2(s.get_float(),s.get_float())
		var piece := [Vector3(at.x,at.y,s.get_u8()/255.0)]
		for k in n-1:
			at += Vector2(s.get_8(),s.get_8())*GRAIN
			piece.append(Vector3(at.x,at.y,s.get_u8()/255.0))
		out.append(piece)
	return out
