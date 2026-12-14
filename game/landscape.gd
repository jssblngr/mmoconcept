extends Node3D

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
	mat.set_shader_parameter("grain",grain)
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
	if abs(x-50)<16 and n>12 and n<43:
		placed_asset(preload("res://art/shale0.glb"),at(x,n),r,angle)
	else:
		piece("stone",at(x,n,r*.14),Vector3(2*r,1.7*r,1.9*r),paint,angle)
	if blocking:
		solid(x,n,r*.84)

func placed_asset(asset: PackedScene, pos: Vector3, size: float, angle: float, stone := true):
	var model = asset.instantiate()
	add_child(model)
	model.position = pos
	model.scale = Vector3.ONE*size
	model.rotation.y = angle
	var mat: Material = stone_material
	if not stone:
		var foliage := StandardMaterial3D.new()
		foliage.vertex_color_use_as_albedo = true
		mat = foliage
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = mat
	return model

func pine(x,n,h):
	solid(x,n,.34)
	if abs(x-50)<17 and n>8 and n<47:
		placed_asset(preload("res://art/fir.glb"),at(x,n),h,x+n,false)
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
			if abs(x-50)<14 and n>12 and n<42:
				continue
			piece("blade",p+Vector3(.09*j,0,.06*j),Vector3(.12,height,.13),"6a8534" if j else "dae270")
		if i%4==0 and (abs(x-50)>=14 or n<=12 or n>=42):
			piece("stone",p+Vector3.UP*.19,Vector3(.18,.16,.18),["fff0cc","ffbb19","9993ff"][i%3])
	meadow_details()
	for key in shapes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[key]
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			var data = batches[key][i]
			mm.set_instance_transform(i,data[0])
			mm.set_instance_color(i,data[1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		if key == "blade":
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		instance.material_override = stone_material if key == "wall" else mat
		add_child(instance)

# Use a separate seed so dressing cannot change the playable obstacle layout.
func meadow_details():
	var detail := RandomNumberGenerator.new()
	detail.seed = 2601
	var rocks = [preload("res://art/shale0.glb"),preload("res://art/shale1.glb")]
	for base in [Vector2(42,19),Vector2(61,25),Vector2(44,40),Vector2(47.4,27),Vector2(52.6,27)]:
		for i in 5:
			var offset := Vector2.from_angle(detail.randf()*TAU)*detail.randf_range(.42,1.34)
			var p: Vector2 = base+offset
			if abs(p.x-50)>2.1:
				placed_asset(rocks[i%2],at(p.x,p.y),detail.randf_range(.19,.54),detail.randf()*TAU)
	for i in 1300:
		var x := detail.randf_range(36,64)
		var n := detail.randf_range(12,42)
		if abs(x-50)<1.76:
			continue
		var height := detail.randf_range(.12,.43)*smoothstep(1.5,3.0,abs(x-50))
		var tint = ["465636","677532","7c853e","a59c53"][i%4]
		for j in 9:
			var p := at(x+detail.randfn(0,.19),n+detail.randfn(0,.15))
			var h := height*detail.randf_range(.46,1.22)
			piece("blade",p+Vector3.UP*h*.45,Vector3(.07,h,.065),tint,j)
		if i%13 == 0:
			for j in 4:
				piece("stone",at(x+detail.randfn(0,.13),n+detail.randfn(0,.13),height*.78),Vector3(.085,.064,.085),"ffdf8c" if i%2 else "c7b5db")
	for i in 430:
		var x := 50+detail.randfn(1.52,.34)*(-1 if i%2 else 1)
		var r := detail.randf_range(.04,.23)
		piece("stone",at(x,detail.randf_range(13,41)),Vector3(r,r*.43,r*.81),"87725a" if i%3 else "baa17c",i)
