extends RefCounted

# SPOILERS. The Sun's fire that a Fighter carries to the dead fire of the kneeling company
# (data/sunfire.json). It catches in the lighthouse (sunglass.gd), and from then on it is
# a torch like any other that burns down and can go out (torch.gd), only that it is hers.
# The next may be lit from the last, and somebody else's from it, if they have been told to
# bring one too. When it goes out it begins again there. Rain does it no harm: nobody could
# do anything about that, and it is one more way to tell.
#
# Whose flame it is lives in book.fire, and is only ever changed where the record lives: on
# the server, or in solo play. A client is told that a torch burns so, and how high the
# company's fire stands. Which light is on whose torch it can't say.

const Content = preload("res://content.gd")
const Loan = preload("res://loan.gd")
const Shun = preload("res://shun.gd")
static var DATA: Dictionary = Content.data("sunfire")
static var WORDS: Dictionary = DATA.words
const TORCH := "torch"
const KEY := "sunfire"        # the question that comes after
const ABOUT := 2.5            # whoever is this near the gap has come for it
const TRY := Vector2(6150,4056)  # where a try begins (coast.gd): on the lane, where the candles have stopped
const SEEN := 90.0            # and it is seen from here
const FADES := 60.0           # seconds it takes to burn down at the end
const CALLS := .3             # how far it has caught when it is noticed,
const CALLED := 90.0          # by whatever has its stones this near, in metres,
const COMES := 34.0           # and is up in the trees so near at once

var kneels := {}              # who -> for how many seconds it has been catching from theirs
var burns := 0.0              # seconds it still burns
var high := 0.0               # how high it stands, 0 to 1
var called := false
var _colds := {}              # who has been told that theirs won't do

# ---------------------------------------------------------------- what is kept

# asked: whether the teacher has told them. hers: whether the torch in their hand burns with
# her fire. done: whether the company's has caught from it. gone: it has just gone
# out. rained: they have noticed that it doesn't mind the rain.
static func blank() -> Dictionary:
	return {"asked":false,"hers":false,"done":false,"gone":false,"rained":false}

static func bare(book) -> bool:
	return not book.fire.asked

static func kept(book) -> Dictionary:
	return {"hers":book.fire.hers and book.holding(TORCH)!="","done":book.fire.done}

static func read(saved,lit: bool) -> Dictionary:
	var it := blank()
	if saved is Dictionary:
		it.asked = true
		it.done = saved.get("done") is bool and saved.done
		it.hers = lit and not it.done and saved.get("hers") is bool and saved.hers
	return it

# Whether they are on it: told, and it doesn't burn yet.
static func on(book) -> bool:
	return book.fire.asked and not book.fire.done and Loan.part(book,Loan.KINDLE)>0 and Loan.may_learn(book,Loan.KINDLE)==Loan.NOT_YET

# ---------------------------------------------------------------- the teacher

# What the teacher says instead of the lesson.
static func tell(book) -> String:
	var new: bool = not book.fire.asked
	book.fire.asked = true
	return WORDS.tells if new else WORDS.again

static func offers(book,id: String) -> Array:
	return [[KEY,WORDS.ask]] if id==Loan.ALL.kindle.teacher and on(book) else []

static func answer(book,id: String,key: String) -> String:
	return WORDS.where if key==KEY and offers(book,id) else ""

# The first thing the teacher says to whoever comes back from there, and with that it is earned.
static func welcome(book,id: String) -> String:
	if id!=Loan.ALL.kindle.teacher or not book.fire.done or Loan.may_learn(book,Loan.KINDLE)!=Loan.NOT_YET:
		return ""
	book.visits.append(Loan.EARNED+Loan.KINDLE)
	return WORDS.smoke

# ---------------------------------------------------------------- the flame

# Whether a torch of theirs would catch in the lighthouse.
static func wants(book) -> bool:
	return on(book) and not book.fire.hers and book.holding(TORCH)!=""

static func light(book):
	book.burned = 0.0
	take(book,WORDS.lit)

static func take(book,line: String):
	book.fire.hers = true
	book.fire.gone = false
	book.fight.log_event(line)

# Rain falls on it, and nothing comes of it. Said once.
static func rained_on(book,rain: float):
	if hers(book) and not book.fire.rained and rain>.1:
		book.fire.rained = true
		book.fight.log_event(WORDS.rain)

static func hers(book) -> bool:
	return book.seen.get("hers",false) if book.viewing else book.fire.hers and book.holding(TORCH)!=""

# It is out, however that came about (wardrobe.gd add, torch.gd burn).
static func lose(book):
	if book.fire.hers:
		book.fire.hers = false
		book.fire.gone = true

# Once a second. True when there was something to say.
static func tend(book) -> bool:
	if book.fire.hers and book.holding(TORCH)=="":
		lose(book)
	if not book.fire.gone:
		return false
	book.fire.gone = false
	if not book.fire.done:
		book.fight.log_event(WORDS.out)
	return true

# Twice a second, in shared play: whoever holds a torch close to somebody's that burns so has
# it too, after a moment. people: books of whoever is here and on their feet. Returns the
# books whose torch has just taken.
const NEAR := 1.7            # metres
const LOOKS := 3
var _held := {}              # who holds theirs to one, and for how many looks
func pass_on(people: Array) -> Array:
	var out := []
	var held := {}
	var lit := people.filter(func(b): return hers(b))
	if lit:
		for book in people:
			if not wants(book):
				continue
			for other in lit:
				if other.fight.motion.shares_space(book.fight.motion) and other.fight.motion.point.distance_to(book.fight.motion.point)<NEAR:
					var id: int = book.get_instance_id()
					held[id] = _held.get(id,0)+1
					if held[id]>=LOOKS:
						held.erase(id)
						take(book,WORDS.takes)
						other.fight.log_event(WORDS.gives)
						out.append(book)
					break
	_held = held
	return out

# ---------------------------------------------------------------- the company's fire

static func hearth() -> Vector2:
	return DATA.hearth

static func gap() -> Vector2:
	return DATA.gap

func busy() -> bool:
	return burns>0 or high>0 or not kneels.is_empty()

# Every step while anybody is about there or it burns. people: [who, book] for whoever is
# here, awake and on their feet. Returns who has just done it.
func step(dt: float,people: Array,roster) -> Array:
	var done := []
	var there := {}
	for one in people:
		var book = one[1]
		var motion = book.fight.motion
		if motion.storey!=0 or motion.point.distance_to(gap())>ABOUT:
			continue
		if hers(book) and not book.fire.done:
			if motion.point.distance_to(gap())>DATA.near:
				continue
			there[one[0]] = true
			if not kneels.has(one[0]):
				kneels[one[0]] = 0.0
				book.fight.log_event(WORDS.taking)
			kneels[one[0]] += dt
			if kneels[one[0]]>=DATA.catches:
				kneels.erase(one[0])
				book.fire.done = true
				book.fire.hers = false
				burns = DATA.burns
				book.fight.log_event(WORDS.caught)
				done.append(one[0])
		elif on(book) and book.holding(TORCH) and not _colds.has(one[0]):
			_colds[one[0]] = true
			book.fight.log_event(WORDS.cold)
	for who in kneels.keys():
		if not there.has(who):
			kneels[who] -= dt*2.0
			if kneels[who]<=0:
				kneels.erase(who)
	burns = maxf(0.0,burns-dt)
	var part: float = kneels.values().max()/DATA.catches if kneels else 0.0
	high = move_toward(high,maxf(minf(1.0,burns/FADES),part*.5),dt*(.25 if burns>0 else .5))
	if part<=0 and burns<=0:
		called = false
	elif not called and maxf(part,float(burns>0))>=CALLS and roster and roster.sight.night:
		called = true
		for one in people:
			if there.has(one[0]):
				call_them(one[1].fight)
				break
	return done

# It is warm there for the first time in years, and what lives among the nearest stones
# notices from further off than it would a torch. They are in the trees, where nobody sees
# them, so nobody sees them come either.
func call_them(e):
	for s in e.actors:
		if not Shun.is_one(s) or s.health<=0 or s.home.distance_to(hearth())>CALLED:
			continue
		if s.bedded:
			e.get_up(s)
		Shun.draw_lots(e,s)
		if s.decoy or s.mood not in [Shun.STONE,Shun.ALOFT] or s.mood==Shun.STONE and not Shun.unseen_by_all(e.roster.sight,s.point):
			continue
		s.unseen = true
		s.asleep = false
		Shun.turn_to(s,Shun.ALOFT)
		s.post = Vector2.INF
		if s.point.distance_to(hearth())>COMES:
			s.point = hearth()+hearth().direction_to(s.point)*COMES
	e.list_up()

# While it burns it is a light like any other to them.
func shine(sight):
	if burns>0 and high>.3:
		sight.fires.append([hearth(),DATA.warms*high,false,1.0])
