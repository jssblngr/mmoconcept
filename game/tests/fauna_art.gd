extends SceneTree
# The animals as they are drawn (0.48): every form builds, moves its bones
# through every pose without going wrong, keeps its feet still on the ground,
# stays inside its triangle budget, and a node can be handed on to another.
#   godot --headless --path game -s tests/fauna_art.gd

const Beast = preload("res://beast.gd")
const Pose = preload("res://pose.gd")
const Encounter = preload("res://encounter.gd")
# Every shape, with the variants that look different.
const KINDS := [["rodent",""],["weaver",""],["hopper",""],["crab",""],["stoat",""],["strider",""],["hound",""],["mossback",""],
	["deer","doe"],["deer","stag"],["moose",""],["boar",""],["bear",""],["wolf",""],["fox",""],["marmot",""],["seal",""],
	["heron",""],["piper",""],["grouse",""],["toad",""],["ant","scout"],["ant","warrior"],["wisp",""],["gull",""],
	["lynx",""],["gulon",""],["newt",""],["beetle",""],["grafted",""],
	["caribou","caribou"],["caribou","caribou_bull"],["loon",""],["beaver",""],["otter",""],["camp_jay",""],
	["slantback",""],["candle_moth",""],["sorry",""],["bailiff",""]]
const MOST := 3000
const LEGS := {"weaver":8,"crab":8,"ant":6,"beetle":6,"grafted":6,"seal":0,"wisp":0,"candle_moth":0,"strider":2,"heron":2,"piper":2,"grouse":2,"gull":2,"loon":2,"camp_jay":2}

class Slope:
	func at(x: float,n: float,y:=0.0) -> Vector3:
		return Vector3(x,.12*sin(x*.6)+y,-n)

class Flat:
	func at(x: float,n: float,y:=0.0) -> Vector3:
		return Vector3(x,y,-n)

class State:
	var point := Vector2(3,4)
	var facing := Vector2(0,1)
	var definition := {}
	var health := 5
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var restless := false
	var broken := true
	func in_egg() -> bool:
		return not broken
	var pose := 0

# What the simulation sends when it knows nothing of poses.
class Plain:
	var point := Vector2(3,4)
	var facing := Vector2(0,1)
	var definition := {}
	var health := 5
	var dead_time := 0.0
	var flash := 0.0
	var lunge := 0.0
	var clock := 0.0
	var alert := false
	var restless := false
	var broken := true
	func in_egg() -> bool:
		return not broken

var failed := 0

func check(ok: bool,what: String):
	if not ok:
		failed += 1
		print("FAIL ",what)

func kind(shape: String,id: String,tint:=Color.WHITE,scale:=1.0) -> Dictionary:
	return {"shape":shape,"id":id,"tint":tint,"scale":scale,"habit":"roamer","name":shape}

# Everything finite, every joint near the animal.
func sound(b) -> bool:
	if not b.transform.is_finite():
		return false
	if not b.skeleton:
		return true
	for i in b.skeleton.get_bone_count():
		var pose: Transform3D = b.skeleton.get_bone_global_pose(i)
		if not pose.is_finite() or pose.origin.length()>16:
			return false
	return true

func advance(b,s,land,frames: int,step:=Vector2.ZERO) -> bool:
	for f in frames:
		s.point += step
		s.clock += 1/60.0
		b.show_state(s,land,1/60.0)
		if not sound(b):
			return false
	return true

func _initialize():
	run.call_deferred()

func run():
	await process_frame      # skeletons only follow once they are in the tree
	var land := Slope.new()
	var total := 0
	for k in KINDS:
		var label: String = (k[0]+" "+k[1]).strip_edges()
		var b := Beast.new()
		root.add_child(b)
		var s := State.new()
		s.definition = kind(k[0],k[1],Color("c8643a"),1.2)
		b.build(s.definition)
		check(b.form==k[0],label+" is drawn as itself, not "+b.form)
		if k[0]=="wisp":
			check(b.glow and b.glow.multimesh.instance_count<=16 and not b.skeleton,"a wisp is light and nothing else")
		else:
			var skins := b.find_children("*","MeshInstance3D",true,false).filter(func(m): return m!=b.shade and not (b.puppet and m==b.puppet.thread))
			check(skins.size()==1 and skins[0].mesh.get_surface_count()==1,label+" is one mesh with one surface")
			check(b.skeleton!=null and b.skeleton.get_bone_count()>=9,label+" has bones")
			check(b.rig.limbs.size()==LEGS.get(k[0],4),label+" has %d legs" % b.rig.limbs.size())
			check(b.rig.triangles>200 and b.rig.triangles<=MOST,label+" has %d triangles" % b.rig.triangles)
			total += b.rig.triangles
			print("  %-14s %5d triangles %3d bones" % [label,b.rig.triangles,b.skeleton.get_bone_count()])
		for pose in Pose.COUNT:
			s.pose = pose
			check(advance(b,s,land,60),label+" holds pose %d" % pose)
			check(advance(b,s,land,60,Vector2(.02,.05)),label+" moves in pose %d" % pose)
			if pose==Pose.FLY and k[0] in ["heron","piper","grouse","gull","strider"]:
				var high: float = (b.transform*b.skeleton.get_bone_global_pose(0).origin).y
				check(high>3.0 and high<8.5,label+" flies at %.1f m" % high)
		# Down again, bitten, struck, wading and killed.
		s.pose = Pose.EASY
		s.alert = true
		advance(b,s,land,180)
		if b.skeleton:
			check((b.transform*b.skeleton.get_bone_global_pose(0).origin).y<3.2,label+" lands")
		s.lunge = .2
		s.flash = .16
		check(advance(b,s,land,5),label+" lunges")
		b.water = .6
		check(advance(b,s,land,30,Vector2(0,.03)),label+" wades")
		b.water = 0
		s.lunge = 0
		s.health = 0
		for f in 58:
			s.flash = .16
			s.dead_time = f/60.0
			b.show_state(s,land,1/60.0)
			check(sound(b),label+" falls") if not sound(b) else null
		if b.look.has("linger"):
			# Its pieces lie about for a while.
			check(b.visible and b.look.linger==b.puppet.LINGER,label+" lies there in pieces")
			for t in [2.0,5.0,b.look.linger-.1]:
				s.dead_time = t
				b.show_state(s,land,1/60.0)
				check(sound(b),label+" lies still")
			s.dead_time = b.look.linger+.01
			b.show_state(s,land,1/60.0)
		check(not b.visible,label+" is gone once it has fallen")
		b.free()
	still_feet()
	handed_on(land)
	as_before(land)
	castes(land)
	cost(land)
	print("fauna art: %d forms, %d triangles, %s" % [KINDS.size(),total,"ok" if failed==0 else "%d failed" % failed])
	quit(1 if failed else 0)

# A foot on the ground stays where it was put. Straight ahead on the flat, at
# a walk and a run: how far does each planted foot drift?
func still_feet():
	var land := Flat.new()
	for k in [["deer","doe",1.3],["deer","doe",7.0],["boar","",1.0],["bear","",3.0],["wolf","",6.0],["heron","",.8],["weaver","",2.5],["ant","warrior",2.0],["mossback","",.8]]:
		var b := Beast.new()
		root.add_child(b)
		var s := State.new()
		s.definition = kind(k[0],k[1])
		var step := Vector2(0,k[2]/60.0)
		advance(b,s,land,90,step)
		var worst := 0.0
		var planted := 0
		# Down means low and level for two frames running: the frames in which it
		# lands and leaves are part swing.
		var was := []
		var before := []
		for f in 90:
			advance(b,s,land,1,step)
			var feet := []
			for l in b.rig.limbs:
				feet.append(b.transform*b.skeleton.get_bone_global_pose(l.t).origin)
			if before:
				for i in feet.size():
					if maxf(feet[i].y,before[i].y)<.02 and absf(feet[i].y-was[i].y)<.002 and absf(was[i].y-before[i].y)<.002:
						planted += 1
						worst = maxf(worst,Vector2(feet[i].x-was[i].x,feet[i].z-was[i].z).length())
			before = was
			was = feet
		check(planted>25,"%s puts its feet down at %.1f m/s (%d)" % [k[0],k[2],planted])
		check(worst<.15*step.length()+.002,"%s slides %.1f mm a frame at %.1f m/s, moving %.1f" % [k[0],worst*1000,k[2],step.length()*1000])
		b.free()

# One node, many animals: nothing is left behind and nothing piles up.
func handed_on(land):
	var b := Beast.new()
	root.add_child(b)
	var s := State.new()
	s.definition = kind("boar","")
	b.show_state(s,land,1/60.0)
	var children := b.get_child_count()
	for round_ in 3:
		for k in KINDS:
			s.definition = kind(k[0],k[1])
			b.build(s.definition)
			check(advance(b,s,land,2),k[0]+" on a used node")
			check(b.get_child_count()<=children+(2 if k[0]=="grafted" else 1),"%s leaves %d children" % [k[0],b.get_child_count()])
			check(b.find_children("*","Skeleton3D",true,false).size()==(0 if k[0]=="wisp" else 1),k[0]+" is the only animal there")
	# The same animal again keeps its body.
	s.definition = kind("wolf","")
	b.build(s.definition)
	var body = b.skeleton
	b.build(kind("wolf","",Color("202434"),1.3))
	check(b.skeleton==body,"a wolf handed to a wolf is not made again")
	b.free()

# The creatures already in the world, through the real simulation's class.
func as_before(land):
	for k in Encounter.KINDS:
		for form in Encounter.KINDS[k].forms:
			var s := Plain.new()
			s.definition = form
			var b := Beast.new()
			root.add_child(b)
			b.show_state(s,land)      # built by its first sight, with no time passed
			check(b.visible and b.form==form.shape and is_equal_approx(b.scale.x,form.scale),"%s stands as before" % form.id)
			check(advance(b,s,land,30,Vector2(.03,.02)),"%s walks without a pose" % form.id)
			b.free()

# The nine castes of the hive (0.49) in the bodies of 0.48: told apart by size,
# and a brood that waits in its eggs shows no legs until they break.
func castes(land):
	var tall := {}
	for form in Encounter.KINDS.redjaw.forms:
		var s := State.new()
		s.definition = form
		var b := Beast.new()
		root.add_child(b)
		b.show_state(s,land,1/60.0)
		check(advance(b,s,land,30,Vector2(.02,.02)),"%s walks" % form.id)
		s.restless = true
		check(advance(b,s,land,30),"%s is restless" % form.id)
		s.restless = false
		tall[form.id] = b.scale.x*b.CASTES.get(form.id,[1.0])[0]
		if form.lies_low==2:
			s.broken = false
			b.free()
			b = Beast.new()
			root.add_child(b)
			b.show_state(s,land,1/60.0)
			check(advance(b,s,land,10) and b.shell and b.shell.visible and not b.skeleton.is_visible_in_tree(),"%s waits in its egg" % form.id)
			s.broken = true
			check(advance(b,s,land,10) and not b.shell.visible and b.skeleton.is_visible_in_tree(),"and is out of it once it breaks")
		b.free()
	check(tall.redjaw_queen==tall.values().max() and tall.redjaw_broodling==tall.values().min(),"the Queen is the largest and a broodling the smallest %s" % tall)

func cost(land):
	var crowd := []
	for i in 40:
		var k: Array = KINDS[(i*7)%KINDS.size()]
		var b := Beast.new()
		root.add_child(b)
		var s := State.new()
		s.definition = kind(k[0],k[1])
		s.point = Vector2(i,0)
		b.build(s.definition)
		crowd.append([b,s])
	var began := Time.get_ticks_usec()
	for f in 60:
		for q in crowd:
			q[1].point += Vector2(.03,.01)
			q[1].clock += 1/60.0
			q[0].show_state(q[1],land,1/60.0)
	print("  posing 40 animals: %.2f ms a frame here" % ((Time.get_ticks_usec()-began)/60000.0))
	for q in crowd:
		q[0].free()
