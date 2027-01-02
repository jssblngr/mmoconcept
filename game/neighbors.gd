extends Node3D
const Reading = preload("res://reading.gd")
const Residents = preload("res://residents.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Kit = preload("res://kit.gd")
const Headgear = preload("res://headgear.gd")
const Garb = preload("res://garb.gd")
const Carriage = preload("res://carriage.gd")
const Haul = preload("res://haul.gd")
var sella_glow := 0.0
var dark := 0.0         # coast.gd: 0 by day, 1 at night
var actors := {}
var state = preload("res://player.gd").new()
var clock := 0.0
var beat := 0
var ground
var sea             # sea.gd, for a float on the water. Null in previews

# Where each is drawn, following where they are (folk.gd or the server).
var drawn := {}
var last := {}      # the place last heard of, and how long ago
var since := {}
var walked := {}    # ground covered and time passed since their last pose
var owed := {}
var few := []       # who they are just now
var carts := {}     # id -> carriage.gd, for whoever drives one
var day := 0.0      # the world's (coast.gd), which says who is aboard
const Folk = preload("res://folk.gd")
const Angler = preload("res://angler.gd")
const Settled = preload("res://settled.gd")
const SIGHT := 30.0
const UPWARD := .55     # how far back a head goes to look at the sky
const FACING := 3.4     # a resident standing still turns to you this near
const LIVE := 11.0      # and this near, the capes and hair of the nearest few are worked out
const FEW := 4

# Who it is, before the actor joins the tree.
static func likeness(actor,id: String):
	actor.play(Residents.PEOPLE[id].look)

# How a resident looks, here and in the conversation window alike. The actor
# must already be in the tree.
static func figure(actor,id: String):
	var person: Dictionary = Residents.PEOPLE[id]
	var wears: Dictionary = person.get("wears",{})
	actor.dress("",wears.get("Head",""),wears.get("Shirt","npc"),wears.get("Pants",""),wears.get("Boots",""))
	if person.get("kit",""):
		Kit.equip(actor,person.kit)
	actor.scale = person.size
	if id=="unweaver":
		head_mirror(actor)

# A surgeon's mirror on a brass band, polished with great care and worn at
# the wrong angle.
static func head_mirror(actor):
	var rig: Skeleton3D = actor.skeleton
	var skull := Headgear.skull(actor.body,actor.guise[0])
	var brow := BoneAttachment3D.new()
	rig.add_child(brow)
	brow.bone_name = "Head"
	# Everything below is where it lies on the resting head.
	var seat := Node3D.new()
	brow.add_child(seat)
	seat.transform = rig.get_bone_global_rest(rig.find_bone("Head")).affine_inverse()*Transform3D(Basis(Vector3.RIGHT,.16),Vector3(skull[0],skull[1]-.052,skull[2]))
	var band := TorusMesh.new()
	band.inner_radius = .97
	band.outer_radius = 1.05
	band.rings = 32
	band.ring_segments = 6
	actor.ornament(band,Vector3.ZERO,Vector3(skull[3]+.022,.16,skull[4]+.024),"6b4a2c",seat)
	# Faces look along -Z.
	for part in [[.026,.008,"e6edee",-.007],[.031,.006,"b08a45",-.002]]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = part[1]
		actor.ornament(disc,Vector3(.024,.016,-skull[4]-.030+part[3]),Vector3.ONE,part[2],seat).rotation = Vector3(-1.40,0,.20)

# Nobody has a figure until a traveller comes near, so that a world of thousands costs no
# more than the few dozen who are about (tests/crowd.gd). First their files are read, on
# the other core. Then they are put together out of sight, a part at a time, in frames with
# time for it, and long before they can be seen.
const READ := 80.0       # metres
const MAKE := 60.0
const GONE := 100.0      # and here they are put away again
const LATE := 32.0       # somebody this near can't wait for a quiet frame. That is after a jump,
const RUSH := 8000       # and may cost this many microseconds of a frame until everybody is there
const GLANCE := 15       # frames between two looks round
var stream               # world/stream.gd, or null where there are no tiles
var _at := Vector2.INF   # where the traveller is
var _looked := Vector2.INF
var _glance := 0
var _unread := []        # whose files are still to be asked for, and
var _wanted := []        # who is to be made, the nearest first
var _asked := {}         # id -> files being read
var _kept := {}          # id -> what was read, for as long as they have a figure
var _half := {}          # id -> a figure not finished yet

# visuals is false on the server, where residents are pure data. Whoever
# stands in the way is in motion.bodies, never in the land's collision.
func populate(land,visuals:=true):
	set_process(visuals)
	if visuals:
		ground = land
		process_priority = 5          # after the tiles have had their turn in a frame

func _process(_dt: float):
	if not _at.is_finite():
		return
	_glance -= 1
	if _glance<=0 or _at.distance_squared_to(_looked)>9.0:
		look_round()
	if _unread and not (stream and stream.busy()):
		ask(_unread.pop_front())
	var began := Time.get_ticks_usec()
	while _wanted:
		var id := ""
		for other in _wanted.slice(0,4):
			if is_read(other):
				id = other
				break
		if id=="":
			return
		var late: bool = is_late(id)
		if not late and stream and stream.busy():
			return
		more(id)
		if not late or Time.get_ticks_usec()-began>RUSH:
			return

func is_late(id: String) -> bool:
	var place: Vector2 = Residents.PEOPLE[id].place
	return _at.distance_to(place)<LATE and not (stream and stream.hides(place))

# Who is about, and who no longer is.
func look_round():
	_glance = GLANCE
	_looked = _at
	var far := {}
	var places := [_at]
	if stream and stream.map:
		places += stream.map.beyond_seams(_at,LATE)
	for there in places:
		for id in Residents.near(there,READ):
			far[id] = minf(far.get(id,INF),there.distance_to(Residents.PEOPLE[id].place))
	_wanted = far.keys().filter(func(id): return not actors.has(id))
	# Whoever is begun is finished first.
	_wanted.sort_custom(func(a,b): return far[a]-(READ if _half.has(a) else 0.0)<far[b]-(READ if _half.has(b) else 0.0))
	_unread = _wanted.filter(func(id): return not _asked.has(id) and not _kept.has(id))
	_wanted = _wanted.filter(func(id): return far[id]<MAKE or _half.has(id))
	for id in actors.keys()+_half.keys()+_asked.keys():
		if not far.has(id) and _at.distance_to(Residents.PEOPLE[id].place)>GONE:
			put_away(id)

# Whether files are read on another thread. Without a screen they aren't: Godot's stand-in
# for the renderer breaks when two threads make meshes at once. The real one doesn't.
var apart := DisplayServer.get_name()!="headless"

func ask(id: String):
	if _asked.has(id) or _kept.has(id):
		return
	_asked[id] = Garb.files(Residents.PEOPLE[id].look)
	if Residents.PEOPLE[id].drives:
		_asked[id].append_array(Carriage.files())
	if apart:
		for path in _asked[id]:
			Reading.ask(path)

func is_read(id: String) -> bool:
	return _kept.has(id) or _asked.has(id) and (not apart or _asked[id].all(func(path): return Reading.is_read(path)))

# One more part of somebody: the body, then how they look, then what they hold.
func more(id: String):
	if not _half.has(id):
		if not _kept.has(id):
			ask(id)
			_kept[id] = _asked[id].map(func(path): return Reading.take(path) if apart else load(path))
			_asked.erase(id)
		var body := Traveler.new()
		likeness(body,id)
		body.bare = true
		body.visible = false
		add_child(body)
		_half[id] = body
		return
	var actor = _half[id]
	if actor.bare:
		actor.bare = false
		actor.colour_in()
		return
	var p: Vector2 = Residents.PEOPLE[id].place
	if Residents.PEOPLE[id].drives and not carts.has(id):
		var cart := Carriage.new()
		cart.visible = false
		add_child(cart)
		cart.build()
		cart.hitch(p,Residents.PEOPLE[id].heading,Residents.PEOPLE[id].fallen)
		carts[id] = cart
		return
	_half.erase(id)
	_wanted.erase(id)
	figure(actor,id)
	actor.position = ground.at(p.x,p.y)
	actor.rotation.y = PI
	actor.time = p.x
	actors[id] = actor
	drawn[id] = p
	last[id] = p
	since[id] = 0.0
	walked[id] = Vector2.ZERO
	owed[id] = 0.0

# Their figure now, whatever it costs.
func somebody(id: String):
	while not actors.has(id):
		more(id)
	return actors[id]

# Everybody who can be seen from here, one after another, for behind the loading screen
# (splash.gd).
func missing(p: Vector2) -> Array:
	return Residents.near(p,LATE).filter(func(id): return not actors.has(id))

# All of them at once, for tests and pictures.
func everybody(p: Vector2):
	for id in missing(p):
		somebody(id)

func put_away(id: String):
	for path in _asked.get(id,[]) if apart else []:
		# Not while it is still being read, or this would wait for it.
		if not Reading.is_read(path):
			return
	for path in _asked.get(id,[]) if apart else []:
		Reading.take(path)
	_asked.erase(id)
	var actor = actors.get(id,_half.get(id))
	if actor:
		actor.queue_free()
	if carts.has(id):
		carts[id].queue_free()
		carts.erase(id)
	_kept.erase(id)
	for list in [actors,_half,drawn,last,since,walked,owed]:
		list.erase(id)
	few.erase(id)

func _exit_tree():
	for id in _asked if apart else {}:
		for path in _asked[id]:
			Reading.take(path)
	_asked.clear()

# Somebody asleep doesn't turn round for anybody.
static func sits_asleep(person: Dictionary) -> bool:
	return person.get("seated",false) and not person.naps.is_empty()

# His coach, behind where he is drawn.
func drawn_by(cart,id: String,jumped: bool,dt: float):
	var person: Dictionary = Residents.PEOPLE[id]
	if jumped:
		cart.hitch(drawn[id],person.heading,person.fallen)
	if jumped or beat%30==0:
		cart.s = Haul.nearest(person.place)
		cart.out = person.heading.dot(Haul.ahead(cart.s,true))>0
	cart.visible = true
	cart.follow(ground,drawn[id],person.heading,person.walking,person.fallen,dt)
	cart.seats(cart.s,cart.out,day,dt)
	if jumped:
		cart.reset_physics_interpolation()

# Called every step. Walkers are posed every other step and the rest every
# third, which reads the same and costs half as much.
func animate(point: Vector2,dt: float,tiles: Node=null):
	_at = point
	stream = tiles
	clock += dt
	beat += 1
	if beat%12==1:
		var near := actors.keys().filter(func(id): return point.distance_squared_to(drawn[id])<LIVE*LIVE)
		near.sort_custom(func(a,b): return point.distance_squared_to(drawn[a])<point.distance_squared_to(drawn[b]))
		few = near.slice(0,FEW)
	for id in actors:
		var actor = actors[id]
		var person: Dictionary = Residents.PEOPLE[id]
		var place: Vector2 = person.place
		if place!=last[id]:
			last[id] = place
			since[id] = 0.0
		else:
			since[id] += dt
		if point.distance_to(place)>=SIGHT or stream and stream.hides(place) or person.perch>2 and preload("res://world/pieces/overdue.gd").lifted:
			if actor.visible:
				actor.visible = false
				if carts.has(id):
					carts[id].visible = false
			drawn[id] = place
			walked[id] = Vector2.ZERO
			owed[id] = 0.0
			continue
		# Places arrive twenty times a second online. Carry a walker on
		# between them, and ease toward the truth.
		var aim := place
		if person.walking:
			aim += person.heading*(Haul.PLAN.pace if carts.has(id) else Folk.PACE)*minf(since[id],.15)
		var before: Vector2 = drawn[id]
		var jumped: bool = not actor.visible or before.distance_squared_to(aim)>9.0
		drawn[id] = aim if jumped else before.lerp(aim,1.0-exp(-dt*12.0))
		if not jumped and not person.walking and drawn[id].distance_squared_to(aim)<.0001:
			drawn[id] = aim
		if jumped or drawn[id]!=before:
			# Off the box, the bench or the roof they are as tall as anybody.
			var up: float = person.perch*clampf(1.4-drawn[id].distance_to(person.home)*2.0,0.0,1.0) if person.perch else 0.0
			actor.position = ground.at(drawn[id].x,drawn[id].y)+Vector3.UP*up
		if not jumped:
			walked[id] += drawn[id]-before
		actor.visible = true
		if carts.has(id):
			drawn_by(carts[id],id,jumped,dt)
		owed[id] += dt
		var stride: float = walked[id].length()
		if (beat+hash(id))%(2 if stride>.0001 else 3)!=0 and not jumped and not person.shivers:
			continue
		var distance := point.distance_to(drawn[id])
		var angle := -atan2(person.heading.x,person.heading.y)
		var still: bool = not person.walking and stride<.004
		var manner: Dictionary = Folk.manner(place) if still else {}
		var fishes: bool = manner.get("manner","")=="line" and actor.painted
		var settled: bool = manner.get("manner","") in Settled.KINDS and actor.painted
		if fishes or settled or manner.get("manner","")=="still":
			# They stay as they are, whoever comes, and only turn their heads, if that.
			var out: Vector2 = manner.at.direction_to(manner.face)
			angle = -atan2(out.x,out.y)
		elif sits_asleep(person):
			pass
		elif still:
			var look: Vector2 = drawn[id].direction_to(point)
			if person.sits:
				# By the fire they turn their head to you, not all of themselves.
				if actor.acting:
					actor.acting.gaze = ground.at(point.x,point.y)+Vector3.UP*1.5 if distance<FACING else null
			else:
				angle = angle if carts.has(id) else -atan2(look.x,look.y) if distance<FACING and not person.apart else angle+sin(clock*.68+id.hash()%64)*.3
		actor.rotation.y = angle if jumped else lerp_angle(actor.rotation.y,angle,1.0-exp(-owed[id]*(5.5 if still else 9.0)))
		var sits: bool = person.get("seated",false)
		if fishes and not actor.acting:
			Angler.new().begin(actor,manner.face,sea)
		elif settled:
			Settled.begin(actor,manner.manner,jumped)
			actor.acting.gaze = ground.at(point.x,point.y)+Vector3.UP*1.5 if distance<FACING else null
		elif sits and not actor.acting and actor.painted:
			var seat = preload("res://sitting.gd").new()
			seat.asleep = not person.naps.is_empty()
			seat.begin(actor)
			if person.sits:
				actor.acting.settled()
		elif carts.has(id):
			var driver = carts[id].driver
			actor.acting = driver
			driver.pulls = move_toward(driver.pulls,1.0 if person.walking else 0.0,owed[id]*2.0)
			driver.hold = 0.0 if person.fallen else move_toward(driver.hold,1.0 if carts[id].back<.12 and actor.fallen<=0 else 0.0,owed[id]*1.5)
			driver.gaze = ground.at(point.x,point.y)+Vector3.UP*1.5 if distance<Haul.TURNS and not person.fallen else null
			if not person.fallen and actor.fallen>0:
				# Back up the way he went down.
				actor.fallen = maxf(0.0,actor.fallen-owed[id]*.8)
		elif not sits and not fishes and actor.acting:
			actor.acting.rise()
		if fishes:
			actor.acting.gaze = Vector3(point.x,actor.position.y+1.5,-point.y) if distance<FACING else null
		state.mending = sella_glow if id=="care" else 1.0 if person.get("mending",false) else 0.0
		state.health = 0.0 if person.fallen else state.vitality
		if person.fallen and jumped:
			actor.fallen = 1.0
		actor.distant = id not in few
		if person.shivers and actor.acting:
			actor.acting.shiver = lerpf(.6,1.0,dark)
		actor.pose(walked[id],owed[id],state,false)
		if still and not actor.acting:
			var rig: Skeleton3D = actor.skeleton
			var bone := rig.find_bone("Head")
			var nod := .13*sin(clock*4) if distance<3 and not person.apart else .06*cos(clock+id.hash()%64)
			if manner.get("manner","")=="up":
				nod += UPWARD
			rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone)*Quaternion(Vector3.RIGHT,nod))
		walked[id] = Vector2.ZERO
		owed[id] = 0.0
		if jumped:
			actor.reset_physics_interpolation()
