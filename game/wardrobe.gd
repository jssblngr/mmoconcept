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

func rank_for(xp: int) -> int:
	return floori((sqrt(1.0+xp/5.0)-1)/2)

func apply_training():
	if fight:
		var training := rank_for(lessons.Endurance)+rank_for(lessons.Poise)
		var growth := float(training)/(100+training)
		var p = fight.player
		p.recovery = p.REGEN
		p.swing_cost = p.COST
		if profession=="Fighter":
			p.recovery += 3+4*growth
			p.swing_cost -= 2
		elif profession=="Healer":
			p.swing_cost += 1+26*growth
		fight.player.vitality = 100+8*rank_for(lessons.Endurance)
		fight.player.capacity = 100+6*rank_for(lessons.Poise)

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

func study(subject: String):
	if subject in LESSONS:
		focus = subject
		lessons[focus] += practice-lessons.Endurance-lessons.Poise
		apply_training()

func gain_for(kind: Dictionary) -> int:
	return ceili(kind.xp*maxf(0,1.0-float(practice)/kind.limit))

# A negative amount uses the ordinary diminishing gain. Shared play may keep
# less after diverting part of it to companions.
func learn(kind: Dictionary,amount:=-1) -> int:
	if kind.name=="granary rat":
		rats += 1
	var gain := gain_for(kind) if amount<0 else amount
	absorb(gain)
	return gain

func absorb(gain: int):
	practice += gain
	if focus!="":
		var prior := rank_for(lessons[focus])
		lessons[focus] += gain
		if prior<rank_for(lessons[focus]):
			apply_training()
			if fight:
				fight.log_event(focus+" deepens.")

func spoils(kind: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for id in kind.drops:
		if rolls.randf()<kind.drops[id]:
			found.append(id)
	return found

func lesson() -> String:
	if focus=="":
		return "Seek a teacher in the village."
	var xp: int = lessons[focus]
	var rank := rank_for(xp)
	var left := xp-20*rank*(rank+1)
	var progress := float(left)/(40*(rank+1))
	return focus+"   ·   "+("Nearly there" if progress>.75 else "Taking hold" if progress>.3 else "Finding your feet")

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
	return {"version":5,"body":body,"hood":hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,"practice":practice,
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
