extends RefCounted

const Content = preload("res://content.gd")
const Guise = preload("res://guise.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Earth = preload("res://earth.gd")
const Refuge = preload("res://refuge.gd")
const Barley = preload("res://barley.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Strays = preload("res://strays.gd")
const Sunfire = preload("res://sunfire.gd")
const Named = preload("res://named.gd")
const Amulet = preload("res://amulet.gd")
const Weapons = preload("res://weapons.gd")
const Torch = preload("res://torch.gd")
const Tools = preload("res://tools.gd")
# Items, starting clothes, shop stock, selling prices and the first wage live
# in data/items.json.
static var GOODS: Dictionary = Content.data("items")
static var BASICS: Dictionary = GOODS.basics
static var ITEMS: Dictionary = GOODS.items
static var STOCK: Dictionary = GOODS.stock
static var PRICES: Dictionary = GOODS.prices
# How many of a good that price is for, where it is not for one (0.84.1).
static var LOTS: Dictionary = GOODS.lots
static var PARCELS: Dictionary = GOODS.parcels   # and what a shop hands over so many of at once
static var FIRST_PAY: int = GOODS.first_pay
static var ERRAND_PAY: int = GOODS.errand_pay
# What travellers carry things in, and how many of one good share a space.
static var BAGS: Dictionary = GOODS.bags
static var STACK: int = GOODS.stack
# Rods better than the borrowed one (0.84, angling.gd), and what they cost.
static var RODS: Dictionary = GOODS.get("rods",{})
static var FIRST_BAG: String = GOODS.first_bag
# The parts of the world map a traveller can own (0.55, data/maps.json).
static var CHARTS: Dictionary = Content.data("maps").charts
const SAVE := "user://clearing-v1.json"
# Bodies a traveller may have: the painted figures (painted.gd CAST, which the
# server need not load to check a name), in the order the development panel steps through them.
# Cosmetic only: the server stores the choice and shows it to others but never
# reads it for play. Append only: snapshots send a place in this list.
const BODIES := ["human_m","human_f","elf_m","elf_f","dwarf_m","dwarf_f","halfling_m","halfling_f",
	"zo_m","zo_f","thoom_m","thoom_f","fen_m","fen_f","cloaked","gamemaster"]
# Two figures are nobody's choice, and nobody can tell who is in them. The hooded
# traveller is who everyone is aboard ship until they choose (voyage/voyage.gd). The
# other is a game master's (docs/lore.md), and only the host can put it on somebody
# (server/admin.gd cloak).
const HOODED := "cloaked"
const MASTER := "gamemaster"
const VEILED := [HOODED,MASTER]
const PERSON := "human_m"
# Before 0.58 travellers wore bodies made of pieces. Each becomes the painted
# figure of the same people.
const FORMER := {"human":"human_m","human_new":"human_m","elf":"elf_f"}

static func body_of(saved) -> String:
	var found: String = FORMER.get(saved,saved) if saved is String else PERSON
	return found if found in BODIES else PERSON

# Everything a traveller may choose to be.
static func chosen(id) -> bool:
	return id is String and id in BODIES and id not in VEILED

# The passage from the mainland (0.58): how far a new traveller has come. Empty
# once ashore, and for everyone who arrived before there was a ship.
#   stage  a place in STAGES
#   sex    "", "m" or "f", from the washroom
#   people "", or human, elf, dwarf, halfling, zo, thoom, fen, from the mess
#   rats   how many are dealt with
#   guise  their colours and pattern, from the barber's mirror (0.60, guise.gd)
const STAGES := ["wake","mess","barber","captain","rats","report","bunk","port"]
const PEOPLES := ["human","elf","dwarf","halfling","zo","thoom","fen"]
static var PASSAGE: Dictionary = Content.data("voyage")
static var RATS: int = PASSAGE.rats
static var CAPTAINS_PAY: int = PASSAGE.pay
var voyage := {}
# Whether the captain has already paid them off, which happens once.
var sailed := false
# The weapon in their hand (weapons.gd). Travellers from before 0.76 have a sword,
# whoever has landed since the captain's dagger.
var blade := "Sword"
const BLADES := Weapons.OWNED
# Every weapon that is theirs, the first one first (0.83). They hang ready on them
# and take no room. There are only two so far that anybody could have; with a third
# it has to be settled what is at the hip, what on the back and what in the satchel.
var arms := ["Sword"]

# A save's or the server's word for them.
static func armoury(saved,held: String) -> Array:
	var out := []
	for id in saved if saved is Array else []:
		if id in BLADES and id not in out:
			out.append(id)
	if held not in out:
		out.push_front(held)
	return out

# Take one of their own in hand. What else is in that hand goes, but for a light
# if the other has room for it. False when it is there already, or not theirs.
func draw(id: String) -> bool:
	if viewing or id not in arms:
		return false
	if id==wielded() and not worn.Right and not in_hands() and not sheathed:
		return false
	if fight:
		fight.player.sheathed = false
	if worn.Right:
		var held: String = worn.Right
		worn.Right = ""
		if worn.Left=="" and not stone:
			worn.Left = held
		else:
			add(held)
	put_by()
	if id!=wielded():
		lent = ""
		blade = id
		apply_training()
		if fight:
			Weapons.change(fight.player)
	return true

# The one that comes next, or "" for somebody with only one.
func other_arm() -> String:
	return arms[(arms.find(wielded())+1)%arms.size()] if arms.size()>1 or lent else ""

func buy_arm(who: String,id: String) -> bool:
	if viewing or id not in Weapons.sold_by(who) or id in arms:
		return false
	var price: int = Weapons.of(id).sold[who].price
	if glints<price:
		return false
	glints -= price
	arms.append(id)
	draw(id)
	return true
# A weapon tried out (coast.gd try_weapon): development, solo only. It is never
# saved or sent, and nothing the server does ever sets it. practised: as somebody
# would hold it who has all the training it asks for.
var lent := ""
var practised := true

func wielded() -> String:
	return lent if lent else blade

# Returns what is said of it.
func lend(id: String,as_practised: bool) -> String:
	if viewing or not Weapons.ALL.has(id):
		return ""
	var sits := 1.0 if as_practised else Weapons.fit(id,lessons,birth())
	if sits<0:
		return Weapons.of(id).refused
	if Weapons.two_handed(id):
		for hand in HANDS:
			if worn[hand]:
				hold(worn[hand],"")
		stone = false
	elif worn.Right:
		hold(worn.Right,"")
	free_both()
	lent = "" if id==blade else id
	practised = as_practised
	apply_training()
	if fight:
		fight.player.sheathed = false
		Weapons.change(fight.player)
	return Weapons.of(id).badly if sits<1 else Weapons.of(id).taken

# Something else is wanted in a hand that a tool or a big weapon needs.
func free_both():
	put_by()
	if lent and Weapons.two_handed(lent):
		lent = ""
		apply_training()
		if fight:
			Weapons.change(fight.player)
# Who a game master is underneath.
var under := ""
# The colours and pattern chosen at the barber's mirror (0.60, guise.gd). Like
# the body it is only a picture. It stays with them under a hood.
var guise: Array = Guise.plain(PERSON)

# What others see of it.
func shown_guise() -> Array:
	return Guise.PLAIN if body in VEILED else guise

static func embark() -> Dictionary:
	return {"stage":0,"sex":"","people":"","rats":0,"guise":Guise.PLAIN.duplicate()}

# A client's or a save's word for how far they have come, or nothing.
static func passage(d) -> Dictionary:
	# Bookmarks from 0.58 say nothing of a guise.
	if not d is Dictionary or d.size()!=(5 if d.has("guise") else 4):
		return {}
	for key in ["stage","rats"]:
		if not (d.get(key) is float or d.get(key) is int) or d[key]!=floorf(d[key]):
			return {}
	if d.stage<0 or d.stage>=STAGES.size() or d.rats<0 or d.rats>RATS:
		return {}
	if not d.get("sex") in ["","m","f"] or not (d.get("people") is String and (d.people=="" or d.people in PEOPLES)):
		return {}
	# Nobody is further on than what they have chosen allows.
	if (d.stage>=1 and d.sex=="") or (d.stage>=2 and d.people==""):
		return {}
	return {"stage":int(d.stage),"sex":d.sex,"people":d.people,"rats":int(d.rats),"guise":Guise.tidy(choice(d),d.get("guise"))}

static func choice(v: Dictionary) -> String:
	return v.people+"_"+v.sex if v.get("people","") and v.get("sex","") else ""

# Down the gangway: who they chose to be, for good, with what the captain gave
# them. The same for everyone, whatever a client says happened on the way.
# births: whether somebody who lands here is one of their people from now on
# (0.82, peoples.json). It is a mark among their visits, and stays.
func land(as_body: String,as_guise = null,births:=false) -> bool:
	if voyage.is_empty() or not chosen(as_body):
		return false
	body = as_body
	guise = Guise.tidy(as_body,as_guise)
	under = ""
	if not sailed:
		blade = Weapons.FIRST
		arms = [blade]
		glints += CAPTAINS_PAY
		# A newcomer is seen in their own plain clothes (the creator, 24 December).
		geared = true
		# Nobody ever gave a Halfling or a Frosk boots.
		if barred(worn.Boots,body):
			worn.Boots = ""
	put_by_barred()
	sailed = true
	voyage = {}
	var newly: bool = births and Training.BORN not in visits
	if newly:
		visits.append(Training.BORN)
	apply_training()
	if newly and fight:
		# Rested, with as much Health as they have now, more or less than before.
		fight.player.health = fight.player.vitality
		fight.player.balance = fight.player.capacity
		fight.player.spirit = fight.player.spirit_max
	return true

# What they were born with, and who they were born to be is the body they have. {}
# for everybody who landed before 0.82.
func birth() -> Dictionary:
	return Training.birth(visits,body,under)

# Somebody from before who could cross once more, to choose again and be born to
# their people. births as in land.
func could_cross(births: bool) -> bool:
	return births and voyage.is_empty() and Training.BORN not in visits

# Back aboard, already in port, with every door open: the host's way to let
# somebody choose again (server/admin.gd sail).
func sail_again() -> bool:
	if voyage:
		return false
	var now := under if chosen(under) else body if chosen(body) else PERSON
	voyage = {"stage":STAGES.size()-1,"sex":now.right(1),"people":now.left(-2),"rats":RATS,"guise":Guise.tidy(now,guise)}
	sailed = true
	return true

# What a game master looks like, over who they are, or off again. Only a look.
func cloak(on: bool) -> bool:
	if on==(body in VEILED):
		return false
	if on:
		under = body
		body = MASTER
	else:
		body = under if chosen(under) else PERSON
		under = ""
	return true
static func outfit_line(gear: bool) -> String:
	return "You show the clothes you wear." if gear else "You show your people’s own outfit."

# Session only. Entry, leaving the well and other replies cancel a review.
var reviewing := ""
# Also session only: what residents have already said to this traveller
# (voices.gd), when each last spoke, and the news they have been told.
var heard := {}
var greeted := {}
# The night on which somebody's own moonlight led them over the lagoon. Not saved.
var led := Moonlight.NEVER
var told := []
# What they have fetched for people in Pebblewick and for whom, each with the
# day of the world it was (0.62, needs.gd), and how many odd things each has
# let slip to them.
var errands := Needs.blank()
var slips := {}
# How far their coal has woken (0.62, coal.gd), or -1 without one. A client
# is told only what to call it.
var coal := Coal.NONE
var coal_called := ""
# Whether their ember is out (0.62, coal.gd put_out).
var dark := false
# What moonlight they have (moonlight.gd). view() tells a client nothing of it
# until they can call it up themselves, and then only whether it is on and whether
# they are cold.
var moon := Moonlight.blank()
# What they have borrowed, and what they owe for it (loan.gd). view() tells a client
# which it has now and which it owes, and no seconds.
var loan := Loan.blank()
# Which of the lost lights they have brought home (strays.gd).
var strays := Strays.blank()
# How far they are with the Sun's fire, and whether it burns on their torch (sunfire.gd).
var fire := Sunfire.blank()

func borrowed() -> String:
	return seen.get("loan",[""])[0] if viewing else loan.on

func owing(id: String) -> bool:
	return id in seen.get("loan",["",[]])[1] if viewing else Loan.owes(self,id)

func own_light() -> bool:
	return seen.has("light") if viewing else Moonlight.owns(self)

func lit_up() -> bool:
	return seen.get("light",[false])[0] if viewing else moon.on

# Whether they have a sun ember of their own. A Healer has, and so has a Fighter
# who asked Sella for a coal and lit it.
func has_ember() -> bool:
	return profession=="Healer" or profession=="Fighter" and Coal.LIT in visits

# How bright it burns, 0 to 1: how it looks in the hand and how well it mends
# (care.gd). It goes by what they have learned (training.gd bright).
func ember() -> float:
	return 0.0 if dark or not has_ember() else fight.player.ember if fight else 1.0

func ember_title() -> String:
	return "Dark ember" if dark else "Dim ember" if ember()<Coal.BRIGHT else "Sun ember"
var profession := "Traveller"
var stone := false
var hood := false
var body := PERSON
# Whether others see the clothes they wear, or the outfit their people are painted
# in (0.66, docs/clothing.md). Changing a garment shows it.
var geared := false
# Left and Right are the hands (0.46). An item whose slot is Hand goes in
# either. The sword is always at the right hip and is put away while something
# else is in that hand; a Healer's ember needs the left.
const HANDS := ["Left","Right"]
# What others see on them. A client is told of nothing else that is worn.
const SEEN := ["Mantle","Head","Shirt","Pants","Boots","Gloves"]
const TORCH := Torch.ITEM
# Seconds the torch they have begun has burned (0.93, torch.gd): the one in their hand,
# or the first they will light again. A client is told only how it looks (view).
var burned := 0.0
var hurried := {}            # development, solo only (torch.gd hurry). Never saved

# All they have, lit or not.
func torches() -> int:
	return int(bag.get(TORCH,0))+int(holding(TORCH)!="")

func torch_stage() -> int:
	return maxi(Torch.FRESH,Torch.WORDS.find(seen.get("torch",""))) if viewing else Torch.stage(burned)

# What the one in their hand gives (torch.gd), or nothing.
func torch_gives() -> float:
	return Torch.gives(burned) if holding(TORCH) else 0.0

# And as others are told of it.
func torch_told() -> float:
	return Torch.told(torch_gives(),fire.hers)

# What goes on the hook of their rod (0.113, tools.gd): bread, which is always there,
# or some bait or a lure of theirs, for as long as they have any.
var hook := Tools.BREAD

func on_hook() -> String:
	return hook if bag.get(hook,0)>0 else Tools.BREAD

# What is in both their hands, a rod or a bow, or "". It stays in the satchel as well.
func in_hands() -> String:
	if not fight:
		return ""
	return Tools.PRACTICE if fight.archery and fight.archery.bow else fight.player.tool

# Whether it is theirs, wherever it is.
func owns(id: String) -> bool:
	return bag.has(id) or chest.has(id) or worn.values().has(id)

# Whether they can do with no more of something that is worn or held. Nobody goes
# about with two of a garment, but a few torches hang at the belt.
func has_enough(id: String) -> bool:
	return torches()>=Torch.AT_BELT if id==TORCH else ITEMS[id].slot!="" and (bag.has(id) or worn.values().has(id))
var worn := {"Mantle":"","Head":"","Shirt":BASICS.Shirt,"Pants":BASICS.Pants,"Boots":BASICS.Boots,"Left":"","Right":"","Neck":"","Gloves":""}
# Development, solo only (coast.gd try_clothes): every garment there is can be put on
# from the character page, whoever has it. It is never saved or sent, and what they
# really wear and own stays as it is.
var trying := false
var tried := {}
var unseen := [false,false]     # whether their own clothes and their hood showed before
# And the body they do it in, which solo play can change for a look.
var shown_body := ""

func fitting() -> String:
	return shown_body if trying and shown_body else body

# What is on them, by place: what they wear, or what they are trying on.
func outfit() -> Dictionary:
	if not trying:
		return worn
	var out := worn.duplicate()
	out.merge(tried,true)
	return out

func try_on(on: bool):
	var was := trying
	trying = on and not viewing
	tried = {}
	if trying and not was:
		unseen = [geared,hood]
		geared = true
		hood = false
	elif was and not trying:
		geared = unseen[0]
		hood = unseen[1]

# ---- who can wear what (data/items.json barred, only, band)

static var BARRED: Dictionary = GOODS.barred

# Why somebody with this body can't wear something, a key of data/hints.json, or "".
static func barred(id: String,as_body: String) -> String:
	var item: Dictionary = ITEMS.get(id,{})
	if item.get("only","") and as_body.right(1)!=item.only:
		return "not_your_cut"
	if not item.get("band",false) and as_body.left(-2) in BARRED.get(item.get("slot",""),[]):
		return {"Boots":"no_boots","Head":"no_hats"}.get(item.slot,"not_your_cut")
	return ""

# Whatever is on them that nobody of their people can wear goes back in the bag.
func put_by_barred():
	for slot in SEEN:
		if worn.get(slot,"") and barred(worn[slot],under if chosen(under) else body):
			add(worn[slot])
			worn[slot] = ""
			hood = hood and slot!="Mantle"
var bag: Dictionary = GOODS.bag.duplicate()
# Which of BAGS holds it all (0.47). A larger one replaces the last.
var pack := FIRST_BAG
# What lies in their sea chest (0.73, sea_chest.gd), which came off the ship with
# them: item id to how many, like the bag.
var chest := {}
# Maps bought or earned, by id, besides those everyone starts with.
var charts := []
var practice := 0
var file := ""
# Server only. The account that owns this character. Never sent to clients.
var owner := ""
var rolls := RandomNumberGenerator.new()
# Online clients hold only the server's view() of their traveller.
var viewing := false
var seen := {}

func change(id: String, remove: bool) -> bool:
	if id=="hood" and worn.Mantle and not ITEMS[worn.Mantle].has("cut"):
		hood = not remove
		return true
	if not ITEMS.has(id) or Tools.is_one(id) or (id=="white" and profession!="Healer"):
		return false
	var slot: String = ITEMS[id].slot
	if slot=="Hand":
		return hold(id,"" if remove else free_hand())
	if not remove and barred(id,fitting()):
		return false
	if trying and slot in SEEN:
		tried[slot] = "" if remove else id
		return true
	if slot == "" or (remove and worn[slot]!=id) or (not remove and not bag.has(id)):
		return false
	# Changing one garment for another always fits: they trade places.
	if remove and not room_for(id):
		warn_full()
		return false
	if worn[slot] != "":
		add(worn[slot])
	worn[slot] = "" if remove else id
	geared = true
	if slot=="Mantle" and remove:
		hood = false
	if not remove:
		bag[id] -= 1
		if bag[id] == 0:
			bag.erase(id)
	if slot==Named.NECK:
		apply_training()             # the one thing worn that does something
	return true

# Never refuses: gifts, pledges and older saves may overfill the bag. A full
# or overfull bag only stops what the traveller chooses to add (room_for).
func add(id: String):
	bag[id] = bag.get(id,0)+1
	if id==TORCH and holding(TORCH)=="":
		Sunfire.lose(self)       # put out, and lit again it is an ordinary one

func spend(id: String,count: int):
	bag[id] -= count
	if bag[id]<=0:
		bag.erase(id)
		if in_hands()==id:
			put_by()

# ---------------------------------------------------------------- the bag

func spaces() -> int:
	return BAGS[pack].spaces

# How many of something share a space: STACK, but for what comes in a tin.
static func stack(id: String) -> int:
	return ITEMS[id].get("stack",STACK)

# Garments and tools take a space each, and a tool takes it in the hands as well.
# Goods share one, so many at a time. Things for the hand hang at the belt and take
# none, so a torch can always be put away.
static func spaces_for(id: String,count: int) -> int:
	match ITEMS[id].slot:
		"Hand": return 0
		"": return ceili(float(count)/stack(id))
	return count

# How many spaces a lot of things fill, in a bag or in the sea chest.
static func filled(things: Dictionary) -> int:
	var total := 0
	for id in things:
		total += spaces_for(id,things[id])
	return total

func used() -> int:
	return filled(bag)

# How many more of something fit among other things, in so much room.
static func fits(things: Dictionary,id: String,room: int) -> int:
	var free := maxi(0,room-filled(things))
	match ITEMS[id].slot:
		"Hand": return maxi(0,Torch.AT_BELT-things.get(id,0))
		"": return posmod(-things.get(id,0),stack(id))+free*stack(id)
	return free

func room_for(id: String) -> bool:
	var held: int = bag.get(id,0)
	var more := spaces_for(id,held+1)-spaces_for(id,held)
	return more==0 or used()+more<=spaces()

# Room for as many as a shop sells at a time.
func room_to_buy(id: String) -> bool:
	return room_for(id) if parcel(id)==1 else fits(bag,id,spaces())>=parcel(id)

static func parcel(id: String) -> int:
	return PARCELS.get(id,1)

func larger_bag() -> bool:
	return BAGS.values().any(func(b): return b.spaces>spaces())

func full_line() -> String:
	return Content.hint("satchel_full" if larger_bag() else "satchel_full_largest")

func warn_full():
	if fight:
		fight.log_event(full_line())

# Take what fits from a pile. Returns {"taken": {id: count}, "left": [ids]}.
# A garment or a tool they already have stays where it is: nobody carries two.
func gather(items: Array) -> Dictionary:
	var taken := {}
	var left := []
	for id in items:
		if has_enough(id) or not room_for(id):
			left.append(id)
			continue
		add(id)
		taken[id] = taken.get(id,0)+1
	return {"taken":taken,"left":left}

# Goods to leave on the ground: one, or all of a kind. Clothing and tools stay, and a
# necklace may go to somebody else (named.gd), but a moonstone amulet is nobody else's.
func set_down(id: String,every: bool) -> Array:
	if not ITEMS.has(id) or ITEMS[id].slot not in ["",Named.NECK] or id==Amulet.ITEM or bag.get(id,0)<=0:
		return []
	var items := []
	items.resize(bag[id] if every else 1)
	items.fill(id)
	spend(id,items.size())
	return items

# Something of theirs that nobody took comes back, however full the bag. True if it
# is in there, false if they have another by now: then it is in their sea chest.
func recover(id: String) -> bool:
	if ITEMS[id].slot and (bag.has(id) or worn.values().has(id)):
		chest[id] = chest.get(id,0)+1
		return false
	add(id)
	return true

# What stands between this traveller and a larger bag, or "" when it is theirs
# to have: "small", "glints" or the id of a good they are short of.
func bag_wants(id: String) -> String:
	var b: Dictionary = BAGS[id]
	if b.spaces<=spaces():
		return "small"
	for item in b.needs:
		if bag.get(item,0)<b.needs[item]:
			return item
	return "glints" if glints<b.price else ""

func buy_bag(who: String,id: String) -> bool:
	if not BAGS.has(id) or BAGS[id].seller!=who or bag_wants(id):
		return false
	glints -= BAGS[id].price
	for item in BAGS[id].needs:
		spend(item,BAGS[id].needs[item])
	pack = id
	return true

# ---------------------------------------------------------------- maps

func buy_rod(who: String,id: String) -> bool:
	if not RODS.has(id) or RODS[id].seller!=who or owns(id) or glints<RODS[id].price or not room_for(id):
		return false
	glints -= RODS[id].price
	add(id)
	return true

func has_chart(id: String) -> bool:
	return CHARTS.has(id) and (CHARTS[id].start or id in charts)

# Every map they own, in the order of maps.json.
func owned_charts() -> Array:
	return CHARTS.keys().filter(has_chart)

func buy_chart(who: String,id: String) -> bool:
	if not CHARTS.has(id) or CHARTS[id].seller!=who or has_chart(id) or glints<CHARTS[id].price:
		return false
	glints -= CHARTS[id].price
	charts.append(id)
	return true

# Maps that come with someone's pay and have not been handed over. Anyone
# paid before 0.55 can still ask for theirs.
func charts_due(who: String) -> Array:
	return CHARTS.keys().filter(func(id): return CHARTS[id].given_by==who and not has_chart(id)) if paid else []

# Take something in the Left or Right hand, or put it away with "". False when
# they have none or it is already so. One pair of hands: the left cannot hold
# a torch and an ember, so taking up one puts the other by.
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
		free_both()
	else:
		add(id)
	return true

# The sword goes away and leaves the right hand empty, or comes out again. Whatever
# else is in that hand has to go first, when it comes out.
var sheathed: bool:
	get: return fight!=null and fight.player.sheathed

func sheathe(away: bool) -> bool:
	if not fight or (away and sheathed and not worn.Right and not in_hands()):
		return false
	if not away and not sheathed and not worn.Right and not in_hands():
		return false
	fight.player.sheathed = away
	put_by()
	if away and worn.Right:
		hold(worn.Right,"")
	if not away:
		if worn.Right:
			var held: String = worn.Right
			worn.Right = ""
			# The light is kept if there is a hand left for it.
			if worn.Left=="" and not stone:
				worn.Left = held
			else:
				add(held)
	return true

func blade_line() -> String:
	var called: String = Weapons.of(wielded()).title.to_lower()
	return "You put your %s away. It comes out by itself when you strike." % called if sheathed else "Your %s is in your hand." % called

# Which hand something is in, or "".
func holding(id: String) -> String:
	return "Left" if worn.get("Left")==id else "Right" if worn.get("Right")==id else ""

# Where a torch goes when nobody says: the left, so the sword stays out,
# unless that hand has an ember in it.
func free_hand() -> String:
	return "Right" if stone else "Left"

# Their ember in the palm, or stowed. A torch there changes hands.
func show_stone(out: bool) -> bool:
	if not has_ember():
		return false
	stone = out
	if out:
		free_both()
	if out and worn.Left:
		var held: String = worn.Left
		worn.Left = ""
		if worn.Right:
			add(held)
		else:
			worn.Right = held
	return true

# A rod or a bow out of the satchel (0.113, tools.gd). It takes both hands, so a torch
# or an ember is put by, and the weapon stays at the hip until a blow brings it out.
# Whether one is in hand is never saved.
func take_tool(id: String) -> bool:
	if not fight or not Tools.is_one(id) or not bag.has(id) or in_hands()==id:
		return false
	var bow: bool = Tools.kit(id)==Tools.BOW
	if bow and not fight.archery:
		return false
	for hand in HANDS:
		if worn[hand]:
			hold(worn[hand],"")
	stone = false
	free_both()
	if bow:
		fight.archery.take_up(true)
	else:
		fight.player.tool = id
	return true

# And back into it. False when their hands were empty of any.
func put_by() -> bool:
	if not in_hands():
		return false
	if fight.archery:
		fight.archery.take_up(false)
	fight.player.tool = ""
	return true

# What the log says once a torch has been moved.
func torch_line() -> String:
	var hand := holding(TORCH)
	if not hand:
		return "You put out your torch."
	if hand=="Right":
		return "Torch lit, in your right hand. Your %s is put away." % Weapons.of(wielded()).title.to_lower()
	return "Torch lit, in your left hand."+(" Your ember is stowed." if has_ember() else "")

const Training = preload("res://training.gd")
const Care = preload("res://care.gd")
var materials := {}
var starts := {}
var reserve := 0
var exhausted := ""
# How many times over everything teaches whoever wears the moonstone amulet (amulet.gd). The
# server says so as they come in. Never saved, sent or shown.
var early := 1
# Hidden experience owed after choosing to go to ground instead of waiting for a
# Healer. Paid from later gains before any lesson or saved practice. Kept in
# the save and on the server only: never in public_record, never shown.
var debt := 0
# Untraining (0.40): how many times this traveller has been unpicked, and
# the standing they had then, which creatures still judge them by.
var unlearned := 0
var seasoned := 0.0
var former_ranks := 0
# Going to ground (earth.gd): how often, how long it is owed, whom they touched.
var earth := Earth.blank()
# What they said they did, on the Slate in Sinners Refuge (refuge.gd). "" for nothing yet.
var deed := ""
# Which books they have read to the end (well_read.gd). Saved, never sent, and never shown.
const WellRead = preload("res://well_read.gd")
var read := []
# How many ranks fewer they have since Spirit and Flow became Kindling (0.68).
# The captain at the toll still counts them.
var melted := 0
# What they have forgotten for lessons from the other side, and what is to come of it
# (turning.gd). Saved, and never sent.
const Turning = preload("res://turning.gd")
var turning := Turning.blank()
# Where they have walked (walks.gd). Whoever keeps the save knows it, nobody else.
var walks := preload("res://walks.gd").new()
# What work with their hands has taught them, by craft (0.84): fishing so far
# (angling.gd). Never part of practice or standing, and no client is told.
var crafts := {}

func craft(id: String) -> int:
	return crafts.get(id,0)

func practise(id: String,points: int):
	if points>0:
		crafts[id] = mini(craft(id)+points,MOST_CRAFT)

const MOST_CRAFT := 100000000
# Guarded gates (toll.gd): tolls paid and not yet used, and which keepers have
# already spoken this visit (never saved or sent).
const Toll = preload("res://toll.gd")
var tolls := []
var hailed := {}
const LESSONS := ["Endurance","Poise"]
var glints := 0
var visits := []
var rats := 0
var paid := false
var hill := 0                # red ones, for Corrie (barley.gd). Saved, and never sent
var focus := ""
var lessons := {"Endurance":0,"Poise":0}
var fight
var checkpoint := {}
var archive = preload("res://archive.gd").new()

# How many Nib takes at a time, how many of theirs he would take, and for how much.
static func lot(id: String) -> int:
	return LOTS.get(id,1)

func sellable(id: String) -> int:
	var held: int = bag.get(id,0)
	return held-held%lot(id)

static func worth(id: String,count: int) -> int:
	@warning_ignore("integer_division")
	return PRICES[id]*(count/lot(id))

# dearer: what is asked on top of the price, just now (haul.gd).
func trade(who: String,id: String,count:=1,dearer:=0) -> bool:
	if who in ["factor",Refuge.DATA.buyer] and PRICES.has(id) and count>0 and count%lot(id)==0 and bag.get(id,0)>=count:
		glints += worth(id,count)
		spend(id,count)
		return true
	# Nobody is sold what their people can't wear: it can't be brought back or passed on.
	if barred(id,body):
		return false
	var price: int = STOCK.get(who,{}).get(id,-1)
	if price>=0:
		price += dearer
	if price<0 or glints<price or has_enough(id) or not room_to_buy(id):
		return false
	glints -= price
	for i in parcel(id):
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
		Weapons.show(p,blade)
		p.swing_cost = stats.get("swing_cost",p.swing_cost)
		p.shot_cost = stats.get("shot_cost",p.swing_cost)
		p.spirit_max = stats.get("spirit_max",p.spirit_max)
		p.quick = stats.get("quick",p.quick)
		p.ember = stats.get("ember",1.0)
		p.cold = seen.get("light",[false,false])[1] or owing(Loan.FLOURISH)
		p.low = Loan.ALL.kindle.slower if owing(Loan.KINDLE) else 1.0
		fight.motion.passes = {}
		for way in seen.get("ways",[]):
			fight.motion.passes[way] = true
		return
	Training.apply(fight.player,profession,lessons,birth())
	fight.player.cold = moon.cold>0
	Loan.settle(self)
	Weapons.apply(fight.player,wielded(),1.0 if lent and practised else clampf(Weapons.fit(wielded(),lessons,birth()),0,1),"weighted_hilt" in visits)
	if fight.player.heavy:
		fight.player.swing_cost *= Named.heavy_balance(worn)
	fight.motion.passes = Training.passes(lessons,fight.motion.map.ways)
	fight.motion.passes.merge(Toll.open(self,fight.motion.map.gates))

# These personal milestones travel with the existing resident/errand flags.
# An ember that is lit never equips or enables care. Sella does, at the pledge.
const CALLED := Coal.CALLED
const RAW_STONE := Coal.LIT

func quest_hint() -> String:
	if Coal.dark(self):
		return "Your ember is dark. Sella knows about that"
	if profession!="Traveller":
		return ""
	if RAW_STONE in visits:
		return "Show Sella your ember, at the font"
	if CALLED in visits:
		return "Ask Sella about healing, at the font"
	return coal_hint()

# What to do with the coal in the pocket, for a Fighter who has one as well.
func coal_hint() -> String:
	var pocketed := coal_title()
	if pocketed==Coal.DATA.coal[-1].title:
		return "The coal is awake. Sella may know what it wants"
	return "People in Pebblewick are always missing something" if pocketed else ""

# What the coal in the pocket is called, wherever the record lives.
func coal_title() -> String:
	return coal_called if viewing else Coal.title(self)

# Varn takes a Traveller once they have trained a little (0.48, teachers.json
# champion). Any skills count.
func seasoned_enough() -> bool:
	return Training.ranks_in(lessons)>=Training.CHAMPION.ranks

func choose(role: String) -> bool:
	if profession!="Traveller" or role not in ["Fighter","Healer"] or role!=reviewing:
		return false
	if (role=="Healer" and RAW_STONE not in visits) or (role=="Fighter" and not seasoned_enough()):
		return false
	# A Fighter keeps what they had begun with Sella: she lights no less for them.
	if role=="Healer":
		visits.erase(CALLED)
		visits.erase(RAW_STONE)
		coal = Coal.NONE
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

# Before 0.68 Ena taught Spirit and Flow, each by itself. What those ranks cost
# buys Kindling, exactly: all of it counts, begun lessons too. A set they were
# part way through goes on as a set of Kindling. What is left over when there
# is none is saved practice.
func melt():
	var old := Training.MELTED.keys().filter(func(skill): return lessons.has(skill))
	if profession!="Healer" or old.is_empty():
		return
	const NEW := Training.KINDLING
	var before := ranks()
	var had := false
	var left := 0
	var cost := 0
	for skill in old:
		cost += lessons[skill]
		if materials.has(skill):
			had = true
			left += maxi(0,materials[skill]-level(skill))
		lessons.erase(skill)
		materials.erase(skill)
		starts.erase(skill)
	if cost==0 and not had:
		return
	lessons[NEW] = cost
	var now := level(NEW)
	if left>0:
		starts[NEW] = now
		materials[NEW] = now+mini(left,Training.batch(profession,NEW))
	else:
		lessons[NEW] = Training.threshold(now)
		reserve += cost-lessons[NEW]
		if had:
			starts[NEW] = maxi(0,now-1)
			materials[NEW] = now
	if focus in old:
		focus = NEW
	if exhausted in old:
		exhausted = NEW if left==0 else ""
	melted += maxi(0,before-ranks())

# Somebody who has come for healing and has no ember to do it with. They would forget
# what they know for something they can't use.
func barehanded(id: String) -> bool:
	return Training.COURSES[id].role=="Healer" and profession!="Traveller" and not has_ember()

func collect(id: String,skill: String) -> String:
	if id not in Training.COURSES or skill not in Training.COURSES[id].skills:
		return "I don’t teach that lesson."
	if Training.teacher(profession,skill)!=id:
		return "These lessons are for "+Training.COURSES[id].role+"s."
	if barehanded(id):
		return Training.TURNING.words.no_ember
	if not Training.eligible(profession,skill,lessons):
		return "Finish Bram’s Fitness training first."
	var rank := level(skill)
	var limit := Training.limit(profession,skill,rank)
	var left := Training.remaining(skill,lessons)
	if left==0:
		if skill=="Fitness":
			return "You’ve mastered %s." % Training.title(skill)
		return Training.COURSES[id].lines.done if Training.COURSES[id].skills.size()==1 else "You’ve mastered %s." % Training.title(skill)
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
	return Training.COURSES[id].lines.get("gives","Here are fresh materials in %s. Press L and select Train to begin." % Training.title(skill))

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
	if action!="train" or not Training.eligible(profession,skill,lessons):
		return false
	if lesson_end(skill)<=level(skill) and not (Amulet.helps(self) and fresh_set(skill)):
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
	# What was forgotten and not yet paid out goes the same way, or it would be a place to
	# hide experience from the spoon.
	pool += turning.kept
	turning = Turning.blank()
	var lost := ceili(pool*lost_share())
	former_ranks = yard_ranks()
	melted = 0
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

# Every rank goes, and what hangs on them: a server's own word for all or one of its
# travellers, between two rounds of a closed beta (server/admin.gd reset-ranks). They
# stay who they are, with all they own, know of the land and have done for people, and
# go on being a Fighter or a Healer. Whoever had learned to borrow has still done what
# it asks for, and can learn it again once they have come as far. True if there was
# anything to take.
func forget_ranks() -> bool:
	var had := practice>0 or debt>0 or unlearned>0 or seasoned>0 or former_ranks>0 or melted>0 or not materials.is_empty()
	practice = 0
	reserve = 0
	debt = 0
	unlearned = 0
	seasoned = 0.0
	former_ranks = 0
	melted = 0
	turning = Turning.blank()
	lessons = {"Endurance":0,"Poise":0}
	materials.clear()
	starts.clear()
	focus = ""
	exhausted = ""
	visits = visits.filter(func(id): return not id.begins_with(Loan.MARK))
	loan = Loan.blank()
	if checkpoint.has("spirit"):
		checkpoint.spirit = minf(checkpoint.spirit,Training.spirit_max(lessons))
	apply_training()
	return had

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

# Ranks completed, over every skill (toll.gd). Server only, like standing.
func ranks() -> int:
	var total := melted
	for skill in lessons:
		total += level(skill)
	return total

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
	if Named.CREATURES.has(kind.get("id","")):
		line = line.replace("the {name}","{name}")       # it is a name
	return line.format({"name":kind.name})

# A negative amount uses the ordinary diminishing gain. Shared play may keep
# less after diverting part of it to companions.
func learn(kind: Dictionary,amount:=-1) -> int:
	# Kinds marked errand in creatures.json count toward the host's wage.
	if kind.get("errand",false):
		rats += 1
	if not spared and amount!=0:
		Barley.fell(self,kind)
	var gain := gain_for(kind) if amount<0 else amount
	return absorb(gain)

# A set has run out, or there was something to learn and nothing to learn it with. What is
# learned meanwhile is lost (the creator, 2 January 2027), so the log says so, and what to do.
func warn_exhausted(lost:=false):
	if not fight:
		return
	var more: bool = Training.remaining(exhausted,lessons)!=0
	var switch: bool = materials.keys().any(func(skill): return skill!=exhausted and lesson_end(skill)>level(skill) and Training.eligible(profession,skill,lessons))
	var who: Dictionary = load("res://residents.gd").PEOPLE.get(Training.teacher(profession,exhausted),{})
	var line := Content.hint("experience_lost" if lost else "materials_out")+" "+Content.hint("materials_"+("more" if more else "last")+("_switch" if switch else ""))
	fight.log_event(line.format({"skill":Training.title(exhausted),"teacher":who.title.get_slice("  ·  ",0) if who else "your teacher"}))

# What the next lesson takes in the skill being trained, or in the most
# advanced one. Nothing for somebody with neither. The Earth reckons in it.
func next_lesson() -> int:
	var skill := focus
	if not skill:
		for key in lessons:
			if level(key)>0 and (not skill or level(key)>level(skill)):
				skill = key
	return Training.threshold(level(skill)+1)-Training.threshold(level(skill)) if skill else 0

# A game master whom nothing can hurt learns nothing (server/gm.gd). Never saved.
var spared := false

func absorb(gain: int) -> int:
	if spared:
		return 0
	var theirs := settle(gain)
	if gain>0 and theirs==0:
		return 0
	gain = theirs
	if not Amulet.helps(self):
		return study(gain)
	# With the moonstone amulet on (amulet.gd), after what was owed: many times as much, and
	# after one set the next, without a walk to its teacher.
	if gain>0 and exhausted:
		go_on()
	return study(gain*early,true)

# What they learned in their sleep (server/lucid.gd, server/fallow.gd). Nobody forgets anything asleep, when
# they can't see it or stop it: for a lesson that wears away what they know it is saved, and
# goes into it with the first thing they learn awake, if that is still what they train.
func dreamt(gain: int) -> int:
	if not focus or Turning.takes(self,focus)[0]==Turning.NONE:
		return absorb(gain)
	var at := focus
	focus = ""
	var got := absorb(gain)
	focus = at
	return got

# Thanks for something done once (barley.gd): what their next lesson takes. The Earth has
# his share of it as of everything, but the amulet makes no more of it, and what has no
# lesson to go into waits for one, even if a set has just run out. Returns what is theirs.
const LEAST_THANKS := 40
func thank() -> int:
	if spared:
		return 0
	var gain := settle(maxi(LEAST_THANKS,next_lesson()))
	var now := study(gain) if focus else 0
	if gain>now:
		practice += gain-now
		reserve += gain-now
		if fight:
			fight.log_event(Content.hint("amulet_saved"))
	return gain

# What is left of it once the Earth has had what he is owed.
func settle(gain: int) -> int:
	if debt>0 and gain>0:
		# Paying the debt adds nothing to practice or standing, so going to ground
		# costs time, never what creatures still have to teach.
		var paid_now := mini(debt,gain)
		debt -= paid_now
		gain -= paid_now
		if debt==0 and fight:
			fight.log_event(Earth.WORDS.paid)
	return gain

# steady: nothing is lost, and when a set runs out the next is begun.
func study(gain: int,steady:=false) -> int:
	if exhausted:
		if gain>0 and steady:
			practice += gain
			reserve += gain
			if fight:
				fight.log_event(Content.hint("amulet_saved"))
			return gain
		if gain>0:
			warn_exhausted(true)
		return 0
	if not focus:
		practice += gain
		reserve += gain
		return gain
	var prior := level(focus)
	var left := gain
	var gone := []
	# Saved practice already belongs to the traveller. Only fresh earnings
	# can overflow. A full set leaves the surplus for the next selection.
	# Lesson by lesson, since each may cost them something and pay something back.
	while reserve+left>0 and level(focus)<lesson_end(focus):
		var need: int = Training.threshold(level(focus)+1)-lessons[focus]
		var draw := mini(reserve,need)
		var fresh_ := mini(left,need-draw)
		reserve -= draw
		left -= fresh_
		practice += fresh_
		lessons[focus] += draw+fresh_
		if draw+fresh_==need:
			for skill in Turning.lesson(self,focus):
				if skill not in gone:
					gone.append(skill)
	var earned := gain-left
	var end := lesson_end(focus)
	var studied := focus
	if prior<level(focus):
		apply_training()
		# A lesson from the other side can leave room for less before a whole rank has gone.
		steady_on()
		if level(focus)==end and steady and go_on():
			if fight:
				fight.log_event("%s lesson completed. Next: %s." % [Training.title(studied),Training.title(focus)] if focus!=studied else Training.title(studied)+" lesson completed.")
		elif level(focus)==end:
			exhausted = focus
			focus = ""
			warn_exhausted()
			if reserve>0 and fight:
				fight.log_event("Saved practice remains. Choose another lesson.")
		elif fight:
			fight.log_event(Training.title(focus)+" lesson completed.")
		if gone and fight:
			fight.log_event(Training.TURNING.words.forgets.format({"skills":Turning.named(self,gone)}))
		if studied in Training.BLENDS:
			reconcile_lessons()
	if steady and (earned<gain or focus and reserve>0):
		return earned+study(gain-earned,true)
	return earned

# Nobody holds more Health, Balance or Spirit than they have room for now.
func steady_on():
	if not fight:
		return
	var p = fight.player
	p.health = minf(p.health,p.vitality)
	p.spirit = minf(p.spirit,p.spirit_max)
	p.balance = minf(p.balance,p.capacity)

# On with whatever in their ledger they know least, and a set that has run out is fresh
# again. Always the same one would soon teach next to nothing, since every lesson in a
# skill takes more than the last. False when there is nothing left to learn in there.
# What would make them forget something it never begins by itself: only they do that.
func go_on() -> bool:
	var next := ""
	var just := exhausted if exhausted else focus
	for skill in materials:
		if skill!=just and Turning.takes(self,skill)[0]!=Turning.NONE:
			continue
		if Training.remaining(skill,lessons)!=0 and Training.eligible(profession,skill,lessons) and (not next or level(skill)<level(next)):
			next = skill
	if not next or (lesson_end(next)<=level(next) and not fresh_set(next)):
		return false
	focus = next
	exhausted = ""
	return true

# A set as the teacher gives it, from where they are now. False when there is nothing
# more to learn in it, or it isn't in their ledger.
func fresh_set(skill: String) -> bool:
	var left := Training.remaining(skill,lessons)
	if skill not in materials or left==0 or not Training.eligible(profession,skill,lessons):
		return false
	starts[skill] = level(skill)
	materials[skill] = Training.limit(profession,skill,level(skill))
	if left>0:
		materials[skill] = mini(materials[skill],level(skill)+left)
	return true

# Development, solo only (coast.gd cram): so many more lessons at once in the
# skill in training. A set that runs out is made fresh, so nobody has to go back
# to the teacher. With nothing to train it is saved practice, as much as the first
# lessons in a new skill take. Returns what to say.
func cram(count: int) -> String:
	var skill := focus if focus else exhausted
	var left := Training.remaining(skill,lessons) if skill in materials else 0
	if left==0 or not Training.eligible(profession,skill,lessons):
		var gift := Training.threshold(count)
		practice += gift
		reserve += gift
		return "%s Experience saved for what you train next (L)." % ("%s is mastered." % Training.title(skill) if skill and Training.remaining(skill,lessons)==0 else "Nothing in training.")
	for i in count:
		if Training.remaining(skill,lessons)==0:
			break
		var next := Training.threshold(level(skill)+1)
		practice += next-lessons[skill]
		lessons[skill] = next
		Turning.lesson(self,skill)
	var goal := level(skill)
	if goal>=materials[skill] and not fresh_set(skill):
		starts[skill] = goal-1
		materials[skill] = goal
	focus = skill
	exhausted = ""
	reconcile_lessons()
	apply_training()
	steady_on()
	return "%s %d. Ranks in all: %d" % [Training.title(skill),level(skill),ranks()]

func spoils(kind: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for id in kind.drops:
		if rolls.randf()<kind.drops[id]:
			found.append(id)
	return found

func lesson() -> String:
	return Training.title(focus) if focus else "Choose training"

func bind(encounter):
	fight = encounter
	fight.judge = kill_line
	apply_training()

var before := {}             # development, solo only (loan.gd try_on): as they were. Never saved

func save() -> bool:
	return not before.is_empty() or file=="" or archive.write(file,as_they_stand())

# All that is kept of them, as of this moment.
func as_they_stand() -> Dictionary:
	if fight:
		var p = fight.player
		var point: Vector2 = fight.motion.point
		# Retain a zero pulse timer for readers of the original v3 format.
		checkpoint = {"x":point.x,"n":point.y,"storey":fight.motion.storey,"dx":p.facing.x,"dn":p.facing.y,
			"spirit":p.spirit,"quiet":p.quiet,"pulse":0.0,"blow":Care.depth(p) if p.health<=0 else p.blow,
			"hp":p.health,"balance":p.balance,"cooldown":minf(p.cooldown,p.INTERVAL),
			"sx":p.swing_direction.x,"sn":p.swing_direction.y}
		if p.health<=0 and p.lain>0:
			checkpoint.lain = p.lain
		if fight.motion.crossed:
			checkpoint.ice = true       # out over a frozen lake (motion.gd marooned)
	return record()

func record() -> Dictionary:
	var data := public_record()
	if former_ranks:
		data.former_ranks = former_ranks
	if melted:
		data.melted = melted
	if not Turning.bare(self):
		data.turning = Turning.kept(self)
	if tolls:
		data.tolls = tolls
	if owner:
		data.owner = owner
	# Written only while owed, so a traveler in good standing saves as before.
	if debt>0:
		data["debt"] = debt
	# Likewise only once it has been replaced (0.47).
	if pack!=FIRST_BAG:
		data["pack"] = pack
	if charts:
		data["charts"] = charts
	if chest:
		data["chest"] = chest
	# And these only for someone who came by ship, or is still aboard (0.58).
	if voyage:
		data["voyage"] = voyage
	if blade!="Sword":
		data["blade"] = blade
	if arms!=[blade]:
		data["arms"] = arms
	if sailed:
		data["sailed"] = true
	if under:
		data["under"] = under
	if guise!=Guise.PLAIN:
		data["guise"] = guise
	if unseen[0] if trying else geared:
		data["geared"] = true
	if not Needs.bare(errands):
		data["errands"] = errands
	if slips:
		data["slips"] = slips
	if coal>=0:
		data["coal"] = coal
	if dark:
		data["dark"] = true
	# Whoever is cold is written down even if they have never been in the pool.
	var moonlit := Moonlight.kept(moon,Loan.chills(self))
	if not Moonlight.bare(moon) or moonlit.cold>0:
		data["moon"] = moonlit
	if Loan.kept(self)>0:
		data["sun"] = Loan.kept(self)
	if not Strays.bare(self):
		data["strays"] = strays.duplicate(true)
	if not Sunfire.bare(self):
		data["fire"] = Sunfire.kept(self)
	if not Earth.bare(earth):
		data["earth"] = earth
	if deed:
		data["deed"] = deed
	if read:
		data["read"] = read
	if hill>0:
		data["hill"] = hill
	if crafts:
		data["crafts"] = crafts
	if hurried:
		# As if it had never been (torch.gd hurry).
		data.bag = bag.duplicate()
		if hurried.spent>0:
			data.bag[TORCH] = data.bag.get(TORCH,0)+hurried.spent
	if hurried.burned if hurried else burned:
		data["burned"] = hurried.burned if hurried else burned
	if hook!=Tools.BREAD:
		data["hook"] = hook
	if walks.tiles:
		data["walks"] = walks.text()
	if walks.found:
		data["found"] = walks.found
	return data

# Words for how far a set of materials has gone, in ledger order (0.40).
# Since 0.40 the ledger shows these instead of counts of lessons.
const BANDS := ["Fresh materials","Begun","Well along","Last lesson","Spent"]

# One row per set of materials: [skill, teacher id, band, how hard it wears, at what].
# Band indexes BANDS; 5 means nothing more to learn in this skill. The last two are
# turning.gd takes: what they would forget for it, by name and in order, never how much.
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
		rows.append([skill,Training.teacher(profession,skill),band]+Turning.takes(self,skill))
	return rows

# What the lesson in training wears at: [how hard, what], as turning.gd takes. For
# whoever shows it, here or on a client.
func wearing() -> Array:
	for row in ledger_rows():
		if row[0]==focus and row.size()>4:
			return [row[3],row[4]]
	return [Turning.NONE,[]]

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
		stats = {"capacity":p.capacity,"swing_cost":p.swing_cost,"shot_cost":p.shot_cost,"spirit_max":p.spirit_max,"quick":p.quick,"ember":snappedf(p.ember,.01)}
	var out := {"body":body,"geared":geared,"guise":shown_guise(),"blade":blade,"arms":arms,"hood":hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,
		"pack":pack,"chest":chest,"charts":charts,"glints":glints,"visits":visits,"focus":focus,"exhausted":exhausted,"paid":paid,
		"errands":{"held":errands.held.keys(),"helped":errands.helped.keys(),"asked":errands.asked.keys()},"coal":Coal.title(self),"dark":dark,
		"learned":practice>0,"torch":Torch.WORDS[torch_stage()],"known":known(),"wage":wage_due(),"hook":hook,"rows":ledger_rows(),"stats":stats,
		"ways":fight.motion.passes.keys() if fight else []}
	if Moonlight.owns(self):
		out["light"] = [moon.on,moon.cold>0]
	if Sunfire.hers(self):
		out["hers"] = true
	if Amulet.works(self):
		out["early"] = true
	var owed := Loan.ALL.keys().filter(func(id): return Loan.learned(self,id) and Loan.owes(self,id))
	if loan.on or owed:
		out["loan"] = [loan.on,owed]
	return out

# Online clients only. Never used by the server or solo play.
func restore_view(data: Dictionary):
	viewing = true
	seen = data
	profession = data.get("profession","Traveller")
	stone = data.get("stone",false)
	hood = data.get("hood",false)
	body = body_of(data.get("body"))
	guise = Guise.tidy(body,data.get("guise"))
	geared = data.get("geared",false)
	blade = data.get("blade") if data.get("blade") in BLADES else "Sword"
	arms = armoury(data.get("arms"),blade)
	worn = data.get("worn",worn).duplicate()
	bag = data.get("bag",{}).duplicate()
	for id in bag:
		bag[id] = int(bag[id])
	pack = data.get("pack",FIRST_BAG) if BAGS.has(data.get("pack")) else FIRST_BAG
	chest = data.get("chest",{}).duplicate()
	for id in chest:
		chest[id] = int(chest[id])
	charts = data.get("charts",[])
	hook = data.get("hook",Tools.BREAD)
	glints = int(data.get("glints",0))
	visits = data.get("visits",[])
	focus = data.get("focus","")
	exhausted = data.get("exhausted","")
	paid = data.get("paid",false)
	# Only today's, and without its day: enough to know what still lies about.
	errands = Needs.blank()
	var done: Dictionary = data.get("errands",{})
	for key in ["held","helped","asked"]:
		for id in done.get(key,[]):
			errands[key][id] = Needs.HERE
	coal_called = data.get("coal","")
	dark = data.get("dark",false)
	materials.clear()
	for row in ledger_rows():
		materials[row[0]] = 0
	apply_training()

# The saved record (also kept by tests). Never sent to a client since 0.40.
func public_record() -> Dictionary:
	return {"version":archive.NEWEST,"unlearned":unlearned,"seasoned":seasoned,"body":body,"starts":starts,"exhausted":exhausted,"materials":materials,"reserve":reserve,"hood":unseen[1] if trying else hood,"profession":profession,"stone":stone,"worn":worn,"bag":bag,"practice":practice,
		"focus":focus,"lessons":lessons,"glints":glints,"rats":rats,"paid":paid,
		"visits":visits,"state":checkpoint}

# Nothing was saved there: somebody new, who has yet to come over from the
# mainland (voyage/voyage.gd).
var fresh := false

func restore(path: String) -> bool:
	file = path
	var data = archive.read(path,ITEMS,LESSONS)
	if data==null:
		file = ""
		return false
	fresh = data.is_empty()
	if fresh:
		return true
	restore_record(data)
	return true

func restore_record(data):
	owner = data.get("owner","") if data.get("owner") is String else ""
	profession = data.get("profession","Traveller")
	stone = data.get("stone",false)
	hood = data.get("hood",false)
	body = body_of(data.get("body"))
	blade = data.get("blade") if data.get("blade") in BLADES else "Sword"
	# Before 23 a dagger was only a picture of one and struck as a sword does.
	# Whoever had it has a sword to show for it.
	if data.get("version",1)<23:
		blade = Weapons.PLAIN
	arms = armoury(data.get("arms"),blade)
	# Until 0.111 a game master had the newcomers' hood on, which no record says of anybody else.
	if body==HOODED:
		body = MASTER
	voyage = passage(data.get("voyage",{}))
	sailed = data.get("sailed",false)
	under = data.get("under","") if chosen(data.get("under")) else ""
	guise = Guise.tidy(under if under else body,data.get("guise"))
	worn = data.worn.duplicate()
	bag = data.bag.duplicate()
	pack = data.get("pack",FIRST_BAG) if BAGS.has(data.get("pack")) else FIRST_BAG
	charts = data.get("charts",[]).duplicate()
	chest = data.get("chest",{}).duplicate()
	for id in chest:
		chest[id] = int(chest[id])
	if data.get("version",1)<4:
		worn.merge(BASICS)
		if profession=="Healer":
			add("white")
			change("white",false)
	geared = data.get("geared",false)
	if data.get("version",1)<12:
		# Before 0.46 nobody had hands to hold things in, or a torch.
		worn.merge({"Left":"","Right":""})
		if not bag.has(TORCH):
			add(TORCH)
	if data.get("version",1)<22:
		worn.merge({"Neck":""})      # nor, before 0.75, anything at the neck
	if data.get("version",1)<30:
		worn.merge({"Gloves":""})    # or gloves
	# Before 0.93 a torch never burned down. Theirs is a fresh one, and they get two more.
	if data.get("version",1)<31:
		bag[TORCH] = bag.get(TORCH,0)+2
	burned = Torch.read(data.get("burned",0.0))
	put_by_barred()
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
	melted = int(data.get("melted",0))
	turning = Turning.read(data.get("turning"))
	tolls = data.get("tolls",[]).duplicate()
	errands = Needs.read(data.get("errands"))
	slips = {}
	var let_slip = data.get("slips",{})
	for id in let_slip if let_slip is Dictionary else {}:
		if id is String and (let_slip[id] is float or let_slip[id] is int) and slips.size()<64:
			slips[id] = clampi(int(let_slip[id]),0,999)
	earth = Earth.read(data.get("earth"))
	deed = Refuge.deed(data.get("deed"))
	read = WellRead.tidy(data.get("read"))
	var fewer = data.get("hill")
	hill = clampi(int(fewer),0,Barley.DATA.many) if fewer is float and is_finite(fewer) or fewer is int else 0
	walks.read(data.get("walks",""),data.get("found",0))
	# Read with care: a spoiled craft is forgotten and never loses the traveller.
	crafts = {}
	var skilled = data.get("crafts",{})
	for id in skilled if skilled is Dictionary else {}:
		var n = skilled[id]
		if id is String and (n is float or n is int) and is_finite(n) and n>=1 and crafts.size()<32:
			crafts[id] = int(minf(n,MOST_CRAFT))
	visits = data.get("visits",[])
	if data.get("version",1)<24 and profession=="Fighter":
		# Before 24 no Fighter could have an ember, whatever they once began.
		visits = visits.filter(func(id): return id not in [Coal.LIT,Coal.CALLED])
	if data.get("version",1)<25:
		visits = visits.filter(func(id): return id!=Training.BORN)
	# Whatever the version: nobody gets such a mark any more, and a branch that isn't on
	# main wrote travellers as 35 with the marks still in them.
	Tools.from_marks(self)
	var hooked = data.get("hook")
	hook = hooked if hooked is String and Tools.baits(hooked) else Tools.BREAD
	var out = data.get("dark",false)
	dark = has_ember() and out is bool and out
	moon = Moonlight.read(data.get("moon"))
	loan = Loan.read(data.get("sun"))
	strays = Strays.read(data.get("strays"))
	fire = Sunfire.read(data.get("fire"),holding(TORCH)!="")
	var warmth = data.get("coal")
	coal = clampi(int(warmth),Coal.NONE,Coal.enough()) if profession!="Healer" and not has_ember() and (warmth is float or warmth is int) else Coal.NONE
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
				materials[key] = starts[key]+Training.MELTED[key] if Training.melted(profession,key,6) else Training.limit(profession,key,starts[key])
			elif not focus:
				exhausted = key
		starts[key] = int(starts[key])
	if data.get("version",1)<18:
		melt()
	reconcile_lessons()
	glints = int(data.get("glints",0))
	rats = int(data.get("rats",0))
	paid = data.get("paid",false)
	checkpoint = data.get("state",{})
	apply_training()
	if fight and checkpoint:
		var c := checkpoint
		var spot := Vector2(c.x,c.n)
		# Before 11 every place was on the retired Kettlewick/Tallowquay maps:
		# wake at Pebblewick's font with everything else kept.
		if data.version<11:
			spot = fight.motion.START
		fight.motion.point = fight.motion.resume(spot,int(c.get("storey",0)) if data.version>=11 else 0,c.get("ice",false))
		if fight.motion.rescued==fight.motion.Weather.WASHED_UP:
			hold(TORCH,"")
		var p = fight.player
		p.health = minf(c.hp,p.vitality)
		p.balance = minf(c.balance,p.capacity)
		p.cooldown = c.cooldown
		p.spirit = minf(c.get("spirit",100),p.spirit_max)
		p.quiet = c.get("quiet",0)
		p.blow = c.get("blow",0)
		# How long they had lain, so that a fall doesn't begin to hurry again.
		var lain = c.get("lain",0.0)
		if p.health<=0 and (lain is float or lain is int) and is_finite(lain) and lain>0:
			p.lain = minf(lain,1e7)
			p.blow = maxf(0,p.blow-Care.deepened(p.lain))
		p.facing = Vector2(c.dx,c.dn).normalized()
		p.swing_direction = Vector2(c.sx,c.sn).normalized()
	return true
