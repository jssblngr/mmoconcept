extends "res://making/view.gd"

# How the forge looks and sounds (making/forge.gd, docs/crafting/forge.md).
#
# Everything lies in a frame turned the way the bar lies: x along it from the
# eye to the edge, z toward the viewer. The smith stands on the far side, so
# nothing is ever between the viewer and the iron. The bar is larger than life.
# Its near face is flat and upright, and the chalk is drawn on that same plane,
# so where the two part on the screen is where they part.

const Rules = preload("res://making/forge.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Flame = preload("res://world/pieces/flame.gd")
const Lamps = preload("res://lamps.gd")
const PIECES := Rules.PIECES
const TALL := .33            # metres to one unit of thickness
const FACE := .84            # height of the anvil's face
const NEAR := .14            # the plane of the bar's near side, and the chalk's
const COALS := .82
const CLOSE := 4.1           # how near the camera comes to somebody at work
const OAK := Color("6d4c33")
const IRON := Color("4d4f57")
const BRICK := Color("8a5a45")
const CHALK := Color("f4eeda")

var frame: Node3D
var bar: MeshInstance3D
var chalk: MeshInstance3D
var mark: MeshInstance3D
var air: MeshInstance3D
var coals: MeshInstance3D
var rack: MeshInstance3D
var bellows: Node3D
var flame: MeshInstance3D
var lamp: OmniLight3D
var coal_look: StandardMaterial3D
var thick := []              # what is drawn, following what was told
var heat := []
var told := []
var at_bar := Vector3.ZERO
var draught := 0.0
var heart := Rules.CENTRE    # the part of the bar over the heart of the fire
var clock := 0.0
var since_state := 9.0
var state := -1
var blows := -1
var pumps := -1
var jolt := 0.0
var drawn_rack := []
var specks := []             # [place, speed, age, life, colour, size, soft]
var working := false
var kept := 0.0              # their own zoom, given back afterwards
var closeness := 0.0
var voices := []
var fire_voice: AudioStreamPlayer3D
var pressed_at := -9.0

# ---------------------------------------------------------------- what stands

func build():
	process_priority = -10
	frame = Node3D.new()
	frame.rotation.y = deg_to_rad(tuning.turn)
	add_child(frame)
	for i in PIECES:
		thick.append(0.0)
		heat.append(0.0)
	made(masonry(),null)
	bar = made(ArrayMesh.new(),iron())
	chalk = made(ArrayMesh.new(),plain(CHALK))
	mark = made(ArrayMesh.new(),plain(Color.WHITE,true))
	rack = made(ArrayMesh.new(),iron())
	air = made(ArrayMesh.new(),ShaderMaterial.new())
	air.material_override.shader = preload("res://making/forge_air.gdshader")
	for quiet in [chalk,mark,air]:
		quiet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coal_look = StandardMaterial3D.new()
	coal_look.vertex_color_use_as_albedo = true
	coal_look.vertex_color_is_srgb = true
	coal_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coals = made(embers(),coal_look)
	coals.position = Vector3(tuning.hearth,COALS-.06,0)
	bellows = Node3D.new()
	frame.add_child(bellows)
	bellows.position = Vector3(tuning.hearth+.62,.42,-.02)
	made(lung(),null).reparent(bellows,false)
	flame = Flame.new()
	flame.bed = .20
	flame.tongues = 4
	flame.embers = 7
	flame.smoke = 2
	frame.add_child(flame)
	flame.position = Vector3(tuning.hearth,COALS-.02,-.20)
	lamp = OmniLight3D.new()
	lamp.light_color = Lamps.EMBER
	lamp.omni_range = 6.5
	lamp.omni_attenuation = 1.0
	lamp.light_specular = .2
	lamp.shadow_enabled = false
	lamp.visible = false
	frame.add_child(lamp)
	at_bar = Vector3(tuning.hearth,COALS,0)
	if preload("res://audio/soundscape.gd").audible():
		for i in 4:
			var voice := AudioStreamPlayer3D.new()
			voice.unit_size = 9.0
			voice.max_distance = 60.0
			frame.add_child(voice)
			voices.append(voice)
		fire_voice = AudioStreamPlayer3D.new()
		fire_voice.unit_size = 4.0
		fire_voice.max_distance = 30.0
		fire_voice.stream = preload("res://making/forge/fire.ogg").duplicate()
		fire_voice.stream.loop = true
		fire_voice.volume_db = -40
		frame.add_child(fire_voice)
		fire_voice.position = flame.position
		fire_voice.play()

func made(mesh: Mesh,look: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	if look:
		item.material_override = look
	frame.add_child(item)
	return item

static func iron() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://making/forge.gdshader")
	look.set_shader_parameter("grain",preload("res://world/grain.tres"))
	return look

static func plain(colour: Color,clear:=false) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = colour
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clear:
		look.vertex_color_use_as_albedo = true
		look.vertex_color_is_srgb = true
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.no_depth_test = true
	return look

# The anvil on its block, the hearth and the trough: one mesh, one draw.
func masonry() -> ArrayMesh:
	var f = Forge.new(17)
	# An oak block bound with iron, and an anvil broad enough for this bar.
	f.box(Vector3(0,.21,-.02),Vector3(1.15,.46,.66),OAK)
	for x in [-.46,.46]:
		f.box(Vector3(x,.21,-.02),Vector3(.07,.47,.68),IRON.darkened(.25))
	f.box(Vector3(0,.49,-.02),Vector3(.86,.12,.44),IRON.darkened(.12))
	f.box(Vector3(0,.61,-.02),Vector3(.52,.14,.28),IRON.darkened(.18))
	f.box(Vector3(.06,FACE-.09,-.02),Vector3(1.26,.18,.36),IRON)
	f.box(Vector3(.06,FACE-.008,-.02),Vector3(1.24,.016,.34),IRON.lightened(.22))
	f.stick(Vector3(-.55,FACE-.08,-.02),Vector3(-.98,FACE-.03,-.02),.12,.025,IRON.lightened(.05),8)
	# The hearth: four courses of brick, open toward the anvil and the viewer.
	var x: float = tuning.hearth
	for row in 5:
		for k in 4:
			var shift := .11 if row%2 else 0.0
			for z in [-.40,.36]:
				f.box(Vector3(x-.42+k*.24+shift,.08+row*.145,z),Vector3(.225,.13,.16),f.shade(BRICK,.28))
		for k in 3:
			for side in [-.50,.52]:
				f.box(Vector3(x+side,.08+row*.145,-.24+k*.22),Vector3(.16,.13,.205),f.shade(BRICK,.28))
	f.box(Vector3(x,.36,-.02),Vector3(.98,.66,.66),Color("2b2320"))
	for row in 4:
		for k in 4:
			f.box(Vector3(x-.40+k*.24+(.11 if row%2 else 0.0),.80+row*.135,-.42),Vector3(.225,.125,.14),f.shade(BRICK.darkened(.12+.1*row),.25))
	# The trough: staves, two hoops, and water.
	var t := Vector3(-1.5,0,-(tuning.stand+.35))
	for i in 12:
		var way := i*TAU/12
		f.box(t+Vector3(cos(way)*.31,.26,sin(way)*.31),Vector3(.05,.54,.165),f.shade(OAK,.2),Basis(Vector3.UP,-way))
	for y in [.12,.42]:
		for i in 12:
			var way := i*TAU/12
			f.box(t+Vector3(cos(way)*.34,y,sin(way)*.34),Vector3(.018,.045,.18),IRON,Basis(Vector3.UP,-way))
	f.stick(t+Vector3.UP*.44,t+Vector3.UP*.45,.29,.29,Color("2f4a55"),12)
	# A plank to stand finished heads on.
	var r := rack_at()
	f.box(r+Vector3(0,-.03,0),Vector3(1.45,.05,.34),OAK.lightened(.08))
	for side in [-.62,.62]:
		f.box(r+Vector3(side,-.21,0),Vector3(.09,.34,.28),OAK.darkened(.1))
	return f.finish()

func rack_at() -> Vector3:
	return Vector3(1.5,.36,.80)

func embers() -> ArrayMesh:
	var f = Forge.new(23)
	for i in 46:
		var p := Vector3(f.rng.randf_range(-.40,.40),f.rng.randf_range(-.03,.03),f.rng.randf_range(-.28,.26))
		var hot: float = 1.0-minf(1,Vector2(p.x,p.z*1.3).length()/.42)
		var tone := Color("3a1410").lerp(Color("f0520f"),hot).lerp(Color("ffa637"),maxf(0,hot-.45))
		f.box(p,Vector3.ONE*f.rng.randf_range(.07,.12),tone,Basis.from_euler(Vector3(f.rng.randf(),f.rng.randf()*6,f.rng.randf())),.35)
	return f.finish()

func lung() -> ArrayMesh:
	var f = Forge.new(29)
	f.box(Vector3(.36,.30,0),Vector3(.62,.045,.40),OAK)
	f.box(Vector3(.36,.02,0),Vector3(.62,.045,.40),OAK)
	f.box(Vector3(.38,.16,0),Vector3(.50,.26,.34),Color("7a4a30"))
	f.stick(Vector3(.05,.12,0),Vector3(-.14,.16,0),.05,.03,IRON,7)
	f.stick(Vector3(.62,.31,-.10),Vector3(-.75,.62,-.66),.022,.02,OAK.lightened(.15),6)
	return f.finish()

func _exit_tree():
	if working:
		coast.zoom = kept
		working = false

# ---------------------------------------------------------------- what is told

func show_state(shown: Array,mine: Array,dt: float):
	clock += dt
	since_state += dt
	jolt = move_toward(jolt,0,dt*7)
	if shown.size()<15:
		return
	told = shown
	var fresh_ := state<0
	if shown[0]!=state:
		if shown[0]==Rules.DONE and not fresh_:
			douse(shown[12])
		elif shown[0]==Rules.FIRE and not fresh_:
			burst(Vector3(tuning.hearth,COALS+.05,0),14,.5,.6)
		state = shown[0]
		since_state = 0
	var thickness := Rules.thickness(shown[1])
	var warmth := Rules.heats_of(shown[1])
	# The shape follows quickly, the colour evenly.
	for i in PIECES:
		thick[i] = lerpf(thick[i],thickness[i],1.0 if fresh_ else minf(1,dt*22))
		heat[i] = lerpf(heat[i],warmth[i],1.0 if fresh_ else minf(1,dt*9))
	draught = shown[3]*.01 if fresh_ else move_toward(draught,shown[3]*.01,dt*3)
	heart = shown[2]*.05 if fresh_ else lerpf(heart,shown[2]*.05,minf(1,dt*14))
	if shown[6]!=blows:
		if blows>=0:
			land_blow(shown[7]*.1,shown[8]*.01,shown[9],shown[10])
		blows = shown[6]
	if shown[11]!=pumps:
		if pumps>=0:
			sound("breath",0,1)
			burst(Vector3(tuning.hearth,COALS+.05,0),10,.7,.8)
			jolt = 1
		pumps = shown[11]
	bellows.scale.y = 1.0-.35*sin(clampf(jolt,0,1)*PI)*float(state==Rules.FIRE)
	move_bar(dt,fresh_)
	draw_bar()
	draw_chalk(mine)
	draw_mark(mine)
	if shown[14]!=drawn_rack:
		drawn_rack = shown[14].duplicate(true)
		draw_rack()
	light(dt)
	fly(dt)
	closer(mine.size()>0,dt)

func move_bar(dt: float,at_once: bool):
	var goal := Vector3(-Rules.CENTRE*tuning.piece,FACE,0)
	var tilt := 0.0
	if state==Rules.FIRE:
		goal = Vector3(tuning.hearth-heart*tuning.piece,COALS+.03,.02)
	elif state==Rules.DONE and since_state<1.3:
		# Edge first, and it is the edge that hardens.
		goal = Vector3(-1.72,1.28,-(tuning.stand+.35))
		tilt = -1.32
	at_bar = goal if at_once else at_bar.lerp(goal,minf(1,dt*(9 if state==Rules.DONE else 11)))
	bar.rotation.z = tilt if at_once else lerp_angle(bar.rotation.z,tilt,minf(1,dt*9))
	bar.position = at_bar+Vector3(0,.012*jolt*float(state==Rules.ANVIL),0)

# Where the near face ends, along the bar. The last piece is as long as there
# is metal for, so the end creeps out rather than jumping.
static func outline(shape: Array,piece: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var end := 0
	for i in shape.size():
		if shape[i]>.03:
			end = i
	out.append(Vector2(-.5*piece,shape[0]*TALL))
	for i in end+1:
		var h: float = shape[i]
		if i==end:
			var part_ := clampf(h/.20,.15,1)
			h = maxf(h,.13)
			out.append(Vector2((i-.5+.5*part_)*piece,h*TALL))
			out.append(Vector2((i-.5+part_)*piece,h*.72*TALL))
		else:
			out.append(Vector2(i*piece,h*TALL))
			var next: float = maxf(shape[i+1],.13)
			out.append(Vector2((i+.5)*piece,(h+next)*.5*TALL))
	return out

# A head seen from above is what the near face shows: a wedge. The thinner it
# is beaten the wider it spreads away from the viewer, as an edge does.
static func solid(batch: SurfaceTool,shape: Array,warm: Array,flaws: Array,piece: float,offset: Vector3,eye: bool,glint:=Vector2(-9,0)):
	var line := outline(shape,piece)
	var tone := func(x: float,lit: float,cut: float) -> Color:
		var k := clampf(x/piece,0,PIECES-1.0)
		var a := floori(k)
		var warmth: float = lerpf(warm[a],warm[mini(a+1,PIECES-1)] if shape[mini(a+1,PIECES-1)]>.03 else warm[a],k-a)
		return Color(clampf(warmth*.5,0,1),clampf(lit+glint.y*maxf(0,1-absf(k-glint.x)/.8),0,1),cut)
	var back := func(h: float) -> float: return -lerpf(.34,.14,clampf(h/TALL/.9,0,1))+NEAR
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var za: float = back.call(a.y)
		var zb: float = back.call(b.y)
		face(batch,[Vector3(a.x,0,NEAR),Vector3(b.x,0,NEAR),Vector3(b.x,b.y,NEAR),Vector3(a.x,a.y,NEAR)],[tone.call(a.x,.30,0),tone.call(b.x,.30,0),tone.call(b.x,.45,0),tone.call(a.x,.45,0)],offset)
		face(batch,[Vector3(a.x,a.y,NEAR),Vector3(b.x,b.y,NEAR),Vector3(b.x,b.y,zb),Vector3(a.x,a.y,za)],[tone.call(a.x,.95,0),tone.call(b.x,.95,0),tone.call(b.x,.80,0),tone.call(a.x,.80,0)],offset)
	for closing in [line[0],line[line.size()-1]]:
		var z: float = back.call(closing.y)
		face(batch,[Vector3(closing.x,0,NEAR),Vector3(closing.x,0,z),Vector3(closing.x,closing.y,z),Vector3(closing.x,closing.y,NEAR)],[tone.call(closing.x,.4,0),tone.call(closing.x,.4,0),tone.call(closing.x,.5,0),tone.call(closing.x,.5,0)],offset)
	# Flaws: a dark line up the near face and over the top.
	for flaw_ in flaws:
		var x: float = flaw_[0]*piece
		var h: float = shape[flaw_[0]]*TALL
		var wide: float = .012 if flaw_[1] else .0035
		var dark := Color(0,0,1.0 if flaw_[1] else .75)
		for k in 3:
			var y0 := h*k/3.0
			var y1 := h*(k+1)/3.0
			var j0 := (.012 if k%2 else -.012)
			var j1 := -j0
			face(batch,[Vector3(x+j0-wide,y0,NEAR+.004),Vector3(x+j0+wide,y0,NEAR+.004),Vector3(x+j1+wide,y1,NEAR+.004),Vector3(x+j1-wide,y1,NEAR+.004)],[dark,dark,dark,dark],offset)
		face(batch,[Vector3(x-wide,h+.004,NEAR),Vector3(x+wide,h+.004,NEAR),Vector3(x+wide*3,h+.004,-.02),Vector3(x+wide,h+.004,-.02)],[dark,dark,dark,dark],offset)
	if eye:
		# The hole the haft goes through, on the near face.
		var ring := []
		for i in 8:
			ring.append(Vector3(1.0*piece+cos(i*TAU/8)*.085,shape[1]*TALL*.5+sin(i*TAU/8)*.075,NEAR+.006))
		for i in range(1,7):
			face(batch,[ring[0],ring[i],ring[i+1],ring[i+1]],[Color(0,0,.95),Color(0,0,.95),Color(0,0,.95),Color(0,0,.95)],offset)

static func face(batch: SurfaceTool,p: Array,c: Array,offset: Vector3):
	var n: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
	if n.z+n.y*.5<0:
		n = -n
	for i in [0,1,2,0,2,3]:
		batch.set_color(c[i])
		batch.set_normal(n)
		batch.add_vertex(p[i]+offset)

func flaws() -> Array:
	var out := []
	for i in PIECES:
		if told[5]&(1<<i):
			out.append([i,true])
		elif told[4]&(1<<i):
			out.append([i,false])
	return out

func draw_bar():
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	solid(batch,thick,heat,flaws(),tuning.piece,Vector3.ZERO,state==Rules.DONE and since_state>1.3)
	bar.mesh.clear_surfaces()
	batch.commit(bar.mesh)

# The heads made before, one behind the other on the plank, to look back at.
func draw_rack():
	rack.mesh.clear_surfaces()
	if drawn_rack.is_empty():
		return
	var cold := []
	for i in PIECES:
		cold.append(0.0)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in drawn_rack.size():
		var shape: Array = drawn_rack[k].map(func(v): return v*.01*.55)
		while shape.size()<PIECES:
			shape.append(0.0)
		solid(batch,shape,cold,[],tuning.piece*.52,rack_at()+Vector3(-.58+k*.72,.0,0),false)
	batch.commit(rack.mesh)

# ---------------------------------------------------------------- the chalk

func ribbon(batch: SurfaceTool,a: Vector2,b: Vector2,wide: float,z: float,colour:=Color.WHITE):
	var side := (b-a).orthogonal().normalized()*wide*.5
	for p in [a-side,a+side,b+side,a-side,b+side,b-side]:
		batch.set_color(colour)
		batch.add_vertex(Vector3(p.x,p.y,z))

func draw_chalk(_mine: Array):
	chalk.visible = state!=Rules.DONE or since_state>1.3
	chalk.position = bar.position
	if chalk.mesh.get_surface_count():
		return
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := outline(Rules.CHALK,tuning.piece)
	var last := line[line.size()-1]
	line.append(Vector2(last.x,-.006))
	line.insert(0,Vector2(line[0].x,-.006))
	for i in line.size()-1:
		ribbon(batch,line[i],line[i+1],.017,NEAR+.012)
	batch.commit(chalk.mesh)

# A hammer in chalk over the place it would fall: higher and larger the harder
# it is meant. Drawn from the cursor itself, so it never lags behind the hand.
func intent(mine: Array) -> Array:
	if mine.size()<3:
		return [0,0.0,0.0]
	if not coast.is_physics_processing():
		return mine
	var size: Vector2 = coast.get_viewport().get_visible_rect().size
	return Rules.point_of(coast.screen_heading(coast.get_viewport().get_mouse_position()-size*.5,size.y),tuning,true)

func draw_mark(mine: Array):
	mark.mesh.clear_surfaces()
	var want := intent(mine)
	if want[0]!=1 or state!=Rules.ANVIL:
		return
	mark.position = bar.position
	var x: float = want[1]*tuning.piece
	var w: float = want[2]
	var line := outline(thick,tuning.piece)
	var last := line[line.size()-1]
	if x>last.x+tuning.piece*.25:
		mark_end(last,w)
		return
	var i := clampi(roundi(want[1]),0,PIECES-1)
	var top: float = thick[i]*TALL
	var y := top+lerpf(.05,.36,w)
	var size := lerpf(.055,.125,w)
	var ink := Color(CHALK,.92)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The head, its haft, and where it comes down.
	var z := NEAR+.02
	ribbon(batch,Vector2(x-size*.62,y+size*.8),Vector2(x+size*.62,y+size*.8),size*1.6,z,ink)
	ribbon(batch,Vector2(x,y+size*1.5),Vector2(x,y+size*3.4),size*.42,z,ink)
	ribbon(batch,Vector2(x,y),Vector2(x,top),.010,z,Color(ink,.75))
	var reach := lerpf(tuning.piece*1.4,tuning.piece*.55,smoothstep(.3,.65,w))
	ribbon(batch,Vector2(x-reach,top+.012),Vector2(x+reach,top+.012),.016,z,ink)
	batch.commit(mark.mesh)

# The same hammer on its side, when it is meant for the end of the bar.
func mark_end(end: Vector2,w: float):
	var size := lerpf(.055,.125,w)
	var x := end.x+lerpf(.05,.36,w)
	var y := maxf(end.y*.5,.05)
	var ink := Color(CHALK,.92)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := NEAR+.02
	ribbon(batch,Vector2(x+size*.8,y-size*.62),Vector2(x+size*.8,y+size*.62),size*1.6,z,ink)
	ribbon(batch,Vector2(x+size*.8,y+size*.62),Vector2(x+size*.8,y+size*2.4),size*.42,z,ink)
	ribbon(batch,Vector2(end.x,y),Vector2(x,y),.010,z,Color(ink,.75))
	ribbon(batch,Vector2(end.x+.012,-.01),Vector2(end.x+.012,maxf(end.y,.08)+.03),.016,z,ink)
	batch.commit(mark.mesh)

# ---------------------------------------------------------------- light and air

func light(_dt: float):
	var busy: bool = told[13]>0
	var hot: float = heat.max()
	var fire := (.35+.65*draught)*(1.0 if state==Rules.FIRE and busy else .45)
	flame.burn(clampf(.30+fire*.7,0,1))
	coal_look.albedo_color = Color.WHITE*lerpf(.8,1.7,clampf(fire+.05*sin(clock*9),0,1))
	# One light, and only while there is something to light: it goes with the iron.
	var strength := 0.0
	var night := clampf(.25+1.1*float(coast.lamps.dark) if coast.get("lamps") else 1.0,0,1.2)
	if busy:
		strength = 1.1+2.4*draught if state==Rules.FIRE else maxf(0,hot-.25)*3.2
	strength = (strength+jolt*.9)*night*(1+.08*sin(clock*17)+.05*sin(clock*31))
	lamp.visible = strength>.05
	lamp.light_energy = strength
	lamp.position = Vector3(tuning.hearth,COALS+.55,.1) if state==Rules.FIRE else bar.position+Vector3(.75,.55,.25)
	if fire_voice:
		fire_voice.volume_db = lerpf(-22,-6,fire) if busy else -26.0
		fire_voice.pitch_scale = lerpf(.85,1.2,draught)
	# White iron spits.
	if state==Rules.FIRE and hot>1.0 and int(clock*20)!=int((clock-.0167)*20):
		var i := heat.find(hot)
		burst(bar.position+Vector3(i*tuning.piece,.08,.05),5,1.0,1.0)

func burst(from: Vector3,count: int,speed: float,warm: float):
	for i in count:
		if specks.size()>=120:
			specks.pop_front()
		var way := Vector3(randf_range(-1,1),randf_range(.4,1.5),randf_range(-.3,1.1))
		specks.append([from,way*speed*randf_range(1.2,3.8),0.0,randf_range(.25,.75),Color(1,lerpf(.62,1,warm*randf()),lerpf(.15,.6,warm*randf()),0),randf_range(.010,.021),false])

func steam(from: Vector3,count: int,thickness: float):
	for i in count:
		specks.append([from+Vector3(randf_range(-.2,.2),0,randf_range(-.2,.2)),Vector3(randf_range(-.2,.3),randf_range(.5,1.5),randf_range(-.2,.2)),-i*.05,randf_range(1.2,2.4),Color(.86,.89,.92,thickness),randf_range(.16,.34),true])

func fly(dt: float):
	var eye: Basis = coast.camera.global_basis if coast.camera.is_inside_tree() else Basis.IDENTITY
	var turn := frame.global_basis.inverse()
	var right := turn*eye.x
	var up := turn*eye.y
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The shine round hot iron.
	for i in PIECES:
		var shine := smoothstep(.40,.95,heat[i])*float(state!=Rules.DONE)
		if shine>.02 and thick[i]>.03:
			puff(batch,bar.position+Vector3(i*tuning.piece,thick[i]*TALL*.5,.02),right,up,.24,Color(.55*shine,.22*shine,.05*shine,0),1)
	var living := []
	for s in specks:
		s[2] += dt
		if s[2]>s[3]:
			continue
		living.append(s)
		if s[2]<0:
			continue
		var age: float = s[2]/s[3]
		if s[6]:
			s[0] += s[1]*dt
			s[1] *= 1-dt*.9
			# Hiding nothing at all would mean it is light (forge_air.gdshader), and
			# the last wisp would flash white.
			var hides: float = s[4].a*(1-age)*minf(1,age*8)
			if hides>.01:
				puff(batch,s[0],right,up,s[5]*(1+age*2.2),Color(s[4],hides),1)
		else:
			s[0] += s[1]*dt
			s[1].y -= 6.5*dt
			if s[0].y<.03 and s[1].y<0:
				s[1] = Vector3(s[1].x*.5,-s[1].y*.35,s[1].z*.5)
			var along_: Vector3 = s[1]*.030
			var side: Vector3 = along_.cross(turn*eye.z).normalized()*s[5]
			var c: Color = s[4]*(1-age*age)
			c.a = 0
			for p in [[-along_-side,Vector2(0,0)],[along_-side,Vector2(0,1)],[along_+side,Vector2(1,1)],[-along_-side,Vector2(0,0)],[along_+side,Vector2(1,1)],[-along_+side,Vector2(1,0)]]:
				batch.set_color(c)
				batch.set_uv(Vector2(0,0))
				batch.set_uv2(p[1])
				batch.add_vertex(s[0]+p[0])
	specks = living
	air.mesh.clear_surfaces()
	batch.commit(air.mesh)

func puff(batch: SurfaceTool,at_: Vector3,right: Vector3,up: Vector3,size: float,colour: Color,soft: float):
	for p in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		batch.set_color(colour)
		batch.set_uv(Vector2(soft,0))
		batch.set_uv2(p)
		batch.add_vertex(at_+right*(p.x*2-1)*size+up*(p.y*2-1)*size)

# ---------------------------------------------------------------- what happens

func land_blow(place: float,weight: float,fell: int,together: int):
	var i := clampi(roundi(place),0,PIECES-1)
	while i>0 and thick[i]<=.06:
		i -= 1
	place = minf(place,i+.5)
	var hot: float = heat[i]
	var from := Vector3((place-Rules.CENTRE)*tuning.piece,FACE+thick[i]*TALL,.05)
	jolt = lerpf(.25,1,weight)
	if fell!=Rules.DULL:
		burst(from,roundi(lerpf(3,46,weight*weight)*smoothstep(.25,.75,hot)),lerpf(.45,1.15,weight),hot)
	# Thin iron rings higher. Two hammers in time climb a scale together.
	var pitch := lerpf(1.22,.92,clampf(thick[i]/1.2,0,1))
	if together>0:
		pitch = [1.0,1.125,1.25,1.5,1.667,1.5,1.25,1.125][together%8]
	match fell:
		Rules.TAP: sound("tap",lerpf(-6,0,weight*2),pitch)
		Rules.DULL: sound("dull",0,randf_range(.95,1.05))
		Rules.CRACK: sound("crack",0,1)
		Rules.CLOSED:
			sound("blow",0,1.0)
			sound("tap",0,1.5)
			burst(from,30,1.3,1)
		_: sound("blow",lerpf(-9,0,weight),pitch)

func douse(how: int):
	var from := Vector3(-1.5,.5,-(tuning.stand+.35))
	steam(from,22 if how==Rules.HARD else (14 if how==Rules.GOOD else 4),.5 if how==Rules.HARD else .36)
	sound(["quench_good","quench_cold","quench_good","quench_hot"][how],0,1)

func sound(name_: String,gain: float,pitch: float):
	for voice in voices:
		if not voice.playing:
			voice.stream = load("res://making/forge/"+name_+".ogg")
			voice.volume_db = gain
			voice.pitch_scale = pitch
			voice.position = bar.position+Vector3(.6,.2,0)
			voice.play()
			return

# Your own hammer leaves your hand's height at once; what it does is told later.
func pressed():
	pressed_at = clock

# ---------------------------------------------------------------- a closer look

# The camera comes nearer while you are at it and goes back when you stop. It
# is the same camera and the same angle, so the cursor means what it meant.
func closer(at_it: bool,dt: float):
	if at_it and not working:
		kept = coast.zoom if closeness<=0 else kept
		working = true
	closeness = move_toward(closeness,1.0 if at_it else 0.0,dt/.9)
	draw_near()

func draw_near():
	if working:
		coast.zoom = lerpf(kept,CLOSE,smoothstep(0,1,closeness))
		if closeness<=0:
			working = false

# Before the camera is placed: a turn of the wheel puts the zoom back in its
# usual range for a moment, and that moment should never be drawn.
func _process(_dt: float):
	draw_near()

# ---------------------------------------------------------------- in the hand

func tool(name_: String) -> Node3D:
	var thing := Node3D.new()
	var f = Forge.new(31)
	match name_:
		"hammer":
			f.stick(Vector3(0,0,.12),Vector3(0,0,-.46),.018,.015,OAK.lightened(.2),7)
			f.box(Vector3(0,-.02,-.47),Vector3(.085,.21,.085),IRON.lightened(.15))
		"sledge":
			f.stick(Vector3(0,0,.30),Vector3(0,0,-.60),.020,.017,OAK.lightened(.2),7)
			f.box(Vector3(0,-.02,-.61),Vector3(.11,.26,.11),IRON.lightened(.08))
		"tongs":
			for side in [-1.0,1.0]:
				f.stick(Vector3(.02*side,0,.14),Vector3(-.012*side,0,-.34),.010,.010,IRON,5)
				f.stick(Vector3(-.012*side,0,-.34),Vector3(.03*side,0,-.50),.013,.012,IRON,5)
		_:
			f.stick(Vector3(0,0,.1),Vector3(0,0,-.5),.02,.018,OAK,6)
	var item := MeshInstance3D.new()
	item.mesh = f.finish()
	thing.add_child(item)
	return thing
