extends RefCounted

# What a game master may do from inside the game (0.110): the list behind Shift+F12 on a
# server people play on (dev_list.gd). The one set of commands that comes over the network.
#
# Who is one stands in their account file ("gm"), and only the host writes it, in the
# server's console (admin.gd). Nothing a client sends can make anybody one. Every request
# is looked up there again, whatever the client shows, and every one that did something is
# written in the server's log with who did it and to whom. Accounts, invitations,
# passwords, backups and stopping the server are not here and stay in the console.
#
# Nobody gets anything that lasts out of it, but for a day in the gaol at most (gaol.gd), and
# whoever the host has put there is the host's. While nothing can hurt them, and for a minute
# after, they learn nothing and what they bring down leaves nothing (wardrobe.gd spared,
# world.gd award). The sky and the hour go back by themselves once no GM has been about for
# a while, and with the server.

const Protocol = preload("res://protocol.gd")
const Atlas = preload("res://atlas.gd")
const Gaol = preload("res://server/gaol.gd")
const AFTER := 3600          # ticks they still learn nothing, once they can be hurt again
const MOST_HOURS := 23       # the clock goes on by less than a day, so that no day is lost
const ALONE := 18000         # ticks without a GM until the sky and the hour are let go
const KEPT_OUT := 600        # seconds somebody who was sent away stays away
const SPEECH := 36           # ticks between two lines to everybody, as in speech
const TEXT := 160
const LINES := {
	"made":"Your host has made you a game master. Shift+F12 opens what you can do.",
	"unmade":"You are no longer a game master.",
	"unhurt":"Nothing can hurt you. You learn nothing from now on.",
	"hurt":"You can be hurt again. In a minute you will learn again, too.",
	"learns":"You can learn again.",
	"unseen":"Nobody sees or hears you now. You can look, and go anywhere.",
	"seen":"Everybody can see you again. Nothing can hurt you yet.",
	"mute":"Nobody can hear you while you are unseen.",
	"first":"Not while you are unseen.",
	"down":"Not while you are down.",
	"absent":"%s is not in the world.",
	"lies":"%s is down. Put them back on their feet first.",
	"stands":"%s is on their feet.",
	"soon":"A moment, please. They have only just been moved.",
	"self":"That is you.",
	"peer":"%s is a game master too. Only your host can do that.",
	"raised":"%s, a game master, puts you back on your feet.",
	"fetched":"%s, a game master, has brought you here.",
	"freed":"%s, a game master, has brought you to the nearest font.",
	"sent":"%s, a game master, has sent you here: %s.",
	"alone":"Nobody is near you.",
	"gone":"%s · %s",
	"stay":"Down, so still here: %s. Put them back on their feet first.",
	"wait":"Only just moved, so still here: %s.",
	"far":"That is as far as the day will go.",
	"jailed":"%s is %s for %s.",
	"jailed_down":"%s is down. Once they are up they are %s for %s.",
	"hosts":"Your host put %s in the gaol. Only your host can change that.",
	"let_out":"%s is out of the gaol.",
	"at_large":"%s is not in the gaol.",
	"shut":"%s is in the gaol. Let them out first.",
	"kept":"In the gaol, so still there: %s.",
}

var host
var hours := 0           # how far the clock has been put on
var holding := false     # whether the sky is held by a GM
var usual := ""          # what held it before that, which a development server may have
var alone := 0
var kept_out := {}       # account id -> unix time
var lurking := {}        # account id -> true: unseen, and so again when they come back
var shut_in := [[],[]]   # who was in the gaol a second ago, and who of them by the host

func _init(of=null):
	host = of

func may(account: Dictionary) -> bool:
	var a = host.vault.accounts.get(account.get("name",""))
	return a is Dictionary and a.get("gm")==true and a.get("disabled")==false

# ------------------------------------------------------------ what they are told

# What is switched on, for their own client to show. {} for everybody else.
func state(s) -> Dictionary:
	var g = host.world.people.get(s.who) if s.who else null
	if not g or not may(s.account):
		return {}
	return {"unhurt":g.fight.invincible,"unseen":g.unseen>0,"cloak":g.book.body in g.book.VEILED,"sky":host.world.weather.held if holding else "","hours":hours,"gaol":host.world.gaol.names(),"hosts":host.world.gaol.names(true)}

func tell(s):
	var now := state(s)
	var g = host.world.people.get(s.who) if s.who else null
	if g:
		g.gm = not now.is_empty()
	if now!=s.gm:
		s.gm = now
		host.send(s.peer,Protocol.S_GM,now)

func tell_all():
	for s in host.sessions.values():
		tell(s)

# The host has made somebody one, or has taken it back, and they may be here now.
func changed(account: Dictionary):
	for s in host.sessions.values():
		if s.account.id!=account.id:
			continue
		var g = host.world.people.get(s.who) if s.who else null
		if g and not may(account):
			seen(s,g)
			if g.fight.invincible:
				mortal(g)
			if g.book.body in g.book.VEILED:
				hood(g)
		tell(s)
		if g:
			host.world.tell(s.who,LINES.made if may(account) else LINES.unmade,true)

# ------------------------------------------------------------ what they ask for

func ask(s,g,msg: Array):
	if not may(s.account):
		# Their own client has no such list. Said once, so that nobody fills the log.
		if not s.posed:
			s.posed = true
			host.log_line("Refused · %s (%s) asked for what only a game master may do" % [s.who,s.account.name])
		host.strike(s)
		return
	if not g or msg.size()!=3 or not msg[1] is String or not msg[2] is String or msg[2].length()>TEXT:
		host.strike(s)
		return
	g.idle_tick = host.world.tick
	var did := ""
	match msg[1]:
		"unhurt": did = unhurt(g,msg[2]=="on")
		"unseen": did = unseen(s,g) if msg[2]=="on" else seen(s,g)
		"cloak": did = hood(g)
		"hour": did = hour(g)
		"time": did = back_in_time()
		"sky": did = sky(msg[2])
		"say": did = say(s,g,msg[2])
		"send": did = send(s,g,msg[2])
		"jail","solitary": did = jail(s,g,msg[2],msg[1]=="jail")
		"release": did = release(g,msg[2].strip_edges().capitalize())
		"up","go","fetch","free","away": did = somebody(s,g,msg[1],msg[2].strip_edges().capitalize())
		_: host.strike(s)
	if did:
		host.log_line("GM %s (%s) · %s" % [g.who,s.account.name,did])
		tell_all()

func answer(g,line: String) -> String:
	g.fight.log_event(line)
	return ""

func unhurt(g,on: bool) -> String:
	if on==g.fight.invincible:
		return ""
	if g.unseen:
		return answer(g,LINES.first)
	if not on:
		mortal(g)
		answer(g,LINES.hurt)
		return "can be hurt again"
	if g.fight.player.health<=0:
		return answer(g,LINES.down)
	spare(g)
	answer(g,LINES.unhurt)
	return "can’t be hurt"

# Nor does any creature go for them, or they could stand before somebody as a shield that
# never falls.
func spare(g):
	g.fight.invincible = true
	g.fight.unheeded = true
	g.book.spared = true

func mortal(g):
	g.fight.invincible = false
	g.fight.unheeded = false
	g.spared_until = host.world.tick+AFTER

# Nobody else is told of them, nor of anything they do (world.gd hide), so that no client,
# whatever has been done to it, can show them. Nothing can hurt them meanwhile.
func unseen(s,g) -> String:
	if g.unseen:
		return ""
	if g.fight.player.health<=0:
		return answer(g,LINES.down)
	spare(g)
	lurking[s.account.id] = true
	host.world.hide(g)
	host.out_of_sight(g.who)
	answer(g,LINES.unseen)
	return "goes unseen"

func seen(s,g) -> String:
	lurking.erase(s.account.id)
	if not g.unseen:
		return ""
	host.world.show(g)
	host.went.erase(g.who)
	host.came[g.who] = true
	host.herald(g.who)
	answer(g,LINES.seen)
	return "can be seen again"

func lurks(account: Dictionary) -> bool:
	return lurking.has(account.id) and may(account)

# Back in the world, as unseen as they left it.
func arrive(s,g):
	spare(g)
	answer(g,LINES.unseen)
	host.log_line("GM %s (%s) · arrives unseen" % [g.who,s.account.name])

func hood(g) -> String:
	g.book.cloak(g.book.body not in g.book.VEILED)
	g.changed = true
	g.dirty = true
	return "wears the cloak" if g.book.body in g.book.VEILED else "takes the cloak off"

func hour(g) -> String:
	if hours>=MOST_HOURS:
		return answer(g,LINES.far)
	hours += 1
	turn(1)
	return "an hour on, %d in all" % hours

func back_in_time() -> String:
	if hours==0:
		return ""
	turn(-hours)
	hours = 0
	return "the clock is right again"

func turn(by: int):
	host.world.clock.skip(by)
	host.world.weather.follow(host.world.clock)

func sky(which: String) -> String:
	var weather = host.world.weather
	if which and not weather.SKIES.has(which) or not which and not holding or holding and weather.held==which:
		return ""
	if not holding:
		usual = weather.held
	holding = which!=""
	weather.held = which if which else usual
	weather.soak()
	return "the sky is held at "+which if which else "the sky is its own again"

# Over the whole world, to everybody who is signed in, with their name to it.
func say(s,g,text: String) -> String:
	# It is written in the log, which is the host's own terminal, so nothing but text.
	var line := ""
	for c in text:
		var code := c.unicode_at(0)
		line += " " if code<32 or code>=127 and code<160 else c
	line = line.strip_edges()
	if not line or host.world.tick-g.speech<SPEECH:
		return ""
	g.speech = host.world.tick
	for other in host.sessions.values():
		host.send(other.peer,Protocol.S_NOTICE,["gm",line,s.who])
	return "says to everybody: "+line

func somebody(s,g,what: String,who: String) -> String:
	var world = host.world
	var t = world.people.get(who)
	# A lucid is somebody's dream, and not a person to be sent anywhere.
	if not t or not t.peer and t!=g:
		return answer(g,LINES.absent % (who if who else "Nobody"))
	if what=="up":
		if t.fight.player.health>0:
			return answer(g,LINES.stands % who)
		stand(t)
		if t!=g:
			world.tell(who,LINES.raised % g.who,true)
		return "puts %s back on their feet" % who
	if what=="away":
		return send_away(g,who)
	if t==g and what!="free":
		return answer(g,LINES.self)
	var moved = g if what=="go" else t
	if g.fight.player.health<=0:
		return answer(g,LINES.down)
	if moved.fight.player.health<=0:
		return answer(g,LINES.lies % who)
	if world.gaol.holds(moved):
		return answer(g,Gaol.WORDS.goto if moved==g else LINES.shut % who)
	if world.tick-moved.went<world.GOES_EVERY:
		return answer(g,LINES.soon)
	var to = t.fight.motion if what=="go" else g.fight.motion
	match what:
		"go":
			world.put_at(g,to.point,to.storey,to.crossed)
			answer(g,"With "+who)
			return "goes to "+who
		"fetch":
			world.put_at(t,to.point,to.storey,to.crossed)
			world.tell(who,LINES.fetched % g.who,true)
			return "brings %s to them" % who
	# From wherever they are stuck, below ground too, to the font above.
	world.put_at(t,to_font(t.fight.motion))
	if t!=g:
		world.tell(who,LINES.freed % g.who,true)
	return "brings %s to the nearest font" % who

# To a place on the list of landmarks (world.gd landmark), which is all a client can name:
# "0:3 Thorn", or "0:3 *" for everybody who stands near them. They themselves stay. Who
# is down stays too, for somebody else may be tending them, and so does whoever has only
# just been moved.
func send(s,g,text: String) -> String:
	var world = host.world
	var stop: Array = world.landmark(text.get_slice(" ",0))
	var who := text.substr(text.find(" ")+1).strip_edges().capitalize() if " " in text else ""
	if stop.is_empty():
		host.strike(s)
		return ""
	if g.fight.player.health<=0:
		return answer(g,LINES.down)
	var group := []
	if who==Protocol.NEAR_ME:
		group = near(g)
		if group.is_empty():
			return answer(g,LINES.alone)
	else:
		var t = world.people.get(who)
		if not t or not t.peer and t!=g:
			return answer(g,LINES.absent % (who if who else "Nobody"))
		if t==g:
			return answer(g,LINES.self)
		group = [t]
	var went := []
	var down := []
	var soon := []
	var kept := []
	for t in group:
		if t.fight.player.health<=0:
			down.append(t.who)
		elif world.gaol.holds(t):
			kept.append(t.who)
		elif world.tick-t.went<world.GOES_EVERY:
			soon.append(t.who)
		else:
			world.put_at(t,stop[1])
			world.tell(t.who,LINES.sent % [g.who,stop[0]],true)
			went.append(t.who)
	if went:
		answer(g,LINES.gone % [stop[0],", ".join(went)])
	if down:
		answer(g,LINES.stay % ", ".join(down))
	if soon:
		answer(g,LINES.wait % ", ".join(soon))
	if kept:
		answer(g,LINES.kept % ", ".join(kept))
	return "sends %s to %s" % [", ".join(went),stop[0]] if went else ""

# Everybody about them on the same floor but lucids, who go where their friend goes, and
# whoever is unseen.
func near(g) -> Array:
	var m = g.fight.motion
	return host.world.people.values().filter(func(t):
		return t!=g and t.peer and t.fight.motion.storey==m.storey and t.fight.motion.point.distance_to(m.point)<=Protocol.NEAR)

static func to_font(motion) -> Vector2:
	return motion.return_point(Atlas.surface(motion.map,motion.point))

func stand(t):
	var p = t.fight.player
	p.health = p.vitality
	p.blow = 0
	p.lain = 0
	p.hands.clear()
	p.glow()
	t.dirty = true

func send_away(g,who: String) -> String:
	if who==g.who:
		return answer(g,LINES.self)
	var s = host.sessions.get(host.by_character.get(who,0))
	if not s:
		return answer(g,LINES.absent % who)
	if may(s.account):
		return answer(g,LINES.peer % who)
	kept_out[s.account.id] = Time.get_unix_time_from_system()+KEPT_OUT
	host.close(s.peer,"kicked","A game master has sent you away. You can come back in ten minutes.")
	host.release(s)
	return "sends %s away for ten minutes" % who

# Into the gaol at Fort Rostock (gaol.gd), behind bars or in solitary: "120 Thorn", for one of
# the lengths on the list and no other. Who is down goes in once they are up. Not another
# game master, who would only be a quarrel for the host to settle, and not whom the host has
# put there, or half an hour from here would make an end of a month.
func jail(s,g,text: String,barred: bool) -> String:
	var minutes: String = text.get_slice(" ",0)
	if not Protocol.GAOL.any(func(n): return str(n)==minutes):
		host.strike(s)
		return ""
	var who := text.substr(text.find(" ")+1).strip_edges().capitalize() if " " in text else ""
	if who==g.who:
		return answer(g,LINES.self)
	var t = host.sessions.get(host.by_character.get(who,0))
	if not t:
		return answer(g,LINES.absent % (who if who else "Nobody"))
	if may(t.account):
		return answer(g,LINES.peer % who)
	var gaol = host.world.gaol
	if gaol.by_host(t.account.id):
		return answer(g,LINES.hosts % who)
	gaol.jail(t.account.id,who,int(minutes),"",g.who,barred)
	var long: String = Gaol.lasting(int(minutes)*60)
	var them = host.world.people.get(who)
	answer(g,(LINES.jailed_down if them and them.fight.player.health<=0 else LINES.jailed) % [who,Gaol.manner(barred),long])
	return "puts %s %s for %s" % [who,Gaol.manner(barred),long]

# Whom any game master put there, but not whom the host did.
func release(g,who: String) -> String:
	if who==g.who:
		return answer(g,LINES.self)
	var t = host.sessions.get(host.by_character.get(who,0))
	if not t:
		return answer(g,LINES.absent % (who if who else "Nobody"))
	if host.world.gaol.left(t.account.id)<=0:
		return answer(g,LINES.at_large % who)
	if host.world.gaol.by_host(t.account.id):
		return answer(g,LINES.hosts % who)
	host.world.gaol.release(t.account.id)
	answer(g,LINES.let_out % who)
	return "lets %s out of the gaol" % who

# At the gate: how long this account has still to wait, in minutes, or 0.
func waits(id: String) -> int:
	return maxi(0,ceili((kept_out.get(id,0.0)-Time.get_unix_time_from_system())/60.0))

# ------------------------------------------------------------ once a second

func step():
	var world = host.world
	for g in world.people.values():
		if g.book.spared and not g.fight.invincible and world.tick>=g.spared_until:
			g.book.spared = false
			g.fight.log_event(LINES.learns)
	for id in kept_out.keys():
		if waits(id)==0:
			kept_out.erase(id)
	# Somebody's time may be over, or the host has seen to it: their lists say so as well.
	var now := [world.gaol.names(),world.gaol.names(true)]
	if now!=shut_in:
		shut_in = now
		tell_all()
	if not holding and hours==0:
		alone = 0
		return
	alone = 0 if world.people.values().any(func(g): return g.gm) else alone+60
	if alone>=ALONE:
		back_in_time()
		sky("")
		host.log_line("No game master about. The sky and the hour are their own again")
