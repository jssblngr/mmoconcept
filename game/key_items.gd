extends RefCounted

# What a traveller has on them that is no goods (0.109): the coal from Sella
# (coal.gd), and whatever they have picked up or fetched for somebody in Pebblewick
# (needs.gd), with who wants it. Who has asked them for something they have yet to
# find. And their tools, most of them lent: a rod, a bow or a hilt is a mark on the
# traveller and no thing in the satchel, so it is shown here. The Key items page
# (satchel.gd) has all three.
#
# It only reads what is kept elsewhere, and is the same for solo play and for a
# client. Nobody is told here what they haven't heard: until its owner has said that
# they miss it, a thing is simply somebody's.

const Content = preload("res://content.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Residents = preload("res://residents.gd")
const Angling = preload("res://angling.gd")
const Archery = preload("res://archery.gd")
const Wardrobe = preload("res://wardrobe.gd")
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
	return out

# What they have to work with that lies in no satchel: lent, or bought for good.
static func tools(book) -> Array:
	var out := []
	var best: String = Angling.rod(book)
	if Angling.LOAN in book.visits:
		out.append(tool_("rod","Willow rod","quay","Lent by ","Press E by the water, and Tarn’s rod is in your hands."+(" You have a better one, and fish with that." if best else ""),"ash_rod","b9a878"))
	for id in Wardrobe.RODS:
		if id in book.visits:
			out.append(tool_(id,Wardrobe.RODS[id].title,Wardrobe.RODS[id].seller,"From ",Wardrobe.RODS[id].note+(" You fish with it by itself. Press E by the water." if id==best else ""),"ash_rod","e6cf9c"))
	if Archery.LOAN in book.visits:
		out.append(tool_("bow","Practice bow","fletcher","Lent by ","Q takes it up, and puts it away. Say hello to Linnet for arrows.","bow","d9b27c"))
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
	var mine := tools(book)
	var lent: int = mine.filter(func(one): return one.line.begins_with("Lent")).size()
	if lent:
		said.append("%d lent to you" % lent)
	if mine.size()>lent:
		said.append("%d bought" % (mine.size()-lent))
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
