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
const Tone = preload("res://tone.gd")
const Hair = preload("res://hair.gd")
const Under = preload("res://under.gd")
var failures := 0

# A colour a shader was given, which it gets as plain numbers (tone.gd).
static func hue(paint: ShaderMaterial,what: String) -> Color:
	var v = paint.get_shader_parameter(what)
	return Color(v.x,v.y,v.z,v.w if v is Vector4 else 1.0)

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

# The head as it was made, before under.gd ended its neck on the shoulders.
func whole_head(rig: Skeleton3D) -> int:
	return rig.get_node("Face").get_meta("whole").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()

func lowest(piece: MeshInstance3D) -> float:
	var arrays := piece.mesh.surface_get_arrays(0)
	var low := 9.0
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in index:
		low = minf(low,at[i].y)
	return low

# What there is of the body under the clothes: 0 skin, 1 shorts, 2 trousers, 3 their ends inside boots,
# 4 the edge of a boot, 5 the hem of a tunic.
func kinds(piece: MeshInstance3D) -> Array:
	var arrays := piece.mesh.surface_get_arrays(0)
	var out := []
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for n in range(0,index.size(),3):
		var kind := floori(flags[index[n]].y*8.0+.1)
		if not kind in out:
			out.append(kind)
	return out

# Whether any of it is drawn that hangs on such a bone.
func has_bone(piece: MeshInstance3D,rig: Skeleton3D,bone: String) -> bool:
	var arrays := piece.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each: int = bones.size()/arrays[Mesh.ARRAY_VERTEX].size()
	var want := -1
	for bind in piece.skin.get_bind_count():
		var name := String(piece.skin.get_bind_name(bind))
		if (name if name else rig.get_bone_name(piece.skin.get_bind_bone(bind)))==bone:
			want = bind
	for i in index:
		for n in each:
			if bones[i*each+n]==want and weights[i*each+n]>.5:
				return true
	return false

# Corners in one place must move as one, or a limb that bends tears there. Gives how many do not.
func torn(piece: MeshInstance3D) -> int:
	var arrays := piece.mesh.surface_get_arrays(0)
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

# Triangles below the knees that hang on both legs. They would be stretched between them at a run. A tunic may.
func between_legs(piece: MeshInstance3D,rig: Skeleton3D) -> int:
	var arrays := piece.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each := bones.size()/at.size()
	var knee: float = rig.get_bone_global_rest(rig.find_bone("ShinL")).origin.y*1.1
	var side := {}
	for bind in piece.skin.get_bind_count():
		var name := String(piece.skin.get_bind_name(bind))
		name = name if name else rig.get_bone_name(piece.skin.get_bind_bone(bind))
		if name.left(-1) in ["Thigh","Shin","Boot"]:
			side[bind] = 1.0 if name.ends_with("R") else -1.0
	var out := 0
	for n in range(0,index.size(),3):
		var low := 1.0
		var high := -1.0
		for i in 3:
			var c := index[n+i]
			var held := 0.0
			for k in each:
				held += weights[c*each+k]*side.get(bones[c*each+k],0.0)
			low = minf(low,held)
			high = maxf(high,held)
		if at[index[n]].y<knee and high-low>.5 and floori(flags[index[n]].y*8.0+.1)!=5:
			out += 1
	return out

# How far below the line where it meets the neck any drawn corner of a face is, and how far off the neck it ends there.
func off_neck(rig: Skeleton3D,body: String) -> Vector2:
	var face: MeshInstance3D = rig.get_node("Face")
	var by := Under.seam(body)
	var seats := Under.seat(rig,face.skin)
	var arrays := face.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each := bones.size()/places.size()
	var worst := Vector2.ZERO
	var done := PackedByteArray()
	done.resize(places.size())
	for i in index:
		if done[i]:
			continue
		done[i] = 1
		var held := 0.0
		for n in each:
			held += weights[i*each+n] if bones[i*each+n]==1 else 0.0
		var at: Vector3 = places[i]+seats[0].lerp(seats[1],held)
		if at.y-by.line[36]>.12*by.size:
			continue
		var way := Vector2(at.x-by.x,at.z-by.z)
		var above: float = at.y-Under.round_it(by.line,way.normalized())
		worst.x = maxf(worst.x,-above)
		if above<.0005:
			worst.y = maxf(worst.y,absf(way.length()-Under.round_it(by.reach,way.normalized())))
	return worst

# How much of the jaw a head has lost over a body of its own (under.gd shortened): of all that stands out in front further than a
# neck does, the share that is gone or has been moved a centimetre and more. The edge under a chin is softened, which is less than
# one in twenty. The Dwarf man was cut off at the lips once, and that took one in six of his jaw and more.
func lost_jaw(rig: Skeleton3D,body: String) -> float:
	var face: MeshInstance3D = rig.get_node("Face")
	var by := Under.seam(body)
	var seats := Under.seat(rig,face.skin)
	var was := places_of(face.get_meta("whole"),seats)
	var now := places_of(face.mesh,seats)
	var jaw := 0
	var lost := 0
	for i in was.size():
		var way := Vector2(was[i].x-by.x,was[i].z-by.z)
		if way.y>-.77*way.length() or absf(was[i].y-by.line[36])>.12*by.size or way.length()<Under.round_it(by.reach,way.normalized())+.035*by.size:
			continue
		jaw += 1
		lost += int(was[i].distance_to(now[i])>.010*by.size)
	return lost/maxf(jaw,1.0)

# How high the shoulders of a bare body are, midway between the neck and the arm.
func shoulders(under: MeshInstance3D,size: float) -> float:
	var top := 0.0
	for at in under.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(at.x)>.14*size and absf(at.x)<.19*size:
			top = maxf(top,at.y)
	return top

# Where the corners of a head are on the figure at rest. It hangs on two bones, the chest and then the head.
func places_of(mesh: ArrayMesh,seats: Array) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(0)
	var out: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size()/out.size()
	for i in out.size():
		var held := 0.0
		for n in each:
			held += weights[i*each+n] if bones[i*each+n]==1 else 0.0
		out[i] += seats[0].lerp(seats[1],held)
	return out

# Which way the thumb of a hand is from its little finger, on the figure as it stands.
func thumbward(rig: Skeleton3D,side: String) -> Vector3:
	return (rig.get_bone_global_pose(rig.find_bone("Index1"+side)).origin-rig.get_bone_global_pose(rig.find_bone("Little1"+side)).origin).normalized()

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
	check(seen.call()[41]==false and seen.call()[9]=="fern","painted to others")
	w.action(a,1,"outfit","","gear")
	check(a.book.geared and seen.call()[41]==true and seen.call()[9]=="fern","shown to others")
	var whole := reread(a.book.record())
	check(whole.geared==true and Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a sound save")
	whole.geared = "yes"
	check(not Archive.new().valid(whole,Book.ITEMS,Book.LESSONS),"a spoiled one refused")
	w.action(a,2,"outfit","","bare")
	check(a.book.geared,"nothing else")
	a.book.cloak(true)
	check(seen.call()[41]==false,"a hood tells nothing")
	a.book.cloak(false)
	w.action(a,3,"outfit","","painted")
	check(not a.book.geared,"and back")

	# The sword away, and out again for a blow.
	check(seen.call()[42]==false,"a sword in hand")
	w.action(a,4,"blade","","off")
	check(a.book.sheathed and seen.call()[42]==true and a.book.view().worn.Right=="","put away, for all to see")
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
	# Somebody with two weapons takes either in hand, whatever they had put away.
	a.book.arms = ["Sword","Short"]
	w.action(a,7,"blade","","off")
	w.action(a,8,"arm","","Short")
	check(a.book.wielded()=="Short" and not a.book.sheathed,"the other weapon comes out, though the first was away")
	w.action(a,9,"blade","","off")
	w.action(a,10,"arm","","Short")
	check(a.book.wielded()=="Short" and not a.book.sheathed,"and the same one too")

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
	check("Ember" in panel.on_and_about(),"a Healer's ember has a place at the belt")
	mine.profession = "Fighter"
	check("Ember" not in panel.on_and_about(),"a Fighter without one has none")
	mine.visits.append(preload("res://coal.gd").LIT)
	mine.show_stone(true)
	check("Ember" in panel.on_and_about() and panel.on_them("Left hand")=="stone" and panel.take_off("Ember") and not mine.stone,"one with an ember has, and it goes away")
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
		check(paint and paint.shader.resource_path.ends_with("painted_gear.gdshader") and hue(paint,"trousers")==Tailoring.DYES.slate and paint.get_shader_parameter("garments")!=null,body+" dyed")
		# The shirt is a piece of its own, over the bare body (worn.gd).
		var shirt: MeshInstance3D = rig.get_node_or_null("WornShirt")
		check(shirt and shirt.material_override.get_shader_parameter("dye")==Tone.ink4(Color(Book.ITEMS.flax.dye)) and bound(shirt,rig),body+" in the shirt they chose")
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
				if field==Guise.HAIR and value in [6,7,8,11,13,16,17,20,24,28]:
					# Made on the painted cloak, and laid again on what is worn (hair.gd, tools/looks/hair_shirt.py).
					var hair: MeshInstance3D = rig.get_node("Hair")
					var lies := hair.find_blend_shape_by_name("Shirt")
					check(lies>=0 and hair.get_blend_shape_value(lies)==1.0,"%s %s lies on the shirt" % [body,Hair.STYLES[value].title])
					Guise.Face.tuck(rig,true)
					check(lies<0 or hair.get_blend_shape_value(lies)==0.0 and hair.get_blend_shape_value(0)==1.0,"%s %s goes under a hat as it always did" % [body,Hair.STYLES[value].title])
					Guise.Face.tuck(rig,false)
					actor.dress("fern","","flax","slate","hide")
					var cloaked: MeshInstance3D = actor.skeleton.get_node("Hair")
					check(lies<0 or is_equal_approx(cloaked.get_blend_shape_value(lies),Hair.hangs(body,value).cloak),"%s %s lies on a cloak" % [body,Hair.STYLES[value].title])
					actor.dress("","","plate_chest","slate","hide")
					check(lies<0 or is_equal_approx(actor.skeleton.get_node("Hair").get_blend_shape_value(lies),Hair.hangs(body,value).get("plate_chest",1.0)),"%s %s lies on plate" % [body,Hair.STYLES[value].title])
					actor.dress("","","flax","slate","hide")
					rig = actor.skeleton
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
				var shows := corners(rig.get_node("Under"))
				var hands := has_bone(rig.get_node("Under"),rig,"Middle3L")
				check(hands and not has_bone(rig.get_node("Outfit"),rig,"Middle3L"),body+" has their own hands out of the sleeves")
				actor.dress("","","","","")
				check(rig.has_node("Under") and bound(rig.get_node("Under"),rig),"%s %d is there without them" % [body,face])
				# Of the painted clothes only boots are left on anybody, and some have none.
				check(corners(rig.get_node("Outfit"))==3 and (clothed>3)!=(body in Under.BAREFOOT),"%s %d has taken them off" % [body,face])
				# Trousers are of this figure too. Bare feet show as well, and a tail.
				check(shows<corners(rig.get_node("Under"))*(.7 if body in Under.BAREFOOT else .55 if rig.find_bone("Tail1")>=0 else .5),"%s %d shows little of it in all their clothes: %d of %d" % [body,face,shows,corners(rig.get_node("Under"))])
				check(corners(rig.get_node("Face"))<whole_head(rig) and corners(rig.get_node("Face"))==neck,"%s %d with a neck that ends on the shoulders, in a shirt or out of it" % [body,face])
				var lost := lost_jaw(rig,body)
				check(lost<.10,"%s %d has its whole jaw and mouth: %.1f%% of it is gone" % [body,face,lost*100])
				var gap := off_neck(rig,body)
				check(gap.x<.001 and gap.y<.002,"%s %d ends on the neck, not %.1f mm below it and %.1f mm off" % [body,face,gap.x*1000,gap.y*1000])
				if Guise.kind_of(body):
					# Their coat or hide goes on from the head in the same colours and the same pattern.
					var hide = rig.get_node("Face").material_override
					var ours: ShaderMaterial = rig.get_node("Under").material_override
					check(not hide is ShaderMaterial or ["own_skin","skin","mark","pale","patterned"].all(func(part): return hide.get_shader_parameter(part)==ours.get_shader_parameter(part)),"%s %d has one coat from head to foot" % [body,face])
					check(ours.get_shader_parameter("told")==1.0 and ours.get_shader_parameter("ends")==null,"%s %d is as light as the head beside it" % [body,face])
				else:
					check(rig.get_node("Face").material_override.get_shader_parameter("told")==1.0 and rig.get_node("Face").material_override.get_shader_parameter("meets")==rig.get_node("Under").material_override.get_shader_parameter("meets"),"%s %d and the neck fade to one colour" % [body,face])
				var bare_ := corners(rig.get_node("Outfit"))
				var other: Array = next.duplicate()
				other[Guise.FACE] = 1 if face!=1 else 2
				actor.set_guise(other)
				check(corners(rig.get_node("Outfit"))==bare_ and rig.has_node("Under"),"%s %d changes faces undressed" % [body,face])
				actor.set_guise(next)
				var legs := corners(rig.get_node("Under"))
				actor.dress("","","rust","","")
				# Trousers without boots are of the body's own figure, so on bare feet there is less of it than with them on.
				check(corners(rig.get_node("Under"))<legs and (corners(rig.get_node("Under"))>shows or body in Under.BAREFOOT) and corners(rig.get_node("Face"))==neck,"%s %d only the legs: %s" % [body,face,[corners(rig.get_node("Under")),legs,shows,corners(rig.get_node("Face")),neck]])
				actor.dress("","","","oat","")
				var hose := kinds(rig.get_node("Under"))
				check(hue(rig.get_node("Under").material_override,"trousers")==Tailoring.DYES.oat and 2 in hose and not 1 in hose,body+" in trousers alone")
				check(lowest(rig.get_node("Under"))<.03,body+" still has feet in them")
				actor.dress("","","","","surf")
				check(1 in kinds(rig.get_node("Under")) and not 2 in kinds(rig.get_node("Under")),body+" in linen")
				check((4 in kinds(rig.get_node("Under")))!=(body in Under.BAREFOOT),body+" with a whole edge to the boots")
				actor.dress("","","","oat","surf")
				check((3 in kinds(rig.get_node("Under")))!=(body in Under.BAREFOOT),body+" with trousers that go into them")
				actor.dress("","","rust","oat","surf")
				check(corners(rig.get_node("Under"))==shows and corners(rig.get_node("Outfit"))==clothed and corners(rig.get_node("Face"))==neck,"%s %d dressed again" % [body,face])
		if Under.made(body):
			var by := Under.seam(body)
			check([by.line,by.reach,by.hold,by.normal].all(func(list): return list.size()==72) and ([by.tones] if Guise.kind_of(body) else [by.tones,by.meets]).all(func(list): return list.size()==Guise.LISTS.faces[body].size() and list.all(func(one): return one.size()==72)),body+" is told where the head goes all round")
			actor.dress("","","","","")
			rig = actor.skeleton
			var under: MeshInstance3D = rig.get_node("Under")
			# A Dwarf man's were at his ears once: the builder had taken his lips for his chin (tools/looks/under.py THICK).
			var above := shoulders(under,by.size)-float(by.line[36])
			check(Guise.kind_of(body) or above<.02*by.size,"%s has shoulders under the chin, not %.1f cm over the end of the head" % [body,above*100])
			check(torn(under)==0,"%s has %d corners that would tear" % [body,torn(under)])
			check(between_legs(under,rig)==0,"%s has %d triangles between the legs" % [body,between_legs(under,rig)])
			if Guise.people(body)=="fen":
				check(has_bone(under,rig,"Tail5") and not has_bone(rig.get_node("Outfit"),rig,"Tail5"),body+" has one tail, out of the seat")
			check(has_bone(under,rig,"Middle3L") and has_bone(under,rig,"Middle3R") and not has_bone(rig.get_node("Outfit"),rig,"Middle3L"),body+" has hands of one skin with the arms")
			check(5 not in kinds(under) and under.material_override.get_shader_parameter("deep")==0.0,body+" as they are with no cloak")
			var bare_all := corners(under)
			actor.dress("fern","","","","")
			under = actor.skeleton.get_node("Under")
			check(corners(under)<bare_all and under.material_override.get_shader_parameter("deep")>0 and under.material_override.get_shader_parameter("deep_linen")==0.0,body+" draws in under a short cloak")
			actor.dress("ember","","","","")
			check(actor.skeleton.get_node("Under").material_override.get_shader_parameter("deep_linen")>0,body+" and behind under a long one")
			actor.dress("","","rust","","")
			check(not 5 in kinds(actor.skeleton.get_node("Under")) and has_bone(actor.skeleton.get_node("Under"),actor.skeleton,"Middle3L"),body+" with no painted tunic under the shirt, and their own hands")
			if Guise.people(body)=="fen":
				check(has_bone(actor.skeleton.get_node("Under"),actor.skeleton,"Tail5") and not has_bone(actor.skeleton.get_node("Outfit"),actor.skeleton,"Tail5"),body+" has one tail, out from under the shirt")
			for worn in [["","","","oat","surf"],["","","","","surf"],["","","","oat",""]]:
				actor.dress(worn[0],worn[1],worn[2],worn[3],worn[4])
				check(between_legs(actor.skeleton.get_node("Under"),actor.skeleton)==0,"%s has %d triangles between the legs in %s" % [body,between_legs(actor.skeleton.get_node("Under"),actor.skeleton),worn])
			actor.dress("","","rust","","")
		# With nothing in them both hands hang thumbs forward. A sword is held as it was.
		actor.dress("","","rust","oat","surf")
		actor.arm("")
		for i in 40:
			actor.pose(Vector2.ZERO,1.0/60,man)
		for side in ["L","R"]:
			check(-thumbward(actor.skeleton,side).z>.75,"%s lets the %s hand hang, thumb forward: %s" % [body,side,thumbward(actor.skeleton,side)])
		var finger: int = actor.skeleton.find_bone("Index2R")
		var open: Quaternion = actor.skeleton.get_bone_pose_rotation(finger)
		actor.arm("Sword")
		actor.hold("Sword",true,true)
		actor.pose(Vector2.ZERO,1.0/60,man)
		check(open.angle_to(actor.skeleton.get_bone_pose_rotation(finger))>.6,body+" closes a hand round a sword as before")
		actor.hold("Sword",false,true)
		actor.wear_gear(false)
		check(not actor.in_gear() and not actor.skeleton.has_meta("gear") and actor.skeleton.has_node("Face"),body+" as painted again")
		actor.free()

	# A hood hides everything, and a resident is always as painted.
	var actor = preload("res://companion.gd").new()
	root.add_child(actor)
	actor.wear_gear(true)
	for id in ["cloaked","gamemaster"]:
		actor.set_body(id)
		check(not actor.in_gear(),"under a hood: "+id)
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
