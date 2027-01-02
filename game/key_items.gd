extends RefCounted

# What a traveller has on them that is no goods (0.109): the coal from Sella
# (coal.gd), and whatever they have picked up or fetched for somebody in Pebblewick
# (needs.gd), with who wants it. Who has asked them for something they have yet to
# find. What they have only heard of (0.122, hearsay.gd). And Bram's hilt, which goes on a
# weapon and is no thing by itself. The Key items page (satchel.gd) has all four. A rod and a bow are in the satchel (0.113, tools.gd).
#
# It only reads what is kept elsewhere, and is the same for solo play and for a
# client. Nobody is told here what they haven't heard: until its owner has said that
# they miss it, a thing is simply somebody's.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Residents = preload("res://residents.gd")
const Barley = preload("res://barley.gd")
const Supper = preload("res://supper.gd")
const Ailing = preload("res://ailing.gd")
const Hearsay = preload("res://hearsay.gd")
const Angling = preload("res://angling.gd")
const HILT := "weighted_hilt"    # Bram's mark (services.gd)
const COAL := "coal"
const KEY := "key "          # before the thing, for its picture (vellum.gd PICTURES)
const NOBODY := "You don’t know whose it is"
const ASK_ABOUT := "Somebody in Pebblewick will be looking for it. Ask people whether they are missing anything."
const PLAIN := "d8cfb4"
# Those that somebody else has lie nowhere, so needs.json gives them no colour.
const TINTS := {"net":"b9b18f","thimble":"b8bdc0","ribbon":"f2ead2","knuckle":"e9dfc4","oilcan":"b08a4e","chalk":"f4f1e6","honey":"dca13a",
	"gluepot":"b58a5c","whetstone":"9aa3a8","waterskin":"a9794e","weight":"d0a24a","shellpurple":"8d5f9f","sailcloth":"ddd3b4","hotcup":"c98f5a"}

# In their pocket, the coal first: {"id","title","who","line","note","picture","tint"}.
# who is whoever wants it, or "" as long as that isn't known.
static func carried(book) -> Array:
	var out := []
	var coal: String = book.coal_title()
	if coal:
		var awake: bool = coal==Coal.DATA.coal[-1].title
		out.append({"id":COAL,"title":capital(coal),"who":"care","line":"From "+called("care"),"note":felt(coal)+" "+book.coal_hint()+".",
			"picture":KEY+COAL,"tint":Color("e0623a") if awake else Color("8f8a84")})
	elif book.profession=="Traveller" and Coal.LIT in book.visits:
		out.append({"id":COAL,"title":"An ember","who":"care","line":"For "+called("care"),"note":Coal.DATA.done+" "+book.quest_hint()+".",
			"picture":"stone","tint":Color("ffd98a")})
	for thing in book.errands.held:
		var found := Needs.need_by(thing)
		if found.is_empty():
			continue
		var need: Dictionary = found[1]
		# Nobody has to ask for what is brought to Tovin.
		var quiet: bool = need.has("after")
		var known: bool = quiet or book.errands.asked.has(found[0])
		out.append(entry(need,found[0] if known else "","For "+called(found[0]) if known else NOBODY,quoted(need.handed if quiet else need.tell) if known else ASK_ABOUT))
	return out

# What they have been asked for today and haven't got yet, in the same form.
static func wanted(book,day: int) -> Array:
	var out := []
	var all := Needs.today(day)
	for id in all:
		if book.errands.asked.has(id) and not Needs.helped(book,id,day) and not Needs.holds(book,id):
			var need: Dictionary = all[id]
			out.append(entry(need,id,called(id)+" is missing it",quoted(need.tell+(" "+need.place[2] if need.has("place") else ""))))
	# And what Corrie only says where one can hear (barley.gd). Never how many are left.
	if Barley.asked(book):
		var keeper: String = Barley.DATA.keeper
		out.append({"id":"barley","title":Barley.DATA.wish,"who":keeper,"line":"For "+called(keeper),"note":quoted(Barley.DATA.begin),
			"picture":"grain","tint":Color("f6c269")})
	if Barley.curious(book):
		var keeper: String = Barley.DATA.keeper
		out.append({"id":"floors","title":Barley.DATA.floors.wish,"who":keeper,"line":"For "+called(keeper),"note":quoted(Barley.DATA.floors.begin),
			"picture":"note","tint":Color("f6c269")})
	# Whom a Healer has heard of, and what somebody would like for supper, for whoever fishes.
	for pair in Ailing.wanted(book,day):
		out.append({"id":"ailing "+pair[0],"title":Ailing.DATA.wish.format({"who":called(pair[0])}),"who":pair[0],"line":"So says "+called(Ailing.DATA.teller),"note":quoted(pair[1].word),
			"picture":"aid","tint":Color("e7ddc4")})
	if Angling.has_rod(book):
		for pair in Supper.wanted(book,day):
			var fish: String = pair[1].fish
			out.append({"id":"supper "+pair[0],"title":Content.data("items").items[fish].title,"who":pair[0],"line":called(pair[0])+" would like one","note":quoted(pair[1].says),
				"picture":fish,"tint":Color(Content.data("items").items[fish].color).lightened(.25)})
	return out

# The last few things they have been told of and not seen for themselves (hearsay.gd).
static func heard(book) -> Array:
	return Hearsay.wanted(book).map(func(pair): return {"id":"hearsay "+pair[0].id,"title":pair[0].title,"who":pair[1],"line":"So says "+called(pair[1]),"note":quoted(pair[0].says[pair[1]]),
		"picture":"where","tint":Color("b9c9d6")})

# What they have been lent that lies in no satchel.
static func tools(book) -> Array:
	var out := []
	if HILT in book.visits:
		out.append(tool_("hilt","Heavy hilt","master","Lent by ","Opens with a heavy blow, and every swing costs more Balance. Bram takes it back.","sword","b8bdc0"))
	return out

static func tool_(id: String,title: String,who: String,how: String,note: String,picture: String,tint: String) -> Dictionary:
	return {"id":id,"title":title,"who":who,"line":how+called(who),"note":note,"picture":picture,"tint":Color(tint)}

static func entry(need: Dictionary,who: String,line: String,note: String) -> Dictionary:
	return {"id":need.thing,"title":capital(need.title),"who":who,"line":line,"note":note,"picture":KEY+need.thing,
		"tint":Color(need.get("color",TINTS.get(need.thing,PLAIN)))}

# How many things are in the pocket, for the button at the lower right. Tools stay
# for good, so they aren't counted.
static func count(book) -> int:
	return carried(book).size()

# What the satchel says of them, or "".
static func summary(book) -> String:
	var said := []
	if count(book):
		said.append("%d key item%s in your pocket" % [count(book),"" if count(book)==1 else "s"])
	if tools(book):
		said.append("%d lent to you" % tools(book).size())
	return ", ".join(said) if said else ""

static func called(id: String) -> String:
	return Residents.PEOPLE[id].title.get_slice("  ·  ",0)

# What they do, for whoever can't place the name.
static func trade(id: String) -> String:
	return Residents.PEOPLE[id].title.get_slice("  ·  ",1) if id else ""

static func felt(coal: String) -> String:
	for step in Coal.DATA.coal:
		if step.title==coal:
			return step.feels
	return ""

static func capital(words: String) -> String:
	return words.left(1).to_upper()+words.substr(1)

static func quoted(words: String) -> String:
	return "“"+words+"”"
