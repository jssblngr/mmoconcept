extends RefCounted

# Turning: whoever learns from a teacher of another side forgets what lies far from it,
# the furthest fastest (docs/lore.md, trainers that pull). Numbers and words are in
# data/teachers.json, turning. How far apart two lessons lie is in training.gd (away).
#
# What was forgotten is not lost. The experience it once took is kept at the back of their
# head, and pays for up to so many more ranks for each lesson they earn on their new side.
# It never pays for more than it once cost. So everything they have learned, all that
# waits and all that is kept always add up to what they have earned (archive.gd checks it),
# and nobody gains anything by going to and fro.
#
# Nothing happens in the middle of a lesson. The rank they earn, what it costs them and
# what comes of that are one step, here, where the record lives. A client is told which
# lessons wear at what, and never how much of it is left (wardrobe.gd view).

const NONE := 0
const LITTLE := 1
const MUCH := 2

# kept: experience. due: the part of a rank they have coming. waning: for each skill, the
# part of its last rank that has worn away. That rank still counts until all of it has.
static func blank() -> Dictionary:
	return {"kept":0,"due":0.0,"waning":{}}

static func bare(book) -> bool:
	return book.turning.kept<=0 and book.turning.due<=0 and book.turning.waning.is_empty()

# What a lesson in this would wear at, as they stand: [how hard, which skills], the one
# that loses most first.
static func takes(book,skill: String) -> Array:
	var T = book.Training
	var wears: Dictionary = T.wears(T.levels(book.lessons),skill)
	if wears.is_empty():
		return [NONE,[]]
	var names := wears.keys()
	names.sort_custom(func(a,b): return wears[a]>wears[b] if wears[a]!=wears[b] else a<b)
	var all := 0.0
	for old in wears:
		all += wears[old]
	return [LITTLE if all<T.TURNING.little else MUCH,names]

# They have earned a lesson in this, and have it. Returns what they know less of for it.
static func lesson(book,skill: String) -> Array:
	var T = book.Training
	var t: Dictionary = book.turning
	var gone := []
	var wears: Dictionary = T.wears(T.levels(book.lessons),skill)
	for old in wears:
		var part: float = t.waning.get(old,0.0)+wears[old]
		while part>=1-1e-9 and book.level(old)>0:
			part = maxf(0.0,part-1)
			t.kept += drop(book,old)
			if old not in gone:
				gone.append(old)
		if book.level(old)>0 and part>1e-9:
			t.waning[old] = part
		else:
			t.waning.erase(old)
	if t.kept<=0:
		t.due = 0.0
		return gone
	t.due += T.TURNING.rate*T.pull(skill)
	while t.due>=1-1e-9:
		var level: int = book.level(skill)
		var price: int = T.threshold(level+1)-T.threshold(level)
		if price>t.kept or T.remaining(skill,book.lessons)==0:
			break
		t.due = maxf(0.0,t.due-1)
		t.kept -= price
		book.lessons[skill] += price
		go_along(book,skill)
	# What can't be paid now isn't owed later, or it would pile up.
	t.due = fmod(t.due,1.0)
	return gone

# One rank less. Whatever was begun of the next goes down with it, and what both took
# comes back.
static func drop(book,skill: String) -> int:
	var T = book.Training
	var level: int = book.level(skill)
	var had: int = book.lessons[skill]
	@warning_ignore("integer_division")
	var begun: int = (had-T.threshold(level))*level/(level+1)
	book.lessons[skill] = T.threshold(level-1)+begun
	if book.materials.has(skill) and book.starts[skill]>level-1:
		book.starts[skill] = level-1
		book.materials[skill] = mini(book.materials[skill],level-1+T.batch(book.profession,skill))
	return had-book.lessons[skill]

# A rank that was paid for uses up none of their materials.
static func go_along(book,skill: String):
	if not book.materials.has(skill):
		return
	var top: int = book.Training.cap(skill)
	book.materials[skill] = mini(book.materials[skill]+1,top) if top else book.materials[skill]+1
	book.starts[skill] = mini(book.starts[skill]+1,book.materials[skill]-1)

# "Force", "Force and Aim", "Force, Aim and Poise", or the first few "and more".
static func named(book,skills: Array,most:=3) -> String:
	var titles := skills.map(func(skill): return book.Training.title(skill))
	if titles.size()>most:
		return ", ".join(titles.slice(0,most))+" and more"
	return titles[0] if titles.size()==1 else ", ".join(titles.slice(0,-1))+" and "+titles[-1] if titles else ""

# What to say of it, in words alone: "" for a lesson that wears at nothing. Without the
# lesson's name for where that stands beside it.
static func warning(book,skill: String,taken: Array,most:=3) -> String:
	if taken[0]==NONE:
		return ""
	var words: Dictionary = book.Training.TURNING.words
	var line: String = words["wears" if taken[0]==MUCH else "wears_little"].format({"lesson":book.Training.title(skill),"skills":named(book,taken[1],most)})
	if skill:
		return line
	line = line.strip_edges().trim_suffix(".")
	return line.left(1).to_upper()+line.substr(1)

# ---------------------------------------------------------------- the save

static func kept(book) -> Dictionary:
	return book.turning.duplicate(true)

# Spoilt is spoilt: what is kept has to add up with everything else (archive.gd).
static func valid(saved,Training) -> bool:
	if not saved is Dictionary or not fine(saved.get("kept"),0,1e12) or saved.kept!=floor(saved.kept) or not fine(saved.get("due"),0,1) or not saved.get("waning") is Dictionary:
		return false
	for skill in saved.waning:
		if not skill is String or not Training.sided(skill) or not fine(saved.waning[skill],0,1):
			return false
	return true

static func fine(n,low: float,high: float) -> bool:
	return (n is float or n is int) and is_finite(n) and low<=n and n<=high

static func read(saved) -> Dictionary:
	var out := blank()
	if saved is Dictionary:
		out.kept = int(saved.kept)
		out.due = float(saved.due)
		for skill in saved.waning:
			out.waning[skill] = float(saved.waning[skill])
	return out
