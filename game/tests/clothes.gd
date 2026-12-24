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
	check(seen.call()[36]==false and seen.call()[9]=="fern","painted to others")
	w.action(a,1,"outfit","","gear")
	check(a.book.geared and seen.call()[36]==true and seen.call()[9]=="fern","shown to others")
	var whole := reread(a.book.record())
	check(whole.geared==true and Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a sound save")
	whole.geared = "yes"
	check(not Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a spoiled one refused")
	w.action(a,2,"outfit","","bare")
	check(a.book.geared,"nothing else")
	a.book.cloak(true)
	check(seen.call()[36]==false,"a hood tells nothing")
	a.book.cloak(false)
	w.action(a,3,"outfit","","painted")
	check(not a.book.geared,"and back")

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
