extends Node3D

const SOUTH = preload("res://motion.gd").SOUTH
var plants = preload("res://thicket.gd").new()
var motion
var batches := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var stone_material := ShaderMaterial.new()
var tiles := {}

# Workshop tiles (world/map.gd) carry their own baked heights.
var map = preload("res://world/map.gd").shared()
var workshop: Rect2 = map.extent

func ground(x: float,n: float) -> float:
	if map.tiled() or (workshop.has_area() and workshop.has_point(Vector2(x,n)) and map.covers(Vector2(x,n))):
		return map.height(Vector2(x,n))
	if n<=0:
		if n>SOUTH:
			var slope := smoothstep(0,22,-n)*smoothstep(0,20,n-SOUTH)
			return slope*(1.5+.85*sin(n*.081)+.38*sin(x*.27+n*.09))
		n -= SOUTH
		if absf(x-179)<6 and absf(n+11)<2.2:
			return .8*cos((x-179)*PI/12)
		return smoothstep(97,117,x)*smoothstep(8,23,absf(x-179))*smoothstep(0,7,-n)*(.32*sin(x*.23)+.24*cos(n*.34))*(1-smoothstep(230,242,x))
	var outside := smoothstep(0,5,maxf(absf(x-29)-15,absf(n-21)-12))
	return smoothstep(0,5,n)*3*smoothstep(60,81,n) + smoothstep(0,5,n)*outside*(0.42*sin(x*.29)+.28*cos(n*.46))*smoothstep(5,18,abs(x-50))*smoothstep(5,15,abs(n-55))

func at(x: float,n: float,y:=0.0) -> Vector3:
	return Vector3(x,ground(x,n)+y,-n)

func piece(kind:String, p:Vector3, size:Vector3, paint:String, spin:=0.0):
	var basis := Basis(Vector3.UP,spin).scaled_local(size)
	# Keep consuming the same placement RNG even when replacing old road tiles.
	if kind == "road":
		return
	batches[kind].append([Transform3D(basis,p),Color(paint)])

func solid(x,n,r):
	motion.obstacles.append(Vector3(x,n,r+.28))

func triangle(a,b,c,color):
	var cell := Vector2i(floori(a.x/32),floori(-a.z/32))
	if not tiles.has(cell):
		tiles[cell] = SurfaceTool.new()
		tiles[cell].begin(Mesh.PRIMITIVE_TRIANGLES)
	var terrain: SurfaceTool = tiles[cell]
	terrain.set_color(color)
	for v in [a,b,c]:
		terrain.add_vertex(v)

func build_land():
	for x in range(7,126):
		for n in range(-24,126):
			if n>=51 and n<59:
				continue
			var a := at(x,n)
			var b := at(x+1,n)
			var c := at(x+1,n+1)
			var d := at(x,n+1)
			var mix_factor := .5+.21*sin(x*.4+n*.31)+.21*sin(n*.56-x*.17)
			var col := Color("466832").lerp(Color("899545"),mix_factor).darkened(rng.randf()*.018)
			if n>68 and abs(x-50)<21:
				col = col.darkened(.21)
			if n>=0:
				triangle(a,c,b,col)
				triangle(a,d,c,col.lightened(.009))
	# A separate deterministic paint pass keeps the original layout RNG intact.
	for x in range(7,300):
		for n in range(int(SOUTH)-92,0 if x<126 else int(SOUTH)+38):
			if x>=173 and x<185:
				continue
			var a := at(x,n)
			var b := at(x+1,n)
			var c := at(x+1,n+1)
			var d := at(x,n+1)
			var col := Color("466832").lerp(Color("a69942"),.5+.23*sin(x*.4+n*.31)+.24*sin(n*.56-x*.17))
			if x>195:
				col = col.darkened(.34)
			triangle(a,c,b,col)
			triangle(a,d,c,col)
	var noise := FastNoiseLite.new()
	noise.frequency = .036
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(512,512)
	image.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/meadow.gdshader")
	var grain := ImageTexture.create_from_image(image)
	mat.set_shader_parameter("south_origin",SOUTH)
	mat.set_shader_parameter("causeway",preload("res://art/causeway.png"))
	stone_material.shader = preload("res://art/stone.gdshader")
	stone_material.set_shader_parameter("grain",grain)
	for terrain in tiles.values():
		terrain.generate_normals()
		var land := MeshInstance3D.new()
		land.mesh = terrain.commit()
		land.material_override = mat
		add_child(land)
	tiles.clear()

func rock(x,n,r,blocking=true):
	rng.randi_range(0,2) # legacy stone tint
	var angle := rng.randf()*6
	if (n==4 and x>=32 and x<=38) or (x==96 and n<4) or (n==4 and x>96):
		return
	if n in [51,59] and not blocking:
		var size := .69+.17*sin(x*1.79+n)
		piece("bank",at(x,n+.19*sin(x*1.37),-.09),Vector3(size*1.34,size*1.08,size),"eadac2",angle)
		piece("bank",at(x+.36,n+.49*sign(55-n),-.27),Vector3(.56,.68,.49),"bab6a9",-angle)
	elif village_plot(x,n):
		return
	elif abs(x-50)<23 and n>7 and n<51:
		placed_asset(preload("res://art/shale0.glb"),at(x,n),r,angle)
	else:
		piece("bank",at(x,n),Vector3.ONE*r, "eddfc0",angle)
	if blocking:
		solid(x,n,r*.84)

func placed_asset(asset: PackedScene, pos: Vector3, size: float, angle: float):
	var model = asset.instantiate()
	add_child(model)
	model.position = pos
	model.scale = Vector3.ONE*size
	model.rotation.y = angle
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = stone_material
	return model

func village_plot(x,n):
	return x>=11 and x<=44 and n>=8 and n<=33

func pine(x,n,h):
	if village_plot(x,n):
		return
	solid(x,n,.34)
	plants.tree(at(x,n),h*(.77 if x==44 and n==40 else 1.12))

func part(parent,mesh,pos,dims,paint):
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.scale = dims
	if mesh is CylinderMesh:
		mesh.height = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(paint)
	item.material_override = mat
	parent.add_child(item)
	return item

func trail(start: Vector2,finish: Vector2,width: int):
	var length := int(start.distance_to(finish)*2)
	var forward := start.direction_to(finish)
	for i in length:
		for j in width:
			var p := start.lerp(finish,float(i)/length)+forward.orthogonal()*(j-(width-1)*.5)*.64
			piece("road",at(p.x,p.y,-.12+rng.randf()*.016),Vector3(.69,.30,.54),["ab8759","b9996e","bfa576","af885c"][rng.randi_range(0,3)], forward.angle()-PI/2+rng.randf_range(-.07,.07))

func build(world):
	motion = world
	# The tiles are the whole world: nothing of the old map is built.
	if map.tiled():
		return
	rng.seed = 91
	plants.rng.seed = 263
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	var wall = preload("res://art/wall.glb").instantiate()
	var masonry = wall.find_children("*","MeshInstance3D",true,false)[0].mesh
	wall.free()
	shapes = {"wall":masonry,"stone":stone,"box":BoxMesh.new(),"wood":BoxMesh.new(),"water":BoxMesh.new()}
	var bank = preload("res://art/shale1.glb").instantiate()
	shapes["bank"] = bank.find_children("*","MeshInstance3D",true,false)[0].mesh
	bank.free()
	for key in shapes:
		batches[key] = []
	build_land()
	# Coastal shelf, channel and foam.
	piece("water",Vector3(-41,-3.6,-50),Vector3(100,.2,160),"227c88")
	piece("water",Vector3(66,-.45,-55),Vector3(120,.2,8.3),"15656e")
	for i in range(-22,125):
		piece("bank",Vector3(7+.63*sin(i*2),-2.15,-i),Vector3(2.28,2.6,2.15),"d6bba0",i)
		rock(8,i,rng.randf_range(.8,1.45))
		if i%3==0:
			rock(96,i,2.5)
		for edge in [4,96]:
			rock(i,edge,rng.randf_range(.86,1.4))
		if i>7:
			for edge in [51,59]:
				if abs(i-50)>2:
					rock(i,edge,.64,false)
	for i in 480:
		var pos := Vector3(rng.randf_range(7,102),-.34,-rng.randf_range(51,59))
		if i%2:
			pos = Vector3(rng.randf_range(-15,6),-3.48,-rng.randf_range(0,100))
		piece("box",pos,Vector3(rng.randf_range(.2,1.2),.025,.05),"98dcd0")
	for i in 24:
		piece("box",Vector3(6.1+rng.randf()*.4,-2,-51.2-i*.32),Vector3(.65,3.28,.4),"80d6d6")
	trail(Vector2(50,5),Vector2(50,51),5)
	trail(Vector2(50,59),Vector2(50,96),5)
	trail(Vector2(50,63),Vector2(95,70),3)
	trail(Vector2(50,77),Vector2(30,73),2)
	trail(Vector2(30,73),Vector2(11,73),2)
	for i in 20:
		piece("wood",at(50,51.2+i*.4,-.06+.012*sin(i*43)),Vector3(3.35+.12*sin(i),.21,.38),"a76035" if i%3 else "b77b47")
	for s in [-1,1]:
		for i in 5:
			piece("wood",at(50+s*1.6,51+2*i,.32),Vector3(.23,1.31,.23),"613620")
		piece("wood",at(50+s*1.6,55,.78),Vector3(.15,.16,8.5),"895133")
		for i in range(27,49):
			if i in [34,35,36,44,45,46]:
				continue
			var x = 50+s*7
			solid(x,i,.61)
			for j in rng.randi_range(2,4):
				piece("wall",at(x,i,.17+.34*j),Vector3(.88,.34,.99),["706855","998970","8b8069","aaa085"][j],rng.randf()*.13)
		solid(50+s*2.6,27,.74)
	var arch = placed_asset(preload("res://art/old_arch.glb"),at(50,27),1,0)
	part(arch,BoxMesh.new(),Vector3(0,4.99,0),Vector3(.085,.24,.085),"654725")
	var ring := TorusMesh.new()
	ring.inner_radius = .39
	ring.outer_radius = .49
	part(arch,ring,Vector3(0,4.49,0),Vector3.ONE,"c68a39").rotation.x = PI/2
	for i in 180:
		var x := rng.randf_range(12,94)
		var n := rng.randf_range(6,94)
		if abs(x-50)<10 or abs(n-55)<7 or abs(n-73)<6 or abs(n-63-(x-50)*.155)<3:
			continue
		if i%3:
			rock(x,n,rng.randf_range(.52,1.8))
		else:
			pine(x,n,rng.randf_range(4,8))
	for i in 58:
		var x := 50+rng.randf_range(4,19)*(-1 if i%2 else 1)
		var n := rng.randf_range(70,96)
		if x<50 and abs(n-77-(x-50)*.2)<2:
			continue
		pine(x,n,rng.randf_range(5,9))
	for spot in [Vector2(42,19),Vector2(61,25),Vector2(56,9),Vector2(44,40)]:
		pine(spot.x,spot.y,6)
	dress_fields()
	meadow_details()
	# Small ferns at the roots tie the trees to the meadow.
	var roots := RandomNumberGenerator.new()
	roots.seed = 402
	for trunk in plants.trunks:
		for i in 14:
			var pos: Vector3 = trunk+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*roots.randf_range(.34,1.05)
			var h := roots.randf_range(.27,.65)
			plants.spray(at(pos.x,-pos.z,h*.39),h*1.54,h,7 if i%3 else 0,.78)
	plants.under = plants.under.filter(func(item):
		var p: Vector3 = item[0].origin
		return not village_plot(p.x,-p.z))
	var builder = preload("res://hamlet.gd").new()
	builder.build(self)
	preload("res://east.gd").new().build(self,builder)
	preload("res://headland.gd").new().build(self,builder)
	plants.draw(self)
	for key in shapes:
		var regions := {}
		for item in batches[key]:
			var pos: Vector3 = item[0].origin
			var region := Vector2i(floori(pos.x/24),floori(-pos.z/24))
			if not regions.has(region):
				regions[region] = []
			regions[region].append(item)
		for items in regions.values():
			draw_batch(key,items)
	# MultiMeshes own the transforms now.
	batches.clear()
	plants.under.clear()
	plants.crown.clear()
	plants.limbs.clear()

func draw_batch(key,items):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = shapes[key]
	mm.instance_count = items.size()
	for i in mm.instance_count:
		var data = items[i]
		mm.set_instance_transform(i,data[0])
		mm.set_instance_color(i,data[1])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	if key == "water":
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if key in ["wood","water"]:
		var wash := ShaderMaterial.new()
		wash.shader = preload("res://art/timber.gdshader") if key=="wood" else preload("res://art/water.gdshader")
		wash.set_shader_parameter("grain",stone_material.get_shader_parameter("grain"))
		instance.material_override = wash
		add_child(instance)
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	if key=="lit":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.material_override = stone_material if key in ["wall","bank"] else mat
	add_child(instance)

# Use a separate seed so dressing cannot change the playable obstacle layout.
func meadow_details():
	var detail := RandomNumberGenerator.new()
	detail.seed = 2601
	# Ivy follows the mouldings and trails down the damp western pier.
	for i in 48:
		var angle := detail.randf_range(.28,1.02) if i<19 else detail.randf_range(1.91,3.1)
		var radius := detail.randf_range(3.15,3.35)
		var x := radius*cos(angle)
		var y := 3.24+radius*sin(angle)
		var length := detail.randf_range(.14,.62)
		if i%8==0:
			length *= 2.6
		for j in 6:
			var w := detail.randf_range(.27,.53)*(1-j*.094)
			plants.spray(Vector3(50+x+.07*sin(j),y-length*j/6,-26.16-detail.randf_range(-.07,.1)),w,w,4+j%4,detail.randf_range(.72,1.14))
	for i in 60:
		var h := detail.randf_range(.14,3.38)
		plants.spray(Vector3(46.84+.23*sin(h*3)+detail.randfn(0,.13),h,-26.14),.49,.53,4+i%4,detail.randf_range(.71,1.1))
	for item in batches["wall"]:
		var t: Transform3D = item[0]
		var p := t.origin
		var tilt := detail.randf_range(-.14,.14)
		t.basis = t.basis.rotated(Vector3.FORWARD,tilt)
		t.origin.x += detail.randf_range(-.12,.12)
		t.origin.y += detail.randf_range(-.052,.04)
		item[0] = t
		if detail.randf()<.47:
			for j in 6:
				plants.spray(p+Vector3(detail.randfn(0,.24),.23,detail.randfn(0,.28)),.64,.52,4+j%4,detail.randf_range(.61,.93))
	for base in [Vector2(42,19),Vector2(61,25),Vector2(44,40),Vector2(56,9),Vector2(47.4,27),Vector2(52.6,27)]:
		for i in 16:
			var p: Vector2 = base+Vector2.from_angle(detail.randf()*TAU)*detail.randf_range(.28,1.46)
			var h := detail.randf_range(.31,.92)
			if abs(p.x-50)>2.05:
				plants.spray(at(p.x,p.y,h*.37),h*1.58,h*1.23,4+i%4,detail.randf_range(.66,.98))
	var rocks = [preload("res://art/shale0.glb"),preload("res://art/shale1.glb")]
	for base in [Vector2(42,19),Vector2(61,25),Vector2(44,40),Vector2(47.4,27),Vector2(52.6,27)]:
		for i in 5:
			var offset := Vector2.from_angle(detail.randf()*TAU)*detail.randf_range(.42,1.34)
			var p: Vector2 = base+offset
			if abs(p.x-50)>2.1:
				placed_asset(rocks[i%2],at(p.x,p.y),detail.randf_range(.19,.54),detail.randf()*TAU)
	# Fine grasses follow drifts, leaving a shorter sward in the fighting space.
	for i in 490:
		var cx := detail.randf_range(31,69)
		var cy := detail.randf_range(9,50)
		var flower := 1+i%3 if i%4==0 else 0
		var scale_factor := detail.randf_range(.45,1.25)
		for j in 9:
			var x := cx+detail.randfn(0,.74)
			var n := cy+detail.randfn(0,.42)
			var h := detail.randf_range(.32,.73)*scale_factor*smoothstep(1.35,2.65,abs(x-50))
			h *= .23+.77*smoothstep(.5,3.1,Vector2(x-53.6,n-36).length())
			if h>.13 and Vector2(x-57,n-22).length()>3.95:
				plants.spray(at(x,n,h*.44),h*1.22,h,flower if j<5 else 0,detail.randf_range(.64,1.0))
	for side in [-1,1]:
		for i in 72:
			var n := detail.randf_range(26,49)
			var x: float = 50+side*7+detail.randfn(0,.7)
			if i<16:
				n = detail.randfn(27,.68)
				x = 50+side*detail.randf_range(2.62,4.55)
			if (n>33.4 and n<36.6) or (n>43.5 and n<46.5):
				continue
			var h := detail.randf_range(.28,.91)
			piece("wall",at(x,n,.04),Vector3(h,.6*h,h*.81),"998774",i)
			for j in 4:
				plants.spray(at(x+detail.randfn(0,.32),n+detail.randfn(0,.32),h*.48),h*1.36,h*1.24,4+j%4,detail.randf_range(.58,1.1))
		for i in 16:
			var x: float = 50+side*(7+detail.randf_range(.4,7))
			var n := detail.randf_range(13,45)
			if Vector2(x-57,n-22).length()<5.1:
				continue
			for j in 13:
				var h := detail.randf_range(.56,1.52)
				plants.spray(at(x+detail.randfn(0,.73),n+detail.randfn(0,.52),h*.41),h*1.5,h*1.44,4+j%4,detail.randf_range(.71,1.14))
	for i in 430:
		var x := 50+detail.randfn(1.52,.34)*(-1 if i%2 else 1)
		var r := detail.randf_range(.04,.23)
		piece("stone",at(x,detail.randf_range(13,41)),Vector3(r,r*.43,r*.81),"87725a" if i%3 else "baa17c",i)

func dress_fields():
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 306
	for i in 2300:
		var x := scatter.randf_range(9,96)
		var n := scatter.randf_range(4,96)
		if (absf(x-50)<18 and n>8 and n<50) or absf(n-55)<4 or absf(x-50)<2:
			continue
		if (x>49 and absf(n-63-(x-50)*.155)<1.6) or (x<51 and absf(n-73-maxf(0,x-30)*.2)<1.25):
			continue
		for j in 7:
			var h := scatter.randf_range(.24,.74)
			plants.spray(at(x+scatter.randfn(0,.6),n+scatter.randfn(0,.43),h*.42),h*1.47,h,
				1+i%3 if i%5==0 and j<4 else 0,scatter.randf_range(.62,1.04))
	for i in 300:
		var n := scatter.randf_range(5,96)
		var x := scatter.randf_range(8.6,11.2)
		if abs(n-73)>1.2:
			piece("bank",at(x,n,-.08),Vector3.ONE*scatter.randf_range(.2,.68),"dac39d",i)
			plants.spray(at(x,n,.28),.98,.73,4+i%4,.83)
	for side in [-1,1]:
		for i in 5:
			var x: float = 50+side*1.6
			var n := 51+2*i
			piece("wall",at(x,n,.08),Vector3(.48,.39,.54),"9c835f",.03*i)
			piece("wood",at(x,n,1.02),Vector3(.36,.095,.36),"d29949")
			for y in [.56,.62,.94]:
				piece("box",at(x,n,y),Vector3(.265,.047,.265),"d0a267")
		for i in 160:
			var x: float = 50+side*scatter.randf_range(2.3,40)
			var n := 51 if i%2 else 59
			var h := scatter.randf_range(.35,1.1)
			plants.spray(at(x,n+signf(n-55)*.44,h*.42),h*1.14,h,4+i%4,.84)
	# The roof has fallen in. Uprights occupy existing stone and tree footprints.
	for post in [Vector2(57,27),Vector2(60.48,20.36),Vector2(61,25)]:
		for j in 4:
			piece("wall",at(post.x,post.y,j*.32+.14),Vector3(1.03,.34,1.07),"ac9370",.06*j)
		piece("wood",at(post.x,post.y,1.66),Vector3(.38,3.58,.42),"875337")
	for j in 5:
		piece("wood",at(59,25.98,2.46+j*.22),Vector3(4.74,.206,.16),"96512c",.464)
	piece("wood",at(59,25.98,3.49),Vector3(5.08,.25,.53),"603921",.464)
	# Shattered floorboards follow the uneven threshold.
	for j in 15:
		var x := 54.3+.365*j
		var n := 19.57+.12*sin(j*1.68)
		piece("wood",at(x,n,-.046),Vector3(.352,.162,.77+.26*cos(j)),"99623a",.05*sin(j))
		piece("box",at(x,n,.037),Vector3(.044,.013,.043),"443528")
	for j in 8:
		piece("wall",at(59.85,20.6+j*.48,.045),Vector3(.47,.24,.53),"938664",.09*j)
	for j in 7:
		var x := 57.32+j*.095
		var h := 1.44+.17*cos(j*2)
		piece("box",at(x,26.59-j*.047,3.36-h*.5),Vector3(.112,h,.055),"bd4821" if j%3 else "df6926",.46)
		piece("box",at(x,26.55-j*.047,3.44-h),Vector3(.112,.065,.062),"ecac44",.46)
	# Paired eclipse lamps mark the surviving malt house lintel.
	for p in [Vector2(57,26.57),Vector2(60.48,20.36)]:
		piece("wood",at(p.x,p.y,2.99),Vector3(1.62,.14,.21),"694022")
		var x: float = p.x-.65
		piece("box",at(x,p.y,2.72),Vector3(.045,.48,.045),"3f2a26")
		for h in [2.08,2.55]:
			piece("wood",at(x,p.y,h),Vector3(.42,.09,.42),"4d3225")
		var lamp = part(self,BoxMesh.new(),at(x,p.y,2.32),Vector3(.29,.4,.29),"ffcc63")
		lamp.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for side in [-1,1]:
			piece("box",at(x+.143*side,p.y-.15,2.32),Vector3(.04,.49,.04),"553021")
	for j in 110:
		var x := scatter.randfn(58.4,.48)
		var n := scatter.randfn(23.65,.35)
		piece("box",at(x,n,.038),Vector3(.067,.038,.044),"f1b74a",j)
	for j in 5:
		var p := at(60.25+.37*sin(j*3),20.36+.41*cos(j*3),.43+j*.13)
		piece("stone",p,Vector3(.69,.98,.68),"dbad69",j)
		piece("wood",p+Vector3.UP*.41,Vector3(.27,.12,.28),"774129",j)
