extends RefCounted

# What works put in the way of walking: a standing tree, a log. A shape that
# changes takes hold on a tick told NOTICE beforehand. A client replays each of
# its own steps on the tick the server will take it (prediction.gd), so both
# walk round the same log from the same step on and nobody is snapped back.
# The server and solo play keep one of these in hands.gd, a client one in its
# prediction, filled from S_WORK.

const Motion = preload("res://motion.gd")
const NOTICE := 30           # ticks: longer than a slow connection there and back

var shapes := {}             # work -> [[from tick, circles], ...], oldest first
var _grids := {}             # how many changes have taken hold -> circles by cell
var _edges := []             # the ticks something changes on, in order

# Circles travel in whole centimetres from their work, so both sides hold the
# very same ones.
static func snapped_to(circles: Array,at: Vector2) -> Array:
	var out := []
	for o: Vector3 in circles:
		# The same sum as protocol.gd decode_work, to the last bit.
		out.append(Vector3(at.x+roundi((o.x-at.x)*100)*.01,at.y+roundi((o.y-at.y)*100)*.01,roundi(o.z*100)*.01))
	return out

func lay(id,circles: Array,from: int):
	var list: Array = shapes.get(id,[[0,[]]]).filter(func(s): return s[0]<from)
	list.append([from,circles])
	learn(id,list)

# The whole of what is known about one work, as S_WORK carries it.
func learn(id,list: Array):
	if shapes.get(id)!=list:
		shapes[id] = list
		_stale()

func forget(id):
	if shapes.erase(id):
		_stale()

# What will stand once every change told so far has taken hold.
func coming(id) -> Array:
	return shapes[id][-1][1] if shapes.has(id) else []

# Drop shapes no client can still be replaying steps round.
func prune(tick: int):
	for id in shapes:
		var list: Array = shapes[id]
		while list.size()>1 and list[1][0]<=tick-NOTICE:
			list = list.slice(1)
		if list.size()!=shapes[id].size():
			shapes[id] = list
			_stale()

func _stale():
	_grids.clear()
	_edges.clear()
	for list in shapes.values():
		for s in list.slice(1):
			if s[0] not in _edges:
				_edges.append(s[0])
	_edges.sort()

# The circles in the way on this tick, by cell, for motion.gd made.
func on(tick: int) -> Dictionary:
	var past := 0
	for edge in _edges:
		if edge<=tick:
			past += 1
	if not _grids.has(past):
		_grids[past] = _grid(tick)
	return _grids[past]

func _grid(tick: int) -> Dictionary:
	var out := {}
	for list in shapes.values():
		var now: Array = list[0][1]
		for s in list:
			if s[0]<=tick:
				now = s[1]
		for o in now:
			Motion.index_into(o,out)
	return out
