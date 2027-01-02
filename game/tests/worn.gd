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
const Under = preload("res://under.gd")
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

func marked(picture: Image) -> bool:
	for byte in picture.get_data():
		if byte!=0:
			return true
	return false

# How many triangles there are at the very top of the bare body, where the neck goes on into the head.
func neck(mesh: Mesh,top: float) -> int:
	var arrays := mesh.surface_get_arrays(0)
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var many := 0
	for i in range(0,index.size(),3):
		many += int(minf(places[index[i]].y,minf(places[index[i+1]].y,places[index[i+2]].y))>top-.03)
	return many

# How many triangles of something worn lie wholly inside the chin. Out of sight while they stand still, they come through it at a
# run. While the Dwarf man's shoulders stood too high (tools/looks/under.py THICK) he had 35 to 80 of them in every collar.
# Measured against the nearest of it: a chin in squares of five degrees and five millimetres.
func in_chin(rig: Skeleton3D,body: String,arrays: Array) -> int:
	var by: Dictionary = Under.seam(body)
	var head: MeshInstance3D = rig.get_node("Face")
	var seats: Array = Under.seat(rig,head.skin)
	var made := head.mesh.surface_get_arrays(0)
	var chin := {}
	for i in made[Mesh.ARRAY_INDEX]:
		var spot := round_neck(made[Mesh.ARRAY_VERTEX][i]+seats[1],by)
		if spot:
			var key := Vector2i(spot[0],spot[1])
			chin[key] = minf(chin.get(key,9.0),spot[2])
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var many := 0
	for i in range(0,index.size(),3):
		var deep := 0
		for k in 3:
			var spot := round_neck(places[index[i+k]],by)
			deep += int(not spot.is_empty() and spot[2]<chin.get(Vector2i(spot[0],spot[1]),0.0)-.004*by.size)
		many += int(deep==3)
	return many

# Which of those squares a place in front is in, and how far out. Only above where the head begins.
func round_neck(at: Vector3,by: Dictionary) -> Array:
	var way := Vector2(at.x-by.x,at.z-by.z)
	if way.y>-.7*way.length() or at.y>by.line[36]+.11*by.size:
		return []
	var far := way.length()
	way /= far
	if at.y<Under.round_it(by.line,way)+.012*by.size:
		return []
	return [floori(rad_to_deg(way.angle())/5.0),floori(at.y/(.005*by.size)),far]

# How near the closest quarter of a tabard's straps comes to the shirt under them, drawn in as it is (painted_worn.gdshader).
# Not the middle: where a collar is wide, they go over bare skin.
func strap_off(rig: Skeleton3D) -> float:
	var piece: MeshInstance3D = rig.get_node("WornMantle")
	var arrays := piece.mesh.surface_get_arrays(0)
	var top := piece.mesh.get_aabb().end.y
	var under := PackedVector3Array()
	var shirt: Array = rig.get_node("WornShirt").mesh.surface_get_arrays(0)
	var index: PackedInt32Array = shirt[Mesh.ARRAY_INDEX]
	for i in range(0,index.size(),3):
		var at: Array = [0,1,2].map(func(k): return shirt[Mesh.ARRAY_VERTEX][index[i+k]])
		if maxf(at[0].y,maxf(at[1].y,at[2].y))>.88*top:
			under.append_array([at[0],at[1],at[2],(at[0]+at[1])*.5,(at[1]+at[2])*.5,(at[2]+at[0])*.5])
	var off := []
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		if at.y>.965*top:
			var flag: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][i]
			at -= arrays[Mesh.ARRAY_NORMAL][i]*maxf(piece.material_override.get_shader_parameter("deep")*fmod(flag.x,2.0),piece.material_override.get_shader_parameter("tuck")*fmod(flag.y,2.0))
			var near := 9.0
			for q in under:
				near = minf(near,at.distance_squared_to(q))
			off.append(sqrt(near))
	off.sort()
	return off[off.size()/4]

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
		var pin: bool = slot=="Head" and Book.ITEMS[id].get("band",false)
		if pin:
			# Through the hair, which stays as it is, and over nothing. What follows is about the rest of the body.
			check(not actor.skeleton.get_meta("hooded",false),name+" leaves the hair alone")
			check(box.size.x>tall*.10 and not marked(Worn.hides(id,body)),name+" covers no skin")
		check(pin or under!=null and under.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()<actor.skeleton.get_meta("under").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(),name+" hides what it covers")
		if slot=="Shirt" and under and not body.begins_with("thoom"):  # A Frosk's head goes over the collar.
			# Skin is left out under it, but not the neck that comes out of it, or the head floats.
			var bare: ArrayMesh = actor.skeleton.get_meta("under")
			var top: float = bare.get_aabb().end.y
			var share := neck(under.mesh,top)/maxf(neck(bare,top),1)
			check(share>.6,"%s leaves the neck: %.2f of it" % [name,share])
		if slot=="Shirt" and under:
			var inside := in_chin(actor.skeleton,body,arrays)
			check(inside<4,"%s has nothing inside their chin: %d triangles" % [name,inside])
		if slot=="Mantle":
			for shirt in ["flax","fine_shirt","plate_chest"]:
				actor.dress(id,"",shirt,"","",false,false,"")
				var off: float = strap_off(actor.skeleton)/Under.seam(body).size
				check(off<.017,"%s has its straps on the shoulder over %s: %.0f mm off" % [name,shirt,off*1000])
		# Beside everything else they might wear, and in a cloak.
		on.merge({"Mantle":"ember","Shirt":"flax","Pants":"oat","Boots":"hide"},true)
		on[slot] = id
		actor.dress(on.Mantle,on.Head,on.Shirt,on.Pants,on.Boots,false,false,on.Gloves)
		check(actor.skeleton.has_node("Worn"+slot),name+" with all the rest")
		# A plain shirt is a garment like the rest.
		actor.dress("","","" if slot=="Shirt" else "flax","","",false,false,"")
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
			if body in Book.VEILED:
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
			# The healer's own is, and nobody else may wear it (rules).
			check((c.r*.299+c.g*.587+c.b*.114<BRIGHT)==(id!="white"),id+" is no white dye, unless it is the healer's linen")
	gowns()
	finds()
	tucked()
	hands()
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

# What is particular about the four finds (docs/clothing.md).
func finds():
	for body in Book.BODIES:
		if body in Book.VEILED:
			continue
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		actor.set_guise(Guise.plain(body))
		# Nell's coat hangs as the other long cloaks do, with a toggle for a brooch: longer than it is high.
		actor.dress("nells_coat","","flax","slate","hide",false,false,"")
		check(actor.cloak_worn=="nells_coat" and actor.cloak_cloth.size()==2 and actor.skeleton.has_node("Cloak") and actor.skeleton.has_node("Fall"),"Nell's coat on "+body)
		var arrays: Array = actor.skeleton.get_node("Cloak").mesh.surface_get_arrays(0)
		var toggle := AABB()
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
			if uv.y>.8 and uv.x>.79:
				toggle = toggle.expand(arrays[Mesh.ARRAY_VERTEX][i]) if toggle.has_volume() or toggle.position else AABB(arrays[Mesh.ARRAY_VERTEX][i],Vector3.ZERO)
		check(toggle.size.x>toggle.size.y*1.4,"a toggle on %s: %s" % [body,toggle.size])
		# Wraps leave the feet bare: more is drawn than in boots.
		if body.begins_with("human"):
			check(legs(body,"hannas_wraps")>legs(body,"leather_boots"),"bare feet below the wraps on "+body)
		# The cord is only for hair too short to hold a pin.
		if body=="human_m":
			var many := []
			for hair in [1,7]:
				var guise: Array = Guise.plain(body)
				guise[Guise.FACE] = 4
				guise[Guise.HAIR] = hair
				actor.set_guise(guise)
				actor.dress("","bishops_pin","flax","slate","hide",false,false,"")
				many.append(actor.skeleton.get_node("WornHead").mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size())
				actor.dress("","","flax","slate","hide",false,false,"")
			check(many[0]>many[1],"a cord for cropped hair, none for long: %s" % [many])
		actor.free()

# How low a shirt hangs in the middle. A Frosk's sleeves hang lower than that.
func front_hem(mesh: ArrayMesh) -> float:
	var arrays := mesh.surface_get_arrays(0)
	var low := 9.0
	for i in arrays[Mesh.ARRAY_INDEX]:
		var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		if absf(p.x)<.05:
			low = minf(low,p.y)
	return low

# A plain shirt goes inside the band of a skirt, and comes out again with it (docs/clothing.md).
func tucked():
	for body in Book.BODIES:
		if body in Book.VEILED:
			continue
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		actor.set_guise(Guise.plain(body))
		actor.dress("","","flax","slate","",false,false,"")
		var out: MeshInstance3D = actor.skeleton.get_node("WornShirt")
		var low := front_hem(out.mesh)
		check(not out.get_meta("file").ends_with("_tucked"),body+" has it over trousers")
		for skirt in ["skirt_long","skirt_short"]:
			if Book.barred(skirt,body) or not Worn.cut(skirt,body):
				continue
			actor.dress("","","flax",skirt,"",false,false,"")
			var shirt: MeshInstance3D = actor.skeleton.get_node("WornShirt")
			var band: AABB = actor.skeleton.get_node("WornPants").mesh.get_aabb()
			check(shirt.get_meta("file").ends_with("_tucked") and front_hem(shirt.mesh)>low+.03,"%s has it in %s" % [body,skirt])
			check(front_hem(shirt.mesh)<band.end.y and torn(shirt.mesh.surface_get_arrays(0))==0,"%s has no gap above %s" % [body,skirt])
			actor.dress("","","fine_shirt",skirt,"",false,false,"")
			check(not actor.skeleton.get_node("WornShirt").get_meta("file").ends_with("_tucked"),"%s wears another shirt over %s" % [body,skirt])
			actor.dress("","","flax","slate","",false,false,"")
			check(not actor.skeleton.get_node("WornShirt").get_meta("file").ends_with("_tucked"),"%s has it out again after %s" % [body,skirt])
		actor.free()

func corners(piece: MeshInstance3D) -> int:
	return piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()

# A dress goes down to the ankles: nothing on the legs is seen with it, and of boots and wraps only what is below it.
func gowns():
	for body in Book.BODIES:
		if body in Book.VEILED or Book.barred("common_dress",body):
			continue
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		actor.set_guise(Guise.plain(body))
		actor.dress("","","common_dress","","",false,false,"")
		var hem: float = actor.skeleton.get_node("WornShirt").mesh.get_aabb().position.y
		var tall: float = load("res://painted.gd").of(body).height
		check(hem>.02*tall and hem<.14*tall,"a dress to the ankles on %s: %.2f m off the ground" % [body,hem])
		for legwear in ["oat","skirt_long","leather_legs"]:
			actor.dress("","","common_dress",legwear,"",false,false,"")
			check(not actor.skeleton.has_node("WornPants") and actor.skeleton.has_node("WornShirt"),"%s under a dress on %s isn't seen" % [legwear,body])
		actor.dress("","","common_dress","skirt_long","ankle_wraps",false,false,"")
		var wraps: MeshInstance3D = actor.skeleton.get_node("WornBoots")
		# A Frosk's shins come out in front of it at a run, so hers are all there.
		check((corners(wraps)<wraps.get_meta("whole").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size())==(body!="thoom_f"),"wraps end at the hem on "+body)
		# The boots painted on the figure, which everybody starts in, end there too. With a short skirt all of them is seen.
		if not body in load("res://under.gd").BAREFOOT:
			var seen := []
			for outfit in [["common_dress",""],["common_dress","oat"],["fine_shirt","skirt_long"],["fine_shirt","skirt_short"],["fine_shirt",""]]:
				actor.dress("","",outfit[0],outfit[1],"hide",false,false,"")
				seen.append(corners(actor.skeleton.get_node("Outfit")))
			check(seen[0]==seen[1] and seen[0]<seen[4] and seen[2]<seen[4] and seen[3]==seen[4] and seen[0]>300,"hide boots end at a long hem on %s: %s" % [body,seen])
		actor.dress("","","fine_shirt","skirt_long","",false,false,"")
		check(actor.skeleton.has_node("WornPants"),"the skirt is there again without the dress on "+body)
		actor.free()
	# It is only not seen: what she wears under it is hers, and stays on.
	var b := Book.new()
	b.body = "elf_f"
	b.bag["common_dress"] = 1
	check(b.change("common_dress",false) and b.worn.Shirt=="common_dress" and b.worn.Pants!="" and b.outfit().Pants==b.worn.Pants,"trousers stay on under a dress")
	b = Book.new()
	b.body = "elf_m"
	b.bag["common_dress"] = 1
	check(not b.change("common_dress",false) and b.worn.Shirt!="common_dress","a dress is for women")

# How much of each hand, left and right, is inside what hangs on the hips, as somebody stands now. tools/looks/hands_aside.gd asks too.
static func in_cloth(actor: Node3D) -> Array:
	var rig: Skeleton3D = actor.skeleton
	var wide := {}  # How far out the cloth is, by height and by how far forward.
	for slot in ["WornPants","WornShirt"]:
		if rig.has_node(slot):
			for p in stood(rig.get_node(slot),rig,false):
				var at := Vector3i(roundi(p.y/.02),roundi(p.z/.025),signi(roundi(p.x*1e5)))
				wide[at] = maxf(wide.get(at,0.0),absf(p.x))
	var inside := [0.0,0.0]
	var all := [0,0]
	for p in stood(rig.get_node("Under"),rig,true):
		var side := int(p.x>0)
		var out := 0.0
		for y in [-1,0,1]:
			for z in [-1,0,1]:
				out = maxf(out,wide.get(Vector3i(roundi(p.y/.02)+y,roundi(p.z/.025)+z,signi(roundi(p.x*1e5))),0.0))
		all[side] += 1
		inside[side] += float(out>absf(p.x))
	return [inside[0]/maxi(all[0],1),inside[1]/maxi(all[1],1)]

# Where the corners of a piece are as somebody stands now: those of the hands, or all but those of the arms.
static func stood(piece: MeshInstance3D,rig: Skeleton3D,hands: bool) -> Array:
	var arrays := piece.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var n := bones.size()/at.size()
	var moves := []
	var counts := []
	for i in piece.skin.get_bind_count():
		var bone := piece.skin.get_bind_bone(i)
		bone = bone if bone>=0 else rig.find_bone(piece.skin.get_bind_name(i))
		moves.append(rig.get_bone_global_pose(bone)*piece.skin.get_bind_pose(i))
		var part := rig.get_bone_name(bone).left(-1).rstrip("0123456789")
		counts.append(float(part in (["Hand","Thumb","Index","Middle","Ring","Little"] if hands else ["Arm","Elbow","Roll","Hand"])))
	var drawn := {}
	for i in arrays[Mesh.ARRAY_INDEX]:
		drawn[i] = true
	var out := []
	for i in drawn:
		var share := 0.0
		var p := Vector3.ZERO
		for k in n:
			share += weights[i*n+k]*counts[bones[i*n+k]]
			p += weights[i*n+k]*(moves[bones[i*n+k]]*at[i])
		if share>.9 if hands else share<.4:
			out.append(p)
	return out

# Hands hang outside what is on the hips. The creator found a Frosk's left one inside her skirt.
func hands():
	var still = preload("res://player.gd").new()
	for body in Book.BODIES:
		if body in Book.VEILED:
			continue
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		actor.set_guise(Guise.plain(body))
		for outfit in [["flax","slate"],["fine_shirt","slate"],["quilted_coat","slate"],["flax","skirt_short"],["flax","skirt_long"],["common_dress",""]]:
			if Book.barred(outfit[0],body) or outfit[1]!="" and Book.barred(outfit[1],body):
				continue
			actor.dress("","",outfit[0],outfit[1],"",false,false,"")
			for i in 5:
				actor.pose(Vector2.ZERO,1.0/60,still,false)
			var inside := in_cloth(actor)
			check(inside.max()<.06,"both hands of %s are outside %s: %s" % [body," and ".join(outfit),inside])
		actor.free()

func rules():
	var healers := Book.new()
	healers.bag["white"] = 1
	check(healers.profession!="Healer" and not healers.change("white",false) and healers.worn.Shirt!="white","a healer's linen is a healer's")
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
	for shown in [false,true]:
		b.geared = shown
		b.hood = shown
		b.try_on(true)
		check(b.geared and not b.hood and b.record().get("geared",false)==shown and b.record().hood==shown,"seen in it, and what is saved is as before")
		b.try_on(false)
		check(b.geared==shown and b.hood==shown,"and so is how they are seen, afterwards")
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
	check(row[43]=="leather_gloves" and row[21]=="fine_shirt" and row[42]==false,"others see them")
	w.checkpoint(a)
	w.leave("Mara")
	check(w.join("Mara",3)=="" and w.people.Mara.book.worn.Gloves=="leather_gloves" and w.people.Mara.book.worn.Shirt=="fine_shirt","still on after a save")
