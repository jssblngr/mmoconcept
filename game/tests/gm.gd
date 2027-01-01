# What a game master may do from inside the game (server/gm.gd, 0.110): nobody who isn't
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
const Picture = preload("res://picture.gd")
const Training = preload("res://training.gd")
const Balance = preload("res://tests/balance.gd")
const Fallow = preload("res://fallow.gd")
const List = preload("res://dev_list.gd")
const Gaol = preload("res://server/gaol.gd")
const VERBS := [["unhurt","on"],["unseen","on"],["cloak",""],["hour",""],["time",""],["sky","storm"],["say","hello"],["up","Thorn"],["go","Thorn"],["fetch","Thorn"],["free","Thorn"],["send","0:3 Thorn"],["send","0:3 *"],["jail","30 Thorn"],["solitary","30 Thorn"],["release","Thorn"],["away","Thorn"]]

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
	shield()
	afoot()
	send_off()
	gaoled()
	unseen()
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
	vault.owners[who] = account.id
	var s := Host.Session.new()
	s.peer = peer
	s.account = account
	s.who = who
	desk.sessions[peer] = s
	desk.by_character[who] = peer
	return outfit(w.people[who],account)

func outfit(g,account: Dictionary):
	g.book.owner = account.id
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
	var thorn = w.people.get("Thorn")      # who has been sent away by the end
	return [at("Mara"),at("Thorn") if thorn else null,at("Wren"),w.people.Wren.fight.invincible,w.people.Wren.book.spared,w.people.Wren.book.body,w.weather.held,
		roundi(w.clock.ahead),desk.sent.size(),desk.closed.size(),desk.gm.kept_out.size(),desk.gm.lurking.size(),w.hidden.size(),w.notices.size(),w.gaol.held.size(),thorn.fight.player.health if thorn else null]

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
	var state := {"unhurt":false,"unseen":false,"cloak":false,"sky":"","hours":0,"gaol":[],"hosts":[]}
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
	check(mara.book.body==mara.book.MASTER and desk.told(11,Protocol.S_GM).back().cloak,"the cloak")
	ask("Mara","cloak")
	check(mara.book.body not in mara.book.VEILED and not desk.told(11,Protocol.S_GM).back().cloak,"and out of it")

# Nobody hides behind somebody whom nothing can hurt: what would bite turns to the next.
func shield():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var s = beast("holt_hound",at("Mara")+Vector2(2,0))
	thorn.fight.motion.point = at("Mara")+Vector2(5,0)
	w.people.Wren.fight.motion.point = at("Mara")+Vector2(0,300)
	s.point = at("Mara")+Vector2(1.5,0)
	w.step()
	check(s.quarry=="Mara","a hound goes for the nearest (%s)" % s.quarry)
	s.alert = true
	ask("Mara","unhurt","on")
	w.step()
	check(s.quarry=="Thorn" and s.alert,"and leaves her at once when nothing can hurt her (%s)" % s.quarry)
	s.point = at("Mara")+Vector2(1,0)
	check(at("Mara").distance_to(s.point)<=s.definition.reach,"within its reach")
	for i in 20:
		mara.fight.blow(s,false,"Mara",w.tick)
		s.health = s.definition.health
	mara.fight.provoke(s,"Mara")
	check(s.quarry=="Thorn","whatever she does to it")
	# Nor by a challenge, nor by an arrow into one that is after nobody yet.
	mara.fight.player.taunt = 20.0
	for i in 2:
		w.step()
	check(s.quarry=="Thorn","nor whatever she calls out to it (%s)" % s.quarry)
	mara.fight.player.taunt = 0.0
	s.quarry = ""
	mara.fight.provoke(s,"Mara")
	check(s.quarry=="","nor does it wake to her")
	thorn.fight.motion.point = at("Mara")+Vector2(0,-300)
	for i in 30:
		w.step()
	check(s.quarry=="" and not s.asleep and not s.alert,"with nobody else there it goes home, and doesn't stop dead (%s)" % s.quarry)
	s = beast("holt_hound",at("Mara")+Vector2(1.5,0))
	ask("Mara","unhurt","off")
	w.step()
	check(s.quarry=="Mara","and can be hurt again, she is as good as anybody")
	w.tick += Gm.AFTER
	desk.gm.step()
	s.health = 0
	s.quarry = ""
	mara.fight.player.health = mara.fight.player.vitality

# ------------------------------------------------------------ somebody, or everybody near, to a place on the list

const MORE := ["Ivy","Oak","Rue","Una","Pell"]
func send_off():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var wren = w.people.Wren
	var fort: Array = w.landmark("0:3")
	var font: Array = w.landmark("3:0")
	for who in ["Mara","Thorn","Wren"]:
		ask("Mara","up",who)
	mara.fight.motion.point = font[1]
	w.step()
	rested()
	desk.log.clear()
	w.notices.clear()
	var stays: Vector2 = at("Mara")
	ask("Mara","send","0:3 thorn")
	check(at("Thorn").distance_to(fort[1])<4 and at("Mara")==stays and at("Wren").distance_to(fort[1])>50,"Thorn is there, and only Thorn")
	check(heard("Thorn")==["Mara, a game master, has sent you here: %s." % fort[0]] and events("Mara").back()==fort[0]+" · Thorn" and wrote("GM Mara (a-mara) · sends Thorn to "+fort[0]),"who is told, and it is written down: %s" % [desk.log])
	ask("Mara","send","3:0 Thorn")
	check(at("Thorn").distance_to(fort[1])<4 and events("Mara").back()==Gm.LINES.wait % "Thorn","not on at once")
	# Everybody near: not who is far off, on another floor, somebody's dream, or herself.
	for who in MORE:
		check(w.join(who,w.people.size()+40,"")=="",who+" comes")
		w.people[who].fight.motion.point = stays+Vector2.from_angle(w.people.size())*3
	thorn.fight.motion.point = stays+Vector2(0,-Protocol.NEAR-3)
	wren.fight.motion.point = stays+Vector2(0,4)
	w.people.Una.fight.motion.storey = 1
	w.people.Pell.fight.player.health = 0
	w.people.Pell.last_health = 0.0
	var dreamt: int = w.people.Rue.peer
	w.people.Rue.peer = 0
	rested()
	w.people.Oak.went = w.tick
	w.notices.clear()
	desk.log.clear()
	ask("Mara","send","0:3 *")
	check(["Ivy","Wren"].all(func(who): return at(who).distance_to(fort[1])<9) and at("Ivy").distance_to(at("Wren"))>=Motion.BODY-.01,"who is near is there, side by side")
	check(["Mara","Thorn","Oak","Rue","Una","Pell"].all(func(who): return at(who).distance_to(fort[1])>50),"and nobody else")
	check(events("Mara").slice(-3)==[fort[0]+" · Wren, Ivy",Gm.LINES.stay % "Pell",Gm.LINES.wait % "Oak"],"she is told who, and who not: %s" % [events("Mara").slice(-3)])
	check(w.notices.size()==2 and heard("Ivy")==heard("Wren") and wrote("sends Wren, Ivy to "+fort[0]),"and so are they, and the log")
	# Where there is nobody, and nowhere.
	w.people.Rue.peer = dreamt
	for who in MORE+["Wren"]:
		w.people[who].fight.motion.point = stays+Vector2(0,200)
	var before := signs()
	ask("Mara","send","0:3 *")
	check(signs()==before and events("Mara").back()==Gm.LINES.alone,"nobody near")
	for who in ["","Nemo","Mara~Thorn"]:
		ask("Mara","send","0:3 "+who)
		check(signs()==before and "not in the world" in events("Mara").back(),"nobody called “%s”" % who)
	ask("Mara","send","0:3 Mara")
	check(signs()==before and events("Mara").back()==Gm.LINES.self,"she goes by her own list")
	rested()
	var strikes: int = session("Mara").strikes
	var nowhere := ["","Thorn","* *","0:99 Thorn","99:0 *","2:1 Thorn","1438,3934 Thorn","3:0:0 *"," Thorn"]
	for text in nowhere:
		ask("Mara","send",text)
	check(signs()==before and session("Mara").strikes==strikes+nowhere.size(),"only to a place on the list")
	session("Mara").strikes = 0
	mara.fight.player.health = 0
	before = signs()
	ask("Mara","send","0:3 Thorn")
	check(signs()==before and events("Mara").back()==Gm.LINES.down,"nor while she is down")
	ask("Mara","up","Mara")
	for who in MORE:
		w.leave(who)
		w.people.erase(who)
	w.step()

# ------------------------------------------------------------ into the gaol (server/gaol.gd)

func gaoled():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var stays: Vector2 = at("Mara")
	var was := stays+Vector2(6,0)
	thorn.fight.motion.point = was
	rested()
	w.step()
	desk.log.clear()
	w.notices.clear()
	desk.sent.clear()
	ask("Mara","jail","120 thorn")
	check(Gaol.behind(thorn.fight.motion) and at("Mara")==stays and wrote("GM Mara (a-mara) · puts Thorn behind bars in the gaol for 2 hours"),"Thorn is behind the bars, and only Thorn: %s" % [desk.log])
	check(heard("Thorn")==["Mara, a game master, has put you behind bars in the gaol at Fort Rostock for 2 hours."] and events("Mara").back()=="Thorn is behind bars in the gaol for 2 hours.","and both are told: %s" % [w.notices])
	desk.log.clear()
	w.notices.clear()
	ask("Mara","solitary","120 thorn")
	check(at("Thorn").is_equal_approx(Gaol.place(0)) and at("Mara")==stays,"Thorn is in a cell, and only Thorn")
	check(heard("Thorn")==["Mara, a game master, has put you in solitary in the gaol at Fort Rostock for 2 hours."] and events("Mara").back()==Gm.LINES.jailed % ["Thorn",Gaol.WORDS.alone,"2 hours"],"who is told by whom and how long: %s" % [w.notices])
	check(desk.log==["GM Mara (a-mara) · puts Thorn in solitary in the gaol for 2 hours"],"it is written down: %s" % [desk.log])
	check(desk.told(11,Protocol.S_GM).back().gaol==["Thorn"] and desk.told(12,Protocol.S_GM).is_empty(),"her list says who is in there, and nobody else's")
	check("by Mara" in Admin.run(desk,vault,"jailed"),"and the host's as well: "+Admin.run(desk,vault,"jailed"))
	# No other of her powers takes them out by mistake.
	for pair in [["fetch","Thorn"],["free","Thorn"]]:
		rested()
		ask("Mara",pair[0],pair[1])
		check(at("Thorn").is_equal_approx(Gaol.place(0)) and events("Mara").back()==Gm.LINES.shut % "Thorn",pair[0]+" leaves them in there")
	rested()
	ask("Mara","send","0:3 Thorn")
	check(at("Thorn").is_equal_approx(Gaol.place(0)) and events("Mara").back()==Gm.LINES.kept % "Thorn","and so does a place on the list")
	# She looks in on them, for as long as she likes, and goes again.
	rested()
	ask("Mara","go","Thorn")
	for i in 150:
		w.step()
	check(Gaol.cell_at(mara.fight.motion)==0 and not heard("Mara").any(func(l): return "gaol" in l),"she visits, and nobody throws her out")
	rested()
	w.action(mara,mara.request+1,"goto","0:3","")
	check(Gaol.cell_at(mara.fight.motion)<0,"and leaves by her own list")
	mara.fight.motion.point = stays
	# Out again.
	w.notices.clear()
	ask("Mara","release","Thorn")
	check(at("Thorn").distance_to(was)<1 and heard("Thorn")==[Gaol.WORDS.out] and wrote("GM Mara (a-mara) · lets Thorn out of the gaol"),"out, and back where they were")
	check(desk.told(11,Protocol.S_GM).back().gaol.is_empty(),"and off her list")
	ask("Mara","release","Thorn")
	check(events("Mara").back()==Gm.LINES.at_large % "Thorn","once")
	# When the time is over her list knows without her asking.
	ask("Mara","solitary","30 Thorn")
	desk.gm.step()
	w.gaol.ahead = 1801
	for i in 61:
		w.step()
	desk.gm.step()
	check(at("Thorn").distance_to(was)<1 and desk.told(11,Protocol.S_GM).back().gaol.is_empty(),"nor when it is over")
	w.gaol.ahead = 0
	# Who is down goes in once they are up, and she is told that.
	thorn.fight.player.health = 0
	ask("Mara","jail","30 Thorn")
	check(events("Mara").back()==Gm.LINES.jailed_down % ["Thorn",Gaol.WORDS.bars,"30 minutes"] and not Gaol.behind(thorn.fight.motion),"not while they are down: "+str(events("Mara").back()))
	ask("Mara","up","Thorn")
	for i in 61:
		w.step()
	check(Gaol.behind(thorn.fight.motion),"and then they do")
	ask("Mara","release","Thorn")
	check(at("Thorn").distance_to(was)<1,"and out")
	# What the host decided is the host's: no shorter, no longer, no other cell, and not out.
	Admin.run(desk,vault,"solitary Thorn 30d worse")
	var until: float = w.gaol.held[session("Thorn").account.id].until
	desk.log.clear()
	w.notices.clear()
	for pair in [["jail","30 Thorn"],["solitary","1440 Thorn"],["release","Thorn"]]:
		ask("Mara",pair[0],pair[1])
		check(events("Mara").back()==Gm.LINES.hosts % "Thorn","%s: %s" % [pair[0],events("Mara").back()])
	check(w.gaol.held[session("Thorn").account.id].until==until and Gaol.cell_at(thorn.fight.motion)==0 and desk.log.is_empty() and w.notices.is_empty(),"and Thorn stays as the host said")
	desk.gm.step()
	check(desk.told(11,Protocol.S_GM).back().hosts==["Thorn"] and desk.told(11,Protocol.S_GM).back().gaol==["Thorn"],"and her list knows whose it is")
	Admin.run(desk,vault,"free Thorn")
	desk.gm.step()
	check(desk.told(11,Protocol.S_GM).back().hosts.is_empty() and at("Thorn").distance_to(was)<1,"until the host lets them out")
	# Not herself, not another one, and nobody who isn't there.
	Admin.run(desk,vault,"gm a-wren")
	desk.log.clear()
	w.notices.clear()
	var before := [w.gaol.held.size(),at("Mara"),at("Wren")]
	for pair in [["Mara",Gm.LINES.self],["Wren",Gm.LINES.peer % "Wren"],["Nemo",Gm.LINES.absent % "Nemo"],["",Gm.LINES.absent % "Nobody"]]:
		for verb in ["jail","solitary"]:
			ask("Mara",verb,"30 "+pair[0])
			check(events("Mara").back()==pair[1],"not “%s”: %s" % [pair[0],events("Mara").back()])
	check(before==[w.gaol.held.size(),at("Mara"),at("Wren")] and desk.log.is_empty(),"and nothing comes of it")
	# A game master the host has put there has no way out of their own, seen or unseen.
	check("in the gaol" in Admin.run(desk,vault,"solitary Wren 30 quarrelling"),"the host can")
	rested()
	for pair in [["release","Wren"],["go","Mara"],["free","Wren"],["send","0:3 Wren"],["unseen","on"]]:
		ask("Wren",pair[0],pair[1])
		rested()
	w.action(w.people.Wren,w.people.Wren.request+1,"goto","0:3","")
	w.people.Wren.fight.motion.point = stays+Vector2(0,5)
	for i in 61:
		w.step()
	check(Gaol.cell_at(w.people.Wren.fight.motion)==0,"and they stay, unseen too")
	ask("Wren","unseen","off")
	ask("Mara","release","Wren")
	check(Gaol.cell_at(w.people.Wren.fight.motion)==0,"nor does another one let them out")
	Admin.run(desk,vault,"free Wren")
	check(Gaol.cell_at(w.people.Wren.fight.motion)<0,"only the host")
	Admin.run(desk,vault,"gm a-wren off")
	w.people.Wren.book.spared = false
	w.people.Wren.spared_until = 0
	rested()
	w.step()
	w.notices.clear()
	desk.log.clear()

# ------------------------------------------------------------ unseen

# Whom this one is told of, as the doors would put it together: by number.
func told_of(who: String) -> Array:
	var out := []
	for square in w.board().squares.values():
		for sign_ in square.people:
			out.append(sign_[0])
	var once = w.look()
	for name_ in w.snapshot(w.people[who],once)[1]:
		out.append(name_)
	return out

func roster(who: String) -> Array:
	desk.sent.clear()
	desk.send_roster(session(who))
	return desk.told(session(who).peer,Protocol.S_ROSTER)[0].names

# Her own row in the picture, the short way and the long (tests/picture.gd).
func own_eyes(g) -> bool:
	if g.look!=Picture.look_of(g):
		return false
	var long := StreamPeerBuffer.new()
	Protocol.put_row(long,w.row_of(g.who),w.habitat.actors)
	return Picture.own_row(w,g)==long.data_array

var acts := 100
func act(who: String,verb: String,id:="",text:="") -> Array:
	acts += 1
	desk.sent.clear()
	w.people[who].speech = -1000
	desk.act(session(who),w.people[who],acts,verb,id,text)
	return desk.sent.duplicate()

func unseen():
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	ask("Mara","up","Mara")
	var open: Vector2 = w.landmark("0:3")[1]
	rested()
	mara.fight.motion.point = open
	thorn.fight.motion.point = open+Vector2(.6,0)
	w.people.Wren.fight.motion.point = open+Vector2(0,5)
	for i in 3:
		w.step()
	w.sharing.share("Mara","Thorn")
	w.tick += 60
	w.sharing.share("Thorn","Mara")
	w.picture(thorn,w.board())
	w.introductions(thorn)
	check(mara.number in told_of("Thorn") and "Mara" in told_of("Thorn") and "Mara" in roster("Thorn") and w.bodies(thorn).size()==1,"before, she is there for everybody")
	desk.came.clear()
	desk.went.clear()
	w.notices.clear()
	ask("Mara","unseen","on")
	for i in 3:
		w.step()
	check(w.hidden.has("Mara") and wrote("GM Mara (a-mara) · goes unseen") and desk.told(11,Protocol.S_GM).back().unseen and desk.told(11,Protocol.S_GM).back().unhurt,"she goes unseen, and nothing can hurt her meanwhile")
	check(not mara.number in told_of("Thorn") and not "Mara" in told_of("Thorn"),"nobody is told of her")
	check(w.board().gone.has(mara.number&0xFFFF) and "Mara" in told_of("Mara"),"she is gone from where she stood, but not for herself")
	check(roster("Thorn")==["Thorn","Wren"] and "Mara" in roster("Mara") and desk.went.has("Mara") and not desk.came.has("Mara"),"nor is she on any list")
	check(heard("Thorn")==[w.sharing.MARK+"Mara has left the world. Their share ends."],"what she shared ends as if she had signed out: %s" % [heard("Thorn")])
	check("is not in the world" in w.sharing.share("Wren","Mara") and "while they are away" in w.sharing.sense("Thorn","Mara"),"nobody can share with her or sense her")
	check(w.context(thorn).company==1 and not w.lucids.awake("Mara",""),"she is no company, and might as well be asleep")
	# Nobody runs into her.
	check(w.bodies(thorn).is_empty() and w.neighbors(thorn).size()==1 and w.bodies(mara).is_empty(),"she stands in nobody's way, nor they in hers")
	w.people.Wren.fight.motion.point = open+Vector2(0,40)
	w.step()
	act("Thorn","pull")
	check(events("Thorn").back()=="Stand close, then try again." and at("Mara").distance_to(open)<.01,"and nobody swaps places with her")
	w.people.Wren.fight.motion.point = open+Vector2(0,5)
	# What is said near her she hears. What she says nobody does.
	var line: Array = act("Thorn","say","","Is she gone?")
	check([11,Protocol.S_HEAR,["Thorn","Is she gone?"]] in line,"she hears what is said: %s" % [line])
	check(act("Mara","say","","Boo.").is_empty() and events("Mara").back()==Gm.LINES.mute,"nobody hears her")
	# Nothing she does touches anything.
	w.drops[9000] = {"point":at("Mara"),"items":["pelt"],"until":w.tick+9999}
	var record: Array = mara.book.as_they_stand().get("items",[]).duplicate() if mara.book.as_they_stand().get("items") is Array else []
	for what in [["gather",""],["pull",""],["rest",""],["mend","on"],["tool","on"],["drop","one"],["light","on"],["work","on"],["meet","Orris"],["reach","on"]]:
		act("Mara",what[0],what[1],what[1])
		check(events("Mara").back()=="You are unseen, and can only look.","not “%s”" % what[0])
	check(w.drops.has(9000) and w.drops[9000].items==["pelt"],"what lies there goes on lying there")
	w.drops.erase(9000)
	# She walks, through them if need be, and leaves no trace in the snow.
	w.weather.trails._last.clear()
	w.weather.bare = false
	var s = beast("holt_hound",at("Mara")+Vector2(2.2,0))
	var whole: int = s.health
	var health: float = mara.fight.player.health
	for i in 40:
		w.steer(mara,mara.sequence+1,Vector2.RIGHT,true,[true,1.0,i],true)
		s.point = at("Mara")+Vector2(1,0)
		w.step()
	check(at("Mara").distance_to(open)>2 and at("Mara").x>at("Thorn").x,"she walks, and through Thorn (%s)" % at("Mara").distance_to(open))
	check(not w.weather.trails._last.has("Mara") and w.weather.trails._last.has("Thorn"),"no footprints")
	w.weather.bare = true
	check(s.health==whole and mara.fight.player.health>=health and mara.fight.engaged==null and s.quarry!="Mara" and not mara.fight.archery.aiming,"she neither strikes nor shoots, and nothing goes for her")
	s.health = 0
	ask("Mara","unhurt","off")
	check(mara.fight.invincible and events("Mara").back()==Gm.LINES.first,"nothing can hurt her as long as it lasts")
	# The buttons go on working for her, and for whoever it is about.
	rested()
	ask("Mara","go","Wren")
	check(at("Mara").distance_to(at("Wren"))<4 and w.hidden.has("Mara"),"she goes to somebody and nobody notices")
	ask("Mara","up","Thorn")
	check(events("Mara").back()==Gm.LINES.stands % "Thorn","she can help")
	check("unseen" in Admin.run(desk,vault,"who").split("Mara")[1].get_slice("\n",0),"the host sees it in the console")
	# Signed out she is gone without a word, and comes back as she was.
	desk.came.clear()
	desk.went.clear()
	w.notices.clear()
	var account: Dictionary = session("Mara").account
	var s_ = session("Mara")
	desk.release(s_)
	check(not w.people.has("Mara") and w.hidden.is_empty() and desk.went.is_empty() and w.notices.is_empty(),"she signs out, and nobody hears of it")
	# What come() gave her doesn't add up, and such a record is not taken back. So it is a
	# new one, and come() gives it her again.
	for copy in [".json",".json.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(vault.characters_dir()+"Mara"+copy))
	var back: String = w.join("Mara",11,"",true)
	check(desk.gm.lurks(account) and back=="","and in again %s" % back)
	mara = w.people.Mara
	outfit(mara,account)
	s_.who = "Mara"
	desk.by_character.Mara = 11
	desk.gm.arrive(s_,mara)
	desk.gm.tell(s_)
	for i in 3:
		w.step()
	check(w.hidden.has("Mara") and mara.fight.invincible and not mara.number in told_of("Thorn") and wrote("arrives unseen") and w.notices.is_empty(),"as unseen as before")
	# What nobody else is told, her own screen still is: what she looks like.
	w.board()
	check(own_eyes(mara),"she sees herself as she is, though nobody looks")
	ask("Mara","cloak")
	mara.changed = true
	w.board()
	check(mara.book.body==mara.book.MASTER and own_eyes(mara),"and in the cloak once she puts it on")
	ask("Mara","cloak")
	mara.changed = true
	w.board()
	# And there she is.
	mara.fight.motion.point = at("Thorn")
	w.picture(thorn,w.board())
	w.introductions(thorn)
	ask("Mara","unseen","off")
	for i in 3:
		w.step()
	check(w.hidden.is_empty() and mara.peer==11 and wrote("can be seen again") and not desk.told(11,Protocol.S_GM).back().unseen,"she can be seen again")
	check(mara.number in told_of("Thorn") and "Mara" in roster("Thorn") and desk.came.has("Mara") and not desk.went.has("Mara"),"by everybody")
	check(at("Mara").distance_to(at("Thorn"))>=Motion.BODY-.01,"beside Thorn and not inside them")
	w.picture(thorn,w.board())
	var cards: Array = w.introductions(thorn)
	check(cards.any(func(b): return "Mara" in b.get_string_from_ascii() or b.hex_encode().contains("Mara".to_ascii_buffer().hex_encode())),"who are told anew who she is")
	check(not desk.gm.lurks(account) and mara.fight.invincible,"and next time she comes like anybody")
	ask("Mara","unhurt","off")
	w.tick += Gm.AFTER
	desk.gm.step()
	# Not while she is down, for then she is a light, or lies there.
	mara.fight.player.health = 0
	ask("Mara","unseen","on")
	check(w.hidden.is_empty() and events("Mara").back()==Gm.LINES.down,"not from the ground")
	ask("Mara","up","Mara")
	w.step()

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
	var all := [["gm"],["gm","unhurt"],["gm","unhurt","on","more"],["gm",1.0,"on"],["gm","unhurt",true],["gm",null,null],["gm",["up"],{"a":1}],["gm","stop",""],["gm","invite",""],["gm","gm","a-wren"],["gm","","" ],["gm","jail",""],["gm","jail","Thorn"],["gm","jail","31 Wren"],["gm","jail","43200 Wren"],["gm","jail","30.0 Wren"],["gm","jail","-30 Wren"]]
	for msg in all:
		desk.handle(session("Mara"),msg)
	check(signs()==before and session("Mara").strikes==strikes+all.size(),"nothing but what is on the list")

# ------------------------------------------------------------ no longer

func over():
	ask("Mara","unseen","on")
	check(w.hidden.has("Mara"),"unseen")
	ask("Mara","cloak")
	w.notices.clear()
	check("no longer" in Admin.run(desk,vault,"gm a-mara off"),"the console ends it")
	var mara = w.people.Mara
	check(not mara.fight.invincible and not mara.fight.unheeded and w.hidden.is_empty() and mara.peer==11 and mara.book.body not in mara.book.VEILED and not mara.gm,"and everything of it with it")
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
