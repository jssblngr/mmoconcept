extends RefCounted

# Emotes as a client has them (emotes.gd, docs/emotes.md): doing one, and reading of
# everybody else's. One's own shows at once, here, and the server tells only the others.
# So what it would refuse is refused here as well, by the same rules, and never shown.

const Emotes = preload("res://emotes.gd")
const Tidings = preload("res://tidings.gd")
var coast
var next := 0.0              # when another can be done, in seconds of _now()

func _init(owner_coast):
	coast = owner_coast

static func _now() -> float:
	return Time.get_ticks_msec()*.001

# Why not, "" for no reason worth a word, or null if they can.
func refusal(n: int):
	var p = coast.fight.player
	if coast.voyage or coast.net and not coast.net.online or p.health<=0 or Emotes.broken(p):
		return ""
	if coast.fight.unseen:
		return "You are unseen, and can only look."
	if coast.stage.at_it:
		return "Your hands are at work."
	if coast.aboard():
		return "Not in a canoe. It would go over."
	if coast.orders.leading() or coast.fight.archery and coast.fight.archery.aiming:
		return ""
	return null

# n: its place in emotes.gd. whom: the traveller it is for, "" for nobody in particular.
# aimed: the cursor is out in the world, so that somebody can point where it is.
func show(n: int,whom:="",aimed:=true) -> bool:
	if not Emotes.known(n):
		return false
	var no = refusal(n)
	if no!=null or _now()<next:
		if no:
			coast.fight.log_event(no)
		return false
	next = _now()+Emotes.PATIENCE
	var id: String = Emotes.ALL[n-1].id
	if Emotes.stands(n):
		coast.stop()
	if Emotes.stays(n) and coast.hero.mood and coast.hero.mood.stays==n:
		coast.hero.feel(0)
		tell(id,"")
		return true
	var tag := near(whom)
	var way := Vector2.ZERO
	var key := ""
	if tag:
		way = coast.net.others[tag].point-coast.motion.point
		key = str(coast.net.album.number_of(tag))
	elif n==Emotes.POINT and aimed and not coast.following:
		way = coast.pointed_at()
		key = "@%d" % posmod(roundi(rad_to_deg(way.angle())),360)
	if way.length()>.05 and not coast.following:
		face(way.normalized())
	coast.hero.feel(n if Emotes.stays(n) else coast.hero.mood.stays if coast.hero.mood else 0,0 if Emotes.stays(n) else n)
	tell(id,key)
	if coast.net:
		say("You",Emotes.words(n,"you",whom if tag else ""))
	return true

func tell(id: String,key: String):
	if coast.net:
		coast.net.send("emote",id,key)

func face(way: Vector2):
	if coast.net:
		coast.net.prediction.turn_to(coast.fight.player,way)
	else:
		coast.fight.player.facing = way

# Whoever of that name is there to be waved to, as net.others has them, or "". For a
# friend who is not, their lucid will do.
func near(whom: String) -> String:
	if not coast.net or whom=="":
		return ""
	for tag: String in [whom]+coast.net.others.keys():
		if tag.get_slice("~",0)!=whom or not coast.net.others.has(tag):
			continue
		var actor = coast.net.others[tag]
		if actor.visible and actor.point.distance_to(coast.motion.point)<=Emotes.NEAR:
			return tag
	return ""

# What somebody else was told to have done: what they go on with, the last they did, how
# many that makes and whom it was for. The first word of somebody, or of somebody who was
# out of sight, is how they are and no news: nobody reads of a wave from an hour ago.
func heed(actor,told: Array,who: String):
	var turn: int = told[2] if told else 0
	var stays: int = told[0] if told else 0
	if actor.felt<0:
		actor.felt = turn
		actor.feel(stays,0,true)
		return
	if turn==actor.felt:
		actor.feel(stays)
		return
	actor.felt = turn
	var n: int = told[1]
	actor.feel(stays,0 if Emotes.stays(n) else n)
	if actor.point.distance_to(coast.motion.point)<=Emotes.NEAR:
		var to: String = coast.net.album.called(told[3],coast.net.who).get_slice("~",0) if told[3] else ""
		say(who,Emotes.words(n,who,"you" if to==coast.net.who and to else to))

func say(who: String,line: String):
	if line:
		coast.hud.tidings.tell("chat",line,Tidings.SPOKEN,who)
