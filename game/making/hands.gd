extends RefCounted

# Finds, runs and ends works (making/work.gd). world.gd keeps one for everyone
# in shared play and coast.gd one for solo play; a client keeps none and only
# shows what frame() says (stage.gd). Nothing here knows any activity.
#
# Each tick the owner calls settle() before anyone moves, know() for everybody,
# then step(), then settle_up() for each. ask() may come at any time between.
#
# A work nobody can see is not stepped: it sleeps, and is told how long when
# somebody comes back.

const Hand = preload("res://making/hand.gd")
const Work = preload("res://making/work.gd")
const Water = preload("res://making/water.gd")
const Solids = preload("res://making/solids.gd")
const Passage = preload("res://making/passage.gd")
const Protocol = preload("res://protocol.gd")
const Content = preload("res://content.gd")
const DT := 1.0/60
const EVERY := 6             # ticks between messages, and between looks at solids
const MARGIN := 12.0         # wake this much farther off than anyone can see
const QUEUE := 3             # presses kept, of those that arrive together
const TOW := 3.0
const ROOM := Protocol.DATAGRAM  # bytes for a message, which travels by itself
const LEAST := 420           # and what it may always take
const BIG := 700             # one work showing more than this is a mistake

# The activities and where their works are (data/making.json). Tests put
# their own here before making anything.
static var KINDS: Dictionary = Content.data("making").get("kinds",{})

# Every work in one fixed order, the same on every peer: messages name a work
# by its place here.
static func listed() -> Array:
	var out := []
	for kind in KINDS:
		var k: Dictionary = KINDS[kind]
		for id in k.works:
			var place: Dictionary = k.works[id]
			out.append({"id":id,"kind":kind,"at":place.at,"stand":place.stand,"reach":k.reach,"leash":k.leash,"sight":k.sight,
				"tuning":Content.tuned(k,place),"script":k.get("script","res://making/"+kind)})
	out.sort_custom(func(a,b): return a.id<b.id)
	return out

var motion
var works := {}              # id -> work
var order := []              # the works as listed()
var people := {}             # who -> hand.gd
var solids := Solids.new()
var tick := 0
var threat := Callable()     # who -> whether something is after them
var hurried := false         # something changed that should not wait for the next message
var weather := {}
var _awake := {}             # id -> true
var _slept := {}             # id -> the tick it fell asleep
var _laid := {}
var _survey                  # passage.gd, the one being worked out
var _surveyed := ""
var _asked := {}             # id -> the circles last looked over
var _settled := {}           # id -> the circles last decided on
var _blocks := {}            # id -> bytes, this tick's
var _blocks_tick := -1

func _init(motion_,seeded:=0):
	motion = motion_
	for d in listed():
		var w = load(d.script+".gd").new()
		w.id = d.id
		w.kind = d.kind
		w.at = d.at
		w.stand = d.stand
		w.tuning = d.tuning
		w.reach = d.reach
		w.leash = d.leash
		w.sight = d.sight
		w.works = works
		w.motion = motion
		if seeded:
			w.rng.seed = hash([seeded,d.id])
		else:
			w.rng.randomize()
		works[d.id] = w
		order.append(w)
		_slept[d.id] = 0
	for w in order:
		w.ready()

# People and works know each other, and would keep each other for ever.
func _notification(what):
	if what==NOTIFICATION_PREDELETE:
		for w in order:
			w.hands = []
			w.works = {}
		for hand in people.values():
			hand.work = null

# ---------------------------------------------------------------- the tick

# What stands in the way from this tick on. Before anyone moves.
func settle(now: int):
	tick = now
	if works.is_empty():
		return
	var grid: Dictionary = solids.on(tick)
	if not is_same(grid,_laid):
		_laid = grid
		motion.made.clear()
		motion.made.merge(grid)

func know(who: String,fight,book,heading: Vector2,active: bool,here:=true,delay:=0.0):
	if works.is_empty():
		return
	var hand = people.get(who)
	if not hand:
		hand = Hand.new()
		hand.who = who
		people[who] = hand
	hand.fight = fight
	hand.player = fight.player
	hand.book = book
	hand.point = fight.motion.point
	hand.level = fight.motion.storey
	hand.velocity = fight.motion.velocity
	hand.heading = heading.limit_length() if heading.is_finite() else Vector2.ZERO
	hand.active = active
	hand.here = here
	hand.delay = clampf(delay,0.0,.25)
	if tick%15==0:
		hand.torch = book.holding(book.TORCH)!=""

# Whether anything here may concern whoever stands there, before they have gone
# a few steps.
func close_to(p: Vector2) -> bool:
	for w in order:
		if w.away(p)<=w.sight+2*MARGIN:
			return true
	return false

# sky: hour, moon and tide.
func step(dt: float,sky: Dictionary):
	if works.is_empty():
		return
	weather = {"hour":sky.hour,"moon":sky.moon,"tide":sky.tide,"near":near,
		"current":Water.current,"water":func(p: Vector2) -> float: return Water.depth(p,sky.tide),"out":func(p: Vector2) -> float: return Water.out(p,sky.tide)}
	for hand in people.values():
		if hand.work:
			hand.since += dt
			var why := ending(hand)
			if why:
				end(hand,why)
	if tick%15==1:
		rouse()
	for id in _awake:
		var w = works[id]
		for hand in w.hands.duplicate():
			# One may have ended another's part, or their own.
			if hand.presses>0 and hand.work==w and not hand.finished:
				hand.presses -= 1
				w.press(hand)
		w.step(dt,w.hands.duplicate(),weather)
		for hand in w.hands.duplicate():
			if hand.finished:
				end(hand,"done")
	towing = false
	for hand in people.values():
		if hand.work:
			hand.tow = hand.tow.limit_length(TOW) if hand.tow.is_finite() else Vector2.ZERO
			towing = towing or hand.tow!=Vector2.ZERO
		else:
			hand.tow = Vector2.ZERO
	if tick%EVERY==0:
		solids.prune(tick)
		look()
	survey()

func ending(hand) -> String:
	if not hand.here:
		return "gone"
	if hand.player.health<=0:
		return "fell"
	if hand.finished:
		return "done"
	if hand.tool and hand.tool!=hand.book.in_hands():
		return "left"
	if tick%EVERY==0 and threatened(hand.who):
		return "threatened"
	if hand.level!=0 or hand.work.away(hand.point)>hand.work.leash:
		return "walked"
	if not hand.active:
		hand.rested = true
	elif hand.rested and hand.work.keeps(hand):
		return "walked"
	return ""

func threatened(who: String) -> bool:
	return threat.is_valid() and threat.call(who)

# Works within sight of somebody are awake.
func rouse():
	for w in order:
		var reached: float = w.sight+MARGIN
		var seen: bool = not w.hands.is_empty() or people.values().any(func(h): return h.here and w.away(h.point)<=reached)
		if seen and not _awake.has(w.id):
			_awake[w.id] = true
			w.wake((tick-_slept[w.id])*DT)
		elif not seen and _awake.has(w.id):
			_awake.erase(w.id)
			_slept[w.id] = tick

# Everybody alive on the ground within so many metres, at a work or not.
func near(point: Vector2,radius: float) -> Array:
	return people.values().filter(func(h): return h.here and h.level==0 and h.player.health>0 and h.point.distance_to(point)<=radius)

# ---------------------------------------------------------------- what stands

func look():
	for id in _awake:
		var w = works[id]
		var circles := Solids.snapped_to(w.solids(),w.at)
		if circles!=_asked.get(id,[]):
			_asked[id] = circles
			if _surveyed==id:
				_survey = null

# One shape at a time is walked round, a little each tick, before it is laid.
func survey():
	if not _survey:
		for id in _asked:
			var now: Array = solids.coming(id)
			if _asked[id].is_empty():
				# Taking something away shuts nobody in.
				if now:
					solids.lay(id,[],tick+Solids.NOTICE)
					hurried = true
			elif not _settled.has(id) or _settled[id]!=_asked[id]:
				var others := []
				for other in solids.shapes:
					if other!=id:
						others.append_array(solids.coming(other))
				_survey = Passage.new(motion,_asked[id],others)
				_surveyed = id
				return
			else:
				continue
			_settled[id] = _asked[id]
		return
	if _survey.work():
		_settled[_surveyed] = _asked[_surveyed]
		solids.lay(_surveyed,Solids.snapped_to(_survey.answer,works[_surveyed].at),tick+Solids.NOTICE)
		_survey = null
		hurried = true

# ---------------------------------------------------------------- the people

# A request from a client, or from the solo player: begin, press, swap or leave.
# Returns whether they just began.
func ask(who: String,id: String,key: String) -> bool:
	var hand = people.get(who)
	var w = works.get(id)
	if not hand or not w or not hand.here or hand.player.health<=0:
		return false
	if key=="begin":
		return begin(hand,w)
	if hand.work!=w:
		return false
	if key=="press":
		hand.presses = mini(hand.presses+1,QUEUE)
	elif key=="swap":
		w.swap(hand)
	elif key=="leave":
		end(hand,"left")
	return false

func begin(hand,w) -> bool:
	if hand.work or hand.level!=0 or w.away(hand.point)>w.reach:
		return false
	if threatened(hand.who):
		hand.say("Not with danger so near.")
		return false
	var why: String = w.refuses(hand)
	if why:
		hand.say(why)
		return false
	hand.work = w
	hand.since = 0.0
	hand.presses = 0
	hand.rested = false
	hand.finished = false
	hand.tow = Vector2.ZERO
	w.hands.append(hand)
	# A rod comes out of the satchel, and a bow goes back in.
	hand.tool = w.tool(hand)
	if not hand.tool:
		hand.book.put_by()
	else:
		var lit: bool = hand.book.holding(hand.book.TORCH)!=""
		var ember: bool = hand.book.stone
		if hand.book.take_tool(hand.tool):
			hand.fight.care.release()
			hand.torch = false
			if lit or ember:
				hand.say("%s. A rod takes both hands." % ("You put out your torch" if lit else "You stow your ember"))
	w.join(hand)
	hurried = true
	return true

func end(hand,why: String):
	var w = hand.work
	if not w:
		return
	hand.work = null
	hand.tool = ""
	hand.presses = 0
	hand.tow = Vector2.ZERO
	w.hands.erase(hand)
	w.part(hand,why)
	hurried = true

func stop(who: String,why: String):
	if people.has(who):
		end(people[who],why)

func busy(who: String) -> bool:
	return people.has(who) and people[who].work!=null

# Busy with something that their hands can't be taken off. With a tool in them they can:
# they take up something else, and with that they are through (ending).
func tied(who: String) -> bool:
	return busy(who) and not people[who].tool

# Whether anybody at all is dragged along just now.
var towing := false

func tow(who: String) -> Vector2:
	return people[who].tow if people.has(who) else Vector2.ZERO

func forget(who: String):
	stop(who,"gone")
	people.erase(who)

# Whether they have anything coming from a work, or to pay for it.
func owed(who: String) -> bool:
	var hand = people.get(who)
	return hand!=null and not (hand.news.is_empty() and hand.lines.is_empty() and hand.goods.is_empty() and hand.taught.is_empty() and hand.spent.is_empty() and hand.seen.is_empty() and hand.chosen=="")

# What the village will talk about, once.
func gossip(who: String) -> Array:
	if not people.has(who):
		return []
	var out: Array = people[who].news
	people[who].news = []
	return out

# Their lines into the log, goods into the satchel. What does not fit goes to
# spill(items). True when anything about the traveller changed.
func settle_up(who: String,spill: Callable) -> bool:
	var hand = people.get(who)
	if not hand or (hand.lines.is_empty() and hand.goods.is_empty() and hand.taught.is_empty() and hand.spent.is_empty() and hand.seen.is_empty() and hand.chosen==""):
		return false
	var wiser: bool = not (hand.taught.is_empty() and hand.spent.is_empty() and hand.seen.is_empty() and hand.chosen=="")
	if hand.chosen:
		hand.book.hook = hand.chosen
		hand.chosen = ""
	for id in hand.spent:
		if hand.book.bag.has(id):
			hand.book.spend(id,1)
	hand.spent = []
	for mark in hand.seen:
		if mark not in hand.book.visits:
			hand.book.visits.append(mark)
	hand.seen = []
	for lesson in hand.taught:
		hand.book.practise(lesson[0],lesson[1])
	hand.taught = []
	for line in hand.lines:
		hand.fight.log_event(line)
	hand.lines.clear()
	if hand.goods.is_empty():
		return wiser
	var got: Dictionary = hand.book.gather(hand.goods)
	hand.goods = []
	for id in got.taken:
		hand.fight.log_event("+ %d  %s" % [got.taken[id],hand.book.ITEMS[id].title])
	if got.left:
		hand.book.warn_full()
		spill.call(got.left)
	return true

# ---------------------------------------------------------------- what is sent

# The nearest work this person could begin.
func offered(hand):
	if hand.work or hand.level!=0 or hand.player.health<=0 or threatened(hand.who):
		return null
	var best := INF
	var found
	for id in _awake:
		var w = works[id]
		var d: float = w.away(hand.point)
		if d<=w.reach and d<best and w.offer(hand):
			best = d
			found = w
	return found

func block(w) -> PackedByteArray:
	if _blocks_tick!=tick:
		_blocks_tick = tick
		_blocks.clear()
	if not _blocks.has(w.id):
		var at_it := []
		for hand in w.hands:
			at_it.append([hand.who,w.pose(hand)])
		_blocks[w.id] = Protocol.work_block(order.find(w),w.at,solids.shapes.get(w.id,[[0,[]]]),at_it,w.shown())
		if _blocks[w.id].size()>BIG:
			push_error("%s shows %d bytes ten times a second. Keep a work under %d." % [w.id,_blocks[w.id].size(),BIG])
	return _blocks[w.id]

# What one person is told, or nothing when no work is within sight of them.
# Their own comes first, then the nearest, then the rest by turns if there
# are more than one datagram holds.
func message(who: String,room:=ROOM) -> PackedByteArray:
	var hand = people.get(who)
	if not hand or _awake.is_empty():
		return PackedByteArray()
	var seen := []
	for id in _awake:
		var w = works[id]
		var d: float = -1.0 if hand.work==w else w.away(hand.point)
		if d<=w.sight:
			seen.append([d,w])
	if seen.is_empty():
		return PackedByteArray()
	seen.sort_custom(func(a,b): return a[0]<b[0])
	seen = seen.map(func(s): return s[1])
	var w = hand.work if hand.work else offered(hand)
	var head := Protocol.work_head(tick,order.find(w) if w else -1,hand.work!=null,
		(w.says(hand) if hand.work else w.offer(hand)) if w else "",hand.tow,w.mine(hand) if hand.work else [])
	var left := maxi(room,LEAST)-head.size()-2
	var chosen: Array[PackedByteArray] = []
	var turn := (tick/EVERY)%maxi(1,seen.size()-1)
	for i in seen.size():
		var b := block(seen[i] if i==0 else seen[1+(i-1+turn)%(seen.size()-1)])
		if i==0 or b.size()<=left:
			chosen.append(b)
			left -= b.size()
	head.append(chosen.size())
	for b in chosen:
		head.append_array(b)
	head.append(Protocol.WHOLE)
	return head

# The server is closing: everybody puts down what they are doing.
func close():
	for hand in people.values():
		end(hand,"gone")
