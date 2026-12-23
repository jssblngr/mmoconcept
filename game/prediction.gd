extends RefCounted

const DT := 1.0/60
var neighbors := []
var sequence := 0
var history := []
var last_tick := -1
var offset := Vector2.ZERO
var correction := 0.0

static func pose(p,row):
	p.facing = row[2]
	p.health = row[3]
	p.balance = row[4]
	p.cooldown = row[5]
	p.swing_direction = row[6]
	p.flash = row[7]
	p.exhausted = row[8]
	if row.size()>=21:
		p.spirit = row[14]
		p.vitality = row[17]
		p.fall = int(row[19])
		p.mending = row[20]

func move(f,heading: Vector2,active: bool):
	if f.player.health<=0:
		return
	var origin: Vector2 = f.motion.point
	f._move(heading,active,DT)
	var near := []
	for row in neighbors:
		if f.motion.map.connected(f.motion.point,f.motion.storey,row[0],row[26]):
			near.append(row[0])
	f.motion.block(origin,near)
	f.contact(f.orient(heading,active),DT,false,f.roster.list)
	f.motion.block(origin,near)

func predict(f,heading: Vector2,active: bool):
	sequence += 1
	history.append([sequence,heading,active])
	if history.size()>60:
		history.pop_front()
	move(f,heading,active)
	offset = offset.move_toward(Vector2.ZERO,minf(.075,offset.length()*.22))

func accept(f,frame,who) -> bool:
	if frame[0]<=last_tick or not frame[1].has(who):
		return false
	neighbors.clear()
	for name_tag in frame[1]:
		if name_tag!=who:
			neighbors.append(frame[1][name_tag])
	var row = frame[1][who]
	var before: Vector2 = f.motion.point
	var previous_level: int = f.motion.storey
	var present: PackedByteArray = frame[5] if frame.size()>5 else PackedByteArray()
	# Only those sent are looked at. The rest are far beyond reach and view:
	# hidden, and absent for prediction.
	var shown: Array = frame[10] if frame.size()>10 else range(f.actors.size()).filter(func(i): return present.is_empty() or present[i])
	if last_tick<0:
		f.roster.list.assign(f.actors)
	for s in f.roster.list:
		s.hidden = true
		s.health = 0
	f.roster.list.clear()
	for i in shown:
		var s = f.actors[i]
		s.hidden = false
		s.read_from(frame[2],i*s.WIDTH)
		f.roster.list.append(s)
	pose(f.player,row)
	f.motion.point = row[0]
	f.motion.storey = row[26]
	f.motion.velocity = row[1]
	f.engaged = f.actors[row[12]] if row[12]>=0 else null
	while history and history[0][0]<=row[11]:
		history.pop_front()
	for input in history:
		move(f,input[1],input[2])
	f.player.exhausted = row[8]
	correction = before.distance_to(f.motion.point)
	if previous_level!=f.motion.storey or last_tick<0 or correction>2.5 or f.player.health<=0:
		offset = Vector2.ZERO
	else:
		offset = (offset+before-f.motion.point).limit_length(2.5)
	last_tick = frame[0]
	return true
