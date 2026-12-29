extends Node3D

# SPOILERS. How that looks and sounds which upper.gd decides, and a little that is only for
# show: the fire at the Open Camp, laid, burning or out; the mist off two stones in Mudpool
# and the third, which is an eye; the humming of the cords at the Argument; and what a stone
# by Longreach says, over the stone. Client only.

const Upper = preload("res://upper.gd")
const Flame = preload("res://world/pieces/flame.gd")
const Forge = preload("res://world/pieces/forge.gd")
const Marks = preload("res://world/pieces/upper.gd")
const Speech = preload("res://speech.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const CORDS := Vector2(4640,8330)
const HUMS := 34.0              # metres
const BREATH := 15.0            # seconds from one to the next
const HOUR := 250.0             # seconds in an hour of the world (clock.gd DAY)
const LIFT := -.35              # how far the eye's stone stands out of the water, shut

var coast
var fire := 0.0                 # as told
var eye := 0.0
var glow := 0.0
var open := 0.0
var flame: MeshInstance3D
var laid: MeshInstance3D
var ashes: MeshInstance3D
var stone: Node3D
var ball: Node3D
var lids := []
var mists := []
var hum: AudioStreamPlayer3D
var layer := CanvasLayer.new()    # over the world, under the panels
var bubble                      # speech.gd
var mouth := Node3D.new()       # what it hangs over
var _crackle: AudioStreamPlayer3D
var _turn := 0.0
var _breath := -1
var _still := 0.0               # playing alone: how long somebody has stood by a stone,
var _asked := false             # and whether it has thought about answering this time
var _since := 0.0

func build(owner_):
	coast = owner_
	var at: Vector2 = Upper.camp()
	var ground: Vector3 = coast.land.at(at.x,at.y)
	flame = Flame.new()
	flame.name = "_Flame"
	flame.bed = .46
	flame.tongues = 6
	flame.embers = 11
	flame.smoke = 5
	flame.position = ground+Vector3(0,.07,0)
	add_child(flame)
	flame.burn(0.0)
	laid = thing(wood(),Forge.paint(),ground)
	ashes = thing(cinders(),Forge.paint(),ground)
	for p in Upper.DATA.island.west:
		var mist: MeshInstance3D = Flame.new()
		mist.bed = .95
		mist.tongues = 0
		mist.embers = 0
		mist.smoke = 6            # as much as a kettle
		mist.position = Vector3(p.x-.3,.65,-p.y)
		add_child(mist)
		mist.visibility_range_end = 0.0
		mist.burn(0.0)
		mists.append(mist)
	at = Upper.island()
	stone = Node3D.new()
	stone.position = Vector3(at.x,LIFT,-at.y)
	add_child(stone)
	ball = Node3D.new()
	stone.add_child(ball)
	thing(pupil(),glass(),Vector3.ZERO,ball).scale = Vector3.ONE*1.42
	for s in [1.0,-1.0]:
		var lid := thing(Marks.dome(1.62,s),Marks.rock(),Vector3.ZERO,stone)
		lids.append(lid)
	add_child(layer)
	layer.layer = -1
	mouth.set_script(preload("res://upper_mouth.gd"))
	add_child(mouth)
	stone.visible = false

func thing(mesh: Mesh,look: Material,at: Vector3,under: Node=null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	node.visibility_range_end = 130.0
	(under if under else self).add_child(node)
	return node

# What the server or the solo game says, for somebody at p.
func told(p: Vector2,how: float):
	var by_fire: bool = p.distance_to(Upper.camp())<Upper.SEEN
	fire = how if by_fire else 0.0
	eye = 0.0 if by_fire else how

func light_point() -> Vector3:
	return flame.global_position+Vector3.UP*(.5+.6*glow)

func offer(motion) -> String:
	return Upper.offer(motion.point,motion.storey,fire)

func advance(dt: float):
	var p: Vector2 = coast.motion.point
	var near: bool = p.distance_to(Upper.camp())<Upper.SEEN
	var wanted: float = inverse_lerp(Upper.ALIGHT,1.0,fire) if fire>Upper.ALIGHT else 0.0
	glow = move_toward(glow,wanted,dt*.6) if near else wanted
	flame.visible = glow>.01 and near
	if flame.visible:
		flame.scale = Vector3.ONE*lerpf(.35,1.0,glow)
		flame.burn(glow)
	laid.visible = near and (fire<=0 or fire>Upper.ALIGHT)
	ashes.visible = near and fire>0
	crackle(near)
	lie_in_wait(p,dt)
	sing(p)
	answer(p,dt)

func crackle(near: bool):
	if near and glow>.1 and Soundscape.audible():
		if not _crackle:
			_crackle = AudioStreamPlayer3D.new()
			_crackle.stream = preload("res://making/forge/fire.ogg").duplicate()
			_crackle.stream.loop = true
			_crackle.unit_size = 5.0
			_crackle.max_distance = 34.0
			_crackle.position = flame.position
			add_child(_crackle)
			_crackle.play()
		_crackle.volume_db = lerpf(-16.0,-2.0,glow)
	elif _crackle:
		_crackle.queue_free()
		_crackle = null

# ---------------------------------------------------------------- in Mudpool

func lie_in_wait(p: Vector2,dt: float):
	var away := p.distance_to(Upper.island())
	stone.visible = away<120.0
	# In, and then out for a third of the time. By the world's own hour, so that everybody sees
	# the same one.
	var t: float = coast.clock.hour*HOUR/BREATH
	var phase := fposmod(t,1.0)
	var out := smoothstep(0.0,.10,phase)*(1.0-smoothstep(.20,.42,phase))
	for k in mists.size():
		mists[k].visible = away<520.0 and out>.01
		if mists[k].visible:
			mists[k].burn(out*(2.6 if k==0 else 2.1))
	if away<60.0 and int(t)!=_breath:
		_breath = int(t)
		if coast.sea and coast.sea.ripples:
			for q in Upper.DATA.island.west:
				coast.sea.ripples.drop(q+Vector2(-1.3,-.5),1.0,.16)
	if away>90.0:
		return
	open = move_toward(open,eye,dt*.8)
	ball.visible = open>.01
	# It rises a little to look.
	stone.position.y = LIFT+.62*smoothstep(0.0,.6,open)+.03*sin(t*TAU)
	lids[0].rotation.x = -smoothstep(0.0,1.0,open)*.80
	lids[1].rotation.x = smoothstep(0.0,1.0,open)*.42
	if open<=.01:
		return
	var who := Vector3(p.x,1.4,-p.y)
	if coast.net and coast.net.get("others"):
		for actor in coast.net.others.values():
			if is_instance_valid(actor) and actor.visible and actor.global_position.distance_to(stone.position)<who.distance_to(stone.position):
				who = actor.global_position+Vector3.UP*1.4
	var way := who-stone.position
	# Slowly, and it is never quite there.
	_turn = lerp_angle(_turn,atan2(way.x,way.z),1.0-exp(-dt*.55))
	stone.rotation.y = _turn
	ball.rotation.y = .10*sin(t*2.3)
	ball.rotation.x = -clampf(atan2(way.y,Vector2(way.x,way.z).length()),-.2,.5)

# ---------------------------------------------------------------- the Argument

# Seven winds in twenty cords. Lower when the sky closes, which it does before it rains.
func sing(p: Vector2):
	var away := p.distance_to(CORDS)
	if away>HUMS or not Soundscape.audible():
		if hum:
			hum.queue_free()
			hum = null
		return
	if not hum:
		hum = AudioStreamPlayer3D.new()
		hum.stream = drone()
		hum.unit_size = 9.0
		hum.max_distance = HUMS+4.0
		hum.panning_strength = .5
		hum.position = coast.land.at(CORDS.x,CORDS.y)+Vector3(0,2.2,0)
		add_child(hum)
		hum.play()
	hum.pitch_scale = note(coast.weather.cloud,coast.weather.fall)
	var blows: float = clampf(coast.weather.wind.length()/6.0,.25,1.0)
	hum.volume_db = lerpf(-22.0,-9.0,blows)+2.0*sin(Time.get_ticks_msec()*.0007)

static func note(cloud: float,fall: float) -> float:
	return lerpf(1.06,.70,smoothstep(.45,.95,maxf(cloud,fall)))

static var _drone: AudioStreamWAV
static func drone() -> AudioStreamWAV:
	if _drone:
		return _drone
	# Two seconds that meet themselves: every tone goes round a whole number of times.
	const RATE := 11025
	var many := RATE*2
	var data := PackedByteArray()
	data.resize(many*2)
	var tones := [[196,.30],[197,.24],[294,.16],[393,.13],[491,.07],[788,.05],[1181,.025]]
	for i in many:
		var t := float(i)/many*TAU
		var v := 0.0
		for tone in tones:
			v += tone[1]*sin(t*tone[0])
		v *= .72+.28*sin(t)*sin(t*2.0)
		data.encode_s16(i*2,int(clampf(v,-1,1)*24000))
	_drone = AudioStreamWAV.new()
	_drone.format = AudioStreamWAV.FORMAT_16_BITS
	_drone.mix_rate = RATE
	_drone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_drone.loop_end = many
	_drone.data = data
	return _drone

# ---------------------------------------------------------------- the stones

# Something is said by the stone somebody is standing at.
func speak(line: String):
	var p: Vector2 = coast.motion.point
	var at: Array = Upper.DATA.stones.at
	var one: Vector2 = at[0] if p.distance_to(at[0])<p.distance_to(at[1]) else at[1]
	mouth.position = coast.land.at(one.x,one.y)+Vector3(0,.9,.9)
	if not bubble:
		bubble = Speech.new()
		layer.add_child(bubble)
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color("2b2f2ee8")
		edge.set_corner_radius_all(3)
		edge.content_margin_left = 14
		edge.content_margin_right = 14
		edge.content_margin_top = 6
		edge.content_margin_bottom = 7
		bubble.add_theme_stylebox_override("normal",edge)
		bubble.add_theme_color_override("font_color",Color("d8d6cb"))
		bubble.tail.color = Color("2b2f2ee8")
	bubble.speak(line)

# Playing alone: stand there for a while, and once in a great while it is as if somebody stood
# at the other one.
const LISTENS := 16.0
const SELDOM := .22
const APART := 1500.0
func answer(p: Vector2,dt: float):
	if bubble and bubble.remaining>0:
		bubble.remaining -= dt
		bubble.follow(mouth if bubble.remaining>0 else null,coast.camera,[])
	if coast.net:
		return
	_since += dt
	var by: bool = Upper.across(p,coast.motion.storey).is_finite()
	if not by:
		_still = 0.0
		_asked = false
		return
	_still = _still+dt if coast.motion.velocity.length()<.2 else 0.0
	if _still>LISTENS and not _asked:
		_asked = true
		if _since>APART and randf()<SELDOM:
			_since = 0.0
			speak(Upper.DATA.stones.said.pick_random())

# ---------------------------------------------------------------- made here

# Dry sticks below, split wood over them, and a curl of birch bark showing.
static func wood() -> ArrayMesh:
	var g := Forge.new(501)
	for i in 14:
		var a := i*TAU/14
		var out := Vector3(cos(a),0,sin(a))
		g.stick(out*.30+Vector3(0,.04,0),-out*.03+Vector3(0,.26,0),.014,.010,Color("7a6549"),4)
	for i in 7:
		var a := i*TAU/7+.3
		var out := Vector3(cos(a),0,sin(a))
		g.stick(out*.48+Vector3(0,.05,0),-out*.05+Vector3(0,.56+.05*(i%3),0),.062,.050,Color("8a6a48") if i%2 else Color("9c7d57"),6)
		g.disc(out*.485+Vector3(0,.045,0),(out-Vector3(0,.8,0)).normalized(),.06,Color("c9a877"),6)
	g.box(Vector3(.12,.10,.30),Vector3(.22,.02,.12),Color("e4ddca"),Basis(Vector3.RIGHT,.6))
	return g.finish()

static func cinders() -> ArrayMesh:
	var g := Forge.new(502)
	for i in 12:
		var a := i*TAU/12
		var b := (i+1)*TAU/12
		g.plate(Vector3(0,.075,0),Vector3(cos(a),0,sin(a))*.50+Vector3(0,.03,0),Vector3(cos(b),0,sin(b))*.50+Vector3(0,.03,0),Vector3(0,.075,0),Vector3.UP,Color("8c8983").darkened(.12*(i%3)))
	for i in 6:
		var a := i*2.3
		g.stick(Vector3(cos(a)*.44,.06,sin(a)*.44),Vector3(cos(a+.5)*.12,.10,sin(a+.5)*.12),.045,.022,Color("211d1a"),5)
	return g.finish()

# As large as a head. Amber, with a bar across it, the way a goat's is, or a toad's.
static func pupil() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 40
	const ROWS := 28
	for j in ROWS+1:
		for i in COLS+1:
			var v := Vector3(0,0,1.0).rotated(Vector3.RIGHT,(float(j)/ROWS-.5)*PI*.96).rotated(Vector3.UP,(float(i)/COLS-.5)*PI*.98)
			var far := Vector2(v.x*.86,v.y).length()
			var c := Color("c98a2a").lerp(Color("6a4413"),smoothstep(.12,.62,far)).lerp(Color("2a2416"),smoothstep(.60,.70,far))
			c = c.lerp(Color("e8bf5a"),.45*maxf(0.0,sin(atan2(v.y,v.x)*17.0))*smoothstep(.60,.30,far))
			c = c.lerp(Color("0b0a08"),smoothstep(1.08,.92,sqrt(pow(v.x/.46,2)+pow(v.y/.15,2))))
			# A light in it that is nobody's.
			c = c.lerp(Color("fff6dc"),smoothstep(.085,.05,Vector2(v.x+.20,v.y-.24).length()))
			st.set_color(c)
			st.set_normal(v)
			st.add_vertex(v)
	for j in ROWS:
		for i in COLS:
			var k := j*(COLS+1)+i
			for n in [k,k+1,k+COLS+2,k,k+COLS+2,k+COLS+1]:
				st.add_index(n)
	return st.commit()

static func glass() -> StandardMaterial3D:
	var it := StandardMaterial3D.new()
	it.vertex_color_use_as_albedo = true
	it.vertex_color_is_srgb = true
	it.roughness = .12
	it.cull_mode = BaseMaterial3D.CULL_DISABLED
	# It can be made out at midnight, and no more than that.
	it.emission_enabled = true
	it.emission = Color("c98a2a")
	it.emission_energy_multiplier = .24
	return it
