# What a game master may do from inside the game (server/gm.gd, 0.108): nobody who isn't
# one can do any of it, only the server's own console makes one, each thing does what it
# says and is written down, and nobody learns or wins anything by it. On the authoritative
# world with a real vault, and a host that only notes what it would send. tests/gm_peers.gd
# has it over a network.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/gm.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Host = preload("res://server/host.gd")
const Vault = preload("res://server/vault.gd")
const Admin = preload("res://server/admin.gd")
const Gm = preload("res://server/gm.gd")
const Muse = preload("res://muse.gd")
const Protocol = preload("res://protocol.gd")
const Training = preload("res://training.gd")
const Balance = preload("res://tests/balance.gd")
const Fallow = preload("res://fallow.gd")
const List = preload("res://dev_list.gd")
const VERBS := [["unhurt","on"],["cloak",""],["hour",""],["time",""],["sky","storm"],["say","hello"],["up","Thorn"],["go","Thorn"],["fetch","Thorn"],["free","Thorn"],["away","Thorn"]]

class Desk:
	extends Host
	var sent := []
	var log := []
	var closed := []
	func send(peer: int,kind: int,payload,_channel:=0):
		sent.append([peer,kind,payload])
	func log_line(text: String):
		log.append(text)
	func close(peer: int,code: String,_text: String):
		closed.append([peer,code])
	func told(peer: int,kind: int) -> Array:
		return sent.filter(func(m): return m[0]==peer and m[1]==kind).map(func(m): return m[2])

var failures := 0
var w
var desk
var vault
var hashed: Dictionary

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	vault = Vault.new("user://gm")
	vault.iterations = 2000
	check(vault.prepare()=="" and vault.acquire() and vault.load_all()=="","a vault")
	hashed = vault.new_hash("embers in the grate")
	var motion := Motion.new()
	motion.index_map()
	# A hound of its own, far from everybody. beast() fetches it.
	var field: Vector2 = motion.map.dens.filter(func(d): return d.name=="HoltEast")[0].at
	motion.map.dens = [{"tile":motion.map.key_at(field),"name":"Trial holt_hound","creature":"hound","count":1,"variant":"holt_hound","at":field+Vector2(0,150)}]
	w = World.new(motion,vault.characters_dir())
	desk = Desk.new()
	desk.world = w
	desk.vault = vault
	desk.started = true
	desk.muse = Muse.new()
	for who in ["Mara","Thorn","Wren"]:
		come(who)
	w.step()
	outsiders()
	console()
	unhurt()
	afoot()
	words()
	sky()
	sent_away()
	malformed()
	over()
	desk.muse.free()
	desk.world = null
	desk.free()
	print("Game master failures ",failures)
	quit(1 if failures else 0)

func come(who: String):
	var account: Dictionary = vault.accounts.get("a-"+who.to_lower(),{})
	if not account:
		account = vault.create_account("a-"+who.to_lower(),who,hashed)
	var peer: int = ["Mara","Thorn","Wren"].find(who)+11
	check(w.join(who,peer,"")=="",who+" comes")
	w.people[who].book.owner = account.id
	vault.owners[who] = account.id
	var s := Host.Session.new()
	s.peer = peer
	s.account = account
	s.who = who
	desk.sessions[peer] = s
	desk.by_character[who] = peer
	var g = w.people[who]
	g.book.profession = "Fighter"
	var ranks: Dictionary = Balance.spread("Fighter","even",60)
	for skill in ranks:
		g.book.lessons[skill] = Training.threshold(int(ranks[skill]))
	g.book.practice = 1000
	g.book.apply_training()
	g.fight.player.health = g.fight.player.vitality
	return g

func at(who: String) -> Vector2:
	return w.people[who].fight.motion.point

func session(who: String):
	return desk.sessions[desk.by_character[who]]

func ask(who: String,verb: String,what:=""):
	desk.handle(session(who),["gm",verb,what])

func rested():
	for g in w.people.values():
		g.went = -1000
		g.speech = -1000

func events(who: String) -> Array:
	return w.people[who].fight.events

func heard(who: String) -> Array:
	return w.notices.filter(func(n): return n[0]==who).map(func(n): return n[1])

func wrote(line: String) -> bool:
	return desk.log.any(func(l): return line in l)

# Everything any of it could change.
func signs() -> Array:
	return [at("Mara"),at("Thorn"),at("Wren"),w.people.Wren.fight.invincible,w.people.Wren.book.spared,w.people.Wren.book.body,w.weather.held,
		roundi(w.clock.ahead),desk.sent.size(),desk.closed.size(),desk.gm.kept_out.size(),w.notices.size(),w.people.Thorn.fight.player.health]

# ------------------------------------------------------------ nobody else

func outsiders():
	check(Admin.run(desk,vault,"gm")=="Nobody is a game master.","nobody to begin with")
	w.people.Thorn.fight.player.health = 0
	w.people.Thorn.last_health = 0.0
	var before := signs()
	for pair in VERBS:
		ask("Wren",pair[0],pair[1])
	check(signs()==before,"whoever isn't one can do none of it")
	check(session("Wren").strikes==VERBS.size(),"and each try counts against them")
	check(desk.log==["Refused · Wren (a-wren) asked for what only a game master may do"],"the log says so once: %s" % [desk.log])
	w.teleports = false
	check(w.action(w.people.Wren,1,"goto","0:3","").is_empty(),"nor go to a place on the list")
	# Nothing they say about themselves makes them one.
	session("Wren").gm = {"unhurt":false}
	ask("Wren","unhurt","on")
	check(not w.people.Wren.fight.invincible,"only the account file says who is")
	for kind in ["gm","GM","admin","cloak"]:
		desk.handle(session("Wren"),[kind,"a-wren","on"])
		desk.handle(session("Wren"),["act",2.0,kind,"a-wren","on"])
	session("Wren").gm = {}
	check(vault.accounts["a-wren"].get("gm")==null and not w.people.Wren.gm,"and no message writes in it")
	desk.gm.tell_all()
	check(desk.sent.is_empty(),"nobody is told that there is such a thing")
	w.people.Thorn.fight.player.health = w.people.Thorn.fight.player.vitality
	w.step()
	w.notices.clear()
	desk.log.clear()

# ------------------------------------------------------------ who is one

func console():
	check("No such account" in Admin.run(desk,vault,"gm nobody"),"an account that is there")
	check("a traveler of the account a-mara" in Admin.run(desk,vault,"gm Mara"),"a traveler's name says which account")
	check("Write gm ACCOUNT" in Admin.run(desk,vault,"gm a-mara maybe"),"on or off")
	check("is a game master now" in Admin.run(desk,vault,"gm a-mara"),"the console makes one")
	var state := {"unhurt":false,"cloak":false,"sky":"","hours":0}
	check(desk.told(11,Protocol.S_GM)==[state] and heard("Mara")==[Gm.LINES.made] and w.people.Mara.gm,"who is told at once")
	check(desk.told(12,Protocol.S_GM).is_empty() and desk.told(13,Protocol.S_GM).is_empty(),"and nobody else")
	check("already" in Admin.run(desk,vault,"gm a-mara") and Admin.run(desk,vault,"gm")=="Game masters: a-mara","it can be asked")
	check("a-mara (GM)" in Admin.run(desk,vault,"accounts"),"the list of accounts marks them")
	check(wrote("a-mara is now a game master"),"and the log says so")
	var again := Vault.new("user://gm")
	check(again.load_all()=="" and again.accounts["a-mara"].gm==true and again.accounts["a-wren"].get("gm")==null,"it is kept in the account's file")
	w.notices.clear()

# ------------------------------------------------------------ nothing hurts

func beast(id: String,to: Vector2):
	var s = w.habitat.at_den("Trial "+id)
	s.health = s.definition.health
	s.home = to
	s.point = to
	s.alert = false
	return s

# The same hound brought down by both, with the last blow from one of them.
func hunt(last: String) -> Array:
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var before := [mara.book.practice,thorn.book.practice]
	var s = beast("holt_hound",at("Mara")+Vector2(2,0))
	s.efforts = {"Mara":30,"Thorn":30}
	s.contributors = {"Mara":w.tick,"Thorn":w.tick}
	w.drops.clear()
	w.news.clear()
	w.award(s,w.people[last])
	return [mara.book.practice-before[0],thorn.book.practice-before[1],w.drops.size(),s.efforts.size()]

func unhurt():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	thorn.fight.motion.point = at("Mara")+Vector2(1.5,0)
	w.people.Wren.fight.motion.point = at("Mara")+Vector2(0,1.5)
	w.sharing.share("Mara","Wren")
	var hers: int = w.people.Wren.book.practice
	var usual := hunt("Mara")
	check(w.people.Wren.book.practice>hers,"Wren has a share of what Mara learns")
	hers = w.people.Wren.book.practice
	check(usual[0]>0 and usual[1]>0,"a hound teaches both %s" % [usual])
	desk.sent.clear()
	ask("Mara","unhurt","on")
	check(mara.fight.invincible and desk.told(11,Protocol.S_GM).back().unhurt,"nothing hurts, and her client knows")
	check(wrote("GM Mara (a-mara) · can’t be hurt"),"it is written down: %s" % [desk.log])
	var s = beast("holt_hound",at("Mara")+Vector2(1,0))
	var whole: float = mara.fight.player.health
	for i in 40:
		mara.fight.bite(s,Vector2.RIGHT)
	check(mara.fight.player.health==whole,"bites do nothing")
	var taught := hunt("Mara")
	check(taught[0]==0 and taught[1]==usual[1] and taught[2]==0 and taught[3]==0,"she learns nothing, whoever is with her does, and it leaves nothing %s" % [taught])
	check(hunt("Thorn")[0]==0,"nor if somebody else ends it")
	check(w.people.Wren.book.practice==hers,"and passes nothing on to whoever she shares with")
	check(mara.book.absorb(500)==0 and mara.book.practice-1000==usual[0],"nor from anything else")
	ask("Mara","unhurt","on")
	check(desk.log.filter(func(l): return "can’t be hurt" in l).size()==1,"twice is once")
	ask("Mara","unhurt","off")
	check(not mara.fight.invincible and not desk.told(11,Protocol.S_GM).back().unhurt,"and back")
	check(hunt("Mara")[0]==0,"what was begun so is not learned from")
	w.tick += Gm.AFTER
	desk.gm.step()
	check(not mara.book.spared and events("Mara").has(Gm.LINES.learns) and hunt("Mara")[0]>0,"a minute later she learns again")
	mara.fight.player.health = 0
	ask("Mara","unhurt","on")
	check(not mara.fight.invincible,"not from the ground")
	mara.fight.player.health = mara.fight.player.vitality
	ask("Mara","cloak")
	check(mara.book.body==mara.book.HOODED and desk.told(11,Protocol.S_GM).back().cloak,"the cloak")
	ask("Mara","cloak")
	check(mara.book.body!=mara.book.HOODED and not desk.told(11,Protocol.S_GM).back().cloak,"and out of it")

# ------------------------------------------------------------ people and places

func afoot():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var fort: Vector2 = w.landmark("0:3")[1]
	rested()
	check(w.action(mara,5,"goto","0:3","").has("went") and at("Mara").distance_to(fort)<4,"she goes to a place, though nobody else may")
	var far: Vector2 = at("Thorn")
	check(far.distance_to(fort)>200,"Thorn is elsewhere")
	ask("Mara","fetch","Thorn")
	check(at("Thorn").distance_to(at("Mara"))<4 and at("Thorn").distance_to(at("Mara"))>=Motion.BODY-.001,"she fetches them, to a place of their own")
	check(heard("Thorn").has(Gm.LINES.fetched % "Mara") and wrote("· brings Thorn to them"),"they are told by whom, and so is the log")
	var there: Vector2 = at("Thorn")
	ask("Mara","free","Thorn")
	check(at("Thorn")==there and events("Mara").back()==Gm.LINES.soon,"not again at once")
	rested()
	ask("Mara","free","thorn ")
	check(at("Thorn").distance_to(thorn.fight.motion.return_point(there))<4 and heard("Thorn").has(Gm.LINES.freed % "Mara"),"to the nearest font")
	# From below the ground to the font above it, which is not the nearest on paper.
	var hive: Vector2 = w.people.Thorn.fight.motion.map.seams.filter(func(m): return m.name=="MouthBelow")[0].at
	var mouth: Vector2 = w.people.Thorn.fight.motion.map.seams.filter(func(m): return m.name=="MouthAbove")[0].at
	for deep in [[hive,mouth],[Fallow.AT,Fallow.AT]]:
		rested()
		thorn.fight.motion.point = deep[0]
		ask("Mara","free","Thorn")
		check(at("Thorn").distance_to(thorn.fight.motion.return_point(deep[1]))<4,"from %s too (%s)" % deep)
	rested()
	thorn.fight.motion.point = far
	ask("Mara","go","Thorn")
	check(at("Mara").distance_to(at("Thorn"))<4 and at("Thorn")==far,"she goes to them")
	# Upstairs is upstairs.
	check(mara.fight.motion.storey==thorn.fight.motion.storey,"on the same floor")
	# The fallen.
	rested()
	thorn.fight.player.health = 0
	thorn.fight.player.blow = 40
	w.step()
	ask("Mara","fetch","Thorn")
	check(at("Thorn")==far and events("Mara").back()==Gm.LINES.lies % "Thorn","the fallen are put on their feet first")
	w.notices.clear()
	ask("Mara","up","Thorn")
	w.step()
	var p = thorn.fight.player
	check(p.health>=p.vitality-1 and p.blow==0 and thorn.fall.is_empty() and heard("Thorn").has(Gm.LINES.raised % "Mara"),"which she can do")
	ask("Mara","up","Thorn")
	check(events("Mara").back()==Gm.LINES.stands % "Thorn","once")
	mara.fight.player.health = 0
	w.step()
	var lies: Vector2 = at("Mara")
	ask("Mara","go","Wren")
	ask("Mara","fetch","Wren")
	check(at("Mara")==lies and events("Mara").back()==Gm.LINES.down,"down herself she goes nowhere")
	ask("Mara","up","Mara")
	w.step()
	check(mara.fight.player.health>0,"but can get up")
	# Nobody to do it to.
	for who in ["","Nemo","Mara~Thorn","Orris"]:
		var before := signs()
		for what in ["up","go","fetch","free","away"]:
			ask("Mara",what,who)
		check(signs()==before and "not in the world" in events("Mara").back(),"nobody called “%s”" % who)
	for what in ["go","fetch","away"]:
		ask("Mara",what,"Mara")
		check(events("Mara").back()==Gm.LINES.self,"%s: not herself" % what)

func words():
	rested()
	desk.sent.clear()
	ask("Mara","say","  The gate\nopens at dusk.  ")
	for peer in [11,12,13]:
		check(desk.told(peer,Protocol.S_NOTICE)==[["gm","The gate opens at dusk.","Mara"]],"everybody reads it, with her name: %s" % [desk.told(peer,Protocol.S_NOTICE)])
	check(wrote("says to everybody: The gate opens at dusk."),"it is written down")
	desk.sent.clear()
	rested()
	ask("Mara","say","red\u001b[31m\u0007 ink\u009b")
	check(desk.told(12,Protocol.S_NOTICE)==[["gm","red [31m  ink","Mara"]] and not desk.log.back().contains("\u001b"),"nothing but text, there or in the host's terminal")
	desk.sent.clear()
	ask("Mara","say","again")
	rested()
	ask("Mara","say","   ")
	check(desk.sent.is_empty(),"not twice in a breath, and not nothing")
	var strikes: int = session("Mara").strikes
	ask("Mara","say","x".repeat(Gm.TEXT+1))
	check(desk.sent.is_empty() and session("Mara").strikes==strikes+1,"nor more than a line")

# ------------------------------------------------------------ the sky and the hour

func sky():
	w.clock.running = true
	w.clock.advance()
	var ahead: float = w.clock.ahead
	var hour: float = w.clock.hour
	ask("Mara","hour")
	check(absf(fposmod(w.clock.hour-hour,24.0)-1)<.1 and desk.told(11,Protocol.S_GM).back().hours==1,"an hour on")
	for i in 40:
		ask("Mara","hour")
	check(desk.gm.hours==Gm.MOST_HOURS and events("Mara").back()==Gm.LINES.far,"and less than a day at the most")
	ask("Mara","time")
	check(desk.gm.hours==0 and absf(w.clock.ahead-ahead)<.01,"the right time")
	ask("Mara","sky","hail")
	check(w.weather.held=="" and not desk.gm.holding,"no such weather")
	w.weather.start(w.clock,[])
	for which in w.weather.SKIES:
		ask("Mara","sky",which)
		check(w.weather.held==which and desk.told(11,Protocol.S_GM).back().sky==which and absf(w.weather.cloud-w.weather.SKIES[which][0])<.02,which+" for everybody")
	ask("Mara","sky","")
	check(w.weather.held=="" and not desk.gm.holding and desk.told(11,Protocol.S_GM).back().sky=="","as it comes")
	# What a development server was told to hold comes back.
	w.weather.held = "fair"
	ask("Mara","sky","storm")
	ask("Mara","sky","")
	check(w.weather.held=="fair","or as it was before")
	w.weather.held = ""
	# Forgotten, it lets go by itself. A GM who is there holds it.
	ask("Mara","sky","storm")
	ask("Mara","hour")
	for i in Gm.ALONE/60+5:
		desk.gm.step()
	check(w.weather.held=="storm" and desk.gm.hours==1,"as long as she is there")
	w.people.Mara.gm = false
	for i in Gm.ALONE/60-1:
		desk.gm.step()
	check(w.weather.held=="storm","and a while longer")
	desk.gm.step()
	check(w.weather.held=="" and desk.gm.hours==0 and absf(w.clock.ahead-ahead)<.01 and wrote("No game master about"),"and then it is over")
	w.people.Mara.gm = true

# ------------------------------------------------------------ out

func sent_away():
	check("is a game master now" in Admin.run(desk,vault,"gm a-wren"),"a second one")
	ask("Mara","away","Wren")
	check(desk.closed.is_empty() and w.people.has("Wren") and events("Mara").back()==Gm.LINES.peer % "Wren","one can't send another away")
	ask("Mara","fetch","Wren")
	check("no longer" in Admin.run(desk,vault,"gm a-wren off"),"and is one no more")
	desk.log.clear()
	ask("Mara","away","Thorn")
	check(desk.closed==[[12,"kicked"]] and not desk.by_character.has("Thorn"),"Thorn has to go")
	check(wrote("GM Mara (a-mara) · sends Thorn away for ten minutes"),"it is written down")
	var id: String = vault.accounts["a-thorn"].id
	check(desk.gm.waits(id)==10 and desk.gm.waits(vault.accounts["a-wren"].id)==0,"for ten minutes")
	# At the gate, by password or by token.
	desk.gates[31] = {"ip":"10.0.0.1","hello":true,"busy":false,"account":null,"since":0}
	desk.accept(31,vault.accounts["a-thorn"],"a token")
	check(not desk.gates.has(31) and desk.refused.has(31),"the gate stays shut for them")
	desk.gm.kept_out[id] = Time.get_unix_time_from_system()-1
	desk.gm.step()
	check(desk.gm.waits(id)==0 and desk.gm.kept_out.is_empty(),"and opens again")
	desk.gm.kept_out[id] = Time.get_unix_time_from_system()+500
	Admin.run(desk,vault,"enable a-thorn")
	check(desk.gm.waits(id)==0,"sooner if the host says so")

func malformed():
	var strikes: int = session("Mara").strikes
	var before := signs()
	var all := [["gm"],["gm","unhurt"],["gm","unhurt","on","more"],["gm",1.0,"on"],["gm","unhurt",true],["gm",null,null],["gm",["up"],{"a":1}],["gm","stop",""],["gm","invite",""],["gm","gm","a-wren"],["gm","","" ]]
	for msg in all:
		desk.handle(session("Mara"),msg)
	check(signs()==before and session("Mara").strikes==strikes+all.size(),"nothing but what is on the list")

# ------------------------------------------------------------ no longer

func over():
	ask("Mara","unhurt","on")
	ask("Mara","cloak")
	w.notices.clear()
	check("no longer" in Admin.run(desk,vault,"gm a-mara off"),"the console ends it")
	var mara = w.people.Mara
	check(not mara.fight.invincible and mara.book.body!=mara.book.HOODED and not mara.gm,"and everything of it with it")
	check(desk.told(11,Protocol.S_GM).back()=={} and heard("Mara")==[Gm.LINES.unmade],"she is told")
	var before := signs()
	for pair in VERBS:
		ask("Mara",pair[0],pair[1])
	check(signs()==before,"and can do no more than anybody")
	check("not a game master" in Admin.run(desk,vault,"gm a-mara off"),"once")
	# One whose account is paused is none, whatever the file says.
	Admin.run(desk,vault,"gm a-wren")
	vault.accounts["a-wren"].disabled = true
	check(not desk.gm.may(vault.accounts["a-wren"]),"nor is a paused account")
	# With the server stopped the console does it all the same.
	vault.accounts["a-wren"].disabled = false
	check("no longer" in Admin.run(null,vault,"gm a-wren off") and not desk.gm.may(vault.accounts["a-wren"]),"with the server stopped, too")
