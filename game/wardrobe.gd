extends RefCounted

const Content = preload("res://content.gd")
const Things = preload("res://things.gd")
# Items, starting clothes, shop stock, selling prices and the first wage live
# in data/items.json.
static var GOODS: Dictionary = Content.data("items")
static var BASICS: Dictionary = GOODS.basics
static var ITEMS: Dictionary = GOODS.items
static var STOCK: Dictionary = GOODS.stock
static var PRICES: Dictionary = GOODS.prices
static var FIRST_PAY: int = GOODS.first_pay
# What travellers carry things in, and how many of one good share a space.
static var BAGS: Dictionary = GOODS.bags
static var STACK: int = GOODS.stack
static var FIRST_BAG: String = GOODS.first_bag
# What can be made and kept one by one (things.gd).
static var PATTERNS: Dictionary = GOODS.patterns
const SAVE := "user://clearing-v1.json"
# Bodies a traveller may wear, in F7 order. Cosmetic only: the server stores
# the choice and shows it to others but never reads it for play. Matches the
# keys of Character.BODIES, which the server need not load to check a name.
const BODIES := ["human","human_new","elf","dwarf_m","dwarf_f","halfling_m","halfling_f","elf_m"]
# Session only. Entry, leaving the well and other replies cancel a review.
var reviewing := ""
# Also session only: what residents have already said to this traveller
# (voices.gd), when each last spoke, and the news they have been told.
var heard := {}
var greeted := {}
var told := []
var profession := "Traveller"
var stone := false
var hood := false
var body := "human"
# Left and Right are the hands (0.46). An item whose slot is Hand goes in
# either. The sword is always at the right hip and is put away while something
# else is in that hand; a Healer's moonstone needs the left.
const HANDS := ["Left","Right"]
const TORCH := "torch"
var worn := {"Mantle":"","Head":"","Shirt":BASICS.Shirt,"Pants":BASICS.Pants,"Boots":BASICS.Boots,"Left":"","Right":""}
var bag: Dictionary = GOODS.bag.duplicate()
# Which of BAGS holds it all (0.47). A larger one replaces the last.
var pack := FIRST_BAG
# Things kept one by one (things.gd): those carried, and those set down that
# nobody has taken up yet. The second stay in this traveller's record until
# somebody else's has them, so nothing is lost with a pile or a server.
var made := []
var laid := []
# Practice at each craft. Apart from practice below, which is combat's.
var crafts := {}
var practice := 0
var file := ""
# This traveller's name, for what they make. Empty in the solo game.
var who := ""
# Server only. The account that owns this character. Never sent to clients.
var owner := ""
var rolls := RandomNumberGenerator.new()
# Online clients hold only the server's view() of their traveller.
var viewing := false
var seen := {}

func change(id: String, remove: bool) -> bool:
	if id=="hood" and worn.Mantle:
		hood = not remove
		return true
	if not ITEMS.has(id) or (id=="white" and profession!="Healer"):
		return false
	var slot: String = ITEMS[id].slot
	if slot=="Hand":
		return hold(id,"" if remove else free_hand())
	if slot == "" or (remove and worn[slot]!=id) or (not remove and not bag.has(id)):
		return false
	# Changing one garment for another always fits: they trade places.
	if remove and not room_for(id):
		warn_full()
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

# Never refuses: gifts, pledges and older saves may overfill the bag. A full
# or overfull bag only stops what the traveller chooses to add (room_for).
func add(id: String):
	bag[id] = bag.get(id,0)+1

func spend(id: String,count: int):
	bag[id] -= count
	if bag[id]<=0:
		bag.erase(id)

# ---------------------------------------------------------------- the bag

func spaces() -> int:
	return BAGS[pack].spaces

# Garments take a space each. Goods share one, STACK at a time. Things for the
# hand hang at the belt and take none, so a torch can always be put away.
static func spaces_for(id: String,count: int) -> int:
	match Things.item(id).slot:
		"Hand": return 0
		"": return ceili(float(count)/STACK)
	return count

func used() -> int:
	var total := 0
	for id in bag:
		total += spaces_for(id,bag[id])
	return total+made.size()

# id: an item, or a made thing or its id. Each made thing takes a space.
func room_for(id) -> bool:
	if id is Dictionary or Things.is_id(id):
		return used()<spaces()
	var held: int = bag.get(id,0)
	var more := spaces_for(id,held+1)-spaces_for(id,held)
	return more==0 or used()+more<=spaces()

# How many of a good they carry, whatever its grades.
func holds(id: String) -> int:
	var total := 0
	for stack in Things.stacks(id):
		total += bag.get(stack,0)
	return total

# Use up goods of any grade, the roughest first. The caller checks holds().
func use_up(id: String,count: int):
	var stacks := Things.stacks(id)
	stacks.reverse()
	for stack in stacks:
		var some := mini(count,bag.get(stack,0))
		if some>0:
			spend(stack,some)
			count -= some

func carries(id: String) -> bool:
	return bag.has(id) or not thing(id).is_empty()

# What to call an item, a made thing carried, or a made thing itself.
func title_of(id) -> String:
	if id is Dictionary:
		return Things.title(id)
	return Things.title(thing(id)) if Things.is_id(id) and thing(id) else Things.titled(id)

func larger_bag() -> bool:
	return BAGS.values().any(func(b): return b.spaces>spaces())

func full_line() -> String:
	return Content.hint("satchel_full" if larger_bag() else "satchel_full_largest")

func warn_full():
	if fight:
		fight.log_event(full_line())

# ---- things kept one by one (things.gd)

# The one they carry by that id, or {}.
func thing(id: String) -> Dictionary:
	for t in made:
		if t.id==id:
			return t
	return {}

# Never refuses, like add(). A server that stopped at the wrong moment can
# leave one thing in two records (docs/crafting/goods-records.md). When both
# reach one traveller they are one again, owing no more than either did.
func receive(t: Dictionary):
	let_go(t.id)
	var twin := thing(t.id)
	if twin:
		for i in mini(twin.makers.size(),t.makers.size()):
			twin.makers[i].owed = mini(twin.makers[i].owed,t.makers[i].owed)
	else:
		made.append(t)

# Somebody else has it now.
func let_go(id: String):
	laid = laid.filter(func(t): return t.id!=id)

# Things given to them that did not fit and lie at their feet: theirs, as if
# they had set them down.
func left_lying(items: Array):
	for t in items:
		if t is Dictionary:
			let_go(t.id)
			laid.append(t)

# Nobody took it: it is in their bag again, however full that is.
func bring_back(id: String):
	for t in laid:
		if t.id==id:
			receive(t)
			if fight:
				fight.log_event("Nobody took it. You have it again: "+Things.title(t))
			return

func bring_all_back():
	for t in laid.duplicate():
		receive(t)

# Straight into another's keeping. The caller checks that both are there and
# willing, then saves the other before this one.
func hand_over(id: String,to) -> bool:
	var t := thing(id)
	if t.is_empty() or to==self or not to.room_for(t):
		return false
	made.erase(t)
	to.receive(t)
	return true

# Learn something of a craft (things.gd make and use).
func practise(craft: String,amount: int):
	if amount<=0 or craft not in Things.CRAFTS:
		return
	var before := Things.depth(crafts.get(craft,0))
	crafts[craft] = crafts.get(craft,0)+amount
	var now := Things.depth(crafts[craft])
	if now!=before and fight:
		fight.log_event("%s: the others would call you a %s now." % [craft,now.to_lower()])

# How far they have come in each craft they have tried, in a word.
func craft_words() -> Dictionary:
	if viewing:
		return seen.get("crafts",{})
	var words := {}
	for craft in Things.CRAFTS:
		if crafts.get(craft,0)>0:
			words[craft] = Things.depth(crafts[craft])
	return words

# Development, solo only: some of each to look at, or away with them again.
# Practice at the crafts is lent the same way. Returns whether they are here.
const SAMPLES := ["#000000000001","#000000000002","#000000000003"]
const SAMPLE_GOODS := {"grain+":3,"grain":4,"silk-":2}
func sample() -> bool:
	bring_all_back()
	var lent := {"Woodworking":Training.threshold(20),"Blacksmithing":Training.threshold(3)}
	if made.any(func(t): return t.id in SAMPLES):
		made = made.filter(func(t): return t.id not in SAMPLES)
		for id in SAMPLE_GOODS:
			if bag.has(id):
				spend(id,SAMPLE_GOODS[id])
		if crafts==lent:
			crafts = {}
		return false
	for id in SAMPLE_GOODS:
		bag[id] = bag.get(id,0)+SAMPLE_GOODS[id]
	if crafts.is_empty():
		crafts = lent
	var by := func(name,part,craft): return {"who":name,"account":"","part":part,"craft":craft,"owed":0}
	made.append({"id":SAMPLES[0],"pattern":"axe","grade":"","leanings":["stout","supple"],"care":"true","name":"",
		"makers":[by.call("Mara","head","Blacksmithing"),by.call("Thorn","haft","Woodworking")]})
	made.append({"id":SAMPLES[1],"pattern":"axe","grade":"+","leanings":["keen"],"care":"settled","name":"Long Patience",
		"makers":[by.call("","head","Blacksmithing"),by.call("Thorn","haft","Woodworking")]})
	made.append({"id":SAMPLES[2],"pattern":"lantern","grade":"-","leanings":[],"care":"tired","name":"",
		"makers":[by.call("Wren","","Blacksmithing")]})
	return true

# Take what fits from a pile. Returns {"taken": {id: count}, "left": [ids]}.
# A garment they already have stays where it is: nobody carries two. A made
# thing lies there whole and is told by its id once taken.
func gather(items: Array) -> Dictionary:
	var taken := {}
	var left := []
	for id in items:
		if id is Dictionary:
			if room_for(id):
				receive(id)
				taken[id.id] = 1
			else:
				left.append(id)
			continue
		var second: bool = Things.item(id).slot!="" and (bag.has(id) or worn.values().has(id))
		if second or not room_for(id):
			left.append(id)
			continue
		add(id)
		taken[id] = taken.get(id,0)+1
	return {"taken":taken,"left":left}

# Goods to leave on the ground: one, or all of a kind. Clothing stays. A
# made thing leaves the bag but not the record (laid, above).
func set_down(id: String,every: bool) -> Array:
	var t := thing(id)
	if t:
		made.erase(t)
		laid.append(t)
		return [t]
	if Things.item(id).get("slot","none") or bag.get(id,0)<=0:
		return []
	var items := []
	items.resize(bag[id] if every else 1)
	items.fill(id)
	spend(id,items.size())
	return items

# What stands between this traveller and a larger bag, or "" when it is theirs
# to have: "small", "glints" or the id of a good they are short of.
func bag_wants(id: String) -> String:
	var b: Dictionary = BAGS[id]
	if b.spaces<=spaces():
		return "small"
	for item in b.needs:
		if holds(item)<b.needs[item]:
			return item
	return "glints" if glints<b.price else ""

func buy_bag(who: String,id: String) -> bool:
	if not BAGS.has(id) or BAGS[id].seller!=who or bag_wants(id):
		return false
	glints -= BAGS[id].price
	for item in BAGS[id].needs:
		use_up(item,BAGS[id].needs[item])
	pack = id
	return true

# Take something in the Left or Right hand, or put it away with "". False when
# they have none or it is already so. One pair of hands: the left cannot hold
# a torch and a moonstone, so taking up one puts the other by.
func hold(id: String,hand: String) -> bool:
	if not ITEMS.has(id) or ITEMS[id].slot!="Hand" or (hand!="" and hand not in HANDS):
		return false
	var now := holding(id)
	if now==hand or (now=="" and not bag.has(id)):
		return false
	if now:
		worn[now] = ""
	else:
		bag[id] -= 1
		if bag[id]==0:
			bag.erase(id)
	if hand:
		if worn[hand]:
			add(worn[hand])
		worn[hand] = id
		if hand=="Left":
			stone = false
	else:
		add(id)
	return true

# Which hand something is in, or "".
func holding(id: String) -> String:
	return "Left" if worn.get("Left")==id else "Right" if worn.get("Right")==id else ""

# Where a torch goes when nobody says: the left, so the sword stays out,
# unless that hand has a moonstone in it.
func free_hand() -> String:
	return "Right" if stone else "Left"

# A Healer's moonstone in the palm, or stowed. A torch there changes hands.
func show_stone(out: bool) -> bool:
	if profession!="Healer":
		return false
	stone = out
	if out and worn.Left:
		var held: String = worn.Left
		worn.Left = ""
		if worn.Right:
			add(held)
		else:
			worn.Right = held
	return true

# What the log says once a torch has been moved.
func torch_line() -> String:
	var hand := holding(TORCH)
	if not hand:
		return "You put out your torch."
	if hand=="Right":
		return "Torch lit, in your right hand. Your sword is put away."
	return "Torch lit, in your left hand."+(" Your moonstone is stowed." if profession=="Healer" else "")

const Training = preload("res://training.gd")
const Care = preload("res://care.gd")
var materials := {}
var starts := {}
var reserve := 0
var exhausted := ""
# Hidden experience owed after choosing to depart instead of waiting for a
# Healer. Paid from later gains before any lesson or saved practice. Kept in
# the save and on the server only: never in public_record, never shown.
var debt := 0
# Untraining (0.40): how many times this traveller has been unpicked, and
# the standing they had then, which creatures still judge them by.
var unlearned := 0
var seasoned := 0.0
var former_ranks := 0
const LESSONS := ["Endurance","Poise"]
var glints := 0
var visits := []
var rats := 0
var paid := false
var focus := ""
var lessons := {"Endurance":0,"Poise":0}
var fight
var checkpoint := {}
var archive = preload("res://archive.gd").new()

# What Nib gives for one, or -1. He pays the same for every grade.
static func price_of(id: String) -> int:
	return PRICES.get(Things.plain(id),-1) if Things.item(id) else -1

func trade(who: String,id: String,count:=1) -> bool:
	if who=="factor" and price_of(id)>=0 and count>0 and bag.get(id,0)>=count:
		glints += price_of(id)*count
		spend(id,count)
		return true
	if ITEMS.has(id) and ITEMS[id].slot=="Mantle" and "pattern" not in visits:
		return false
	var price: int = STOCK.get(who,{}).get(id,-1)
	if price<0 or glints<price or bag.has(id) or worn.values().has(id) or not room_for(id):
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
	if not fight:
		return
	if viewing:
		var p = fight.player
		var stats: Dictionary = seen.get("stats",{})
		p.capacity = stats.get("capacity",p.capacity)
		p.swing_cost = stats.get("swing_cost",p.swing_cost)
		p.spirit_max = stats.get("spirit_max",p.spirit_max)
		fight.motion.passes = {}
		for way in seen.get("ways",[]):
			fight.motion.passes[way] = true
		return
	Training.apply(fight.player,profession,lessons)
	fight.player.heavy = "weighted_hilt" in visits
	if fight.player.heavy:
		fight.player.swing_cost += 6.0
	fight.motion.passes = Training.passes(lessons,fight.motion.map.ways)

# These personal milestones travel with the existing resident/errand flags.
# A raw stone never equips or enables care. Sella binds it at the pledge.
const CALLED := "moonpool_call"
const RAW_STONE := "unbound_moonstone"

func quest_hint() -> String:
	if RAW_STONE in visits:
		return "Take your moonstone to Sella at the font"
	if CALLED in visits:
		return "Find Pip on the Moonpool hill"
	return ""

# Varn takes a Traveller once they have trained a little (0.48, teachers.json
# champion). Any skills count.
func seasoned_enough() -> bool:
	return Training.ranks_in(lessons)>=Training.CHAMPION.ranks

func choose(role: String) -> bool:
	if profession!="Traveller" or role not in ["Fighter","Healer"] or role!=reviewing:
		return false
	if (role=="Healer" and RAW_STONE not in visits) or (role=="Fighter" and not seasoned_enough()):
		return false
	visits.erase(CALLED)
	visits.erase(RAW_STONE)
	profession = role
	if fight:
		fight.care.practice_patient = null
	show_stone(role=="Healer")
	if stone:
		add("white")
		change("white",false)
	reviewing = ""
	apply_training()
	return true

# Keep the original set in the archive, including old sets longer than the
# current curriculum. Recheck the useful part whenever a blend changes.
func lesson_end(skill: String) -> int:
	var left := Training.remaining(skill,lessons)
	return materials[skill] if left<0 else mini(materials[skill],level(skill)+left)

func reconcile_lessons():
	# A blend or earlier save can leave a partial lesson that no longer has
	# a benefit. Return that fraction once, preserving all completed ranks.
	if focus and lesson_end(focus)<=level(focus):
		exhausted = focus
		focus = ""
	for skill in materials:
		if Training.remaining(skill,lessons)==0:
			var kept := Training.threshold(level(skill))
			reserve += lessons[skill]-kept
			lessons[skill] = kept
	if focus and reserve>0:
		absorb(0)

func collect(id: String,skill: String) -> String:
	if id not in Training.COURSES or skill not in Training.COURSES[id].skills:
		return "I don’t teach that lesson."
	if Training.teacher(profession,skill)!=id:
		return "These lessons are for "+Training.COURSES[id].role+"s."
	if not Training.eligible(profession,skill,lessons):
		return "Finish Bram’s Fitness training first."
	var rank := level(skill)
	var limit := Training.limit(profession,skill,rank)
	var left := Training.remaining(skill,lessons)
	if left==0:
		if skill=="Fitness":
			return "You’ve mastered Fitness."
		return Training.COURSES[id].lines.done if Training.COURSES[id].skills.size()==1 else "You’ve mastered "+skill+"."
	if left>0:
		limit = mini(limit,rank+left)
	if materials.get(skill,0)>rank:
		return "You still have material. Press L to train."
	if skill not in materials and materials.size()>=Training.SLOTS:
		return "Ledger full. Press L to remove a set. You keep completed lessons but lose partial progress."
	starts[skill] = rank
	materials[skill] = limit
	lessons.get_or_add(skill,0)
	# Since 0.40 a teacher never says how many lessons a set holds.
	return "Here are fresh materials in %s. Press L and select Train to begin."%skill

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
	if action!="train" or not Training.eligible(profession,skill,lessons) or lesson_end(skill)<=level(skill):
		return false
	focus = skill
	exhausted = ""
	absorb(0)
	return true

# Hidden combat standing (training.gd). Server only; never in the record.
func standing() -> float:
	return maxf(Training.standing(lessons,reserve),seasoned)

# The unteacher (0.40, teachers.json untraining): every lesson, finished or
# begun, returns as unspent experience less a share lost for good, larger
# each time. Materials are consumed; known teachers, profession, debt and
# glints beyond the price stay. Creatures go on judging the traveller by
# the standing they had (seasoned), so unpicking never makes them easier.
# Returns the line to say; the caller checks the two steps and the place.
func unlearn() -> String:
	var u: Dictionary = Training.UNTRAINING
	var pool := 0
	for skill in lessons:
		pool += int(lessons[skill])
	if pool<=0:
		return u.nothing
	if glints<u.price:
		return u.poor
	var lost := ceili(pool*lost_share())
	former_ranks = yard_ranks()
	seasoned = maxf(seasoned,snappedf(standing(),.01))
	glints -= int(u.price)
	reserve += pool-lost
	practice -= lost
	lessons = {"Endurance":0,"Poise":0}
	materials.clear()
	starts.clear()
	focus = ""
	exhausted = ""
	unlearned += 1
	apply_training()
	if fight:
		var p = fight.player
		p.health = minf(p.health,p.vitality)
		p.spirit = minf(p.spirit,p.spirit_max)
		p.balance = minf(p.balance,p.capacity)
	return u.done

# The share lost the next time this traveller is unpicked.
func lost_share() -> float:
	var u: Dictionary = Training.UNTRAINING
	return minf(u.lost_most,u.lost+u.lost_more*unlearned)

# Mill rats teach the first few dozen actual ranks, irrespective of class.
# Include what the reserve could buy and keep the pre-untraining floor.
func yard_ranks() -> int:
	var total := Training.rank(reserve)
	for skill in lessons:
		total += level(skill)
	return maxi(former_ranks,total)

func yard_share(kind: Dictionary) -> float:
	return clampf((kind.training_ranks-yard_ranks())/5.0,0.0,1.0)

# What one kill of this creature teaches now (before any debt is paid).
# Since 0.39 it fades with standing instead of stopping at a fixed amount
# of practice; practice is kept only as a record of all experience earned.
func gain_for(kind: Dictionary) -> int:
	if kind.has("training_ranks"):
		return roundi(kind.xp*yard_share(kind))
	return roundi(kind.xp*Training.teaching(standing(),kind.lesson))

# Of a companion's share from this creature, the fraction that reaches me.
func share_of(kind: Dictionary) -> float:
	if kind.has("training_ranks"):
		return yard_share(kind)
	return Training.reaching(standing(),kind.lesson)

# The four below (0.48) serve world.gd award(). Mill rats go by ranks, with
# as many again before a helper's blows stop teaching anyone.
# How far my blows still show a learner something: 1 near the creature's own
# measure, 0 well past it.
func example_of(kind: Dictionary) -> float:
	if kind.has("training_ranks"):
		return clampf(2.0-float(yard_ranks())/kind.training_ranks,0.0,1.0)
	return Training.example(standing(),kind.lesson)

# How much of it I can take in when others did the fighting.
func grasp_of(kind: Dictionary) -> float:
	return 1.0 if kind.has("training_ranks") else Training.grasp(standing(),kind.lesson)

# How far past it I am: 0 while it teaches me fully, 1 when it has nothing left.
func outgrown(kind: Dictionary) -> float:
	return 1.0-(yard_share(kind) if kind.has("training_ranks") else minf(1.0,Training.teaching(standing(),kind.lesson)))

# The log line for my kill: defeat, little or slaughter, in words only.
func kill_line(kind: Dictionary) -> String:
	var lines: Dictionary = Content.data("creatures").get("kill_lines",{})
	var key := "defeat"
	var gain := gain_for(kind)
	if gain<=0:
		key = "slaughter"
	elif gain<kind.xp*Training.STANDING.little_below:
		key = "little"
	var line: String = lines.get(key,"The {name} falls.")
	return line.format({"name":kind.name})

# A negative amount uses the ordinary diminishing gain. Shared play may keep
# less after diverting part of it to companions.
func learn(kind: Dictionary,amount:=-1) -> int:
	# Kinds marked errand in creatures.json count toward the host's wage.
	if kind.get("errand",false):
		rats += 1
	var gain := gain_for(kind) if amount<0 else amount
	return absorb(gain)

func warn_exhausted():
	if fight:
		fight.log_event(exhausted+" training material exhausted.")

# Choosing to depart. A Healer's raise never comes here. The price is part of
# the next lesson in the skill being trained, or in the most advanced skill,
# or a small flat amount for a traveller with nothing trained. Completed
# lessons are untouched. Returns what was added.
func owe() -> int:
	var rule: Dictionary = Training.DEPARTURE
	if rule.fraction<=0 or rule.cap<=0:
		return 0
	var skill := focus
	if not skill:
		for key in lessons:
			if level(key)>0 and (not skill or level(key)>level(skill)):
				skill = key
	var add: int = rule.untrained
	var most: int = rule.untrained
	if skill:
		var next := Training.threshold(level(skill)+1)-Training.threshold(level(skill))
		add = roundi(rule.fraction*next)
		most = roundi(rule.cap*next)
	var before := debt
	debt = maxi(debt,mini(debt+add,most))
	return debt-before

func absorb(gain: int) -> int:
	if debt>0 and gain>0:
		# Paying the debt adds nothing to practice or standing, so departing
		# costs time, never what creatures still have to teach.
		var paid_now := mini(debt,gain)
		debt -= paid_now
		gain -= paid_now
		if debt==0 and fight:
			fight.log_event(Training.DEPARTURE.on_cleared)
		if gain==0:
			return 0
	if exhausted:
		if gain>0:
			warn_exhausted()
		return 0
	if not focus:
		practice += gain
		reserve += gain
		return gain
	var prior := level(focus)
	var end := lesson_end(focus)
	var room := maxi(0,Training.threshold(end)-lessons[focus])
	# Saved practice already belongs to the traveller. Only fresh earnings
	# can overflow. A full set leaves the surplus for the next selection.
	var draw := mini(reserve,room)
	var earned := mini(gain,room-draw)
	practice += earned
	reserve -= draw
	lessons[focus] += draw+earned
	var studied := focus
	if prior<level(focus):
		apply_training()
		if level(focus)==end:
			exhausted = focus
			focus = ""
			warn_exhausted()
			if reserve>0 and fight:
				fight.log_event("Saved practice remains. Choose another lesson.")
		elif fight:
			fight.log_event(focus+" lesson completed.")
		if studied in Training.BLENDS:
			reconcile_lessons()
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
	fight.judge = kill_line
	apply_training()

func save() -> bool:
	if file=="":
		return true
	if fight:
		var p = fight.player
		var point: Vector2 = fight.motion.point
		# Retain a zero pulse timer for readers of the original v3 format.
		checkpoint = {"x":point.x,"n":point.y,"storey":fight.motion.storey,"dx":p.facing.x,"dn":p.facing.y,
			"spirit":p.spirit,"quiet":p.quiet,"pulse":0.0,"blow":Care.depth(p) if p.health<=0 else p.blow,
			"hp":p.health,"balance":p.balance,"cooldown":p.cooldown,
			"sx":p.swing_direction.x,"sn":p.swing_direction.y}
	return archive.write(file,record())

func record() -> Dictionary:
	var data := public_record()
	if former_ranks:
		data.former_ranks = former_ranks
	if owner:
		data.owner = owner
	# Written only while owed, so a traveler in good standing saves as before.
	if debt>0:
		data["debt"] = debt
	# Likewise only once it has been replaced (0.47).
	if pack!=FIRST_BAG:
		data["pack"] = pack
	return data

# Words for how far a set of materials has gone, in ledger order (0.40).
# Since 0.40 the ledger shows these instead of counts of lessons.
const BANDS := ["Fresh materials","Begun","Well along","Last lesson","Spent"]

# One row per set of materials: [skill, teacher id, band]. Band indexes
# BANDS; 5 means nothing more to learn in this skill.
# Online clients receive these rows instead of experience and lessons.
func ledger_rows() -> Array:
	if viewing:
		return seen.get("rows",[])
	var rows := []
	for skill in materials:
		var rank := level(skill)
		var end := lesson_end(skill)
		var size: int = end-starts.get(skill,rank)
		var left: int = end-rank
		var band := 4
		if left>0:
			if rank<=starts.get(skill,rank):
				band = 0
			elif left==1:
				band = 3
			else:
				band = 2 if 2*(size-left)>=size else 1
		elif Training.remaining(skill,lessons)==0:
			band = 5
		rows.append([skill,Training.teacher(profession,skill),band])
	return rows

# Has this traveller learned anything at all (from creatures or lessons)?
func learned() -> bool:
	return seen.get("learned",false) if viewing else practice>0

# The skills in which they have finished a lesson, by name only (0.47). The
# log said so each time; how far each has gone stays hidden.
func known() -> Array:
	if viewing:
		return seen.get("known",[])
	var names := lessons.keys().filter(func(skill): return level(skill)>0)
	names.sort()
	return names

# Orris's one wage is due.
func wage_due() -> bool:
	return seen.get("wage",false) if viewing else rats>=3 and not paid

# What the owner's own client is told (0.40). Only what the interface shows,
# in the form it shows it: no experience, practice, saved experience, lesson
# counts, debt, standing or ranks. The three bar maxima are sent because the
# gauges and movement prediction draw them. tests/wire.gd audits this.
func view() -> Dictionary:
	var stats := {}
	if fight:
		var p = fight.player
		stats = {"capacity":p.capacity,"swing_cost":p.swing_cost,"spirit_max":p.spirit_max}
	return {"body":body,"hood":hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,
		"made":made.map(Things.shown),"crafts":craft_words(),
		"pack":pack,"glints":glints,"visits":visits,"focus":focus,"exhausted":exhausted,"paid":paid,
		"learned":practice>0,"known":known(),"wage":wage_due(),"rows":ledger_rows(),"stats":stats,
		"ways":fight.motion.passes.keys() if fight else []}

# Online clients only. Never used by the server or solo play.
func restore_view(data: Dictionary):
	viewing = true
	seen = data
	profession = data.get("profession","Traveller")
	stone = data.get("stone",false)
	hood = data.get("hood",false)
	body = data.get("body","human") if data.get("body") in BODIES else "human"
	worn = data.get("worn",worn).duplicate()
	bag = data.get("bag",{}).duplicate()
	for id in bag:
		bag[id] = int(bag[id])
	made = data.get("made",[]).duplicate(true)
	pack = data.get("pack",FIRST_BAG) if BAGS.has(data.get("pack")) else FIRST_BAG
	glints = int(data.get("glints",0))
	visits = data.get("visits",[])
	focus = data.get("focus","")
	exhausted = data.get("exhausted","")
	paid = data.get("paid",false)
	materials.clear()
	for row in ledger_rows():
		materials[row[0]] = 0
	apply_training()

# The saved record (also kept by tests). Never sent to a client since 0.40.
func public_record() -> Dictionary:
	return {"version":archive.NEWEST,"unlearned":unlearned,"seasoned":seasoned,"body":body,"starts":starts,"exhausted":exhausted,"materials":materials,"reserve":reserve,"hood":hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,"made":made,"laid":laid,"crafts":crafts,"practice":practice,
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
	# Before 14 nothing was kept one by one, goods had no grades and there
	# were no crafts. What was lying about when the game last closed is theirs.
	made = []
	laid = []
	crafts = {}
	if data.get("version",1)>=14:
		for t in data.made+data.laid:
			made.append(Things.tidy(t))
		for craft in data.crafts:
			crafts[craft] = int(data.crafts[craft])
	pack = data.get("pack",FIRST_BAG) if BAGS.has(data.get("pack")) else FIRST_BAG
	if data.get("version",1)<4:
		worn.merge(BASICS)
		if profession=="Healer":
			add("white")
			change("white",false)
	if data.get("version",1)<12:
		# Before 0.46 nobody had hands to hold things in, or a torch.
		worn.merge({"Left":"","Right":""})
		if not bag.has(TORCH):
			add(TORCH)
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
	# Archives before 8 carry no debt.
	debt = int(data.get("debt",0))
	# Archives before 10 were never unpicked.
	unlearned = int(data.get("unlearned",0))
	seasoned = float(data.get("seasoned",0.0))
	# Before 13 standing was the weighted ranks themselves.
	if data.get("version",1)<13:
		seasoned = snappedf(Training.measure(seasoned),.01)
	former_ranks = int(data.get("former_ranks",0))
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
	reconcile_lessons()
	glints = int(data.get("glints",0))
	rats = int(data.get("rats",0))
	paid = data.get("paid",false)
	visits = data.get("visits",[])
	checkpoint = data.get("state",{})
	apply_training()
	if fight and checkpoint:
		var c := checkpoint
		var spot := Vector2(c.x,c.n)
		# Before 11 every place was on the retired Kettlewick/Tallowquay maps:
		# wake at Pebblewick's font with everything else kept.
		if data.version<11:
			spot = fight.motion.START
		fight.motion.point = fight.motion.resume(spot,int(c.get("storey",0)) if data.version>=11 else 0)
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
