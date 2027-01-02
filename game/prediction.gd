extends RefCounted

const DT := 1.0/60
var neighbors := []
var sequence := 0
var history := []
var last_tick := -1
var offset := Vector2.ZERO
var correction := 0.0
# What works put in the way, and what drags this traveller (S_WORK).
var solids := preload("res://making/solids.gd").new()
var tow := Vector2.ZERO
var heard := {}      # work -> the tick it was last told of
# The light this traveller is while they lie somewhere (wisp.gd), or null, and
# all it knows of where they have walked: what the server has told of lately.
const Wisp = preload("res://wisp.gd")
const Weapons = preload("res://weapons.gd")
const Tools = preload("res://tools.gd")
const Care = preload("res://care.gd")
var light
const FORGET := 90   # ticks without a word, and it is out of sight

# Whose own moonlight falls where, as far as one is told (lagoon.gd): a step that
# only holds in somebody else's light has to be foreseen too. Whoever has it walks
# on meanwhile, so it is reckoned with where they will be by then.
var told := 0                # on which tick that was
var bearing := []            # [where, how fast, how far] when last told
func shine(motion,rows: Dictionary,who):
	motion.lit = 0.0
	motion.map.bearers.clear()
	bearing.clear()
	for name_tag in rows:
		var row: Array = rows[name_tag]
		if row.size()>36 and row[36].size()>2 and row[36][2]:
			if name_tag==who:
				motion.lit = row[36][1]
			elif row[26]==0:
				bearing.append([row[0],row[1],row[36][1]])
				motion.map.bearers.append([row[0],row[36][1]])

# Whoever waves to somebody turns to them at once (feelings.gd), and not only when the
# server says so. Until it does, for so many ticks at most, that is the way they look.
const TURNING := 60
var turned := Vector2.ZERO
var turned_until := 0
func turn_to(p,way: Vector2):
	p.facing = way
	turned = way
	turned_until = last_tick+TURNING

static func pose(p,row):
	p.facing = row[2]
	p.health = row[3]
	p.balance = row[4]
	p.cooldown = row[5]
	p.swing_direction = row[6]
	p.flash = row[7]
	p.exhausted = row[8]
	if row.size()>=34:
		Weapons.show(p,Weapons.at(row[33]))
	if row.size()>=21:
		p.spirit = row[14]
		p.vitality = row[17]
		p.fall = int(row[19])
		p.mending = row[20]
	if row.size()>=38:
		p.giving = .24 if row[37]>0 else 0.0
		p.for_me = row[37]>1
		p.beats = row[38]
	if row.size()>40:
		p.ember = row[40]
	if row.size()>42:
		p.sheathed = row[42]
	if row.size()>46:
		p.tool = Tools.at(row[46])

# tick is the one on which the server will take this step. planted: aiming a
# bow or only turning on the spot (archery.gd), away from the cursor.
func move(f,heading: Vector2,active: bool,tick:=-1,planted:=false):
	if light:
		light.drift(f.motion.map,heading,active and not planted,DT)
		f.motion.point = light.point
		f.motion.velocity = light.velocity
		return
	if f.player.health<=0:
		return
	if planted:
		f.motion.velocity = Vector2.ZERO
		if not heading.is_zero_approx():
			f.player.facing = -heading.normalized()
		heading = Vector2.ZERO
		active = false
	if tick>=0:
		f.motion.made = solids.on(tick)
		# The server goes by where they stood before the step (world.gd lead).
		for i in bearing.size():
			f.motion.map.bearers[i][0] = bearing[i][0]+bearing[i][1]*DT*(tick-1-told)
	var origin: Vector2 = f.motion.point
	# Whoever is on their way to somebody hurt isn't held to what is in between (grip.gd).
	f.care.seeks = tends and active and heading.length()>=Care.LIGHT and hurt(f.motion,Care.SEEKS).size()>0
	f._move(heading,active,DT)
	f.motion.carry(tow*DT)
	var near := []
	for row in neighbors:
		if f.motion.map.connected(f.motion.point,f.motion.storey,row[0],row[26]):
			near.append(row[0])
	f.motion.block(origin,near)
	if f.unseen:
		return                   # nothing stands in their way, nor they in anybody's
	f.contact(f.orient(heading,active),DT,false,f.roster.list)
	f.motion.block(origin,near)

func predict(f,heading: Vector2,active: bool,planted:=false):
	sequence += 1
	history.append([sequence,heading,active,planted])
	if history.size()>60:
		history.pop_front()
	move(f,heading,active,last_tick+history.size(),planted)
	offset = offset.move_toward(Vector2.ZERO,minf(.075,offset.length()*.22))

# Where everybody within so many metres is whose wounds somebody here could see to.
var tends := false           # and whether they have what it takes
func hurt(motion,near: float) -> Array:
	return neighbors.filter(func(row): return row[3]<row[17] and motion.point.distance_to(row[0])<near and motion.map.connected(motion.point,motion.storey,row[0],row[26])).map(func(row): return row[0])

func accept(f,frame,who) -> bool:
	if frame[0]<=last_tick or not frame[1].has(who):
		return false
	neighbors.clear()
	for name_tag in frame[1]:
		# Lucids are no obstacle, except to a hand that would mend them (world.gd bodies).
		if name_tag!=who and not f.unseen and (not "~" in name_tag or frame[1][name_tag][3]<frame[1][name_tag][17] and frame[1][who][16]):
			neighbors.append(frame[1][name_tag])
	var row = frame[1][who]
	var before: Vector2 = f.motion.point
	var previous_level: int = f.motion.storey
	var present: PackedByteArray = frame[5] if frame.size()>5 else PackedByteArray()
	# Only those sent are looked at. The rest are far beyond reach and view:
	# hidden, and absent for prediction.
	var shown: Array = frame[11] if frame.size()>11 else range(f.actors.size()).filter(func(i): return present.is_empty() or present[i])
	if last_tick<0:
		f.roster.list.assign(f.actors)
	for s in f.roster.list:
		s.hidden = true
		s.health = 0
	f.roster.list.clear()
	for i in shown:
		var s = f.actors[i]
		s.hidden = false
		# Whatever is told of is awake here, and stands in the way.
		s.asleep = false
		s.read_from(frame[2],i*s.WIDTH)
		f.roster.list.append(s)
	pose(f.player,row)
	if turned!=Vector2.ZERO:
		if row[2].dot(turned)>.99 or frame[0]>turned_until:
			turned = Vector2.ZERO
		else:
			f.player.facing = turned
	if f.archery and row.size()>=33:
		f.archery.take_up(row[29])
		f.archery.arrows = row[31]
	f.motion.point = row[0]
	f.motion.storey = row[26]
	f.motion.velocity = row[1]
	shine(f.motion,frame[1],who)
	told = frame[0]
	f.engaged = f.actors[row[12]] if row[12]>=0 else null
	tends = row[16]
	var was = light
	var wisps: Dictionary = frame[14] if frame.size()>14 else {}
	if wisps.has("own"):
		if not light:
			light = Wisp.new(row[0],0,Wisp.Walks.new())
		light.home = wisps.own[0]
		light.level = wisps.own[1]
		Wisp.learn(light.walks,row[0],wisps.own[2])
		light.glows = wisps.own[3]
		light.walks.found = wisps.own[4]
		light.point = row[0]
		light.velocity = row[1]
	else:
		light = null
	while history and history[0][0]<=row[11]:
		history.pop_front()
	for i in history.size():
		move(f,history[i][1],history[i][2],frame[0]+1+i,history[i][3])
	f.player.exhausted = row[8]
	correction = before.distance_to(f.motion.point)
	if previous_level!=f.motion.storey or last_tick<0 or correction>2.5 or (f.player.health<=0 and not light) or was!=light:
		offset = Vector2.ZERO
	else:
		offset = (offset+before-f.motion.point).limit_length(2.5)
	last_tick = frame[0]
	return true

# A message about the works in sight (protocol.gd decode_work).
func learn(frame: Dictionary):
	tow = frame.tow
	for w in frame.works:
		solids.learn(w.place,w.shapes)
		heard[w.place] = frame.tick
	for place in heard.keys():
		if frame.tick-heard[place]>FORGET:
			heard.erase(place)
			solids.forget(place)
