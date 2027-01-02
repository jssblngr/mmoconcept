# Who the residents are, and everybody aboard (data/residents.json, voyage.json, garb.gd,
# headgear.gd). From game: godot --headless -s tests/cast.gd
extends SceneTree

const Residents = preload("res://residents.gd")
const Neighbors = preload("res://neighbors.gd")
const Traveler = preload("res://traveler.gd")
const Content = preload("res://content.gd")
const Guise = preload("res://guise.gd")
const Garb = preload("res://garb.gd")
const Headgear = preload("res://headgear.gd")
const PEOPLES := ["human","elf","dwarf","halfling","zo","thoom","fen"]
const NEAR := 40.0        # two who may stand this near each other never share a face
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool,label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	var aboard := {}
	var trip: Dictionary = Content.data("voyage")
	aboard["captain"] = trip.captain.look
	aboard["barber"] = trip.barber.look
	for id in trip.people:
		for sex in ["m","f"]:
			aboard[id+" "+sex] = trip.people[id].look[sex]
	who_they_are(aboard)
	who_is_waiting()
	who_stands_together()
	what_they_wear()
	await how_they_are_made(aboard)
	hats()
	in_the_street()
	await process_frame
	print("Cast checks, ",checks," in all, failures = ",failures)
	quit(1 if failures else 0)

func who_they_are(aboard: Dictionary):
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json")).residents
	var count := {}
	var women := 0
	for id in Residents.PEOPLE:
		var look: Dictionary = Residents.PEOPLE[id].look
		check(raw[id].look.has("face") and look.guise[Guise.FACE]>0 or look.cloth.has("head"),id+" has a new head")
		check(Guise.tidy(look.body,look.guise)==look.guise or look.cloth.has("head"),id+" could have been chosen at the barber's")
		for i in Guise.FIELDS.size():
			check(look.cloth.has("head") or look.guise[i]==int(raw[id].look.get(Guise.FIELDS[i],0)),"%s: %s is as written" % [id,Guise.FIELDS[i]])
		var size: Vector3 = Residents.PEOPLE[id].size
		var child: bool = look.body=="child_m"
		check(size.x>=.9 and size.x<=1.12 and size.y>=(.85 if child else .94) and size.y<=1.06 and absf(size.x-size.y)<(.05 if child else .2),id+" is no stretched figure")
		count[Guise.people(look.body)] = count.get(Guise.people(look.body),0)+1
		women += int(look.body.ends_with("_f"))
	# The children have one figure between them, boys and girls.
	var grown: int = Residents.PEOPLE.size()-count.get("child",0)
	print("Residents by people ",count,", women ",women," of ",grown)
	for people in PEOPLES:
		check(count.get(people,0)>=5 and count.get(people,0)<=12,"a fair share are "+people)
	check(absi(women*2-grown)<=5,"about as many women as men")
	for who in aboard:
		check(aboard[who].guise[Guise.FACE]>0 and Guise.tidy(aboard[who].body,aboard[who].guise)==aboard[who].guise,"aboard, "+who+" has a new head")
	for sex in ["m","f"]:
		var faces := {}
		for who in aboard:
			if who in ["captain","barber"] or who.ends_with(" "+sex):
				faces[aboard[who].body+str(aboard[who].guise[Guise.FACE])] = who
		check(faces.size()==9,"nine faces aboard, when they are "+sex)

# Chum and his brother have heads that are theirs alone. Barrow's could have been chosen like
# everybody else's. Whoever is made and not in the world yet waits in one list.
var waiting := {}
var brothers := {}
func who_is_waiting():
	var people: Dictionary = Content.data("residents")
	for id in people:
		if people[id].has("place") or Residents.PEOPLE.has(id):
			continue
		waiting[id] = people[id].look
	check(waiting.is_empty(),"nobody waits: %s" % [waiting.keys()])
	for id in ["chum","tibb"]:
		brothers[id] = people[id].look
	check(brothers.chum.cloth.get("head","")=="chum" and brothers.tibb.cloth.get("head","")=="tibb","each with a head of his own")
	check(Garb.HEADS.keys()==Content.HEADS.keys(),"whoever has a head of their own has a body for it")
	for id in Garb.HEADS:
		var own: Array = Garb.HEADS[id]
		check(not Guise.LISTS.faces.has(own[0]),"nobody can choose the face of "+id)
		check(own[2]==0 or ResourceLoader.exists(Guise.Hair.PIECES+"folk_m_%d.glb" % own[2]),id+" has hair")
	check(brothers.chum.cloth.has("stains") and not brothers.tibb.cloth.has("stains") and brothers.tibb.cloth.has("mends"),"one is dirty, and the other is looked after")
	check(people.three.look.cloth.get("head","")=="three" and people.three.look.cloth.has("blankets"),"Three has a head of his own, and his blankets")
	var barrow: Dictionary = people.carrier.look
	check(barrow.guise[Guise.FACE]>0 and Guise.tidy(barrow.body,barrow.guise)==barrow.guise,"Barrow could have been chosen at the barber's")
	for id in Residents.PEOPLE:
		var other: Dictionary = Residents.PEOPLE[id].look
		if id=="carrier":
			continue
		check(barrow.body!=other.body or barrow.guise[Guise.FACE]!=other.guise[Guise.FACE],"Barrow does not share the face of "+id)
	check(Color(barrow.cloth.outer).v>Color(Residents.PEOPLE.tollkeeper.look.cloth.outer).v+.3,"nobody takes Barrow for Tolliver")
	# A child is no choice of a traveller's, and no Halfling.
	var Wardrobe = preload("res://wardrobe.gd")
	var child: Dictionary = Traveler.Painted.OTHERS.child_m
	check(Traveler.Painted.OTHERS.keys().all(func(id): return not Traveler.Painted.CAST.has(id)),"nor is anybody else of no traveller's kind in their list")
	check(not Wardrobe.chosen("child_m") and "child_m" not in Wardrobe.BODIES and not Guise.LISTS.faces.has("child_m"),"nobody can choose to be a child")
	check(child.height>Traveler.Painted.CAST.halfling_m.height+.2 and child.height<Traveler.Painted.CAST.dwarf_m.height,"he is taller than a Halfling")

# There is one child's face so far, so what sets them apart is their hair, its colour and their skin.
func face_of(look: Dictionary) -> String:
	if look.body=="child_m":
		return "child "+str([look.guise[Guise.HAIR],look.guise[Guise.TONE],look.guise[Guise.SKIN]])
	return look.body+str(look.guise[Guise.FACE])

# Everywhere each may stand: their home, and the spots of their day.
func who_stands_together():
	var routines: Dictionary = Content.data("routines")
	var places := {}
	for id in Residents.PEOPLE:
		places[id] = [Residents.PEOPLE[id].home]
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/routines.json"))
	for id in raw.residents:
		for stretch in raw.residents[id]:
			for spot in stretch.at:
				if spot!="home":
					places[id].append(Vector2(raw.spots[spot][0],raw.spots[spot][1]))
	check(not routines.is_empty() and not places.is_empty(),"their days are known")
	var ids: Array = Residents.PEOPLE.keys()
	var heads := {}
	var pairs := 0
	for i in ids.size():
		var a: Dictionary = Residents.PEOPLE[ids[i]].look
		var head := face_of(a)
		check(not heads.has(head),"nobody anywhere has the face of %s, but %s has" % [ids[i],heads.get(head,"")])
		heads[head] = ids[i]
		for j in range(i+1,ids.size()):
			if not places[ids[i]].any(func(p): return places[ids[j]].any(func(q): return p.distance_to(q)<NEAR)):
				continue
			pairs += 1
			var b: Dictionary = Residents.PEOPLE[ids[j]].look
			check(face_of(a)!=face_of(b),"%s and %s stand together and share a face" % [ids[i],ids[j]])
			var troop: bool = Residents.PEOPLE[ids[i]].has("kit") and Residents.PEOPLE[ids[j]].has("kit")
			check(troop or a.cloth.outer!=b.cloth.outer,"%s and %s stand together in the same cloth" % [ids[i],ids[j]])
	print(pairs," pairs of residents may meet")
	# Every village has most of the seven peoples in it.
	for village in {"Pebblewick":["care","master","guard","captain","spring","hospice","host","factor","loom","bonesetter","drillmaster","hollow","fletcher"],
			"the toll":["tollkeeper","tollcaptain","tollspear","tollshield","tollbow","millwright"],"the fort":["sergeant","armourer","quartermaster","fortshield","fortbow"],
			"Cedarhearth":["sawyer","alewife","watchman","logboss"]}.values():
		var kinds := {}
		for id in village:
			kinds[Guise.people(Residents.PEOPLE[id].look.body)] = true
		check(kinds.size()>=mini(village.size()-1,6),"a mix of peoples among "+", ".join(village))

func what_they_wear():
	var troop := {}
	for id in Residents.PEOPLE:
		var person: Dictionary = Residents.PEOPLE[id]
		var cloth: Dictionary = person.look.cloth
		var was: Array = Garb.painted()["human_m" if Traveler.Painted.OTHERS.has(person.look.body) else person.look.body]
		check(cloth.has("outer") and Color(cloth.outer).to_html(false)!=Color(was[0][0],was[0][1],was[0][2]).to_html(false),id+" does not wear a traveller's colours")
		if person.has("kit"):
			troop[cloth.outer+cloth.third] = true
			check(not cloth.has("hat") and not Headgear.skull(person.look.body,person.look.guise[Guise.FACE]).is_empty(),id+" can wear the helm")
	check(Residents.PEOPLE.hollow.look.cloth.has("scars"),"Varn has Agatha, Bernard and Gertrude")
	# Nobody knows who pays him, so nothing he wears may say it.
	var pay: Dictionary = Residents.PEOPLE.tollkeeper.look.cloth
	check(not Residents.PEOPLE.tollkeeper.has("kit") and pay.outer!=Residents.PEOPLE.tollcaptain.look.cloth.outer and Color(pay.outer).v<.2,"the tollkeeper is no soldier")
	check(troop.size()==1,"the soldiers are dressed as one troop")

func how_they_are_made(aboard: Dictionary):
	var most := 0
	var everyone := {}
	for id in Residents.PEOPLE:
		everyone[id] = Residents.PEOPLE[id].look
	everyone.merge(aboard)
	everyone.merge(waiting)
	var state := preload("res://player.gd").new()
	for id in everyone:
		var actor := Traveler.new()
		if Residents.PEOPLE.has(id):
			Neighbors.likeness(actor,id)
			root.add_child(actor)
			Neighbors.figure(actor,id)
		else:
			actor.play(everyone[id])
			root.add_child(actor)
		var look: Dictionary = everyone[id]
		var bones: Skeleton3D = actor.skeleton
		var face: int = Garb.HEADS[look.cloth.head][1] if look.cloth.has("head") else look.guise[Guise.FACE]
		check(actor.painted==look.body and Guise.Face.worn(bones)==face,id+" is who they should be")
		var figure: MeshInstance3D = bones.get_node("Outfit")
		var paint: ShaderMaterial = figure.get_surface_override_material(0)
		check(paint and figure.material_override==null and paint.shader.resource_path.ends_with("painted_garb.gdshader"),id+" wears cloth of their own")
		check(actor.hood_cloth==null,id+" has no hood nobody will raise")
		# Theirs are the small pictures. The hair and beard sheets are everybody's.
		for piece in ["Outfit","Face","Mend"]:
			var part: MeshInstance3D = bones.get_node_or_null(piece)
			if not part:
				continue
			var m: ShaderMaterial = part.material_override if part.material_override else part.get_surface_override_material(0)
			for uniform in ["picture","relief","look","pattern","cloth"]:
				var picture = m.get_shader_parameter(uniform)
				check(picture==null or picture.resource_path.begins_with(Garb.FOLK),"%s: the small %s on their %s" % [id,uniform,piece])
		var triangles := 0
		for part in actor.find_children("*","MeshInstance3D",true,false):
			if part.is_visible_in_tree() and part.mesh:
				for s in part.mesh.get_surface_count():
					var index = part.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
					triangles += (index.size() if index else part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size())/3
		most = maxi(most,triangles)
		# 30,000 until hair was made of narrow locks (2 January). Long hair, a full beard and a spear come to most.
		check(triangles<32000,"%s has %d triangles" % [id,triangles])
		var hatted: bool = look.cloth.has("hat") or Residents.PEOPLE.has(id) and Residents.PEOPLE[id].has("kit")
		check(bones.has_node("Headgear")==hatted,id+" has a hat only if they should")
		check(bones.has_node("Apron")==look.cloth.has("apron"),id+" has an apron only if they should")
		if hatted and look.cloth.get("hat",["helm"])[0]!="circlet":
			var hair: MeshInstance3D = bones.get_node_or_null("Hair")
			check(hair==null or hair.get_blend_shape_value(0)==1.0 and hair.mesh.has_meta("rim"),id+" has hair under the hat, and as it was below the rim")
			var jewel = bones.get_node_or_null("Ornament")
			check(jewel==null or not jewel.is_visible_in_tree(),id+" has nothing in the hair under it")
		# Again, as the conversation window has them, for nothing.
		if id in ["care","moonwright","alewife","sergeant"]:
			var twin := Traveler.new()
			Neighbors.likeness(twin,id)
			root.add_child(twin)
			Neighbors.figure(twin,id)
			check(twin.skeleton.get_node("Outfit").get_surface_override_material(0)==paint,id+" is the same picture in the window")
			check(twin.skeleton.get_node("Face").material_override==bones.get_node("Face").material_override,id+" has the same face there")
			twin.free()
		# Their arms go as a traveller's do at a run (painted.gd raise_run).
		check(actor.player.get_animation("Run").has_meta("raised"),id+" runs with their arms up")
		# They walk, turn, are mended and put what they hold away.
		for i in 6:
			actor.pose(Vector2(.02,.02),1/60.0,state,false)
		check(bones.get_bone_global_pose(bones.find_bone("Head")).is_finite(),id+" walks")
		actor.free()
	print("The most triangles on one of them ",most)
	await process_frame
	# A traveller after a resident on the same figure is as painted, at full size.
	var one := Traveler.new()
	one.play(Residents.PEOPLE.care.look)
	root.add_child(one)
	one.set_body("human_f")
	one.play(Residents.PEOPLE.host.look)
	one.set_body("human_f")
	var skin = one.skeleton.get_node("Outfit").get_surface_override_material(0)
	check(one.garb.is_empty() and skin is StandardMaterial3D and skin.albedo_texture.get_width()==2048,"a traveller keeps the painter's colours and the large pictures")
	one.free()

# Only the nearest few have a live cape, whoever they are, and the one you stand by always has.
func in_the_street():
	var land := GDScript.new()
	land.source_code = "extends RefCounted\nfunc at(x,y): return Vector3(x,0,-y)\n"
	land.reload()
	var village := Neighbors.new()
	root.add_child(village)
	village.populate(land.new())
	for id in ["hollow","care","tollcaptain","watchman"]:
		var at: Vector2 = Residents.PEOPLE[id].place+Vector2(.4,-1.2)
		village.everybody(at)
		for i in 14:
			village.animate(at,1/60.0)
		var live: Array = village.actors.keys().filter(func(who): return village.actors[who].visible and not village.actors[who].distant)
		check(live.size()<=Neighbors.FEW and id in live,"by %s, %d capes are live" % [id,live.size()])
	village.free()

# The Human man's clothes on a child's bones: he stands on the ground, his feet keep to it as he
# goes, and his head is the size of a child's.
func child():
	var state := preload("res://player.gd").new()
	var tall := {}
	for id in ["chum","tibb"]:
		var actor := Traveler.new()
		actor.play(brothers[id])
		root.add_child(actor)
		var bones: Skeleton3D = actor.skeleton
		var height: float = Traveler.Painted.of(actor.painted).height
		var neck: float = bones.get_bone_global_rest(bones.find_bone("Head")).origin.y
		var knee: float = bones.get_bone_global_rest(bones.find_bone("ShinL")).origin.y
		var arm: float = bones.get_bone_global_rest(bones.find_bone("ArmL")).origin.x-bones.get_bone_global_rest(bones.find_bone("ArmR")).origin.x
		tall[id] = [height,(height-neck)/height,absf(arm)/height]
		for pace in [0.0,1.4,3.6]:
			var least := INF
			var most := -INF
			for i in 150:
				actor.pose(Vector2(0,1)*pace/60.0,1/60.0,state,false)
				if i<60:
					continue
				var low := INF
				for foot in ["BootL","BootR"]:
					# The ankle: a boot's sole lies as far under it as it does at rest.
					var at := bones.get_bone_global_pose(bones.find_bone(foot)).origin.y-bones.get_bone_global_rest(bones.find_bone(foot)).origin.y
					low = minf(low,at)
				least = minf(least,low)
				most = maxf(most,low)
			check(least>-.05*height and most<.13*height,"%s keeps his feet on the ground at %.1f m/s (%.3f to %.3f)" % [id,pace,least,most])
		check(knee>0 and actor.stature()==height/1.8,id+" stands")
		check(absf(bones.get_bone_global_pose(bones.find_bone("Head")).origin.y-neck)<.1*height,id+" holds his head up")
		actor.free()
	check(tall.tibb[1]>tall.chum[1]*1.15,"a child's head is large for him (%.3f, a man's %.3f)" % [tall.tibb[1],tall.chum[1]])
	check(tall.tibb[2]<tall.chum[2]*1.02,"and his shoulders are narrow")

# How Tibb sits down is stored for the emotes to come (tools/looks/sit_pose.gd): on his own bones, from
# standing to seated, with his weight on the ground at the end.
func child_sits():
	var clip: Animation = load("res://art/painted/child_m_sit.tres")
	var actor := Traveler.new()
	actor.play(brothers.tibb)
	root.add_child(actor)
	var bones: Skeleton3D = actor.skeleton
	var from: Node = actor.player.get_node(actor.player.root_node)
	check(clip.resource_name=="Sit" and clip.length>1.0 and clip.loop_mode==Animation.LOOP_NONE,"he sits down once")
	var known := true
	for i in clip.get_track_count():
		known = known and from.get_node_or_null(NodePath(clip.track_get_path(i).get_concatenated_names()))==bones and bones.find_bone(clip.track_get_path(i).get_concatenated_subnames())>=0
	check(known and clip.get_track_count()>40,"every track is a bone of his, named as in his other clips")
	var ankle := {}
	for at in [0.0,clip.length]:
		for i in clip.get_track_count():
			var bone := bones.find_bone(clip.track_get_path(i).get_concatenated_subnames())
			if clip.track_get_type(i)==Animation.TYPE_POSITION_3D:
				bones.set_bone_pose_position(bone,clip.position_track_interpolate(i,at))
			else:
				bones.set_bone_pose_rotation(bone,clip.rotation_track_interpolate(i,at))
		ankle[at] = ["BootL","BootR","Hips","Head"].map(func(n): return bones.get_bone_global_pose(bones.find_bone(n)).origin.y)
	check(ankle[0.0][2]>.55 and ankle[clip.length][2]<.10,"from his feet to the ground (%.2f to %.2f)" % [ankle[0.0][2],ankle[clip.length][2]])
	check(range(2).all(func(i): return ankle[clip.length][i]>.02 and ankle[clip.length][i]<.14),"his boots are on it")
	check(ankle[clip.length][3]>.45 and ankle[clip.length][3]<.65,"and he sits up straight")
	actor.free()

# He sits by a fire in them, shivers, drinks and looks about, and they stay on him: over his head,
# round his shoulders and on the ground, and never up in the air or far below it.
func blankets():
	var state := preload("res://player.gd").new()
	var actor := Traveler.new()
	actor.play(Residents.PEOPLE.three.look)
	root.add_child(actor)
	var bones: Skeleton3D = actor.skeleton
	var wool: MeshInstance3D = bones.get_node_or_null("Blankets")
	check(wool!=null and actor.cape_cloth==null,"three blankets, and no cape beneath them to work out")
	var sitting = preload("res://sitting.gd").new()
	sitting.begin(actor)
	for i in 90:
		actor.pose(Vector2.ZERO,1/60.0,state,false)
	var arrays := wool.mesh.surface_get_arrays(0)
	check(arrays[Mesh.ARRAY_INDEX].size()/3<6000,"they are light")
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var each: int = arrays[Mesh.ARRAY_BONES].size()/places.size()
	var seat: Vector3 = bones.get_bone_global_pose(bones.find_bone("Hips")).origin
	var before := PackedVector3Array()
	for beat in 6:
		var now := PackedVector3Array()
		var carry := range(wool.skin.get_bind_count()).map(func(b): return bones.get_bone_global_pose(bones.find_bone(wool.skin.get_bind_name(b)))*wool.skin.get_bind_pose(b))
		var low := INF
		var high := -INF
		var wide := 0.0
		for v in range(0,places.size(),3):
			var at := Vector3.ZERO
			for k in each:
				var share: float = arrays[Mesh.ARRAY_WEIGHTS][v*each+k]
				if share>0:
					at += carry[arrays[Mesh.ARRAY_BONES][v*each+k]]*places[v]*share
			now.append(at)
			low = minf(low,at.y)
			high = maxf(high,at.y)
			wide = maxf(wide,Vector2(at.x-seat.x,at.z-seat.z).length())
		var crown: float = bones.get_bone_global_pose(bones.find_bone("Head")).origin.y
		check(low>-.08 and low<.06 and high>crown+.18 and high<crown+.40 and wide<1.15,"the blankets lie where he sits (%.2f to %.2f, %.2f wide)" % [low,high,wide])
		if before:
			var most := 0.0
			for v in now.size():
				most = maxf(most,now[v].distance_to(before[v]))
			check(most<.2,"and stay there (%.2f)" % most)
		before = now
		for i in 95:
			actor.pose(Vector2.ZERO,1/60.0,state,false)
	actor.free()

# Every hat goes over every skull, and over the hair drawn in beneath it.
# A Minou's ears come out through holes as wide as they are, and the rest of the hat is whole.
func holes(body: String,face: int,skull: Array):
	var bones := Skeleton3D.new()
	var head := MeshInstance3D.new()
	head.name = "Face"
	var source: Node3D = load(Guise.Face.FACES+"%s_%d.glb" % [body,face]).instantiate()
	var from: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	head.mesh = from.mesh
	head.skin = from.skin
	source.free()
	bones.add_child(head)
	for hat in ["straw","cap","felt","helm"]:
		var made: ArrayMesh = Headgear.made(skull,hat,[],Headgear.FIT.fen)
		var picture: Image = Headgear.holed(bones,skull,made,Headgear.HATS[hat]).get_shader_parameter("holes").get_image()
		var open := [0,0]
		for y in picture.get_height():
			for x in picture.get_width():
				# ROOM in painted_wear_ears.gdshader: what is cut away.
				if picture.get_pixel(x,y).r<.5+.5*.004/Headgear.FAR:
					open[x*2/picture.get_width()] += 1
		check(open.all(func(n): return n>8 and n<picture.get_width()*picture.get_height()*.1),"%s %d has an ear out of each side of the %s (%s)" % [body,face,hat,open])
	bones.free()

# A band lies against the forehead, and none of the head comes through it.
func band(body: String,face: int,skull: Array):
	var bones := Skeleton3D.new()
	bones.add_bone("Head")
	var head := MeshInstance3D.new()
	head.name = "Face"
	var source: Node3D = load(Guise.Face.FACES+"%s_%d.glb" % [body,face]).instantiate()
	var from: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
	head.mesh = from.mesh
	head.skin = from.skin
	for i in head.skin.get_bind_count():
		if head.skin.get_bind_name(i)=="Head":
			bones.set_bone_rest(0,head.skin.get_bind_pose(i).affine_inverse())
	source.free()
	bones.add_child(head)
	var fit: Array = Headgear.BAND_FIT.get(body.get_slice("_",0),[1.0,.0,.0])
	var hat: Dictionary = Headgear.HATS.circlet
	var level: Transform3D = Headgear.leaning(skull,hat,fit).affine_inverse()
	var made: ArrayMesh = Headgear.turned(skull,hat,[],fit,Headgear.girth(bones,skull,hat,fit))
	var points: PackedVector3Array = level*made.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var across: int = hat.sides+1
	var gap := 0.0
	var through := 0.0
	# The leather, from a little left of the middle of the forehead to a little right of it.
	for row in range(3,hat.rings.size()-3):
		var line := PackedVector2Array()
		for p in Headgear.cut(head,bones,level,points[row*across].y,Vector2(skull[0],skull[2]),.03):
			if p.y<0.0:
				line.append(p)
		var front := line[0]
		for p in line:
			if p.y<front.y:
				front = p
		var leather := INF
		for s in range(hat.sides/2-4,hat.sides/2+5):
			leather = minf(leather,points[row*across+s].z-skull[2])
		gap = maxf(gap,front.y-leather)
		through = maxf(through,leather-front.y)
	check(gap<.007 and through<.001,"%s %d has a band against the forehead (%.1f mm off it, %.1f through)" % [body,face,gap*1000,through*1000])
	bones.free()

func hats():
	child()
	child_sits()
	blankets()
	for body in Guise.LISTS.faces:
		if Guise.people(body)=="thoom":
			check(Headgear.skull(body,1).is_empty(),"a Frosk has eyes where a hat would go")
			continue
		for face in range(1,Guise.LISTS.faces[body].size()+1):
			var skull: Array = Headgear.skull(body,face)
			var source: Node3D = load(Guise.Face.FACES+"%s_%d.glb" % [body,face]).instantiate()
			var head: MeshInstance3D = source.find_children("*","MeshInstance3D",true,false)[0]
			var arrays := head.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var each: int = arrays[Mesh.ARRAY_BONES].size()/points.size()
			var ears := range(head.skin.get_bind_count()).filter(func(i): return head.skin.get_bind_name(i).begins_with("Ear"))
			var out := 0.0
			for i in points.size():
				var p := points[i]
				# A Minou's ears stand up through the crown. An Alder's go through the brim, below this.
				if p.y<=skull[1]-.06 or range(each).any(func(k): return arrays[Mesh.ARRAY_WEIGHTS][i*each+k]>.01 and arrays[Mesh.ARRAY_BONES][i*each+k] in ears):
					continue
				out = maxf(out,Vector2((p.x-skull[0])/(skull[3]+Headgear.ROOM),(p.z-skull[2])/(skull[4]+Headgear.ROOM)).length())
				out = maxf(out,1.0+(p.y-skull[1]-Headgear.ROOM)*10.0 if p.y>skull[1]+Headgear.ROOM else 0.0)
			check(out<=1.0,"%s %d fits into a hat (%.2f)" % [body,face,out])
			source.free()
			band(body,face,skull)
			if Guise.people(body)=="fen":
				holes(body,face,skull)
			for hat in Headgear.HATS:
				var made: ArrayMesh = Headgear.made(skull,hat,["8a7a60","7a2f26"])
				check(made.get_surface_count()==1 and made.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3<900,"%s, %s is small" % [body,hat])

