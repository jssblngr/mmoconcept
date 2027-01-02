# Travellers in colours of their own (0.60): what each people may choose, that
# nothing else gets through from a client or a file, what is saved and sent,
# and the barber's mirror. Headless, with its own XDG_DATA_HOME.
extends SceneTree

const Guise = preload("res://guise.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Protocol = preload("res://protocol.gd")
const Traveler = preload("res://traveler.gd")
const Painted = preload("res://painted.gd")
const Mirror = preload("res://voyage/mirror.gd")
const Archive = preload("res://archive.gd")
const World = preload("res://world.gd")
var failures := 0
var checks := 0

# A colour a shader was given, which it gets as plain numbers (tone.gd).
static func hue(paint: ShaderMaterial,what: String) -> Color:
	var v = paint.get_shader_parameter(what)
	return Color(v.x,v.y,v.z,v.w if v is Vector4 else 1.0)

func check(ok: bool,label: String):
	checks += 1
	if not ok:
		failures += 1
		print("FAILED: ",label)

func _init():
	run()

func run():
	await process_frame
	var bodies: Array = Wardrobe.BODIES.filter(func(b): return Wardrobe.chosen(b))
	lists(bodies)
	sense(bodies)
	saved()
	sent()
	landed()
	await worn(bodies)
	await combed(bodies)
	await faced()
	await bearded()
	await adorned()
	await mirrored(bodies)
	print("Guise: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func lists(bodies: Array):
	for body in bodies:
		check(Guise.painted().has(body),body+" has been measured")
		check(ResourceLoader.exists(Guise.FOLDER+body+"_look.png"),body+" has a look")
		var fields := Guise.choices(body)
		check(Guise.SKIN in fields and Guise.EYES in fields,body+" has skin and eyes to choose")
		for field in range(Guise.FIELDS.size()):
			var offers := Guise.offers(body,field)
			check(Guise.plain(body)[field] in offers and (field==Guise.FACE or offers[0]==0) and offers.size()==offers.reduce(func(seen,v): return seen if v in seen else seen+[v],[]).size(),"%s: as they come, and no %s twice" % [body,Guise.FIELDS[field]])
			for value in offers:
				if field in [Guise.FACE,Guise.HAIR,Guise.BEARD,Guise.ORNAMENT]:
					# Shown by its likeness (faced, combed, bearded, adorned).
					check(Guise.named(body,field,value)!="","%s %s %d has a name" % [body,Guise.FIELDS[field],value])
				elif field in fields:
					check(Guise.named(body,field,value)!="" and not Guise.swatch(body,field,value,Guise.PLAIN).is_empty() if not Guise.list_of(body,field).ends_with("patterns") else true,"%s %s %d can be shown" % [body,Guise.FIELDS[field],value])
				if field==Guise.PATTERN and value>0:
					check(ResourceLoader.exists(Guise.FOLDER+body+"_"+Guise.entry(body,field,value)[1]+".jpg"),"%s has its %s" % [body,Guise.named(body,field,value)])
	# What the creator asked for.
	check(Guise.offers("fen_f",Guise.PATTERN).size()>=8 and Guise.offers("fen_m",Guise.SKIN).size()>=15,"Fen: many coats and patterns")
	check(Guise.offers("thoom_m",Guise.PATTERN).size()>=8 and Guise.offers("thoom_f",Guise.TONE).size()>=8,"Frosk: markings, and a crown where there is one")
	check(Guise.offers("dwarf_m",Guise.BEARD_TONE).size()>=12 and Guise.offers("human_m",Guise.BEARD_TONE).size()>=12 and Guise.offers("human_f",Guise.BEARD_TONE)==[0],"a beard's colour, for those with a beard")
	check(bodies.all(func(b): return Guise.offers(b,Guise.HAIR).size()>=(1 if b.begins_with("fen") or b=="thoom_m" else 5)),"hair for everybody but Fen, and crowns for the Frosk women alone")
	check(not Guise.HAIR in Guise.choices("thoom_m",Guise.plain("thoom_m")) and not Guise.TONE in Guise.choices("thoom_m",Guise.plain("thoom_m")),"a Frosk man has no crown to choose")
	for style in [30]+Guise.Hair.CRESTS:
		check(Guise.tidy("thoom_m",[1,0,style,0,0,0,0,0,0,0])[Guise.HAIR]==0 and Guise.tidy("thoom_f",[1,0,style,0,0,0,0,0,0,0])[Guise.HAIR]==style,"crown %d is for women" % style)
	# The creator, 24 December: "remove the painted ones from the character creator".
	for body in bodies:
		check(Guise.offers(body,Guise.FACE)==range(1,9) and Guise.tidy(body,Guise.PLAIN)==Guise.plain(body) and Guise.tidy(body,null)==Guise.plain(body),body+": the painted head is set aside")
		check(Guise.plain(body)[Guise.FACE]==(4 if body=="human_m" else 1) and Guise.plain(body).slice(1)==Guise.PLAIN.slice(1),body+": the person of the painting, made again")
	check(Guise.offers("thoom_f",Guise.FACE).all(func(face): return (Guise.TONE in Guise.choices("thoom_f",[face,0,0,0,0,0,0,0,0,0]))==(face in [3,4,7,8])),"four come with a crown")
	# Beards: eight for the men of five peoples, and more that only Dwarves may have.
	for body in bodies:
		var men: bool = body in ["human_m","elf_m","halfling_m","zo_m","dwarf_m"]
		check(Guise.offers(body,Guise.BEARD).size()==(16 if body=="dwarf_m" else 10 if men else 1),"%s: %d beards" % [body,Guise.offers(body,Guise.BEARD).size()])
		check(not Guise.BEARD in Guise.choices(body,Guise.PLAIN) and (Guise.BEARD_TONE in Guise.choices(body,Guise.PLAIN))==(body=="dwarf_m"),body+": no beard for the painted face, but the Dwarf's own can be dyed")
	for style in range(9,15):
		check(["human_m","elf_m","halfling_m","zo_m"].all(func(b): return Guise.tidy(b,[1,0,0,0,style,0,0,0,0,0])[Guise.BEARD]==0) and Guise.tidy("dwarf_m",[1,0,0,0,style,0,0,0,0,0])[Guise.BEARD]==style,"beard %d is for Dwarves alone" % style)
	check(Guise.BEARD_TONE in Guise.choices("human_m",[1,0,0,0,7,0,0,0,0,0]) and not Guise.BEARD_TONE in Guise.choices("human_m",[1,0,0,0,1,0,0,0,0,0]),"no colour for a beard shaved off")
	check(Guise.BEARD_TONE in Guise.choices("dwarf_m",[1,0,0,0,0,0,0,0,0,0]) and not Guise.BEARD_TONE in Guise.choices("dwarf_m",[1,0,0,0,1,0,0,0,0,0]),"a Dwarf comes with a beard")
	# Everything a face arrives with is something that body may have, and it is there.
	for body in Guise.LISTS.faces:
		for face in range(1,Guise.LISTS.faces[body].size()+1):
			var known: Dictionary = Guise.Face.known(body,face)
			check([".glb","_color.jpg","_relief.jpg","_look.png"].all(func(part): return ResourceLoader.exists(Guise.Face.FACES+"%s_%d" % [body,face]+part)),"%s %d has a head and its pictures" % [body,face])
			check(not Guise.Face.NECKS.has(body) or ResourceLoader.exists(Guise.Face.FACES+"%s_%d_neck_color.jpg" % [body,face]),"%s %d has a picture with the new neck" % [body,face])
			var style := int(known.get("style",known.get("comes",{}).get("hair",0)))
			# Its own, or one that only this body's faces come with (fitting).
			check(style==0 or (Guise.Hair.fitting(body,style)==style and (style==Guise.Hair.NO_CREST or ResourceLoader.exists(Guise.Hair.PIECES+"%s_%d.glb" % [body,style]))),"%s %d arrives with hair its people have" % [body,face])
	for body in Guise.Beard.COMES:
		check(Guise.Beard.COMES[body].size()==Guise.LISTS.faces[body].size() and Guise.Beard.COMES[body].all(func(n): return n in Guise.Beard.styles(body)),body+": each face has a beard it comes with")
	check(Guise.TONE in Guise.choices("thoom_f",[1,0,32,0,0,0,0,0,0,0]) and not Guise.TONE in Guise.choices("thoom_f",[3,0,30,0,0,0,0,0,0,0]) and not Guise.TONE in Guise.choices("thoom_f",Guise.plain("thoom_f")),"a crown has a colour, and not on her without")
	check(Guise.choices("cloaked").is_empty() and Guise.choices("gamemaster").is_empty(),"nobody under a hood has a choice")

func sense(bodies: Array):
	for wrong in [null,"",{},[],[1],[0,1,0,0,0,0,0,0],[0,1,0,0,0,0,0,0,0,0,0],["a","b","c","d","e","f","g","h","i","j"],
			[0,-1,0,0,0,0,0,0,0,0],[0,999,0,0,0,0,0,0,0,0],[0,1.5,0,0,0,0,0,0,0,0],[0,0,0,0,99,0,0,0,0,0],[0,0,0,0,0,99,0,0,0,0],[0,NAN,0,0,0,0,0,0,0,0],[0,INF,0,0,0,0,0,0,0,0],[0,[1],0,0,0,0,0,0,0],[9,0,2,0,99,0,0,0,0,0],[0,0,32,0,0,0,0,0,0,0]]:
		check(Guise.tidy("human_m",wrong)==Guise.plain("human_m"),"not a guise: %s" % [wrong])
	for body in Guise.LISTS.faces:
		var many: int = Guise.LISTS.faces[body].size()
		check(Guise.tidy(body,[many,0,0,0,0,0,0,0,0,0])[Guise.FACE]==many and Guise.tidy(body,[many+1,0,0,0,0,0,0,0,0,0])==Guise.plain(body),body+" has a face %d and none after it" % many)
	check(Guise.tidy("human_m",[0,3.0,0,5.0,0,2.0,4.0,2.0,3.0,0])==[4,3,0,5,0,2,0,2,0,0],"a human has no pattern or markings")
	check(Guise.tidy("human_f",[0,3,12,5,0,0,0,2,0])==[1,3,12,5,0,0,0,2,0,0],"a look from before there was anything to wear in the hair")
	check(Guise.tidy("human_m",[0,3,0,5,0,0,0,2,0,1])[Guise.ORNAMENT]==0 and Guise.offers("human_m",Guise.ORNAMENT)==[0],"and none for somebody it was not made to fit")
	check(Guise.tidy("fen_f",[0,3,0,5,0,2,4,2,3,0])==[1,3,0,0,0,0,4,0,3,0],"a Fen has no hair, and eyes of their own")
	check(Guise.carry("human_f","dwarf_m",[2,3,0,5,0,0,0,2,0,0])==[1,3,0,5,0,0,0,2,0,0],"skin and hair go with somebody who thinks again")
	check(Guise.carry("human_f","dwarf_f",[2,3,12,5,0,0,0,2,0,0])==[1,3,12,5,0,0,0,2,0,0],"and a hairstyle, where it is worn")
	check(Guise.carry("human_f","dwarf_m",[0,3,12,5,0,0,0,2,0,0])[Guise.HAIR]==0 and Guise.carry("human_f","thoom_f",[0,0,7,5,0,0,0,0,0,0])==Guise.plain("thoom_f"),"and not where it is not")
	check(Guise.carry("human_f","fen_f",[2,3,0,5,0,0,0,4,0,0])==[1,0,0,0,0,0,0,4,0,0],"but a skin is not a coat")
	check(Guise.carry("","elf_f",Guise.PLAIN)==Guise.plain("elf_f") and Guise.carry("elf_f","",Guise.plain("elf_f"))==Guise.PLAIN,"from nobody, and back to it")
	check(Guise.carry("dwarf_m","human_m",[1,3,0,5,12,2,0,2,0,0])==[4,3,0,5,0,2,0,2,0,0] and Guise.carry("human_m","human_f",[1,0,0,0,7,2,0,0,0,0])==Guise.plain("human_f"),"a beard stays with those who can grow it")
	var dice := RandomNumberGenerator.new()
	dice.seed = 59
	for body in bodies:
		var met := {}
		for i in 60:
			var guise := Guise.chance(body,dice)
			check(Guise.tidy(body,guise)==guise,"a surprise anybody could have chosen")
			met[guise] = true
		check(met.size()>50,body+" is surprising")
		var styles := {}
		for guise in met:
			styles[guise[Guise.HAIR]] = true
		check(styles.size()>=mini(4,Guise.offers(body,Guise.HAIR).size()),body+": hair and all")
		if Guise.offers(body,Guise.BEARD).size()>1:
			var chins := met.keys().filter(func(guise): return guise[Guise.FACE]>0).map(func(guise): return Guise.Beard.grown(Guise.Beard.worn(body,guise[Guise.FACE],guise[Guise.BEARD])))
			check(true in chins and false in chins,body+": some with a beard and some without")

func saved():
	var b = Wardrobe.new()
	b.bind(preload("res://encounter.gd").new(preload("res://motion.gd").new(),false))
	b.restore("user://guise.json")
	b.body = "fen_m"
	b.guise = [2,9,0,0,0,0,3,11,0,0]
	check(b.save(),"written")
	var combed = Wardrobe.new()
	combed.body = "dwarf_m"
	combed.guise = [3,4,17,7,0,9,0,6,0,0]
	var kept = Wardrobe.new()
	kept.restore_record(JSON.parse_string(JSON.stringify(combed.record())))
	check(kept.guise==combed.guise,"a hairstyle is kept in a save")
	var copy = Wardrobe.new()
	var text := JSON.stringify(b.record())
	var record: Dictionary = JSON.parse_string(text)
	check(Archive.new().valid(record,Wardrobe.ITEMS,Wardrobe.LESSONS),"a valid save")
	copy.restore_record(record)
	check(copy.guise==b.guise,"kept in a save")
	var older: Dictionary = JSON.parse_string(text)
	older.erase("guise")
	older.version = 15.0
	preload("res://tests/places.gd").before_neck(older)
	check(Archive.new().valid(older,Wardrobe.ITEMS,Wardrobe.LESSONS),"a save from 0.58 is still good")
	copy.restore_record(older)
	check(copy.guise==Guise.plain("fen_m"),"somebody from before has a new face")
	older = JSON.parse_string(text)
	older.guise = [0,9,0,0,0,0,3,11,0,0]
	copy = Wardrobe.new()
	copy.restore_record(older)
	check(copy.guise==[1,9,0,0,0,0,3,11,0,0],"and somebody saved with a painted one, who keeps the rest")
	for spoilt in [[1,2],["x"],[0,900,0,0,0,0,0,0,0,0]]:
		var bad: Dictionary = JSON.parse_string(text)
		bad.guise = spoilt
		check(Archive.new().valid(bad,Wardrobe.ITEMS,Wardrobe.LESSONS),"a spoilt guise spoils no save")
		copy = Wardrobe.new()
		copy.restore_record(bad)
		check(copy.body=="fen_m" and copy.guise==Guise.plain("fen_m"),"a spoilt guise loses nobody")
	# A hood hides it and gives it back.
	b.cloak(true)
	check(b.shown_guise()==Guise.PLAIN and b.view().guise==Guise.PLAIN,"nothing shows under a hood")
	copy = Wardrobe.new()
	copy.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	check(copy.guise==[2,9,0,0,0,0,3,11,0,0] and copy.under=="fen_m","it is kept through one")
	copy.cloak(false)
	check(copy.shown_guise()==[2,9,0,0,0,0,3,11,0,0],"and is there after")
	# The bookmark aboard.
	var at := Wardrobe.embark()
	check(Wardrobe.passage({"stage":4,"sex":"f","people":"fen","rats":1}).guise==Guise.plain("fen_f"),"a bookmark from 0.58")
	at.merge({"stage":4,"sex":"f","people":"fen","guise":[3,2,0,0,0,0,1,0,0,0]},true)
	check(Wardrobe.passage(JSON.parse_string(JSON.stringify(at)))==at,"a bookmark in colour")
	at.guise = [3,200,0,3,0,0,1,0,0,0]
	check(Wardrobe.passage(at).guise==[3,0,0,0,0,0,1,0,0,0],"with only what a Fen could have")

func sent():
	# What a client says, through the same gate the server reads it by.
	var mine := [0,9,0,0,0,0,3,11,2,0]
	for say in [["land","fen_f",Guise.spell(mine)],["passage",3,"f","fen",0,Guise.spell(mine)]]:
		var heard: Array = Protocol.read_json(Protocol.json_bytes(say))
		check(not heard.is_empty() and Guise.read(heard[-1])==mine,"heard as said: %s" % [say])
	for wrong in ["","0","0 9 0 0 0 0 3 11 2","0 9 0 0 0 0 3 11 2 0 1","0 9 0 0 0 0 3 11 2 x","0 9 0 0  0 0 3 11 2","0,9,0,0,0,0,3,11,2,0","1.5 0 0 0 0 0 0 0 0 0","9".repeat(200)]:
		check(Guise.read(wrong)==Guise.PLAIN,"not a guise: "+wrong.left(30))
	for wrong in ["0 -9 0 0 0 0 0 0 0 0","0 99999999999999999999999 0 0 0 0 0 0 0 0"]:
		check(Guise.tidy("fen_f",Guise.read(wrong))==Guise.plain("fen_f"),"nor one a Fen could have: "+wrong)
	var row := [Vector2(1,2),Vector2.ZERO,Vector2(0,1),100.0,100.0,0.0,Vector2(0,1),0.0,false,"","",0,-1,false,100.0,"Traveller",false,100.0,false,0.0,0.0,"flax","slate","hide",false,"fen_f",0,"","",false,-1.0,0,[],false,Guise.PLAIN]
	var sizes := []
	row[25] = "zo_f"
	row[34] = [2,6,20,18,0,0,0,4,0,0]
	var braided := StreamPeerBuffer.new()
	Protocol.put_row(braided,row,[])
	braided.seek(0)
	check(Protocol.get_row(braided,{})[34]==row[34],"a hairstyle is seen by others")
	row[25] = "fen_f"
	for guise in [Guise.PLAIN,[2,9,0,0,0,0,3,11,2,0]]:
		row[34] = guise
		var s := StreamPeerBuffer.new()
		Protocol.put_row(s,row,[])
		sizes.append(s.get_size())
		s.seek(0)
		var back: Array = Protocol.get_row(s,{})
		check(back[34]==guise and back[25]=="fen_f" and s.get_position()==s.get_size(),"seen by others as chosen: %s" % [guise])
	check(sizes[1]-sizes[0]==10,"ten bytes, and none for the plain: %s" % [sizes])
	row[34] = [255,255,255,255,255,255,255,255,255,255]
	var s := StreamPeerBuffer.new()
	Protocol.put_row(s,row,[])
	s.seek(0)
	check(Protocol.get_row(s,{})[34]==Guise.plain("fen_f"),"nonsense chooses nothing")

func landed():
	var place := "user://guise-test/"
	DirAccess.make_dir_recursive_absolute(place)
	var w = World.new(preload("res://motion.gd").new(),place)
	check(w.create("Asha","acct"),"somebody new")
	var g = w.passenger("Asha","acct")
	check(w.sail_on(g,Wardrobe.passage({"stage":7,"sex":"f","people":"thoom","rats":5,"guise":[0,2,0,1,0,0,8,18,0,0]})),"a bookmark")
	check(w.passenger("Asha","acct").book.voyage.guise==[1,2,0,1,0,0,8,18,0,0],"which remembers")
	check(w.land(g,"thoom_f",[0,2,0,1,9,0,8,18,250.0,0]),"ashore")
	check(w.join("Asha",2,"acct")=="","into the world")
	check(w.snapshot()[1].Asha[34]==[1,2,0,1,0,0,8,18,0,0],"for everyone to see")
	var book = w.people.Asha.book
	check( book.body=="thoom_f" and book.guise==[1,2,0,1,0,0,8,18,0,0],"as themselves, and nothing more: %s" % [book.guise])
	check(book.sail_again() and book.voyage.guise==book.guise,"and still themselves if they sail again")

func bones_face(actor: Node3D) -> Node:
	return actor.skeleton.get_node_or_null("Face")

func worn(bodies: Array):
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	for body in bodies:
		actor.set_body(body)
		var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
		# No guise at all is a resident or a shipmate, who are still painted. A traveller always has one.
		var frosk: bool = Guise.people(body)=="thoom"
		check((bones_face(actor)!=null)==frosk and (frosk or outfit.material_override==null) and actor.guise.is_empty(),body+" is as painted until told, or has a new head if there is no other")
		var guise := Guise.plain(body)
		for field in Guise.choices(body):
			guise[field] = Guise.offers(body,field)[-1]
		if guise[Guise.HAIR]==Guise.Hair.SCARF:          # Its colour is the cloth's: see combed() for that.
			guise[Guise.HAIR] = Guise.offers(body,Guise.HAIR)[-2]
		actor.set_guise(guise)
		var coat := func(): return outfit.material_override if outfit.material_override else outfit.get_surface_override_material(0)
		check(coat.call()==Guise.material(body,guise) and coat.call() is ShaderMaterial,body+" in colour")
		if guise[Guise.TONE]>0 and not frosk:
			# Dye goes on painted hair, never on the cloth it hid from a new face.
			var dyed := func(face): return Guise.material(body,[face]+guise.slice(1)).get_shader_parameter("own_hair")==true
			check(dyed.call(0) and not dyed.call(1),body+": dye stays off the clothes")
		actor.dress("ember","","rust")
		check(coat.call() is ShaderMaterial,body+" keeps it through a change of clothes")
		actor.set_guise(Guise.PLAIN)
		check(bones_face(actor)!=null and outfit.material_override==Guise.material(body,Guise.plain(body)),body+" and back, never to the painted head")
	actor.set_body("fen_m")
	actor.set_guise([0,2,0,0,0,0,0,6,0,0])
	check(actor.skeleton.get_node("Fen_Eye0").material_override!=null,"glass eyes too")
	actor.set_body("human_m")
	check(actor.guise.is_empty(),"somebody else starts again")
	# The size of a head (creator, 24 December), through a step of the clips.
	for want in [["thoom_m",.86],["fen_m",1.22],["fen_f",1.22],["thoom_f",1.0],["elf_m",1.0]]:
		actor.set_body(want[0])
		actor.pose(Vector2(.1,0),.05,preload("res://player.gd").new())
		var bones := actor.skeleton
		check(is_equal_approx(bones.get_bone_pose_scale(bones.find_bone("Head")).x,want[1]),"%s, head at %s" % want)
	actor.queue_free()
	await process_frame

# Hairstyles and crests (game/hair.gd) on the face each body starts with: each goes on, in its
# colour, and comes off again.
func combed(bodies: Array):
	var Hair = Guise.Hair
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	for body in bodies:
		var offers := Guise.offers(body,Guise.HAIR)
		if offers.size()<2:
			continue
		var strip: Texture2D = load(Hair.PIECES+body+"_styles.jpg")
		check(strip.get_width()==strip.get_height()*offers.size(),body+" has a likeness for each style")
		if Guise.people(body)=="thoom":
			crowns(actor,body,offers)
			continue
		actor.set_body(body)
		var bones: Skeleton3D = actor.skeleton
		var outfit: MeshInstance3D = bones.get_node("Outfit")
		var before := [outfit.mesh,outfit.skin,outfit.get_surface_override_material(0),outfit.material_override]
		var natural: Color = Guise.Face.tint(body,Guise.plain(body)[Guise.FACE],null)
		for style in offers.slice(1):
			var guise := Guise.plain(body)
			guise[Guise.HAIR] = style
			actor.set_guise(guise)
			var hair: MeshInstance3D = bones.get_node_or_null("Hair")
			check((hair==null)==(style==Hair.NO_CREST) and bones.find_children("Hair*","MeshInstance3D",true,false).size()==(0 if hair==null else 1),"%s %d is worn, and only that" % [body,style])
			if hair:
				check(hue(hair.get_surface_override_material(0),"tint")==natural,"%s %d in their own colour" % [body,style])
			guise[Guise.TONE] = Guise.offers(body,Guise.TONE)[-1]
			guise[Guise.SKIN] = Guise.offers(body,Guise.SKIN)[2]
			actor.set_guise(guise)
			if hair:
				# A headscarf takes the colour itself, and the hair beside it stays as it was.
				var chosen_ink := Color(Guise.entry(body,Guise.TONE,guise[Guise.TONE])[1])
				var worn_ink: Color = hue(hair.get_surface_override_material(0),"tint")
				var cloth = hue(hair.get_surface_override_material(0),"dye")
				check(bones.get_node("Hair")==hair and worn_ink==(natural if style==Hair.SCARF else chosen_ink) and (cloth==chosen_ink if style==Hair.SCARF else cloth.is_equal_approx(Hair.MADDER)),"%s %d in another" % [body,style])
				check((Guise.title(body,Guise.TONE,guise)=="Scarf colour")==(style==Hair.SCARF),"%s %d: the mirror says what it colours" % [body,style])
			check(bones_face(actor)!=null and outfit.mesh.get_surface_count()==1,"%s %d: no painted scalp" % [body,style])
		# A raised hood hides it, a Zo or a Thoom has none, and somebody next to them keeps their own colour.
		var chosen := Guise.plain(body)
		chosen[Guise.HAIR] = offers[1] if offers[1]!=Hair.NO_CREST else offers[2]
		actor.raise_hood(true)
		actor.set_guise(chosen)
		check((bones.get_node("Hair").get_blend_shape_value(0)==1.)==Painted.has_hood(body),body+": a style put on under a hood stays under it")
		actor.raise_hood(false)
		check(bones.get_node("Hair").get_blend_shape_value(0)==0.,body+": and is out again")
		var other := Traveler.new()
		root.add_child(other)
		other.dress("","","flax")
		other.set_body(body)
		other.set_guise(chosen)
		chosen[Guise.TONE] = Guise.offers(body,Guise.TONE)[-1]
		other.set_guise(chosen)
		check(hue(bones.get_node("Hair").get_surface_override_material(0),"tint")==natural,body+": dyeing one leaves the other")
		other.queue_free()
		for i in 20:
			actor.pose(Vector2(.0,.09),1/60.,preload("res://player.gd").new())
		check(bones.get_node("Hair").has_meta("motion"),body+": it moves as they do")
		actor.set_guise([])
		check([outfit.mesh,outfit.skin,outfit.get_surface_override_material(0),outfit.material_override]==before and bones.get_node_or_null("Hair")==null,body+": and nothing is left of it on a resident")
		# Two with the same new face and hair, one of them dyed.
		if Guise.offers(body,Guise.FACE).size()>1:
			var pair := []
			var last: int = Guise.offers(body,Guise.HAIR).filter(func(one): return one!=Hair.SCARF)[-1]
			for i in 2:
				pair.append(Traveler.new())
				root.add_child(pair[i])
				pair[i].dress("","","flax")
				pair[i].set_body(body)
				pair[i].set_guise([1,0,last,0,0,0,0,0,0])
			var tints := func(): return pair.map(func(who): return hue(who.skeleton.get_node("Hair").get_surface_override_material(0),"tint"))
			var both: Array = tints.call()
			pair[1].set_guise([1,0,last,Guise.offers(body,Guise.TONE)[-1],0,0,0,0,0])
			var then: Array = tints.call()
			check(both[0]==both[1] and then[0]==both[0] and then[1]!=both[1],body+": dyeing one new face leaves the other")
			for who in pair:
				who.queue_free()
		# A new face has a skull of its own, whichever way round they are chosen.
		if Guise.offers(body,Guise.FACE).size()>1:
			var own: int = Guise.offers(body,Guise.HAIR)[-1]          # one this body has: not everybody has the tied tail
			for order in [[[],[1,0,own,0,0,0,0,0,0,0]],[[1,0,0,0,0,0,0,0,0,0],[1,0,own,0,0,0,0,0,0,0]]]:
				for guise in order:
					actor.set_guise(guise)
				check(bones.get_node_or_null("Face")!=null and outfit.mesh.get_surface_count()==1,body+": no painted scalp under a new face")
				actor.set_guise([])
				check(outfit.mesh==before[0] and outfit.skin==before[1],body+": and just as painted")
	actor.queue_free()
	await process_frame

# The Frosk women's crowns: every one on every head, in the hide's colour or another.
func crowns(actor: Node3D,body: String,offers: Array):
	actor.set_body(body)
	var bones: Skeleton3D = actor.skeleton
	for face in Guise.offers(body,Guise.FACE):
		var comes := int(Guise.Face.known(body,face).get("comes",{}).get("hair",0))
		for style in offers:
			var guise := Guise.PLAIN.duplicate()
			guise[Guise.FACE] = face
			guise[Guise.HAIR] = style
			var wants: int = style if style else comes
			var name := "%s_%d, crown %d" % [body,face,style]
			var tint := func(): return hue(bones.get_node("Hair").get_surface_override_material(0),"tint")
			actor.set_guise(guise)
			check(heads_of_hair(bones)==int(wants>0 and wants!=Guise.Hair.NO_CREST),name+" is worn, or none")
			if heads_of_hair(bones)==0:
				continue
			check(tint.call()==Color(Guise.entry(body,Guise.SKIN,Guise.full(body,guise)[Guise.SKIN])[2]) and tint.call()==Guise.swatch(body,Guise.TONE,0,guise)[0],name+" goes with the hide, and the mirror says so")
			guise[Guise.SKIN] = 5
			actor.set_guise(guise)
			check(tint.call()==Color(Guise.entry(body,Guise.SKIN,5)[2]),name+" goes with another hide")
			guise[Guise.TONE] = 9
			actor.set_guise(guise)
			check(tint.call()==Color(Guise.entry(body,Guise.TONE,9)[1]),name+" in a colour of its own")

# What women wear in their hair (game/ornament.gd): every one that goes with a style is
# there and whole, light enough, and held by bones they have. What doesn't go is offered
# by nobody: the mirror and the gate give the same answer.
func adorned():
	var Ornament = Guise.Ornament
	var Hair = Guise.Hair
	check(Guise.LISTS.ornaments.size()==Ornament.HANGS.size(),"every ornament has a place to hang")
	check(Guise.LISTS.adorned.keys().all(func(b): return b.ends_with("_f") and not Guise.kind_of(b)),"for the women with hair")
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	var most := 0
	for body in Guise.LISTS.adorned:
		var all: Array = Guise.LISTS.adorned[body]
		check(all.size()==8,body+" has eight to choose from")
		var strip: Texture2D = load(Ornament.FOLDER+body+".jpg")
		check(strip.get_width()==strip.get_height()*(all.size()+1),body+" has a likeness for each ornament")
		check(Hair.styles(body).size()==20,body+" has nineteen hairstyles")
		actor.set_body(body)
		var bones: Skeleton3D = actor.skeleton
		var coat: Material = null
		for style in Hair.styles(body).slice(1):
			var takes := all.filter(func(n): return Ornament.goes(body,style,n))
			check(takes.size()>=2,"%s %d takes something" % [body,style])
			for ornament in all:
				var name := "%s %d, %s" % [body,style,Guise.LISTS.ornaments[ornament-1][0]]
				var goes: bool = ornament in takes
				for face in [1,3]:
					var guise := [face,0,style,0,0,0,0,0,0,ornament]
					check((ornament in Guise.offers(body,Guise.ORNAMENT,guise))==goes and (Guise.tidy(body,guise)[Guise.ORNAMENT]==ornament)==goes,name+": the mirror and the gate agree")
					actor.set_guise(guise)
					var piece: MeshInstance3D = bones.get_node_or_null("Ornament")
					check((piece!=null)==goes and bones.find_children("Ornament*","",true,false).size()==int(goes),name+(" is worn" if goes else " is not"))
					if not piece:
						continue
					var arrays: Array = piece.mesh.surface_get_arrays(0)
					var n: int = arrays[Mesh.ARRAY_INDEX].size()/3
					most = maxi(most,n)
					check(n<=300 and piece.mesh.get_surface_count()==1,"%s: %d triangles" % [name,n])
					check(range(piece.skin.get_bind_count()).all(func(i): return bones.find_bone(piece.skin.get_bind_name(i))>=0),name+" is held by bones they have")
					var head: float = bones.get_bone_global_rest(bones.find_bone("Head")).origin.y
					var box := piece.mesh.get_aabb()
					check(box.position.is_finite() and box.position.y>head-.85 and box.end.y<head+.6 and box.size.x<.6,name+" hangs where they are")
					var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
					var held := true
					for i in range(0,weights.size(),4):
						held = held and absf(weights[i]+weights[i+1]+weights[i+2]+weights[i+3]-1.0)<.02
					check(held and Array(arrays[Mesh.ARRAY_VERTEX]).all(func(p): return p.is_finite()),name+" is held everywhere")
					# Everybody has a copy of the one there is, to swing by (hair.gd give).
					var paint: Material = piece.get_meta("of") if piece.get_surface_override_material(0)!=piece.get_meta("of") else null
					check(paint is ShaderMaterial and (coat==null or coat==paint),name+" shares one paint")
					coat = paint
		# As a new face comes, with nothing chosen but the ornament.
		for face in Guise.offers(body,Guise.FACE).slice(1):
			var guise := Guise.PLAIN.duplicate()
			guise[Guise.FACE] = face
			check(Guise.hair_on(body,guise)==int(Guise.Face.known(body,face).style) and Guise.offers(body,Guise.ORNAMENT,guise).size()>2,"%s %d can wear something in the hair she comes with" % [body,face])
		# On a new face the scarf's colour leaves her hair and brows alone, and goes when the scarf does.
		if Hair.SCARF in Hair.styles(body):
			actor.set_guise([1,0,Hair.SCARF,0,0,0,0,0,0,0])
			var own_paint: Material = bones.get_node("Face").material_override
			var own_ink: Color = hue(bones.get_node("Hair").get_surface_override_material(0),"tint")
			actor.set_guise([1,0,Hair.SCARF,15,0,0,0,0,0,0])
			var scarf: MeshInstance3D = bones.get_node("Hair")
			check(hue(scarf.get_surface_override_material(0),"dye")==Color(Guise.entry(body,Guise.TONE,15)[1]) and hue(scarf.get_surface_override_material(0),"tint")==own_ink and bones.get_node("Face").material_override==own_paint,body+": a dyed scarf over her own hair")
			actor.set_guise([1,0,Hair.SCARF,0,0,0,0,0,0,0])
			check(hue(bones.get_node("Hair").get_surface_override_material(0),"dye").is_equal_approx(Hair.MADDER) and Guise.swatch(body,Guise.TONE,0,[1,0,Hair.SCARF,0,0,0,0,0,0,0])==[Hair.MADDER],body+": and madder when nobody has dyed it")
		# Under a hood it goes, and comes back. It is no paint, and costs none.
		var own: int = Hair.styles(body).slice(1).filter(func(s): return Ornament.goes(body,s,1))[0]
		actor.set_guise([1,0,own,0,0,0,0,0,0,1])
		actor.raise_hood(true)
		check(bones.get_node("Ornament").visible!=Painted.has_hood(body),body+": away under a hood")
		actor.set_guise([1,0,own,0,0,0,0,0,0,3])
		check(bones.get_node("Ornament").visible!=Painted.has_hood(body),body+": and one put on under it stays under it")
		actor.raise_hood(false)
		check(bones.get_node("Ornament").visible,body+": and out again")
		# The same for anything else on the head, for those with no hood as well (face.gd tuck()).
		for one in Guise.offers(body,Guise.ORNAMENT,[1,0,own,0,0,0,0,0,0,0]):
			Guise.Face.tuck(bones,true)
			actor.set_guise([1,0,own,0,0,0,0,0,0,one])
			var worn: Node = bones.get_node_or_null("Ornament")
			check((worn==null)==(one==0) and (worn==null or not worn.visible) and bones.get_node("Hair").get_blend_shape_value(0)==1.,"%s: nothing of %s shows under a hat"%[body,Guise.named(body,Guise.ORNAMENT,one)])
			Guise.Face.tuck(bones,false)
			check(worn==null or worn.visible,"%s: and it is back when the hat is off"%body)
		actor.set_guise([1,0,own,0,0,0,0,0,0,3])
		check(Guise.material(body,[1,0,own,0,0,0,0,0,0,3])==Guise.material(body,[1,0,own,0,0,0,0,0,0,0]),body+": it is no paint")
		for i in 20:
			actor.pose(Vector2(.0,.09),1/60.,preload("res://player.gd").new())
		check(bones.get_node("Ornament").get_surface_override_material(0).get_shader_parameter("swing")==bones.get_node("Hair").get_surface_override_material(0).get_shader_parameter("swing"),body+": it swings with the hair")
		actor.set_guise(Guise.PLAIN)
		check(bones.get_node_or_null("Ornament")==null,body+": and nothing is left of it")
		check(Guise.carry(body,"human_m",[0,0,own,0,0,0,0,0,0,1])[Guise.ORNAMENT]==0,body+": and none for a man")
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var worn := 0
	for i in 300:
		var guise := Guise.chance(Guise.LISTS.adorned.keys()[i%5],dice)
		worn += int(guise[Guise.ORNAMENT]>0)
	check(worn>50 and worn<200,"surprises wear something now and then: %d of 300" % worn)
	print("Ornaments: at most %d triangles" % most)
	actor.queue_free()
	await process_frame

# Faces of their own (game/face.gd): every one there and whole, hung on the body
# and taken off again, with hands and hair to go with it.
func faced():
	var Face = Guise.Face
	check(Guise.LISTS.faces.values().all(func(names): return names.size()==8 and names.all(func(one): return names.count(one)==1)),"eight faces for everybody, and no two of one name")
	check(Guise.carry("human_m","human_f",[2,3,0,5,0,0,0,2,0,0])[Guise.FACE]==1,"a face stays with its body")
	check(Guise.offers("cloaked",Guise.FACE)==[0] and Guise.offers("gamemaster",Guise.FACE)==[0],"no faces where there are none")
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	for body in Guise.LISTS.faces:
		actor.set_body(body)
		var bones: Skeleton3D = actor.skeleton
		var outfit: MeshInstance3D = bones.get_node("Outfit")
		var whole: Mesh = bones.get_meta("painted_mesh",outfit.mesh)
		var all: int = whole.surface_get_array_index_len(0)/3
		check(load(Face.FACES+body+"_portraits.jpg").get_width()==load(Face.FACES+body+"_portraits.jpg").get_height()*Guise.offers(body,Guise.FACE).size(),body+" has a likeness for each face")
		for face in Guise.offers(body,Guise.FACE).filter(func(n): return n>0):
			var name := "%s_%d" % [body,face]
			var known: Dictionary = Face.known(body,face)
			var guise := Guise.PLAIN.duplicate()
			guise[Guise.FACE] = face
			if Guise.kind_of(body):
				beastly(actor,body,guise,whole)
				continue
			check(["skin","hair","eyes","hands"].all(func(part): return known.get(part) is Array and known[part].size()==3),name+" has been measured")
			var comes: int = known.get("style",0)
			check(known.has("locks") if comes==0 else Face.Hair.fitting(body,comes)==comes and Color.html_is_valid(known.tint),name+" comes with hair")
			actor.set_guise(guise)
			var head: MeshInstance3D = bones.get_node_or_null("Face")
			var locks: MeshInstance3D = bones.get_node_or_null("Hair" if comes else "FaceHair")
			check(head!=null and locks!=null and heads_of_hair(bones)==1,name+" is worn, with one head of hair")
			if not head:
				continue
			var count: int = head.mesh.surface_get_array_index_len(0)/3
			check(count>3000 and count<=4650 and head.mesh.get_surface_count()==1,"%s: %d triangles" % [name,count])
			var gone: int = all-outfit.mesh.surface_get_array_index_len(0)/3
			check(gone>800 and gone<all*.6,"%s: %d of %d triangles were the old head" % [name,gone,all])
			for piece in [head,locks]:
				for i in piece.skin.get_bind_count():
					var bone := bones.find_bone(piece.skin.get_bind_name(i))
					# Hair is moved to fit an even head that looks straight ahead: a little, and hardly stretched.
					var off: Transform3D = bones.get_bone_global_rest(bone)*piece.skin.get_bind_pose(i) if bone>=0 else Transform3D(Basis(),Vector3.ONE)
					var middle := bones.get_bone_global_rest(bones.find_bone("Head")).origin+Vector3(0,.09,0)
					check((off*middle-middle).length()<(.0005 if piece==head else .02) and absf(off.basis.determinant()-1.)<.05,"%s hangs true on %s" % [name,piece.skin.get_bind_name(i)])
			# Any hairstyle of this body goes on, over the head and not beside the other hair.
			for style in Face.Hair.styles(body).slice(1):
				Face.wear(bones,body,face,[null,null,null],style)
				check(heads_of_hair(bones)==1 and bones.get_node("Hair").get_meta("style")==style,"%s: hairstyle %d" % [name,style])
			Face.wear(bones,body,face,[null,null,null])
			locks = bones.get_node_or_null("Hair" if comes else "FaceHair")
			check(locks!=null and heads_of_hair(bones)==1,name+" has the hair they came with again")
			check((head.material_override is StandardMaterial3D)==(not known.has("stubble")) and outfit.material_override is ShaderMaterial,name+" as made, with hands to match")
			check(outfit.material_override.get_shader_parameter("skin").is_equal_approx(Face.colour(known.hands)),name+": the very colour")
			for field in Guise.choices(body):
				if field!=Guise.FACE:
					guise[field] = Guise.offers(body,field)[-1]
			actor.set_guise(guise)
			check(bones.get_node("Face")==head and head.material_override is ShaderMaterial,name+" in other colours")
			for other in [Guise.SKIN,Guise.EYES]:
				check(not Guise.swatch(body,other,0,guise).is_empty(),name+" can be shown as they came")
			var sheet: MeshInstance3D = bones.get_node_or_null("Mend")
			check((sheet!=null)==ResourceLoader.exists(Face.FACES+body+"_mend.glb") and (sheet==null or sheet.material_override==outfit.material_override),name+": a mended cloak, dyed with the rest")
			# Ears go flat under a hood, whichever comes first, and stand again. The Zo have none.
			actor.raise_hood(true)
			var hooded := 1.0 if Painted.has_hood(body) else 0.0
			var tucked: float = head.get_blend_shape_value(0) if head.get_blend_shape_count() else hooded
			actor.raise_hood(false)
			check(tucked==hooded and (head.get_blend_shape_count()==0 or head.get_blend_shape_value(0)==0.0),name+" fits under a hood")
		actor.set_guise([])
		check(Face.worn(bones)==1 if Guise.people(body)=="thoom" else outfit.mesh==whole and bones.get_node_or_null("Face")==null and outfit.material_override==null,body+": the head they started with again")
		# A resident who borrows the figure has the painted head and their own dye.
		var one := Guise.PLAIN.duplicate()
		one[Guise.FACE] = 1
		actor.set_guise(one)
		actor.set_body("human_f" if body!="human_f" else "human_m")
		check(actor.skeleton.get_node_or_null("Face")==null,"and nobody else gets a face by mistake")
	actor.queue_free()
	await process_frame

# Beards on the new faces (game/beard.gd): each on every face of its bodies, in the
# hair's colour or its own, over skin with its shadow in it, and gone again.
func bearded():
	var Face = Guise.Face
	var Beard = Guise.Beard
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	var most := 0
	for body in Beard.MEN:
		actor.set_body(body)
		var bones: Skeleton3D = actor.skeleton
		var strip: Texture2D = load(Beard.PIECES+body+"_beards.jpg")
		check(strip.get_width()*Guise.LISTS.faces[body].size()==strip.get_height()*Beard.styles(body).size(),body+" has a likeness of each beard on each face")
		for face in Guise.offers(body,Guise.FACE):
			for style in Beard.styles(body):
				var name := "%s_%d, beard %d" % [body,face,style]
				var guise := [face,0,0,0,style,0,0,0,0,0]
				actor.set_guise(guise)
				var beard: MeshInstance3D = bones.get_node_or_null("Beard")
				var really: int = Beard.worn(body,face,style)
				check((beard!=null)==Beard.grown(really) and bones.find_children("Beard*","MeshInstance3D",true,false).size()==(1 if beard else 0),name+": worn, and only that")
				var skin: Material = bones.get_node("Face").material_override
				if really>0:
					var under: Color = Beard.STYLES[really].under
					check(skin.get_shader_parameter("under")==Vector4(under.r,under.g,under.b,under.a) and skin.get_shader_parameter("bristly")!=1.0,name+": its shadow in the skin and no other stubble")
				if beard==null:
					continue
				for shape in Guise.offers(body,Guise.FACE):
					check(beard.get_blend_shape_value(beard.find_blend_shape_by_name("Face%d" % shape))==(1.0 if shape==face else 0.0),"%s: the shape for face %d" % [name,shape])
				check(range(beard.skin.get_bind_count()).all(func(i): return String(beard.skin.get_bind_name(i)) in ["Head","Chest","Hips","Belly","Waist","Spine"] and bones.find_bone(beard.skin.get_bind_name(i))>=0),name+": on the head and the chest, and never on the cloak")
				var count: int = beard.mesh.surface_get_array_index_len(0)/3
				most = maxi(most,count)
				check(count<=(2500 if really in range(8,15) else 1300) and beard.mesh.get_surface_count()==1,"%s: %d triangles" % [name,count])
				# As the hair, and then as chosen.
				var hair: Color = Face.tint(body,face,null)
				check(hue(beard.get_surface_override_material(0),"tint")==hair,name+": like the hair")
			var dyed := [face,0,0,9,7,0,0,0,0,0]
			var tint := func(): return hue(bones.get_node("Beard").get_surface_override_material(0),"tint")
			actor.set_guise(dyed)
			check(tint.call()==Color(Guise.LISTS.hairs[8][1]),"%s_%d: dyed with the hair" % [body,face])
			dyed[Guise.BEARD_TONE] = 14
			actor.set_guise(dyed)
			check(tint.call()==Color(Guise.LISTS.hairs[13][1]) and Guise.swatch(body,Guise.BEARD_TONE,0,dyed)==[Color(Guise.LISTS.hairs[8][1])],"%s_%d: or in a colour of its own" % [body,face])
		# Under a hood, on the move, and beside somebody else with the same.
		var chosen := [2,0,0,0,8,0,0,0,0,0]
		actor.raise_hood(true)
		actor.set_guise(chosen)
		var long: MeshInstance3D = bones.get_node("Beard")
		var tuck := long.find_blend_shape_by_name("HoodTuck")
		check((long.get_blend_shape_value(tuck)==1.0)==Painted.has_hood(body),body+": a beard put on under a hood makes room for it")
		actor.raise_hood(false)
		check(long.get_blend_shape_value(tuck)==0.0,body+": and is out again")
		for i in 20:
			actor.pose(Vector2(.09,.0),1/60.,preload("res://player.gd").new())
		var off: Vector3 = long.get_meta("motion",{}).get("off",Vector3.ZERO)
		check(off.length()>.001 and off.length()<=Beard.REACH+.0001 and off.z<=.0021,"%s: it swings, and not into the chest: %.6f, %.6f" % [body,off.length(),off.z])
		var bent := long.find_blend_shape_by_name("Nod")
		check(bent>=0 and long.get_blend_shape_value(bent)<.3,body+": it lies as it was made while the head is up")
		actor.acting = preload("res://voyage/manners.gd").new()
		actor.acting.gaze = actor.global_transform*Vector3(0,-2,-3)
		for i in 60:
			actor.pose(Vector2.ZERO,1/60.,preload("res://player.gd").new(),false)
		check(long.get_blend_shape_value(bent)>.6,body+": and comes forward off the chest when it is bent, %.2f" % long.get_blend_shape_value(bent))
		actor.acting = null
		var other := Traveler.new()
		root.add_child(other)
		other.dress("","","flax")
		other.set_body(body)
		other.set_guise([2,0,0,0,8,3,0,0,0,0])
		check(hue(long.get_surface_override_material(0),"tint")==Face.tint(body,2,null),body+": dyeing one beard leaves the other")
		other.queue_free()
		actor.set_guise([])
		check(bones.get_node_or_null("Beard")==null,body+": gone with the face")
		actor.set_guise([1,0,0,0,7,0,0,0,0,0])
		actor.set_body("human_f")
		check(actor.skeleton.get_node_or_null("Beard")==null,"and nobody else gets a beard by mistake")
	print("Beards: at most %d triangles" % most)
	actor.queue_free()
	await process_frame

# A Thoom's or a Fen's new head brings its own hide or coat, and the whole of them
# wears it until something else is chosen.
func beastly(actor: Node3D,body: String,guise: Array,whole: Mesh):
	var Face = Guise.Face
	var name := "%s_%d" % [body,guise[Guise.FACE]]
	var known: Dictionary = Face.known(body,guise[Guise.FACE])
	var comes: Dictionary = known.get("comes",{})
	check(["skin","eyes","mark","pale"].all(func(part): return known.get(part) is Array and known[part].size()==3) and known.has("shade" if body.begins_with("thoom") else "tones"),name+" has been measured")
	for part in comes:
		var field: int = Guise.FIELDS.find(part)
		check(field>0 and int(comes[part]) in Guise.offers(body,field),"%s comes with a %s that can be chosen" % [name,part])
	for row in Guise.LISTS[Guise.list_of(body,Guise.PATTERN)]:
		check(ResourceLoader.exists("%s%s_face_%s.jpg" % [Face.FACES,body,row[1]]),"%s heads have their %s" % [body,row[0]])
	actor.set_guise(guise)
	var bones: Skeleton3D = actor.skeleton
	var outfit: MeshInstance3D = bones.get_node("Outfit")
	var head: MeshInstance3D = bones.get_node_or_null("Face")
	check(head!=null and bones.get_node_or_null("FaceHair")==null,name+" is worn")
	if not head:
		return
	var count: int = head.mesh.surface_get_array_index_len(0)/3
	check(count>2000 and count<=4650 and head.mesh.get_surface_count()==1,"%s: %d triangles" % [name,count])
	var all: int = whole.surface_get_array_index_len(0)/3
	var gone: int = all-outfit.mesh.surface_get_array_index_len(0)/3
	check(gone>200 and gone<all*.6,"%s: %d of %d triangles were the old head" % [name,gone,all])
	var on := range(head.skin.get_bind_count()).map(func(i): return String(head.skin.get_bind_name(i)))
	check(on.all(func(bone): return bones.find_bone(bone)>=0) and "Head" in on,name+" hangs on their bones")
	if body.begins_with("fen"):
		check("EarL" in on and "EarR" in on,name+" has ears that move")
	for bead in ["Fen_Eye0","Fen_Eye1","Fen_Whiskers"]:
		check(not bones.has_node(bead) or not bones.get_node(bead).visible,name+" sees with its own eyes")
	var look := func(what: MeshInstance3D,part: String): return what.material_override.get_shader_parameter(part)
	# As it came: head and body agree.
	var brought := Guise.full(body,guise)
	if brought.slice(1)==Guise.PLAIN.slice(1):
		check(head.material_override is StandardMaterial3D and outfit.material_override==null,name+" is as painted")
	else:
		check(["skin","mark","pale","patterned","own_skin"].all(func(part): return comes.get("skin",0)==0 or look.call(head,part)==look.call(outfit,part)),name+": head and hands agree")
	# And in every pattern, a hide and eyes of their own choosing.
	var chosen := guise.duplicate()
	for field in [Guise.SKIN,Guise.EYES,Guise.MARK]:
		chosen[field] = Guise.offers(body,field)[-1]
	for pattern in Guise.offers(body,Guise.PATTERN).slice(1):
		chosen[Guise.PATTERN] = pattern
		actor.set_guise(chosen)
		check(["skin","mark","pale","eyes"].all(func(part): return look.call(head,part)==look.call(outfit,part)) and look.call(head,"pattern")!=look.call(outfit,"pattern") and look.call(head,"pattern")!=null,"%s in %s" % [name,Guise.named(body,Guise.PATTERN,pattern)])
	check(Guise.full(body,chosen)[Guise.SKIN]==chosen[Guise.SKIN] and Guise.full(body,[guise[0],chosen[1],0,0,0,0,0,0,0,0])[Guise.MARK]==0,name+": what is chosen comes first")
	for style in Guise.offers(body,Guise.HAIR):
		chosen[Guise.HAIR] = style
		actor.set_guise(chosen)
		var wants: int = style if style else int(comes.get("hair",0))
		check(heads_of_hair(bones)==(1 if wants and wants!=Face.Hair.NO_CREST else 0),"%s: crest %d" % [name,style])
		check((Guise.TONE in Guise.choices(body,chosen))==(heads_of_hair(bones)==1),"%s: a colour for crest %d, if it is one" % [name,style])
	for field in Guise.choices(body,guise):
		check(Guise.list_of(body,field).ends_with("patterns") or field in [Guise.FACE,Guise.HAIR] or not Guise.swatch(body,field,0,guise).is_empty(),name+" can be shown as they came")
	actor.set_guise([])
	for bead in ["Fen_Eye0","Fen_Eye1","Fen_Whiskers"]:
		check(not bones.has_node(bead) or bones.get_node(bead).visible,name+" gives the eyes back")

func heads_of_hair(bones: Skeleton3D) -> int:
	return Guise.Face.parts(bones).filter(func(p): return p.name in ["Hair","FaceHair"]).size()

func mirrored(bodies: Array):
	var mirror := Mirror.new()
	root.add_child(mirror)
	var heard := []
	var done := []
	mirror.changed.connect(func(g): heard.append(g))
	mirror.finished.connect(func(): done.append(true))
	for body in bodies:
		mirror.open(body,Guise.PLAIN,"Sit.")
		await process_frame
		await process_frame
		var fields := []
		for which in mirror.pages().size():
			mirror.turn_to(which)
			await process_frame
			await process_frame
			check(mirror.page()==which and mirror.guise==Guise.plain(body),"%s: page %d, and nothing changed by looking" % [body,which])
			var low := 0.0
			for rect in mirror.spots:
				if mirror.spots[rect] is Array:
					low = maxf(low,rect.end.y)
					fields.append(mirror.spots[rect][0])
					check(rect.end.x<=Mirror.WIDE-20,"%s: nothing runs off the page" % body)
			check(low>150 and low<Mirror.TALL-62,"%s: page %d fits above the buttons, %.0f" % [body,which,low])
		check(Guise.choices(body,Guise.plain(body)).all(func(field): return field in fields),body+": everything is on one page or another")
		# Hair as it came is the face's own.
		if Guise.Hair.styles(body).size()>1:
			for face in Guise.offers(body,Guise.FACE).filter(func(n): return n>0):
				mirror.guise[Guise.FACE] = face
				check(mirror.likeness_of(Guise.HAIR,0)==mirror.likeness_of(Guise.FACE,Guise.offers(body,Guise.FACE).find(face)) and mirror.likeness_of(Guise.HAIR,1)[0]==mirror.styles,"%s: hair as face %d came" % [body,face])
			mirror.guise[Guise.FACE] = Guise.plain(body)[Guise.FACE]
		# With a new face on there may be beards to choose as well, and it all has to fit.
		for face in Guise.offers(body,Guise.FACE).filter(func(n): return n>0):
			for beard in ([0,1,7] if Guise.offers(body,Guise.BEARD).size()>1 else [0]):
				mirror.guise = Guise.tidy(body,[face,0,0,0,beard,0,0,0,0,0])
				mirror.settle()
				for which in mirror.pages().size():
					mirror.turn_to(which)
					await process_frame
					await process_frame
					var boxes: Array = mirror.spots.keys().filter(func(r): return mirror.spots[r] is Array)
					var end: float = boxes.reduce(func(far,r): return maxf(far,r.end.y),0.0)
					check(end<Mirror.TALL-62 and boxes.all(func(r): return r.end.x<=Mirror.WIDE-20),"%s_%d, beard %d: page %d fits, %.0f" % [body,face,beard,which,end])
					check(boxes.all(func(a): return boxes.all(func(b): return a==b or not a.grow(-1).intersects(b))),"%s_%d, beard %d: and nothing lies over anything" % [body,face,beard])
					if beard and Guise.BEARD in mirror.pages()[which]:
						check(boxes.filter(func(r): return mirror.spots[r][0]==Guise.BEARD).size()==Guise.offers(body,Guise.BEARD).size() and mirror.likeness_of(Guise.BEARD,2)[1].position.y==(face-1)*mirror.likeness_of(Guise.BEARD,2)[1].size.y,"%s_%d: every beard, on his own face" % [body,face])
						for r in boxes:
							if mirror.spots[r][0] in [Guise.BEARD,Guise.BEARD_TONE] and mirror.spots[r][0] in mirror.rows():
								mirror.press_at(r.get_center())
								check(mirror.guise[mirror.spots[r][0]]==mirror.spots[r][1],"%s_%d: a click chooses beard %s" % [body,face,mirror.spots[r]])
		mirror.undo()
		mirror.turn_to(mirror.pages().size()-1)
		await process_frame
		await process_frame
		mirror.turn_to(0)
		heard.clear()
		var first: int = Guise.choices(body,Guise.plain(body))[0]
		mirror.key(KEY_RIGHT)
		check(heard.size()==1 and heard[0][first]==Guise.plain(body)[first]+1,body+": an arrow key tries the next one")
		mirror.key(KEY_LEFT)
		check(mirror.guise==Guise.plain(body),"and back")
		mirror.shift(-Guise.offers(body,first).find(mirror.guise[first])-1)
		check(mirror.guise[first]==Guise.offers(body,first)[-1],"round to the end")
		mirror.key(KEY_UP)
		check(mirror.row==Guise.choices(body,mirror.guise).size()-1 and mirror.page()==mirror.pages().size()-1,"up to the last choice, on the last page")
		mirror.surprise()
		check(Guise.tidy(body,mirror.guise)==mirror.guise and mirror.sitter.guise==mirror.guise,"a surprise shows")
		mirror.undo()
		check(mirror.guise==Guise.plain(body),"as they came")
		# A click on every last thing there is, on every page.
		for which in mirror.pages().size():
			for tab in mirror.spots.keys():
				if mirror.spots.get(tab) is int and mirror.spots[tab]==which:
					mirror.press_at(tab.get_center())
			await process_frame
			await process_frame
			check(mirror.page()==which,"%s: a click turns to page %d" % [body,which])
			var spots: Dictionary = mirror.spots.duplicate()
			for rect in spots:
				if spots[rect] is Array:
					var pick: Array = spots[rect]
					# Some rows come and go with a face or a crest. Nothing is redrawn between these clicks.
					if not pick[0] in mirror.rows():
						mirror.undo()
					mirror.press_at(rect.get_center())
					check(mirror.guise[pick[0]]==pick[1] and mirror.page()==which,"%s: a click chooses %s" % [body,pick])
			mirror.undo()
			await process_frame
			await process_frame
		check(done.is_empty(),"still in the chair")
		mirror.key(KEY_E)
		check(done.size()==1 and not mirror.visible,"and up again")
		done.clear()
	mirror.queue_free()
	await process_frame
