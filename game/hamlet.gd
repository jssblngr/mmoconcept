extends RefCounted

# Local building coordinates face south. Feed the landscape's culled batches.
const OAK := "552e20"
const HONEY := "aa6031"
const BRASS := "e6ad50"
var land
var rng := RandomNumberGenerator.new()
var smoke := ShaderMaterial.new()
var base := Vector3.ZERO

func piece(x,y,z,w,h,d,color,roll:=0.0,kind:="wood"):
	var basis := Basis(Vector3.BACK,roll).scaled_local(Vector3(w,h,d))
	land.batches[kind].append([Transform3D(basis,base+Vector3(x,y,z)),Color(color)])

func block(x,n,w,d):
	land.motion.walls.append(Rect2(x-w*.5,n,w,d).grow(.28))

func glow(x,y,z,w,h):
	piece(x,y,z,w,h,.1,"ffb647",0,"lit")
	piece(x,y+.04,z+.03,w*.77,h*.66,.1,"ffeb95",0,"lit")

func window(x,y,z):
	piece(x,y,z,1.22,1.45,.18,OAK)
	glow(x,y,z+.08,.95,1.16)
	for side in [-1,1]:
		piece(x+.69*side,y,z+.09,.22,1.27,.13,"34605b",.07*side)
		piece(x+.28*side,y,z+.18,.055,1.2,.06,OAK)
		piece(x,y+.24*side,z+.19,1.04,.065,.06,OAK)
	piece(x,y-.74,z+.09,1.51,.12,.41,HONEY)

func barrel(x,z):
	for i in 5:
		var r := .69 if i in [0,4] else .78
		piece(x,.1+i*.19,z,r,.2,r,"483631" if i in [1,3] else HONEY,0,"tub")
	piece(x,.97,z,.62,.03,.62,"dea965",0,"tub")

func vines(x,h,z):
	for i in 46:
		var y: float = rng.randf()*h
		var p := base+Vector3(x+.22*sin(y*4)+rng.randfn(0,.16),y,z+rng.randf()*.25)
		land.plants.spray(p,.79,.67,4+i%4,rng.randf_range(.67,1.12))
		if i%4==0:
			land.plants.spray(p+Vector3.BACK*.16,.5,.5,2,1.3)

func house(x,n,w,eaves,rise,tiles,plaster,offset,inn:=false):
	base = Vector3(x,0,-n)
	var depth := 4.4
	block(x,n,w,depth)
	piece(0,eaves*.5,-2.2,w,eaves,depth,plaster)
	for k in 3:
		var count := int(w/.68)
		for i in count:
			piece((i+.5)*w/count-w*.5,.13+k*.26,.07,w/count,.29,.32,["99836a","c4ab8a","837661"][(i+k)%3],rng.randfn(0,.04),"wall")
	for y in [.74,2.65,eaves]:
		piece(0,y,.11,w+.3,.19,.28,OAK)
	for side in [-1,1]:
		for z in [.1,-2.2,-4.3]:
			piece(side*w*.5,eaves*.5,z,.24,eaves,.26,OAK)
		piece(side*w*.22,eaves*.5,.12,.18,eaves,.23,OAK)
		piece(side*w*.36,2.24,.15,.16,1.3,.16,OAK,-side*.87)
		window(side*w*.336,1.54,.13)
	# Infilled gable with swept, individually staggered courses of slate.
	for i in 24:
		var f := i/24.0
		piece(offset*f,eaves+rise*(f+.5/24),-2.2,w*(1-f),rise/24+.007,depth,plaster)
	piece(offset,eaves+rise*.5,.1,.19,rise,.23,OAK)
	for side in [-1,1]:
		var run: float = w*.5-side*offset
		var angle := atan2(rise,run)
		var length := Vector2(run,rise).length()+.72
		var rows := ceili(length/.34)
		for i in rows:
			var t := (i+.5)/rows
			var u: float = offset+side*length*cos(angle)*t
			var v: float = eaves+rise-length*sin(angle)*t+.29*t*t
			var slope: float = -side*(angle-.16*t)
			piece(u,v,.02,length/rows+.05,.27,1.23,OAK,slope)
			piece(u,v,-2.3,length/rows+.05,.23,4.83,OAK,slope)
			for j in 11:
				var color := Color(tiles).lightened(rng.randf_range(-.13,.14))
				piece(u,v+.19+rng.randf()*.048,.49-j*.51+(i%2)*.12,.5,.12,.505,color,slope)
			piece(u,v,.68,.4,.18,.12,HONEY,slope)
		piece(w*.5*side+.35*side,eaves-.22,-2.1,.25,.31,5.66,OAK)
	for i in 16:
		piece(offset,eaves+rise+.21+.09*sin(i*.49),.64-i*.36,.43,.32,.43,HONEY,0,"wall")
	# Cross braces on tall bays. The kettle has a circular attic vent.
	for side in [-1,1]:
		piece(offset+side*w*.205,eaves+rise*.23,.145,.135,rise*.61,.17,OAK,side*.74)
		for j in 5:
			piece(side*(w*.5+.04),1.75,-.44-j*.86,.13,2.01,.095,HONEY)
	if inn:
		for j in 24:
			var a := j*TAU/24
			piece(offset+cos(a)*.92,eaves+1.38+sin(a)*.92,.25,.23,.27,.34,BRASS if j%3==0 else OAK,a)
		piece(offset,eaves+1.38,.15,1.68,1.68,.2,"ffc150",0,"stone")
		for j in 8:
			piece(offset,eaves+1.38,.32,.062,1.84,.09,OAK,TAU*j/16)
		piece(offset,eaves+1.38,.4,.54,.54,.19,"ffe497",0,"lit")
	else:
		window(offset,eaves+.88,.14)
	for i in 12:
		piece(-w*.3,eaves+1.1+i*.25,-2,.72 if i<10 else .91,.26,.75,"965444" if i%2 else "ae7653",.04,"wall")
	piece(-w*.3,eaves+4,-2,.51,.08,.54,"392822")
	if inn or x==16.6:
		var plume := MeshInstance3D.new()
		plume.mesh = QuadMesh.new()
		plume.mesh.size = Vector2(3,5)
		plume.position = base+Vector3(-w*.3+.78,eaves+6.42,-2)
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.material_override = smoke
		land.add_child(plume)
	vines(-w*.47,eaves+.3,.34)
	if not inn:
		piece(0,1.21,.17,1.78,2.48,.31,OAK)
		for i in 8:
			piece((i-3.5)*.18,1.08,.36,.168,2.15+.24*sin(PI*i/7),.13,"37635c" if i%2 else "335555")
		for y in [.38,1.83]:
			piece(0,y,.42,1.54,.115,.08,OAK)
		piece(.44,1,.49,.18,.18,.16,BRASS,0,"stone")
		barrel(w*.43,.76)
		land.solid(x+w*.43,n-.76,.37)
	else:
		hearth()
	for i in (0 if inn else 40):
		var p := base+Vector3(rng.randf_range(-w*.5,w*.5),.26,rng.randf_range(.36,1.19))
		if abs(p.x-x)>1.2:
			land.plants.spray(p,.89,.74,i%4,1.05)

func hearth():
	# A deep common room with a fixed open south bay.
	for i in 23:
		piece((i-11)*.36,.01,2.3,.35,.08,4.6,"90512d" if i%2 else "a7653b")
	for side in [-1,1]:
		piece(4*side,1.82,2.36,.26,3.66,4.68,OAK)
		piece(4*side,3.57,2.36,.51,.24,4.85,HONEY)
		block(31+4*side,23.45,.28,4.6)
		for j in 4:
			piece(3.68*side,1+j*.4,1.1,.57,.1,1.8,HONEY)
			for k in 5:
				piece(3.66*side,1.2+j*.4,.5+.28*k,.18,.29,.19,["3b7163","cb8b49","792d28"][(j+k)%3],0,"tub")
	for j in 4:
		piece(0,2.12+j*.31,.79,2.31-j*.25,.32,.31,"8b6856",0,"wall")
	piece(0,1.59,.33,2.4,3.22,.72,"84644c")
	piece(0,1,.73,1.76,2,.22,"311c1a")
	for i in 14:
		piece(rng.randfn(0,.37),.52,.9,.16,rng.randf_range(.23,.93),.19,"ffb128" if i%2 else "ec5e14",rng.randfn(0,.3),"lit")
	piece(0,2.07,.73,2.72,.23,.69,OAK)
	block(31,26.87,2.5,1.12)
	piece(-1.55,.49,2.67,3.6,.98,.74,OAK)
	piece(-1.55,1,2.67,3.74,.12,.91,HONEY)
	block(29.45,24.86,3.74,.91)
	for i in 5:
		piece(-3+i*.31,1.21,2.68,.2,.29,.2,BRASS,0,"tub")
	for i in [0,2]:
		piece(-2.87+i,.36,3.58,.49,.72,.49,HONEY,0,"tub")
		land.solid(28.13+i,24.42,.24)
	barrel(3.17,1.14)
	piece(2.23,.45,3.12,.29,.9,.29,OAK)
	piece(2.23,.87,3.12,1.64,.13,1.64,HONEY,0,"tub")
	land.solid(33.23,24.88,.78)
	piece(2.23,1.11,3.12,.14,.39,.14,"ffdf91",0,"lit")

func build(map):
	land = map
	smoke.shader = preload("res://art/chimney.gdshader")
	smoke.set_shader_parameter("grain",land.stone_material.get_shader_parameter("grain"))
	rng.seed = 734
	var c := CylinderMesh.new()
	c.height = 1
	c.radial_segments = 10
	c.rings = 0
	land.shapes.tub = c
	land.batches.tub = []
	land.shapes.lit = BoxMesh.new()
	land.batches.lit = []
	house(31,28,8,4.1,3.45,"86402c","dda863",-.67,true)
	house(40,24.8,6,3,2.79,"4c6661","e3b774",.35)
	house(22,24,6.6,3.7,3.3,"724053","c79768",-.5)
	house(16.6,15,5,2.72,1.97,"526453","e9c390",-.34)
	house(41,7.6,6.4,2.78,1.91,"a45431","d29959",.78)
	shopfront(22,24,"296b74")
	shopfront(40,24.8,"ac4326")
	base = Vector3(31,0,-28)
	# Carved pier ends, a copper pot over embers and an iron trivet.
	for side in [-1,1]:
		for i in 7:
			piece(4*side,.12+i*.26,4.65,.49,.24,.52,"9c856c",.04*side,"wall")
		piece(4*side,2.3,4.74,.15,.95,.15,BRASS)
		lantern(4*side,2.55,4.97)
		vines(4*side,1.6,4.95)
		piece(3.55*side,3.12,1.46,.18,1.49,.22,HONEY,-side*.72)
		piece(.78*side,1.34,1,.12,2.36,.12,OAK)
	piece(0,1.65,1,1.68,.07,.09,"33272a")
	piece(0,1.4,1,.044,.55,.04,"302225")
	piece(0,1.01,1,.94,.69,.81,"b35727",0,"stone")
	piece(0,1.26,1,.83,.07,.76,"9a5237",0,"tub")
	for i in 6:
		piece(.26*i-.65,.14,1.13,.25,.21,.46,"774029",.24,"wall")
	for i in 4:
		piece(-2.3+i*.36,1.24,2.65,.16,.4,.18,"466850",0,"tub")
	# A low, broken ring of masonry and the brass bell of the old kiln.
	base = Vector3(29,0,-17.3)
	for i in 18:
		var angle := i*TAU/18
		land.piece("wall",base+Vector3(sin(angle)*1.05,.28,cos(angle)*1.05),Vector3(.42,.63,.44),"bf9d79",angle)
	for side in [-1,1]:
		piece(side,1.72,0,.21,2.74,.27,OAK,-side*.047)
		piece(.78*side,2.61,0,.16,1.16,.24,HONEY,-side*.61)
		lantern(1.45*side,2.41,0)
	piece(0,3.08,0,3.39,.24,.36,HONEY)
	for j in 8:
		piece(-1.43+.41*j,3.45+.08*cos(j*.9),0,.45,.14,.62,"396665",.04*sin(j))
	piece(0,3.29,0,3,.15,.4,"447064")
	piece(0,2.49,0,.75,1.11,.75,"b0662c",0,"tub")
	for i in 6:
		piece(0,2.26-i*.1,0,.76+i*i*.02,.12,.76+i*i*.02,BRASS if i%4==1 else "bb793a",0,"tub")
	piece(0,1.69,0,.27,.38,.27,OAK,0,"stone")
	land.solid(29,17.3,1.23)
	for i in 44:
		var p := base+Vector3(sin(i),.24,cos(i))*1.39
		land.plants.spray(p,.71,.68,1+i%3,1.05)
	yard()
	for spot in [Vector2(24,15),Vector2(14,22),Vector2(35.9,26),Vector2(25.8,27),Vector2(45,13),Vector2(19.3,11),Vector2(32,11)]:
		land.pine(spot.x,spot.y,5.7)
	for i in 240:
		var x := rng.randf_range(12,44)
		var n := rng.randf_range(9,30)
		if absf(n-21-sin(x*.42))<2.1 or absf(x-35+sin(n*.65)*1.2)<1.2 or (n>16 and x>26 and x<35):
			continue
		for j in 10:
			var h := rng.randf_range(.23,.62)
			land.plants.spray(land.at(x+rng.randfn(0,.46),n+rng.randfn(0,.37),h*.43),h*1.37,h,i%4 if j<3 else 0,.91)

func lantern(x,y,z):
	piece(x,y,z,.31,.46,.31,"ffc440",0,"lit")
	for side in [-1,1]:
		piece(x,y+side*.24,z,.42,.09,.42,OAK)
		piece(x+side*.14,y,z+.16,.038,.45,.038,OAK)
	piece(x,y+.39,z,.05,.29,.05,OAK)

func shopfront(x,n,tint):
	base = Vector3(x,0,-n)
	# Scalloped cloth, stripes and the suspended guild board.
	for i in 11:
		var a := (i-5)*.38
		var dye = tint if i%2==0 else "efd28b"
		for j in 5:
			piece(a,3.05-.175*sqrt(j),.38+.25*j,.39,.085,.33,dye)
		piece(a,2.59,1.45,.39,.31,.086,dye)
		piece(a,2.45,1.45,.395,.32,.09,dye,0,"stone")
	for side in [-1,1]:
		piece(side*2,2.69,.77,.095,.11,1.72,OAK)
	piece(-2.41,2.39,.95,.11,.14,1.79,OAK)
	piece(-2.41,1.77,1.78,.93,.89,.12,OAK,.08)
	piece(-2.41,1.77,1.86,.79,.76,.07,tint,.08)
	if x==22:
		for i in 5:
			piece(-2.41,1.55+.1*i,1.92,.36,.085,.06,"ffe3a1",-.34)
		piece(-2.41,1.77,1.96,.08,.74,.049,BRASS)
		for i in 4:
			piece(1.48+i*.31,.58,.68,.29,1.17,.3,["ce7d34","457771","824862","a2a653"][i],-.1, "tub")
	else:
		piece(-2.41,1.77,1.92,.057,.71,.05,BRASS,-.25)
		for i in 6:
			piece(-2.58+.03*i+.17*(i%2),1.62+.072*i,1.95,.085,.22,.04,"ffe9a1",.68 if i%2 else -.68)
		barrel(1.78,.89)
		barrel(2.43,1.58)
		land.solid(x+2.33,n-1.28,.68)

func yard():
	base = Vector3(40,0,-16.3)
	for i in 8:
		piece((i-3)*.79,.56,0,.15,1.23,.14,OAK,.06*sin(i))
	for y in [.42,.94]:
		piece(.41,y,0,5.9,.13,.12,HONEY)
	block(40.4,16.3,5.93,.12)
	for i in 3:
		piece(0,1.19,-.3+i*.07,1.38-i*.42,1.38-i*.42,.19,["e7bd70","8c3522","eac379"][i],0,"stone")
	for i in 42:
		land.plants.spray(base+Vector3(rng.randf_range(-2.52,3.33),.34,.25),1.17,.86,i%8,.93)
	base = Vector3(13,0,-14)
	piece(0,1.75,0,3.15,.05,.05,OAK)
	for side in [-1,1]:
		piece(1.42*side,.95,0,.12,2,.13,OAK)
		for i in 8:
			piece(side*.67+.121*(i-4),1.16,.08*sin(i),.14,1.18+.1*cos(i),.11,"774679" if i%2 else "624275")
