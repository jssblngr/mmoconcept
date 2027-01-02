extends RefCounted

# What a traveller can do to show how they feel (docs/emotes.md): what there is, who may,
# how often, and the words for it. gestures.gd is how each of them looks, and
# emote_picker.gd the keys. Only for company: nothing here helps or harms anybody, and
# nothing of it is kept.

# Twelve, in two rows of six: what stands below another is its other half. Their places
# here, from 1, are what goes over the wire, so a new one goes at the end and protocol.gd
# changes with it.
#   lasts   seconds it takes. 0: until they do something else
#   stands  they have to stop for it, and it is over when they walk on
#   me, to  the words for one's own ("You wave.", "You wave to Thorn.")
#   one, at and for somebody else's ("Mara waves.", "Mara waves to you.")
#   other   what else can be typed for it
const ALL := [
	{"id":"wave","title":"Wave","lasts":2.0,"me":"wave","to":"wave to %s","one":"waves","at":"waves to %s","other":["hi","hello","bye"]},
	{"id":"nod","title":"Nod","lasts":1.5,"me":"nod","to":"nod to %s","one":"nods","at":"nods to %s","other":["yes","agree"]},
	{"id":"no","title":"No","lasts":1.7,"me":"shake your head","to":"shake your head at %s","one":"shakes their head","at":"shakes their head at %s","other":["shake","disagree"]},
	{"id":"laugh","title":"Laugh","lasts":2.6,"me":"laugh","to":"laugh with %s","one":"laughs","at":"laughs with %s","other":["lol","haha"]},
	{"id":"cheer","title":"Cheer","lasts":2.2,"me":"cheer","to":"cheer for %s","one":"cheers","at":"cheers for %s","other":["hooray"]},
	{"id":"sit","title":"Sit","lasts":0.0,"stands":true,"me":"sit down","to":"sit down with %s","one":"sits down","at":"sits down with %s","other":["rest"]},
	{"id":"bow","title":"Bow","lasts":2.3,"stands":true,"me":"bow","to":"bow to %s","one":"bows","at":"bows to %s","other":["thanks","curtsy"]},
	{"id":"shrug","title":"Shrug","lasts":1.7,"me":"shrug","to":"shrug at %s","one":"shrugs","at":"shrugs at %s","other":["dunno"]},
	{"id":"point","title":"Point","lasts":2.0,"me":"point","to":"point at %s","one":"points","at":"points at %s","other":["there","look"]},
	{"id":"weep","title":"Weep","lasts":3.4,"me":"weep","to":"weep for %s","one":"weeps","at":"weeps for %s","other":["cry","sad"]},
	{"id":"clap","title":"Clap","lasts":2.4,"me":"clap","to":"clap for %s","one":"claps","at":"claps for %s","other":["applaud","bravo"]},
	{"id":"dance","title":"Dance","lasts":0.0,"stands":true,"me":"dance","to":"dance with %s","one":"dances","at":"dances with %s","other":["jig"]},
]
const ROW := 6
const SIT := 6
const DANCE := 12
const POINT := 9

const NEAR := 16.0           # metres at which one is done to somebody, and read of: as far as a voice (server/host.gd)
const PAUSE := 60            # ticks from one to the next, on the server
const PATIENCE := 1.15       # and seconds on a client, a little longer, so that none is asked for in vain
const LATE := 15             # ticks for the last steps before one to come in
const MOVED := .5            # metres, and nobody sits there any more
const STRUCK := .45          # seconds that a swing takes, of the time until the next

# The place of one, from 1, by its name or by another word for it. 0: there is none.
static func place(word: String) -> int:
	for i in ALL.size():
		if ALL[i].id==word or word in ALL[i].other:
			return i+1
	return 0

static func known(n: int) -> bool:
	return n>=1 and n<=ALL.size()

static func lasts(n: int) -> float:
	return ALL[n-1].lasts if known(n) else 0.0

# One they go on with until they do something else.
static func stays(n: int) -> bool:
	return known(n) and ALL[n-1].lasts<=0

static func stands(n: int) -> bool:
	return known(n) and ALL[n-1].has("stands")

# "Mara waves to you.": who did it and to whom, "" for nobody in particular. "you" is
# whoever reads it.
static func words(n: int,who: String,to: String) -> String:
	if not known(n):
		return ""
	var one: Dictionary = ALL[n-1]
	var own := who=="you"
	var said: String = (one.to if own else one.at) % to if to else one.me if own else one.one
	return who.left(1).to_upper()+who.substr(1)+" "+said+"."

# A blow given or taken, or care for somebody, puts an end to whatever they are showing.
# p: their state (player.gd), as the server has it or as a client was told.
static func broken(p) -> bool:
	return p.health<=0 or p.flash>0 or p.giving>0 or p.cooldown>0 and p.interval-p.cooldown<STRUCK

# ------------------------------------------------------------ what the server keeps

# Each traveller has one of these (world.gd Guest). It goes to everybody else with how
# they look (picture.gd look_of).
class Mood:
	var stays := 0            # what they go on with
	var last := 0             # the last one they did, or 0
	var turn := 0             # how many that makes, round and round from 1 to 255
	var toward := 0           # whom it was for, by number, or 0
	var when := -1000         # on which tick
	var news := false         # it has changed since everybody was told
	var at := Vector2.ZERO    # and where they sat down

	# As it is in a row, from there on (protocol.gd put_row).
	func told() -> Array:
		return [stays,last,turn,toward] if last else []

	func rise():
		stays = 0
		news = true

# g would like to do one. id is its name. key is the number of whoever it is for, "@" and
# a bearing in degrees for somebody who points at no one, or nothing. All of it comes from
# a client, so it is looked at here. What can't be is passed over without a word: it was
# only a gesture, and their client has asked itself the same first.
static func ask(world,g,id: String,key: String):
	var n := place(id)
	var mood: Mood = g.mood
	var p = g.fight.player
	if n==0 or ALL[n-1].id!=id or world.tick-mood.when<PAUSE or broken(p) or g.fight.archery.aiming or world.making.busy(g.who):
		return
	mood.when = world.tick
	# Asked for the same again, they have had enough of it, and that is no news in words.
	if stays(n) and mood.stays==n:
		mood.rise()
		return
	mood.toward = 0
	var way := Vector2.ZERO
	if key.begins_with("@") and key.substr(1).is_valid_int():
		way = Vector2.from_angle(deg_to_rad(posmod(int(key.substr(1)),360)))
	elif key.is_valid_int():
		for other in world.people.values():
			if other.number==int(key) and other!=g and sees(g,other):
				mood.toward = other.number&0xFFFF
				way = other.fight.motion.point-g.fight.motion.point
	if stands(n):
		g.halt()
	# Whoever is on their way keeps looking where they go.
	if not g.active and way.length()>.05:
		p.facing = way.normalized()
	if stays(n):
		mood.stays = n
	mood.last = n
	mood.turn = mood.turn%255+1
	mood.news = true

# Nobody learns in this way of a game master who is not to be seen (world.gd hide).
static func sees(g,other) -> bool:
	return not other.unseen and g.fight.motion.shares_space(other.fight.motion) and g.fight.motion.point.distance_to(other.fight.motion.point)<=NEAR

# Each tick, while they go on with something (world.gd walk). What they steered before
# they sat down may still be on its way. After that, whoever is somewhere else has got up:
# a friend may have changed places with them.
static func goes_on(world,g) -> bool:
	var here: Vector2 = g.fight.motion.point
	if world.tick-g.mood.when<LATE:
		g.mood.at = here
	elif g.active or here.distance_to(g.mood.at)>MOVED:
		return false
	return not broken(g.fight.player) and not g.fight.archery.aiming and not world.making.busy(g.who)
