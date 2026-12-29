@tool
extends "res://world/pieces/homestead.gd"

# Sinners Refuge (docs/upper-lakes.md): seven cabins by people who were each making do,
# the canoe shed and a canoe with half its bark on, the Slate, the gate, the pools and
# their steps, the bed the Late Risers lie in, the shawl on the Earth's statue, and
# everything that hangs on a line or a fence. The same worked timber as the frontier
# (homestead.gd). number tells one of a kind from the next. The front is +z.

const Canoe = preload("res://world/pieces/canoe.gd")
const Dressing = preload("res://world/pieces/refuge_days.gd")
const QUILT := [Color("9c6058"),Color("bd9a66"),Color("6b8888"),Color("d5ccb8"),Color("857088"),Color("ab7b60"),Color("73839c"),Color("838d6c"),Color("b58d90"),Color("8f7a66")]
const SLATE := Color("7d838b")
const CHALK := Color("dfe0d8")
const SOAK := Color("a3aba4")
const RIM_GAP := .62             # radians either side of the way into a pool
static var _hung := {}

## Hung on it or not.
@export var bare := false:
	set(value):
		bare = value
		raise_timber()

func raise_timber():
	var part: MeshInstance3D = get_node_or_null("Timber")
	if not is_inside_tree() or not part:
		return
	var key := "%s %.2f %d %s" % [kind,length,number,bare]
	if not _made.has(key):
		f = Forge.new(kind.hash()%9973+number*131)
		f.grain = 1.0
		call(kind)
		_made[key] = f.finish(Jetty.look())
		f = null
	part.mesh = _made[key]
	var cloth: MeshInstance3D = get_node_or_null("_Cloth")
	if cloth:
		if not _hung.has(key):
			_hung[key] = washing_on(sheets()) if not bare else null
		cloth.mesh = _hung[key]
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if not Engine.is_editor_hint() and kind=="hanging" and not cloth.has_node("_Days"):
			var days := Dressing.new()
			days.name = "_Days"
			cloth.add_child(days)
	var smoke: Node3D = get_node_or_null("_Smoke")
	if smoke and kind=="own_house":
		smoke.position = flue_top(number)
	var water: MeshInstance3D = get_node_or_null("_Water")
	if water:
		add_to_group("kettles")            # soak.gd
		if smoke:
			smoke.gild(1.0)
		water.mesh = pool_top()
		water.position.y = SURFACE
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------ where nobody walks

func automatic() -> Array:
	var out := []
	match kind:
		"own_house":
			var c: Dictionary = CABINS[number]
			square(out,c.x+.12,c.z+.12,.45)
			if c.x>1.0 and c.z>1.0:
				line(out,Vector2(-c.x+.5,0),Vector2(c.x-.5,0),.6)
			for q in c.get("feet",[]):
				out.append(q)
		"boat_shed":
			for x in [-2.6,2.6]:
				for z in [-1.7,1.7]:
					out.append(Vector3(x,z,.22))
			line(out,Vector2(-2.3,-.9),Vector2(2.3,-.9),.55)
			line(out,Vector2(-2.3,.3),Vector2(2.3,.3),.5)
		"half_canoe":
			line(out,Vector2(-2.1,0),Vector2(2.1,0),.42)
		"slate":
			line(out,Vector2(-3.0,-.05),Vector2(3.0,-.05),.34)
		"gate_of":
			for s in [-1,1]:
				out.append(Vector3(s*2.9,0,.32))
			line(out,Vector2(-3.05,-.5),Vector2(-3.35,-2.7),.2)
		"pool":
			var steps := ceili(length*TAU/.55)
			for i in steps+1:
				var a := lerpf(RIM_GAP,TAU-RIM_GAP,float(i)/steps)
				out.append(Vector3(sin(a)*(length+.25),cos(a)*(length+.25),.36))
		"heap":
			line(out,Vector2(-1.2,-.35),Vector2(1.2,-.35),.6)
		"rails":
			line(out,Vector2(-length*.5+.1,0),Vector2(length*.5-.1,0),.22)
		"hanging":
			for s in [-1,1]:
				out.append(Vector3(s*length*.5,0,.13))
		"ladder":
			out.append(Vector3(0,.1,.3))
	return out

# ------------------------------------------------------------ cloth

# Sheets as [middle at the top, along, down, across cells, down cells, colours].
func sheets() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = number*77+int(length*10)
	if kind=="rails":
		# Over the top rail, on the far side, nearly touching the ground.
		var x := -length*.5+.9
		while x<length*.5-.8:
			var wide := rng.randf_range(1.15,1.5)
			if rng.randf()<.86:
				var tall := rng.randf_range(.95,1.15)
				out.append([Vector3(x,RAIL+.05,.115),wide,tall,6,5,patch(rng,1)])
				out.append([Vector3(x,RAIL+.05,-.115),wide,tall*.34,6,2,patch(rng,rng.randi()%5)])
			x += wide+rng.randf_range(.25,.9)
	elif kind=="hanging":
		var x := -length*.5+.5
		var i := number
		while x<length*.5-.9:
			var sort: int = [0,2,1,3,0,1,4,2][i%8]
			var wide: float = [1.35,.62,.40,.95,.52][sort]
			var tall: float = [1.25,.72,.55,1.1,.35][sort]
			var y := sag(x+wide*.5)
			out.append([Vector3(x+wide*.5,y,0),wide,tall,6 if sort==0 else 4,6 if sort==0 else 4,patch(rng,rng.randi()%5) if sort==0 else [QUILT[rng.randi()%QUILT.size()].lerp(LINEN,.35)],sort])
			x += wide+rng.randf_range(.12,.35)
			i += 1
	return out

const RAIL := 1.18
const HIGH := 2.0
func sag(x: float) -> float:
	return HIGH-.06-.16*(1.0-pow(x/(length*.5),2.0))

# Nine colours out of the bag, two or three of them more than the others.
func patch(rng: RandomNumberGenerator,_how: int) -> Array:
	var out := []
	var own: Color = QUILT[rng.randi()%QUILT.size()].lerp(LINEN,.22)
	for i in 42:
		out.append(own if rng.randf()<.28 else QUILT[rng.randi()%QUILT.size()].lerp(LINEN,.18+rng.randf()*.16))
	return out

func washing_on(list: Array) -> ArrayMesh:
	if list.is_empty():
		return null
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for s in list:
		n += 1
		var sort: int = s[6] if s.size()>6 else 0
		for i in s[3]:
			for j in s[4]:
				# A shirt has sleeves, and trousers have two legs.
				if sort==1 and j>0 and i in [0,s[3]-1] and j>1:
					continue
				var colour: Color = s[5][(j*s[3]+i)%s[5].size()]
				if s[5].size()==1:
					colour = colour.darkened(.12 if j==s[4]-1 else 0.0)
				colour = colour.srgb_to_linear()
				colour.a = fposmod(n*.377,1.0)
				for c in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
					var u: float = float(i+c[0])/s[3]
					var v: float = float(j+c[1])/s[4]
					var x: float = (u-.5)*s[1]
					if sort==2 and v>.3:
						x += .035*signf(u-.5)*(v-.3)
						if absf(u-.5)<.01:
							x += .05*(v-.3)*(1.0 if i>=s[3]/2 else -1.0)
					cloth.set_color(colour)
					cloth.set_normal(Vector3.BACK)
					cloth.set_uv(Vector2(u*s[1],v*s[2]) if kind=="hanging" else Vector2(u*s[1],0))
					cloth.add_vertex(s[0]+Vector3(x,-v*s[2],0))
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/cloth.gdshader")
	cloth.set_material(look)
	return cloth.commit()

# A quilt laid over something: at gives a point for u and v, 0 to 1.
func quilt(at: Callable,across: int,down: int,seed_: int,colours := QUILT):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.BACK
	for i in across:
		for j in down:
			var a: Vector3 = at.call(float(i)/across,float(j)/down)
			var b: Vector3 = at.call(float(i+1)/across,float(j)/down)
			var c: Vector3 = at.call(float(i+1)/across,float(j+1)/down)
			var d: Vector3 = at.call(float(i)/across,float(j+1)/down)
			var colour: Color = colours[rng.randi()%colours.size()].darkened(rng.randf()*.12)
			colour.a = .3
			f.quad(a,d,c,b,colour)

func hanging():
	for s in [-1,1]:
		timber(Vector3(s*length*.5,-.2,0),Vector3(s*(length*.5-.04),HIGH+.16,0),.075,.055,DARK,7)
		timber(Vector3(s*(length*.5+.55),-.1,0),Vector3(s*(length*.5-.02),1.4,0),.035,.03,DARK,5)
	var steps := 8
	for i in steps:
		var a := lerpf(-length*.5,length*.5,float(i)/steps)
		var b := lerpf(-length*.5,length*.5,float(i+1)/steps)
		f.stick(Vector3(a,sag(a),0),Vector3(b,sag(b),0),.013,.013,Color("c9b58c"),4)
	# A prop in the middle, and the basket it came in.
	timber(Vector3(length*.12,-.05,.35),Vector3(length*.1,sag(length*.1)+.04,0),.025,.02,PALE,5)
	f.stick(Vector3(length*.3,0,.55),Vector3(length*.3,.28,.55),.2,.27,Color("a47b48"),9)

# ------------------------------------------------------------ fences

func rails():
	var n := maxi(1,roundi(length/2.3))
	for i in n+1:
		var x := lerpf(-length*.5,length*.5,float(i)/n)
		timber(Vector3(x,-.4,0),Vector3(x+f.rng.randf_range(-.05,.05),RAIL+.22+f.rng.randf()*.1,0),.095,.08,DARK,7)
	for i in n:
		var a := lerpf(-length*.5,length*.5,float(i)/n)
		var b := lerpf(-length*.5,length*.5,float(i+1)/n)
		for y in [.42,.80,RAIL]:
			var wood := LOG.lerp(SHAKE,f.rng.randf()*.8)
			timber(Vector3(a-.16,y+f.rng.randf_range(-.03,.03),.06 if i%2 else -.02),Vector3(b+.16,y+f.rng.randf_range(-.03,.03),.06 if i%2 else -.02),.062,.055,wood,6)

# Two leaning posts, what they called the place on a board between them, and a gate that
# nobody has shut since it was hung.
func gate_of():
	for s in [-1,1]:
		timber(Vector3(s*2.9,-.6,0),Vector3(s*2.75,3.7,0),.26,.21,LOG,10)
		timber(Vector3(s*2.75,3.7,0),Vector3(s*2.75,3.82,0),.21,.05,PALE,10)
		timber(Vector3(s*2.8,2.5,0),Vector3(s*1.9,3.36,0),.09,.09,DARK,6)
		for i in 4:
			var a := i*TAU/4+.5
			f.box(Vector3(s*2.9+cos(a)*.36,.05,sin(a)*.34),Vector3(.34,.28,.3),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,a))
	timber(Vector3(-3.5,3.42,0),Vector3(3.5,3.52,0),.19,.16,LOG,9)
	for s in [-1,1]:
		Jetty.rope(f,Vector3(s*1.25,3.4,.02),Vector3(s*1.25,3.08,.02),.0)
	beam(Vector3(0,2.80,.02),Vector3(3.5,.66,.09),PALE.lightened(.25))
	# The leaf, off its bottom hinge.
	var hinge := Vector3(-3.05,.0,-.25)
	var turn := Basis(Vector3.UP,1.70)*Basis(Vector3.BACK,-.05)
	for y in [.30,.72,1.14]:
		beam(hinge+turn*Vector3(1.25,y,0),Vector3(2.4,.12,.07),LOG,turn)
	for x in [.1,1.25,2.4]:
		beam(hinge+turn*Vector3(x,.72,.05),Vector3(.13,1.1,.06),DARK,turn)
	beam(hinge+turn*Vector3(1.25,.72,-.05),Vector3(2.5,.10,.05),DARK,turn*Basis(Vector3.BACK,.36))
	# A bell nobody has wanted to ring.
	f.stick(Vector3(1.75,3.08,0),Vector3(1.75,2.84,0),.07,.15,Color("9a7a3c"),10)
	# A pike, leaned there years ago. There's a robin's nest on it.
	timber(Vector3(2.35,0,.30),Vector3(2.62,2.9,.16),.026,.022,LOG,6)
	f.stick(Vector3(2.62,2.9,.16),Vector3(2.65,3.2,.15),.045,.004,IRON.lightened(.35),5)
	f.stick(Vector3(2.60,2.62,.28),Vector3(2.60,2.76,.28),.08,.15,Color("7c6440"),8)

func ladder():
	for s in [-1,1]:
		timber(Vector3(s*.30,-.1,.9),Vector3(s*.24,length,0),.048,.042,PALE.lerp(LOG,.4),7)
	var n := int(length/.42)
	for i in n:
		var t := (i+.7)/n
		var at := Vector3(0,lerpf(-.1,length,t),lerpf(.9,0,t))
		timber(at-Vector3(.33,0,0),at+Vector3(.33,0,0),.028,.028,PALE,6)

# ------------------------------------------------------------ the Slate

# Five great leaves of it stood on edge, and what people did, in pictures for those who
# would sooner not spell it.
func slate():
	var x := -3.2
	var tops := [2.05,2.42,2.30,2.50,1.86]
	var wide := [1.22,1.36,1.24,1.42,1.18]
	for i in 5:
		var h: float = tops[i]
		var w: float = wide[i]
		var turn := Basis(Vector3.BACK,f.rng.randf_range(-.025,.025))*Basis(Vector3.RIGHT,-.07)
		var stone := Color(SLATE.lerp(Color("85828c"),f.rng.randf()*.5),f.rng.randf())
		f.u_axis = Vector3.UP
		f.v_axis = Vector3.RIGHT
		f.box(Vector3(x+w*.5,h*.5-.15,-.05*(i%2)),Vector3(w-.03,h+.3,.24),stone,turn,.06)
		f.box(Vector3(x+w*(.35 if i%2 else .62),h+.02,-.06),Vector3(w*.5,.16,.2),Color(stone.darkened(.08),stone.a),turn)
		x += w
	for i in 9:
		var a := -3.3+i*.82
		f.box(Vector3(a,.02,.24*(1 if i%2 else -1)),Vector3(.42,.26,.34),Color(STONE.darkened(f.rng.randf()*.4),f.rng.randf()),Basis(Vector3.UP,a))
	f.place = Transform3D(Basis(Vector3.RIGHT,-.07),Vector3(0,0,.20))
	# Tallies, in fives, some of them crossed out again.
	for at in [Vector2(-2.95,1.62),Vector2(-2.95,1.30),Vector2(-.42,2.02),Vector2(1.02,.62),Vector2(2.25,1.40),Vector2(2.25,1.12)]:
		for g in 2:
			for k in 4:
				mark(at+Vector2(g*.44+k*.075,0),at+Vector2(g*.44+k*.075+.012,.20))
			mark(at+Vector2(g*.44-.03,.03),at+Vector2(g*.44+.27,.17))
	# Lines of writing nobody could read from here.
	for at in [Vector3(-2.9,1.0,.85),Vector3(-2.9,.86,.6),Vector3(-1.75,.72,.9),Vector3(-1.75,.58,.7),Vector3(-.4,1.72,.95),Vector3(-.4,1.58,.8),Vector3(.95,1.98,1.05),Vector3(.95,1.84,.7),Vector3(2.25,.82,.6)]:
		var u := 0.0
		while u<at.z:
			var w2: float = f.rng.randf_range(.05,.13)
			mark(Vector2(at.x+u,at.y),Vector2(at.x+u+w2*.5,at.y+f.rng.randf_range(.02,.07)))
			mark(Vector2(at.x+u+w2*.5,at.y+.05),Vector2(at.x+u+w2,at.y))
			u += w2+.035
	# A goose, going. A ladder. A horse, and a line through it. A boat with two heads in it.
	run([Vector2(-1.62,1.48),Vector2(-1.40,1.38),Vector2(-1.12,1.42),Vector2(-1.02,1.60),Vector2(-1.00,1.86),Vector2(-.90,1.92),Vector2(-.80,1.86)])
	run([Vector2(-1.62,1.48),Vector2(-1.38,1.62),Vector2(-1.10,1.60)])
	run([Vector2(-1.32,1.38),Vector2(-1.36,1.22),Vector2(-1.26,1.22)])
	run([Vector2(-1.18,1.38),Vector2(-1.16,1.22),Vector2(-1.06,1.22)])
	run([Vector2(-.22,.55),Vector2(-.12,1.38)])
	run([Vector2(.02,.55),Vector2(.10,1.38)])
	for k in 5:
		mark(Vector2(-.21+k*.02,.68+k*.15),Vector2(.03+k*.016,.68+k*.15))
	run([Vector2(1.10,1.05),Vector2(1.14,1.36),Vector2(1.60,1.36),Vector2(1.78,1.58),Vector2(1.94,1.48),Vector2(1.72,1.34),Vector2(1.66,1.05)])
	mark(Vector2(1.02,1.10),Vector2(2.02,1.62))
	run([Vector2(2.22,1.72),Vector2(2.38,1.60),Vector2(2.84,1.60),Vector2(3.02,1.74),Vector2(2.22,1.72)])
	for q in [2.44,2.76]:
		f.box(Vector3(q,1.81,0),Vector3(.07,.08,.012),Color(CHALK,.5))
	f.place = Transform3D.IDENTITY
	# The bench under it, and chalk in a dish.
	beam(Vector3(2.5,.34,.62),Vector3(1.0,.07,.3),LOG)
	for s in [-1,1]:
		beam(Vector3(2.5+s*.38,.15,.62),Vector3(.09,.34,.26),DARK)
	f.stick(Vector3(2.3,.38,.62),Vector3(2.3,.44,.62),.07,.10,Color("a06b4a"),9)
	f.box(Vector3(2.3,.46,.62),Vector3(.10,.03,.03),Color(CHALK,.3))

func mark(a: Vector2,b: Vector2,wide:=.024):
	var out := (b-a).orthogonal().normalized()*wide*.5
	f.plate(Vector3(a.x-out.x,a.y-out.y,0),Vector3(a.x+out.x,a.y+out.y,0),Vector3(b.x+out.x,b.y+out.y,0),Vector3(b.x-out.x,b.y-out.y,0),Vector3.BACK,Color(CHALK.darkened(f.rng.randf()*.2),f.rng.randf()))

func run(points: Array):
	for i in points.size()-1:
		mark(points[i],points[i+1],.032)

# ------------------------------------------------------------ canoes

func boat_shed():
	for x in [-2.6,2.6]:
		for z in [-1.7,1.7]:
			var tall := 2.55 if z>0 else 2.35
			timber(Vector3(x,-.4,z),Vector3(x+f.rng.randf_range(-.06,.06),tall,z),.13,.11,LOG,8)
			timber(Vector3(x,tall-.75,z),Vector3(x-signf(x)*.7,tall-.05,z),.06,.06,DARK,6)
		timber(Vector3(x,2.42,-2.1),Vector3(x,2.58,2.1),.10,.09,DARK,7)
		timber(Vector3(x,2.4,0),Vector3(x,3.45,0),.09,.08,DARK,7)
		# Arms to lay them on.
		for y in [.55,1.25]:
			timber(Vector3(x*.72,y,-1.55),Vector3(x*.72,y+.03,.72),.055,.05,DARK,6)
		timber(Vector3(x*.72,-.3,-1.5),Vector3(x*.72,2.4,-1.5),.07,.06,DARK,6)
		timber(Vector3(x*.72,-.3,.70),Vector3(x*.72,1.35,.70),.06,.05,DARK,6)
	for z in [-1.7,1.7]:
		timber(Vector3(-3.0,2.5,z),Vector3(3.0,2.55,z),.11,.10,LOG,8)
	timber(Vector3(-3.2,3.5,0),Vector3(3.2,3.55,0),.10,.09,LOG,8)
	for s in [-1,1]:
		shakes(Vector3(-3.25,2.25,s*2.4),Vector3(3.25,2.3,s*2.4),Vector3(-3.25,3.62,0),Vector3(3.25,3.67,0),7)
	# Where one shake went, a paddle blade does as well.
	beam(Vector3(1.4,2.98,1.25),Vector3(.34,.04,.8),PALE,Basis(Vector3.RIGHT,.52))
	for q in [[.55,-1.1,.9],[.55,.15,.35],[1.25,-.9,.15],[1.25,.15,.7]]:
		hull(Transform3D(Basis(Vector3.UP,PI*.5),Vector3(f.rng.randf_range(-.15,.15),q[0]+.10,q[1])),q[2],4.4)
	for i in 4:
		var x := -2.25+i*.17
		timber(Vector3(x,.0,1.95+i*.02),Vector3(x-.05,1.3,1.78),.02,.02,PALE,5)
		beam(Vector3(x-.06,1.5,1.76),Vector3(.13,.46,.025),PALE.lerp(LOG,f.rng.randf()))

# A bark canoe, right way up, as canoe.gd sews them but in a dozen faces to the metre.
func hull(at: Transform3D,aged: float,long: float,from:=-1.0,to:=1.0):
	var boat := Canoe.new()
	boat.length = long
	var was: Transform3D = f.place
	f.place = was*at
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.RIGHT
	var along := 12
	for i in along:
		var t0 := i*2.0/along-1
		var t1 := (i+1)*2.0/along-1
		if t0<from-.01 or t1>to+.01:
			continue
		var bark: Color = Canoe.FRESH[i/3%3].lerp(Canoe.GREY[i/3%4],aged)
		for k in 6:
			var a: Vector3 = boat.skin(t0,k/3.0-1)
			var b: Vector3 = boat.skin(t1,k/3.0-1)
			var c: Vector3 = boat.skin(t1,(k+1)/3.0-1)
			var d: Vector3 = boat.skin(t0,(k+1)/3.0-1)
			var out := ((a+c)*.5-Vector3(0,.34,(a.z+c.z)*.5)).normalized()
			f.plate(a,b,c,d,out,Color(bark.darkened(f.rng.randf()*.1),.4))
			f.plate(a-out*.015,b-out*.015,c-out*.015,d-out*.015,-out,Color(LOG.darkened(.25),.7))
		if i%3==0 and i:
			for k in 6:
				f.tube(boat.skin(t0,k/3.0-1),boat.skin(t0,(k+1)/3.0-1),.016,.016,Color(Canoe.PITCH,.2),4)
	for s in [-1,1]:
		for i in along:
			f.tube(boat.skin(i*2.0/along-1,s),boat.skin((i+1)*2.0/along-1,s),.028,.028,Jetty.tone(f,PALE.lerp(SHAKE,aged)),5)
	for t in [-.45,0.0,.45]:
		f.tube(boat.skin(t,-1),boat.skin(t,1),.022,.022,PALE,5)
	f.place = was
	boat.free()

func half_canoe():
	for x in [-1.35,1.35]:
		for s in [-1,1]:
			timber(Vector3(x+.22*s,-.1,-.42),Vector3(x-.10*s,.66,-.22),.045,.04,DARK,6)
			timber(Vector3(x+.22*s,-.1,.42),Vector3(x-.10*s,.66,.22),.045,.04,DARK,6)
		beam(Vector3(x,.62,0),Vector3(.12,.09,.95),LOG)
	var at := Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0,.64,0))
	hull(at,0.0,4.8,-1.0,.17)
	# The other half: ribs, and the light through them.
	var boat := Canoe.new()
	boat.length = 4.8
	f.place = at
	for i in 9:
		var t := lerpf(.20,.90,i/8.0)
		for k in 6:
			f.tube(boat.skin(t,k/3.0-1),boat.skin(t,(k+1)/3.0-1),.017,.017,PALE.darkened(f.rng.randf()*.15),4)
	for k in 5:
		var s := k*.5-1
		for i in 4:
			f.tube(boat.skin(.17+i*.2,s),boat.skin(.17+(i+1)*.2,s),.013,.013,PALE,4)
	f.place = Transform3D.IDENTITY
	boat.free()
	# Bark in a roll, and a day's shavings.
	timber(Vector3(1.0,.18,1.15),Vector3(2.3,.18,.95),.18,.18,Canoe.FRESH[0],10)
	for i in 26:
		var a: float = f.rng.randf()*TAU
		var r: float = sqrt(f.rng.randf())*1.9
		f.box(Vector3(cos(a)*r*1.35,.025,sin(a)*r),Vector3(f.rng.randf_range(.10,.26),.02,.045),Color(PALE.lightened(.1),f.rng.randf()),Basis(Vector3.UP,a*3))

# ------------------------------------------------------------ the Kettles

const SURFACE := .60
const POOL := preload("res://art/kettle.gdshader")
static var _pool_look: ShaderMaterial
static var _tops := {}
func pool_top() -> ArrayMesh:
	if not _pool_look:
		_pool_look = ShaderMaterial.new()
		_pool_look.shader = POOL
	if not _tops.has(length):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			for p in [Vector2.ZERO,Vector2.from_angle(i*TAU/28),Vector2.from_angle((i+1)*TAU/28)]:
				st.set_uv(p)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x,0,p.y)*(length+.04))
		st.set_material(_pool_look)
		_tops[length] = st.commit()
	return _tops[length]

# A ring of stones as high as a chair, worn smooth on top, and a low one to step over.
func pool():
	var n := roundi(length*TAU/.62)
	for ring in 2:
		for i in n:
			var a: float = (i+.5*ring)*TAU/n
			var way := absf(wrapf(a,-PI,PI))
			var gap := way<RIM_GAP*.62
			var high: float = (.40 if gap else .74+f.rng.randf()*.12) if ring==0 else (.22 if gap else .40+f.rng.randf()*.16)
			var out: float = length+.12+ring*.42
			var stone: Color = Color("b3afa6").lerp(SOAK,.5 if ring==0 else .15).darkened(f.rng.randf()*.30)
			var turn := Basis(Vector3.UP,a+f.rng.randf_range(-.12,.12))*Basis(Vector3.RIGHT,f.rng.randf_range(-.06,.06))
			f.box(Vector3(sin(a)*out,high*.5-.15,cos(a)*out),Vector3(.66,high+.3,.46),Color(stone,f.rng.randf()),turn)
			f.box(Vector3(sin(a)*out,high+.02,cos(a)*out),Vector3(.50,.10,.34),Color(stone.lightened(.05),f.rng.randf()),turn)
	# Flat ones from the path, and somebody's clothes, folded.
	for i in 3:
		f.box(Vector3(f.rng.randf_range(-.2,.2),.02,length+1.15+i*.72),Vector3(.78,.12,.5),Color(STONE.darkened(f.rng.randf()*.25),f.rng.randf()),Basis(Vector3.UP,f.rng.randf()))
	if number%2:
		var at := Vector3(length*.8+.5,.50,length*.62+.2)
		for i in 3:
			f.box(at+Vector3(0,i*.08,0),Vector3(.36,.075,.26),Color(QUILT[(number+i*3)%10],.4),Basis(Vector3.UP,.2*i))

# ------------------------------------------------------------ the Late Risers

# A bed of planks out of doors, a sail over it, and on it everything they own: eleven
# quilts, a door, a chair, a pan and one boot. The two of them sit up in the front of it.
func heap():
	for x in [-1.75,1.75]:
		timber(Vector3(x,-.3,-1.35),Vector3(x*.98,2.45,-1.35),.07,.06,DARK,7)
		timber(Vector3(x,-.3,.55),Vector3(x*.98,1.95,.55),.07,.06,DARK,7)
	canvas(Vector3(1.95,1.92,.75),Vector3(-1.95,1.92,.75),Vector3(1.95,2.50,-1.5),Vector3(-1.95,2.50,-1.5),.14,LINEN.darkened(.12),6,3)
	beam(Vector3(0,.12,-.45),Vector3(3.3,.14,1.7),LOG)
	for s in [-1,1]:
		beam(Vector3(s*1.68,.42,-.45),Vector3(.10,.75,1.75),DARK)
	beam(Vector3(0,.72,-1.32),Vector3(3.4,1.2,.09),SHAKE)
	for layer in 3:
		var over := func(u: float,v: float) -> Vector3:
			var x := lerpf(-1.62,1.62,u)
			var z := lerpf(-1.22,.72,v)
			var lump := .50*exp(-pow((x-.75)/.52,2.0))+.46*exp(-pow((x+.75)/.55,2.0))
			var y := (.36+lump*(1.0-.4*v)+layer*.10+.10*sin(x*5.1+layer*2.0+z*3.0))*smoothstep(1.06,.62,v)+.10*(1.0-v)
			return Vector3(x+layer*.07-.07,y+.12,z-layer*.24)
		quilt(over,11,7,number*31+layer)
	# What else they have.
	beam(Vector3(-.2,1.12,-.95),Vector3(.95,.06,.42),Color("6f8590"),Basis(Vector3.BACK,.28)*Basis(Vector3.RIGHT,.3))
	for s in [-1,1]:
		timber(Vector3(1.30+s*.16,1.0,-.9),Vector3(1.36+s*.16,1.62,-1.05),.025,.022,DARK,5)
	beam(Vector3(1.33,1.18,-.85),Vector3(.44,.05,.4),LOG,Basis(Vector3.RIGHT,.5))
	f.stick(Vector3(-1.32,1.02,-.7),Vector3(-1.32,1.10,-.7),.20,.23,IRON.lightened(.1),10)
	timber(Vector3(-1.12,1.09,-.66),Vector3(-.72,1.14,-.55),.022,.018,IRON,5)
	f.box(Vector3(.15,1.08,-.45),Vector3(.14,.12,.32),Color(Color("5c4230"),.3),Basis(Vector3.UP,.7))
	f.box(Vector3(.15,1.21,-.54),Vector3(.13,.24,.13),Color(Color("5c4230"),.3),Basis(Vector3.UP,.7))

# ------------------------------------------------------------ the Earth's shawl

# Round his shoulders and pinned in front, as he sits (props/shrine/whole.tscn). His own
# half width at every height, from his neck down to his elbows, and a hand more.
const NECK := 2.72
const HEM := 1.52
func shawl():
	var round_ := func(u: float,v: float) -> Vector3:
		# u from one edge round the back to the other, v from the neck down.
		var a := lerpf(2.72,-2.72,u)
		var y := lerpf(NECK,HEM,v)
		var wide := lerpf(.66,1.84,smoothstep(0.0,.95,pow(v,.62)))
		var ahead := lerpf(.62,1.52,v)
		var behind := lerpf(.86,1.1,v)
		var fold := .05*sin(a*11.0)*v
		var out := cos(a)
		return Vector3(sin(a)*(wide+fold),y-.22*maxf(out,0.0)*v-.10*v*sin(a*5.0),-1.18-out*((behind if out>0 else ahead)+fold))
	quilt(round_,26,8,number*13)
	f.stick(Vector3(.0,NECK-.34,-.62),Vector3(.0,NECK-.36,-.50),.12,.09,Color("c79a45"),9)

# ------------------------------------------------------------ seven cabins

# Half width and half depth to the middle of the logs, logs to the eaves, how steep, what
# is on the roof, which side the chimney goes up, and what else had to be done.
const CABINS := {
	1:{"x":2.0,"z":1.7,"rows":8,"steep":.95,"roof":"shakes","flue":Vector2(1.0,-1),"lean":1,"feet":[Vector3(3.1,-1.0,.3),Vector3(3.1,1.0,.3)]},
	2:{"x":2.7,"z":1.45,"rows":7,"steep":.62,"roof":"turf","flue":Vector2(-1.6,-1),"porch":true,"feet":[Vector3(-2.5,2.7,.2),Vector3(2.5,2.7,.2)]},
	3:{"x":1.4,"z":1.4,"rows":15,"steep":1.15,"roof":"shakes","flue":Vector2(.6,-1),"props":true,"feet":[Vector3(2.45,.6,.2),Vector3(2.45,-.6,.2)]},
	4:{"x":1.9,"z":1.5,"rows":7,"steep":0.0,"roof":"boat","flue":Vector2(-.7,-1)},
	5:{"x":1.7,"z":1.7,"rows":3,"steep":1.55,"roof":"reeds","flue":Vector2(0.0,-1)},
	6:{"x":2.2,"z":1.6,"rows":8,"steep":.85,"roof":"patched","flue":Vector2(-1.2,-1),"doors":3},
	7:{"x":1.6,"z":1.9,"rows":8,"steep":.75,"roof":"shakes","flue":Vector2(.7,-1),"loft":true},
}
const LOGR := .145

static func flue_top(which: int) -> Vector3:
	var c: Dictionary = CABINS[which]
	var eave: float = -.25+c.rows*LOGR*1.86
	return Vector3(c.flue.x,eave+c.z*c.steep+(.95 if c.steep>0 else 1.35),-c.z-.28)

func own_house():
	var c: Dictionary = CABINS[number]
	var x: float = c.x
	var z: float = c.z
	cabin_walls(x,z,c.rows)
	var eave: float = -.25+c.rows*LOGR*1.86+.02
	var ridge: float = eave+z*c.steep
	if c.steep>0:
		gables(x,z,eave,ridge)
	match c.roof:
		"shakes":
			for s in [-1,1]:
				shakes(Vector3(-x-.5,eave-.24,s*(z+.40)),Vector3(x+.5,eave-.24,s*(z+.40)),Vector3(-x-.5,ridge+.05,0),Vector3(x+.5,ridge+.05,0),8)
			timber(Vector3(-x-.55,ridge+.13,0),Vector3(x+.55,ridge+.13,0),.09,.08,DARK,7)
		"patched":
			# Mended with whatever there was: a door, a sail, a tray, some of the old shakes.
			for s in [-1,1]:
				shakes(Vector3(-x-.5,eave-.24,s*(z+.40)),Vector3(x+.5,eave-.24,s*(z+.40)),Vector3(-x-.5,ridge+.05,0),Vector3(x+.5,ridge+.05,0),7)
			var up := atan2(ridge-eave+.29,z+.40)
			var tilt := Basis(Vector3.RIGHT,up)
			for q in [[-1.3,.45,1.0,1.5,Color("5f7f86")],[.35,.55,.8,1.0,LINEN.darkened(.1)],[1.5,.35,.9,.8,Color("9a4a38")]]:
				var p := Vector3(q[0],lerpf(eave-.24,ridge+.05,q[1]),lerpf(z+.40,0,q[1]))
				beam(p+tilt*Vector3(0,.13,0),Vector3(q[2],.05,q[3]),q[4],tilt*Basis(Vector3.UP,.08*q[0]))
			timber(Vector3(-x-.55,ridge+.13,0),Vector3(x+.55,ridge+.13,0),.09,.08,DARK,7)
		"reeds":
			for s in [-1,1]:
				reeds(Vector3(-x-.45,.12,s*(z+.62)),Vector3(x+.45,.12,s*(z+.62)),Vector3(-x-.45,ridge+.1,0),Vector3(x+.45,ridge+.1,0),9)
			timber(Vector3(-x-.55,ridge+.2,0),Vector3(x+.55,ridge+.2,0),.10,.09,DARK,7)
		"turf":
			sods(x,z,eave,ridge)
		"boat":
			# An old lake boat, upside down. It fitted, so they stopped looking.
			for k in 2:
				timber(Vector3(-x-.2,eave+.02,(k*2-1)*z*.75),Vector3(x+.2,eave+.02,(k*2-1)*z*.75),.10,.10,DARK,7)
			keel_up(x+1.0,z+.42,eave+.05)
	var front := z+.03
	if c.roof=="reeds":
		# The thatch comes to the ground, so one goes in at the end.
		f.place = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0,0,0))
		front = x+.03
	door(Vector3(0,-.02,front),1.25,1.45)
	beam(Vector3(0,1.56,front+.07),Vector3(1.7,.2,.26))
	for s in [-1,1]:
		beam(Vector3(s*.73,.74,front+.05),Vector3(.15,1.55,.24))
	beam(Vector3(0,-.02,front+.43),Vector3(1.45,.16,.55),SHAKE)
	f.place = Transform3D.IDENTITY
	if c.get("doors",1)>1:
		# Three doors, one behind which there's a wall. They'd been given them.
		for q in [[-1.45,Color("7c3f33")],[1.45,Color("4f6b52")]]:
			beam(Vector3(q[0],.72,front+.03),Vector3(.86,1.42,.09),q[1])
			beam(Vector3(q[0],1.48,front+.06),Vector3(1.05,.14,.16),DARK)
			f.box(Vector3(q[0]+.3,.7,front+.10),Vector3(.05,.12,.05),Color(IRON,.2))
	for w in PANES[number]:
		var way: String = w[0]
		var turn := Basis.IDENTITY if way=="+z" else Basis(Vector3.UP,PI*.5*(1 if way=="+x" else -1))
		var at := Vector3(w[1],w[2],w[3]-.035) if way=="+z" else Vector3((w[3]-.035)*(1 if way=="+x" else -1),w[2],w[1])
		window(at,turn)
	chimney(c)
	if c.has("lean"):
		# A lean-to for the wood, on the east side.
		for q in [-1,1]:
			timber(Vector3(x+1.15,-.3,q*1.05),Vector3(x+1.1,1.15,q*1.05),.07,.06,DARK,7)
		shakes(Vector3(x+1.4,1.02,1.35),Vector3(x+1.4,1.02,-1.35),Vector3(x+.1,1.72,1.35),Vector3(x+.1,1.72,-1.35),4)
		for i in 21:
			var p := Vector3(x+.45+(i/7)*.2,.06+(i%7)*.15,-.85+f.rng.randf()*.1)
			timber(p,p+Vector3(0,0,1.7),.085,.08,LOG.lerp(PALE,f.rng.randf()),6)
	if c.has("porch"):
		for q in [-1,0,1]:
			if q:
				timber(Vector3(q*(x-.2),-.3,z+1.25),Vector3(q*(x-.2),1.42,z+1.25),.075,.065,LOG,7)
		timber(Vector3(-x-.1,1.44,z+1.25),Vector3(x+.1,1.44,z+1.25),.07,.07,LOG,7)
		shakes(Vector3(-x-.25,1.38,z+1.5),Vector3(x+.25,1.38,z+1.5),Vector3(-x-.25,1.86,z+.12),Vector3(x+.25,1.86,z+.12),4)
		beam(Vector3(1.55,.36,z+.45),Vector3(1.3,.07,.36),PALE.lerp(LOG,.5))
		for q in [-1,1]:
			beam(Vector3(1.55+q*.5,.16,z+.45),Vector3(.10,.36,.3),DARK)
	if c.has("props"):
		# It leans. Two poles say it doesn't.
		for q in [-1,1]:
			timber(Vector3(x+1.15,-.3,q*.6),Vector3(x+.1,2.7,q*.6),.09,.075,LOG,7)
		beam(Vector3(0,1.98,z+.55),Vector3(1.9,.1,.9),LOG)
		for q in [-1,1]:
			timber(Vector3(q*.85,1.98,z+.95),Vector3(q*.85,1.45,z+.12),.05,.05,DARK,6)
			timber(Vector3(q*.9,2.02,z+.95),Vector3(q*.9,2.5,z+.95),.04,.04,DARK,6)
		timber(Vector3(-.95,2.5,z+.95),Vector3(.95,2.5,z+.95),.04,.04,DARK,6)
	if c.has("loft"):
		# A hoist over the door, and a basket on it that is somebody's supper.
		timber(Vector3(0,eave+.1,z+.1),Vector3(0,eave+.18,z+1.1),.07,.06,DARK,6)
		Jetty.rope(f,Vector3(0,eave+.12,z+1.02),Vector3(0,1.0,z+1.02),.0)
		f.stick(Vector3(0,.74,z+1.02),Vector3(0,.98,z+1.02),.15,.22,Color("a47b48"),9)

const PANES := {
	1:[["+z",-1.35,1.0,1.835,"small"],["+z",1.35,1.0,1.835,"small"],["-x",0.0,1.0,2.135,"small"]],
	2:[["+z",-1.7,.95,1.585,"small"],["+z",1.35,1.02,1.585,"small"],["+x",0.0,1.0,2.835,"small"],["-x",0.0,1.0,2.835,"small"]],
	3:[["+z",.0,2.75,1.535,"small"],["+x",.0,1.1,1.535,"small"],["+x",.2,3.0,1.535,"small"],["-x",.0,3.0,1.535,"small"]],
	4:[["+z",-1.3,.95,1.635,"small"],["+z",1.3,1.05,1.635,"small"],["+x",.0,1.0,2.035,"small"]],
	5:[["+x",.0,1.95,1.80,"small"],["-x",.0,1.0,1.835,"small"]],
	6:[["+x",0.0,1.0,2.335,"small"],["-x",.0,1.0,2.335,"small"]],
	7:[["+z",-1.12,.95,2.035,"small"],["+x",-.8,1.0,1.735,"small"],["+x",.8,1.0,1.735,"small"],["-x",.0,1.0,1.735,"small"]],
}

func cabin_walls(x: float,z: float,rows: int):
	cabin(x,z,-.25,rows,LOGR,-1)

func gables(x: float,z: float,eave: float,ridge: float):
	for s in [-1,1]:
		var n := 9
		for i in n:
			var t := (i+.5)/n*2-1
			var h := (1-absf(t))*(ridge-eave)
			if h>.1:
				beam(Vector3(s*x,eave+h*.5-.04,t*z),Vector3(.08,h,2*z/n-.015),LOG)
	for t in [0.0,.5,1.0]:
		for s in [-1,1]:
			var y := lerpf(ridge,eave,t)-.08
			timber(Vector3(-x-.45,y,s*z*t),Vector3(x+.45,y,s*z*t),.085,.075,DARK,6)

func sods(x: float,z: float,eave: float,ridge: float):
	const GREEN := [Color("7f8a5c"),Color("8f9666"),Color("727e52"),Color("878d60")]
	for s in [-1,1]:
		var n := 12
		var m := 6
		for i in n:
			for k in m:
				var u0 := lerpf(-x-.45,x+.45,float(i)/n)
				var u1 := lerpf(-x-.45,x+.45,float(i+1)/n)
				var p := func(u: float,v: float) -> Vector3:
					var bump := .06*sin(u*2.3+v*4.0)+.05*cos(u*5.1-v*3.0)
					return Vector3(u,lerpf(eave-.12,ridge+.22,1.0-pow(1.0-v,1.35))+bump,s*lerpf(z+.45,0,v))
				f.u_axis = Vector3.RIGHT
				f.v_axis = Vector3.BACK
				f.plate(p.call(u0,float(k)/m),p.call(u1,float(k)/m),p.call(u1,float(k+1)/m),p.call(u0,float(k+1)/m),Vector3.UP,Color(GREEN[f.rng.randi()%4].darkened(f.rng.randf()*.12),f.rng.randf()))
				if f.rng.randf()<.7:
					var at: Vector3 = p.call(lerpf(u0,u1,f.rng.randf()),(k+f.rng.randf())/m)
					for q in 3:
						var tip := at+Vector3(f.rng.randf_range(-.12,.12),f.rng.randf_range(.16,.30),f.rng.randf_range(-.08,.08))
						f.plate(at-Vector3(.03,0,0),at+Vector3(.03,0,0),tip,tip,Vector3(0,.4,1),Color(GREEN[f.rng.randi()%4].lightened(.12),.4))
		for i in n:
			var u0 := lerpf(-x-.45,x+.45,float(i)/n)
			var u1 := lerpf(-x-.45,x+.45,float(i+1)/n)
			beam(Vector3((u0+u1)*.5,eave-.22,s*(z+.43)),Vector3(u1-u0,.20,.08),Color("6b5238"))
	for s in [-1,1]:
		f.plate(Vector3(s*(x+.45),eave-.3,-z-.4),Vector3(s*(x+.45),eave-.3,z+.4),Vector3(s*(x+.45),ridge+.2,0),Vector3(s*(x+.45),ridge+.2,0),Vector3(s,0,0),Color(DARK.darkened(.4),.3))

func keel_up(x: float,z: float,base: float):
	var shape := func(t: float,s: float) -> Vector3:
		var full := pow(maxf(0.0,1.0-pow(absf(t),2.6)),.6)
		return Vector3(t*x,base+1.05*pow(maxf(0.0,1.0-pow(absf(s),1.9)),.75)*(.35+.65*full)+.16*pow(absf(t),4.0),s*z*full)
	f.u_axis = Vector3.RIGHT
	f.v_axis = Vector3.BACK
	for i in 14:
		for k in 10:
			var a: Vector3 = shape.call(i/7.0-1,k/5.0-1)
			var b: Vector3 = shape.call((i+1)/7.0-1,k/5.0-1)
			var c: Vector3 = shape.call((i+1)/7.0-1,(k+1)/5.0-1)
			var d: Vector3 = shape.call(i/7.0-1,(k+1)/5.0-1)
			# Planks, painted once.
			var plank: Color = [Color("7f8b8c"),Color("8d9592"),Color("77827f"),SHAKE,Color("868f8e")][k%5 if k<5 else 9-k]
			f.plate(a,b,c,d,Vector3(0,1,(k-4.5)*.3),Color(plank.darkened(f.rng.randf()*.12),k*.1))
	for i in 14:
		f.tube(shape.call(i/7.0-1,0.0)+Vector3(0,.05,0),shape.call((i+1)/7.0-1,0.0)+Vector3(0,.05,0),.055,.055,DARK,6)

func chimney(c: Dictionary):
	var top := flue_top(number)
	var n := ceili((top.y+.1)/.42)
	for i in n:
		var y := -.1+i*.42
		var w := lerpf(.62,.36,minf(1,i/5.0))
		for k in 2:
			f.box(Vector3(top.x+(k-.5)*w*.94,y+f.rng.randf()*.03,top.z),Vector3(w*.94,.41,.56-.02*mini(i,8))*f.rng.randf_range(.94,1.04),Color(Color("aca89e").darkened(f.rng.randf()*.35),f.rng.randf()),Basis(Vector3.UP,f.rng.randf_range(-.06,.06)))
	f.box(Vector3(top.x,-.1+n*.42-.18,top.z),Vector3(.5,.10,.34),Color(HOLE,.3))
