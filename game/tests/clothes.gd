# The clothes a traveller wears, on their figure (0.66, docs/clothing.md): saved, shown
# to others, and worn by all fourteen bodies with every face, hair and beard they may have.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/clothes.gd
extends SceneTree

const World = preload("res://world.gd")
const Book = preload("res://wardrobe.gd")
const Protocol = preload("res://protocol.gd")
const Archive = preload("res://archive.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")
const Tailoring = preload("res://tailoring.gd")

const Under = preload("res://under.gd")
var failures := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func reread(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))

func corners(piece: MeshInstance3D) -> int:
	return piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()

func lowest(piece: MeshInstance3D) -> float:
	var arrays := piece.mesh.surface_get_arrays(0)
	var low := 9.0
	for i in arrays[Mesh.ARRAY_INDEX]:
		low = minf(low,arrays[Mesh.ARRAY_VERTEX][i].y)
	return low

# What there is of the body under the clothes: 0 skin, 1 shorts, 2 trousers.
func kinds(piece: MeshInstance3D) -> Array:
	var arrays := piece.mesh.surface_get_arrays(0)
	var out := []
	for i in arrays[Mesh.ARRAY_INDEX]:
		var kind := roundi(arrays[Mesh.ARRAY_TEX_UV2][i].y*4.0)
		if not kind in out:
			out.append(kind)
	return out

func bound(piece: MeshInstance3D,rig: Skeleton3D) -> bool:
	for i in piece.skin.get_bind_count():
		var bone := piece.skin.get_bind_bone(i)
		if (bone if bone>=0 else rig.find_bone(piece.skin.get_bind_name(i)))<0:
			return false
	return true

func run():
	# Saved, and as painted for everybody from before.
	var book := Book.new()
	book.body = "elf_f"
	check(not book.geared and not book.public_record().has("geared"),"painted until they change")
	book.hold(book.TORCH,"Left")
	check(not book.geared,"a torch changes nothing")
	book.change(book.worn.Shirt,true)
	check(book.geared,"changing clothes shows them")
	var saved := reread(book.record())
	var copy := Book.new()
	copy.restore_record(saved)
	check(copy.geared,"kept")
	saved.erase("geared")
	copy.restore_record(saved)
	check(not copy.geared,"an older one is as painted")

	# On a server.
	var w = World.new(preload("res://motion.gd").new(),"user://clothes/")
	check(w.join("Mara",1)=="" and w.join("Thorn",2)=="","two travellers")
	var a = w.people.Mara
	var t = w.people.Thorn
	t.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	a.book.body = "elf_f"
	a.book.worn.Mantle = "fern"
	var seen := func() -> Array:
		return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(t),w.habitat.actors),w.habitat.actors)[1].Mara
	check(seen.call()[37]==false and seen.call()[9]=="fern","painted to others")
	w.action(a,1,"outfit","","gear")
	check(a.book.geared and seen.call()[37]==true and seen.call()[9]=="fern","shown to others")
	var whole := reread(a.book.record())
	check(whole.geared==true and Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a sound save")
	whole.geared = "yes"
	check(not Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a spoiled one refused")
	w.action(a,2,"outfit","","bare")
	check(a.book.geared,"nothing else")
	a.book.cloak(true)
	check(seen.call()[37]==false,"a hood tells nothing")
	a.book.cloak(false)
	w.action(a,3,"outfit","","painted")
	check(not a.book.geared,"and back")

	# The sword away, and out again for a blow.
	check(seen.call()[38]==false,"a sword in hand")
	w.action(a,4,"blade","","off")
	check(a.book.sheathed and seen.call()[38]==true and a.book.view().worn.Right=="","put away, for all to see")
	a.fight.strike()
	check(a.book.sheathed,"no blow, no sword")
	var rat = a.fight.actors[0]
	a.fight.engaged = rat
	a.fight.player.cooldown = 0.0
	a.fight.strike()
	check(not a.book.sheathed,"it comes out for the first blow")
	a.book.add("torch") if not a.book.bag.has("torch") else null
	a.book.hold("torch","Right")
	w.action(a,5,"blade","","off")
	check(a.book.worn.Right=="" and a.book.sheathed,"an empty hand is empty")
	a.book.hold("torch","Right")
	w.action(a,6,"blade","","on")
	check(a.book.worn.Right=="" and a.book.worn.Left=="torch" and not a.book.sheathed,"the light is kept when the sword comes out")

	# Whatever is on them comes off the same way on both pages.
	var panel = preload("res://satchel.gd").new()
	root.add_child(panel)
	var mine := Book.new()
	mine.fight = preload("res://encounter.gd").new(preload("res://motion.gd").new())
	mine.profession = "Healer"
	mine.stone = true
	mine.worn.Mantle = "fern"
	mine.worn.Head = "crown"
	panel.request_blade.connect(func(out): mine.sheathe(not out))
	panel.request_stone.connect(func(): mine.show_stone(not mine.stone))
	panel.request_hold.connect(func(hand): mine.hold("torch",hand))
	panel.book = mine
	for place in ["Head","Mantle","Shirt","Pants","Boots","Right hand","Left hand"]:
		check(panel.on_them(place)!="","%s is on" % place)
		check(panel.take_off(place) and panel.on_them(place)=="","%s comes off" % place)
		check(not panel.take_off(place),"%s only once" % place)
	check(not mine.stone and mine.sheathed and mine.bag.has("flax") and mine.bag.has("crown"),"put away, and all of it kept")
	mine.hold("torch","Left")
	check(panel.on_them("Torch")=="torch" and panel.take_off("Torch") and mine.holding("torch")=="","a torch too")
	check(panel.take_off("Bag") and mine.pack=="satchel","the bag stays")
	panel.free()

	# On every figure, whoever they have made themselves.
	var man = preload("res://player.gd").new()
	var cuts := Painted.CLOAKS.keys()
	for body in Painted.LIGHT:
		var actor = preload("res://companion.gd").new()
		root.add_child(actor)
		actor.set_body(body)
		actor.set_guise(Guise.plain(body))
		actor.dress("","","flax","slate","hide")
		actor.wear_gear(true)
		var rig: Skeleton3D = actor.skeleton
		check(actor.in_gear() and "Gear" in actor.wearing and actor.cape_cloth==null,body+" in shirt sleeves")
		check(rig.has_node("Face"),body+" with a face of today")
		var outfit: MeshInstance3D = rig.get_node("Outfit")
		var paint: ShaderMaterial = outfit.material_override
		check(paint and paint.shader.resource_path.ends_with("painted_gear.gdshader") and paint.get_shader_parameter("shirt")==Tailoring.DYES.flax and paint.get_shader_parameter("garments")!=null,body+" dyed")
		var n: int = outfit.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
		check(n<rig.get_meta("painted_mesh").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(),body+" without the old head")
		for field in [Guise.FACE,Guise.HAIR,Guise.BEARD,Guise.ORNAMENT]:
			for value in Guise.offers(body,field):
				var next: Array = Guise.plain(body)
				next[field] = value
				actor.set_guise(next)
				for piece in ["Face","FaceHair","Hair","Beard","Ornament"]:
					if rig.has_node(piece):
						check(bound(rig.get_node(piece),rig),"%s %s %d hangs on bones that are there" % [body,Guise.FIELDS[field],value])
		for cut in cuts:
			actor.dress(cut,"crown","rust","oat","surf")
			rig = actor.skeleton
			check(actor.cloak_worn==cut and actor.cloak_cloth.size()==(1 if Painted.CLOAKS[cut]=="short" else 2) and "Circlet" in actor.wearing,"%s in %s" % [body,cut])
			check(rig.has_node("Face"),body+" keeps their face")
			for i in 20:
				actor.pose(Vector2(0,.08),1.0/60,man)
			for k in rig.get_bone_count():
				if not rig.get_bone_global_pose(k).origin.is_finite() or rig.get_bone_global_pose(k).origin.length()>6:
					check(false,"%s %s comes apart at a run" % [body,cut])
					break
		# Bare skin and linen under whatever is taken off.
		if Under.made(body):
			for face in Guise.offers(body,Guise.FACE):
				var next: Array = Guise.plain(body)
				next[Guise.FACE] = face
				actor.set_guise(next)
				actor.dress("","","rust","oat","surf")
				rig = actor.skeleton
				var clothed := corners(rig.get_node("Outfit"))
				var neck := corners(rig.get_node("Face"))
				check(not rig.has_node("Under"),body+" has nothing to show in all their clothes")
				actor.dress("","","","","")
				check(rig.has_node("Under") and bound(rig.get_node("Under"),rig),"%s %d is there without them" % [body,face])
				check(corners(rig.get_node("Outfit"))<clothed/2,"%s %d has taken them off" % [body,face])
				check(corners(rig.get_node("Face"))<neck,"%s %d with a neck that ends on the shoulders" % [body,face])
				var bare_ := corners(rig.get_node("Outfit"))
				var other: Array = next.duplicate()
				other[Guise.FACE] = 1 if face!=1 else 2
				actor.set_guise(other)
				check(corners(rig.get_node("Outfit"))==bare_ and rig.has_node("Under"),"%s %d changes faces undressed" % [body,face])
				actor.set_guise(next)
				var legs := corners(rig.get_node("Under"))
				actor.dress("","","rust","","")
				check(corners(rig.get_node("Under"))<legs and corners(rig.get_node("Face"))==neck,"%s %d only the legs" % [body,face])
				actor.dress("","","","oat","")
				var hose := kinds(rig.get_node("Under"))
				check(rig.get_node("Under").material_override.get_shader_parameter("trousers")==Tailoring.DYES.oat and 2 in hose and not 1 in hose,body+" in trousers alone")
				check(lowest(rig.get_node("Under"))<.03,body+" still has feet in them")
				actor.dress("","","","","surf")
				check(1 in kinds(rig.get_node("Under")) and not 2 in kinds(rig.get_node("Under")),body+" in linen")
				actor.dress("","","rust","oat","surf")
				check(not rig.has_node("Under") and corners(rig.get_node("Outfit"))==clothed and corners(rig.get_node("Face"))==neck,"%s %d dressed again" % [body,face])
		actor.wear_gear(false)
		check(not actor.in_gear() and not actor.skeleton.has_meta("gear") and actor.skeleton.has_node("Face"),body+" as painted again")
		actor.free()

	# A hood hides everything, and a resident is always as painted.
	var actor = preload("res://companion.gd").new()
	root.add_child(actor)
	actor.wear_gear(true)
	actor.set_body("cloaked")
	check(not actor.in_gear(),"under a hood")
	actor.free()
	# What six cost at a run, in long cloaks and in their painted outfits. Told, not judged.
	var figures := []
	for body in ["human_m","elf_f","dwarf_m","halfling_f","zo_f","thoom_m"]:
		var s = preload("res://traveler.gd").new()
		s.set_body(body)
		s.set_guise(Guise.plain(body))
		root.add_child(s)
		figures.append(s)
	var first := Time.get_ticks_usec()
	figures[0].dress("","","rust","slate","hide")
	figures[0].wear_gear(true)
	var usual := Time.get_ticks_usec()
	figures[0].dress("","","","slate","hide")
	print("clothes on in %.0f ms, a shirt off in %.0f" % [(usual-first)/1000.0,(Time.get_ticks_usec()-usual)/1000.0])
	for look in ["painted","clothes"]:
		for i in 6:
			figures[i].dress("ember","","rust","slate","hide")
			figures[i].wear_gear(look=="clothes")
		var spent := []
		for n in 400:
			var began := Time.get_ticks_usec()
			for i in 6:
				figures[i].pose(Vector2(.07,0),1.0/60,man)
			spent.append(Time.get_ticks_usec()-began)
		spent.sort()
		print("%s: six posed in %.2f ms, median; %.2f at the 95th" % [look,spent[200]/1000.0,spent[380]/1000.0])
	for s in figures:
		s.free()
	print("Clothes failures ",failures)
	quit(1 if failures else 0)
