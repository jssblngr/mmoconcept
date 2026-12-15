extends RefCounted

const DT := 1.0/60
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

func move(f,heading: Vector2,active: bool):
	if f.player.health<=0:
		return
	f._move(heading,active,DT)
	f.contact(heading if active else f.motion.velocity,DT)

func predict(f,heading: Vector2,active: bool):
	sequence += 1
	history.append([sequence,heading,active])
	if history.size()>60:
		history.pop_front()
	move(f,heading,active)
	offset *= .78

func accept(f,frame,who) -> bool:
	if frame[0]<=last_tick or not frame[1].has(who):
		return false
	var row = frame[1][who]
	var before: Vector2 = f.motion.point
	for i in f.actors.size():
		var s = f.actors[i]
		var data = frame[2][i]
		s.point = data[0]
		s.facing = data[1]
		s.health = data[2]
		s.alert = data[3]
		s.flash = data[4]
		s.lunge = data[5]
		s.dead_time = data[6]
	pose(f.player,row)
	f.motion.point = row[0]
	f.motion.velocity = row[1]
	f.engaged = f.actors[row[12]] if row[12]>=0 else null
	while history and history[0][0]<=row[11]:
		history.pop_front()
	for input in history:
		move(f,input[1],input[2])
	f.player.exhausted = row[8]
	correction = before.distance_to(f.motion.point)
	if last_tick<0 or correction>1.5 or f.player.health<=0:
		offset = Vector2.ZERO
	else:
		offset = (offset+before-f.motion.point).limit_length(.7)
	last_tick = frame[0]
	return true
