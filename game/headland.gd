extends RefCounted

# Between the two lantern cuts, a sea path and a wooded high road.
const SOUTH = preload("res://motion.gd").SOUTH
var rng := RandomNumberGenerator.new()
var land
var town

func build(map,builder):
	land = map
	town = builder
	rng.seed = 352
	land.motion.walls.append_array([
		Rect2(7,2.8,25,1.2),Rect2(38,2.8,60,1.2),
		Rect2(68,SOUTH+3,215,-SOUTH+1),
		Rect2(7,SOUTH+2.8,25,1.2),Rect2(38,SOUTH+2.8,31,1.2)])
	land.piece("water",Vector3(-41,-3.6,-SOUTH*.5),Vector3(100,.2,-SOUTH+16),"227c88")
	for x in range(8,97):
		if abs(x-35)>3:
			rock(x,SOUTH+4,1.36)
	for n in range(int(SOUTH)+5,4):
		rock(68,n,1.66)
		if n<-23:
			rock(8,n,1.18)
			var cliff: Vector3 = land.at(7,n)
			land.piece("bank",cliff-Vector3.UP*3,Vector3(2.4,4.5,2.1),"cfb99c",n)
		if n%2==0:
			land.piece("box",Vector3(rng.randf_range(2,6),-3.48,-n),Vector3(.17,.026,1.6),"b1e4d3",n*.06)
	# Split outcrops leave a saddle to cross in the middle.
	for start in [-103,-66]:
		land.motion.walls.append(Rect2(31,start,9,26))
		for i in 27:
			for x in [32,35,39]:
				rock(x,start+i,rng.randf_range(2.2,4.5))
	for i in 245:
		var x := rng.randf_range(10,78)
		var n := rng.randf_range(SOUTH+8,-7)
		var split := smoothstep(12,52,-n)*smoothstep(12,52,n-SOUTH)
		if absf(x-35+14*split)<5 or absf(x-35-16*split)<5:
			continue
		if x<24 and n<-40 and n>-100:
			continue
		if Vector2(x,n).distance_to(Vector2(51,-75))<11:
			continue
		if land.plants.trunks.any(func(p):return Vector2(x,n).distance_to(Vector2(p.x,-p.z))<4):
			continue
		land.solid(x,n,.34)
		land.plants.tree(land.at(x,n),rng.randf_range(5,8))
	for i in 820:
		var x := rng.randf_range(9,69)
		var n := rng.randf_range(SOUTH+5,3)
		for j in 10:
			var h := rng.randf_range(.23,.78)
			var p: Vector3 = land.at(x+rng.randfn(0,.7),n+rng.randfn(0,.54),h*.4)
			land.plants.spray(p,h*1.34,h,3 if i%4==0 else 0,rng.randf_range(.8,1.2))
	for x in [31.8,38.2]:
		town.base = land.at(x,4)
		town.piece(0,1.2,0,.24,2.4,.24,"643b23")
		town.lantern(0,2.27,0)
	beacon()
	# Two halves of a collapsed aqueduct above the high road.
	for x in [46,56]:
		for n in [-74,-80]:
			land.solid(x,n,.98)
			town.base = land.at(x,n)
			for j in 12:
				town.piece(0,j*.35,0,1.62 if j%4==0 else 1.36,.37,1.48,"baa489",.02*sin(j),"wall")
			town.vines(.47,3.9,.74)
			for j in 7:
				var side := signf(51-x)
				var a := j*.17
				town.piece(side*4.7*(1-cos(a)),3.85+3.7*sin(a),0,1.23,.78,1.45,"cdb999",-side*a,"wall")

func rock(x,n,r):
	land.piece("bank",land.at(x+rng.randf_range(-.32,.32),n),Vector3(r*1.2,r,r*1.26),"cdbe9a",rng.randf()*TAU)

func beacon():
	town.base = land.at(14,-70)
	land.solid(14,-70,2.05)
	for j in 16:
		var width := 4.1-j*.105
		for i in 16:
			var a := i*TAU/16+(j%2)*PI/16
			var radius := width*.44
			land.piece("wall",town.base+Vector3(radius*sin(a),j*.39,radius*cos(a)),Vector3(width*.19,.41,.59),"c6b598" if j%4 else "84654c",a)
	town.piece(0,6.32,0,3.8,.36,3.8,"64351e",0,"tub")
	town.piece(0,7.35,0,2.24,1.82,2.24,"ffca66",0,"lit")
	for side in [-1,1]:
		for depth in [-1,1]:
			town.piece(side*1.1,7.33,depth*1.1,.23,2,.23,"53301e")
		town.piece(0,7.3,side*1.14,2.32,.11,.13,"6b3725")
	for j in 9:
		var width := 3.92-.43*j
		town.piece(0,8.32+j*.2,0,width,.24,width,"32716c" if j%2 else "235755",0,"tub")
	town.piece(0,10.17,0,.46,.53,.46,"e8ad4d",0,"stone")
