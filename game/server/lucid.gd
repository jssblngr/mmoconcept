extends RefCounted

# Lucids: a friend's traveller walks with somebody while the friend is signed out.
# Server only. Words and numbers are in data/lucid.json.
#
# A lucid is a Guest of the world with nobody at the other end (peer 0) and a dream
# in it. What asks for a peer leaves them out: they are no company for a teacher,
# learn nothing, win nothing and are in nobody's news. What they do is decided in
# lucid_mind.gd.
#
# Who comes is as strong as whoever dreams them, in the shape of their own training
# (measured). So nobody gains by having strong friends. What the friend learns comes
# out of the dreamer's own gains, exactly as with a share (sharing.gd), and is kept
# here until they sign in. No lucid ever touches anybody's save.
#
# When the friend signs in the dream goes on for a while (0.104), so that nobody loses
# a companion in the middle of something. But they are never both in one place, and by
# then nothing is learned asleep any more.
#
# Any number of people can dream of the same friend, side by side too. What the friend
# learns has one measure for the day all the same, however many they are (allowance).

const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Mind = preload("res://server/lucid_mind.gd")
const Fallow = preload("res://fallow.gd")
const Coal = preload("res://coal.gd")
static var DATA: Dictionary = Content.data("lucid")
# Between the friend and whoever dreams them, in the name a lucid goes by in the
# world. No traveller can have it in theirs (World.valid_name).
const BETWEEN := "~"
# What stands in a traveller's visits once they have had their part in a milestone.
const DEED := "stood_"
const DT := 1.0/60
const LEAST := 40            # what a lesson counts for at least, for the measure of a day

class Dream:
	var of := ""             # who dreams them,
	var who := ""            # and whom
	var owner := ""          # that friend's account
	var real                 # the friend's own record as they left it. It only judges what they learn
	var carry := 0.0
	var lying := 0.0         # seconds in which nobody near could raise them
	var again := 0           # the tick from which they can be led again
	var up := []             # who of that account is in the world by now: the friend, as a rule
	var left := 0.0          # and seconds until the dream is over because of it
	var mind = Mind.new()

# Weak, because the world owns this object; a strong pair would never free.
var home: WeakRef
var world:
	get: return home.get_ref()
var out := {}                # the name they go by here -> Guest
var tired := {}              # the same -> the tick from which they can come again
# Kept in lucid.json in world-data (record):
var met := {}                # "Mara Thorn" -> seconds near each other, until it is enough
var asleep := {}             # who -> what they have dreamt since they were last here
var changed := false
var stirred := {}            # whose client has something new to hear of those with them (told)
var date := -1               # tests: the day it is

func _init(owner_world):
	home = weakref(owner_world)

static func line(key: String,who:="",more:={}) -> String:
	var words := {"who":who}
	words.merge(more)
	return DATA.lines[key].format(words)

static func key(who: String,of: String) -> String:
	return who+BETWEEN+of

# The friend's own name, whoever's name is asked about.
static func real_name(tag: String) -> String:
	return tag.get_slice(BETWEEN,0)

func today() -> int:
	return date if date>=0 else int(Time.get_unix_time_from_system()/86400)

# ------------------------------------------------------------ how many

# How many this traveller may have with them.
static func places(book) -> int:
	var count: int = DATA.places
	for m in DATA.milestones:
		if DEED+m.falls in book.visits:
			count += 1
	return mini(DATA.most,count)

# A creature has fallen. Whoever had a real part in it has done it for good, if
# there were enough of them. Lucids are nobody here (draw.gd note).
func witness(s):
	for m in DATA.milestones:
		if m.falls!=s.definition.id:
			continue
		var there: Array = world.draw.took_part(s).filter(func(who): return world.people.has(who) and world.people[who].peer and not world.people[who].book.spared)
		if there.size()<m.people:
			return
		for who in there:
			var g = world.people[who]
			if DEED+m.falls not in g.book.visits:
				g.book.visits.append(DEED+m.falls)
				g.changed = true
				g.dirty = true

# ------------------------------------------------------------ who knows whom

static func pair(a: String,b: String) -> String:
	return a+" "+b if a<b else b+" "+a

func enough() -> float:
	return DATA.together_dev if world.dev else DATA.together

func acquainted(a: String,b: String) -> bool:
	return met.get(pair(a,b),0.0)>=enough()

# Once a second for each: another second with whoever is near.
func meet(g):
	for other in world.heeded.at(g.at):
		if other.who<=g.who or not other.peer or other.at.distance_to(g.at)>DATA.near:
			continue
		if g.book.owner and g.book.owner==other.book.owner:
			continue
		var both := pair(g.who,other.who)
		var had: float = met.get(both,0.0)
		if had<enough():
			met[both] = had+1
			changed = changed or had+1>=enough()

# Somebody new has this name, and nothing that whoever had it before left behind.
func forget(who: String):
	asleep.erase(who)
	world.fallow.forget(who)
	for both in met.keys():
		if who in both.split(" "):
			met.erase(both)
	changed = true

# ------------------------------------------------------------ coming and going

func with(who: String) -> Array:
	return out.values().filter(func(l): return l.dream.of==who)

# Somebody asks for a friend. The host has seen to it that they are friends, and
# that nobody of that account is signed in. Returns what to tell them.
func call_for(g,who: String,owner:="") -> String:
	var name_ := key(who,g.who)
	if g.fight.player.health<=0:
		return line("down",who)
	if who==g.who or owner and owner==g.book.owner:
		return line("own",who)
	if out.has(name_):
		return line("already",who)
	if awake(who,owner):
		return line("awake",who)
	if not acquainted(g.who,who):
		return line("new",who)
	if Fallow.holds(g.fight.motion):
		return line("under",who)
	if world.fallow.lies(who):
		return line("earth",who)
	if with(g.who).size()>=places(g.book):
		return line("full",who)
	if g.threatened():
		return line("danger",who)
	if world.tick<tired.get(name_,0):
		return line("tired",who)
	var real = record_of(who)
	if real==null or owner and real.owner!=owner:
		return line("lost",who)
	var l = world.guest()
	l.who = name_
	l.dream = Dream.new()
	l.dream.of = g.who
	l.dream.who = who
	l.dream.owner = real.owner
	l.dream.real = real
	l.book.file = ""         # nothing they do here is ever saved
	l.book.restore_record(likeness(real))
	l.book.lessons = measured(real.lessons,worth(g.book.lessons))
	l.book.practice = worth(l.book.lessons)
	l.book.apply_training()
	var p = l.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity
	p.facing = g.fight.player.facing
	l.last_health = p.health
	l.number = world.counted()
	appear(l,g)
	world.people[name_] = l
	out[name_] = l
	face(dreamt(who),g.who)
	changed = true
	stirred[g.who] = true
	return line("comes",who)

func awake(who: String,owner: String) -> bool:
	for g in world.people.values():
		if not g.dream and not g.unseen and (g.who==who or owner and g.book.owner==owner):
			return true
	return false

# Their record as they left it, with what they have dreamt since. Never written.
func record_of(who: String):
	for l in out.values():
		if l.dream.who==who:
			return l.dream.real      # they walk with somebody else as well
	var book = Wardrobe.new()
	if not book.restore(world.path_for(who)) or book.fresh:
		return null
	book.file = ""
	book.dreamt(int(asleep.get(who,{}).get("gain",0)))
	return book

# Whether they come along with an ember in their hand or a sword: by what they have
# learned, since either side can learn from the other (turning.gd).
static func mends(real) -> bool:
	return real.has_ember() and Training.bright(real.profession,Training.levels(real.lessons))>=Training.EMBER.raises_from

# What of them comes along: who they are, what they wear and strike with. Not
# what they carry, own, owe or are in the middle of.
static func likeness(real) -> Dictionary:
	var heals := mends(real)
	var worn: Dictionary = real.worn.duplicate()
	for hand in ["Left","Right","Neck"]:
		worn[hand] = ""
	return {"version":real.archive.NEWEST,"practice":0,"bag":{},"worn":worn,
		"profession":real.profession,"stone":heals,"hood":real.hood,
		"body":real.body,"under":real.under,"guise":real.guise,"geared":real.geared,
		"blade":real.blade,"arms":real.arms.duplicate(),
		"visits":real.visits.filter(func(id): return id in [Training.BORN,"weighted_hilt"] or heals and id==Coal.LIT)}

# What all of somebody's lessons have taken.
static func worth(lessons: Dictionary) -> int:
	var total := 0
	for skill in lessons:
		total += int(lessons[skill])
	return total

# The same training at another size: every rank times one factor, so that all of it
# is worth no more than this. Some skills come along as they are (whole), because a
# Healer who can raise nobody would be no Healer.
static func measured(own: Dictionary,most: int) -> Dictionary:
	var ranks := {}
	for skill in own:
		if Training.rank(int(own[skill]))>0:
			ranks[skill] = Training.rank(int(own[skill]))
	var kept := {}
	var room := int(most*DATA.whole_most)
	for skill in DATA.whole:
		var keeps: int = mini(ranks.get(skill,0),Training.rank(room))
		if keeps>0:
			kept[skill] = keeps
			room -= Training.threshold(keeps)
	if ranks.keys().all(func(skill): return skill in DATA.whole):
		ranks.merge({"Endurance":1,"Poise":1})
	var low := 0.0
	var high := 400.0
	var best := {}
	for i in 40:
		var by := (low+high)/2
		var tried := {}
		for skill in ranks:
			var n := maxi(kept.get(skill,0),roundi(ranks[skill]*by))
			if skill in DATA.whole and by<1:
				n = kept.get(skill,0)
			var cap: int = Training.cap(skill)
			tried[skill] = Training.threshold(mini(n,cap) if cap>0 else n)
		if worth(tried)<=most:
			low = by
			best = tried
		else:
			high = by
	best.merge({"Endurance":0,"Poise":0})
	return best

# Beside whoever dreams them: a step behind if there is room, or wherever there is.
func appear(l,g):
	var m = g.fight.motion
	var to = l.fight.motion
	var behind: Vector2 = -g.fight.player.facing if g.fight.player.facing else Vector2.DOWN
	var spot: Vector2 = m.point
	for i in 12:
		var way := behind.rotated((i+1)/2*(PI/6)*(1 if i%2 else -1))
		if range(1,6).all(func(k): return m.clear_spot(m.point+way*.34*k)) and m.hold_gates(m.point,m.point+way*1.7)==m.point+way*1.7:
			spot = m.point+way*1.7
			break
	to.point = spot
	to.storey = m.storey
	to.velocity = Vector2.ZERO
	l.at = spot
	l.dream.mind.forget()

func part(l,said:="",urgent:=false):
	out.erase(l.who)
	stirred[l.dream.of] = true
	world.untended(l)
	l.fight.care.release()
	world.making.forget(l.who)
	world.gone(l)
	world.weather.trails.forget(l.who)
	if said:
		world.tell(l.dream.of,world.Sharing.MARK+line(said,l.dream.who),urgent)

# Whoever dreams lets one go, or everybody.
func let_go(of: String,who:="") -> String:
	var these := with(of).filter(func(l): return not who or l.dream.who==who)
	for l in these:
		part(l)
	return line("goes",these[0].dream.who) if these.size()==1 else line("none") if these.is_empty() else ""

# They have left the world, or gone to ground.
func leave(who: String):
	for l in with(who):
		part(l)

# ------------------------------------------------------------ waking up

func lasts() -> float:
	return DATA.wakes_dev if world.dev else DATA.wakes

# Somebody has come into the world: whoever dreams of them, or of another of their
# account, won't for much longer. Not from anew if they had only lost their connection.
func wake(g):
	for l in out.values():
		var d: Dream = l.dream
		if g.who in d.up or d.who!=g.who and (not g.book.owner or d.owner!=g.book.owner):
			continue
		var already := not d.up.is_empty()
		d.up.append(g.who)
		if not apart_from(l,g) and not already:
			d.left = lasts()
			d.carry = 0.0
			stirred[d.of] = true
			world.tell(d.of,world.Sharing.MARK+line("stirs",d.who),true)

# And has left it again (world.gd gone): the dream holds, and goes by them as they are now.
func settle(g):
	var real
	for l in out.values():
		var d: Dream = l.dream
		if g.who not in d.up:
			continue
		if d.who==g.who and world.fallow.lies(g.who):
			part(l,"earth")
			continue
		if d.who==g.who:
			if real==null:
				# Their save may still be on its way to the disk, and from the same record.
				real = Wardrobe.new()
				real.restore_record(g.book.as_they_stand().duplicate(true))
				real.file = ""
			d.real = real
		d.up.erase(g.who)
		if d.up.is_empty():
			stirred[d.of] = true
			world.tell(d.of,world.Sharing.MARK+line("settles",d.who))

func too_near(a,b) -> bool:
	return a.fight.motion.point.distance_to(b.fight.motion.point)<DATA.both

# Too near to whoever has woken up: the lucid goes. Returns whether it has.
func apart_from(l,g) -> bool:
	if not too_near(l,g):
		return false
	part(l,"near" if g.who==l.dream.who else "woke",true)
	return true

# Once a tick, after everybody has moved and before anybody is told: nobody is ever in
# one place with their own lucid. DATA.both is at least twice as far as anybody is shown
# (World.INTEREST), so nobody between them sees the two either.
func keep_apart():
	for l in out.values():
		for who in l.dream.up:
			if world.people.has(who) and apart_from(l,world.people[who]):
				break

# The friend is up. When the time is over they go, but not in the middle of a fight or
# from beside somebody who has fallen, unless that takes very long. Returns whether they
# have gone.
func fades(l,g) -> bool:
	var d: Dream = l.dream
	var before := d.left
	d.left -= DT
	var last: float = lasts()*DATA.almost
	if before>last and d.left<=last:
		world.tell(d.of,world.Sharing.MARK+line("almost",d.who),true)
	if d.left>0 or d.left>-DATA.over and (d.mind.target or g.fight.player.health<=0 or g.threatened() or l.threatened()):
		return false
	part(l,"woke",true)
	return true

# What the friend knows of it, once they are here: whose face it was, and that they have
# learned something, if they have.
func remember(g):
	var note: Dictionary = asleep.get(g.who,{})
	if not note.get("with",""):
		return
	world.tell(g.who,world.Sharing.MARK+line("crowd" if note.get("more",false) else "dreamt",g.who,{"with":note["with"]}))
	g.dirty = Fallow.mark(g.book,Fallow.DREAMT) or g.dirty
	if note.gain>0:
		g.book.dreamt(note.gain)
		g.changed = true
		g.dirty = true
		world.checkpoint(g)
		world.tell(g.who,world.Sharing.MARK+line("learned",g.who))
	note.merge({"gain":0,"with":"","more":false},true)
	changed = true

# Their host has taken back their ranks: nobody dreams of them as they were, and what
# they learned by it goes too. When and with whom it was stays.
func unlearn(who: String):
	for l in out.values():
		if l.dream.who==who:
			part(l,"goes")
	changed = emptied(asleep,who) or changed
	changed = world.fallow.emptied(world.fallow.notes,who) or changed

# Whether there was anything. Also for the file, while no world is running (admin.gd).
static func emptied(notes,who: String) -> bool:
	if not notes is Dictionary or not notes.get(who) is Dictionary or not notes[who].get("gain"):
		return false
	notes[who]["gain"] = 0
	return true

# ------------------------------------------------------------ a tick

func advance():
	for l in out.values():
		var d: Dream = l.dream
		var g = world.people.get(d.of)
		if g==null or not g.peer:
			part(l)
			continue
		if d.up and fades(l,g):
			continue
		# The Moon doesn't see into the Fallow, and he is who sends them.
		if Fallow.holds(g.fight.motion) or Fallow.holds(l.fight.motion):
			part(l,"door")
			continue
		var p = l.fight.player
		if p.health<=0:
			d.mind.release(world,l,g,"start")
			# Left behind, they are as good as alone, whoever else is there.
			d.lying = d.lying+DT if p.fall==2 or l.fight.motion.point.distance_to(g.fight.motion.point)>DATA.waits else 0.0
			if d.lying>DATA.stays:
				tired[l.who] = world.tick+int(DATA.rest*60)
				part(l,"fallen")
			continue
		d.lying = 0.0
		d.mind.think(world,l,g)

# ------------------------------------------------------------ what they are told to do

# Every order there is, in the order of the toolbar (client orders.gd). It shows what
# it is told of, so whatever else follows somebody one day can know others.
const ORDERS := ["free","close","wait","lead"]

# Everybody who walks with them does as they say. Only one can be led: whoever is
# nearest. Returns what to tell them if it can't be.
func order(g,what: String) -> String:
	var these := with(g.who)
	if these.is_empty() or what not in ORDERS:
		return ""
	if what!="lead":
		for l in these:
			l.dream.mind.release(world,l,g)
			l.dream.mind.tell(l,what)
		stirred[g.who] = true
		return ""
	var from: Vector2 = g.fight.motion.point
	these.sort_custom(func(a,b): return a.fight.motion.point.distance_squared_to(from)<b.fight.motion.point.distance_squared_to(from))
	var l = these[0]
	var who: String = l.dream.who
	if g.light or g.fight.player.health<=0:
		return line("down",who)
	if these.any(func(one): return one.dream.mind.led>0):
		return ""
	if world.making.busy(g.who):
		return line("hands",who)
	# Their client counts by its own clock, and may be a moment ahead.
	if world.tick<l.dream.again-60 or l.fight.player.health<=0:
		return line("sleepy",who)
	if not in_reach(l,g):
		return line("apart",who)
	g.halt()
	g.tending = false
	g.fight.care.release()
	g.fight.archery.lower()
	l.dream.mind.lead(g,DATA.lead)
	stirred[g.who] = true
	return line("leads",who)

func in_reach(l,g) -> bool:
	return l.fight.motion.shares_space(g.fight.motion) and l.fight.motion.point.distance_to(g.fight.motion.point)<=DATA.reach+1

# They do something with their own hands, and for that the eyes have to be open.
func look_up(g):
	for l in with(g.who):
		l.dream.mind.release(world,l,g,"opens")

# What their client shows (protocol.gd S_ORDERS).
func told(who: String) -> Array:
	return with(who).map(func(l): return [l.who,l.dream.who,l.dream.mind.order,snappedf(l.dream.mind.led,.1),snappedf(maxf(0,(l.dream.again-world.tick)/60.0),.1),ORDERS,
		snappedf(maxf(0,l.dream.left),.1) if l.dream.up else -1.0,lasts()])

# ------------------------------------------------------------ what they learn

func dreamt(who: String) -> Dictionary:
	return asleep.get_or_add(who,{"gain":0,"day":0,"today":0,"with":"","more":false})

# Whom they saw last, and whether there was anybody else.
func face(note: Dictionary,of: String):
	note.more = note.get("more",false) or note["with"] not in ["",of]
	note["with"] = of

# The most a friend can learn in a day by all who dream of them together: what their next
# lesson takes, but no more than day_most, because lessons take more and more. So nobody
# does better asleep than by playing for a few minutes.
static func allowance(book) -> int:
	return mini(int(DATA.day_most),ceili(DATA.a_day*maxi(LEAST,book.next_lesson())))

# Their part of a gain, exactly as with a share, up to a measure for the day. What
# doesn't reach them stays with whoever dreams them. Returns what that one keeps.
func share(earner: String,kind: Dictionary,gain: int,kept: int) -> int:
	if out.is_empty():
		return kept
	for l in with(earner):
		var d: Dream = l.dream
		if d.up:
			continue             # they are awake, and learn by what they do themselves
		var note := dreamt(d.who)
		face(note,earner)
		changed = true
		if note.day!=today():
			note.day = today()
			note.today = 0
		var room := mini(room_for(d.real),allowance(d.real)-int(note.today))
		var owed: float = gain*world.Sharing.FRACTION*d.real.share_of(kind)+d.carry
		var units := clampi(floori(owed),0,mini(kept,maxi(0,room)))
		d.carry = minf(owed-units,1.0)
		if units>0:
			kept -= units
			d.real.dreamt(units)
			note.gain += units
			note.today += units
	return kept

# How much they can take in before the set they are at runs out.
static func room_for(book) -> int:
	if book.exhausted:
		return book.debt
	if not book.focus:
		return 1<<30
	return book.debt+maxi(0,Training.threshold(book.lesson_end(book.focus))-book.lessons[book.focus])

# ------------------------------------------------------------ being kept

func record() -> Dictionary:
	for who in asleep.keys():
		if not asleep[who]["with"] and asleep[who].day!=today():
			asleep.erase(who)
	return {"met":met,"asleep":asleep,"fallow":world.fallow.record()}

# With care: whatever is spoilt is as if it had never been.
func restore(saved):
	if not saved is Dictionary:
		return
	world.fallow.restore(saved.get("fallow"))
	var known = saved.get("met")
	for both in known if known is Dictionary else {}:
		if number(known[both]):
			met[both] = float(known[both])
	var notes = saved.get("asleep")
	for who in notes if notes is Dictionary else {}:
		var one = notes[who]
		if one is Dictionary and ["gain","day","today"].all(func(k): return number(one.get(k))) and one.get("with") is String:
			asleep[who] = {"gain":int(one.gain),"day":int(one.day),"today":int(one.today),"with":one["with"],"more":one.get("more")==true}

static func number(n) -> bool:
	return (n is float or n is int) and is_finite(n) and n>=0 and n<1e9
