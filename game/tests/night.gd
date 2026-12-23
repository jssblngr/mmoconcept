extends SceneTree

# 0.46: a hundred minute day, a moon that takes twenty-eight of them, nights
# as dark as it says, a torch for either hand and a cave to need one in.
const World = preload("res://world.gd")
const Clock = preload("res://clock.gd")
const Daylight = preload("res://daylight.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Archive = preload("res://archive.gd")
const Protocol = preload("res://protocol.gd")
const Character = preload("res://character.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Map = preload("res://world/map.gd")
const CAVE := Vector2(1400,4112)
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	moon()
	nights()
	hands()
	records()
	shared_play()
	cave()
	threshold()
	bodies()
	await bearers()
	print("Night failures ",failures)
	quit(1 if failures else 0)

func moon():
	check(Clock.DAY==100*60,"a day lasts a hundred real minutes")
	check(Clock.MONTH==28,"a moon lasts twenty-eight days")
	check(is_equal_approx(Clock.moon_at(28*6000.0),Clock.moon_at(0)),"the same moon a month on")
	check(is_equal_approx(Clock.moon_at(6000.0*3)-Clock.moon_at(0),3),"a day older each day")
	var met := []
	for d in 28:
		var name: String = Clock.phase(d)
		if met.is_empty() or met.back()!=name:
			met.append(name)
	if met.front()==met.back():
		met.pop_back()
	check(met==["new moon","waxing crescent","first quarter","waxing gibbous","full moon","waning gibbous","last quarter","waning crescent"],"eight phases in order: %s" % [met])
	check(Clock.lit_face(0)<.001 and Clock.lit_face(14)>.999 and absf(Clock.lit_face(7)-.5)<.01,"how much of the face is lit")
	# Anyone who asks the same server's clock gets the same moon.
	var a := Clock.new()
	var b := Clock.new()
	for c in [a,b]:
		c.start(["moon=quarter"])
		c.advance()
	check(absf(a.moon-b.moon)<.001,"one moon for everyone")
	var held := Clock.new()
	held.start(["hour=0","moon=new"])
	held.advance()
	check(held.hour==0 and held.moon==0,"a held night for looking at")
	for age in 28:
		check(Clock.nightfall(age).begins_with("Night falls"),"a word at dusk, day %d" % age)

# Brightness of open ground, roughly as the eye weighs it.
func shine(h: float,age: float,rock := 0.0) -> float:
	var now: Dictionary = Daylight.beneath(Daylight.under(h,age),rock)
	return now.light.srgb_to_linear().get_luminance()*now.energy+now.fill.srgb_to_linear().get_luminance()*now.fill_energy

func nights():
	check(Clock.moonlight(0,Clock.FULL)>.9 and Clock.moonlight(0,Clock.NEW)==0,"a full moon lights midnight and a new one does not")
	check(Clock.moonlight(12,Clock.FULL)==0,"no moonlight at noon")
	# A first quarter moon sets about midnight. A last quarter rises then.
	check(Clock.moonlight(21.5,7)>Clock.moonlight(3,7) and Clock.moonlight(21.5,21)<Clock.moonlight(3,21),"half moons share the night")
	for age in [0,7,14,21]:
		check(is_equal_approx(shine(12,age),shine(12,14)),"noon does not care about the moon")
	var full := shine(0,14)
	var none := shine(0,0)
	check(full>none*3,"a full moon is several times a new one (%.4f, %.4f)" % [full,none])
	check(full<shine(12,14)*.35,"and still night")
	check(Daylight.under(0,14).far>1000 and Daylight.under(0,0).far<60,"distance goes with the moon")
	var last := INF
	for age in [14,11,8,4,0]:
		var now := shine(22,age)
		check(now<=last+.0001,"darker toward the new moon")
		last = now
	check(shine(12,14,1.0)<none*.35,"a cave at noon is darker than a night with no moon (%.4f)" % shine(12,14,1.0))
	check(Daylight.beneath(Daylight.under(12,14),1.0).energy==0,"no sun under rock")

func hands():
	var book := Wardrobe.new()
	check(book.bag.get("torch",0)==1,"everyone starts with a torch")
	check(book.hold("torch","Right") and book.worn.Right=="torch" and not book.bag.has("torch"),"in the right hand")
	check(book.hold("torch","Left") and book.worn.Left=="torch" and book.worn.Right=="","and over to the left")
	check(not book.hold("torch","Left") and not book.hold("torch","Mouth"),"two hands only")
	check(book.hold("torch","") and book.bag.torch==1 and book.holding("torch")=="","and put away")
	check(book.free_hand()=="Left","the sword stays out unless asked")
	book.profession = "Healer"
	book.show_stone(true)
	check(book.free_hand()=="Right","a moonstone keeps the left hand")
	book.hold("torch","Left")
	check(not book.stone and book.worn.Left=="torch","taking the left hand stows the moonstone")
	book.show_stone(true)
	check(book.stone and book.worn.Right=="torch" and book.worn.Left=="","and the moonstone sends the torch across")

func records():
	var book := Wardrobe.new()
	book.bind(preload("res://encounter.gd").new(preload("res://motion.gd").new()))
	book.hold("torch","Right")
	book.file = "user://night-record.json"
	check(book.save(),"saved")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.file))
	check(Archive.new().valid(data,Wardrobe.ITEMS,Wardrobe.LESSONS),"a lit torch can be stored")
	var both: Dictionary = data.duplicate(true)
	both.worn.Left = "torch"
	check(not Archive.new().valid(both,Wardrobe.ITEMS,Wardrobe.LESSONS),"but not one torch in two hands")
	var again := Wardrobe.new()
	again.restore_record(data)
	check(again.worn.Right=="torch" and not again.bag.has("torch"),"and comes back lit")
	# A traveller from 0.45 has no hands and no torch in their record.
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.file))
	old.version = 11.0
	preload("res://tests/places.gd").before_hands(old)
	check(Archive.new().valid(old,Wardrobe.ITEMS,Wardrobe.LESSONS),"a record from before still opens")
	var kept := Wardrobe.new()
	kept.restore_record(old)
	check(kept.bag.get("torch",0)==1 and kept.worn.Left=="" and kept.worn.Right=="","an older traveller is given one")

func shared_play():
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	var w = World.new(motion,"user://night-test/")
	w.join("Mara",1)
	w.join("Bo",2)
	var a = w.people.Mara
	var b = w.people.Bo
	b.fight.motion.point = a.fight.motion.point+Vector2(2,0)
	w.clock.start(["hour=0","moon=3.5"])
	w.action(a,1,"wear","torch","right")
	check(a.book.worn.Right=="torch","the server lights a torch")
	w.action(b,1,"wear","torch","both")
	check(b.book.holding("torch")=="","in one hand or the other")
	w.action(b,2,"wear","crown","left")
	check(b.book.worn.Left=="","and nothing else goes there")
	w.step()
	var frame := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(b),w.habitat.actors),w.habitat.actors)
	var rows: Array = frame[1].values() if frame[1] is Dictionary else frame[1]
	check(rows.any(func(r): return r[28]=="torch" and r[27]==""),"others see it, and in which hand")
	check(rows.any(func(r): return r[28]=="" and r[27]==""),"and who has none")
	check(is_equal_approx(frame[9],3.5),"everyone is told the same moon")
	check(is_equal_approx(w.context(a).moon,3.5),"and the world can go by it")
	w.action(a,2,"wear","torch","off")
	check(a.book.bag.get("torch",0)==1,"and it can be put out")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.book.file))
	check(saved.version==16.0 and saved.worn.has("Left"),"and is kept with the traveller")

# Stands in for the client's stream round one cave.
class Viewer extends Node3D:
	var at := Vector2.ZERO
	var roofs := {}
	var map
	func focus() -> Vector2:
		return at

# From the first step under the arch the outside is gone, day or night, and
# it is back on the way out (creator, 0.46).
func threshold():
	var viewer := Viewer.new()
	viewer.map = Map.shared()
	root.add_child(viewer)
	var cave: Node3D = load("res://props/caves/wickless.tscn").instantiate()
	cave.position = Vector3(1400,viewer.map.height(Vector2(1400,4112)),-4112)
	viewer.at = Vector2(1407.4,4096.8)
	viewer.add_child(cave)
	cave.set_process(false)
	check(cave.shell.visible and not cave.curtain.visible,"from outside there is a hill")
	var arch: Vector2 = Vector2(1400,4112)+cave.MOUTH*Vector2(1,-1)
	viewer.at = arch
	for i in 20:
		cave._process(1/60.0)
	check(cave.curtain.visible and not cave.shell.visible and cave.curtain.material_override.get_shader_parameter("amount")==1.0,"a third of a second under the arch and nothing outside is seen")
	check(cave.room.visible and viewer.roofs.values()==[0.0],"while the first steps still have what light falls in")
	viewer.at = Vector2(1391.8,4119.6)
	cave._process(1/60.0)
	check(viewer.roofs.values()==[1.0],"which is gone in the far chamber")
	viewer.at = Vector2(1407.4,4096.8)
	for i in 20:
		cave._process(1/60.0)
	check(cave.shell.visible and not cave.curtain.visible,"and outside is there again on the way out")
	viewer.free()

# Walk every step that can be walked, from the path outside.
func cave():
	var map = Map.shared()
	var motion = preload("res://motion.gd").new()
	motion.index_map()
	var mouth := CAVE+Vector2(Cave.MOUTH.x,-Cave.MOUTH.y)
	check(map.region_at(mouth)=="wickless","the cave has a name")
	check(mouth.distance_to(Vector2(1440,3936))<200,"not far from Pebblewick")
	const STEP := .3
	var start := Vector2(1408.5,4094.0)
	check(motion.clear_spot(start),"the path reaches the mouth")
	var seen := {Vector2i.ZERO:true}
	var edge := [Vector2i.ZERO]
	var within := 0
	while edge:
		var here: Vector2i = edge.pop_back()
		var p := start+Vector2(here)*STEP
		var local := Vector2(p.x-CAVE.x,CAVE.y-p.y)
		if Cave.open_space(local)<0 and Cave.beyond(local)<0:
			within += 1
		for way in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = here+way
			var q := start+Vector2(next)*STEP
			if seen.has(next) or absf(q.x-CAVE.x)>24 or absf(q.y-CAVE.y)>24:
				continue
			if motion.clear_spot(q):
				seen[next] = true
				edge.append(next)
	check(within>1200,"rooms to walk about in (%d steps)" % within)
	for room in Cave.ROOMS:
		var p := CAVE+Vector2(room[0],-room[1])
		check(seen.has(Vector2i(((p-start)/STEP).round())),"the chamber at %s can be reached" % p)
	# Nothing walkable lies in the rock, seen from any side.
	var buried := 0
	for key in seen:
		var p := start+Vector2(key)*STEP
		var local := Vector2(p.x-CAVE.x,CAVE.y-p.y)
		if Cave.outline_at(local)<-.9 and Cave.open_space(local)>.7 and Cave.beyond(local)<-.5:
			buried += 1
	check(buried==0,"no way into the rock (%d)" % buried)
	# One way in: with the arch stopped up, the rooms are cut off.
	var inside := {}
	var from := CAVE+Vector2(3.5,-4.6)
	edge = [Vector2i.ZERO]
	inside[Vector2i.ZERO] = true
	var out := false
	while edge and not out:
		var here: Vector2i = edge.pop_back()
		var p := from+Vector2(here)*STEP
		for way in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = here+way
			var q := from+Vector2(next)*STEP
			if inside.has(next) or q.distance_to(mouth)<2.6 or not motion.clear_spot(q):
				continue
			inside[next] = true
			edge.append(next)
			if q.distance_to(CAVE)>26:
				out = true
				break
	check(not out,"no other way in")
	for den in map.dens:
		check(den.at.distance_to(CAVE)>24,"nobody lives in it yet")

func bodies():
	for body in ["elf","halfling_m","halfling_f","dwarf_m","dwarf_f"]:
		var lib: Dictionary = Character.pieces(body)
		check(lib.has("Fists"),"%s can close both hands" % body)
		var points: PackedVector3Array = lib.Fists[Mesh.ARRAY_VERTEX]
		var left := AABB()
		var right := AABB()
		for p in points:
			if p.x<0:
				left = left.expand(p) if left.size else AABB(p,Vector3.ONE*1e-5)
			else:
				right = right.expand(p) if right.size else AABB(p,Vector3.ONE*1e-5)
		check(absf(left.position.x+right.end.x)<.001 and absf(left.position.y-right.position.y)<.001,"%s has a left fist like the right" % body)
		# No bare gap between a sleeve and the hand (creator, 0.46).
		var skin: Skin = lib["@skin"]
		var scene: Node = Character.BODIES[body].instantiate()
		var rig: Skeleton3D = scene.get_node("Traveler/Skeleton3D")
		for i in skin.get_bind_count():
			var bone := skin.get_bind_bone(i)
			if rig.get_bone_name(bone if bone>=0 else rig.find_bone(skin.get_bind_name(i)))!="ElbowL":
				continue
			var top := -INF
			for shirt in ["Tunic","Linen"]:
				var low := INF
				for p in preload("res://hands.gd").along(lib[shirt],i):
					low = minf(low,p.y)
				top = maxf(top,low)
			for piece in ["Hands","Fists"]:
				var high := -INF
				for p in lib[piece][Mesh.ARRAY_VERTEX]:
					if p.x<0 and absf(p.x)>.1:
						high = maxf(high,p.y)
				check(high>top+.02,"%s %s reach up into the sleeve (%.3f, %.3f)" % [body,piece,high,top])
		scene.free()

func bearers():
	for body in ["elf","dwarf_f","halfling_m"]:
		var actor = preload("res://traveler.gd").new()
		root.add_child(actor)
		actor.set_body(body,true)
		actor.dress("","","flax","slate","hide")
		var state = preload("res://player.gd").new()
		for hand in ["Left","Right"]:
			actor.show_torch(hand)
			for i in 30:
				actor.pose(Vector2.ZERO,1/60.0,state,false)
			await process_frame
			var rig: Skeleton3D = actor.skeleton
			var wrist: Vector3 = (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("HandL" if hand=="Left" else "HandR"))).origin
			var chest: Vector3 = (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Chest"))).origin
			check(actor.torch!=null and actor.torch.light_point().y>wrist.y+.25,"%s holds it up in the %s" % [body,hand])
			check(wrist.z<chest.z-.1,"%s holds it ahead" % body)
			check(("Sword" in actor.wearing)==(hand=="Left"),"%s: the right hand gives up the sword" % body)
			check(("Fists" in actor.wearing)==(hand=="Left"),"%s closes the hand that holds it" % body)
		actor.show_torch("")
		check(actor.torch==null and "Sword" in actor.wearing and "Hands" in actor.wearing,"%s puts it away" % body)
		actor.queue_free()
	# The painted travellers have their own hands and props (0.48).
	for id in preload("res://painted.gd").CAST:
		var actor = preload("res://traveler.gd").new()
		root.add_child(actor)
		actor.dress("","","flax","slate","hide")
		actor.set_body(id)
		var state = preload("res://player.gd").new()
		var rig: Skeleton3D = actor.skeleton
		var open := {}
		actor.preview_blade(true)
		actor.hold("Sword",false,true)
		actor.pose(Vector2.ZERO,1/60.0,state,false)
		for side in ["L","R"]:
			open[side] = rig.get_bone_pose_rotation(rig.find_bone("Index2"+side))
		actor.preview_blade(false)
		for hand in ["Left","Right"]:
			actor.show_torch(hand)
			for i in 40:
				actor.pose(Vector2.ZERO,1/60.0,state,false)
			await process_frame
			var side := "L" if hand=="Left" else "R"
			var wrist: Vector3 = (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Hand"+side))).origin
			var chest: Vector3 = (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Chest"))).origin
			check(actor.torch.light_point().y>wrist.y+.2 and wrist.z<chest.z-.06,"%s holds it up and ahead in the %s" % [id,hand])
			check(rig.get_bone_pose_rotation(rig.find_bone("Index2"+side)).angle_to(open[side])>.15,"%s closes the %s hand on it" % [id,hand])
			check(rig.get_node("Sword").visible==(hand=="Left") or actor.reach.has("Sword"),"%s: the right hand gives up the sword" % id)
			check(not rig.get_node("Moonstone").visible,"%s holds no stone as well" % id)
		actor.show_torch("")
		check(actor.torch==null and "Sword" in actor.wearing,"%s puts it away" % id)
		actor.queue_free()
	await painted_bearers()

# Painted travellers hold it too, in a fist that closes round the stick.
func painted_bearers():
	const Painted = preload("res://painted.gd")
	for id in Painted.CAST:
		var actor = preload("res://traveler.gd").new()
		root.add_child(actor)
		actor.set_body(id)
		actor.dress("","","flax","slate","hide")
		await create_timer(.35).timeout   # the hand closes on the sword over time
		var state = preload("res://player.gd").new()
		for i in 20:
			actor.pose(Vector2.ZERO,1/60.0,state,false)
		var rig: Skeleton3D = actor.skeleton
		var open := rig.get_bone_pose_rotation(rig.find_bone("Index2L"))
		var tall: float = Painted.CAST[id].height
		for hand in ["Left","Right"]:
			actor.show_torch(hand)
			for i in 30:
				actor.pose(Vector2.ZERO,1/60.0,state,false)
			for i in 2:   # the fist carries the stick along a frame later
				await process_frame
			var side := "L" if hand=="Left" else "R"
			var at := func(bone: String) -> Vector3: return (rig.global_transform*rig.get_bone_global_pose(rig.find_bone(bone))).origin
			var wrist: Vector3 = at.call("Hand"+side)
			check(actor.torch!=null and actor.torch.light_point().y>wrist.y+.25,"%s holds it up in the %s" % [id,hand])
			check(wrist.z<at.call("Chest").z-.08*tall,"%s holds it ahead" % id)
			# Fingertips on both sides of the stick, none further off than a fist allows.
			var stick: Vector3 = actor.torch.global_position
			var axis: Vector3 = actor.torch.global_basis.z.normalized()
			var span := 0.0
			for digit in ["Index3","Middle3","Ring3","Little3","Thumb3"]:
				var off: Vector3 = at.call(digit+side)-stick
				span = maxf(span,(off-axis*off.dot(axis)).length())
			check(span<.062*Painted.CAST[id].hand,"%s closes the %s hand round it (%.3f)" % [id,hand,span])
			check(rig.get_node("Sword").visible==(hand=="Left") and ("Sword" in actor.wearing)==(hand=="Left"),"%s: the right hand gives up the sword" % id)
		actor.preview_blade(true)
		actor.show_torch("")
		check(not rig.get_node("Sword").visible,"%s shows no blade when it is stowed" % id)
		actor.preview_blade(false)
		for i in 30:
			actor.pose(Vector2.ZERO,1/60.0,state,false)
			await create_timer(.02).timeout
		check(actor.torch==null and rig.get_node("Sword").visible and "Sword" in actor.wearing,"%s puts it away" % id)
		check(open.angle_to(rig.get_bone_pose_rotation(rig.find_bone("Index2L")))<.1,"%s opens the left hand again" % id)
		# A torch in hand follows from one figure to another and back to the old bodies.
		actor.show_torch("Left")
		actor.set_body("elf_m" if id!="elf_m" else "zo_f")
		check(actor.torch!=null and actor.torch_hand=="Left","%s hands the torch on" % id)
		actor.set_body("elf",true)
		check(actor.torch!=null and actor.torch_hand=="Left","and on to a body made of pieces from %s" % id)
		actor.queue_free()
