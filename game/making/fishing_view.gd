extends "res://making/view.gd"

# How fishing looks and sounds (making/fishing.gd, docs/crafting/fishing.md).
# From this high up a real float is one pixel and a real line none, so rod,
# line, float and fish are all drawn larger than life, and what the water does
# round them carries most of the news: rings, a swirl, a wake, spray.
#
# Whatever has to be read is said twice: how the rod bends and what colour the
# line is; which way the fish points and the water it pushes ahead of it.
#
# All marks on the water are one MultiMesh, all spray another, and all rods and
# lines one mesh built again each frame. No lights.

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
const COATS := {             # back, side, belly, how deep, how long
	"chub":["6b5a35","b59a5c","e8dcc0",.27,1.0],
	"mackerel":["1f5668","5fa3b4","eef4f2",.19,1.0],
	"flounder":["6f5d3c","a08a63","cdbd96",.46,.9],
	"pollock":["4f4526","8c7a45","ddd2ac",.25,1.15],
	"trout":["47532b","8a8f49","e2a567",.23,1.0],
	"eel":["2f3026","56553f","a39c74",.09,1.5],
	"old":["3b3f33","6d6b52","cfc7a6",.33,1.1],
}

class Rod:
	var node: Node3D         # in the fist: the handle
	var float_: Node3D
	var fish: Node3D
	var kind := -1
	var now := {}            # the line as last told
	var spot := Vector2.ZERO
	var way := Vector2.RIGHT
	var tension := 0.0
	var sink := 0.0
	var effort := 0.0
	var strain := 0.0
	var clock := 0.0         # seconds in this phase
	var dip := 9.0           # seconds since a nibble
	var rock := 9.0
	var tip := Vector3.ZERO
	var speed := 0.0         # metres a second, toward or away
	var spray := 0.0
	var wet := 0.0
	var since := 0.0         # seconds in this mood of the fish's

	func clock_mode() -> float:
		return since

	func clock_leap() -> float:
		return since/1.0

var rods := {}               # slot -> Rod
var swimmers := {}           # id -> [spot, way, how plain to see, shape, size, rises]
var events := []             # [mark, spot, born, lasts, size, strength, seed]
var drops := []              # [from, velocity, born, lasts, size]
var marks: MultiMesh
var spray: MultiMesh
var threads: ImmediateMesh
var label: Label3D
var clock := 0.0
var own := -1
var word := 0
var word_age := 0.0
var bright := 1.0
var voices := {}
var hum: AudioStreamPlayer
var click: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var decks := []              # and the water they hide

func build():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for d in tuning.decks:
		decks.append(Rect2(d[0],d[1],d[2]-d[0],d[3]-d[1]).grow(.35).expand(Vector2(d[0],d[3]+Fishing.HIDDEN)))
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
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	string.material_override = plain
	add_child(string)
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
	rod.clock += dt
	rod.dip += dt
	rod.rock += dt
	rod.since = 0.0 if line.mode!=was.mode else rod.since+dt
	var before := rod.spot
	rod.spot = line.spot
	rod.tension = lerpf(rod.tension,line.tension,1-exp(-dt*14))
	rod.sink = move_toward(lerpf(rod.sink,line.sink,1-exp(-dt*12)),line.sink,dt*.3)
	rod.strain = lerpf(rod.strain,line.strain,1-exp(-dt*10))
	rod.effort = lerpf(rod.effort,line.effort,1-exp(-dt*8))
	rod.way = Vector2.from_angle(lerp_angle(rod.way.angle(),line.way.angle(),1-exp(-dt*9)))
	var one := actor(line.slot)
	if one:
		var stood := Vector2(one.position.x,-one.position.z)
		rod.speed = lerpf(rod.speed,(rod.spot.distance_to(stood)-before.distance_to(stood))/maxf(dt,.001),.08)
	if line.phase!=was.phase:
		rod.clock = 0
		if line.phase==Fishing.FLYING:
			sound("cast",rod.spot,-6)
		elif was.phase==Fishing.WAITING and line.phase==Fishing.FIGHT:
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
	if line.splashes!=was.splashes:
		var heavy: bool = line.phase==Fishing.FIGHT
		var grand: float = .7+line.size*1.6 if heavy else .8
		event(RING,rod.spot,1.8,grand*1.7)
		event(RING,rod.spot,2.1,grand*1.1,.7,.25)
		if heavy:
			event(SWIRL,rod.spot,1.7,grand*1.5,1.2)
			event(FOAM,rod.spot,.9,grand*1.1)
			burst(rod.spot,roundi(10+16*line.size),2.6+3*line.size,.11)
			sound("splash",rod.spot,-3,1.25-line.size*.5)
		elif line.phase==Fishing.WAITING and line.sink<.3:
			burst(rod.spot,7,2.0,.07)
			sound("plop",rod.spot,-6)
		elif line.phase==Fishing.WAITING:
			burst(rod.spot,8,2.6,.08)
			event(RING,rod.spot,1.4,1.6,1.3)
			sound("gulp",rod.spot,0)
	if line.phase==Fishing.WAITING and line.dips!=was.dips:
		rod.dip = 0
		event(RING,rod.spot,1.1,.75,1.2)
		sound("dip",rod.spot,-5)
	if line.phase==Fishing.WAITING and line.rocks!=was.rocks:
		rod.rock = 0
		event(SWIRL,rod.spot,1.0,.8,.8)
		sound("dip",rod.spot,-8,.7)
	if line.phase==Fishing.FIGHT:
		rod.wet -= dt
		if rod.wet<=0:
			# It is always there to be seen, even resting.
			rod.wet = .55 if line.effort>.5 else 1.1
			event(RING,rod.spot,1.4,.8+line.size*.7,.55)
			if line.effort>.5:
				burst(rod.spot,3,1.6+line.size,.08,-rod.way*1.4)
		if line.mode==Fish.LEAP and was.mode!=Fish.LEAP:
			burst(rod.spot,20,4.4,.12)
			event(FOAM,rod.spot,.9,1.3)
			sound("splash",rod.spot,-2,1.3)
		rod.spray -= dt*(rod.tension-.75)*26
		if rod.tension>.8 and rod.spray<=0 and rod.tip!=Vector3.ZERO:
			# Water shaken off a line that is stretched hard.
			rod.spray = 1
			var where := rod.tip.lerp(surface(rod.spot),rng.randf_range(.3,.95))
			drops.append([where,Vector3(rng.randf_range(-.8,.8),rng.randf_range(.2,1.2),rng.randf_range(-.8,.8)),clock,.4,.06])
	if line.slot==own:
		var on: bool = line.phase==Fishing.FIGHT
		hold(hum,clampf((rod.tension-.55)*.9+rod.strain*.6,0,.9)*.55 if on else 0.0,.75+rod.tension*.55)
		hold(click,clampf(rod.speed*.35,0,.6) if on else 0.0,clampf(.6+rod.speed*.28,.6,1.9))
	rod.kind = line.kind

# Who has this rod in hand. stage.gd put it there under the name pose gave it.
func actor(slot: int) -> Node3D:
	for who in coast.stage._wielding:
		if coast.stage._wielding[who][1]=="rod%d" % slot and is_instance_valid(coast.stage._wielding[who][0]):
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
	var slot := int(name_.trim_prefix("rod"))
	if not rods.has(slot):
		rods[slot] = Rod.new()
		rods[slot].now = {"slot":slot,"phase":0,"mode":0,"dips":0,"rocks":0,"splashes":0,"spot":at,"size":0.0,"kind":Fishing.NOTHING,"effort":0.0}
	rods[slot].node = thing
	return thing

func pressed():
	pass

# ------------------------------------------------------------- the drawing

func _process(_dt: float):
	if not coast or not coast.camera:
		return
	var n := 0
	threads.clear_surfaces()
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
	elif fighting and line.mode==Fish.LEAP:
		end.y += 1.7*sin(clampf(rod.clock_leap(),0,1)*PI)
	# The rod: straight at the grip, and bent round toward the fish.
	var load_ := clampf(rod.tension,0,1.5) if fighting else (.12 if line.phase==Fishing.WAITING else .05)
	var straight := from+ahead*ROD
	var toward := (end-straight).normalized() if line.phase!=Fishing.READY else Vector3.DOWN
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var paints := PackedColorArray()
	var wood := Color("8a5828")*lerpf(1.0,bright,.6)
	var tip_wood := Color("e8c98a")*lerpf(1.0,bright,.6)
	wood.a = 1
	tip_wood.a = 1
	var curl := 1.0-exp(-load_*1.5)
	for i in 11:
		var t := i/10.0
		var bent := pow(t,2.1)*curl
		points.append(from+(ahead*(1.0-.38*bent)*t+toward*bent*TIP)*ROD)
		widths.append(lerpf(4.6,1.9,t))
		paints.append(wood.lerp(tip_wood,t))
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
		return draw_fight(rod,n,end,dark)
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
		paint = paint.lerp(Color(1,.62,.12,1),smoothstep(.80,1.05,load_))
		paint = paint.lerp(Color(1,.16,.06,1),clampf(rod.strain*1.5,0,1))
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
	if not rod.float_:
		rod.float_ = Node3D.new()
		add_child(rod.float_)
		var ball := SphereMesh.new()
		ball.radial_segments = 12
		ball.rings = 6
		glow(land.part(rod.float_,ball,Vector3(0,.10,0),Vector3(.26,.24,.26),"f4efe2"))
		glow(land.part(rod.float_,ball,Vector3(0,.20,0),Vector3(.24,.20,.24),"e2341d"))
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
		if rod.rock<.9:
			tilt = .75*sin(rod.rock*11)*(1.0-rod.rock/.9)
		if rod.sink>0:
			y -= rod.sink*.75
		else:
			# Up in the water, and over onto its side.
			y += .16*minf(1,-rod.sink*2.0)
			tilt = maxf(0,-rod.sink-.45)/.55*1.5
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

# The fish under the line: how long it is, which way it points, and how hard
# it goes there.
func draw_fight(rod: Rod,n: int,end: Vector3,dark: float) -> int:
	if rod.float_:
		rod.float_.visible = false
	var line := rod.now
	var long: float = (.55+line.size*1.35)*(1.25 if line.size>.9 else 1.0)
	var pale := PALE*lerpf(1.0,.66,dark)
	var beat: float = clampf(rod.effort+(.5 if line.mode==Fish.GATHER else 0.0),0,1)
	if line.mode in [Fish.LEAP,Fish.SPENT]:
		show_fish(rod,end,long*.72,line.mode==Fish.SPENT)
		if line.mode==Fish.SPENT:
			n = mark(n,FOAM,rod.spot,rod.way,long*.75,.45+.1*sin(clock*5),0,Color(pale.r,pale.g,pale.b,.5),.3)
		return n
	if rod.fish:
		rod.fish.visible = false
	n = mark(n,SHADOW,rod.spot,rod.way,long,beat,2 if line.mode==Fish.STUCK else 0,Color(.0,.04,.07,.80))
	# The wave ahead of its nose: swelling as it makes up its mind, and a full
	# wake once it goes. It always points where the fish means to go.
	var push := 0.0
	if line.mode==Fish.GATHER:
		push = .45+.35*absf(sin(rod.clock_mode()*7))
	elif line.mode==Fish.RUN:
		push = 1.0
	if push>0:
		n = mark(n,WAKE,rod.spot-rod.way*(long*.25 if line.mode==Fish.RUN else -long*.25),rod.way,long*(1.75 if line.mode==Fish.RUN else 1.05),push,0,Color(pale.r,pale.g,pale.b,1.0))
	return n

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
		turn = turn*Basis(Vector3.BACK,lerpf(.9,-.9,clampf(rod.clock_leap(),0,1)))*Basis(Vector3.RIGHT,sin(clock*22)*.5)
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
	var heading: Vector2 = coast.screen_heading(view.get_mouse_position()-size*.5,size.y)
	if heading.length()<.05:
		return n
	var from: Vector2 = coast.motion.point
	var far: float = Fishing.reach_of(from,heading,tuning,wet)
	if far<=1.5:
		return n
	return mark(n,AIM,from+heading.normalized()*far,Vector2.RIGHT,.55,0,0,Color(1,.96,.78,.85))

# As the rules see it, near enough to aim by.
func wet(p: Vector2) -> bool:
	return Water.out(p,coast.sea.tide)>.4 and not decks.any(func(d): return d.has_point(p)) and not tuning.snags.any(func(s): return s[2]>.8 and p.distance_to(Vector2(s[0],s[1]))<s[2])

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

# A few words by the fish, where the eyes are.
func draw_words():
	var said: String = Fishing.WORDS.get(word,"")
	label.visible = own>=0 and said!="" and rods.has(own)
	if not label.visible:
		return
	var rod: Rod = rods[own]
	label.text = said
	label.pixel_size = coast.zoom/720.0*.44
	var danger: bool = word in [Fishing.SINGING,Fishing.SLACK,Fishing.ROUND,Fishing.LOOSE,Fishing.LEAPING,Fishing.THIEF,Fishing.ARMS]
	var good: bool = word in [Fishing.ON,Fishing.TURNED,Fishing.BEATEN,Fishing.FREE]
	label.modulate = Color("ffb066") if danger else Color("c9f2a0") if good else Color("fff6df")
	var up: Vector3 = coast.camera.global_basis.y
	label.position = surface(rod.spot)+up*coast.zoom*.075
