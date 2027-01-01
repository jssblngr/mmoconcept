extends RefCounted

# What a traveller can do with one key: take something in hand, or one
# of the few things there are to do at any time. The Abilities page
# (satchel.gd) lists them and the bar (bar.gd) holds six. Nothing here decides
# anything. Each asks coast.gd for what its own key always asked for, and
# online the server answers.
# To add one: a line in ALL, and its answers in has, lit, refusal and use.
#
# "torch:Left" and "torch:Right" are the torch for one hand only.

const Coal = preload("res://coal.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Tools = preload("res://tools.gd")
const Angling = preload("res://angling.gd")
const ALL := {
	"sword":{"title":"Sword","group":"hands","hand":"Right","picture":"sword","tint":"d8d4c4","note":"Whatever else is in that hand goes away."},
	"torch":{"title":"Torch","group":"hands","hand":"","picture":"torch","tint":"ffa64a","note":"In whichever hand is free.",
		"more":"With Shift, in the other.","key":"F"},
	"stone":{"title":"Sun ember","group":"hands","hand":"Left","picture":"stone","tint":"ffd98a","note":"Hold it to offer care. A torch changes hands.",
		"more":"Keep Spirit above the notch to raise a lightly fallen companion."},
	"bow":{"title":"Practice bow","group":"hands","hand":"Both","picture":"bow","tint":"d9b27c","note":"Takes both hands.","key":"Q"},
	"rod":{"title":"Fishing rod","group":"hands","hand":"Both","picture":"ash_rod","tint":"e6cf9c","note":"Takes both hands.",
		"more":"Press E by the water, and it comes out by itself."},
	"mend":{"title":"Mend yourself","group":"deeds","picture":"Mending","tint":"ffd98a","note":"Until you are well, or you press it again.",
		"more":"Healing somebody else at the same time costs double the Health."},
	# Called what the lesson is called (teachers.json).
	"still":{"title":"","group":"deeds","picture":"still","tint":"b9ccff","note":"It takes no hand, and it takes Spirit."},
	"kindle":{"title":"Kindle","group":"deeds","picture":"kindle","tint":"ff9a52","note":"Heavier blows, for a few breaths.",
		"more":"Then Balance comes back more slowly, for a good while."},
	"flourish":{"title":"Flourish","group":"deeds","picture":"flourish","tint":"7fe8c4","note":"Whoever you touch goes on mending.",
		"more":"For a few breaths, also when you let go. Then you are cold, and Spirit hardly comes back."},
	"places":{"title":"Change places","group":"deeds","picture":"Footwork","tint":"fff1cc","note":"Past whoever is in your way.","key":"P"},
	"where":{"title":"Where am I?","group":"deeds","picture":"where","tint":"fff1cc","note":"The place, and the nearest signpost.","key":"B"},
}

static func plain(id: String) -> String:
	return id.get_slice(":",0)

# The hand asked for by name, or "" for whichever suits.
static func pinned(id: String) -> String:
	return id.get_slice(":",1) if ":" in id else ""

static func known(id: String) -> bool:
	return ALL.has(plain(id)) and (pinned(id)=="" or (plain(id)=="torch" and pinned(id) in ["Left","Right"]))

# Whether this traveller has it at all. What they do not have is not shown
# anywhere, so that nothing is given away.
static func has(coast,id: String) -> bool:
	var book = coast.book
	match plain(id):
		"sword","where": return true
		"torch": return book.bag.has(book.TORCH) or book.holding(book.TORCH)!=""
		"stone","mend": return book.has_ember()
		"still": return book.own_light()
		"kindle","flourish": return Loan.has(book,id)
		"bow": return book.bag.has(Tools.PRACTICE)
		"rod": return Angling.rod(book)!=""
		"places": return coast.net!=null
	return false

static func listed(coast,group: String) -> Array:
	return ALL.keys().filter(func(id): return ALL[id].group==group and has(coast,id))

static func title(coast,id: String) -> String:
	var name_: String = coast.book.Weapons.of(coast.book.wielded()).title if id=="sword" else coast.book.ember_title() if id=="stone" and coast.book.has_ember() else coast.book.Training.title(Moonlight.LESSON.skill) if id=="still" else ALL[plain(id)].title
	return name_+(", %s hand" % pinned(id).to_lower() if pinned(id) else "")

static func note(coast,id: String) -> String:
	if id=="sword" and coast.book.arms.size()>1:
		return "Again for your %s." % coast.book.Weapons.of(coast.book.other_arm()).title.to_lower()
	return "It has to be lit again. Ask Sella." if id=="stone" and coast.book.dark else ALL[plain(id)].note

# The picture of it, for whatever weapon they have.
static func picture(coast,id: String) -> String:
	return coast.book.Weapons.of(coast.book.wielded()).picture if id=="sword" else ALL[plain(id)].picture

# An ember gone out (coal.gd) can be held, and has no colour.
static func dull(coast,id: String) -> bool:
	return id=="stone" and coast.book.dark

# In hand now, or going on now.
static func lit(coast,id: String) -> bool:
	var book = coast.book
	match plain(id):
		"sword": return book.worn.Right=="" and not book.in_hands() and not book.sheathed
		"torch": return book.holding(book.TORCH)!="" and pinned(id) in ["",book.holding(book.TORCH)]
		"stone": return book.stone
		"bow","rod": return Tools.kit(book.in_hands())==plain(id)
		"mend": return coast.fight.care.self_active
		"still": return book.lit_up()
		"kindle","flourish": return book.borrowed()==id
	return false

# L, R or LR: the hand it is in, or else the one it was meant for.
static func hand(coast,id: String) -> String:
	var which: String = ALL[plain(id)].get("hand","")
	if plain(id)=="torch":
		which = coast.book.holding(coast.book.TORCH) if lit(coast,id) else pinned(id)
	elif not lit(coast,id):
		return ""
	return {"Left":"L","Right":"R","Both":"LR"}.get(which,"")

# Why it cannot be done just now, in words, or "".
static func refusal(coast,id: String) -> String:
	if plain(id)=="mend" and not coast.fight.care.self_active:
		if Coal.dark(coast.book):
			return Coal.DATA.again.cold
		if not coast.book.stone:
			return "Hold your ember first."
		if coast.fight.player.health>=coast.fight.player.vitality:
			return "You are not hurt."
	if id=="still" and not coast.book.lit_up():
		return Moonlight.refusal(Moonlight.dark_enough(coast.motion,coast.clock.hour),coast.hero.moon!=null and not coast.hero.moon.shown.is_empty(),coast.fight.player.spirit)
	if Loan.ALL.has(id):
		return Loan.refusal(id,coast.book.borrowed()!="",coast.book.owing(id),Loan.ready(coast.book,id))
	return ""

# Press for what you want in your hand. Whatever is in the way goes away, and
# what is there already is put away. A weapon makes way for their other one first,
# if they have two, and comes out by itself for a blow.
static func use(coast,id: String,other:=false):
	var book = coast.book
	match plain(id):
		"sword":
			if not lit(coast,id):
				coast.draw_blade(true)
			elif book.other_arm():
				coast.take_arm(book.other_arm())
			else:
				coast.draw_blade(false)
		"torch":
			var want := pinned(id)
			if want=="":
				coast.toggle_torch(other)
				return
			if other:
				want = "Right" if want=="Left" else "Left"
			if book.holding(book.TORCH)==want:
				coast.take_torch("next" if coast.next_due() else "")
			else:
				coast.take_torch(want)
		"stone": coast.toggle_stone()
		"bow","rod": coast.toggle_tool(plain(id))
		"mend": coast.mend_self()
		"still": coast.toggle_light()
		"kindle","flourish": coast.borrow(id)
		"places": coast.net.send("pull")
		"where": coast.fight.log_event(coast.bearing())
