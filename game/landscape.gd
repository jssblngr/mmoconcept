extends Node3D

var plants = preload("res://thicket.gd").new()
var motion
var batches := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var stone_material := ShaderMaterial.new()
var terrain := SurfaceTool.new()

func ground(x: float,n: float) -> float:
	return 3*smoothstep(60,81,n) + (0.42*sin(x*.29)+.28*cos(n*.46))*smoothstep(5,18,abs(x-50))*smoothstep(5,15,abs(n-55))

func at(x: float,n: float,y:=0.0) -> Vector3:
	return Vector3(x,ground(x,n)+y,-n)

func piece(kind:String, p:Vector3, size:Vector3, paint:String, spin:=0.0):
	var basis := Basis(Vector3.UP,spin).scaled_local(size)
	# Keep consuming the same placement RNG even when replacing old road tiles.
	if kind == "road" and -p.z<51:
		return
	batches["box" if kind == "road" else kind].append([Transform3D(basis,p),Color(paint)])

func solid(x,n,r):
	motion.obstacles.append(Vector3(x,n,r+.28))

func triangle(a,b,c,color):
	terrain.set_color(color)
	for v in [a,b,c]:
		terrain.add_vertex(v)

func build_land():
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			triangle(a,c,b,col)
			triangle(a,d,c,col.lightened(.009))
	var noise := FastNoiseLite.new()
	noise.frequency = .036
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(512,512)
	image.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/meadow.gdshader")
	var grain := ImageTexture.create_from_image(image)
	mat.set_shader_parameter("causeway",preload("res://art/causeway.png"))
	stone_material.shader = preload("res://art/stone.gdshader")
	stone_material.set_shader_parameter("grain",grain)
	terrain.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = terrain.commit()
	land.material_override = mat
	add_child(land)

func rock(x,n,r,blocking=true):
	var paint = ["777575","938779","b6a48d"][rng.randi_range(0,2)]
	var angle := rng.randf()*6
	if abs(x-50)<19 and n in [51,59] and not blocking:
		var size := .69+.17*sin(x*1.79+n)
		piece("bank",at(x,n+.19*sin(x*1.37),-.09),Vector3(size*1.34,size*1.08,size),"eadac2",angle)
		piece("bank",at(x+.36,n+.49*sign(55-n),-.27),Vector3(.56,.68,.49),"bab6a9",-angle)
	elif abs(x-50)<23 and n>7 and n<51:
		placed_asset(preload("res://art/shale0.glb"),at(x,n),r,angle)
	else:
		piece("stone",at(x,n,r*.14),Vector3(2*r,1.7*r,1.9*r),paint,angle)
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

func pine(x,n,h):
	solid(x,n,.34)
	if abs(x-50)<24 and n>6 and n<51:
		plants.tree(at(x,n),h*(.77 if x==44 and n==40 else 1.12))
		return
	var group := Node3D.new()
	group.position = at(x,n)
	add_child(group)
	part(group,BoxMesh.new(),Vector3(0,h*.25,0),Vector3(.48,h*.5,.48),"623f31")
	for i in 3:
		var cone := CylinderMesh.new()
		cone.radial_segments = 9
		cone.top_radius = 0
		var width = h*(.68-.12*i)
		part(group,cone,Vector3(0,h*(.49+.18*i),0),Vector3(width,h*.48,width),["224a3d","316249","53804a"][i])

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
	rng.seed = 91
	plants.rng.seed = 263
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	var blade := CylinderMesh.new()
	blade.top_radius = 0
	blade.radial_segments = 4
	blade.height = 1
	blade.rings = 0
	blade.cap_bottom = false
	var wall = preload("res://art/wall.glb").instantiate()
	var masonry = wall.find_children("*","MeshInstance3D",true,false)[0].mesh
	wall.free()
	shapes = {"wall":masonry,"stone":stone,"box":BoxMesh.new(),"blade":blade}
	var bank = preload("res://art/shale1.glb").instantiate()
	shapes["bank"] = bank.find_children("*","MeshInstance3D",true,false)[0].mesh
	bank.free()
	for key in shapes:
		batches[key] = []
	build_land()
	# Coastal shelf, channel and foam.
	piece("box",Vector3(-41,-3.6,-50),Vector3(100,.2,160),"227c88")
	piece("box",Vector3(66,-.45,-55),Vector3(120,.2,8.3),"15656e")
	for i in range(-22,125):
		piece("stone",Vector3(8,-2,-i),Vector3(5,5,4),"766859",i)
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
		piece("box",at(50,51.2+i*.4,-.06),Vector3(3.35,.21,.38),"a76035" if i%3 else "b77b47")
	for s in [-1,1]:
		for i in 5:
			piece("box",at(50+s*1.6,51+2*i,.32),Vector3(.23,1.31,.23),"613620")
		piece("box",at(50+s*1.6,55,.78),Vector3(.15,.16,8.5),"895133")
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
	for i in 6800:
		var x := rng.randf_range(9,97)
		var n := rng.randf_range(4,96)
		if abs(x-50)<1.8 or abs(n-55)<4.6 or abs(n-63-(x-50)*.155)<1.3:
			continue
		var p := at(x,n,.04)
		for j in 3:
			var height := rng.randf_range(.21,.47)
			if abs(x-50)<18 and n>8 and n<50:
				continue
			piece("blade",p+Vector3(.09*j,0,.06*j),Vector3(.12,height,.13),"6a8534" if j else "dae270")
		if i%4==0 and (abs(x-50)>=18 or n<=8 or n>=50):
			piece("stone",p+Vector3.UP*.19,Vector3(.18,.16,.18),["fff0cc","ffbb19","9993ff"][i%3])
	meadow_details()
	# Small ferns at the roots tie the trees to the meadow.
	var roots := RandomNumberGenerator.new()
	roots.seed = 402
	for trunk in plants.trunks:
		for i in 14:
			var pos: Vector3 = trunk+Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*roots.randf_range(.34,1.05)
			var h := roots.randf_range(.27,.65)
			plants.spray(at(pos.x,-pos.z,h*.39),h*1.54,h,7 if i%3 else 0,.78)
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
	if key == "blade":
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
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
			if h>.13:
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
			for j in 13:
				var h := detail.randf_range(.56,1.52)
				plants.spray(at(x+detail.randfn(0,.73),n+detail.randfn(0,.52),h*.41),h*1.5,h*1.44,4+j%4,detail.randf_range(.71,1.14))
	for i in 430:
		var x := 50+detail.randfn(1.52,.34)*(-1 if i%2 else 1)
		var r := detail.randf_range(.04,.23)
		piece("stone",at(x,detail.randf_range(13,41)),Vector3(r,r*.43,r*.81),"87725a" if i%3 else "baa17c",i)
