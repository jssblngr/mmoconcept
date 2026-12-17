extends RefCounted

const BASICS := {"Shirt":"flax","Pants":"slate","Boots":"hide"}
const ITEMS := {
	"flax":{"title":"Flax shirt","slot":"Shirt","note":"Sea green, with brass buttons.","color":"31888b"},
	"white":{"title":"Well linen","slot":"Shirt","note":"White linen reserved for Healers.","color":"fffdf7"},
	"rust":{"title":"Madder shirt","slot":"Shirt","note":"The red of a harbour sunset.","color":"cf4d32"},
	"slate":{"title":"Slate pants","slot":"Pants","note":"Soft charcoal twill.","color":"62586e"},
	"oat":{"title":"Oat pants","slot":"Pants","note":"Stout canvas in harvest gold.","color":"e8ac53"},
	"hide":{"title":"Hide boots","slot":"Boots","note":"Chestnut leather with buckled cuffs.","color":"a45c32"},
	"surf":{"title":"Surf boots","slot":"Boots","note":"Dyed blue with salt and woad.","color":"418bbe"},
	"ember": {"title":"Ember mantle","slot":"Mantle","note":"Road wool with a long copper drape.","color":"ec7231"},
	"fern": {"title":"Fern mantle","slot":"Mantle","note":"Deep green wool with a saffron selvage.","color":"65a45a"},
	"dusk": {"title":"Vesper tails","slot":"Mantle","note":"Split indigo silk with a starry border.","color":"9365c8"},
	"tide": {"title":"Tidekeeper’s cape","slot":"Mantle","note":"A grain porter’s short coat, edged in gold.","color":"39b9b7"},
	"crown": {"title":"Bristle circlet","slot":"Head","note":"Two lacquered spines in a brass band.","color":"f5a54e"},
	"grain": {"title":"Sun barley","slot":"","note":"Sweet grain from the ruined malt house.","color":"f6c269"},
	"silk": {"title":"Dusk silk","slot":"","note":"A fine coil with a faint violet sheen.","color":"cfb2ee"},
}
const SAVE := "user://clearing-v1.json"
# Bodies a traveller may wear, in F7 order. Cosmetic only: the server stores
# the choice and shows it to others but never reads it for play. Matches the
# keys of Character.BODIES, which the server need not load to check a name.
const BODIES := ["human","human_new","elf","dwarf_m","dwarf_f","halfling_m","halfling_f","elf_m"]
# Session only. Entry, leaving the well and other replies cancel a review.
var reviewing := ""
var profession := "Traveller"
var stone := false
var hood := false
var body := "human"
var worn := {"Mantle":"","Head":"","Shirt":"flax","Pants":"slate","Boots":"hide"}
var bag := {}
var practice := 0
var file := ""
# Server only. The account that owns this character. Never sent to clients.
var owner := ""
var rolls := RandomNumberGenerator.new()

func change(id: String, remove: bool) -> bool:
	if id=="hood" and worn.Mantle:
		hood = not remove
		return true
	if not ITEMS.has(id) or (id=="white" and profession!="Healer"):
		return false
	var slot: String = ITEMS[id].slot
	if slot == "" or (remove and worn[slot]!=id) or (not remove and not bag.has(id)):
		return false
	if worn[slot] != "":
		add(worn[slot])
	worn[slot] = "" if remove else id
	if slot=="Mantle" and remove:
		hood = false
	if not remove:
		bag[id] -= 1
		if bag[id] == 0:
			bag.erase(id)
	return true

func add(id: String):
	bag[id] = bag.get(id,0)+1

const STOCK := {"quay":{"rust":1,"oat":1,"surf":1},"loom":{"fern":3,"tide":6},"reed":{"dusk":9},"factor":{"crown":5}}
const PRICES := {"grain":2,"silk":4}
const Training = preload("res://training.gd")
var materials := {}
var starts := {}
var reserve := 0
var exhausted := ""
const LESSONS := ["Endurance","Poise"]
const FIRST_PAY := 3
var glints := 0
var visits := []
var rats := 0
var paid := false
var focus := ""
var lessons := {"Endurance":0,"Poise":0}
var fight
var checkpoint := {}
var archive = preload("res://archive.gd").new()

func trade(who: String,id: String) -> bool:
	if who=="factor" and PRICES.has(id) and bag.get(id,0)>0:
		glints += PRICES[id]
		bag[id] -= 1
		if bag[id]==0:
			bag.erase(id)
		return true
	if ITEMS.has(id) and ITEMS[id].slot=="Mantle" and "pattern" not in visits:
		return false
	var price: int = STOCK.get(who,{}).get(id,-1)
	if price<0 or glints<price or bag.has(id) or worn.values().has(id):
		return false
	glints -= price
	add(id)
	return true

func wages() -> bool:
	if rats<3 or paid:
		return false
	paid = true
	glints += FIRST_PAY
	return true

func level(skill: String) -> int:
	return Training.rank(lessons.get(skill,0))

func completed(skill: String) -> int:
	return level(skill)-starts[skill]

func apply_training():
	if fight:
		Training.apply(fight.player,profession,lessons)

func choose(role: String) -> bool:
	if profession!="Traveller" or role not in ["Fighter","Healer"] or role!=reviewing or practice<=0:
		return false
	profession = role
	stone = role=="Healer"
	if stone:
		add("white")
		change("white",false)
	reviewing = ""
	apply_training()
	return true

func collect(id: String,skill: String) -> String:
	if id not in Training.COURSES or skill not in Training.COURSES[id].skills:
		return "I don’t teach that lesson."
	if Training.teacher(profession,skill)!=id:
		return "These lessons are for "+Training.COURSES[id].role+"s."
	if not Training.eligible(profession,skill,lessons):
		return "Finish Bram’s Fitness training first."
	var rank := level(skill)
	var limit := Training.limit(profession,skill,rank)
	if rank>=limit:
		return "You’ve mastered Fitness."
	if materials.get(skill,0)>rank:
		return "You still have material. Press L to train."
	if skill not in materials and materials.size()>=Training.SLOTS:
		return "Ledger full. Press L to remove a set. You keep completed lessons but lose partial progress."
	starts[skill] = rank
	materials[skill] = limit
	lessons.get_or_add(skill,0)
	return "Here are %d lessons in %s. Press L and select Train to begin."%[limit-rank,skill]

func manage(skill: String,action: String) -> bool:
	if skill not in materials:
		return false
	if action=="remove":
		var kept := Training.threshold(level(skill))
		# Lost progress can be earned again before the area's XP ceiling.
		practice -= lessons[skill]-kept
		lessons[skill] = kept
		materials.erase(skill)
		starts.erase(skill)
		if focus==skill:
			focus = ""
		return true
	if action!="train" or not Training.eligible(profession,skill,lessons) or materials[skill]<=level(skill):
		return false
	focus = skill
	exhausted = ""
	absorb(0)
	return true

func gain_for(kind: Dictionary) -> int:
	return ceili(kind.xp*maxf(0,1.0-float(practice)/kind.limit))

# A negative amount uses the ordinary diminishing gain. Shared play may keep
# less after diverting part of it to companions.
func learn(kind: Dictionary,amount:=-1) -> int:
	if kind.name=="granary rat":
		rats += 1
	var gain := gain_for(kind) if amount<0 else amount
	return absorb(gain)

func warn_exhausted():
	if fight:
		fight.log_event(exhausted+" training material exhausted.")

func absorb(gain: int) -> int:
	if exhausted:
		if gain>0:
			warn_exhausted()
		return 0
	if not focus:
		practice += gain
		reserve += gain
		return gain
	var prior := level(focus)
	var room: int = Training.threshold(materials[focus])-lessons[focus]
	var amount := mini(reserve+gain,room)
	# Discard overflow without advancing the creature's diminishing returns.
	var earned := maxi(0,amount-reserve)
	practice += amount-reserve
	reserve = 0
	lessons[focus] += amount
	if prior<level(focus):
		apply_training()
		if level(focus)==materials[focus]:
			exhausted = focus
			focus = ""
			warn_exhausted()
		elif fight:
			fight.log_event(focus+" lesson completed.")
	return earned

func spoils(kind: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for id in kind.drops:
		if rolls.randf()<kind.drops[id]:
			found.append(id)
	return found

func lesson() -> String:
	return focus if focus else "Choose training"

func bind(encounter):
	fight = encounter
	apply_training()

func save() -> bool:
	if file=="":
		return true
	if fight:
		var p = fight.player
		var point: Vector2 = fight.motion.point
		# Retain a zero pulse timer for readers of the original v3 format.
		checkpoint = {"x":point.x,"n":point.y,"dx":p.facing.x,"dn":p.facing.y,
			"spirit":p.spirit,"quiet":p.quiet,"pulse":0.0,"blow":p.blow,
			"hp":p.health,"balance":p.balance,"cooldown":p.cooldown,
			"sx":p.swing_direction.x,"sn":p.swing_direction.y}
	return archive.write(file,record())

func record() -> Dictionary:
	var data := public_record()
	if owner:
		data.owner = owner
	return data

func public_record() -> Dictionary:
	return {"version":7,"body":body,"starts":starts,"exhausted":exhausted,"materials":materials,"reserve":reserve,"hood":hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,"practice":practice,
		"focus":focus,"lessons":lessons,"glints":glints,"rats":rats,"paid":paid,
		"visits":visits,"state":checkpoint}

func restore(path: String) -> bool:
	file = path
	var data = archive.read(path,ITEMS,LESSONS)
	if data==null:
		file = ""
		return false
	if data.is_empty():
		return true
	restore_record(data)
	return true

func restore_record(data):
	owner = data.get("owner","") if data.get("owner") is String else ""
	profession = data.get("profession","Traveller")
	stone = data.get("stone",false)
	hood = data.get("hood",false)
	body = data.get("body","human") if data.get("body") in BODIES else "human"
	worn = data.worn.duplicate()
	bag = data.bag.duplicate()
	if data.get("version",1)<4:
		worn.merge(BASICS)
		if profession=="Healer":
			add("white")
			change("white",false)
	for id in bag:
		bag[id] = int(bag[id])
	practice = int(data.practice)
	focus = data.get("focus","")
	lessons = data.get("lessons",{"Endurance":0,"Poise":0})
	for key in lessons:
		lessons[key] = int(lessons[key])
	materials = data.get("materials",{}).duplicate()
	starts = data.get("starts",{}).duplicate()
	reserve = int(data.get("reserve",0))
	exhausted = data.get("exhausted","")
	if data.get("version",1)<6:
		reserve = practice if not focus else 0
		for skill in LESSONS:
			if skill==focus or lessons[skill]>0:
				starts[skill] = level(skill)
				materials[skill] = Training.limit(profession,skill,level(skill))
		if not Training.eligible(profession,focus,lessons):
			focus = ""
	for key in materials:
		materials[key] = int(materials[key])
		if data.get("version",1)==6:
			starts[key] = maxi(0,materials[key]-2)
			if materials[key]>level(key):
				# Expand a two-lesson set in place, preserving the first lesson.
				materials[key] = Training.limit(profession,key,starts[key])
			elif not focus:
				exhausted = key
		starts[key] = int(starts[key])
	glints = int(data.get("glints",0))
	rats = int(data.get("rats",0))
	paid = data.get("paid",false)
	visits = data.get("visits",[])
	checkpoint = data.get("state",{})
	apply_training()
	if fight and checkpoint:
		var c := checkpoint
		var spot := Vector2(c.x,c.n)
		# v4 was the only release with the eastern district at this latitude.
		if data.version==4 and spot.y<3:
			spot.y += fight.motion.SOUTH
		fight.motion.point = fight.motion.resume(spot)
		var p = fight.player
		p.health = minf(c.hp,p.vitality)
		p.balance = minf(c.balance,p.capacity)
		p.cooldown = c.cooldown
		p.spirit = c.get("spirit",100)
		p.quiet = c.get("quiet",0)
		p.blow = c.get("blow",0)
		p.facing = Vector2(c.dx,c.dn).normalized()
		p.swing_direction = Vector2(c.sx,c.sn).normalized()
	return true
