extends RefCounted

# Experience sharing and the rescue messages it carries. Server only.
#
# A share is one-way: the sharer diverts part of their own future learning to
# a companion. Nothing is created, so sharing cannot duplicate experience.
# The sharer also hears when that companion falls, rises or returns home.
# After the pair has spent a while online together, the sharer can sense a
# broad region, never a coordinate. All values are prototype tuning.

const FRACTION := 0.10        # Of each gain, per outgoing share.
const MAX_SHARES := 5
const MATURE_SECONDS := 180.0 # Online together before regions can be sensed.
const FALL_REGION_DELAY := 20.0
const SENSE_DELAY := 6.0
const SENSE_COOLDOWN := 60.0
# Toggling must stay quick enough for an improvised distress pattern
# (share, unshare, share, unshare). These limits only stop floods.
const TOGGLE_GAP_TICKS := 12
const TOGGLE_WINDOW_TICKS := 600
const MAX_TOGGLES := 14
const MARK := "✦ "

# Weak, because the world owns this object; a strong pair would never free.
var home: WeakRef
var world:
	get: return home.get_ref()
var links := {}     # sharer -> {recipient -> {"mature": seconds, "carry": fraction}}
var toggles := {}   # sharer -> Array of ticks
var pending := []   # [due tick, listener, about, kind]
var sensed := {}    # "sharer>recipient" -> tick

func _init(owner_world):
	home = weakref(owner_world)

func online(who: String) -> bool:
	return world.people.has(who) and world.people[who].peer!=0

func outgoing(who: String) -> Array:
	return links.get(who,{}).keys()

func incoming(who: String) -> Array:
	var result := []
	for sharer in links:
		if links[sharer].has(who):
			result.append(sharer)
	return result

func allow_toggle(sharer: String) -> bool:
	var now: int = world.tick
	var history: Array = toggles.get(sharer,[])
	history = history.filter(func(t): return now-t<TOGGLE_WINDOW_TICKS)
	toggles[sharer] = history
	if history.size()>=MAX_TOGGLES or (history and now-history.back()<TOGGLE_GAP_TICKS):
		return false
	history.append(now)
	return true

func share(sharer: String,recipient: String) -> String:
	if sharer==recipient:
		return "You already keep your own experience."
	if not online(recipient):
		return recipient+" is not in the world."
	var mine: Dictionary = links.get(sharer,{})
	if mine.has(recipient):
		return "You already share with "+recipient+"."
	if mine.size()>=MAX_SHARES:
		return "You can share with at most %d companions." % MAX_SHARES
	if not allow_toggle(sharer):
		return ""
	mine[recipient] = {"mature":0.0,"carry":0.0}
	links[sharer] = mine
	world.tell(recipient,MARK+sharer+" is sharing experience with you.")
	return MARK+"You share experience with "+recipient+"."

func unshare(sharer: String,recipient: String) -> String:
	var mine: Dictionary = links.get(sharer,{})
	if not mine.has(recipient):
		return "You are not sharing with "+recipient+"."
	if not allow_toggle(sharer):
		return ""
	mine.erase(recipient)
	if mine.is_empty():
		links.erase(sharer)
	world.tell(recipient,MARK+sharer+" stops sharing experience with you.")
	return MARK+"You stop sharing with "+recipient+"."

# A sharer leaving ends their outgoing shares. Shares toward someone who
# leaves stay in place and resume, without maturing, while they are away.
func leave(who: String):
	for recipient in outgoing(who):
		world.tell(recipient,MARK+who+" has left the world. Their share ends.")
	links.erase(who)
	# Toggle history stays, so leaving and returning cannot reset the limit.

func advance(seconds: float):
	for sharer in links:
		if not online(sharer):
			continue
		for recipient in links[sharer]:
			if online(recipient):
				links[sharer][recipient].mature += seconds
	while pending and pending[0][0]<=world.tick:
		var item: Array = pending.pop_front()
		deliver(item[1],item[2],item[3])

func mature(sharer: String,recipient: String) -> bool:
	return links.get(sharer,{}).get(recipient,{}).get("mature",0.0)>=MATURE_SECONDS

func later(seconds: float,listener: String,about: String,kind: String):
	pending.append([world.tick+int(seconds*60),listener,about,kind])
	pending.sort_custom(func(a,b): return a[0]<b[0])

func deliver(listener: String,about: String,kind: String):
	if not online(listener) or not links.get(listener,{}).has(about) or not world.people.has(about):
		return
	var g = world.people[about]
	var place := region(g.fight.motion.point)
	if kind=="fallen":
		if g.fight.player.health>0:
			return
		world.tell(listener,MARK+"You sense "+about+" lies "+place+".",true)
	else:
		world.tell(listener,MARK+"You sense "+about+" is "+place+".",true)

func fallen(who: String):
	if not world.Wisp.DATA.bonds_know:
		return
	for sharer in incoming(who):
		world.tell(sharer,MARK+who+" has fallen.",true)
		if mature(sharer,who):
			later(FALL_REGION_DELAY,sharer,who,"fallen")

func risen(who: String,returned: bool):
	for sharer in incoming(who):
		world.tell(sharer,MARK+who+(" has gone to ground, and come up again." if returned else " is back on their feet."),true)

func sense(sharer: String,recipient: String) -> String:
	if not links.get(sharer,{}).has(recipient):
		return "Share with "+recipient+" first."
	if not online(recipient):
		return "You cannot sense "+recipient+" while they are away."
	if not mature(sharer,recipient):
		return "Share with "+recipient+" a while longer before trying to sense them."
	var key := sharer+">"+recipient
	if world.tick-sensed.get(key,-100000)<SENSE_COOLDOWN*60:
		return "You need a moment before reaching out again."
	sensed[key] = world.tick
	later(SENSE_DELAY,sharer,recipient,"sense")
	return "You reach out toward "+recipient+"…"

# Divert part of a fresh gain. Returns what the earner keeps. A share reaches
# a companion only as far as the creature still teaches them, judged by
# their own hidden standing (Training.reaching): nothing from a creature
# they have outgrown, and nothing from one far above them, so a veteran
# cannot carry a newcomer. What does not reach them stays with the earner.
# helpers (0.48, world.gd lend_hand) holds companions who have outgrown the
# creature but helped here: that part of their share reaches them after all.
func divert(earner: String,kind: Dictionary,gain: int,helpers:={}) -> int:
	var kept := gain
	for recipient in outgoing(earner):
		if not online(recipient) or kept<=0:
			continue
		var g = world.people[recipient]
		var reach: float = minf(1.0,g.book.share_of(kind)+helpers.get(recipient,0.0))
		if reach<=0:
			continue
		var link: Dictionary = links[earner][recipient]
		var owed: float = gain*FRACTION*reach+link.carry
		var units := mini(floori(owed),kept)
		link.carry = owed-units
		if units>0:
			kept -= units
			g.book.absorb(units)
			g.changed = true
			g.dirty = true
	return world.lucids.share(earner,kind,gain,kept)

# Broad regions only. A future profession could offer something finer.
# The words come from data/names.json, the areas from the region markers on
# the tiles (world/map.gd): every point takes the nearest marker.
static func region(p: Vector2) -> String:
	var words: Dictionary = preload("res://content.gd").names().regions
	var map = preload("res://world/map.gd").shared()
	var marked: String = map.region_at(p)
	if marked and words.has(marked):
		return words[marked]
	return ""
