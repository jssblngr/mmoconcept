extends RefCounted

# Gullcross and the eastern walk. East / north coordinates, like Motion.
const SOUTH = preload("res://motion.gd").SOUTH
var land
var town
var rng := RandomNumberGenerator.new()

func build(map,builder):
	land = map
	town = builder
	rng.seed = 351
	land.motion.walls.append(Rect2(68,SOUTH+2.8,218,4))
	for x in range(97,282):
		if x<173 or x>185:
			stone(x,4,rng.randf_range(.87,1.65))
	for x in range(7,282):
		if x<173 or x>185:
			stone(x,-64,rng.randf_range(1.0,1.9))
	for n in range(-64,5):
		stone(267,n,rng.randf_range(1.2,2.0))
		if abs(n+26)>2:
			stone(8+.35*sin(n),n,rng.randf_range(.82,1.48))
		if n%3==0:
			part("bank",7,n,-1.9,2.5,3.2,3.6,"d2b08a",n)
	land.piece("water",Vector3(-41,-3.6,61-SOUTH),Vector3(100,.2,124),"227c88")
	harbour()
	farms()
	river()
	wood()
	for i in 1650:
		var x := rng.randf_range(10,268)
		var n := rng.randf_range(-65,3)
		if absf(x-179)<6 or (x<87 and (absf(n+26)<3 or absf(x-35)<3)):
			continue
		var tile := rng.randi_range(1,3) if i%4==0 else 0
		for j in 9:
			var h := rng.randf_range(.26,.73)
			land.plants.spray(at(x+rng.randfn(0,.63),n+rng.randfn(0,.52),h*.43),h*1.4,h,tile if j<4 else 0,.97)

# Author architecture, vegetation and collision in district coordinates.
func at(x,n,y:=0.0) -> Vector3:
	return land.at(x,n+SOUTH,y)

func solid(x,n,r):
	land.solid(x,n+SOUTH,r)

func part(kind,x,n,y,w,h,d,color,angle:=0.0):
	land.piece(kind,at(x,n,y),Vector3(w,h,d),color,angle)

func stone(x,n,r):
	part("bank",x,n,.08,r*1.3,r,r*1.3,"d6c1a4",rng.randf()*TAU)

func tree(x,n,h):
	solid(x,n,.37)
	land.plants.tree(at(x,n),h)

# Give every blocking run an unbroken visible base, then break up its outline.
func hedge(x,n,w,d,masonry:=false):
	land.motion.walls.append(Rect2(x-w*.5,n+SOUTH-d*.5,w,d).grow(.26))
	var length: int = maxi(w,d)
	for i in length:
		var a: float = x if w==1 else x-w*.5+i+.5
		var b: float = n if d==1 else n-d*.5+i+.5
		for k in 3:
			part("wall",a,b,.13+k*.29,1.06,.36,1.04,"c7a276" if masonry else "746649",rng.randf_range(-.09,.09))
		if not masonry:
			for j in 7:
				land.plants.spray(at(a+rng.randfn(0,.29),b+rng.randfn(0,.3),rng.randf_range(.55,1.28)),1.52,1.31,4+j%4,rng.randf_range(.67,1.06))

func harbour():
	for site in [[19,-19,8],[26,-15,6],[43,-16,9],[54,-20,6],[66,-18,7],
			[21,-41,9],[45,-42,7],[60,-39,6],[79,-19,6],[18,-4,7],[27,-54,7]]:
		var x: int = site[0]
		town.house(x,site[1]+SOUTH,site[2],3.35+x%3*.46,2.7+x%2*.7,
			["446a63","954328","783f42"][x%3],"e6b779",.43*sin(x))
	town.shopfront(43,SOUTH-16,"276b77")
	for side in [-1,1]:
		hedge(67,-26+side*5,13,1,true)
		hedge(73,-26+side*10,1,9,true)
	# Quayside pilings, a fishing smack and its patched sail.
	for i in 25:
		part("wood",9-i*.44,-26,-.12,.43,.23,3.9,"b97a46")
		if i%5==0:
			for side in [-1,1]:
				part("wood",9-i*.44,-26+side*1.9,-1.7,.33,5.1,.33,"563621")
	for j in 6:
		part("stone",2,-21,-3.3+j*.2,2+j*.32,.48,6+j*.67,"8c4e2b" if j<5 else "e6b654")
	part("wood",2,-21,1,.17,7,.17,"733e22")
	for j in 22:
		part("wood",2+j*.068,-21,-.95+j*.23,4.6-j*.19,.245,.13,"b04023" if j in [3,4,15] else "ffda95",.25)
	for x in [11,14,16]:
		town.base = at(x,-23)
		town.barrel(0,0)
		solid(x,-23,.4)
	# The tide clock stands slightly off the crossroads.
	town.base = at(31,-22)
	solid(31,-22,1.25)
	for j in 6:
		town.piece(0,.14+j*.27,0,2.9-j*.25,.28,2.9-j*.25,"ccb28a" if j%2 else "927355",0,"tub")
	town.piece(0,3,0,1.04,3,1.04,"643222")
	for j in 32:
		var a := j*TAU/32
		town.piece(cos(a)*1.42,4.5+sin(a)*1.42,.55,.3,.26,.4,"e4ac4c",a)
		town.piece(cos(a)*1.13,4.5+sin(a)*1.13,.71,.08,.19,.08,"ffdc82",a-PI/2)
	town.piece(0,4.5,.52,2.84,2.84,.29,"21535a",0,"stone")
	town.piece(.31,4.85,.79,.115,1.24,.12,"ffcf75",-.72)
	town.piece(0,4.5,.85,.38,.38,.22,"ffb239",0,"stone")
	for side in [-1,1]:
		town.lantern(side*.86,2.3,.31)
	for p in [Vector2(25,-21),Vector2(48,-21),Vector2(18,-34),Vector2(40,-48),Vector2(55,-12),Vector2(76,-34)]:
		tree(p.x,p.y,6.2)
	for x in [31.8,38.2]:
		town.base = at(x,4)
		town.piece(0,1.2,0,.24,2.4,.24,"643b23")
		town.lantern(0,2.27,0)

func farms():
	hedge(102,-26,1,15)
	hedge(114,-18,23,1)
	hedge(114,-34,23,1)
	hedge(125,-25,1,9)
	hedge(105,-51,1,19)
	hedge(105,-3,1,9)
	hedge(85,-13,1,14)
	hedge(88,-42,1,15)
	hedge(141,-29,25,1)
	hedge(153,-23,1,11)
	for p in [Vector2(95,-29),Vector2(108,-22),Vector2(126,-20),Vector2(136,-34),Vector2(164,-28),Vector2(133,-4),Vector2(109,-55)]:
		tree(p.x,p.y,6.4)
	# Golden rows north, broad-leaf dye plants south.
	for plot in [Vector2(88,-13),Vector2(108,-7),Vector2(106,-31),Vector2(110,-56),Vector2(76,-47)]:
		for i in 15:
			for j in 18:
				var x : float = plot.x+i*1.02
				var n : float = plot.y+j*.44
				var h := rng.randf_range(.61,.9)
				if plot.y>-20:
					town.base = at(x,n)
					for side in [-1,1]:
						town.piece(0,h*.5,0,.046,h,.05,"b79939",.15*side)
						town.piece(side*.065,h,0,.16,.31,.14,"ffca54",.18*side,"stone")
				else:
					land.plants.spray(at(x,n,h*.46),1.3,h,7,1.08)
					land.plants.spray(at(x,n,h*.62),.88,h,2,1.25)
	for p in [Vector2(93,-18),Vector2(114,-15),Vector2(128,-49),Vector2(149,-7)]:
		town.base = at(p.x,p.y)
		solid(p.x,p.y,1.06)
		for i in 10:
			var r := 2.2-.018*i*i
			town.piece(0,.13+i*.21,0,r,.32,r,"bd8238" if i%3 else "d39e42",.03,"tub")
			for j in 12:
				var a := j*TAU/12+.17*i
				part("wood",p.x+.46*r*cos(a),p.y+.46*r*sin(a),.11+.21*i,.18,.31,.29,"e1ad4f" if j%3 else "c38836",a)
		town.piece(0,2.18,0,.15,.6,.15,"633924")
	# A wheelwright's abandoned load overlooks the southern field.
	town.base = at(139,-40)
	land.motion.walls.append(Rect2(137,SOUTH-41.36,4,2.72))
	for j in 8:
		town.piece(0,.94,j*.23-.8,3.3,.14,.22,"976041")
	for side in [-1,1]:
		for j in 3:
			town.piece(0,1.12+j*.22,side*.84,3.3,.2,.1,"854326",.02*side)
		town.piece(-2.55,.61,side*.69,2.8,.13,.13,"683620",.31)
		for j in 20:
			var a := j*TAU/20
			town.piece(.32+cos(a)*.84,.88+sin(a)*.84,side, .31,.16,.16,"572f21",a+PI/2)
			if j%2==0:
				town.piece(.32,.88,side,.09,1.65,.09,"b47739",a*.5)
		town.piece(.32,.88,side,.34,.34,.4,"d49440",0,"stone")
		town.piece(side*.72,1.47,0,1.23,.88,1.21,"cf9e44")
		town.piece(side*.72,1.49,0,.13,.89,1.23,"81502d")
	solid(136,-40,.66)

func river():
	land.piece("water",Vector3(179,-.64,28-SOUTH),Vector3(12.5,.18,130),"227c88")
	for span in [[-70,-46.5],[-43.5,-12.45],[-9.55,7]]:
		land.motion.walls.append(Rect2(172.7,SOUTH+span[0],12.6,span[1]-span[0]))
	for n in range(-83,27):
		for side in [-1,1]:
			var x : float = 179+side*6
			if abs(n+11)>2 and abs(n+45)>2:
				part("bank",x+.18*sin(n),n,-.28,1.12,1.15,1.35,"c4b9a3",n*.41)
				part("bank",x-side*.58,n,-.62,1.12,.83,1.56,"dfcca8",n)
				if n%3==0:
					part("box",x-side*1.18,n,-.54,.13,.024,1.13,"92cbc3",n*.17)
				for i in 4:
					land.plants.spray(at(x+side*.55,n+rng.randf(),.45),1.16,1.27,7,.86)
	for i in 30:
		var x := 173.2+i*.4
		part("wood",x,-11,-.09,.395,.22,3.95,"aa6236" if i%3 else "cf8b4e")
		for side in [-1,1]:
			part("wood",x,-11+side*1.83,.9,.43,.14,.16,"94522c")
			if i%4==0:
				part("wood",x,-11+side*1.83,-.26,.23,2.94,.23,"653824")
				part("box",x,-11+side*1.83,1.18,.31,.13,.31,"d09a4e")
		for j in 4:
			part("wall",x,-46.5+j,-.31,.43,.63,1.03,"c0ad8d" if (i+j)%3 else "948977")
		for side in [-1,1]:
			part("wall",x,-45+side*1.92,.15,.43,.34,.43,"dcc29a")
	# Pump sails and split willow are visible from either approach.
	town.base = at(170,-6)
	solid(170,-6,1.5)
	for side in [-1,1]:
		for z in [-.7,.7]:
			town.piece(side*.84,2.7,z,.3,5.7,.3,"603723",side*.21)
		town.piece(0,2.1,.72,.14,3.54,.14,"a6652e",side*.64)
	for y in [1,3.5,5.32]:
		town.piece(0,y,0,3.4,.28,2.2,"804223")
	for i in 8:
		var a := i*TAU/8+.19
		town.piece(-1.6*sin(a),5.7+1.6*cos(a),1.27,.12,3.2,.12,"724427",a)
		for j in 5:
			var r := 1.55+j*.37
			town.piece(-r*sin(a),5.7+r*cos(a),1.32,.29+j*.15,.38,.16,"b63722" if j==3 else "ffe2a0",a)
	town.piece(0,5.7,1.45,.85,.85,.52,"c56d28",0,"stone")
	for side in [-1,1]:
		var root: Vector3 = at(170,-41)
		var tip := root+Vector3(side*1.9,2.45,.2)
		land.plants.limb(root,tip,.88)
		land.plants.tree(tip,4.3)
		for i in 18:
			var outward := Vector3(cos(i),0,sin(i))
			var p := tip+outward*(1.62+.39*sin(i*4))+Vector3.UP*(2.88+.56*cos(i*2))
			land.plants.limb(tip+Vector3.UP,p,.1)
			for j in range(4+i%5):
				var droop := outward*.52*sin(.39*j)+Vector3.DOWN*j*.45
				land.plants.spray(p+droop,.96-j*.069,1.47-j*.07,6+i%2,1.25-j*.045,true)
	solid(170,-41,.74)

func wood():
	# A long thorn bank. The narrow break between two pale cairns bypasses
	# the occupied ends. The southern path bends back around a second spur.
	hedge(217,-2,1,12)
	hedge(217,-22,1,17)
	hedge(217,-38,1,7)
	hedge(217,-56,1,16)
	hedge(238,-40,1,21)
	hedge(248,-16,19,1)
	hedge(257,-8,1,15)
	for n in [-30.6,-34.4]:
		for j in 4:
			var r := 1.24-j*.22
			part("stone",217+.09*sin(j*4),n,.24+j*.34,r,.51,r*.84,"b4b3a0",j*.34)
	for i in 270:
		var x := rng.randf_range(192,279)
		var n := rng.randf_range(-72,14)
		if Vector2(x,n).distance_to(Vector2(219,-35))<6 or absf(x-191)<3:
			continue
		if absf(n+11)<3 or absf(n+45)<3 or absf(n+32.5)<2.3 or absf(x-217)<2 or absf(x-238)<3 or Vector2(x,n).distance_to(Vector2(247,-26))<8:
			continue
		if land.plants.trunks.any(func(p):return Vector2(x,n).distance_to(Vector2(p.x,-p.z-SOUTH))<3.55):
			continue
		tree(x,n,rng.randf_range(4.3,8.6))
	for x in [242,249]:
		town.base = at(x,-22)
		for side in [-1,1]:
			town.piece(side*2,1.56,0,.17,3.25,.17,"753619",side*.04)
			solid(x+side*2,-22,.17)
		town.piece(0,2.96,0,4.66,.14,.18,"773719")
		for i in 22:
			var length := 1.81+.37*sin(i*.49)
			town.piece((i-10.5)*.16,2.96-length*.5,.11*sin(i),.18,length,.13,"c73319" if i%5 else "e66521")
		town.barrel(1.35,.81)
		solid(x+1.35,-22.81,.38)
