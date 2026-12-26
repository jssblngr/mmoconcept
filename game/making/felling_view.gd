extends "res://making/view.gd"

# How an ash looks and sounds from first cut to split log (felling.gd says what
# it is doing). The trunk is drawn from the cuts themselves, so the notch on
# screen is the notch. Chips lie on the side they were cut from.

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
var litter: MultiMeshInstance3D
var halves := []             # the two sides of the split
var wedge: MeshInstance3D
var flying: CPUParticles3D
var dust: CPUParticles3D
var leaf: CPUParticles3D

var deep := PackedFloat32Array()
var drawn_cuts := []
var state := -1
var look := -1
var blows := -1
var crashes := -1
var alarm := 0
var strewn := 0
var bounce := 9.0            # seconds since it hit the ground
var jolt := 9.0              # seconds since a blow
var jolt_way := Vector3.ZERO
var split_drawn := -1.0
var age := 0.0
var aside := 0.0             # how far it has thinned to show somebody behind it
var thinned := 0.0           # how much of the crown is out of the way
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
	flying = burst(14,.75,sliver(.6),_bark,3.4)
	dust = burst(40,1.7,puff(),haze(),1.9)
	dust.gravity = Vector3(0,.25,0)
	leaf = burst(34,3.4,leaf_mesh(),plain("9fae4c"),1.6)
	leaf.gravity = Vector3(0,-1.1,0)
	leaf.damping_min = .6
	leaf.damping_max = 1.4
	stones()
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
	m.vertex_color_is_srgb = true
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

func show_state(shown: Array,_mine: Array,dt: float):
	age += dt
	jolt += dt
	bounce += dt
	var now: int = shown[0]
	if shown[1]!=look:
		look = shown[1]
		dress()
	if now==Felling.STANDING:
		standing(shown)
	else:
		down(shown,now)
	if now!=state:
		if state>=0:
			changed(now)
		state = now
	see_through(now,dt)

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

func standing(shown: Array):
	var cuts := shown.slice(3,7)
	if cuts!=drawn_cuts:
		drawn_cuts = cuts
		deep = Felling.unpack(cuts)
		carve()
	show_only([stump,upper,neck,bole,crown])
	upper.scale = Vector3.ONE
	if blows!=shown[7]:
		var theta: float = shown[8]/256.0*TAU
		if blows>=0 and shown[7]>blows:
			struck(theta)
		blows = shown[7]
		strew(theta)
	if shown[9]!=alarm:
		if shown[9]>alarm:
			play(["","tick","creak","shiver"][shown[9]],0,3.0 if shown[9]<3 else 6.0)
		alarm = shown[9]
	# A blow runs up the trunk; near the end the whole crown trembles.
	var shake := jolt_way*.012*exp(-jolt*7.0)*sin(jolt*46.0)
	if alarm>=3:
		shake += Vector3(sin(age*31.0),0,cos(age*27.0))*.004
	hang_over(shown[2],shake)

func hang_over(tilt: Vector2,shake:=Vector3.ZERO):
	var over := Vector3(tilt.x,0,-tilt.y)/Felling.TALL+shake
	upper.position = Vector3.UP*CUT
	upper.basis = Basis.IDENTITY if over.length()<.0005 else Basis(Vector3.UP.cross(over).normalized(),asin(clampf(over.length(),0,1)))

func down(shown: Array,now: int):
	var way: Vector2 = shown[2]
	var flat := Vector3(way.x,0,-way.y)
	alarm = 0
	if drawn_cuts.is_empty():
		# Came by after it was cut.
		for i in RING:
			deep[i] = clampf(.75+.2*cos(i*2.0),0,1)
		carve()
		drawn_cuts = [0]
	if crashes!=shown[5]:
		if crashes>=0 and shown[5]>crashes and now==Felling.LYING:
			landed(flat)
		crashes = shown[5]
	if now==Felling.FALLING or (now==Felling.LYING and shown[4]<=0.0):
		show_only([stump,upper,neck,bole,crown])
		var tip: float = shown[3]
		if now==Felling.LYING:
			tip = PI*.5-.07*absf(sin(bounce*6.5))*exp(-bounce*3.0)
		upper.scale = Vector3.ONE
		upper.basis = Basis(Vector3.UP.cross(flat).normalized(),tip)
		var settle_ := smoothstep(1.0,PI*.5,tip)
		upper.position = Vector3.UP*lerpf(CUT,GIRTH*.8,settle_)+flat*(.45*settle_)
	elif now==Felling.LYING or now==Felling.SPLIT:
		show_only([stump]+halves)
		show_split(shown,flat,now)
	else:
		# New shoots from the old stool.
		var grown: float = shown[7]/100.0
		show_only([stump,upper,bole,crown])
		upper.basis = Basis.IDENTITY.scaled(Vector3.ONE*lerpf(.10,.97,grown*grown))
		upper.position = Vector3.UP*.3
		litter.multimesh.visible_instance_count = int(strewn*(1.0-grown))

func show_only(these: Array):
	for item in [stump,upper,neck,bole,crown]+halves:
		item.visible = item in these
	if not halves[0].visible:
		wedge.hide()

func changed(now: int):
	match now:
		Felling.FALLING:
			play("groan",0,3.0)
		Felling.SPLIT:
			play("cleave",0,.5)
	for node in [stump,upper,neck,bole,crown]+halves:
		settle(node)

func depth(theta: float) -> float:
	var i := fposmod(theta,TAU)/Felling.STEP
	return lerpf(deep[int(i)%RING],deep[(int(i)+1)%RING],i-floorf(i))

# The trunk and the leaves thin out where they hide the traveller.
func see_through(now: int,dt: float):
	aside = move_toward(aside,float(now==Felling.STANDING and in_front()),dt*3)
	for item in [neck,bole]:
		item.material_override = _veil if aside>.01 else _bark
		if aside>.01:
			item.set_instance_shader_parameter("thin",aside)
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

# Whether this trunk hides somebody busy at it, or at another tree.
func in_front() -> bool:
	if not coast.stage or not coast.stage.at_it or not coast.camera or not coast.hero:
		return false
	var eye: Vector3 = coast.camera.global_position
	var chest: Vector3 = coast.hero.global_position+Vector3.UP
	var a := Vector2(eye.x,eye.z)
	var b := Vector2(chest.x,chest.z)
	var trunk := Vector2(global_position.x,global_position.z)
	var q := Geometry2D.get_closest_point_to_segment(trunk,a,b)
	return q.distance_to(trunk)<GIRTH+.45 and q.distance_to(b)>.5 and lerpf(chest.y,eye.y,q.distance_to(b)/a.distance_to(b))-global_position.y<6.0

# ---------------------------------------------------------------- blows and falls

func struck(theta: float):
	var out := Vector3(cos(theta),0,-sin(theta))
	jolt = 0.0
	jolt_way = -out
	flying.position = out*(GIRTH+.05)+Vector3.UP*CUT
	flying.direction = (out+Vector3.UP*.9).normalized()
	flying.scale_amount_max = 1.9
	flying.show()
	flying.restart()
	play("chop",0,CUT)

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
	var along: float = shown[4]
	var ended := now==Felling.SPLIT
	var back: bool = shown[6]==1
	if absf(along-split_drawn)>.004 or ended and split_drawn<2:
		if split_drawn<0:
			leaves_from(flat*Felling.TALL*.75+Vector3.UP*.8,3.0)
			play("cleave",-4,.5)
		elif not ended and int(along*6)!=int(split_drawn*6):
			play("crack",0,.5)
		split_drawn = 3.0 if ended else along
		cleave(along,back,ended)
	var a := place(at+Vector2(flat.x,-flat.z)*Felling.BUTT,GIRTH*.8)
	var b := place(at+Vector2(flat.x,-flat.z)*Felling.TRUNK,GIRTH*.8)
	for half in halves:
		half.position = a
		half.basis = Basis.looking_at(b-a,Vector3.UP)
	wedge.visible = not ended
	if wedge.visible:
		var left := Vector3.UP.cross(flat).normalized()
		wedge.position = a.lerp(b,1.0-along if back else along)+left*Felling.grain(look,along)*GIRTH*.95*(-1.0 if back else 1.0)+Vector3.UP*(GIRTH*.95+.14)

# Two sides of a log lying along -z, parted along the split and closed beyond
# it. The bark is off the top, so the grain can be read.
func cleave(along: float,flip: bool,ended: bool):
	var long := Felling.TRUNK-Felling.BUTT
	for h in 2:
		var side := 1.0 if h==0 else -1.0       # +1 is left of the way it runs
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var before := []
		var lined := []
		for i in 37:
			var x := i/36.0                       # along the split's run
			var y := Felling.grain(look,minf(x,along))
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
func carve():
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

# ---------------------------------------------------------------- in hand

func tool(name_: String) -> Node3D:
	if name_=="":
		return null
	var thing := Node3D.new()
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
