extends RefCounted

# What a good can remember (save version 14): how well it was made, and, for
# things kept one by one, who made them. docs/crafting/goods-records.md
# explains the whole of it for whoever builds the crafts.
#
# Everything here is decided where the traveller's record lives. A client
# names a thing by its id and is only ever sent shown().
const Content = preload("res://content.gd")
const Training = preload("res://training.gd")

# ---------------------------------------------------------------- grades

# Ordinary goods carry their grade as a mark at the end of the id: "silk" is
# sound, "silk+" fine, "silk-" rough. Each is a stack of its own.
const GRADES := {"+":"fine","":"sound","-":"rough"}

static func mark(id: String) -> String:
	return id.right(1) if id.right(1) in ["+","-"] else ""

static func plain(id: String) -> String:
	return id.trim_suffix(mark(id))

# The one way to look up an item by an id that may be marked. Empty when
# there is no such thing: only goods have grades, clothing never does.
static func item(id: String) -> Dictionary:
	var found: Dictionary = Content.data("items").items.get(plain(id),{})
	return {} if found and mark(id) and found.slot else found

# The three stacks one good can lie in, finest first.
static func stacks(id: String) -> Array:
	return GRADES.keys().map(func(m): return id+m)

# "Fine dusk silk". Sound goods go by their own name.
static func titled(id: String) -> String:
	var title: String = item(id).get("title","")
	return graded(mark(id),title) if mark(id) else title

static func graded(grade: String,title: String) -> String:
	return GRADES[grade].capitalize()+" "+title.left(1).to_lower()+title.substr(1)

# ---------------------------------------------------------------- made things

# One thing, kept as itself:
#   id        "#" and twelve letters, its own for good
#   pattern   what it is, from "patterns" in data/items.json
#   grade     a mark, as above
#   leanings  none, one or two. The second is always "a little"
#   care      one of CARE
#   name      "", or what its maker called it. Only fine work has one
#   makers    [{who, account, part, craft, owed}]. account and owed never
#             leave the server
const CARE := {"true":"as it left the maker","settled":"used, and none the worse","tired":"its leanings no longer help","worn":"a little below a plain one"}
const PAIRS := [["keen","stout"],["light","heavy"],["supple","stiff"],["quick","lasting"]]
const MOST_MAKERS := 8
const LONGEST := 24          # letters in a name

static func patterns() -> Dictionary:
	return Content.data("items").patterns

static func fresh_id() -> String:
	return "#"+Crypto.new().generate_random_bytes(6).hex_encode()

static func is_id(id) -> bool:
	return id is String and id.length()==13 and id[0]=="#" and Array(id.substr(1).split("")).all(func(c): return c in "0123456789abcdef")

static func whole(n,most: float) -> bool:
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=most and n==floor(n)

# A few plain words: nothing that breaks a line or hides in one.
static func good_name(text) -> bool:
	if not text is String or text.length()>LONGEST or text!=text.strip_edges():
		return false
	for i in text.length():
		var c: String = text[i]
		if c.to_lower()==c.to_upper() and c not in [" ","’","'","-"]:
			return false
	return true

static func good_leanings(list) -> bool:
	if not list is Array or list.size()>2:
		return false
	var used := []
	for word in list:
		var pair := -1
		for i in PAIRS.size():
			if word in PAIRS[i]:
				pair = i
		if pair<0 or pair in used:
			return false
		used.append(pair)
	return true

# Whether this is a thing at all. Saves are refused over one that is not.
static func proper(t) -> bool:
	if not t is Dictionary or not is_id(t.get("id")) or not t.get("pattern") is String or not patterns().has(t.pattern):
		return false
	if not t.get("grade") is String or not GRADES.has(t.grade) or not t.get("care") is String or not CARE.has(t.care) or not good_leanings(t.get("leanings")):
		return false
	if not good_name(t.get("name")) or (t.name and t.grade!="+"):
		return false
	if not t.get("makers") is Array or t.makers.is_empty() or t.makers.size()>MOST_MAKERS:
		return false
	for m in t.makers:
		if not m is Dictionary or not whole(m.get("owed"),1e6) or not m.get("craft") is String or m.craft not in CRAFTS:
			return false
		for key in ["who","account","part"]:
			if not m.get(key) is String or m[key].length()>64:
				return false
	return true

# Saved numbers come back as fractions.
static func tidy(t: Dictionary) -> Dictionary:
	var copy: Dictionary = t.duplicate(true)
	for m in copy.makers:
		m.owed = int(m.owed)
	return copy

# Finish a thing. hands: one entry for each piece of the work,
#   {"book": whose, "part": "head", "craft": "Blacksmithing", "teaches": 40}
# Each learns half now. The thing remembers the other half (use, below).
# Returns {} and teaches nobody if any of it makes no sense.
static func make(pattern: String,grade: String,leanings: Array,hands: Array,title:="") -> Dictionary:
	var t := {"id":fresh_id(),"pattern":pattern,"grade":grade,"leanings":leanings.duplicate(),"care":"true","name":title,"makers":[]}
	for h in hands:
		var teaches: int = maxi(0,h.get("teaches",0))
		t.makers.append({"who":h.book.who,"account":h.book.owner,"part":h.get("part",""),"craft":h.craft,"owed":teaches-ceili(teaches/2.0)})
	if not proper(t):
		return {}
	for h in hands:
		h.book.practise(h.craft,ceili(maxi(0,h.get("teaches",0))/2.0))
	return t

# Somebody has used it. Pays every maker among these books what the thing
# still owes them, once ever. A maker who is away stays owed until a later
# use finds them. Returns the books that learned something. Save whoever
# holds the thing first and these after: if the server stops in between, a
# lesson is lost and never paid twice.
static func use(t: Dictionary,books: Array) -> Array:
	var paid := []
	for m in t.makers:
		if m.owed<=0:
			continue
		for b in books:
			if b.who==m.who and b.owner==m.account:
				var owed: int = m.owed
				m.owed = 0
				b.practise(m.craft,owed)
				if b not in paid:
					paid.append(b)
					if b.fight:
						b.fight.log_event("%s is in use. You think back over the work." % title(t))
				break
	return paid

# A solo traveller has no name or account until their record is brought to a
# server (vault.gd import). Then their own work bears both. New ids, because
# the same record may be brought twice.
static func sign(record: Dictionary,who: String,account: String):
	if record.get("version",1)<14:
		return
	for t in record.made+record.laid:
		t.id = fresh_id()
		for m in t.makers:
			if not m.who:
				m.who = who
				m.account = account

static func owes(t: Dictionary) -> bool:
	return t.makers.any(func(m): return m.owed>0)

# The different accounts that had a hand in it. Server only.
static func accounts(t: Dictionary) -> Array:
	var list := []
	for m in t.makers:
		if m.account not in list:
			list.append(m.account)
	return list

# All a client may know of it.
static func shown(t: Dictionary) -> Dictionary:
	return {"id":t.id,"pattern":t.pattern,"grade":t.grade,"leanings":t.leanings,"care":t.care,"name":t.name,
		"makers":t.makers.map(func(m): return {"who":m.who,"part":m.part})}

# ---- in words

static func title(t: Dictionary) -> String:
	return t.name if t.name else patterns()[t.pattern].title

# "Stout and a little supple. Sound work."
static func manner(t: Dictionary) -> String:
	var lean: String = " and a little ".join(PackedStringArray(t.leanings))
	if t.name:
		# The name says nothing of what it is.
		lean = patterns()[t.pattern].title+(", "+lean if lean else "")
	return (lean.left(1).to_upper()+lean.substr(1)+". " if lean else "")+("Singular." if t.name else GRADES[t.grade].capitalize()+" work.")

# "Head by Mara, haft by Thorn." With most, only that many people are named.
static func makers(t: Dictionary,most:=MOST_MAKERS) -> String:
	var by := {}
	for m in t.makers:
		by.get_or_add(m.who,[])
		if m.part and m.part not in by[m.who]:
			by[m.who].append(m.part)
	var said := []
	for who in by:
		# Alone in the solo game a traveller has no name.
		said.append((" and ".join(PackedStringArray(by[who])) if by[who] else "made")+" by "+(who if who else "you"))
	var rest := said.size()-most
	var line := ", ".join(PackedStringArray(said.slice(0,most)))
	if rest>0:
		line += " and another" if rest==1 else " and others"
	return line.left(1).to_upper()+line.substr(1)+"."

static func care(t: Dictionary) -> String:
	return t.care.capitalize()+"  ·  "+CARE[t.care]

# ---------------------------------------------------------------- the crafts

# Practice at a craft is a record of its own. It is never part of practice,
# lessons or standing, so no creature or teacher judges anybody by it.
const CRAFTS := ["Woodworking","Blacksmithing","Cooking","Stonecraft","Alchemy","Leatherworking","Tailoring"]
const DEPTHS := {"Newcomer":0,"Hand":15,"Maker":90,"Master":210}

# Ranks follow the curve that lessons use (training.gd).
static func depth(practice: int) -> String:
	var word := "Newcomer"
	for name in DEPTHS:
		if Training.rank(practice)>=DEPTHS[name]:
			word = name
	return word
