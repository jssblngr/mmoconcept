extends "res://making/view.gd"

# How an ash looks and sounds from first cut to split log (felling.gd says what
# it is doing). The trunk is drawn from the cuts themselves, so the notch on
# screen is the notch. Chips lie on the side they were cut from, which tells
# the depth of a cut on the far side too.

const Felling = preload("res://making/felling.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const CUT := .72             # height of the axe work
const NECK := 1.5            # the part of the trunk drawn from the cuts ends here
const RING := Felling.RING
const GIRTH := Felling.GIRTH
const BARK := "cfc6b2"
const MOSS := "8f9468"
const WOOD := "ecd29a"
const HEART := "c79b62"
const CHIPS := 90

static var _bark: ShaderMaterial
static var _leaves: ShaderMaterial
static var _veil: ShaderMaterial
static var _crowns := {}
static var _boles := {}

var stump: MeshInstance3D
var upper: Node3D            # everything above the cut
var neck: MeshInstance3D
var bole: MeshInstance3D
var crown: MeshInstance3D
var chip: MeshInstance3D     # the loose one
var litter: MultiMeshInstance3D
var halves := []             # the two sides of the split
var wedge: MeshInstance3D
var scraps: Node3D
var flying: CPUParticles3D
var dust: CPUParticles3D
var leaf: CPUParticles3D
var rag: Node3D

var deep := PackedFloat32Array()
var drawn_cuts := []
var state := -1
var look := -1
var blows := -1
var knocks := -1
var crashes := -1
var alarm := 0
var strewn := 0
var bounce := 9.0            # seconds since it hit the ground
var jolt := 9.0              # seconds since a blow
var jolt_way := Vector3.ZERO
var split_drawn := -1.0
var age := 0.0
var opened := 0.0            # how far the trunk has faded above the cut
var glow := 0.0
var aside := 0.0             # how far it has thinned for somebody at another tree
var zoomed := 0.0            # where the camera is while this view has it, else 0
var woken := 0               # the most it has stirred while they were at it
var kept := 18.0             # their own zoom, given back afterwards
var thinned := 0.0           # how much of the crown is out of the way
var wind := Vector2.ZERO
var rng := RandomNumberGenerator.new()

func build():
	rng.seed = hash(id)
	deep.resize(RING)
	if not _bark:
		_bark = ShaderMaterial.new()
		_bark.shader = preload("res://making/felling_bark.gdshader")
		_veil = ShaderMaterial.new()
		_veil.shader = preload("res://making/felling_veil.gdshader")
		_leaves = ShaderMaterial.new()
		_leaves.shader = preload("res://making/felling_leaves.gdshader")
		_leaves.set_shader_parameter("atlas",preload("res://art/sprays.png"))
	stump = piece(self)
	stump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	upper = Node3D.new()
	add_child(upper)
	neck = piece(upper)
	bole = piece(upper)
	crown = MeshInstance3D.new()
	crown.material_override = _leaves
	upper.add_child(crown)
	chip = piece(self)
	chip.mesh = sliver(1.75,"f6e0ac",1.32)
	chip.material_override = plain("fff0b0")
	chip.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# A dark edge, so it stands out from the wood and the grass alike.
	var edge := MeshInstance3D.new()
	edge.mesh = sliver(1.75,"f6e0ac",1.32)
	edge.scale = Vector3(1.2,1.9,1.18)
	edge.material_override = plain("4a2a12")
	edge.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.material_override.cull_mode = BaseMaterial3D.CULL_FRONT
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chip.add_child(edge)
	chip.material_override.cull_mode = BaseMaterial3D.CULL_BACK
	# Never hidden, not even by whoever is standing in front of it.
	for item in [edge,chip]:
		var m: StandardMaterial3D = item.material_override
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		m.render_priority = 11 if item==chip else 10
	chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chip.hide()
	litter = MultiMeshInstance3D.new()
	litter.multimesh = MultiMesh.new()
	litter.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	litter.multimesh.mesh = sliver(.7,"d9c096")
	litter.multimesh.instance_count = CHIPS
	litter.multimesh.visible_instance_count = 0
	litter.material_override = _bark
	litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	litter.hide()
	add_child(litter)
	for i in 2:
		halves.append(piece(self))
	wedge = land.part(self,PrismMesh.new(),Vector3.ZERO,Vector3(.16,.3,.12),"59626b")
	wedge.rotation.z = PI
	wedge.hide()
	scraps = Node3D.new()
	add_child(scraps)
	flying = burst(14,.75,sliver(.6),_bark,3.4)
	dust = burst(40,1.7,puff(),haze(),1.9)
	dust.gravity = Vector3(0,.25,0)
	leaf = burst(34,3.4,leaf_mesh(),plain("9fae4c"),1.6)
	leaf.gravity = Vector3(0,-1.1,0)
	leaf.damping_min = .6
	leaf.damping_max = 1.4
	stones()
	if tuning.get("keeper",false):
		brushwood()
	if tuning.has("rag"):
		pennant()
	voices()

func piece(parent: Node3D) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.material_override = _bark
	parent.add_child(item)
	return item

func plain(paint: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(paint)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m

func haze() -> StandardMaterial3D:
	var m := plain("c9b48e")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = .34
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = soft_dot()
	return m

static func soft_dot() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5,.5)
	t.fill_to = Vector2(1,.5)
	t.gradient = Gradient.new()
	t.gradient.set_color(0,Color(1,1,1,1))
	t.gradient.set_color(1,Color(1,1,1,0))
	return t

func puff() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(1.5,1.5)
	return q

func leaf_mesh() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(.16,.09)
	return q

func burst(count: int,life: float,mesh: Mesh,paint: Material,fast: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = .95
	p.amount = count
	p.lifetime = life
	p.mesh = mesh
	p.material_override = paint
	p.direction = Vector3.UP
	p.spread = 55
	p.initial_velocity_min = fast*.45
	p.initial_velocity_max = fast
	p.angle_max = 360
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.scale_amount_min = .6
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.hide()
	p.finished.connect(p.hide)
	add_child(p)
	return p

# ---------------------------------------------------------------- what is told

func show_state(shown: Array,mine: Array,dt: float):
	age += dt
	jolt += dt
	bounce += dt
	var now: int = shown[0]
	wind = shown[3]
	if shown[1]!=look:
		look = shown[1]
		dress()
	if now==Felling.STANDING:
		standing(shown,mine)
	else:
		down(shown,now)
	if now!=state:
		if state>=0:
			changed(now,shown)
		state = now
	see_through(now,mine,dt)
	closer(shown,mine,dt)
	if rag:
		fly(dt)

func dress():
	if not _boles.has(look):
		if _boles.size()>24:
			_boles.clear()
			_crowns.clear()
		_boles[look] = make_bole(look)
		_crowns[look] = make_crown(look)
	bole.mesh = _boles[look]
	crown.mesh = _crowns[look]
	drawn_cuts = []
	blows = -1
	strewn = 0
	litter.multimesh.visible_instance_count = 0
	split_drawn = -1.0

func standing(shown: Array,_mine: Array):
	var cuts := shown.slice(4,8)
	if cuts!=drawn_cuts:
		drawn_cuts = cuts
		deep = Felling.unpack(cuts)
		carve(-1.0 if shown[13]<0 else shown[13]*Felling.STEP)
	show_only([stump,upper,neck,bole,crown])
	upper.scale = Vector3.ONE
	if blows!=shown[9]:
		if blows>=0 and shown[9]>blows:
			struck(shown[10]/256.0*TAU,shown[11])
		blows = shown[9]
		strew(shown[10]/256.0*TAU if shown[10]>=0 else 0.0)
	if knocks!=shown[14]:
		if knocks>=0 and shown[14]>knocks:
			play("hollow" if shown[15] else "ring",.0,CUT)
			jolt = 0.0
		knocks = shown[14]
	if shown[12]!=alarm:
		if shown[12]>alarm:
			play(["","tick","creak","shiver"][shown[12]],0,3.0 if shown[12]<3 else 6.0)
		alarm = shown[12]
	var tilt: Vector2 = shown[2]
	# A blow runs up the trunk; near the end the whole crown trembles.
	var shake := jolt_way*.012*exp(-jolt*7.0)*sin(jolt*46.0)
	if alarm>=3:
		shake += Vector3(sin(age*31.0),0,cos(age*27.0))*.004
	hang_over(tilt,shake)
	var theta: float = shown[8]/256.0*TAU
	chip.visible = shown[8]>=0
	if chip.visible:
		var out := Vector3(cos(theta),0,-sin(theta))
		var in_ := depth(theta)
		# It starts up as the blow frees it, then trembles there.
		var fresh := exp(-jolt*6.0)
		chip.position = out*(GIRTH*(1.0-in_*.6)+.26)+Vector3.UP*(CUT+.16+.10*fresh)
		chip.basis = (Basis.looking_at(-out,Vector3.UP)*Basis(Vector3.RIGHT,-.42+.12*sin(age*9.0))).scaled(Vector3.ONE*(1.0+.35*fresh))

func hang_over(tilt: Vector2,shake:=Vector3.ZERO):
	var over := Vector3(tilt.x,0,-tilt.y)/Felling.TALL+shake
	upper.position = Vector3.UP*CUT
	upper.basis = Basis.IDENTITY if over.length()<.0005 else Basis(Vector3.UP.cross(over).normalized(),asin(clampf(over.length(),0,1)))

func down(shown: Array,now: int):
	var way: Vector2 = shown[2]
	var flat := Vector3(way.x,0,-way.y)
	var angle: float = shown[8]
	chip.hide()
	alarm = 0
	if drawn_cuts.is_empty():
		# Came by after it was cut: a stump cut from two sides.
		for i in RING:
			deep[i] = clampf(.75+.2*cos(i*2.0),0,1)
		carve(-1)
		drawn_cuts = [0]
	if crashes!=shown[13]:
		if crashes>=0 and shown[13]>crashes and now==Felling.LYING:
			landed(flat)
		crashes = shown[13]
	if now==Felling.FALLING or now==Felling.HUNG or (now==Felling.LYING and shown[10]<=0.0):
		show_only([stump,upper,neck,bole,crown])
		var tip := angle
		if now==Felling.LYING:
			tip = PI*.5-.07*absf(sin(bounce*6.5))*exp(-bounce*3.0)
		var turn := Basis(Vector3.UP.cross(flat).normalized(),tip)
		var rolled: float = shown[9]
		turn = turn*Basis(Vector3.UP,rolled*.35)
		if now==Felling.HUNG:
			turn = Basis(Vector3.UP,-rolled*.07)*turn
		upper.scale = Vector3.ONE
		upper.basis = turn
		var settle_ := smoothstep(1.0,PI*.5,tip)
		upper.position = Vector3.UP*lerpf(CUT,GIRTH*.8,settle_)+flat*(.45*settle_)+flat.rotated(Vector3.UP,PI*.5)*rolled*.12
	elif now==Felling.LYING or now==Felling.SPLIT:
		show_only([stump]+halves)
		show_split(shown,flat,now)
	else:
		# New shoots from the old stool.
		var grown: float = shown[18]/100.0
		show_only([stump,upper,bole,crown])
		upper.basis = Basis.IDENTITY.scaled(Vector3.ONE*lerpf(.10,.97,grown*grown))
		upper.position = Vector3.UP*.3
		litter.multimesh.visible_instance_count = int(strewn*(1.0-grown))

func show_only(these: Array):
	for item in [stump,upper,neck,bole,crown]+halves:
		item.visible = item in these
	if not halves[0].visible:
		wedge.hide()
		if scraps.get_child_count():
			for s in scraps.get_children():
				s.queue_free()

func changed(now: int,shown: Array):
	var way: Vector2 = shown[2] if now!=Felling.STANDING else Vector2.ZERO
	match now:
		Felling.FALLING:
			play("groan",0,3.0)
		Felling.HUNG:
			play("creak",2,5.0)
			leaves_from(Vector3(way.x,0,-way.y)*5.0+Vector3.UP*5.0,2.0)
		Felling.SPLIT:
			play("cleave",0,.5)
	for node in [stump,upper,neck,bole,crown]+halves:
		settle(node)

func depth(theta: float) -> float:
	var i := fposmod(theta,TAU)/Felling.STEP
	return lerpf(deep[int(i)%RING],deep[(int(i)+1)%RING],i-floorf(i))

# For whoever is at the cut the trunk above it fades, the wood shows by its own
# light and the crown throws no shade on the work.
func see_through(now: int,mine: Array,dt: float):
	var cutting := now==Felling.STANDING and not mine.is_empty()
	aside = move_toward(aside,float(now==Felling.STANDING and not cutting and in_front()),dt*3)
	opened = move_toward(opened,float(cutting),dt/(.5 if cutting else .25))
	for item in [neck,bole]:
		var veiled := opened>0 or aside>.01
		item.material_override = _veil if veiled else _bark
		if veiled:
			item.set_instance_shader_parameter("open",smoothstep(0,1,opened))
			item.set_instance_shader_parameter("thin",aside)
	for item in [crown,bole,neck]:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cutting else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var near := cutting or (now==Felling.LYING and not mine.is_empty())
	glow = move_toward(glow,(.75 if coast.clock.hour>6.5 and coast.clock.hour<18.5 else .38) if near else 0.0,dt*1.5)
	for item in [stump]+halves:
		item.set_instance_shader_parameter("lit",glow)
	# And leaves thin out where they hang between the camera and its traveller.
	var gone := 0.0
	if coast.camera and coast.hero and crown.visible:
		var eye: Vector3 = coast.camera.global_position
		var chest: Vector3 = coast.hero.global_position+Vector3.UP
		var middle: Vector3 = upper.global_transform*Vector3(0,5.6,0)
		var ray := (chest-eye).normalized()
		var far := (middle-eye).dot(ray)
		if far<eye.distance_to(chest)-1.0:
			gone = 1.0-smoothstep(3.2,4.8,(eye+ray*far).distance_to(middle))
	thinned = lerpf(thinned,gone*.88,.15)
	crown.set_instance_shader_parameter("ghost",thinned)

# Whether this trunk hides somebody busy at another tree.
func in_front() -> bool:
	if not coast.stage or not coast.stage.at_it or not coast.camera or not coast.hero:
		return false
	var eye: Vector3 = coast.camera.global_position
	var chest: Vector3 = coast.hero.global_position+Vector3.UP
	var a := Vector2(eye.x,eye.z)
	var b := Vector2(chest.x,chest.z)
	var trunk := Vector2(global_position.x,global_position.z)
	var q := Geometry2D.get_closest_point_to_segment(trunk,a,b)
	return q.distance_to(trunk)<GIRTH+.45 and q.distance_to(b)>1.0 and lerpf(chest.y,eye.y,q.distance_to(b)/a.distance_to(b))-global_position.y<6.0

# The camera comes near while you are at the cut or the split, draws back by
# steps as the tree wakes, and all the way once it goes, so the fall is seen
# whole. The angle never changes, so the cursor means what it meant.
const NEAR := [7.0,8.5,10.5,13.0]
func closer(shown: Array,mine: Array,dt: float):
	var want := 0.0
	if not mine.is_empty():
		if shown[0]==Felling.STANDING:
			# Never back in again: what stirs it comes and goes.
			woken = maxi(woken,shown[12])
			want = NEAR[woken]
		elif shown[0]==Felling.LYING and shown[10]>0.0:
			want = 8.5
	if want<=0:
		woken = 0
	if want>0 and zoomed<=0:
		kept = coast.zoom
		zoomed = kept
	if zoomed>0:
		var goal := minf(want,kept) if want>0 else kept
		zoomed = lerpf(zoomed,goal,1.0-exp(-dt*(2.6 if want>0 else 3.4)))
		if want<=0 and absf(zoomed-kept)<.05:
			coast.zoom = kept
			zoomed = 0.0
	draw_near()

func draw_near():
	if zoomed>0:
		coast.zoom = zoomed

# Before the camera is placed: a turn of the wheel would show for a moment.
func _process(_dt: float):
	draw_near()

func _exit_tree():
	if zoomed>0 and is_instance_valid(coast):
		coast.zoom = kept
		zoomed = 0.0

# ---------------------------------------------------------------- blows and falls

func struck(theta: float,kind_: int):
	var out := Vector3(cos(theta),0,-sin(theta))
	jolt = 0.0
	jolt_way = -out
	var clean := kind_==Felling.CHIP or kind_==Felling.TOGETHER
	flying.position = out*(GIRTH+.05)+Vector3.UP*CUT
	flying.direction = (out+Vector3.UP*.9).normalized()
	flying.amount = 14 if clean else 4
	flying.scale_amount_max = 1.9 if clean else .7
	flying.show()
	flying.restart()
	play({Felling.PLAIN:"glance",Felling.CHIP:"chop",Felling.WEDGED:"thud",Felling.PINCHED:"stuck",Felling.TOGETHER:"chop"}[kind_],2.5 if kind_==Felling.TOGETHER else 0.0,CUT)

# Chips on the ground, on the side they came from.
func strew(theta: float):
	var want := mini(blows*5,CHIPS)
	while strewn<want:
		var side := theta
		if want-strewn>5:
			# Cut before we came by: where the cuts are.
			side = rng.randf()*TAU
			for t in 12:
				if rng.randf()<depth(side)*1.6:
					break
				side = rng.randf()*TAU
		side += rng.randfn(0,.42)
		var far := GIRTH+.28+absf(rng.randfn(0,.5))
		var p := Vector2(cos(side),sin(side))*far
		var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.35,.35))
		litter.multimesh.set_instance_transform(strewn,Transform3D(turn.scaled(Vector3.ONE*rng.randf_range(.7,1.5)),place(at+p,.04)))
		strewn += 1
	litter.multimesh.visible_instance_count = strewn
	litter.visible = strewn>0

func landed(flat: Vector3):
	bounce = 0.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(.5,.1,Felling.TALL*.45)
	dust.position = flat*Felling.TALL*.55+Vector3.UP*.3
	dust.basis = Basis.looking_at(flat,Vector3.UP)
	dust.spread = 80
	dust.show()
	dust.restart()
	leaves_from(flat*Felling.TALL*.75+Vector3.UP*.8,3.6)
	play("crash",0,1.0)

func leaves_from(where: Vector3,fast: float):
	leaf.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	leaf.emission_sphere_radius = 1.7
	leaf.position = where
	leaf.initial_velocity_max = fast
	leaf.show()
	leaf.restart()

# Walking up to the log and pressing E is meant to stop there.
func pressed():
	if state==Felling.LYING:
		coast.stop()

# ---------------------------------------------------------------- the split

func show_split(shown: Array,flat: Vector3,now: int):
	var along: float = shown[10]
	var off: float = shown[11]
	var ended := now==Felling.SPLIT
	var two: int = shown[14]
	if absf(along-split_drawn)>.004 or ended and split_drawn<2:
		if split_drawn<0:
			leaves_from(flat*Felling.TALL*.75+Vector3.UP*.8,3.0)
			play("cleave",-4,.5)
		elif not ended and int(along*9)!=int(split_drawn*9):
			play("crack",0,.5)
		split_drawn = 3.0 if ended else along
		var line := Felling.unpack(shown.slice(4,8)).slice(0,shown[19])
		for i in line.size():
			line[i] = line[i]*2-1
		cleave(line,1.0 if ended and two==2 else along,off,shown[17]==1,ended)
	var a := place(at+Vector2(flat.x,-flat.z)*Felling.BUTT,GIRTH*.8)
	var b := place(at+Vector2(flat.x,-flat.z)*Felling.TRUNK,GIRTH*.8)
	for half in halves:
		half.position = a
		half.basis = Basis.looking_at(b-a,Vector3.UP)
	wedge.visible = not ended
	if wedge.visible:
		var x := along if shown[17]==0 else 1.0-along
		var left := Vector3.UP.cross(flat).normalized()
		wedge.position = a.lerp(b,x)+left*off*GIRTH*.95*(1.0 if shown[17]==0 else -1.0)+Vector3.UP*(GIRTH*.95+.14)

# Two sides of a log lying along -z, parted along the split and closed beyond
# it. The bark is off the top, so the grain can be read.
func cleave(line: PackedFloat32Array,along: float,off: float,flip: bool,ended: bool):
	var long := Felling.TRUNK-Felling.BUTT
	for h in 2:
		var side := 1.0 if h==0 else -1.0       # +1 is left of the way it runs
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var before := []
		var lined := []
		for i in 37:
			var x := i/36.0                       # along the split's run
			var y: float
			if x<=along:
				var k := x*RING
				y = line[clampi(int(k),0,line.size()-1)] if line.size() else off
				if line.size()>int(k)+1:
					y = lerpf(y,line[int(k)+1],k-int(k))
				elif along>0:
					y = lerpf(y,off,clampf((x-(line.size()-1.0)/RING)/maxf(along-(line.size()-1.0)/RING,.001),0,1))
			else:
				y = off
			var part_ := .42*maxf(0,along-x)+(.18 if ended else 0.0)
			if x<=along:
				part_ += .02
			var z := -long*(x if not flip else 1.0-x)
			var turned := 1.0 if not flip else -1.0
			var row := []
			var radius := GIRTH*lerpf(1.0,.8,x if not flip else 1.0-x)
			# From the split on top, over the outside, to the split below.
			var edge := asin(clampf(y,-.97,.97))
			for j in 9:
				var a := lerpf(edge,side*PI-edge,j/8.0)
				var p := Vector2(sin(a),cos(a))*radius
				row.append(Vector3(-(p.x+side*part_)*turned,p.y,z))
			if before:
				skin(st,before,row)
			before = row
			if i==0 or i==36:
				# The end of the log is wood, not air.
				for j in range(1,8):
					for v: Vector3 in [row[0],row[j],row[j+1]]:
						st.set_color(bare("e8c88e"))
						st.add_vertex(v)
			# Lines of the grain along the top. The dark one is the heart.
			var lines := []
			for k in range(-3,4):
				var s := Felling.grain(look,x)+k*.27
				var mine_ := absf(s)<.8 and (s-y)*side>.02
				lines.append(Vector3(-(s*radius+side*part_)*turned,sqrt(maxf(0,1-s*s))*radius+.012,z) if mine_ else null)
			if lined:
				for k in 7:
					if lines[k]!=null and lined[k]!=null:
						var w := Vector3(.032 if k==3 else .012,0,0)
						for v in [lined[k]-w,lined[k]+w,lines[k]-w,lined[k]+w,lines[k]+w,lines[k]-w]:
							st.set_color(bare("7a4a22" if k==3 else "b98a4e"))
							st.add_vertex(v)
			lined = lines
		st.generate_normals()
		halves[h].mesh = st.commit()
		# The side it ran out through is only firewood.
		halves[h].visible = not (ended and along<1.0 and signf(off)==side)
	if ended and along<1.0 and scraps.get_child_count()==0:
		firewood()

func skin(st: SurfaceTool,a: Array,b: Array):
	for j in 8:
		# Pale where the bark is off, along the top, with the grain in it.
		for tri in [[a[j],a[j+1],b[j]],[a[j+1],b[j+1],b[j]]]:
			for v: Vector3 in tri:
				st.set_color(bare(WOOD) if v.y>GIRTH*.45 else barked(BARK))
				st.add_vertex(v)
	# The split face.
	for tri in [[a[0],b[0],a[8]],[b[0],b[8],a[8]]]:
		for v: Vector3 in tri:
			st.set_color(bare(WOOD))
			st.add_vertex(v)

func firewood():
	for i in 6:
		var billet: MeshInstance3D = piece(scraps)
		var m := BoxMesh.new()
		m.size = Vector3(.13,.13,rng.randf_range(.5,.9))
		billet.mesh = m
		billet.material_override = plain(WOOD if i%2 else BARK)
		var middle: Vector3 = halves[0].position+halves[0].basis*Vector3(0,0,-rng.randf_range(.5,4.2))
		billet.position = Vector3(middle.x+rng.randf_range(-.8,.8),halves[0].position.y-GIRTH*.8+.08,middle.z+rng.randf_range(-.8,.8))
		billet.rotation = Vector3(0,rng.randf()*TAU,0)

# ---------------------------------------------------------------- the shapes

static func bare(paint: String) -> Color:
	var c := Color(paint).srgb_to_linear()
	c.a = 0.0
	return c

static func barked(paint: String) -> Color:
	return Color(paint).srgb_to_linear()

func sliver(size:=1.0,paint:="f6e0ac",stout:=1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := .085*size*stout
	var l := .20*size/stout
	var t := .035*size
	var p := [Vector3(-w,-t,l),Vector3(w,-t,l),Vector3(w*.62,-t*.3,-l),Vector3(-w*.3,-t*.3,-l*.8),Vector3(-w,t,l),Vector3(w,t,l),Vector3(w*.62,t*.3,-l),Vector3(-w*.3,t*.3,-l*.8)]
	for f in [[4,5,6,7],[3,2,1,0],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
		for k in [0,2,1,0,3,2]:
			st.set_color(bare(paint))
			st.add_vertex(p[f[k]])
	st.generate_normals()
	return st.commit()

# The trunk either side of the cut, from the cut itself.
func carve(hollow: float):
	var low := SurfaceTool.new()
	low.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := SurfaceTool.new()
	high.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RING:
		var pair := []
		for k in [i,i+1]:
			var d := clampf(deep[k%RING],0,.97)
			var turn: float = k*Felling.STEP
			var out := Vector3(cos(turn),0,-sin(turn))
			var flare := 1.0+.10*sin(k*TAU/RING*5.0+look)
			var mouth := .04+.52*d if d>.02 else 0.0
			pair.append({"out":out,"flare":flare,"in":GIRTH*(1.0-d),"mouth":mouth})
		var rows := [[0.0,1.45,true,MOSS],[.16,1.14,true,MOSS],[-1.0,1.0,true,BARK]]
		strip(low,pair,rows,CUT)
		strip(high,pair,[[1.0,1.0,true,BARK],[NECK-CUT,.95,true,BARK]],0.0)
		# The faces of the notch, and the heart of the tree.
		for up in [-1.0,1.0]:
			var st: SurfaceTool = low if up<0 else high
			var base := CUT if up<0 else 0.0
			var a: Dictionary = pair[0]
			var b: Dictionary = pair[1]
			var a1: Vector3 = a.out*GIRTH+Vector3.UP*(base+up*a.mouth)
			var b1: Vector3 = b.out*GIRTH+Vector3.UP*(base+up*b.mouth)
			var a2: Vector3 = a.out*a["in"]+Vector3.UP*base
			var b2: Vector3 = b.out*b["in"]+Vector3.UP*base
			quad(st,a1,b1,a2,b2,bare("c49a68"),bare("dbb680"))
			for v in [a2,b2,Vector3.UP*base]:
				st.set_color(bare(HEART if v.x==0 and v.z==0 else "fbe6b4"))
				st.add_vertex(v)
	if hollow>=0:
		# Bracket fungus grows on the hollow side.
		var out := Vector3(cos(hollow),0,-sin(hollow))
		var across := out.cross(Vector3.UP)
		for k in 4:
			var y := .22+.2*k
			var c := out*GIRTH*.94+Vector3.UP*y+across*(.10 if k%2 else -.10)
			for j in 6:
				var a := PI*j/6-PI*.5
				var b := PI*(j+1)/6-PI*.5
				var big := .17-.02*k
				for v in [c,c+(out*cos(a)+across*sin(a))*big,c+(out*cos(b)+across*sin(b))*big]:
					high.set_color(bare("d8893c"))
					high.add_vertex(v)
	low.generate_normals()
	high.generate_normals()
	stump.mesh = low.commit()
	neck.mesh = high.commit()

func strip(st: SurfaceTool,pair: Array,rows: Array,base: float):
	for r in rows.size()-1:
		var v := []
		for row in [rows[r],rows[r+1]]:
			for k in 2:
				var p: Dictionary = pair[k]
				var y: float = row[0]
				var wide: float = row[1]
				if y==-1.0:
					y = base-p.mouth
				elif y==1.0:
					y = base+p.mouth
				if wide>1.01:
					wide = 1.0+(wide-1.0)*p.flare
				v.append(p.out*GIRTH*wide+Vector3.UP*y)
		quad(st,v[0],v[1],v[2],v[3],barked(rows[r][3]),barked(rows[r+1][3]))

static func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,low: Color,high:=Color(0,0,0,-1)):
	if high.a<0:
		high = low
	for k in [[a,low],[b,low],[c,high],[b,low],[d,high],[c,high]]:
		st.set_color(k[1])
		st.add_vertex(k[0])

# Above the axe work: the bole, its limbs and a dark heart to the crown.
# Heights are from the cut, as the whole tree turns about it.
static func make_bole(seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_+77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	limb(st,Vector3.UP*(NECK-CUT),Vector3(0,5.1,0),GIRTH*.95,GIRTH*.52,14)
	limb(st,Vector3(0,5.0,0),Vector3(r.randf_range(-.3,.3),8.0,r.randf_range(-.3,.3)),GIRTH*.52,.05,8)
	for i in 7:
		var y := 3.6+i*.55
		var turn := i*2.4+r.randf()
		var far := lerpf(2.1,.9,i/6.0)*r.randf_range(.85,1.1)
		limb(st,Vector3(0,y,0),Vector3(cos(turn)*far,y+far*.75,sin(turn)*far),.13-.01*i,.03,6)
	st.generate_normals()
	return st.commit()

static func limb(st: SurfaceTool,a: Vector3,b: Vector3,thick: float,thin: float,sides: int):
	var along := (b-a).normalized()
	var x := along.cross(Vector3.RIGHT if absf(along.x)<.9 else Vector3.FORWARD).normalized()
	var y := along.cross(x)
	for i in sides:
		var p := x*cos(TAU*i/sides)+y*sin(TAU*i/sides)
		var q := x*cos(TAU*(i+1)/sides)+y*sin(TAU*(i+1)/sides)
		quad(st,a+p*thick,a+q*thick,b+p*thin,b+q*thin,barked(BARK))

# Sprays of leaves over a few rounded masses, lit as if each were solid.
static func make_crown(seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var masses := [[Vector3(0,6.0,0),1.55],[Vector3(r.randf_range(-.4,.4),7.6,r.randf_range(-.4,.4)),1.1]]
	for i in 6:
		var turn := TAU*i/6+r.randf()*.8
		masses.append([Vector3(cos(turn)*1.6,4.7+r.randf()*2.0,sin(turn)*1.6),r.randf_range(.8,1.2)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tone_ := Color(.31,.31,.11).lerp(Color(.21,.27,.11),r.randf())
	for m in masses:
		for n in int(40*m[1]):
			var out := Vector3(r.randfn(),r.randfn()+.25,r.randfn()).normalized()
			var p: Vector3 = m[0]+out*m[1]*r.randf_range(.72,1.0)
			var facing := (out+Vector3.UP*.4+Vector3(r.randf()-.5,r.randf()-.5,r.randf()-.5)*.8).normalized()
			var across := facing.cross(Vector3.UP if absf(facing.y)<.9 else Vector3.RIGHT).normalized().rotated(facing,r.randf()*TAU)
			var along := across.cross(facing)
			var size := r.randf_range(1.0,1.6)
			var light := lerpf(.62,1.12,clampf((p.y-4.2)/4.5,0,1))*r.randf_range(.86,1.12)
			var c := Color(tone_.r*light,tone_.g*light,tone_.b*light,r.randf_range(.02,1))
			st.set_color(c)
			st.set_normal((out+Vector3.UP*.35).normalized())
			var cell := Vector2(2,1) if r.randf()<.7 else Vector2(1,1)
			for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				st.set_uv((Vector2(corner.x,1.0-corner.y)*.98+Vector2(.01,.01)+cell)/Vector2(4,2))
				st.add_vertex(p+across*(corner.x-.5)*size-along*(corner.y-.5)*size)
	return st.commit()

# ---------------------------------------------------------------- the stand

func model(path: String,where: Vector2,turn: float,size: float,up:=0.0) -> Node3D:
	var thing: Node3D = load(path).instantiate()
	add_child(thing)
	thing.position = place(where,up)
	thing.rotation.y = turn
	thing.scale = Vector3.ONE*size
	return thing

func stones():
	for rock in tuning.get("rocks",[]):
		model("res://art/props/rocks/mossy_rock_b.glb",Vector2(rock[0],rock[1]),rock[0]*1.7,rock[2]*.95)

# Something soft to fall on, and something to aim for.
func brushwood():
	var middle := Vector2(tuning.bed[0],tuning.bed[1])
	# Dry leaves on the cut boughs, heaped.
	var heap := MeshInstance3D.new()
	heap.material_override = _leaves
	heap.mesh = heaped()
	heap.position = place(middle)
	heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(heap)
	for i in 3:
		var bough := model("res://art/props/wood/branches.glb",middle+Vector2.from_angle(i*2.1)*.35,i*2.0,1.25,.1)
		for m in bough.find_children("*","MeshInstance3D",true,false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func heaped() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in 60:
		var out := Vector2.from_angle(r.randf()*TAU)*sqrt(r.randf())*1.35
		var p := Vector3(out.x,.12+.42*(1.0-out.length()/1.35)*r.randf_range(.6,1.0),out.y)
		var facing := Vector3(out.x*.5+r.randf()-.5,1.1,out.y*.5+r.randf()-.5).normalized()
		var across := facing.cross(Vector3.RIGHT).normalized().rotated(facing,r.randf()*TAU)
		var along := across.cross(facing)
		var size := r.randf_range(.6,.95)
		var light := r.randf_range(.7,1.1)
		st.set_color(Color(.40*light,.29*light,.13*light))
		st.set_normal(facing)
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv((Vector2(corner.x,1.0-corner.y)*.98+Vector2(1.01,1.01))/Vector2(4,2))
			st.add_vertex(p+across*(corner.x-.5)*size-along*(corner.y-.5)*size)
	return st.commit()

# A rag on a pole shows the wind.
func pennant():
	var foot := Vector2(tuning.rag[0],tuning.rag[1])
	var pole := CylinderMesh.new()
	pole.top_radius = .03
	pole.bottom_radius = .045
	land.part(self,pole,place(foot,1.5),Vector3(1,3.0,1),"6b5238")
	rag = Node3D.new()
	add_child(rag)
	rag.position = place(foot,2.8)
	for i in 3:
		var strip_ := BoxMesh.new()
		strip_.size = Vector3(.02,.34-.07*i,.44)
		var cloth: Node3D = land.part(rag if i==0 else rag.get_child(0),strip_,Vector3(0,0,-.24-.42*i),Vector3.ONE,"b5402f")
		cloth.name = "Cloth%d" % i

func fly(_dt: float):
	if wind.length()<.001:
		return
	var strong := clampf(wind.length()/.09,0,1)
	rag.basis = Basis.looking_at(Vector3(wind.x,0,-wind.y).normalized(),Vector3.UP)*Basis(Vector3.UP,.22*sin(age*(2.0+3.0*strong)))*Basis(Vector3.RIGHT,-lerpf(1.1,.15,strong)+.08*sin(age*5.3))

# ---------------------------------------------------------------- in hand

func tool(name_: String) -> Node3D:
	if name_=="":
		return null
	var thing := Node3D.new()
	if name_=="pole":
		var stick := CylinderMesh.new()
		stick.top_radius = .03
		stick.bottom_radius = .035
		land.part(thing,stick,Vector3(0,0,-.5),Vector3(1,1.9,1),"8a6a42").rotation.x = PI*.5
		return thing
	var axe: Node3D = load("res://art/props/wood/%s.glb" % ("axe_b" if name_=="axe" else "hammer")).instantiate()
	axe.scale = Vector3.ONE*1.35
	axe.rotation = Vector3(-PI*.5,0,0)
	axe.position = Vector3(0,0,.2)
	thing.add_child(axe)
	return thing

# ---------------------------------------------------------------- sound

var speakers := []
static var _sounds := {}

func voices():
	if not Soundscape.audible():
		return
	for i in 4:
		var s := AudioStreamPlayer3D.new()
		s.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		s.unit_size = 6.0
		s.max_distance = 90.0
		s.panning_strength = .6
		add_child(s)
		speakers.append(s)

func play(name_: String,gain:=0.0,up:=1.0):
	if speakers.is_empty() or name_=="":
		return
	if not _sounds.has(name_):
		var path := "res://making/felling_%s.ogg" % name_
		_sounds[name_] = load(path) if ResourceLoader.exists(path) else null
	if not _sounds[name_]:
		return
	var free: Array = speakers.filter(func(s): return not s.playing)
	var s: AudioStreamPlayer3D = free[0] if free else speakers[0]
	s.stream = _sounds[name_]
	s.position = Vector3.UP*up
	s.volume_db = gain
	s.pitch_scale = randf_range(.95,1.06)
	s.play()
