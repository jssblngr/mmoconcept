# Sinners Refuge (docs/upper-lakes.md): the Slate, what is carried between the two, the buyer,
# who sleeps when, that everybody can be reached, the warm ground and the bare line.
extends SceneTree

const Book = preload("res://wardrobe.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Refuge = preload("res://refuge.gd")
const Folk = preload("res://folk.gd")
const Weather = preload("res://weather.gd")
const Voices = preload("res://voices.gd")
const Earth = preload("res://earth.gd")
const Pieces = preload("res://world/pieces/refuge.gd")
const Lamps = preload("res://lamps.gd")
const HERE := ["nance","anders","bartle","una","fenn","teague","marl","pell","osk","lull","josune"]
var failures := 0
var path := "user://test-refuge-%s.json" % Time.get_ticks_usec()

func check(ok: bool,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	var b = scene.book
	slate(b)
	words(b)
	trade(b)
	people(scene)
	land(scene)
	if failures==0:
		print("Refuge: all good")
	DirAccess.remove_absolute(path)
	quit(1 if failures else 0)

func say(b,id: String,key: String) -> Dictionary:
	return Services.answer(b,id,key,true)

func slate(b):
	b.visits.append_array(HERE)
	var keys: Array = Services.greet(b,"una").offers.map(func(o): return o[0])
	check(keys==["slate"],"Una lets one say it: %s" % [keys])
	check(Services.greet(b,"nance").offers.map(func(o): return o[0])==[preload("res://hearsay.gd").ASK],"and nobody else: Nance can only be asked what she has heard (0.122)")
	check(say(b,"una","slate goose").get("message","")=="" and b.deed=="","not before she has asked")
	check(say(b,"nance","slate").get("message","")=="" and b.reviewing=="","nor to Nance")
	var asked := say(b,"una","slate")
	check(asked.message==Refuge.DATA.asks and asked.offers.size()==8,"she asks, and there are eight")
	say(b,"una","slate <b>free words</b>")
	check(b.deed=="","nothing of one's own can be written up")
	say(b,"una","slate")
	check(say(b,"una","slate goose").message==Refuge.DATA.deeds.goose.says and b.deed=="goose","goose, out")
	var again := say(b,"una","slate")
	check(again.message==Refuge.DATA.asks_again,"it can be changed")
	Services.greet(b,"una")
	check(b.reviewing=="","walking away from it is no answer")
	say(b,"una","slate")
	say(b,"una","slate spoon")
	check(b.deed=="spoon","and has been")
	# Kept, and an old traveller or a spoiled one still loads.
	b.file = path
	check(b.save(),"saves")
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(record.get("deed")=="spoon","and writes it down")
	for was in ["spoon","<script>",7,null]:
		var other := record.duplicate(true)
		other.erase("deed")
		if was!=null:
			other.deed = was
		var f := FileAccess.open(path,FileAccess.WRITE)
		f.store_string(JSON.stringify(other))
		f.close()
		for more in [".new",".bak"]:
			DirAccess.remove_absolute(path+more)
		var fresh := Book.new()
		check(fresh.restore(path) and fresh.deed==("spoon" if str(was)=="spoon" else ""),"loads with %s on the Slate" % [was])
	var heard := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for id in HERE:
		for i in 60:
			var line := Refuge.hail(b,id,rng)
			if line:
				heard += 1
				check(line.to_lower().contains("the one with the spoon") and not line.contains("{"),"%s says it: %s" % [id,line])
	check(heard>HERE.size()*8 and heard<HERE.size()*40,"now and then: %d" % heard)
	check(Refuge.hail(b,"quay",rng)=="","but not in Pebblewick")
	b.deed = ""
	for i in 40:
		check(Refuge.hail(b,"nance",rng)=="","nor to somebody who isn't on it")

func words(b):
	var D: Dictionary = Refuge.DATA.errand
	check(Refuge.offers(b,"marl").is_empty(),"she has nothing to say until he has")
	check(say(b,"teague","word ask").message==D.begin,"he asks")
	for i in D.steps.size():
		var step: Dictionary = D.steps[i]
		var other: String = D.from if step.to==D.to else D.to
		check(Refuge.offers(b,other).is_empty() and Refuge.offers(b,step.to)[0][1]==step.say,"step %d is for %s" % [i,step.to])
		check(say(b,step.to,"word tell").message==step.answer,"and is answered")
	check(Refuge.offers(b,"teague").is_empty() and Refuge.offers(b,"marl").is_empty(),"then they have said it")

func trade(b):
	b.bag = {"silk":3,"chub":7}
	b.glints = 10
	check("4" in say(b,"marl","silk").message and b.glints==14 and b.bag.silk==2,"she pays what Nib pays")
	say(b,"marl","all silk")
	check(b.glints==22 and not b.bag.has("silk"),"for all of it")
	check(say(b,"marl","silk").message==Refuge.DATA.buys.none,"and not for nothing")
	var lot := Book.lot("chub")
	b.bag.chub = lot+2
	check(b.trade("marl","chub",lot) and not b.trade("marl","chub",2) and b.glints==23,"fish by the lot")
	b.bag.chub = lot
	check(not b.trade("nance","chub",lot),"nobody else buys")
	check(b.trade("marl","bandage") and b.glints==20,"at the fort's price")

func people(scene):
	var folk = scene.folk
	for id in HERE:
		check(Residents.PEOPLE.has(id) and Residents.ON_TILES.has(id),"%s is there" % id)
		check(Folk.ROUTINES.residents.has(id) and Voices.VOICES.greetings.has(id) and Voices.VOICES.asides.has(id),"%s has hours and something to say" % id)
		for part in Folk.ROUTINES.residents[id]:
			for name in part.spots:
				var p: Vector2 = Residents.PEOPLE[id].home if name=="home" else Folk.ROUTINES.spots[name].at
				# From where somebody could stand and talk to them.
				var free := false
				for i in 24:
					for r in [1.0,1.6,2.3]:
						free = free or scene.motion.clear_spot(p+Vector2.from_angle(i*TAU/24)*r)
				check(free,"%s can be reached at %s" % [id,name])
				if not Residents.PEOPLE[id].sits and Residents.PEOPLE[id].naps.is_empty():
					check(scene.motion.clear_spot(p),"%s has room at %s" % [id,name])
	var pell: Dictionary = Residents.PEOPLE.pell
	for pair in [[3.0,true],[11.9,true],[12.1,false],[20.0,false],[23.0,true]]:
		check(Folk.asleep(pell,pair[0])==pair[1],"Pell at %s" % pair[0])
	check(Folk.asleep(Residents.PEOPLE.lull,14.0) and Folk.asleep(Residents.PEOPLE.lull,2.0),"Lull never gets up")
	check(not Folk.asleep(Residents.PEOPLE.nance,2.0),"and Nance never lies down")
	folk.start(9.0)
	scene.motion.point = Vector2(6100,9612)
	for i in 80:
		folk.step(.05,9.0,[scene.motion.point],{})
	check(pell.seated and not pell.walking,"late risers sleep in")
	folk.start(15.0)
	for i in 80:
		folk.step(.05,15.0,[scene.motion.point],{})
	check(not pell.seated,"and do get up")
	check(Residents.PEOPLE.bartle.perch>2 and Residents.PEOPLE.bartle.place.distance_to(Residents.PEOPLE.bartle.home)<1.0,"he is on the roof")
	folk.home()

func land(scene):
	check(Earth.STATUES.any(func(s): return s.id=="sinners_refuge" and not s.broken),"his statue is there")
	check(Weather.bare_ground(Vector2(6110,9640))==0 and Weather.bare_ground(Vector2(5870,9783))==0 and Weather.bare_ground(Vector2(5990,9700))==1.0 and Weather.bare_ground(Vector2(3860,6720))==1.0,"the ground is warm here and nowhere else")
	# The shader says the same (art/weather.gdshaderinc).
	var words := FileAccess.get_file_as_string("res://art/weather.gdshaderinc")
	for w in Weather.WARM:
		check(words.contains("vec2(%d., %d.)" % [w[0].x,-w[0].y]) and words.contains("smoothstep(%d., %d.," % [w[1],w[2]]),"and the shader has it so: %s" % [w])
	# Into a pool by the low stones, and no other way.
	for pool in [[Vector2(5870,9783),0.0,3.2],[Vector2(5859.5,9777),24.0,2.4],[Vector2(5877,9791),-10.0,2.4]]:
		check(scene.motion.clear_spot(pool[0]),"one can sit in the pool at %s" % pool[0])
		var turn := deg_to_rad(pool[1])
		var out := Vector2(sin(turn),-cos(turn))
		for k in 8:
			check(scene.motion.clear_spot(pool[0]+out*(pool[2]+1.2)*k/8.0),"and step in, %d" % k)
		check(not scene.motion.clear_spot(pool[0]-out*(pool[2]+.25)),"not over the wall")
	var gone := 0
	for day in 100:
		gone += int(Refuge.been(day+.3))
		check(Refuge.been(day+.1)==Refuge.been(day+.9),"all day")
	check(gone==20,"the Bailiff, one day in five: %d" % gone)
	for which in Pieces.PANES:
		check(Lamps.KINDS["res://props/refuge/cabin_%d.tscn" % which].panes==Pieces.PANES[which],"cabin %d is lit where its windows are" % which)
