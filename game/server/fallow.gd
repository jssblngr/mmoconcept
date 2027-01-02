extends RefCounted

# Who lies fallow, and what settles while they do. Server only (fallow.gd has the rest).
#
# Nobody learns anything new lying down. What settles is a small part of what they have
# learned by playing since they last lay here, so whoever stays away gains nothing by it,
# and whoever comes back every day has it all. It never comes faster than a part of what
# a lucid may learn in a day, so that it pays less than being dreamt of. It goes by how
# long they have lain, and signing in and out makes no difference.

const Fallow = preload("res://fallow.gd")
const Amulet = preload("res://amulet.gd")
const DAY := 86400.0
const BRIEF := 60.0          # seconds: less is a lost connection, and nobody has slept

var home: WeakRef
var world:
	get: return home.get_ref()
# Kept with what lucids have learned (server/lucid.gd record): who -> rest, how much of what
# they have done has yet to settle, and lies, since when they have lain here, or 0.
var notes := {}
var since := {}              # who is in the world -> what they had learned as they came
var moved := false           # somebody has lain down or got up (server/host.gd)
var time := -1.0             # tests: the time it is

func _init(owner_world):
	home = weakref(owner_world)

func now() -> float:
	return time if time>=0 else Time.get_unix_time_from_system()

func day() -> float:
	return Fallow.DATA.day_dev if world.dev else DAY

func lies(who: String) -> bool:
	return notes.has(who) and notes[who].lies>0

func count() -> int:
	return notes.keys().filter(lies).size()

# The most that can settle in a day.
static func pace(book) -> float:
	return Fallow.DATA.a_day*preload("res://server/lucid.gd").allowance(book)

# How much has, for whoever has lain so many seconds. Not for somebody who owes the Earth:
# a nap is no way to pay him.
func settled(rest: float,book,slept: float) -> int:
	if book.debt>0 or slept<=0:
		return 0
	return maxi(0,floori(minf(minf(rest,pace(book)*slept/day()),preload("res://server/lucid.gd").room_for(book))))

# They leave the world, wherever they are (world.gd leave), or the server is closing.
func leave(g):
	if g.dream:
		return
	# With a moonstone amulet on, what settles is many times as much when they wake, as
	# everything is (amulet.gd). So here it counts as what it was before that.
	var done: int = maxi(0,g.book.practice-since.get(g.who,g.book.practice))
	if Amulet.helps(g.book):
		@warning_ignore("integer_division")
		done /= g.book.early
	since[g.who] = g.book.practice
	var here: bool = Fallow.holds(g.fight.motion) and g.fight.player.health>0
	if done==0 and not here and not notes.has(g.who):
		return
	var note: Dictionary = notes.get_or_add(g.who,{"rest":0.0,"lies":0.0})
	note.rest = minf(note.rest+done*Fallow.DATA.part,Fallow.DATA.keeps*pace(g.book))
	note.lies = now() if here else 0.0
	moved = true
	world.lucids.changed = true

# And are back (world.gd join).
func wake(g):
	if lies(g.who):
		var note: Dictionary = notes[g.who]
		var slept := now()-float(note.lies)
		var gain := settled(note.rest,g.book,slept)
		note.lies = 0.0
		if slept>=BRIEF or gain>0:
			world.tell(g.who,world.Sharing.MARK+Fallow.line("woke"))
			g.dirty = Fallow.mark(g.book,Fallow.LAIN) or g.dirty
		# With nothing in training there is nothing for it to go into, and it waits.
		var kept: int = g.book.dreamt(gain) if gain>0 else 0
		if kept>0:
			note.rest = maxf(0.0,note.rest-mini(kept,gain))
			g.changed = true
			g.dirty = true
			world.checkpoint(g)
			world.tell(g.who,world.Sharing.MARK+Fallow.line("settled"))
		moved = true
		world.lucids.changed = true
	since[g.who] = g.book.practice
	g.below = Fallow.holds(g.fight.motion)

# Once a second for everybody: whether they have come down, and any light they have.
func pass_by(g):
	var was: bool = g.below
	g.below = Fallow.holds(g.fight.motion)
	if not g.below:
		return
	if not was:
		g.fight.log_event(Fallow.line("in"))
	var said := Fallow.dims(g.book)
	if said:
		g.fight.log_event(said)
		g.changed = true
		g.dirty = true

# Their host has taken back their ranks (server/admin.gd): nothing of that settles any more.
# Whoever lies here goes on lying here. Also for the file, while no world is running.
static func emptied(kept,who: String) -> bool:
	if not kept is Dictionary or not kept.get(who) is Dictionary or not kept[who].get("rest"):
		return false
	kept[who]["rest"] = 0.0
	return true

func forget(who: String):
	moved = lies(who) or moved
	notes.erase(who)
	since.erase(who)

func record() -> Dictionary:
	for who in notes.keys():
		if notes[who].lies<=0 and notes[who].rest<1:
			notes.erase(who)
	return notes

# With care: whatever is spoilt is as if it had never been.
func restore(saved):
	for who in saved if saved is Dictionary else {}:
		var one = saved[who]
		if one is Dictionary and ["rest","lies"].all(func(k): return (one.get(k) is float or one.get(k) is int) and is_finite(one[k]) and one[k]>=0):
			notes[who] = {"rest":minf(one.rest,1e6),"lies":float(one.lies)}
	moved = true
