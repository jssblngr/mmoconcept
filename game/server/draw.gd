extends RefCounted

# Who gets a rare find (0.49.1). Server only.
#
# An item marked "rare" in items.json never joins the shared bundle, where the
# quickest hand would have it. It lies by itself where the creature fell, and
# whoever took part in the fight may reach for it. When the time is up one of
# those who reached is drawn, everyone at the same odds. There are no parties
# in this world, so the fight itself is the party.
#
# Taking part is counted in beats of a few seconds, never in damage: a beat
# counts for whoever struck, was bitten, mended or raised somebody in it, or
# lay felled. So a Healer, a guard and a Fighter count alike, one late blow
# counts for nothing, and nobody has a reason to chase numbers.

const SECONDS := 90.0     # to reach in: time enough to raise the fallen
const HELD := 180.0       # kept for a winner with no room for it
const SETTLE := 5.0       # once everybody has reached, before it is drawn
const BEAT := 5.0
const PART := .2          # the share of the fight's beats that counts as taking part
const NEAR := 4.75        # as for gathering (world.gd)
const EARSHOT := 50.0
const TURNS := 8          # changes of mind anybody may have over one find
const TURN_GAP := 45      # ticks between them
# What a viewer is told about a find, besides where it lies.
enum {WATCH,MAY,REACHING,YOURS,KEPT}

const Wardrobe = preload("res://wardrobe.gd")
const Named = preload("res://named.gd")

# Weak, because the world owns this object; a strong pair would never free.
var home: WeakRef
var world:
	get: return home.get_ref()
var dice := RandomNumberGenerator.new()
# The few creatures that can leave something rare, in any of their forms.
var keepers := []

func _init(owner_world):
	home = weakref(owner_world)
	dice.randomize()
	for s in owner_world.habitat.actors:
		# The forms of its kind that its own den ever raises.
		if range(s.forms.size()).any(func(i): return s.mix[i]>0 and carries(s.forms[i])):
			keepers.append(s)

static func rare(id: String) -> bool:
	return Wardrobe.ITEMS.get(id,{}).get("rare",false)

static func carries(kind: Dictionary) -> bool:
	return kind.get("drops",{}).keys().any(rare) or Named.leaves(kind.get("id",""))!=""

# ------------------------------------------------------------- taking part

static func beat(tick: int) -> int:
	return int(tick/(BEAT*60))

# Somebody did something that counts, here. It counts toward every such
# creature roused within call of the spot, so whoever keeps a Queen's brood
# off the others has fought her as much as they have.
# A lucid has no part in anything.
func note(who: String,at: Vector2):
	if world.people.has(who) and world.people[who].dream:
		return
	for s in keepers:
		if s.alert and s.point.distance_to(at)<=maxf(24.0,s.definition.get("scream_radius",0.0)):
			mark(s,who)

func mark(s,who: String):
	var now := beat(world.tick)
	if s.began<0:
		s.began = now
	var had: Array = s.part.get(who,[0,-1])
	if had[1]!=now:
		s.part[who] = [had[0]+1,now]

# Once a second: to lie where she felled you is no absence.
func watch():
	for s in keepers:
		if not s.alert or s.part.is_empty():
			continue
		for who in s.part:
			if world.people.has(who) and world.people[who].fight.player.health<=0 and world.people[who].fight.motion.point.distance_to(s.point)<=EARSHOT:
				mark(s,who)

func took_part(s) -> Array:
	if s.part.is_empty():
		return []
	var beats: int = beat(world.tick)-s.began+1
	var need := maxi(1,ceili(beats*PART))
	return s.part.keys().filter(func(who): return s.part[who][0]>=need)

# --------------------------------------------------------------- the find

func open(s,item: String,finisher: String):
	var names := took_part(s)
	if names.is_empty():
		names = [finisher]
	world.serial += 1
	world.drops[world.serial] = {"point":beside(s.point),"items":[item],"until":world.tick+int(SECONDS*60),
		"draw":{"item":item,"for":names,"reached":[],"won":"","turns":{},"calm":-1}}
	var found: String = Named.CREATURES[s.definition.id].found if Named.leaves(s.definition.id)==item else "%s glows where the %s fell." % [title(item),s.definition.name]
	say(world.drops[world.serial],found+" Those who fought may reach for it.")

# The host sets one down by a traveller, for anyone there to try the draw with.
# It goes through every step of a real one except the last: it crumbles, so no
# command ever makes something rare. Answers the host in words.
func practice(who: String) -> String:
	var g = world.people.get(who)
	if g==null:
		return who+" is not in the world."
	if g.fight.motion.storey!=0:
		return who+" is upstairs. Ask them to come down first."
	for n in world.drops.keys():
		if world.drops[n].has("draw") and world.drops[n].draw.has("practice"):
			world.drops.erase(n)
	var item: String = Wardrobe.ITEMS.keys().filter(rare)[0]
	world.serial += 1
	var b := {"point":beside(g.fight.motion.point),"items":[item],"until":world.tick+int(SECONDS*60),
		"draw":{"item":item,"for":[],"reached":[],"won":"","turns":{},"calm":-1,"practice":true}}
	world.drops[world.serial] = b
	welcome(b)
	say(b,"Your host sets down %s for practice. Anyone here may reach for it." % title(item))
	return "Set down a practice %s by %s for %s. It crumbles once it is drawn." % [title(item),who,", ".join(b.draw["for"])]

# A practice find is for whoever is there, latecomers too.
func welcome(b: Dictionary):
	for who in world.people:
		if world.people[who].peer and who not in b.draw["for"] and hears(world.people[who],b):
			b.draw["for"].append(who)

# A step aside, so that it does not lie under the ordinary bundle.
func beside(at: Vector2) -> Vector2:
	for i in 8:
		var spot := at+Vector2.from_angle(PI*.25+i*TAU/8)*1.1
		if world.habitat.motion.clear_spot(spot):
			return spot
	return at

func title(item: String) -> String:
	return Wardrobe.ITEMS[item].title

# To everybody near it, and to those it is for wherever they are. A loud line
# also goes in the event log, which has room for some thirty letters.
func say(b: Dictionary,line: String,loud:=false,but:=""):
	for who in world.people:
		var g = world.people[who]
		if g.peer and who!=but and (who in b.draw["for"] or hears(g,b)):
			world.tell(who,line,loud)

func hears(g,b: Dictionary) -> bool:
	return g.fight.motion.point.distance_to(b.point)<=EARSHOT

# A traveller's own hand, put out or taken back.
func reach(g,number: int,on: bool):
	var b = world.drops.get(number)
	if b==null or not b.has("draw") or b.draw.won or g.fight.player.health<=0:
		return
	if g.fight.motion.storey!=0 or g.fight.motion.point.distance_to(b.point)>=NEAR:
		return
	var d: Dictionary = b.draw
	if g.who not in d["for"]:
		g.fight.log_event("That is for those who fought.")
		return
	if on==(g.who in d.reached):
		return
	var turns: Array = d.turns.get(g.who,[0,-TURN_GAP])
	if turns[0]>=TURNS or world.tick-turns[1]<TURN_GAP:
		return
	d.turns[g.who] = [turns[0]+1,world.tick]
	g.free_hands()
	if on:
		d.reached.append(g.who)
	else:
		d.reached.erase(g.who)
	g.fight.log_event("You reach for %s." % title(d.item) if on else "You step back from it.")
	say(b,"%s %s %s." % [g.who,"reaches for" if on else "steps back from",title(d.item)],false,g.who)

func advance():
	if world.tick%60==0:
		watch()
	for n in world.drops.keys():
		var b: Dictionary = world.drops[n]
		if not b.has("draw"):
			continue
		if b.draw.won:
			if world.tick>=b.until:
				release(b,"%s was not picked up. It lies there for anyone." % title(b.draw.item))
			continue
		if b.draw.has("practice"):
			welcome(b)
		# Nobody else to wait for: the time is up a few moments later. Those
		# who lie fallen beside it are waited for; those who left are not.
		var waited: Array = b.draw["for"].filter(func(who): return world.people.has(who) and hears(world.people[who],b))
		if b.draw.reached and waited.all(func(who): return who in b.draw.reached):
			if b.draw.calm<0:
				b.draw.calm = world.tick
		else:
			b.draw.calm = -1
		var quick: bool = b.draw["for"].size()==1
		if world.tick>=b.until or (b.draw.calm>=0 and (quick or world.tick-b.draw.calm>=SETTLE*60)):
			settle(n,b)

func settle(n: int,b: Dictionary):
	var hands: Array = b.draw.reached.filter(func(who): return world.people.has(who))
	if b.draw.has("practice"):
		var lucky: String = hands[dice.randi_range(0,hands.size()-1)] if hands else ""
		say(b,"%s comes to %s." % [title(b.draw.item),lucky] if lucky else "Nobody reached for %s." % title(b.draw.item),lucky!="",lucky)
		if lucky:
			world.tell(lucky,"%s comes to you." % title(b.draw.item),true)
		say(b,"It was only for practice, and it crumbles.")
		world.drops.erase(n)
		return
	if hands.is_empty():
		release(b,"Nobody reached for %s. It lies there for anyone." % title(b.draw.item))
		return
	var g = world.people[hands[dice.randi_range(0,hands.size()-1)]]
	b.draw.won = g.who
	var got: Dictionary = g.book.gather(b.items)
	say(b,"%s comes to %s." % [title(b.draw.item),g.who],true,g.who)
	world.tell(g.who,"%s comes to you." % title(b.draw.item),true)
	if got.left:
		b.until = world.tick+int(HELD*60)
		world.tell(g.who,"You have no room for it. It will wait here for three minutes.")
	else:
		world.drops.erase(n)
		g.changed = true
		g.dirty = true

# From here on it is an ordinary bundle.
func release(b: Dictionary,line: String):
	say(b,line)
	b.erase("draw")
	b.until = world.tick+world.PILE_TICKS

# May this traveller pick the pile up in the ordinary way?
func free_to(b: Dictionary,who: String) -> bool:
	return not b.has("draw") or b.draw.won==who

# For a snapshot: [item, what it is to this viewer, seconds left, hands out].
func shown(b: Dictionary,viewer) -> Array:
	var d: Dictionary = b.draw
	var who: String = viewer.who if viewer else ""
	var state := WATCH
	if d.won:
		state = YOURS if d.won==who else KEPT
	elif who in d.reached:
		state = REACHING
	elif who in d["for"]:
		state = MAY
	var left: int = b.until-world.tick
	if d.calm>=0:
		left = mini(left,d.calm+int(SETTLE*60)-world.tick)
	return [d.item,state,clampi(ceili(left/60.0),0,255),mini(d.reached.size(),255)]
