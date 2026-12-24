# Travellers in colours of their own (0.59): what each people may choose, that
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
			check(offers[0]==0 and offers.size()==offers.reduce(func(seen,v): return seen if v in seen else seen+[v],[]).size(),"%s: as painted first, and no %s twice" % [body,Guise.FIELDS[field]])
			for value in offers:
				if field in fields:
					check(Guise.named(body,field,value)!="" and not Guise.swatch(body,field,value,Guise.PLAIN).is_empty() if not Guise.list_of(body,field).ends_with("patterns") else true,"%s %s %d can be shown" % [body,Guise.FIELDS[field],value])
				if field==Guise.PATTERN and value>0:
					check(ResourceLoader.exists(Guise.FOLDER+body+"_"+Guise.entry(body,field,value)[1]+".jpg"),"%s has its %s" % [body,Guise.named(body,field,value)])
	# What the creator asked for.
	check(Guise.offers("fen_f",Guise.PATTERN).size()>=8 and Guise.offers("fen_m",Guise.SKIN).size()>=15,"Fen: many coats and patterns")
	check(Guise.offers("thoom_m",Guise.PATTERN).size()>=8 and Guise.offers("thoom_f",Guise.TONE).size()>=8,"Thoom: markings, and a crest where there is one")
	check(Guise.offers("dwarf_m",Guise.BEARD_TONE).size()>=12 and Guise.offers("human_m",Guise.BEARD_TONE)==[0],"a beard's colour, for those with a beard")
	check(Guise.choices("cloaked").is_empty(),"nobody under a hood has a choice")

func sense(bodies: Array):
	for wrong in [null,"",{},[],[1],[0,1,0,0,0,0,0,0],[0,1,0,0,0,0,0,0,0,0],["a","b","c","d","e","f","g","h","i"],
			[0,-1,0,0,0,0,0,0,0],[0,999,0,0,0,0,0,0,0],[0,1.5,0,0,0,0,0,0,0],[0,NAN,0,0,0,0,0,0,0],[0,INF,0,0,0,0,0,0,0],[0,[1],0,0,0,0,0,0,0],[7,0,7,0,7,0,0,0,0]]:
		check(Guise.tidy("human_m",wrong)==Guise.PLAIN,"not a guise: %s" % [wrong])
	check(Guise.tidy("human_m",[0,3.0,0,5.0,0,2.0,4.0,2.0,3.0])==[0,3,0,5,0,0,0,2,0],"a human has no beard to dye, pattern or markings yet")
	check(Guise.tidy("fen_f",[0,3,0,5,0,2,4,2,3])==[0,3,0,0,0,0,4,0,3],"a Fen has no hair, and eyes of their own")
	check(Guise.carry("human_f","dwarf_m",[0,3,0,5,0,0,0,2,0])==[0,3,0,5,0,0,0,2,0],"skin and hair go with somebody who thinks again")
	check(Guise.carry("human_f","fen_f",[0,3,0,5,0,0,0,4,0])==[0,0,0,0,0,0,0,4,0],"but a skin is not a coat")
	check(Guise.carry("","elf_f",Guise.PLAIN)==Guise.PLAIN,"from nobody")
	var dice := RandomNumberGenerator.new()
	dice.seed = 59
	for body in bodies:
		var met := {}
		for i in 60:
			var guise := Guise.chance(body,dice)
			check(Guise.tidy(body,guise)==guise,"a surprise anybody could have chosen")
			met[guise] = true
		check(met.size()>50,body+" is surprising")

func saved():
	var b = Wardrobe.new()
	b.bind(preload("res://encounter.gd").new(preload("res://motion.gd").new(),false))
	b.restore("user://guise.json")
	b.body = "fen_m"
	b.guise = [0,9,0,0,0,0,3,11,0]
	check(b.save(),"written")
	var copy = Wardrobe.new()
	var text := JSON.stringify(b.record())
	var record: Dictionary = JSON.parse_string(text)
	check(Archive.new().valid(record,Wardrobe.ITEMS,Wardrobe.LESSONS),"a valid save")
	copy.restore_record(record)
	check(copy.guise==b.guise,"kept in a save")
	var older: Dictionary = JSON.parse_string(text)
	older.erase("guise")
	older.version = 15.0
	check(Archive.new().valid(older,Wardrobe.ITEMS,Wardrobe.LESSONS),"a save from 0.58 is still good")
	copy.restore_record(older)
	check(copy.guise==Guise.PLAIN,"somebody from before is as painted")
	for spoilt in [[1,2],["x"],[0,900,0,0,0,0,0,0,0]]:
		var bad: Dictionary = JSON.parse_string(text)
		bad.guise = spoilt
		check(Archive.new().valid(bad,Wardrobe.ITEMS,Wardrobe.LESSONS),"a spoilt guise spoils no save")
		copy = Wardrobe.new()
		copy.restore_record(bad)
		check(copy.body=="fen_m" and copy.guise==Guise.PLAIN,"a spoilt guise loses nobody")
	check(not Wardrobe.new().record().has("guise"),"and nothing is written for the plain")
	# A hood hides it and gives it back.
	b.cloak(true)
	check(b.shown_guise()==Guise.PLAIN and b.view().guise==Guise.PLAIN,"nothing shows under a hood")
	copy = Wardrobe.new()
	copy.restore_record(JSON.parse_string(JSON.stringify(b.record())))
	check(copy.guise==[0,9,0,0,0,0,3,11,0] and copy.under=="fen_m","it is kept through one")
	copy.cloak(false)
	check(copy.shown_guise()==[0,9,0,0,0,0,3,11,0],"and is there after")
	# The bookmark aboard.
	var at := Wardrobe.embark()
	check(Wardrobe.passage({"stage":4,"sex":"f","people":"fen","rats":1}).guise==Guise.PLAIN,"a bookmark from 0.58")
	at.merge({"stage":4,"sex":"f","people":"fen","guise":[0,2,0,0,0,0,1,0,0]},true)
	check(Wardrobe.passage(JSON.parse_string(JSON.stringify(at)))==at,"a bookmark in colour")
	at.guise = [0,200,0,3,0,0,1,0,0]
	check(Wardrobe.passage(at).guise==[0,0,0,0,0,0,1,0,0],"with only what a Fen could have")

func sent():
	# What a client says, through the same gate the server reads it by.
	var mine := [0,9,0,0,0,0,3,11,2]
	for say in [["land","fen_f",Guise.spell(mine)],["passage",3,"f","fen",0,Guise.spell(mine)]]:
		var heard: Array = Protocol.read_json(Protocol.json_bytes(say))
		check(not heard.is_empty() and Guise.read(heard[-1])==mine,"heard as said: %s" % [say])
	for wrong in ["","0","0 9 0 0 0 0 3 11","0 9 0 0 0 0 3 11 2 1","0 9 0 0 0 0 3 11 x","0 9 0 0  0 3 11 2","0,9,0,0,0,0,3,11,2","1.5 0 0 0 0 0 0 0 0","9".repeat(200)]:
		check(Guise.read(wrong)==Guise.PLAIN,"not a guise: "+wrong.left(30))
	for wrong in ["0 -9 0 0 0 0 0 0 0","0 99999999999999999999999 0 0 0 0 0 0 0"]:
		check(Guise.tidy("fen_f",Guise.read(wrong))==Guise.PLAIN,"nor one a Fen could have: "+wrong)
	var row := [Vector2(1,2),Vector2.ZERO,Vector2(0,1),100.0,100.0,0.0,Vector2(0,1),0.0,false,"","",0,-1,false,100.0,"Traveller",false,100.0,false,0.0,0.0,"flax","slate","hide",false,"fen_f",0,"","",false,-1.0,0,[],false,Guise.PLAIN]
	var sizes := []
	for guise in [Guise.PLAIN,[0,9,0,0,0,0,3,11,2]]:
		row[34] = guise
		var s := StreamPeerBuffer.new()
		Protocol.put_row(s,row,[])
		sizes.append(s.get_size())
		s.seek(0)
		var back: Array = Protocol.get_row(s,{})
		check(back[34]==guise and back[25]=="fen_f" and s.get_position()==s.get_size(),"seen by others as chosen: %s" % [guise])
	check(sizes[1]-sizes[0]==9,"nine bytes, and none for the plain: %s" % [sizes])
	row[34] = [255,255,255,255,255,255,255,255,255]
	var s := StreamPeerBuffer.new()
	Protocol.put_row(s,row,[])
	s.seek(0)
	check(Protocol.get_row(s,{})[34]==Guise.PLAIN,"nonsense is nobody")

func landed():
	var place := "user://guise-test/"
	DirAccess.make_dir_recursive_absolute(place)
	var w = World.new(preload("res://motion.gd").new(),place)
	check(w.create("Asha","acct"),"somebody new")
	var g = w.passenger("Asha","acct")
	check(w.sail_on(g,Wardrobe.passage({"stage":7,"sex":"f","people":"thoom","rats":5,"guise":[0,2,0,1,0,0,8,18,0]})),"a bookmark")
	check(w.passenger("Asha","acct").book.voyage.guise==[0,2,0,1,0,0,8,18,0],"which remembers")
	check(w.land(g,"thoom_f",[0,2,0,1,9,0,8,18,250.0]),"ashore")
	check(w.join("Asha",2,"acct")=="","into the world")
	check(w.snapshot()[1].Asha[34]==[0,2,0,1,0,0,8,18,0],"for everyone to see")
	var book = w.people.Asha.book
	check( book.body=="thoom_f" and book.guise==[0,2,0,1,0,0,8,18,0],"as themselves, and nothing more: %s" % [book.guise])
	check(book.sail_again() and book.voyage.guise==book.guise,"and still themselves if they sail again")

func worn(bodies: Array):
	var actor := Traveler.new()
	root.add_child(actor)
	actor.dress("","","flax")
	for body in bodies:
		actor.set_body(body)
		var outfit: MeshInstance3D = actor.skeleton.get_node("Outfit")
		check(outfit.material_override==null and actor.guise.is_empty(),body+" comes as painted")
		var guise := Guise.PLAIN.duplicate()
		for field in Guise.choices(body):
			guise[field] = Guise.offers(body,field)[-1]
		actor.set_guise(guise)
		check(outfit.material_override==Guise.material(body,guise) and outfit.material_override is ShaderMaterial,body+" in colour")
		actor.dress("ember","","rust")
		check(outfit.material_override is ShaderMaterial,body+" keeps it through a change of clothes")
		actor.set_guise(Guise.PLAIN)
		check(outfit.material_override==null,body+" and back")
	actor.set_body("fen_m")
	actor.set_guise([0,2,0,0,0,0,0,6,0])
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
		var low := 0.0
		for rect in mirror.spots:
			if mirror.spots[rect] is Array:
				low = maxf(low,rect.end.y)
				check(rect.end.x<=Mirror.WIDE-20,"%s: nothing runs off the page" % body)
		check(low>200 and low<Mirror.TALL-62,"%s: everything fits above the buttons, %.0f" % [body,low])
		heard.clear()
		mirror.key(KEY_RIGHT)
		check(heard.size()==1 and heard[0][Guise.SKIN]==Guise.offers(body,Guise.SKIN)[1],body+": an arrow key tries the next one")
		mirror.key(KEY_LEFT)
		check(mirror.guise==Guise.PLAIN,"and back")
		mirror.key(KEY_LEFT)
		check(mirror.guise[Guise.SKIN]==Guise.offers(body,Guise.SKIN)[-1],"round to the end")
		mirror.key(KEY_UP)
		check(mirror.row==Guise.choices(body).size()-1,"up to the last choice")
		mirror.surprise()
		check(Guise.tidy(body,mirror.guise)==mirror.guise and mirror.sitter.guise==mirror.guise,"a surprise shows")
		mirror.undo()
		check(mirror.guise==Guise.PLAIN,"as they came")
		# A click on every last thing there is.
		for rect in mirror.spots.keys():
			if mirror.spots[rect] is Array:
				var pick: Array = mirror.spots[rect]
				mirror.press_at(rect.get_center())
				check(mirror.guise[pick[0]]==pick[1],"%s: a click chooses %s" % [body,pick])
		check(done.is_empty(),"still in the chair")
		mirror.key(KEY_E)
		check(done.size()==1 and not mirror.visible,"and up again")
		done.clear()
	mirror.queue_free()
	await process_frame
