extends RefCounted

# Who is shut in the gaol at Fort Rostock, for how long, and where they go afterwards (0.112).
#
# Server only. The host puts people here in the server's console (admin.gd jail, free and
# jailed), and a game master from the list they have in the game (gm.gd). Nothing any other
# client sends can. The open cells of the same house are for anybody to sit in. The shut ones have no gap in their walls (world/pieces/gaol.gd), so whoever is
# in one comes out when the host or the clock lets them, and by no other way.
#
# A sentence belongs to an account, or another traveller on it would do instead. It runs by
# the clock on the wall, whether they are here or not. Each traveller is put back where they
# were fetched from: a cell is no free ride to the frontier, and no place to strand anybody.
# A game master can look in on somebody, and goes again as they came.
#
# Kept in gaol.json in world-data (record).

# The middle of the house, and the shut cells in its own metres, east and south of that.
# tests/gaol.gd holds these to the house as it stands.
const AT := Vector2(5489.8,4151.4)
const HALF := Vector2(9.8,5.0)
const WALLS := [-9.8,-7.25,-4.7,-2.15,.4]
const BACK := 2.0
const STEP := Vector2(6.5,.35)        # inside the front door, for whoever has nowhere to go back to
# Where the first in a cell stands, and then the others if there are more than cells.
const PLACES := [Vector2(.28,3.55),Vector2(.28,2.70),Vector2(.28,4.35),Vector2(-.53,3.12),Vector2(-.53,3.95)]
const USUAL := 30.0                   # minutes
const MOST := 30*24*60.0
const REMIND := 300                   # seconds between one word of how long it still is and the next
const WORDS := {
	"in":"%s has put you in the gaol at Fort Rostock for %s.",
	"why":"%s has put you in the gaol at Fort Rostock for %s: %s",
	"host":"Your host",
	"gm":"%s, a game master,",
	"still":"You are in the gaol at Fort Rostock. %s to go.",
	"out":"Your time in the gaol is over. You are back where you were.",
	"door":"Your time in the gaol is over. The way out is past the bars.",
	"goto":"Not from in here.",
	"lucid":"Nobody can sleepwalk into the gaol.",
}

# Weak, because the world owns this object; a strong pair would never free. The console has
# one without a world while the server is stopped.
var home: WeakRef
var world:
	get: return home.get_ref() if home else null
# account -> {"who", "from", "until" (seconds since 1970), "why", "cell", "by" (a game master, or "")}
var held := {}
var back := {}         # traveller -> [east, north, storey, over ice]
var changed := false
var told := {}         # traveller -> when they last heard how long it still is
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

# In place of any they had. By the host, unless a game master is named.
func jail(owner: String,who: String,minutes: float,why:="",by:="") -> int:
	var t := now()
	var cell: int = held[owner].cell if held.has(owner) else emptiest()
	held[owner] = {"who":who,"from":t,"until":t+clampf(minutes,1.0,MOST)*60,"why":why,"cell":cell,"by":by}
	changed = true
	var whose: String = WORDS.gm%by if by else WORDS.host
	for g in here(owner):
		told[g.who] = t
		world.tell(g.who,WORDS.why%[whose,lasting(held[owner].until-t),why] if why else WORDS["in"]%[whose,lasting(held[owner].until-t)],true)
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

# Everybody in the world who is shut in, by name.
func names() -> Array:
	if held.is_empty():
		return []
	var out: Array = world.people.values().filter(func(g): return g.ear() and holds(g)).map(func(g): return g.who)
	out.sort()
	return out

# A cell of their own while there is one.
func emptiest() -> int:
	var many := []
	many.resize(WALLS.size()-1)
	many.fill(0)
	for owner in held:
		if left(owner)>0:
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

static func place(cell: int,which:=0) -> Vector2:
	var p: Vector2 = Vector2((WALLS[cell]+WALLS[cell+1])*.5,0)+PLACES[which]
	return Vector2(AT.x+p.x,AT.y-p.y)

# Nobody beyond the walls of the house hears what is said in a shut cell.
func muffled(from,listener) -> bool:
	return cell_at(from)>=0 and not in_house(listener)

# ------------------------------------------------------------ in and out

# Once a second for each of them (world.gd live): in if they belong in, and out if not.
# Whoever lies fallen is left alone until they are up again, and is fetched then.
func watch(g):
	if g.dream or not g.ear() or g.fight.player.health<=0:
		return
	var cell := cell_at(g.fight.motion)
	var rest := left(g.book.owner)
	if rest<=0:
		if held.erase(g.book.owner):
			changed = true
		if cell>=0 and (not g.gm or back.has(g.who)):
			let_out(g)
		elif back.erase(g.who):
			changed = true       # out by some other way, and not to be sent there next time
		return
	if cell<0:
		put_in(g)
	if now()-told.get(g.who,0.0)>=REMIND:
		told[g.who] = now()
		world.tell(g.who,WORDS.still%lasting(rest),true)

func put_in(g):
	var m = g.fight.motion
	if not back.has(g.who):
		back[g.who] = [m.point.x,m.point.y,m.storey,m.crossed]
		changed = true
	# Whoever walks with them in their sleep wakes up.
	world.lucids.leave(g.who)
	var cell: int = held[g.book.owner].cell
	var spot := place(cell)
	for i in PLACES.size():
		var p := place(cell,i)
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
	world.tell(g.who,WORDS.out if to else WORDS.door,true)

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
			held[owner] = {"who":s.who,"from":float(s.from),"until":minf(s.until,s.from+MOST*60),"why":s.why,"cell":clampi(int(s.cell),0,WALLS.size()-2),"by":s.by if s.get("by") is String else ""}
	var places: Dictionary = saved.get("back") if saved.get("back") is Dictionary else {}
	for who in places:
		var p = places[who]
		if p is Array and p.size()==4 and number(absf(p[0]) if p[0] is float else null) and number(absf(p[1]) if p[1] is float else null) and p[2] is float and p[3] is bool:
			back[who] = [p[0],p[1],int(p[2]),p[3]]

static func number(n) -> bool:
	return (n is float or n is int) and is_finite(n) and n>=0 and n<1e11
