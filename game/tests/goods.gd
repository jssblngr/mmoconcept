# Goods that remember (save version 14): grades on ordinary goods, things kept
# one by one with their makers, and practice at the seven crafts. Written up
# in docs/crafting/goods-records.md.
#
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/goods.gd
extends SceneTree

const Book = preload("res://wardrobe.gd")
const Things = preload("res://things.gd")
const World = preload("res://world.gd")
const Services = preload("res://services.gd")
const Encounter = preload("res://encounter.gd")
const Protocol = preload("res://protocol.gd")
const Archive = preload("res://archive.gd")
const Vault = preload("res://server/vault.gd")
const Residents = preload("res://residents.gd")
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

func fresh(who:="",owner:="") -> Book:
	var b := Book.new()
	b.bind(Encounter.new())
	b.who = who
	b.owner = owner
	return b

func axe(a,b,teaches:=40) -> Dictionary:
	return Things.make("axe","",["stout","supple"],[
		{"book":a,"part":"head","craft":"Blacksmithing","teaches":teaches},
		{"book":b,"part":"haft","craft":"Woodworking","teaches":teaches-1}])

func run():
	grades()
	made()
	crafts()
	saves()
	older()
	tampered()
	interrupted()
	ground()
	worked()
	stopped()
	brought()
	wire()
	await solo()
	print("Goods failures ",failures)
	quit(1 if failures else 0)

func grades():
	check(Things.plain("silk+")=="silk" and Things.plain("silk-")=="silk" and Things.plain("silk")=="silk","a mark comes off")
	check(Things.item("silk+")==Book.ITEMS.silk and Things.item("nonsense").is_empty() and Things.item("").is_empty() and Things.item("+").is_empty(),"looked up without it")
	check(Things.item("rust+").is_empty() and Things.item("torch-").is_empty() and Things.item("silk++").is_empty(),"clothing has no grades, and nothing has two")
	check(Things.titled("silk+")=="Fine dusk silk" and Things.titled("silk")=="Dusk silk" and Things.titled("silk-")=="Rough dusk silk","in words")
	var b := fresh()
	b.bag = {}
	for id in ["silk","silk+","silk+","silk-"]:
		b.add(id)
	check(b.bag=={"silk":1,"silk+":2,"silk-":1} and b.used()==3 and b.holds("silk")==4,"each grade is a stack of its own")
	b.bag = {"grain":35,"silk+":4}
	check(b.used()==8 and b.room_for("silk+") and not b.room_for("silk") and not b.room_for("silk-"),"a full bag tops up only the same grade")
	var got := b.gather(["silk+","silk","grain-","grain"])
	check(got.taken=={"silk+":1} and got.left==["silk","grain-","grain"],"and leaves the rest")
	check(b.set_down("silk+",true).size()==5 and not b.bag.has("silk+") and b.set_down("silk++",true).is_empty() and b.set_down("rust+",false).is_empty(),"set down by grade")
	# Nib buys any grade, one stack at a time.
	b.bag = {"silk+":2,"silk":1,"grain-":3}
	var said: Dictionary = Services.answer(b,"factor","all silk+",true)
	check(b.glints==8 and b.bag=={"silk":1,"grain-":3} and "8 glints" in said.message,"sell every fine one")
	check(b.trade("factor","grain-") and b.glints==10 and not b.trade("factor","grain") and not b.trade("factor","grain+") and not b.trade("factor","crown+"),"only what they have")
	for key in ["silk++","+","-","all +","all #000000000001","#000000000001","rust+","fern-"]:
		Services.answer(b,"factor",key,true)
		Services.answer(b,"loom",key,true)
	check(b.glints==10 and b.bag=={"silk":1,"grain-":2},"nonsense buys and sells nothing")
	check(not b.change("silk+",false) and not b.change("rust+",false) and not b.hold("torch+","Left"),"nothing marked is worn or held")
	# Goods of any grade serve where a good is asked for, the roughest first.
	b.glints = 30
	b.bag = {"hound_hide+":2,"hound_hide":2,"hound_hide-":1}
	check("4 hound hide" in Services.answer(fresh(),"quay","hide_pack",true).message and b.buy_bag("quay","hide_pack") and b.bag=={"hound_hide+":1},"a pack takes any hides, fine ones last (%s)" % [b.bag])

func made():
	var a := fresh("Mara","acc-a")
	var b := fresh("Thorn","acc-b")
	var t := axe(a,b)
	check(Things.proper(t) and Things.is_id(t.id) and axe(a,b).id!=t.id,"each its own")
	check(Things.title(t)=="Woodcutter’s axe" and Things.manner(t)=="Stout and a little supple. Sound work." and Things.makers(t)=="Head by Mara, haft by Thorn." and Things.care(t).begins_with("True"),"said as the plan says it")
	check(Things.accounts(t)==["acc-a","acc-b"],"the server knows whose accounts")
	var own := Things.make("lantern","+",["light"],[{"book":a,"part":"cage","craft":"Blacksmithing"},{"book":a,"part":"hook","craft":"Blacksmithing"}],"Long Patience")
	check(Things.title(own)=="Long Patience" and Things.manner(own)=="Cage lantern, light. Singular." and Things.makers(own)=="Cage and hook by Mara.","a singular one goes by its name")
	var crafts_before: Dictionary = a.crafts.duplicate()
	var hand := {"book":a,"part":"","craft":"Cooking","teaches":10}
	for bad in [["sword","",[],[hand],""],["axe","++",[],[hand],""],["axe","",["keen","stout"],[hand],""],["axe","",["keen","light","stiff"],[hand],""],["axe","",["sharp"],[hand],""],
			["axe","",[],[],""],["axe","",[],[hand],"Named"],["axe","+",[],[hand],"Two\nlines"],["axe","+",[],[hand]," padded"],["axe","+",[],[hand],"x".repeat(25)],
			["axe","",[],[{"book":a,"craft":"Fishing","teaches":10}],""]]:
		check(Things.make(bad[0],bad[1],bad[2],bad[3],bad[4]).is_empty(),"refuses to make %s" % [bad.slice(0,3)+[bad[4]]])
	check(a.crafts==crafts_before,"and teaches nobody by it")
	# A space each, whatever they are.
	a.bag = {"grain":35}
	a.made = []
	check(a.room_for(t),"one space left")
	a.receive(t)
	check(a.used()==8 and not a.room_for(own) and not a.room_for(own.id) and a.carries(t.id) and a.title_of(t.id)=="Woodcutter’s axe","a space each")
	check(a.gather([own,"grain"]).left==[own,"grain"] and a.made==[t],"a full bag leaves it lying, whole")
	# Handed over whole.
	check(a.hand_over(t.id,b) and a.made.is_empty() and b.made==[t] and not a.hand_over(t.id,b),"handed over once")
	a.bag = {"grain":40}
	check(not b.hand_over(t.id,a) and not b.hand_over(t.id,b) and b.made==[t],"not into a full bag, or to oneself")

func crafts():
	var a := fresh("Mara","acc-a")
	var b := fresh("Thorn","acc-b")
	var standing := a.standing()
	var kind: Dictionary = Encounter.FORMS.bristleback
	var gain := a.gain_for(kind)
	var hello: String = Services.greet(fresh(),"master").message
	var t := axe(a,b)
	check(a.crafts=={"Blacksmithing":20} and b.crafts=={"Woodworking":20} and t.makers[0].owed==20 and t.makers[1].owed==19,"half on finishing, and not a crumb lost")
	check(Things.owes(t),"it remembers the rest")
	# Thorn is away: only Mara is paid now.
	check(Things.use(t,[a])==[a] and a.crafts.Blacksmithing==40 and b.crafts.Woodworking==20 and Things.owes(t),"half on use")
	check(Things.use(t,[a])==[] and a.crafts.Blacksmithing==40,"only once")
	var other := fresh("Thorn","acc-z")
	check(Things.use(t,[other]).is_empty() and other.crafts.is_empty(),"a namesake on another account earns nothing")
	check(Things.use(t,[other,b,a])==[b] and b.crafts.Woodworking==39 and not Things.owes(t),"the absent are paid when they are next about")
	# Both parts by one pair of hands: told once.
	var own := axe(a,a)
	check(Things.use(own,[a])==[a] and a.crafts=={"Blacksmithing":80,"Woodworking":39},"every part is paid")
	# Never mistaken for anything creatures or teachers go by.
	a.practise("Cooking",Book.Training.threshold(220))
	check(a.practice==0 and a.reserve==0 and a.lessons=={"Endurance":0,"Poise":0} and a.debt==0 and not a.learned() and a.known().is_empty(),"no practice, no lessons")
	check(a.standing()==standing and a.gain_for(kind)==gain and a.yard_ranks()==0 and not a.seasoned_enough(),"creatures and Varn see a newcomer")
	check(Services.greet(a,"master").message==hello,"and so do teachers")
	check(a.craft_words()=={"Blacksmithing":"Newcomer","Woodworking":"Newcomer","Cooking":"Master"},"in words")
	for pair in [[0,"Newcomer"],[14,"Newcomer"],[15,"Hand"],[89,"Hand"],[90,"Maker"],[209,"Maker"],[210,"Master"]]:
		check(Things.depth(Book.Training.threshold(pair[0]))==pair[1],"%d ranks" % pair[0])
	a.practise("Fishing",10)
	a.practise("Cooking",-10)
	check(a.crafts.size()==3 and a.crafts.Cooking==Book.Training.threshold(220),"no other craft, and none unlearned")
	a.glints = 100
	a.lessons.Endurance = 40
	a.practice = 40
	a.unlearn()
	check(a.crafts.size()==3,"Ommet does not reach the hands")

# A traveller with some of everything.
func laden(path: String) -> Book:
	var a := fresh("Mara","acc-a")
	a.file = path
	a.bag = {"torch":1,"silk":2,"silk+":3,"grain-":1}
	a.receive(axe(a,fresh("Thorn","acc-b")))
	a.receive(Things.make("lantern","+",[],[{"book":a,"craft":"Blacksmithing","teaches":7}],"Zoë’s Eye"))
	a.made[1].care = "worn"
	return a

func written(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func put(path: String,text: String):
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func clear(path: String):
	for suffix in ["",".new",".bak"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func saves():
	var a := laden("user://goods-save.json")
	check(a.save() and written(a.file).version==14,"save as version 14")
	var b := fresh()
	check(b.restore(a.file) and b.made==a.made and b.bag==a.bag and b.crafts==a.crafts and b.laid.is_empty(),"round trip")
	check(b.made[0].makers[0].owed is int and b.crafts.values()[0] is int,"whole numbers stay whole")
	# Set down when the game closed: it is theirs when it opens.
	check(a.set_down(a.made[0].id,true)==a.laid and a.made.size()==1 and a.used()==1+4-1,"set down, out of the bag")
	a.save()
	check(b.restore(a.file) and b.made.size()==2 and b.laid.is_empty() and b.thing(a.laid[0].id)==a.laid[0],"back in the bag")

# A record as each earlier version wrote it, with whatever that version had.
func earlier(version: int) -> Dictionary:
	var d := {"bag":{"silk":2.0,"grain":900.0},"worn":{"Mantle":"tide","Head":"crown"},"practice":0.0}
	if version<2:
		return d
	d.merge({"version":float(version),"glints":7.0,"rats":2.0,"paid":true,"visits":["master"],"lessons":{"Endurance":0.0,"Poise":0.0},"focus":"",
		"state":{"x":300.0,"n":600.0,"hp":40.0,"balance":50.0,"cooldown":0.0,"dx":1.0,"dn":0.0,"sx":1.0,"sn":0.0}})
	if version>=3:
		d.merge({"profession":"Healer","stone":true})
		d.state.merge({"spirit":80.0,"pulse":0.0,"quiet":0.0,"blow":0.0})
	if version>=4:
		d.worn.merge({"Shirt":"white","Pants":"slate","Boots":"hide"})
		d["hood"] = true
	if version>=6:
		d.merge({"materials":{},"reserve":0.0})
	if version>=7:
		d.merge({"starts":{},"exhausted":""})
	if version>=8:
		d["debt"] = 9.0
	if version>=10:
		d.merge({"unlearned":1.0,"seasoned":2.0})
	if version>=12:
		d.worn.merge({"Left":"","Right":"torch"})
	return d

func older():
	var reader := Archive.new()
	for version in range(1,14):
		var path := "user://goods-v%d.json" % version
		var d := earlier(version)
		check(reader.valid(d,Book.ITEMS,Book.LESSONS),"version %d opens" % version)
		put(path,JSON.stringify(d))
		var b := fresh()
		check(b.restore(path) and b.bag.silk==2 and b.bag.grain==900 and b.worn.Head=="crown" and b.worn.Mantle=="tide" and b.glints==(7 if version>1 else 0),"version %d loses nothing" % version)
		check(b.made.is_empty() and b.crafts.is_empty() and b.carries("silk") and Things.titled("silk")=="Dusk silk","version %d: its goods are sound" % version)
		var bag: Dictionary = b.bag.duplicate()
		check(b.save() and written(path).version==14,"version %d becomes 14" % version)
		check(written(path+".bak")==d,"version %d is kept beside it" % version)
		var again := fresh()
		check(again.restore(path) and again.bag==bag and again.worn==b.worn and again.glints==b.glints and again.profession==b.profession and again.debt==b.debt,"version %d reopens" % version)
		# No earlier game wrote grades.
		d.bag["silk+"] = 1.0
		check(not reader.valid(d,Book.ITEMS,Book.LESSONS),"version %d never had grades" % version)
	check(written("user://goods-v13.json").has_all(["made","laid","crafts"]),"the new parts are always written")

func tampered():
	var reader := Archive.new()
	var a := laden("user://goods-tampered.json")
	a.set_down(a.made[1].id,true)
	a.save()
	var good := written(a.file)
	check(reader.valid(good,Book.ITEMS,Book.LESSONS),"whole to begin with")
	var junk := [null,true,-1.0,1.5,1e300,"",  "x","silk",[],{},[null],[{}],{"a":1.0}]
	# Every field of the new parts, one at a time: gone, or something else.
	var spots := [[],["made",0],["made",0,"makers",0],["laid",0]]
	for spot in spots:
		var keys: Array = ["made","laid","crafts"] if spot.is_empty() else ["id","pattern","grade","leanings","care","name","makers"] if spot.size()==2 else ["who","account","part","craft","owed"]
		for key in keys:
			for bad in junk+["(gone)"]:
				var d := good.duplicate(true)
				var at = d
				for step in spot:
					at = at[step]
				var was = at[key]
				if bad is String and bad=="(gone)":
					at.erase(key)
				else:
					at[key] = bad
				var fine: bool = reader.valid(d,Book.ITEMS,Book.LESSONS)
				# What could honestly have been written is accepted.
				var honest: bool = typeof(bad)==typeof(was) and (key in ["who","account","part"] or (bad is Array and bad.is_empty() and key in ["made","laid","leanings"]) or (bad is Dictionary and bad.is_empty() and key=="crafts") or (bad is String and bad=="" and key in ["grade","name"]))
				if key=="name" and typeof(bad)==TYPE_STRING and bad!="(gone)":
					honest = bad=="" or at.grade=="+"
				if key=="grade" and typeof(bad)==TYPE_STRING and bad=="":
					honest = at.name==""
				if typeof(bad)==TYPE_STRING and bad=="(gone)":
					honest = false
				check(fine==honest,"%s.%s = %s should be %s" % [spot,key,bad,"accepted" if honest else "refused"])
	for change in [["silk+",0.0],["silk+",-2.0],["silk+",1.5],["rust+",1.0],["silk++",1.0],["torch-",1.0],["#000000000001",1.0],["+",1.0]]:
		var d := good.duplicate(true)
		d.bag[change[0]] = change[1]
		check(not reader.valid(d,Book.ITEMS,Book.LESSONS),"bag %s refused" % [change])
	var twice := good.duplicate(true)
	twice.made.append(twice.laid[0].duplicate(true))
	check(not reader.valid(twice,Book.ITEMS,Book.LESSONS),"one thing in two places refused")
	var fished := good.duplicate(true)
	fished.crafts["Fishing"] = 4.0
	check(not reader.valid(fished,Book.ITEMS,Book.LESSONS),"an unknown craft refused")
	fished.crafts = {"Cooking":-4.0}
	check(not reader.valid(fished,Book.ITEMS,Book.LESSONS),"practice below nothing refused")
	# Refused, and left alone for the host to look at.
	put(a.file,JSON.stringify(twice))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.file+".bak"))
	var before := FileAccess.get_file_as_string(a.file)
	var b := fresh()
	check(not b.restore(a.file) and b.file=="" and b.save() and FileAccess.get_file_as_string(a.file)==before,"a damaged record is not opened or written over")

# The game stops anywhere in a write (archive.gd): the record is always one
# whole state or the other, never a mixture, and the next save is sound.
func interrupted():
	var path := "user://goods-interrupted.json"
	var a := laden(path)
	a.save()
	var old := FileAccess.get_file_as_string(path)
	var kept: String = a.made[0].id
	a.set_down(kept,true)
	a.let_go(kept)
	a.bag["silk+"] = 9
	a.save()
	var new := FileAccess.get_file_as_string(path)
	# [files, whether the new state should be found]
	var states := [[{"":old},false],[{"":old,".new":new},true],[{".bak":old,".new":new},true],[{"":new,".bak":old},true],[{".bak":old},false],
		[{"":"",".bak":old},false],[{"":"{",".bak":old,".new":new},true],[{"":old,".bak":old,".new":""},false]]
	for i in range(0,new.length(),maxi(1,new.length()/60)):
		states.append([{"":old,".new":new.left(i)},false])
		states.append([{"":new.left(i),".bak":old},false])
		states.append([{".bak":old,".new":new.left(i)},false])
	for state in states:
		clear(path)
		for suffix in state[0]:
			put(path+suffix,state[0][suffix])
		var label: String = str(state[0].keys().map(func(s): return [s,state[0][s].length()]))
		# No encounter: only the record matters here, and there are many.
		var b := Book.new()
		check(b.restore(path),"opens after "+label)
		check(b.thing(kept).is_empty()==state[1] and b.bag["silk+"]==(9 if state[1] else 3),"one whole state after "+label)
		b.glints = 5
		check(b.save() and b.save(),"saves again after "+label)
		var c := Book.new()
		check(c.restore(path) and c.glints==5 and c.made==b.made,"and reopens after "+label)
	# The last rename failed: the newest record waits under its temporary
	# name. The next save must not write over the only copy of it.
	clear(path)
	put(path+".new",new)
	put(path+".bak",old)
	var w := Archive.new()
	w.settle(ProjectSettings.globalize_path(path))
	check(FileAccess.get_file_as_string(path)==new and not FileAccess.file_exists(path+".new"),"a waiting record is put in place")
	check(w.write(path,JSON.parse_string(new)) and FileAccess.get_file_as_string(path+".bak")==old and FileAccess.get_file_as_string(path)!="","and the older copy beside it is kept")

func pair(folder: String) -> Array:
	var w = World.new(preload("res://motion.gd").new(),folder)
	w.join("Mara",2)
	w.join("Thorn",3)
	w.people.Thorn.fight.motion.point = w.habitat.motion.resume(w.people.Mara.fight.motion.point+Vector2(1,0))
	return [w,w.people.Mara,w.people.Thorn]

# Notes the order in which records are written.
class Noting extends "res://archive.gd":
	static var order := []
	func write(path,data) -> bool:
		order.append(path.get_file().get_basename())
		return super(path,data)

# How many of it there are, in every record in memory and on the ground.
func copies(w,id: String) -> int:
	var n := 0
	for g in w.people.values():
		n += g.book.made.filter(func(t): return t.id==id).size()
	for b in w.drops.values():
		n += b.items.filter(func(t): return t is Dictionary and t.id==id).size()
	return n

# The same on disk: who would have it if the server started again now.
func on_disk(w,who: String,id: String) -> bool:
	var b := fresh()
	return b.restore(w.path_for(who)) and not b.thing(id).is_empty()

func ground():
	var set_ := pair("user://goods-ground/")
	var w = set_[0]
	var a = set_[1]
	var t = set_[2]
	var thing := axe(a.book,t.book)
	var id: String = thing.id
	a.book.bag = {"torch":1,"silk+":2}
	a.book.receive(thing)
	for i in 3:
		w.action(t,1+i,"drop",id,"all")
	check(w.drops.is_empty() and copies(w,id)==1,"nobody sets down what another carries")
	w.action(a,1,"drop",id,"one")
	w.action(a,2,"drop",id,"one")
	w.action(a,3,"drop","silk+","all")
	check(w.drops.size()==1 and copies(w,id)==1 and a.book.made.is_empty() and a.book.laid==[thing],"set down once, on one pile")
	check("Set down 1  Woodcutter’s axe" in a.fight.events and "Set down 2  Fine dusk silk" in a.fight.events,"said in words")
	check(on_disk(w,"Mara",id),"still Mara's on disk while it lies there")
	# A full bag leaves it.
	t.book.bag = {"grain":40}
	w.action(t,10,"gather","","")
	check(copies(w,id)==1 and t.book.made.is_empty() and w.drops.size()==1 and t.book.full_line() in t.fight.events,"a full bag leaves it lying")
	# Both press E in the same tick. The first has it, whole and once.
	t.book.bag = {"torch":1}
	for g in [a,t]:
		g.book.archive = Noting.new()
	Noting.order.clear()
	w.action(t,11,"gather","","")
	check(Noting.order.slice(0,2)==["Thorn","Mara"],"the taker is written before the giver lets go (%s)" % [Noting.order])
	w.action(a,10,"gather","","")
	w.step()
	check(copies(w,id)==1 and t.book.made==[thing] and a.book.made.is_empty() and a.book.laid.is_empty() and w.drops.is_empty(),"two hands, one axe")
	check("+ 1  Woodcutter’s axe" in t.fight.events and "Thorn has your Woodcutter’s axe now." in a.fight.events,"both are told")
	check(on_disk(w,"Thorn",id) and not on_disk(w,"Mara",id),"and on disk it is Thorn's alone")
	check(t.book.thing(id).makers[0].account==a.book.owner and Things.owes(t.book.thing(id)),"it still remembers whom it owes")
	# Back to its owner by their own hand.
	w.action(t,12,"drop",id,"one")
	w.action(t,13,"gather","","")
	check(t.book.made==[thing] and t.book.laid.is_empty() and copies(w,id)==1,"taken up again")
	# Ninety seconds.
	w.action(t,14,"drop",id,"one")
	w.action(t,15,"drop","grain","all")
	t.book.bag = {"grain":40}
	w.tick = w.drops.values()[0].until-1
	w.step()
	check(w.drops.is_empty() and t.book.made==[thing] and t.book.laid.is_empty() and copies(w,id)==1 and t.book.used()==9,"left lying, it goes back, even to a full bag")
	# Whoever set it down leaves. Goods lie on, the axe goes with them.
	t.book.bag = {"torch":1,"silk":1}
	w.action(t,16,"drop",id,"one")
	w.action(t,17,"drop","silk","one")
	w.leave("Thorn")
	check(w.drops.size()==1 and w.drops.values()[0].items==["silk"] and on_disk(w,"Thorn",id),"leaving takes it along")
	w.action(a,11,"gather","","")
	check(a.book.made.is_empty() and a.book.bag.get("silk")==1,"and nobody can pick it up after")
	check(w.join("Thorn",3)=="" and w.people.Thorn.book.thing(id)==thing,"and it is there on return")
	# The fallen, and upstairs.
	t = w.people.Thorn
	t.fight.player.health = 0
	w.action(t,20,"drop",id,"one")
	t.fight.player.health = 50
	t.fight.motion.storey = 1
	w.action(t,21,"drop",id,"one")
	t.fight.motion.storey = 0
	check(w.drops.is_empty() and copies(w,id)==1,"nor when fallen or upstairs")
	# What the client says is only ever which one.
	for bad in ["#","#zzzzzzzzzzzz","#000000000000",id+"+",id.to_upper(),"silk+","axe","{}"]:
		w.action(t,100+t.request,"drop",bad,"all")
		w.action(t,100+t.request,"wear",bad,"on")
	check(w.drops.is_empty() and t.book.made==[thing],"an unknown id does nothing")

# What a work gives (making/hands.gd settle_up): graded goods and made things,
# into the satchel or, when that is full, at their feet.
func worked():
	var set_ := pair("user://goods-worked/")
	var w = set_[0]
	var a = set_[1]
	var t = set_[2]
	var hand = preload("res://making/hand.gd").new()
	hand.who = "Mara"
	hand.fight = a.fight
	hand.book = a.book
	hand.player = a.fight.player
	w.making.people["Mara"] = hand
	var first := axe(a.book,t.book)
	a.book.bag = {"torch":1}
	hand.give("silk+",2)
	hand.give_made(first)
	hand.give_made({})
	w.paid(a)
	check(a.book.bag=={"torch":1,"silk+":2} and a.book.made==[first] and w.drops.is_empty(),"a work's goods arrive")
	check("+ 2  Fine dusk silk" in a.fight.events and "+ 1  Woodcutter’s axe" in a.fight.events,"and are named (%s)" % [a.fight.events])
	w.paid(a)
	check(copies(w,first.id)==1,"once")
	# No room.
	var second := axe(a.book,t.book)
	a.book.bag = {"grain":40}
	hand.give("silk-")
	hand.give_made(second)
	w.paid(a)
	check(w.drops.size()==1 and w.drops.values()[0].items==["silk-",second] and a.book.laid==[second] and copies(w,second.id)==1,"what does not fit lies at their feet, still theirs")
	w.checkpoint(a)
	check(on_disk(w,"Mara",second.id),"on disk too, if the server stops")
	t.book.bag = {"torch":1}
	w.action(t,1,"gather","","")
	check(copies(w,second.id)==1 and t.book.made==[second] and a.book.laid.is_empty(),"a friend can take it up")
	var third := axe(a.book,t.book)
	hand.give_made(third)
	w.paid(a)
	w.tick = w.drops.values()[0].until-1
	w.step()
	check(w.drops.is_empty() and copies(w,third.id)==1 and a.book.thing(third.id)==third,"or it comes back to them")
	# Finished in the same moment as they leave.
	var fourth := axe(a.book,t.book)
	hand.give_made(fourth)
	w.leave("Mara")
	check(w.drops.is_empty() and on_disk(w,"Mara",fourth.id),"leaving loses nothing")

# The server stops between the moments. Fresh worlds read what was on disk.
func stopped():
	var folder := "user://goods-stopped/"
	var set_ := pair(folder)
	var w = set_[0]
	var a = set_[1]
	var t = set_[2]
	var thing := axe(a.book,t.book)
	var id: String = thing.id
	a.book.receive(thing)
	a.dirty = true
	w.checkpoint(a)
	w.action(a,1,"drop",id,"one")
	# Killed while it lies on the ground.
	var after := pair(folder)
	check(copies(after[0],id)==1 and after[1].book.thing(id)==thing and after[2].book.made.is_empty(),"stopped while lying: back with its owner")
	# Killed after the taker's record is written and before the giver's: the
	# known gap (docs/multiplayer.md, Saving). Both have it, nobody lost it.
	w.checkpoint(a)
	w.action(a,2,"gather","","")
	w.action(a,3,"drop",id,"one")
	w.action(t,1,"gather","","")
	put(w.path_for("Mara"),FileAccess.get_file_as_string(w.path_for("Mara")+".bak"))
	var giver := FileAccess.get_file_as_string(w.path_for("Mara"))
	check(id in giver,"the giver's older record still has it")
	after = pair(folder)
	check(copies(after[0],id)==2,"KNOWN GAP: stopped between two files leaves it with both")
	# It heals as soon as the two meet, and never pays twice more.
	Things.use(after[1].book.thing(id),[after[1].book])
	after[1].book.hand_over(id,after[2].book)
	check(copies(after[0],id)==1 and after[2].book.thing(id).makers[0].owed==0,"when both reach one traveller they are one again")
	after[2].dirty = true
	after[0].checkpoint(after[2])
	check(on_disk(after[0],"Thorn",id),"and the record still opens")

# A solo traveller comes to a server (vault.gd import).
func brought():
	var solo_ := fresh()
	solo_.file = "user://clearing-v1.json"
	solo_.receive(axe(solo_,fresh("Thorn","elsewhere")))
	solo_.bag = {"silk-":2}
	solo_.save()
	check(Things.makers(solo_.made[0])=="Head by you, haft by Thorn.","alone, it is by you")
	var v := Vault.new("user://goods-world/")
	v.prepare()
	v.accounts["mara"] = {"id":"acc-m","name":"mara"}
	check(v.import_character(solo_.file,"mara","Mara").begins_with("Imported"),"imported")
	check(v.import_character(solo_.file,"mara","Marb").begins_with("Imported"),"and once more under another name")
	var a := fresh("Mara","acc-m")
	var b := fresh()
	check(a.restore(v.characters_dir()+"Mara.json") and b.restore(v.characters_dir()+"Marb.json"),"both open")
	check(a.bag=={"silk-":2} and Things.makers(a.made[0])=="Head by Mara, haft by Thorn." and a.made[0].makers[0].account=="acc-m","its own work bears its name")
	check(a.made[0].id!=b.made[0].id and a.made[0].id!=solo_.made[0].id,"no two things share an id")
	check(Things.use(a.made[0],[a])==[a],"and still pays its maker")

func wire():
	var a := laden("")
	a.owner = "secret-account"
	a.made[0].makers[0].account = "secret-account"
	a.practise("Cooking",31337)
	a.set_down(a.made[1].id,true)
	var view: Dictionary = Protocol.read_message(Protocol.message(Protocol.S_RECORD,[a.view(),[],{},""]))[0]
	var text := JSON.stringify(view)
	check(not "account" in text and not "acc-" in text and not "owed" in text and not "31337" in text and not "laid" in text,"no accounts, debts or counts are sent")
	check(view.made.size()==1 and view.made[0].makers[0]=={"who":"Mara","part":"head"} and view.crafts.Cooking=="Hand","only names and words (%s)" % [view.crafts])
	var client := fresh()
	client.restore_view(view)
	check(client.used()==a.used() and client.title_of(a.made[0].id)=="Woodcutter’s axe" and client.craft_words()==a.craft_words() and client.bag==a.bag,"the client can show all of it")
	# Thirty full makers' names stay a modest message.
	for i in 30:
		a.made.append(axe(fresh("Bartholomewsixte"),fresh("Christabellasixt")))
	var size := Protocol.message(Protocol.S_RECORD,[a.view(),[],{},""]).size()
	print("Record to the client with 31 made things: ",size," bytes")
	check(size<16384,"not too much to send")

func key(scene,code: Key,shift:=false):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	scene._unhandled_input(e)

func press(scene,pair_: Array):
	scene.panel.queue_redraw()
	await process_frame
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var rect = scene.panel.controls.find_key(pair_)
	if rect==null:
		rect = scene.panel.slots.find_key(pair_)
	check(rect!=null,"there is a button for %s" % [pair_])
	if rect!=null:
		click.position = rect.get_center()
		scene.panel._gui_input(click)
	await process_frame

func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var b = scene.book
	var panel = scene.panel
	b.file = "user://goods-solo.json"
	scene.motion.point = scene.motion.resume(Residents.PEOPLE.factor.place+Vector2(1.2,0))
	b.bag = {"torch":1,"crown":1}
	key(scene,KEY_I,true)
	check(b.made.size()==3 and b.bag=={"torch":1,"crown":1,"grain+":3,"grain":4,"silk-":2} and b.craft_words()=={"Woodworking":"Hand","Blacksmithing":"Newcomer"},"examples to look at")
	key(scene,KEY_I)
	await process_frame
	check(panel.cells().map(func(c): return [c.id,c.count])==[["crown",1],[b.SAMPLES[0],1],[b.SAMPLES[1],1],[b.SAMPLES[2],1],["grain+",3],["grain",4],["silk-",2]],"clothes, made things, then goods with the finest first")
	await press(scene,[b.SAMPLES[0],false])
	check(panel.selected==b.SAMPLES[0] and "Head by Mara, haft by Thorn." in panel._get_tooltip(panel.slots.find_key([b.SAMPLES[0],false]).get_center()),"look at it")
	await press(scene,[b.SAMPLES[0],"one"])
	check(b.made.size()==2 and b.laid.size()==1 and scene.bundles.size()==1 and "Set down 1  Woodcutter’s axe" in scene.fight.events,"set it down")
	scene.collect()
	check(b.made.size()==3 and b.laid.is_empty() and scene.bundles.is_empty() and "+ 1  Woodcutter’s axe" in scene.fight.events,"and take it up")
	scene.set_down(b.SAMPLES[1],true)
	scene.set_down("grain+",true)
	scene.update_actions(91)
	check(scene.bundles.is_empty() and b.made.size()==3 and b.laid.is_empty() and not b.bag.has("grain+"),"left lying, only the goods are gone")
	scene.set_down(b.SAMPLES[2],true)
	scene.reset(false)
	check(b.made.size()==3 and b.laid.is_empty(),"R loses nothing")
	# Nib lists each grade apart.
	b.bag = {"grain+":2,"grain":1,"silk-":1}
	scene.motion.point = scene.motion.resume(Residents.PEOPLE.factor.place+Vector2(1.2,0))
	scene.talk.begin("factor",b)
	await process_frame
	await process_frame
	check(scene.talk.picks.slice(0,4)==["crown","grain+","grain","silk-"],"a row for each grade (%s)" % [scene.talk.picks])
	key(scene,KEY_2)
	check(b.bag["grain+"]==1 and b.glints==2,"sold by grade")
	scene.talk.hide()
	key(scene,KEY_I,true)
	check(b.made.is_empty() and b.crafts.is_empty(),"the examples go away again")
	# Everything the interface can be asked to name or draw.
	for good in Book.ITEMS:
		for id in Things.stacks(good):
			if Things.item(id):
				check(panel.about(id).title!="","a name for "+id)
	for pattern in Book.PATTERNS:
		check(panel.PICTURES.has(pattern),"a picture for "+pattern)
	scene.queue_free()
	await process_frame
