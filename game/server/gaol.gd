extends RefCounted

# Who is kept in the gaol at Fort Rostock, for how long, and where they go afterwards (0.112).
#
# Server only. The host puts people here in the server's console (admin.gd jail, solitary,
# free and jailed), and a game master from the list they have in the game (gm.gd). Nothing
# any other client sends can.
#
# There are two ways to be kept. Behind bars somebody has the run of the four open cells and
# the passage before them, with whoever else is there. Nothing locks, for anybody may sit
# there: whoever has to stay is put back when they go past the gate (watch). In solitary they
# are in a shut cell, which has no gap in its walls (world/pieces/gaol.gd), so they come out
# when the host or the clock lets them, and by no other way.
#
# What the host decided only the host changes (by_host): gm.gd asks before it does anything.
#
# A sentence belongs to an account, or another traveller on it would do instead. It runs by
# the clock on the wall, whether they are here or not. Each traveller is put back where they
# were fetched from: a cell is no free ride to the frontier, and no place to strand anybody.
# A game master can look in on somebody, and goes again as they came.
#
# Kept in gaol.json in world-data (record).

# The middle of the house, and the cells in its own metres, east and south of that.
# tests/gaol.gd holds these to the house as it stands.
const AT := Vector2(5489.8,4151.4)
const HALF := Vector2(9.8,5.0)
const WALLS := [-9.8,-7.25,-4.7,-2.15,.4]
const BACK := 2.0
const BARS := 3.1                     # where the guard room begins
const CELLS := [-9.8,-6.575,-3.35,-.125,3.1]   # the open cells lie between these
const STEP := Vector2(6.5,.35)        # inside the front door, for whoever has nowhere to go back to
# Where the first in a cell stands, and then the others if there are more than cells.
const PLACES := [Vector2(.28,3.55),Vector2(.28,2.70),Vector2(.28,4.35),Vector2(-.53,3.12),Vector2(-.53,3.95)]
const BUNKS := [Vector2(2.1,-3.1),Vector2(1.5,-4.1),Vector2(2.6,-4.1),Vector2(1.5,-2.2),Vector2(2.6,-2.2)]   # the same in an open one, from its west side
const USUAL := 30.0                   # minutes
const MOST := 30*24*60.0
const REMIND := 300                   # seconds between one word of how long it still is and the next
const AGAIN := 10                     # and between two times they hear that the gate is not for them
const WORDS := {
	"in":"%s has put you %s at Fort Rostock for %s.",
	"why":"%s has put you %s at Fort Rostock for %s: %s",
	"bars":"behind bars in the gaol",
	"alone":"in solitary in the gaol",
	"host":"Your host",
	"gm":"%s, a game master,",
	"gate":"Not past the bars yet. %s to go.",
	"still":"You are in the gaol at Fort Rostock. %s to go.",
	"out":"Your time in the gaol is over. You are back where you were.",
	"go":"Your time in the gaol is over. You can go.",
	"goto":"Not from in here.",
	"lucid":"Nobody can sleepwalk into the gaol.",
}

# Weak, because the world owns this object; a strong pair would never free. The console has
# one without a world while the server is stopped.
var home: WeakRef
var world:
	get: return home.get_ref() if home else null
# account -> {"who", "from", "until" (seconds since 1970), "why", "barred" (or else in
# solitary), "cell", "by" (a game master, or "" for the host)}
var held := {}
var back := {}         # traveller -> [east, north, storey, over ice]
var changed := false
var told := {}         # traveller -> when they last heard how long it still is
var turned := {}       # traveller -> when they were last told so at the gate
var ahead := 0.0       # for tests: how far the clock on the wall has been put on

func _init(owner_world=null):
	home = weakref(owner_world) if owner_world else null

func now() -> float:
	return Time.get_unix_time_from_system()+ahead

# ------------------------------------------------------------ who, and how long

# What is left of an account's sentence, in seconds. Nothing, and it is free.
func left(owner: String) -> float:
	return maxf(held[owner].until-now(),0.0) if held.has(owner) else 0.0

func holds(g) -> bool:
	return not g.dream and left(g.book.owner)>0

# Whether it was the host who put them there, and not a game master.
func by_host(owner: String) -> bool:
	return left(owner)>0 and not held[owner].by

static func manner(barred: bool) -> String:
	return WORDS.bars if barred else WORDS.alone

# In place of any they had. By the host, unless a game master is named. In solitary, unless
# it is to be behind bars.
func jail(owner: String,who: String,minutes: float,why:="",by:="",barred:=false) -> int:
	var t := now()
	var cell: int = held[owner].cell if held.has(owner) and held[owner].barred==barred else emptiest(barred)
	held[owner] = {"who":who,"from":t,"until":t+clampf(minutes,1.0,MOST)*60,"why":why,"barred":barred,"cell":cell,"by":by}
	changed = true
	var whose: String = WORDS.gm%by if by else WORDS.host
	for g in here(owner):
		told[g.who] = t
		var said := [whose,manner(barred),lasting(held[owner].until-t)]
		world.tell(g.who,WORDS.why%(said+[why]) if why else WORDS["in"]%said,true)
		watch(g)
	return cell

# Whether there was anything to free them from.
func release(owner: String) -> bool:
	if not held.erase(owner):
		return false
	changed = true
	for g in here(owner):
		watch(g)
	return true

func here(owner: String) -> Array:
	return world.people.values().filter(func(g): return g.ear() and not g.dream and g.book.owner==owner) if world and owner else []

# Everybody in the world who is kept here, by name, or only those the host put here.
func names(hosts:=false) -> Array:
	if held.is_empty():
		return []
	var out: Array = world.people.values().filter(func(g): return g.ear() and holds(g) and (not hosts or by_host(g.book.owner))).map(func(g): return g.who)
	out.sort()
	return out

# A cell of their own while there is one.
func emptiest(barred:=false) -> int:
	var many := []
	many.resize((CELLS if barred else WALLS).size()-1)
	many.fill(0)
	for owner in held:
		if left(owner)>0 and held[owner].barred==barred:
			many[held[owner].cell] += 1
	return many.find(many.min())

static func lasting(seconds: float) -> String:
	var minutes := maxi(1,ceili(seconds/60-.01))
	if minutes<120:
		return "1 minute" if minutes==1 else "%d minutes" % minutes
	var hours := ceili(minutes/60.0-.01)
	return "%d hours" % hours if hours<48 else "%d days" % ceili(hours/24.0-.01)

# "45", "45m", "2h" or "3d" in minutes, or nothing if it is no length of time.
static func minutes_of(word: String) -> float:
	var last := word.right(1).to_lower()
	var each: float = {"m":1.0,"h":60.0,"d":1440.0}.get(last,0.0)
	var number := word.left(-1) if each else word
	if number.length()>7 or "e" in number.to_lower() or not number.is_valid_float():
		return 0.0
	return maxf(float(number),0.0)*(each if each else 1.0)

# ------------------------------------------------------------ where

static func inside(p: Vector2) -> Vector2:
	return Vector2(p.x-AT.x,AT.y-p.y)

# Which shut cell this is in, or -1.
static func cell_at(motion) -> int:
	var p := inside(motion.point)
	if motion.storey!=0 or p.y<=BACK or p.y>=HALF.y:
		return -1
	for i in WALLS.size()-1:
		if p.x>WALLS[i] and p.x<WALLS[i+1]:
			return i
	return -1

static func in_house(motion) -> bool:
	var p := inside(motion.point)
	return motion.storey==0 and absf(p.x)<=HALF.x and absf(p.y)<=HALF.y

# Past the bars, in an open cell or the passage.
static func behind(motion) -> bool:
	return in_house(motion) and inside(motion.point).x<BARS and cell_at(motion)<0

static func place(cell: int,which:=0,barred:=false) -> Vector2:
	var p: Vector2 = Vector2(CELLS[cell],0)+BUNKS[which] if barred else Vector2((WALLS[cell]+WALLS[cell+1])*.5,0)+PLACES[which]
	return Vector2(AT.x+p.x,AT.y-p.y)

# Nobody beyond the walls of the house hears what is said in a shut cell, nor by whoever is
# kept behind the bars. A visitor there is heard like anybody else.
func muffled(from,listener) -> bool:
	var m = from.fight.motion
	return (cell_at(m)>=0 or behind(m) and holds(from)) and not in_house(listener.fight.motion)

# ------------------------------------------------------------ in and out

# Once a second for each of them (world.gd live): in if they belong in, and out if not.
# Whoever lies fallen is left alone until they are up again, and is fetched then.
func watch(g):
	if g.dream or not g.ear() or g.fight.player.health<=0:
		return
	var m = g.fight.motion
	var cell := cell_at(m)
	var rest := left(g.book.owner)
	if rest<=0:
		if held.erase(g.book.owner):
			changed = true
		if back.has(g.who) and (cell>=0 or behind(m)) or cell>=0 and not g.gm:
			let_out(g)
		elif back.erase(g.who):
			changed = true       # out by some other way, and not to be sent there next time
		return
	var barred: bool = held[g.book.owner].barred
	if behind(m) if barred else cell>=0:
		# Whoever sat in there already has nowhere else to go back to.
		if not back.has(g.who):
			keep_place(g)
	else:
		# Out at the gate, if they were in there before.
		if barred and cell<0 and back.has(g.who) and now()-turned.get(g.who,0.0)>=AGAIN:
			turned[g.who] = now()
			world.tell(g.who,WORDS.gate%lasting(rest),true)
		put_in(g)
	if now()-told.get(g.who,0.0)>=REMIND:
		told[g.who] = now()
		world.tell(g.who,WORDS.still%lasting(rest),true)

func keep_place(g):
	var m = g.fight.motion
	back[g.who] = [m.point.x,m.point.y,m.storey,m.crossed]
	changed = true

func put_in(g):
	var m = g.fight.motion
	if not back.has(g.who):
		keep_place(g)
	# Whoever walks with them in their sleep wakes up.
	world.lucids.leave(g.who)
	var barred: bool = held[g.book.owner].barred
	var cell: int = held[g.book.owner].cell
	var spot := place(cell,0,barred)
	for i in (BUNKS if barred else PLACES).size():
		var p := place(cell,i,barred)
		if not world.neighbors(g).any(func(q): return q.distance_to(p)<m.BODY):
			spot = p
			break
	world.carry(g,spot)
	g.halt()
	g.dirty = true

func let_out(g):
	var m = g.fight.motion
	var to = back.get(g.who)
	if to:
		world.carry(g,Vector2(to[0],to[1]),to[2],to[3])
		back.erase(g.who)
		changed = true
	# Somewhere that is there no more, or was a cell to begin with.
	if not to or cell_at(m)>=0:
		to = null
		world.carry(g,Vector2(AT.x+STEP.x,AT.y-STEP.y))
	world.make_room(m,g)
	g.halt()
	g.dirty = true
	told.erase(g.who)
	turned.erase(g.who)
	world.tell(g.who,WORDS.out if to and not behind(m) else WORDS.go,true)

# ------------------------------------------------------------ being kept

func record() -> Dictionary:
	for owner in held.keys():
		if left(owner)<=0:
			held.erase(owner)
	return {"held":held,"back":back}

# With care: whatever is spoilt is as if it had never been.
func restore(saved):
	if not saved is Dictionary:
		return
	var cells: Dictionary = saved.get("held") if saved.get("held") is Dictionary else {}
	for owner in cells:
		var s = cells[owner]
		if s is Dictionary and ["from","until","cell"].all(func(k): return number(s.get(k))) and s.get("who") is String and s.get("why") is String:
			var barred: bool = s.get("barred") is bool and s.barred
			held[owner] = {"who":s.who,"from":float(s.from),"until":minf(s.until,s.from+MOST*60),"why":s.why,"barred":barred,
				"cell":clampi(int(s.cell),0,(CELLS if barred else WALLS).size()-2),"by":s.by if s.get("by") is String else ""}
	var places: Dictionary = saved.get("back") if saved.get("back") is Dictionary else {}
	for who in places:
		var p = places[who]
		if p is Array and p.size()==4 and number(absf(p[0]) if p[0] is float else null) and number(absf(p[1]) if p[1] is float else null) and p[2] is float and p[3] is bool:
			back[who] = [p[0],p[1],int(p[2]),p[3]]

static func number(n) -> bool:
	return (n is float or n is int) and is_finite(n) and n>=0 and n<1e11
