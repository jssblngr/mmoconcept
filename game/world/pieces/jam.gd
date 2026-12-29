@tool
extends RefCounted

# SPOILERS. Two ways over water that nobody built for walking on: the last log drive, which
# stopped halfway down the outlet of Mudpool and has grass on it now, and the beavers' dams.
# One mesh each, of two surfaces: the wood and the turf. deck.gd places them and says where
# they can be walked. They run along z. The Jam lies due east, so x points north, up
# the river: what is high of it is piled there, where it hides nobody from the camera.

const Forge = preload("res://world/pieces/forge.gd")
const Jetty = preload("res://world/pieces/jetty.gd")
const TOP := .30
const LOGS := [Color("c2b6a4"),Color("a99a86"),Color("cdc1ad"),Color("988a77"),Color("b5aa9a")]
const TURF := [Color("3f4a1e"),Color("36421b"),Color("4a5222"),Color("2f3a1a")]
const WORN := Color("5f4f36")
const MUD := Color("33291b")
const STICKS := [Color("8b7a62"),Color("c9b48c"),Color("77736a"),Color("6a5b48")]

static func noise(seed_: int,often: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = often
	return n

static func trunk(f,at: Vector3,way: Vector3,long: float,r: float,sides:=8):
	way = way.normalized()
	var c: Color = Jetty.tone(f,LOGS[f.rng.randi()%LOGS.size()],.2)
	Jetty.grained(f,way)
	f.u_axis = way
	f.v_axis = Vector3.UP if absf(way.y)<.7 else Vector3(.7,0,.7)
	var a := at-way*long*.5
	var b := at+way*long*.5
	f.tube(a,b,r,r*f.rng.randf_range(.72,.92),c,sides)
	# Sawn ends, paler, and never quite clean.
	for end in [[a,-way,r],[b,way,r*.80]]:
		f.disc(end[0]+end[1]*.004,end[1],end[2],Jetty.tone(f,Color("b3a184"),.25),sides)

static func jam(w: float,l: float) -> ArrayMesh:
	var f := Forge.new(int(l*37)+5)
	f.grain = 1.0
	var dice: RandomNumberGenerator = f.rng
	var half := w*.5
	# In the way, sunk in what has grown over them.
	var z := -l*.5+1.0
	while z<l*.5-1.0:
		var r := dice.randf_range(.24,.40)
		var turn := dice.randf_range(-.75,.75)+(PI*.5 if dice.randf()<.30 else 0.0)
		var long := minf(dice.randf_range(4.0,8.5),1.8*minf(l*.5-z,z+l*.5)/maxf(.2,absf(cos(turn+PI*.5)))) if absf(sin(turn))>.3 else dice.randf_range(4.5,8.5)
		trunk(f,Vector3(dice.randf_range(-1.6,1.6),TOP+dice.randf_range(.07,.14)-r,z),Vector3(cos(turn),0,sin(turn)),maxf(long,1.5),r)
		z += dice.randf_range(.55,1.35)
	# Down the river they go under one after another. All of it low: the camera stands there.
	for k in int(l*1.5):
		z = dice.randf_range(-l*.5+.6,l*.5-.6)
		var far := dice.randf_range(-.2,3.4)
		var turn := dice.randf_range(-.95,.95)+(PI*.5 if dice.randf()<.45 else 0.0)
		trunk(f,Vector3(-half-far,.12-far*.30+dice.randf_range(-.12,.08),z),Vector3(cos(turn),dice.randf_range(-.02,.20),sin(turn)),dice.randf_range(2.2,5.5),dice.randf_range(.20,.38))
	# And up it they are heaped as they came, one on the back of the other.
	var heaped := noise(7,.09)
	for k in int(l*2.6):
		z = dice.randf_range(-l*.5+.6,l*.5-.6)
		var far := dice.randf_range(.1,5.6)
		var high: float = (1.05+1.5*heaped.get_noise_1d(z))*sin(clampf(far/5.6,0,1)*PI*.80+.25)
		var turn := dice.randf_range(-.9,.9)+(PI*.5 if dice.randf()<.35 else 0.0)
		trunk(f,Vector3(half+far+.25,maxf(-.35,high)*sqrt(dice.randf())-.10,z),Vector3(cos(turn),dice.randf_range(-.16,.30),sin(turn)),dice.randf_range(2.6,6.5),dice.randf_range(.20,.42))
	# Some stand on end.
	for k in int(l/6.0):
		z = dice.randf_range(-l*.5+1.5,l*.5-1.5)
		trunk(f,Vector3(half+dice.randf_range(1.6,4.6),dice.randf_range(.9,1.6),z),Vector3(dice.randf_range(-.5,.6),1,dice.randf_range(-.6,.6)),dice.randf_range(3.0,4.6),dice.randf_range(.18,.32))
	var mesh: ArrayMesh = f.finish(Jetty.look())
	return turf(mesh,w+.9,l,int(l*3)+1,.03,.55,TURF)

# What has blown on to it and grown: a sheet laid over the way, worn along the middle.
# width: how wide it is worn.
static func turf(mesh: ArrayMesh,w: float,l: float,seed_: int,rough: float,width: float,greens: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := maxi(6,int(w/.30))
	var rows := int(l/.35)
	var lie := noise(seed_,.35)
	var patch := noise(seed_+1,.16)
	for j in rows+1:
		for i in cols+1:
			var u := float(i)/cols*2-1
			var z := (float(j)/rows-.5)*l
			var x: float = u*w*.5+.28*lie.get_noise_1d(z*2.1+i)*absf(u)
			var edge := smoothstep(.78,1.0,absf(u)+.22*patch.get_noise_2d(x*2+40,z*2))
			var y := TOP-.005+rough*lie.get_noise_2d(x*2.4,z*2.4)-.42*edge*edge
			var c: Color = greens[posmod(i*5+j*3,greens.size())].lerp(greens[0],.5)
			c = c.lerp(MUD,smoothstep(.05,.5,patch.get_noise_2d(x*1.7,z*1.7))*.7).lerp(MUD,edge*.6)
			var off: float = absf(x-.55*sin(z*.21)-.3*sin(z*.09+1.0))
			c = c.lerp(WORN,.75*smoothstep(width*1.35,width*.35,off))
			st.set_color(c.darkened(.55*absf(lie.get_noise_2d(x*9,z*9))).lightened(.10*maxf(0.0,lie.get_noise_2d(x*13+70,z*13))))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(x,y,z))
	for j in rows:
		for i in cols:
			var a := j*(cols+1)+i
			for k in [a,a+1,a+cols+2,a,a+cols+2,a+cols+1]:
				st.add_index(k)
	st.generate_normals()
	var matt := Forge.paint().duplicate() as StandardMaterial3D
	matt.roughness = 1.0
	matt.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(matt)
	return st.commit(mesh)

# Sticks and mud, w wide where one can walk, and l long.
static func dam(w: float,l: float) -> ArrayMesh:
	var f := Forge.new(int(l*53)+9)
	f.grain = 1.0
	var dice: RandomNumberGenerator = f.rng
	for k in int(l*15):
		var z := dice.randf_range(-l*.5,l*.5)
		var side := -1.0 if dice.randf()<.62 else 1.0
		var far := dice.randf()
		var at := Vector3(side*(w*.5-.25+far*(1.9 if side<0 else 1.0)),TOP+.05-.62*far+dice.randf_range(-.05,.05),z)
		var way := Vector3(side*dice.randf_range(.5,1.0),-dice.randf_range(.18,.62),dice.randf_range(-.9,.9)).normalized()
		var long := dice.randf_range(.6,1.9)
		f.u_axis = way
		f.v_axis = Vector3.UP
		var r := dice.randf_range(.025,.065)
		f.tube(at-way*long*.5,at+way*long*.5,r,r*.6,Jetty.tone(f,STICKS[k%STICKS.size()],.25),4)
	# A few laid along the top, where one treads.
	for k in int(l*7):
		var z := dice.randf_range(-l*.5+.5,l*.5-.5)
		var way := Vector3(dice.randf_range(-1.6,1.6),dice.randf_range(-.08,.08),1).normalized()
		f.u_axis = way
		f.v_axis = Vector3.UP
		var at := Vector3(dice.randf_range(-w*.5,w*.5),TOP+.015,z)
		f.tube(at-way*.5,at+way*.5,.04,.03,Jetty.tone(f,STICKS[k%STICKS.size()],.2),4)
	return turf(f.finish(Jetty.look()),w+.3,l,int(l*7)+2,.09,.42,[Color("3b3022"),Color("453726"),Color("34321d"),Color("3e3424")])
