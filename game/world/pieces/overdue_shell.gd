@tool
extends "res://world/pieces/turf_house.gd"

# The outside of the Overdue, as turf_house.gd makes one but five times the length and
# open along one side. Its ridge runs along z and the open side is +x: overdue.gd turns it.

const OPEN := Vector2(-1.8,3.4)      # along z, where there is no wall
const HEAD := 1.66                   # how high the opening is
const WINDOWS := [-5.35,-2.75,4.85]  # along z, in the open side
const Refuge = preload("res://world/pieces/refuge.gd")

func walls():
	for i in rows:
		var y := -.30+R+i*ROW
		var far: float = .16+.035*i+f.rng.randf()*.06
		whole(Vector3(-half.x,y+ROW*.5,-half.y-far),Vector3(-half.x,y+ROW*.5,half.y+far),R*f.rng.randf_range(.95,1.05),weathered(i))
		if y+ROW*.5>HEAD:
			whole(Vector3(half.x,y+ROW*.5,-half.y-far),Vector3(half.x,y+ROW*.5,half.y+far),R,weathered(i))
		else:
			whole(Vector3(half.x,y+ROW*.5,-half.y-far),Vector3(half.x,y+ROW*.5,OPEN.x),R,weathered(i))
			whole(Vector3(half.x,y+ROW*.5,OPEN.y),Vector3(half.x,y+ROW*.5,half.y+far),R,weathered(i))
		for side in [-1,1]:
			cross(side,y,half.x+far,half.x+far,i)
	var h := rows*ROW
	f.box(Vector3(-half.x,-.30+h*.5,0),Vector3(R,h,half.y*2),Color(DARK.darkened(.45),.3))
	for q in [[-half.y,OPEN.x],[OPEN.y,half.y]]:
		f.box(Vector3(half.x,-.30+h*.5,(q[0]+q[1])*.5),Vector3(R,h,q[1]-q[0]),Color(DARK.darkened(.45),.3))
	for s in [-1,1]:
		f.box(Vector3(0,-.30+h*.5,s*half.y),Vector3(half.x*2,h,R),Color(DARK.darkened(.45),.3))

# Posts and braces of the open side, the windows, a door in the end that is always shut
# because the woodpile is behind it, and what stands along the wall.
func front():
	for z in [OPEN.x,-.07,1.67,OPEN.y]:
		log_(Vector3(half.x,-.30,z),Vector3(half.x,HEAD+.12,z),.125,.115,LOG.lerp(WORN,.4))
		for s in [-1,1]:
			if z+s*.6>OPEN.x-.1 and z+s*.6<OPEN.y+.1:
				log_(Vector3(half.x,HEAD-.42,z),Vector3(half.x,HEAD+.10,z+s*.46),.05,.05,WORN,6)
	for z in WINDOWS:
		pane(Vector3(half.x+.10,.98,z),Basis(Vector3.UP,PI*.5))
	for s in [-1,1]:
		pane(Vector3(0,1.02,s*(half.y+.10)),Basis(Vector3.UP,0.0 if s>0 else PI))
	# A bench under the first window, the broom, and split wood as far as the eaves.
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.RIGHT
	f.box(Vector3(half.x+.42,.22,4.85),Vector3(.30,.06,1.5),Jetty.tone(f,PALE))
	for s in [-1,1]:
		f.box(Vector3(half.x+.42,.05,4.85+s*.55),Vector3(.24,.32,.07),Jetty.tone(f,DARK))
	for k in 7:
		for i in 6:
			var at := Vector3(half.x+.22+f.rng.randf()*.04,-.02+i*.135,-2.35-k*.16-(i%2)*.07)
			f.u_axis = Vector3.RIGHT
			f.stick(at,at+Vector3(.40,0,0),.078,.074,Jetty.tone(f,LOG.lerp(PALE,f.rng.randf())),6)

func pane(at: Vector3,turn: Basis):
	f.box(at,Vector3(.5,.5,.06),Color(HOLE,.4),turn)
	for s in [-1,1]:
		log_(at+turn*Vector3(s*.27,-.3,.03),at+turn*Vector3(s*.27,.3,.03),.045,.045,DARK,6)
		log_(at+turn*Vector3(-.34,s*.26,.04),at+turn*Vector3(.34,s*.26,.04),.05,.05,DARK,6)

# A good square chimney over the hearth, not a pipe.
func pipe_top() -> Vector3:
	return Vector3(-.1,roof(0,half.y)+.92,half.y-.75)

func pipe():
	var top := pipe_top()
	var y: float = roof(0,half.y)-.45
	while y<top.y-.1:
		for k in 4:
			var a := k*PI*.5
			var turn := Basis(Vector3.UP,a)
			f.box(Vector3(top.x,y+.09,top.z)+turn*Vector3(.27,0,.05*(1 if k%2 else -1)),Vector3(.26,.20,.62)*f.rng.randf_range(.95,1.05),Color(STONE.darkened(f.rng.randf()*.35),f.rng.randf()),turn)
		y += .19
	f.box(Vector3(top.x,top.y-.08,top.z),Vector3(.44,.05,.44),Color(HOLE,.2))

# He has been up here nineteen winters, and has made himself comfortable.
func rim_():
	super()
	var tilt := Basis(Vector3.BACK,-.50)
	var at := Vector3(half.x*.62,roof(half.x*.62,-4.75)+.03,-4.75)
	f.u_axis = Vector3.BACK
	f.v_axis = Vector3.RIGHT
	for k in 4:
		for i in 3:
			f.box(at+tilt*Vector3((i-1)*.22,.02,(k-1.5)*.22),Vector3(.215,.03,.215),Color(Refuge.QUILT[(k*3+i*2)%10],.4),tilt)
	f.box(at+tilt*Vector3(-.42,.10,0),Vector3(.24,.16,.55),Color(Color("d9ccab"),.3),tilt)
	f.stick(Vector3(half.x*.9,roof(half.x*.9,-5.5)-.03,-5.5),Vector3(half.x*.9,roof(half.x*.9,-5.5)+.26,-5.5),.12,.14,Color(Color("6d6a62"),.3),9)
	# The ladder.
	for s in [-1,1]:
		log_(Vector3(half.x+1.18,-.22,-4.0+s*.21),Vector3(half.x+.44,2.92,-4.0+s*.19),.034,.03,PALE,7)
	for i in 9:
		var t := (i+.6)/9.0
		var p := Vector3(lerpf(half.x+1.18,half.x+.44,t),lerpf(-.22,2.92,t),-4.0)
		log_(p-Vector3(0,0,.23),p+Vector3(0,0,.23),.021,.021,WORN,5)

# None across the opening.
func stuffed(a: Vector3,b: Vector3,out: Vector3):
	if out.x>.5 and a.y<HEAD:
		super(a,Vector3(a.x,a.y,OPEN.x),out)
		super(Vector3(a.x,a.y,OPEN.y),b,out)
	else:
		super(a,b,out)
