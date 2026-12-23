# Skin, hair, face and whether a traveller's clothes show (0.59): what may be
# chosen, how it is saved, who may change it, and what others are shown.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/looks.gd
extends SceneTree

const World = preload("res://world.gd")
const Book = preload("res://wardrobe.gd")
const Looks = preload("res://looks.gd")
const Protocol = preload("res://protocol.gd")
const Archive = preload("res://archive.gd")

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

# As a save file would give it back.
func reread(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))

func run():
	for body in Book.BODIES:
		for part in Looks.PARTS:
			var names: Array = Looks.choices(body,part)
			check(names.size()<=15 and names.is_empty()==(body==Book.HOODED or part=="Hair" and body in ["thoom_m","fen_m","fen_f"]),"%s %s list" % [body,part])
			for choice in names:
				for geared in [false,true]:
					var back := Looks.unpack(body,Looks.pack(body,geared,{part:choice}))
					check(back.geared==geared and back.look=={part:choice},"%s %s %s travels" % [body,part,choice])
		var full := {}
		for part in Looks.PARTS:
			if Looks.choices(body,part):
				full[part] = Looks.choices(body,part)[-1]
		var bits := Looks.pack(body,true,full)
		check(bits<65536 and Looks.unpack(body,bits).look==full,body+" all at once")
		check(Looks.unpack(body,65535).look.values().all(func(name_): return name_ is String),body+" places past the lists")
	check(not Looks.allowed("elf_f","Skin","Moss") and not Looks.allowed("elf_f","Ears","") and not Looks.allowed("elf_f","Skin",3),"nothing unheard of")

	# Saved, and read back with care.
	var book := Book.new()
	book.body = "elf_f"
	check(book.choose_look("Skin","Tan") and book.choose_look("Face","Round") and not book.choose_look("Skin","Tan") and not book.choose_look("Hair","Teal"),"chosen")
	book.geared = true
	var saved := reread(book.public_record())
	var copy := Book.new()
	copy.restore_record(saved)
	check(copy.look=={"Skin":"Tan","Face":"Round"} and copy.geared,"kept in the record")
	check(copy.choose_look("Skin","") and copy.look=={"Face":"Round"},"and back to as painted")
	saved.look = {"Skin":"Plaid","Hair":7,"Face":"Slim","Tail":"Long"}
	copy.restore_record(saved)
	check(copy.look=={"Face":"Slim"},"what does not exist is left out")
	saved.erase("look")
	saved.erase("geared")
	copy.restore_record(saved)
	check(copy.look.is_empty() and not copy.geared,"before 0.59 everyone is as painted")

	# A garment put on or off shows; a torch does not.
	copy.hold(copy.TORCH,"Left")
	check(not copy.geared,"a torch changes nothing")
	copy.change(copy.worn.Shirt,true)
	check(copy.geared,"changing clothes shows them")

	# Who they are travels with them; somebody else starts afresh.
	book.sail_again()
	check(book.land("elf_f") and book.look.size()==2,"the same person keeps their face")
	book.cloak(true)
	check(Looks.unpack(book.body,book.shown())=={"geared":false,"look":{}},"a hood tells nothing")
	check(book.look.size()==2,"but forgets nothing")
	saved = reread(book.public_record())
	saved.under = "elf_f"
	copy.restore_record(saved)
	check(copy.body==Book.HOODED and copy.look.size()==2,"nor in the save")
	book.cloak(false)
	book.sail_again()
	check(book.land("zo_m") and book.look.is_empty(),"somebody new is as painted")

	# On a server: clothes are anyone's to show, a face is not to be changed.
	var w = World.new(preload("res://motion.gd").new(),"user://looks/")
	check(w.join("Mara",1)=="" and w.join("Thorn",2)=="","two travellers")
	var a = w.people.Mara
	var t = w.people.Thorn
	t.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	w.action(a,1,"look","Skin","Tan")
	check(a.book.look.is_empty(),"settled aboard ship, not here")
	w.action(a,2,"outfit","","gear")
	check(a.book.geared,"the clothes they wear")
	w.action(a,3,"outfit","","bare")
	check(a.book.geared,"nothing else")
	w.dev = true
	w.action(a,4,"look","Skin","Tan")
	w.action(a,5,"look","Hair","Teal")
	w.action(a,6,"look","Face","Sharp")
	check(a.book.look=={"Skin":"Tan","Face":"Sharp"},"a development server lets them")
	var seen: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(t),w.habitat.actors),w.habitat.actors)[1].Mara
	check(seen.size()==35 and Looks.unpack(seen[25],seen[34])=={"geared":true,"look":{"Skin":"Tan","Face":"Sharp"}},"others are shown it")
	check(Archive.new().valid(reread(a.book.record()),Book.ITEMS,Book.LESSONS),"a sound save")
	var spoiled := reread(a.book.record())
	spoiled.look = "Tan"
	check(not Archive.new().valid(spoiled,Book.ITEMS,Book.LESSONS),"and a spoiled one refused")

	# On the figure others see.
	var actor = preload("res://companion.gd").new()
	root.add_child(actor)
	actor.set_body(seen[25])
	var told := Looks.unpack(seen[25],seen[34])
	actor.wear_look(told.look)
	actor.dress("fern","crown","rust","slate","hide")
	actor.wear_gear(told.geared)
	check(actor.in_gear() and actor.skin_shade=="Tan" and actor.face_shape=="Sharp" and "Gear" in actor.wearing and "Circlet" in actor.wearing and actor.cloak_cloth.size()==1,"worn by their figure")
	actor.set_body("cloaked")
	check(not actor.in_gear() and actor.skin_shade=="" and actor.wearing.size()<=2,"and gone under a hood")
	actor.free()
	print("Looks failures ",failures)
	quit(1 if failures else 0)
