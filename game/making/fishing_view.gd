extends "res://making/view.gd"

# How fishing looks and sounds (making/fishing.gd, docs/crafting/fishing.md).
# From this high up a real float is one pixel and a real line none, so rod,
# line, float and fish are all drawn larger than life, and what the water does
# round them carries most of the news: rings, a swirl, a wake, spray.
#
# When the float goes under, a ring stands round whoever's it is, on their own
# screen, and fills while the cursor is in it. While a fish pulls, an arrow stands
# beside them, the way to answer. Those round about see the fish dart that way.
#
# All marks on the water are one MultiMesh, all spray another, and all rods and
# lines one mesh built again each frame, and the ring and arrows another. No lights.

const Fishing = preload("res://making/fishing.gd")
const Fish = preload("res://making/fishing_fish.gd")
const Water = preload("res://making/water.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const SHADOW := 0
const RING := 1
const SWIRL := 2
const WAKE := 3
const FOAM := 4
const AIM := 5
const MARKS := 72
const DROPS := 90
const ROD := 3.0             # metres, tip to grip
const TIP := .62             # and how much of it a full load bends round
const PALE := Color(.90,.97,.95)
# What stands round whoever fishes, in units of a 22nd of the height of the screen, so
# that it is as large however near the camera is.
const ROUND := 1.4           # the ring. In it the cursor is on them, outside it is off some way
const OUT := 2.15            # where an arrow begins
const BEADS := 4.8
const SAID := 5.75
const WAIST := .9            # metres: the middle of the traveller, and of all that
const COATS := {             # back, side, belly, how deep, how long
	"chub":["6b5a35","b59a5c","e8dcc0",.27,1.0],
	"mackerel":["1f5668","5fa3b4","eef4f2",.19,1.0],
	"flounder":["6f5d3c","a08a63","cdbd96",.46,.9],
	"pollock":["4f4526","8c7a45","ddd2ac",.25,1.15],
	"trout":["47532b","8a8f49","e2a567",.23,1.0],
	"eel":["2f3026","56553f","a39c74",.09,1.5],
	"old":["3b3f33","6d6b52","cfc7a6",.33,1.1],
}

# The cap of the float says what is under it, to everybody near: bread, bait or a lure.
const CAPS := ["e2341d","3fae4a","a65cf0"]

class Rod:
	var node: Node3D         # in the fist: the handle
	var float_: Node3D
	var cap := 0             # which of CAPS it has
	var fish: Node3D
	var kind := -1
	var fine := false        # a better rod than the borrowed one
	var now := {}            # the line as last told
	var spot := Vector2.ZERO
	var way := Vector2.RIGHT
	var tension := 0.0       # how hard the rod is bent, 0 to 1
	var sink := 0.0
	var strain := 0.0
	var clock := 0.0         # seconds in this phase
	var dip := 9.0           # seconds since a nibble
	var good := 9.0          # and since a pull was answered, or missed
	var bad := 9.0
	var pull := 1            # the last way it pulled
	var tip := Vector3.ZERO
	var speed := 0.0         # metres a second, toward or away
	var spray := 0.0
	var wet := 0.0

var rods := {}               # slot -> Rod
var swimmers := {}           # id -> [spot, way, how plain to see, shape, size, rises]
var events := []             # [mark, spot, born, lasts, size, strength, seed]
var drops := []              # [from, velocity, born, lasts, size]
var marks: MultiMesh
var spray: MultiMesh
var threads: ImmediateMesh
var signs: ImmediateMesh     # the arrows, over everything
var label: Label3D
var clock := 0.0
var own := -1
var word := 0
var word_age := 0.0
var ring := 0.0              # how full the ring is, as the rules say
var bright := 1.0
var voices := {}
var hum: AudioStreamPlayer
var click: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var decks := []              # and the water they hide

func build():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for d in tuning.decks:
		decks.append(Fishing.shaded(Rect2(d[0],d[1],d[2]-d[0],d[3]-d[1])))
	var flat := QuadMesh.new()
	flat.orientation = PlaneMesh.FACE_Y
	flat.size = Vector2(2,2)
	marks = many(flat,MARKS)
	var look := ShaderMaterial.new()
	look.shader = preload("res://making/fishing_marks.gdshader")
	flat.material = look
	var bead := QuadMesh.new()
	bead.size = Vector2(1,1)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.vertex_color_use_as_albedo = true
	white.vertex_color_is_srgb = true
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	white.billboard_keep_scale = true
	bead.material = white
	spray = many(bead,DROPS)
	var string := MeshInstance3D.new()
	threads = ImmediateMesh.new()
	string.mesh = threads
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	string.custom_aabb = AABB(Vector3(-60,-10,-80),Vector3(120,30,160))
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	string.material_override = plain
	add_child(string)
	var over := MeshInstance3D.new()
	signs = ImmediateMesh.new()
	over.mesh = signs
	over.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	over.custom_aabb = string.custom_aabb
	var clear := plain.duplicate()
	clear.no_depth_test = true
	clear.render_priority = 3
	over.material_override = clear
	add_child(over)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.font_size = 44
	label.outline_size = 14
	label.outline_modulate = Color(.05,.09,.08,.85)
	label.render_priority = 4
	label.outline_render_priority = 3
	add_child(label)
	if Soundscape.audible():
		for id_ in ["cast","plop","dip","gulp","splash","heave","snap","slap"]:
			voices[id_] = load("res://audio/fishing/%s.ogg" % id_)
		hum = loop("hum")
		click = loop("reel")

func many(mesh: Mesh,count: int) -> MultiMesh:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	field.use_custom_data = true
	field.mesh = mesh
	field.instance_count = count
	field.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = field
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60,-10,-80),Vector3(120,30,160))
	add_child(node)
	return field

# ------------------------------------------------------------- the sounds

func loop(id_: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://audio/fishing/%s.ogg" % id_)
	player.stream.loop = true
	player.volume_db = -80
	add_child(player)
	return player

func sound(id_: String,at_: Vector2,db:=0.0,pitch:=1.0):
	if not voices.has(id_):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = voices[id_]
	player.volume_db = db
	player.pitch_scale = pitch*rng.randf_range(.94,1.06)
	player.unit_size = 14
	player.max_distance = 48
	player.finished.connect(player.queue_free)
	add_child(player)
	player.position = surface(at_)
	player.play()

# Hold a loop at a loudness, starting it only when it can be heard.
func hold(player: AudioStreamPlayer,loud: float,pitch: float):
	if not player:
		return
	if loud<.02:
		if player.playing:
			player.stop()
		return
	player.volume_db = linear_to_db(loud)
	player.pitch_scale = pitch
	if not player.playing:
		player.play()

# With a line in the water the cursor is measured from the traveller on the screen:
# in the ring it is on them, and outside only the way to it counts, or the arrow
# keys with a fish on.
func steer(heading: Vector2,offset: Vector2) -> Vector2:
	if own<0 or not rods.has(own) or rods[own].now.phase not in [Fishing.WAITING,Fishing.FIGHT]:
		return heading
	if rods[own].now.phase==Fishing.FIGHT:
		var keys := Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN)))
		if keys:
			return keys.normalized().rotated(turned()*TAU/Fishing.WAYS)
	var at_ := offset+get_viewport().get_visible_rect().size*.5
	if within(at_):
		return Vector2.ZERO
	var off: Vector2 = at_-middle()
	return Vector2(off.x,-off.y).normalized().rotated(turned()*TAU/Fishing.WAYS)

# How many eighths round the ground is turned on this screen. The ways a fish pulls lie in
# the world, where everybody sees it go, and the arrow stands at the nearest eighth here.
# The view can be turned 30 degrees, so the two are 15 apart at most.
func turned() -> int:
	return roundi(coast.turn()*Fishing.WAYS/360.0)

# The traveller on the screen, and whether the cursor is in the ring round them.
func middle() -> Vector2:
	return coast.camera.unproject_position(coast.hero.position+Vector3.UP*WAIST)

func within(cursor: Vector2) -> bool:
	var edge: Vector2 = coast.camera.unproject_position(coast.hero.position+Vector3.UP*WAIST+coast.camera.global_basis.x*ROUND*unit())
	return cursor.distance_to(middle())<=edge.distance_to(middle())

func unit() -> float:
	return coast.zoom/22.0

func biting() -> bool:
	return own>=0 and word==Fishing.BITE and rods.has(own) and rods[own].now.phase==Fishing.WAITING

func pointing() -> bool:
	return biting() or own>=0 and rods.has(own) and rods[own].now.phase==Fishing.FIGHT

# ------------------------------------------------------------- what is told

func surface(p: Vector2,up:=0.0) -> Vector3:
	return Vector3(p.x,coast.sea.height(p)+up,-p.y)-position

func event(what: int,p: Vector2,lasts: float,size: float,strength:=1.0,late:=0.0):
	events.append([what,p,clock+late,lasts,size,strength,rng.randf()])

func burst(p: Vector2,count: int,up: float,size:=.09,toward:=Vector2.ZERO):
	var from := surface(p)
	for i in count:
		var out := Vector2.from_angle(rng.randf()*TAU)*rng.randf()*up*.42+toward
		drops.append([from,Vector3(out.x,rng.randf_range(.45,1.0)*up,-out.y),clock+rng.randf()*.08,.35+up*.17,size*rng.randf_range(.6,1.3)])

func show_state(shown: Array,mine: Array,dt: float):
	clock += dt
	word_age += dt
	bright = lerpf(1.0,.42,coast.clock.dark(coast.clock.hour))
	var told := Fishing.read(shown,at)
	own = mine[0] if mine.size()>1 else -1
	if mine.size()>1 and mine[1]!=word:
		word = mine[1]
		word_age = 0
	elif mine.is_empty():
		word = 0
	ring = mine[2] if mine.size()>2 else 0.0
	var here := {}
	for line in told.lines:
		here[line.slot] = true
		if not rods.has(line.slot):
			rods[line.slot] = Rod.new()
			rods[line.slot].spot = line.spot
			rods[line.slot].now = line
		follow(rods[line.slot],line,dt)
	for slot in rods.keys():
		if not here.has(slot):
			drop(rods[slot])
			rods.erase(slot)
	var seen := {}
	for fish in told.fish:
		seen[fish.id] = true
		if not swimmers.has(fish.id):
			swimmers[fish.id] = [fish.spot,fish.way,0.0,fish.shape,fish.size,fish.rises]
		var one: Array = swimmers[fish.id]
		if one[0].distance_to(fish.spot)>6:
			one[2] = 0.0
			one[0] = fish.spot
		var before: Vector2 = one[0]
		one[0] = one[0].lerp(fish.spot,1-exp(-dt*7))
		one[1] = Vector2.from_angle(lerp_angle(one[1].angle(),fish.way.angle(),1-exp(-dt*6)))
		one[2] = move_toward(one[2],1,dt*1.2)
		if one[5]!=fish.rises:
			one[5] = fish.rises
			event(RING,one[0],2.4,1.1+one[4])
			event(RING,one[0],2.4,.7+one[4],.7,.35)
			sound("dip",one[0],-10,.8)
		if one.size()<7:
			one.append(0.0)
		one[6] = lerpf(one[6],clampf(before.distance_to(one[0])/maxf(dt,.001)/3.0,0,1),.1)
	for id_ in swimmers.keys():
		if not seen.has(id_):
			swimmers[id_][2] -= dt*1.4
			if swimmers[id_][2]<=0:
				swimmers.erase(id_)
	events = events.filter(func(e): return clock<e[2]+e[3])
	drops = drops.filter(func(d): return clock<d[2]+d[3])
	if drops.size()>DROPS:
		drops = drops.slice(-DROPS)

func drop(rod: Rod):
	if rod.float_:
		rod.float_.queue_free()
	if rod.fish:
		rod.fish.queue_free()

# One line, from what was told last time to what is told now.
func follow(rod: Rod,line: Dictionary,dt: float):
	var was := rod.now
	rod.now = line
	for timer in ["clock","dip","good","bad"]:
		rod[timer] += dt
	var before := rod.spot
	rod.spot = line.spot
	var fighting: bool = line.phase==Fishing.FIGHT
	rod.tension = lerpf(rod.tension,0.0 if not fighting else .95 if line.pull else .5,1-exp(-dt*9))
	rod.sink = move_toward(lerpf(rod.sink,line.sink,1-exp(-dt*12)),line.sink,dt*.3)
	rod.strain = lerpf(rod.strain,line.strain,1-exp(-dt*10))
	rod.way = Vector2.from_angle(lerp_angle(rod.way.angle(),line.way.angle(),1-exp(-dt*9)))
	if line.pull:
		rod.pull = line.pull
	var one := actor(line.slot)
	if one:
		var stood := Vector2(one.position.x,-one.position.z)
		rod.speed = lerpf(rod.speed,(rod.spot.distance_to(stood)-before.distance_to(stood))/maxf(dt,.001),.08)
	if line.phase!=was.phase:
		rod.clock = 0
		rod.good = 9.0
		rod.bad = 9.0
		if line.phase==Fishing.FLYING:
			sound("cast",rod.spot,-6)
		elif was.phase==Fishing.WAITING and fighting:
			burst(rod.spot,22,4.2,.12)
			event(FOAM,rod.spot,1.1,1.5)
			event(RING,rod.spot,1.8,2.6)
			sound("heave",rod.spot,0)
		elif was.phase==Fishing.FIGHT and line.phase==Fishing.READY:
			burst(before,14,3.2,.11)
			event(SWIRL,before,1.6,1.7)
			event(RING,before,2.0,2.4)
			sound("snap",before,-2)
		elif line.phase==Fishing.HOLDING:
			burst(before,18,3.4,.11)
			event(FOAM,before,1.2,1.4)
			sound("slap",before,0)
	elif fighting and line.done>was.done:
		rod.good = 0
	elif fighting and line.strain>was.strain:
		rod.bad = 0
		sound("dip",rod.spot,0,.6)
	if line.splashes!=was.splashes:
		var grand: float = .7+line.size*1.6 if fighting else .8
		event(RING,rod.spot,1.8,grand*1.7)
		event(RING,rod.spot,2.1,grand*1.1,.7,.25)
		if fighting:
			event(SWIRL,rod.spot,1.7,grand*1.5,1.2)
			event(FOAM,rod.spot,.9,grand*1.1)
			burst(rod.spot,roundi(10+16*line.size),2.6+3*line.size,.11)
			sound("splash",rod.spot,-3,1.25-line.size*.5+.04*line.done)
		elif line.phase==Fishing.WAITING and was.phase!=Fishing.WAITING:
			burst(rod.spot,7,2.0,.07)
			sound("plop",rod.spot,-6)
		elif line.phase==Fishing.WAITING:
			burst(rod.spot,12,3.0,.09)
			event(RING,rod.spot,1.4,2.2,1.3)
			event(FOAM,rod.spot,.9,1.0)
			sound("gulp",rod.spot,2)
	if line.phase==Fishing.WAITING and line.dips!=was.dips:
		rod.dip = 0
		event(RING,rod.spot,1.1,.75,1.2)
		sound("dip",rod.spot,-5)
	if fighting:
		rod.wet -= dt
		if rod.wet<=0:
			# It is always there to be seen, even resting.
			rod.wet = .35 if line.pull else .9
			event(RING,rod.spot,1.4,.8+line.size*.7,.55)
			if line.pull:
				burst(rod.spot,3,1.6+line.size,.08,-rod.way*1.4)
	if line.slot==own:
		hold(hum,clampf((rod.tension-.55)*.7+rod.strain*.5,0,.9)*.55 if fighting else 0.0,.75+rod.tension*.55+rod.strain*.2)
		hold(click,clampf(rod.speed*.35,0,.6) if fighting else 0.0,clampf(.6+rod.speed*.28,.6,1.9))
	rod.kind = line.kind

# Who has this rod in hand. stage.gd put it there under the name pose gave it.
func actor(slot: int) -> Node3D:
	for who in coast.stage._wielding:
		if coast.stage._wielding[who][1] in [Fishing.PLAIN+str(slot),Fishing.FINE+str(slot)] and is_instance_valid(coast.stage._wielding[who][0]):
			return coast.stage._wielding[who][0]
	return null

# The handle, in somebody's fist. The rest of the rod is drawn from here.
func tool(name_: String) -> Node3D:
	var thing := Node3D.new()
	var cork := CylinderMesh.new()
	cork.top_radius = .032
	cork.bottom_radius = .038
	cork.radial_segments = 8
	var grip: MeshInstance3D = land.part(thing,cork,Vector3(0,0,.05),Vector3(1,.62,1),"b98d55")
	grip.rotation.x = PI*.5
	var reel := CylinderMesh.new()
	reel.top_radius = .085
	reel.bottom_radius = .085
	reel.radial_segments = 10
	var drum: MeshInstance3D = land.part(thing,reel,Vector3(0,-.09,-.16),Vector3(1,.07,1),"8a6f3c")
	drum.rotation.z = PI*.5
	var fine := name_.begins_with(Fishing.FINE)
	var slot := int(name_.trim_prefix(Fishing.FINE if fine else Fishing.PLAIN))
	if not rods.has(slot):
		rods[slot] = Rod.new()
		rods[slot].now = {"slot":slot,"phase":0,"pull":0,"dips":0,"splashes":0,"done":0,"needs":1,"strain":0.0,"spot":at,"size":0.0,"kind":Fishing.NOTHING}
	rods[slot].node = thing
	rods[slot].fine = fine
	return thing

func pressed():
	pass

# ------------------------------------------------------------- the drawing

func _process(_dt: float):
	if not coast or not coast.camera:
		return
	var n := 0
	threads.clear_surfaces()
	signs.clear_surfaces()
	var any := false
	# Fish that nobody has on a line.
	var dark: float = coast.clock.dark(coast.clock.hour)
	for one in swimmers.values():
		var long: float = (.62+one[4]*1.25)*(1.45 if one[3]==3 else 1.0)
		n = mark(n,SHADOW,one[0],one[1],long,one[6] if one.size()>6 else .2,one[3],Color(.0,.045,.07,(.80 if one[3]!=2 else .55)*clampf(one[2],0,1)))
	for e in events:
		var age: float = clock-e[2]
		if age<0:
			continue
		var tint := PALE*lerpf(1.0,.62,dark)
		n = mark(n,e[0],e[1],Vector2.RIGHT,e[4],clampf(age/e[3],0,1),0,Color(tint.r,tint.g,tint.b,(.75 if e[0]!=FOAM else .95)*minf(e[5],1.25)),e[6])
	for rod: Rod in rods.values():
		if not is_instance_valid(rod.node) or not rod.node.is_inside_tree():
			continue
		if not any:
			threads.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			any = true
		n = draw_rod(rod,n,dark)
	if own>=0 and rods.has(own) and rods[own].now.phase==Fishing.READY and rods[own].clock>.3:
		n = draw_aim(n)
	if any:
		threads.surface_end()
	marks.visible_instance_count = mini(n,MARKS)
	draw_drops(dark)
	draw_signs()
	draw_words()

func mark(n: int,what: int,p: Vector2,way: Vector2,size: float,age: float,shape: float,paint: Color,seed_:=0.0) -> int:
	if n>=MARKS or paint.a<=.01:
		return n
	var turn := Basis(Vector3.UP,way.angle()).scaled(Vector3(size,1,size))
	var up: float = {SHADOW:.05,RING:.07,SWIRL:.08,WAKE:.09,FOAM:.10,AIM:.11}[what]
	marks.set_instance_transform(n,Transform3D(turn,surface(p,up)))
	marks.set_instance_color(n,paint)
	marks.set_instance_custom_data(n,Color(what,age,seed_,shape))
	return n+1

# A ribbon that always turns its flat side to the camera. wide is in pixels of
# a 720-line screen, so it stays readable however far the camera is.
func ribbon(points: PackedVector3Array,widths: PackedFloat32Array,paints: PackedColorArray):
	var eye: Vector3 = coast.camera.global_position-position
	var pixel: float = coast.zoom/720.0
	var sides := PackedVector3Array()
	for i in points.size():
		var along := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var across := along.cross(eye-points[i]).normalized()
		sides.append(across*widths[i]*pixel*.5)
	for i in points.size()-1:
		for k in [[i,1],[i,-1],[i+1,1],[i+1,1],[i,-1],[i+1,-1]]:
			threads.surface_set_color(paints[k[0]])
			threads.surface_add_vertex(points[k[0]]+sides[k[0]]*k[1])

func draw_rod(rod: Rod,n: int,dark: float) -> int:
	var line := rod.now
	var grip: Transform3D = rod.node.get_global_transform_interpolated()
	var from := grip.origin-position
	var ahead := -grip.basis.z.normalized()
	var fighting: bool = line.phase==Fishing.FIGHT
	var spot: Vector2 = rod.spot
	var end := surface(spot)
	# Where the line leaves the water, or the float.
	if line.phase==Fishing.FLYING:
		end.y += 2.6*sin(clampf(rod.clock/.95,0,1)*PI)+1.2*(1.0-clampf(rod.clock/.95,0,1))
	# The rod: straight at the grip, and bent round toward the fish.
	var load_ := rod.tension if fighting else (.12 if line.phase==Fishing.WAITING else .05)
	var straight := from+ahead*ROD
	var toward := (end-straight).normalized() if line.phase!=Fishing.READY else Vector3.DOWN
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var paints := PackedColorArray()
	# Willow is brown. Ash is pale, and bound in red.
	var wood := Color("d9bd86" if rod.fine else "8a5828")*lerpf(1.0,bright,.6)
	var tip_wood := Color("f3e6c0" if rod.fine else "e8c98a")*lerpf(1.0,bright,.6)
	var thread := Color("a8322a")*lerpf(1.0,bright,.6)
	thread.a = 1
	wood.a = 1
	tip_wood.a = 1
	var curl := 1.0-exp(-load_*1.5)
	for i in 11:
		var t := i/10.0
		var bent := pow(t,2.1)*curl
		points.append(from+(ahead*(1.0-.38*bent)*t+toward*bent*TIP)*ROD)
		widths.append(lerpf(4.6,1.9,t))
		paints.append(thread if rod.fine and i in [2,5] else wood.lerp(tip_wood,t))
	if fighting and rod.strain>.15:
		# It shudders.
		for i in range(5,11):
			points[i] += Vector3(sin(clock*61+i),cos(clock*53+i),0)*.035*rod.strain*(i-4)/6.0
	ribbon(points,widths,paints)
	rod.tip = points[10]
	if line.phase==Fishing.HOLDING:
		return draw_catch(rod,n)
	if line.phase==Fishing.READY:
		end = rod.tip+Vector3(.06*sin(clock*2.1),-.85,.05*sin(clock*1.7))
	draw_line_(rod,end,load_,dark)
	if fighting:
		return draw_fight(rod,n,dark)
	if rod.fish:
		rod.fish.visible = false
	draw_float(rod,end)
	return n

# Slack it hangs, tight it is straight, and past that it changes colour.
func draw_line_(rod: Rod,end: Vector3,load_: float,dark: float):
	var line := rod.now
	var fighting: bool = line.phase==Fishing.FIGHT
	var from := rod.tip
	var far := from.distance_to(end)
	var sag := 0.0
	if line.phase==Fishing.WAITING:
		sag = .10 if rod.sink<.5 else .02
	elif fighting:
		sag = .20*(1.0-smoothstep(.04,.30,load_))
	var paint := Color(.96,.95,.84,.80)
	if fighting:
		paint = paint.lerp(Color(1,1,1,1),clampf(load_*1.4,0,1))
		paint = paint.lerp(Color(1,.30,.08,1),clampf(rod.strain*1.4,0,1))
	# A little of its own light, or a fight at night can't be followed.
	paint = Color(paint.r*lerpf(1,.8,dark),paint.g*lerpf(1,.8,dark),paint.b*lerpf(1,.8,dark),paint.a)
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var paints := PackedColorArray()
	for i in 13:
		var t := i/12.0
		var p := from.lerp(end,t)
		p.y = maxf(p.y-sag*far*4*t*(1-t),minf(end.y,p.y))
		if fighting and rod.strain>.12:
			p += Vector3(0,sin(clock*70+t*20),0)*.05*rod.strain*sin(t*PI)
		points.append(p)
		widths.append((1.7 if not fighting else 2.0+1.2*clampf(rod.strain*1.5,0,1)))
		paints.append(paint)
	ribbon(points,widths,paints)

# Red above and white below, on a stem, as they have always been.
func draw_float(rod: Rod,end: Vector3):
	var cap: int = mini(rod.now.hook,CAPS.size()-1)
	if rod.float_ and rod.cap!=cap:
		rod.float_.queue_free()
		rod.float_ = null
	if not rod.float_:
		rod.cap = cap
		rod.float_ = Node3D.new()
		add_child(rod.float_)
		var ball := SphereMesh.new()
		ball.radial_segments = 12
		ball.rings = 6
		glow(land.part(rod.float_,ball,Vector3(0,.10,0),Vector3(.26,.24,.26),"f4efe2"))
		glow(land.part(rod.float_,ball,Vector3(0,.20,0),Vector3(.24,.20,.24),CAPS[cap]))
		var stem := CylinderMesh.new()
		stem.top_radius = .03
		stem.bottom_radius = .03
		stem.radial_segments = 6
		glow(land.part(rod.float_,stem,Vector3(0,.40,0),Vector3(1,.36,1),"ffd23c"))
	rod.float_.visible = rod.sink<.86
	var tilt := 0.0
	var y := 0.0
	if rod.now.phase==Fishing.WAITING:
		if rod.dip<.42:
			y -= .30*sin(rod.dip/.42*PI)
			tilt = .22*sin(rod.dip*30)
		y -= rod.sink*.75
		tilt += .07*sin(clock*1.9+rod.now.slot)
	rod.float_.position = end+Vector3.UP*y
	var side: Vector3 = coast.camera.global_basis.z
	rod.float_.basis = Basis(Vector3(side.x,0,side.z).normalized(),tilt)
	for piece in rod.float_.get_children():
		piece.material_override.emission_energy_multiplier = lerpf(.12,.62,1.0-(bright-.42)/.58)

func glow(piece: MeshInstance3D):
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.material_override.emission_enabled = true
	piece.material_override.emission = piece.material_override.albedo_color

# The fish under the line: how long it is, and the wake it leaves as it pulls.
func draw_fight(rod: Rod,n: int,dark: float) -> int:
	if rod.float_:
		rod.float_.visible = false
	if rod.fish:
		rod.fish.visible = false
	var line := rod.now
	var long: float = (.55+line.size*1.35)*(1.25 if line.size>.9 else 1.0)
	n = mark(n,SHADOW,rod.spot,rod.way,long,1.0 if line.pull else .3,0,Color(.0,.04,.07,.80))
	if line.pull:
		var pale := PALE*lerpf(1.0,.66,dark)
		n = mark(n,WAKE,rod.spot-rod.way*long*.25,rod.way,long*1.75,1.0,0,Color(pale.r,pale.g,pale.b,1.0))
	return n

# Round them, where the cursor goes: the ring that hooks it, and then the arrow to
# answer and above it a bead for every pull it takes. They go green as they are answered.
func draw_signs():
	if not pointing():
		return
	var rod: Rod = rods[own]
	var line := rod.now
	signs.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if biting():
		draw_ring()
	else:
		if rod.clock<.3:
			# It took. The ring bursts.
			hoop((ROUND+rod.clock*2.4)*unit(),.11*unit(),1.0,Color(.65,.95,.45,1.0-rod.clock/.3))
		draw_beads(rod)
		if line.pull:
			var push := .5+.5*sin(clock*11)
			arrow(line.pull,unit()*(1.0+.05*push),(OUT+.3*push)*unit(),Color("ffd34d"))
		elif rod.good<.3:
			arrow(rod.pull,unit()*(1.0+rod.good),(OUT+.25)*unit(),Color(.65,.95,.45,1.0-rod.good/.3))
		elif rod.bad<.5:
			arrow(rod.pull,unit(),OUT*unit(),Color(1,.32,.14,1.0-rod.bad/.5))
	signs.surface_end()

# It beckons until the cursor is in it, and then it fills from the top, as a clock goes.
func draw_ring():
	var there := within(coast.cursor())
	var beckons := 0.0 if there else .5+.5*sin(word_age*9)
	var r := ROUND*unit()*(1.0+.07*beckons)
	hoop(r,.21*unit(),1.0,Color(.04,.08,.07,.72))
	hoop(r,.12*unit(),1.0,Color(1,.83,.30,.55+.45*beckons) if not there else Color(.93,.94,.86,.45))
	if ring>.01:
		hoop(r,.15*unit(),ring,Color("a6ec7c"))

func draw_beads(rod: Rod):
	var beads: int = rod.now.needs
	var apart := minf(.62,7.0/beads)
	for i in beads:
		var full: bool = i<rod.now.done
		var fresh: float = maxf(0,1.0-rod.good/.35) if i==rod.now.done-1 else 0.0
		var spot := Vector2((i-(beads-1)*.5)*apart,BEADS)*unit()
		disc(spot,(.23+.12*fresh)*unit(),Color(.04,.08,.07,.75))
		disc(spot,(.16+.12*fresh)*unit(),Color("a6ec7c") if full else Color(.93,.94,.86,.35))

# A point of the screen, measured in metres from the middle of the traveller.
func beside(p: Vector2) -> Vector3:
	var turn: Basis = coast.camera.global_basis
	var body_: Vector3 = coast.hero.get_global_transform_interpolated().origin-position+Vector3.UP*WAIST
	return body_+turn.x*p.x+turn.y*p.y

func sign_(points: Array,paint: Color):
	for i in range(1,points.size()-1):
		for p in [points[0],points[i],points[i+1]]:
			signs.surface_set_color(paint)
			signs.surface_add_vertex(beside(p))

func disc(middle: Vector2,r: float,paint: Color):
	sign_(range(10).map(func(i): return middle+Vector2.from_angle(TAU*i/10)*r),paint)

# A ring, or as much of one, half as thick either side of r.
func hoop(r: float,half: float,full: float,paint: Color):
	var parts := ceili(48*full)
	for i in parts:
		var a := Vector2.from_angle(PI*.5-TAU*full*i/parts)
		var b := Vector2.from_angle(PI*.5-TAU*full*(i+1)/parts)
		sign_([a*(r-half),a*(r+half),b*(r+half),b*(r-half)],paint)

# Two heads, one behind the other, dark round the edge so they read on sand and
# on water. It points the way of a pull, as that lies on this screen.
func arrow(pull: int,size: float,out: float,paint: Color):
	var way: Vector2 = Fishing.course(pull).rotated(-turned()*TAU/Fishing.WAYS)
	for edge in [true,false]:
		for k in 2:
			var grow: float = .16 if edge else 0.0
			var x: float = out+k*.85*size
			var tall: float = (.95+grow)*size
			var paint_ := Color(.05,.08,.07,paint.a*.8) if edge else Color(paint.r,paint.g,paint.b,paint.a*(1.0 if k==0 else .8))
			sign_([Vector2(x+(.80+grow*1.3)*size,0),Vector2(x-grow*size,tall),Vector2(x+(.28-grow)*size,0),Vector2(x-grow*size,-tall)].map(func(p): return way*p.x+way.orthogonal()*p.y),paint_)

# Out of the water and up on the line for everyone to see.
func draw_catch(rod: Rod,n: int) -> int:
	if rod.float_:
		rod.float_.visible = false
	var line := rod.now
	var long: float = .40+line.size*.70
	if line.kind==6:
		# Nobody lifts this one. It lies in the shallows at their feet.
		var one := actor(line.slot)
		if one:
			var facing: Vector2 = one.get("facing") if one.get("facing") is Vector2 else Vector2.DOWN
			show_fish(rod,one.position-position+Vector3(facing.x,.12,-facing.y)*1.5,long*1.35,true)
		return n
	var hang := rod.tip+Vector3(0,-.45-long*.5,0)
	var points := PackedVector3Array([rod.tip,rod.tip+Vector3(0,-.45,0)])
	ribbon(points,PackedFloat32Array([1.8,1.8]),PackedColorArray([Color(.95,.94,.84),Color(.95,.94,.84)]))
	show_fish(rod,hang,long,false)
	# Its side to whoever is looking, turning a little.
	var eye: Vector3 = coast.camera.global_basis.z
	rod.fish.basis = Basis(Vector3.UP,atan2(eye.x,eye.z)+.5*sin(clock*1.3))*Basis(Vector3.BACK,PI*.5+.16*sin(clock*9)*exp(-rod.clock*.35))*Basis.from_scale(Vector3.ONE*long)
	return n

func show_fish(rod: Rod,where: Vector3,long: float,flat: bool):
	var kind_: String = Fishing.KINDS[rod.kind] if rod.kind<Fishing.KINDS.size() and rod.kind>=0 else "chub"
	if not rod.fish or rod.fish.get_meta("kind")!=kind_:
		if rod.fish:
			rod.fish.queue_free()
		rod.fish = MeshInstance3D.new()
		rod.fish.mesh = body(kind_)
		rod.fish.set_meta("kind",kind_)
		add_child(rod.fish)
	rod.fish.visible = true
	rod.fish.position = where+Vector3.UP*(.10 if flat else 0.0)
	var turn := Basis(Vector3.UP,rod.way.angle())
	if flat:
		turn = turn*Basis(Vector3.RIGHT,PI*.5+.18*sin(clock*4.5))
	else:
		turn = turn*Basis(Vector3.RIGHT,sin(clock*22)*.5)
	rod.fish.basis = turn*Basis.from_scale(Vector3.ONE*long)

# A fish along x, nose first, 1.9 m long at scale 1 and coloured by kind.
static var _bodies := {}
static func body(kind_: String) -> ArrayMesh:
	if _bodies.has(kind_):
		return _bodies[kind_]
	var coat: Array = COATS[kind_]
	var deep: float = coat[3]
	var long: float = coat[4]
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var around := 8
	var spots := []
	var dyes := []
	for i in rings+1:
		var t := float(i)/rings
		var girth := deep*pow(sin(PI*pow(t*.96+.015,.72)),.75)+.012
		for j in around:
			var a := TAU*j/around
			spots.append(Vector3((.9-1.6*t)*long,sin(a)*girth,cos(a)*girth*(.42 if kind_!="eel" else .9)))
			var dye := Color(coat[1]).lerp(Color(coat[0]),smoothstep(.1,.75,sin(a))).lerp(Color(coat[2]),smoothstep(.0,.8,-sin(a)))
			if kind_=="mackerel" and sin(a)>.2 and i%2==0:
				dye = Color("123744")
			elif kind_=="trout" and absf(sin(a))<.75 and (i*3+j)%4==0:
				dye = Color("d8502a")
			dyes.append(dye)
	for i in rings:
		for j in around:
			var k := (j+1)%around
			for v in [i*around+j,(i+1)*around+j,i*around+k,i*around+k,(i+1)*around+j,(i+1)*around+k]:
				tool_.set_color(dyes[v])
				tool_.add_vertex(spots[v])
	var fin := Color(coat[0]).lerp(Color(coat[1]),.4)
	var tail := maxf(deep*1.15,.16)
	var tris := [[Vector3(-.66*long,0,0),Vector3(-1.0*long,tail,0),Vector3(-.88*long,0,0)],[Vector3(-.66*long,0,0),Vector3(-.88*long,0,0),Vector3(-1.0*long,-tail,0)]]
	if kind_!="eel":
		tris.append([Vector3(.25*long,deep*.85,0),Vector3(-.18*long,deep*1.75,0),Vector3(-.30*long,deep*.6,0)])
		tris.append([Vector3(.05*long,-deep*.8,0),Vector3(-.28*long,-deep*1.5,0),Vector3(-.30*long,-deep*.5,0)])
	for tri in tris:
		for v in [tri[0],tri[1],tri[2],tri[0],tri[2],tri[1]]:
			tool_.set_color(fin)
			tool_.add_vertex(v)
	for z in [-1,1]:
		# An eye, so that it is somebody.
		var eye := Vector3(.68*long,deep*.22,z*deep*.30)
		for v in [Vector3(.05,0,0),Vector3(0,.05,0),Vector3(-.05,0,0),Vector3(-.05,0,0),Vector3(0,-.05,0),Vector3(.05,0,0)]:
			tool_.set_color(Color("101410"))
			tool_.add_vertex(eye+v)
	tool_.generate_normals()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = .35
	look.metallic_specular = .7
	look.emission_enabled = true
	look.emission = Color(.10,.11,.10)
	tool_.set_material(look)
	_bodies[kind_] = tool_.commit()
	return _bodies[kind_]

# Before the cast: where the line would land.
func draw_aim(n: int) -> int:
	var view: Viewport = get_viewport()
	var size := view.get_visible_rect().size
	var heading: Vector2 = coast.screen_heading(coast.cursor()-size*.5,size.y)
	return mark(n,AIM,Fishing.lands(coast.motion.point,heading,tuning,wet),Vector2.RIGHT,.72,0,0,Color(1,.86,.38,.95))

# As the rules see it.
func wet(p: Vector2) -> bool:
	return Water.out(p,coast.sea.tide)>.4 and not decks.any(func(d): return d.has_point(p)) and not tuning.snags.any(func(s): return p.distance_to(Vector2(s[0],s[1]))<s[2])

func draw_drops(dark: float):
	var n := 0
	var tint := Color(.93,.98,.98)*lerpf(1.0,.6,dark)
	for d in drops:
		var age: float = clock-d[2]
		if age<0 or n>=DROPS:
			continue
		var p: Vector3 = d[0]+d[1]*age+Vector3.DOWN*4.9*age*age
		spray.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*d[4]),p))
		spray.set_instance_color(n,Color(tint.r,tint.g,tint.b,clampf(1.6*(1.0-age/d[3]),0,1)))
		n += 1
	spray.visible_instance_count = n

# A few words, over their head.
func draw_words():
	var said: String = Fishing.WORDS.get(word,"")
	label.visible = own>=0 and said!="" and rods.has(own)
	if not label.visible:
		return
	var rod: Rod = rods[own]
	label.text = coast.Touch.plain(said) if coast.touch else said
	label.pixel_size = coast.zoom/720.0*.44
	label.modulate = Color("ffb066") if word in [Fishing.MISSED,Fishing.THIEF,Fishing.HEAVY,Fishing.FRAYS] else Color("c9f2a0") if word in [Fishing.GOOD,Fishing.ON] else Color("ffe08a")
	label.position = beside(Vector2(0,SAID if rod.now.phase==Fishing.FIGHT else ROUND+1.1)*unit())
