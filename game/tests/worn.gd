# Garments that are a piece of their own (worn.gd, docs/clothing.md): there for everybody they are made for, on their
# bones, whole at the seams, over nothing that pokes through, kept from those who can't wear them, saved and shown.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/worn.gd [-- cut ...]
extends SceneTree

const World = preload("res://world.gd")
const Book = preload("res://wardrobe.gd")
const Protocol = preload("res://protocol.gd")
const Traveler = preload("res://traveler.gd")
const Worn = preload("res://worn.gd")
const Guise = preload("res://guise.gd")
const Vellum = preload("res://vellum.gd")
const MOST := 9000           # triangles in one garment
const BRIGHT := .60          # A healer's linen is about .95. Noon makes .63 look just as white (25 December), and .49 plainly isn't.
var failures := 0
var checks := 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

# How many corners in one place don't move as one: a limb that bends would tear there.
func torn(arrays: Array) -> int:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size()/at.size()
	var seen := {}
	var out := 0
	for i in at.size():
		var held := {}
		for n in each:
			if weights[i*each+n]>.02:
				held[bones[i*each+n]] = weights[i*each+n]
		var there := at[i].snapped(Vector3.ONE*.00002)
		if not seen.has(there):
			seen[there] = held
			continue
		for bone in held:
			if absf(held[bone]-seen[there].get(bone,0.0))>.06:
				out += 1
				break
	return out

# By item, on one body: the piece, its bones, its seams, and what it hides.
func fitted(id: String,body: String,folder: String):
	var name := "%s on %s" % [id,body]
	var actor := Traveler.new()
	actor.set_body(body)
	actor.geared = true
	root.add_child(actor)
	actor.set_guise(Guise.plain(body))
	var slot: String = Book.ITEMS[id].slot
	var on := {"Mantle":"","Head":"","Shirt":"","Pants":"","Boots":"","Gloves":""}
	on[slot] = id
	actor.dress(on.Mantle,on.Head,on.Shirt,on.Pants,on.Boots,false,false,on.Gloves)
	var piece: MeshInstance3D = actor.skeleton.get_node_or_null("Worn"+slot)
	check(piece!=null,name+" is worn")
	if piece:
		var arrays := piece.mesh.surface_get_arrays(0)
		var many: int = arrays[Mesh.ARRAY_INDEX].size()/3
		check(many>50 and many<=MOST,"%s has %d triangles" % [name,many])
		var loose := 0
		for i in piece.skin.get_bind_count():
			var bone := piece.skin.get_bind_bone(i)
			loose += int((bone if bone>=0 else actor.skeleton.find_bone(piece.skin.get_bind_name(i)))<0)
		check(loose==0,name+" is on their bones")
		check(torn(arrays)==0,"%s would tear in %d places" % [name,torn(arrays)])
		var box: AABB = piece.mesh.get_aabb()
		var tall: float = load("res://painted.gd").of(body).height
		check(box.position.y>-.03 and box.size.x<tall and box.size.z<tall*.7,"%s has no corner astray: %s" % [name,box])
		var under: MeshInstance3D = actor.skeleton.get_node("Under") if actor.skeleton.has_node("Under") else null
		check(under!=null and under.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()<actor.skeleton.get_meta("under").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(),name+" hides what it covers")
		# Beside everything else they might wear, and in a cloak.
		on.merge({"Mantle":"ember","Shirt":"flax","Pants":"oat","Boots":"hide"},true)
		on[slot] = id
		actor.dress(on.Mantle,on.Head,on.Shirt,on.Pants,on.Boots,false,false,on.Gloves)
		check(actor.skeleton.has_node("Worn"+slot),name+" with all the rest")
		on = {"Mantle":"","Head":"","Shirt":"flax","Pants":"","Boots":"","Gloves":""}
		actor.dress("","","flax","","",false,false,"")
		check(not actor.skeleton.has_node("Worn"+slot),name+" comes off")
	check(Worn.hides(id,body).get_size()==Vector2i(1024,1024),name+" says what it hides")
	actor.free()

func run():
	var only := OS.get_cmdline_user_args()
	var done := {}
	for id in Book.ITEMS:
		var item: Dictionary = Book.ITEMS[id]
		if not item.has("cut") or done.has(item.cut) or (only and item.cut not in only):
			continue
		done[item.cut] = true
		var made := DirAccess.dir_exists_absolute(Worn.FOLDER+item.cut)
		if not made:
			print(item.cut," is not made yet")
			continue
		var about := Worn.about(item.cut)
		check(about.slot==item.slot,item.cut+" is made for where it is worn")
		check(about.light<BRIGHT,"%s is as bright as %.2f, and only a healer's linen is white" % [item.cut,about.light])
		for body in Book.BODIES:
			if body==Book.HOODED:
				continue
			if Book.barred(id,body):
				check(body not in about.who,"%s is not made for %s, who can't wear it" % [item.cut,body])
			else:
				check(body in about.who and Worn.cut(id,body)!="","%s is made for %s" % [item.cut,body])
				if body in about.who:
					fitted(id,body,item.cut)
		await process_frame
	for id in Book.ITEMS:
		if Book.ITEMS[id].has("dye"):
			var c := Color(Book.ITEMS[id].dye)
			check(c.r*.299+c.g*.587+c.b*.114<BRIGHT,id+" is no white dye")
	rules()
	print("Worn: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func legs(body: String,boots: String) -> int:
	var actor := Traveler.new()
	actor.set_body(body)
	actor.geared = true
	root.add_child(actor)
	actor.set_guise(Guise.plain(body))
	actor.dress("","","","",boots,false,false,"")
	var many: int = actor.skeleton.get_node("Under").mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
	actor.free()
	return many

func rules():
	# Who can wear what.
	check(Book.barred("hide","halfling_f")!="" and Book.barred("surf","thoom_m")!="" and Book.barred("hide","fen_m")=="","no boots on Halflings and Frosk")
	check(Book.barred("crown","fen_f")=="" and Book.barred("crown","thoom_f")=="","a circlet is no hat")
	# Nor a hole in somebody who is said to have something on that isn't for them.
	for id in ["leather_boots","hide"]:
		check(legs("halfling_f",id)==legs("halfling_f",""),"a Halfling's feet, whatever is said of "+id)
	# Something to see in the bag for each.
	for id in Book.ITEMS:
		if Book.ITEMS[id].get("slot","") in Book.SEEN:
			check(Vellum.picture(id)!=null,"a picture of "+id)
	var b := Book.new()
	b.body = "halfling_m"
	b.put_by_barred()
	check(b.worn.Boots=="" and b.bag.get("hide")==1,"their boots go in the bag")
	check(not b.change("hide",false) and b.bag.get("hide")==1,"and stay there")
	b = Book.new()
	b.voyage = {"stage":7,"sex":"f","people":"thoom","rats":Book.RATS,"guise":[]}
	check(b.land("thoom_f") and b.worn.Boots=="" and not b.bag.has("hide"),"a Frosk lands barefoot")
	# Saved, with gloves on.
	b = Book.new()
	b.bag["leather_gloves"] = 1
	check(b.change("leather_gloves",false) and b.worn.Gloves=="leather_gloves","gloves go on")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b.record()))
	var copy := Book.new()
	copy.restore_record(saved)
	check(copy.worn.Gloves=="leather_gloves","and they are still on")
	saved.version = 23.0
	saved.worn.erase("Gloves")
	copy = Book.new()
	copy.restore_record(saved)
	check(copy.worn.Gloves=="","before there were any, nobody had some")
	# Trying on is only for a look.
	b = Book.new()
	b.try_on(true)
	check(b.change("fine_shirt",false) and b.outfit().Shirt=="fine_shirt" and b.worn.Shirt=="flax" and not b.bag.has("fine_shirt"),"tried on, not owned")
	check(b.record().worn.Shirt=="flax","nor saved")
	b.try_on(false)
	check(b.outfit().Shirt=="flax","and off again")
	b.viewing = true
	b.try_on(true)
	check(not b.trying,"never online")
	# Shown to others.
	var w = World.new(preload("res://motion.gd").new(),"user://worn/")
	w.join("Mara",1)
	w.join("Thorn",2)
	var a = w.people.Mara
	var t = w.people.Thorn
	t.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	a.book.worn.Gloves = "leather_gloves"
	a.book.worn.Shirt = "fine_shirt"
	var row: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(t),w.habitat.actors),w.habitat.actors)[1].Mara
	check(row[42]=="leather_gloves" and row[21]=="fine_shirt" and row[41]==false,"others see them")
	w.checkpoint(a)
	w.leave("Mara")
	check(w.join("Mara",3)=="" and w.people.Mara.book.worn.Gloves=="leather_gloves" and w.people.Mara.book.worn.Shirt=="fine_shirt","still on after a save")
