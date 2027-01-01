# The gaol at Fort Rostock (0.112): that the house stands where the server thinks it does, who
# can walk where in it, who keeps it, and that only the host puts anybody in a shut cell
# (server/gaol.gd, server/admin.gd) and nothing but the host or the clock lets them out.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/gaol.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Gaol = preload("res://server/gaol.gd")
const Vault = preload("res://server/vault.gd")
const Host = preload("res://server/host.gd")
const Admin = preload("res://server/admin.gd")
const Residents = preload("res://residents.gd")
const House = preload("res://world/pieces/gaol.gd")
const TILE := Vector2i(28,21)
const SPAN := 192.0
const FINE := .125
const YARD := Vector2(5512,4162)

var failures := 0
var w
var feet
var seq := {}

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
	feet = Motion.new()
	feet.index_map()
	for part in ["standing","walking","keepers","lengths","sent","barred","sealed","company","leaving","nowhere","kept","orders","stopped"]:
		var began := Time.get_ticks_msec()
		w = World.new(Motion.new(),"user://gaol-"+part)
		w.habitat.only([])
		seq.clear()
		call(part)
		print("%-10s %.1f s" % [part,(Time.get_ticks_msec()-began)/1000.0])
	print("Gaol failures ",failures)
	quit(1 if failures else 0)

func come(who: String,at: Vector2,owner:=""):
	check(w.join(who,w.people.size()+2)=="",who+" comes")
	var g = w.people[who]
	g.book.owner = owner if owner else "account of "+who
	g.fight.motion.point = g.fight.motion.resume(at)
	return g

func seconds(n: float):
	for i in int(n*60):
		w.step()

func said(who: String,what: String) -> bool:
	return w.notices.any(func(n): return n[0]==who and what in n[1])

func here(g) -> int:
	return Gaol.cell_at(g.fight.motion)

# ------------------------------------------------------------ the house

# The server's own numbers against the scene it was built from and the tile it stands on.
func standing():
	check(House.HALF==Gaol.HALF and House.SHUT==Gaol.WALLS and House.BACK==Gaol.BACK and House.CELLS==Gaol.CELLS and House.BARS==Gaol.BARS,"the server and the house agree about the cells")
	check(House.cells()>=3,"several shut cells")
	var tile: Node = load("res://world/tiles/%d_%d.tscn" % [TILE.x,TILE.y]).instantiate()
	var found := tile.find_children("RostockGaol","",true,false)
	check(found.size()==1,"one gaol in the fort")
	var at: Transform3D = found[0].transform
	var east := Vector2(TILE)*SPAN
	check(Vector2(east.x+at.origin.x,east.y-at.origin.z).distance_to(Gaol.AT)<.01 and at.basis.is_equal_approx(Basis.IDENTITY),"and it stands where the server thinks, square to the world: %s" % at)
	tile.free()
	for i in Gaol.WALLS.size()-1:
		check(Gaol.place(i).is_equal_approx(Vector2(Gaol.AT.x,Gaol.AT.y)+House.cell(i)*Vector2(1,-1)),"cell %d is where it is drawn" % i)
		for k in Gaol.PLACES.size():
			feet.point = Gaol.place(i,k)
			feet.storey = 0
			check(feet.clear_spot(feet.point) and here_of(feet.point)==i,"there is room to stand at place %d of cell %d" % [k,i])
			for other in k:
				check(feet.point.distance_to(Gaol.place(i,other))>=feet.BODY,"and nobody stands on anybody")
	for i in Gaol.CELLS.size()-1:
		for k in Gaol.BUNKS.size():
			feet.point = Gaol.place(i,k,true)
			feet.storey = 0
			var p := Gaol.inside(feet.point)
			check(feet.clear_spot(feet.point) and Gaol.behind(feet) and p.x>House.CELLS[i] and p.x<House.CELLS[i+1] and p.y<House.FRONT,"there is room to stand at place %d of open cell %d" % [k,i])
			for other in k:
				check(feet.point.distance_to(Gaol.place(i,other,true))>=feet.BODY,"and nobody stands on anybody there")
	feet.point = Gaol.place(0)
	check(feet.map.height(Gaol.AT)>0 and absf(feet.map.height(Gaol.AT+Vector2(9,4))-feet.map.height(Gaol.AT-Vector2(9,4)))<.05,"on level ground")

func here_of(p: Vector2) -> int:
	feet.point = p
	feet.storey = 0
	return Gaol.cell_at(feet)

# Everywhere one can get to on foot from a place, within a few metres of the house.
func flood(from: Vector2) -> Dictionary:
	var seen := {}
	var start := Vector2i((from/FINE).round())
	var todo := [start]
	seen[start] = true
	while todo:
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var q: Vector2i = c+d
			var p := Vector2(q)*FINE
			if seen.has(q) or absf(p.x-Gaol.AT.x)>24 or absf(p.y-Gaol.AT.y)>13 or not feet.clear_spot(p,0):
				continue
			seen[q] = true
			todo.append(q)
	return seen

func walking():
	var out := flood(YARD)
	var reached := func(x: float,z: float) -> bool: return out.has(Vector2i((Vector2(Gaol.AT.x+x,Gaol.AT.y-z)/FINE).round()))
	check(reached.call(6.5,.35),"in at the front door")
	check(reached.call(-4.0,.4),"through the gate in the bars")
	check(reached.call(5.5,-1.0) and reached.call(5.5,-3.4),"up to the gaoler's table, and round behind it")
	# Several travellers in the open cells, with a body's room between them.
	var open := []
	for i in House.CELLS.size()-1:
		var stood := []
		for c in out:
			var p := Gaol.inside(Vector2(c)*FINE)
			if p.x>House.CELLS[i]+.3 and p.x<House.CELLS[i+1]-.3 and p.y<House.FRONT-.3 and p.y>-House.HALF.y and stood.all(func(q): return q.distance_to(p)>=feet.BODY+.1):
				stood.append(p)
		check(stood.size()>=3,"at least three can stand in open cell %d (%d)" % [i,stood.size()])
		open.append(stood.size())
	print("           room in the open cells: %s" % [open])
	# And none of it leads into a shut one, or out of it.
	check(not out.keys().any(func(c): return here_of(Vector2(c)*FINE)>=0),"nobody walks into a shut cell")
	for i in Gaol.WALLS.size()-1:
		var shut := flood(Gaol.place(i))
		check(shut.size()>40 and shut.keys().all(func(c): return here_of(Vector2(c)*FINE)==i),"nor out of cell %d (%d squares)" % [i,shut.size()])
	check(Residents.PEOPLE.size()>0 and feet.map.tile_keys.size()>0,"the map is there")

func keepers():
	for id in ["gaoler","gaolbars","gaolward"]:
		check(Residents.PEOPLE.has(id),id+" is somebody")
		feet.point = Residents.PEOPLE[id].home
		feet.storey = 0
		check(Gaol.in_house(feet) and Gaol.cell_at(feet)<0,id+" keeps the gaol from inside it, and on the right side of the doors")
	var x := func(id: String) -> float: return Gaol.inside(Residents.PEOPLE[id].home).x
	check(x.call("gaoler")>House.BARS and x.call("gaolbars")>House.BARS and x.call("gaolward")<House.BARS,"two before the bars and one behind them")
	check(["gaolbars","gaolward"].all(func(id): return Residents.PEOPLE[id].get("kit","")!=""),"the guards are armed")
	# Whoever has nobody else to talk to has the warder, at least from the nearer cells.
	check(range(Gaol.WALLS.size()-1).filter(func(i): return Residents.within(Gaol.place(i)+Vector2(0,1.0),"gaolward")).size()>=2,"the warder can be spoken to through the hatch")

# ------------------------------------------------------------ the sentence

func lengths():
	check(Gaol.minutes_of("45")==45 and Gaol.minutes_of("45m")==45 and Gaol.minutes_of("2h")==120 and Gaol.minutes_of("1.5H")==90 and Gaol.minutes_of("3d")==4320,"how long is said")
	for bad in ["","h","-3","0","shouting","2x","1e999d","nan","inf","--"]:
		check(Gaol.minutes_of(bad)==0,"“%s” is no length of time" % bad)
	check(Gaol.lasting(20)=="1 minute" and Gaol.lasting(1800)=="30 minutes" and Gaol.lasting(7200)=="2 hours" and Gaol.lasting(3*86400)=="3 days","and how it is told")

func sent():
	var g = come("Mara",YARD)
	var other = come("Thorn",YARD+Vector2(3,0))
	var was: Vector2 = g.fight.motion.point
	check(w.gaol.jail(g.book.owner,"Mara",30,"shouting")==0,"the first cell")
	check(here(g)==0 and g.fight.motion.point.is_equal_approx(Gaol.place(0)),"at once, and into the cell")
	check(said("Mara","30 minutes: shouting"),"and is told how long and why: %s" % [w.notices])
	check(here(other)<0 and not said("Thorn","gaol"),"and nobody else")
	# What might get them out.
	w.teleports = true
	w.action(g,g.request+1,"goto","0:3","")
	check(here(g)==0,"no landmark takes them out")
	w.action(other,other.request+1,"goto","0:3","")
	check(other.fight.motion.point.distance_to(YARD)>3 or other.went==w.tick,"though it takes the others")
	g.fight.player.health = 0
	seconds(1.2)
	w.action(g,g.request+1,"return","","")
	check(g.fight.player.health>0,"whoever falls in there gets up again")
	seconds(1.2)
	check(here(g)==0,"and wakes in the cell")
	# Somebody by the door cannot change places with them.
	other.fight.motion.point = Gaol.place(0)+Vector2(0,1.0)+Vector2(0,.95)
	g.fight.motion.point = Gaol.place(0)+Vector2(0,.9)
	w.action(other,other.request+1,"swap","","")
	w.pull(other)
	w.pull(g)
	check(here(g)==0 and here(other)<0,"nor change places through the door")
	# Voices.
	other.fight.motion.point = YARD
	check(w.gaol.muffled(g,other),"the yard doesn't hear them")
	other.fight.motion.point = Gaol.AT
	check(not w.gaol.muffled(g,other) and not w.gaol.muffled(other,g),"but whoever is in the gaol does, and they hear everybody")
	# And then it is over.
	w.notices.clear()
	w.gaol.ahead = 10*60
	seconds(1.2)
	check(said("Mara","20 minutes to go") and here(g)==0,"how long it still is, now and then")
	w.notices.clear()
	seconds(2)
	check(not said("Mara","to go"),"and not all the time")
	w.gaol.ahead = 30*60+1
	seconds(1.2)
	check(here(g)<0 and g.fight.motion.point.distance_to(was)<1.0,"out when it is over, back where they were")
	check(said("Mara","is over") and w.gaol.back.is_empty() and w.gaol.held.is_empty(),"and it is told, and forgotten")

# Behind the bars: about in the open cells, and no further.
func barred():
	var g = come("Mara",YARD)
	var guest = come("Thorn",Gaol.place(0,0,true))
	var was: Vector2 = g.fight.motion.point
	w.gaol.jail(g.book.owner,"Mara",30,"","",true)
	var m = g.fight.motion
	check(Gaol.behind(m) and here(g)<0 and m.point.distance_to(guest.fight.motion.point)>=m.BODY-.01,"in an open cell, beside whoever sits there: %s" % m.point)
	check(said("Mara","put you behind bars in the gaol at Fort Rostock for 30 minutes"),"and is told so: %s" % [w.notices])
	w.notices.clear()
	# The passage, and each of the other cells.
	for p in [Vector2(-4.0,.4),Gaol.inside(Gaol.place(2,0,true)),Vector2(2.9,.35)]:
		m.point = Vector2(Gaol.AT.x+p.x,Gaol.AT.y-p.y)
		var at: Vector2 = m.point
		seconds(1.2)
		check(m.point.distance_to(at)<.3 and w.notices.is_empty(),"free to be at %s" % p)
	# Out at the gate, and back again, and told once in a while.
	for i in 3:
		m.point = Vector2(Gaol.AT.x+4.5,Gaol.AT.y-.35)
		seconds(1.2)
		check(Gaol.behind(m),"not past the gate")
	check(w.notices.filter(func(n): return n[0]=="Mara" and "Not past the bars" in n[1]).size()==1,"and is told why, once: %s" % [w.notices])
	# On foot, as far as a second's head start takes them.
	m.point = Vector2(Gaol.AT.x+2.6,Gaol.AT.y-.35)
	var far := -INF
	for t in 240:
		seq["Mara"] = seq.get("Mara",0)+1
		w.steer(g,seq["Mara"],Vector2.RIGHT,true)
		w.step()
		far = maxf(far,Gaol.inside(m.point).x)
	check(far<Gaol.HALF.x and far>Gaol.BARS,"never as far as the front door (%.1f m)" % far)
	# No other way.
	w.teleports = true
	w.action(g,g.request+1,"goto","0:3","")
	seconds(1.2)
	check(Gaol.behind(m),"no landmark takes them out")
	g.fight.player.health = 0
	seconds(1.2)
	w.action(g,g.request+1,"return","","")
	check(not Gaol.behind(m),"a fall takes them to a font")
	seconds(1.2)
	check(Gaol.behind(m),"and from there they are fetched")
	# Voices: theirs stay in the house, and a visitor's don't.
	var yard = come("Wren",YARD+Vector2(4,0))
	check(w.gaol.muffled(g,yard) and not w.gaol.muffled(guest,yard) and not w.gaol.muffled(g,guest),"nobody in the yard has to listen to them")
	# From one kind to the other, and back.
	w.gaol.jail(g.book.owner,"Mara",30)
	check(here(g)>=0 and said("Mara","in solitary in the gaol"),"into solitary")
	w.gaol.jail(g.book.owner,"Mara",30,"","",true)
	check(here(g)<0 and Gaol.behind(m),"and out of it, to behind the bars")
	# Kept like the other.
	var again := Gaol.new(w)
	again.restore(JSON.parse_string(JSON.stringify(w.gaol.record())))
	check(again.held[g.book.owner].barred,"which kind it is survives the server")
	again.restore({"held":{"old":{"who":"Old","why":"","from":1e9,"until":1e9+60,"cell":1}},"back":{}})
	check(again.held.old.barred==false,"and one that doesn't say is solitary")
	w.gaol.ahead = 1801
	seconds(1.2)
	check(m.point.distance_to(was)<1 and said("Mara","is over") and w.gaol.back.is_empty(),"and when it is over they are back where they were")
	seconds(1.2)
	check(Gaol.behind(guest.fight.motion) and not said("Thorn","gaol"),"a visitor is left alone all the while")
	# Who already sits there of their own accord is kept like the rest, and told when it is over.
	for how in ["clock","host"]:
		w.gaol.ahead = 0
		var sat: Vector2 = guest.fight.motion.point
		w.gaol.jail(guest.book.owner,"Thorn",30,"","",true)
		check(guest.fight.motion.point.distance_to(sat)<.01,"left where they sit")
		w.notices.clear()
		guest.fight.motion.point = YARD+Vector2(-3,0)
		seconds(1.2)
		check(Gaol.behind(guest.fight.motion) and said("Thorn","Not past the bars yet"),"put back from the yard too, and told why: %s" % [w.notices])
		w.notices.clear()
		if how=="clock":
			w.gaol.ahead = 1801
			seconds(1.2)
		else:
			w.gaol.release(guest.book.owner)
		check(said("Thorn",Gaol.WORDS.go) and guest.fight.motion.point.distance_to(sat)<1 and w.gaol.back.is_empty(),"%s: told that they can go: %s" % [how,w.notices])
	w.gaol.ahead = 0
	# More than there are cells.
	var all := []
	for i in 9:
		var r = come("Rogue"+"abcdefghi"[i],YARD+Vector2(i%5*1.2,2+int(i/5)*1.2))
		all.append(r)
		w.gaol.jail(r.book.owner,r.who,60,"","",true)
	for a in all:
		check(Gaol.behind(a.fight.motion) and all.all(func(b): return a==b or a.fight.motion.point.distance_to(b.fight.motion.point)>=m.BODY-.01),"%s has a place of their own" % a.who)

# Into every wall in turn, for as long as it takes, with the server's own feet.
func sealed():
	for i in Gaol.WALLS.size()-1:
		var g = come("Wall"+"abcdefgh"[i],YARD+Vector2(i*1.5,0))
		w.gaol.jail(g.book.owner,g.who,60)
		check(here(g)==i,"a cell each: %d" % i)
	for a in 16:
		var heading := Vector2.from_angle(a*TAU/16)
		for g in w.people.values():
			g.fight.motion.point = Gaol.place(w.gaol.held[g.book.owner].cell)
		for t in 75:
			for g in w.people.values():
				seq[g.who] = seq.get(g.who,0)+1
				w.steer(g,seq[g.who],heading,true)
			w.step()
			if t%15==0:
				for g in w.people.values():
					if here(g)!=w.gaol.held[g.book.owner].cell:
						check(false,"%s walked out of their cell, heading %s" % [g.who,heading])
						return
		check(w.people.values().all(func(g): return g.fight.motion.point.distance_to(Gaol.place(w.gaol.held[g.book.owner].cell))>.3),"and they did try, heading %s" % heading)

# More of them than cells, and whoever else is on the account.
func company():
	var all := []
	var cells: int = Gaol.WALLS.size()-1
	for i in cells*2+1:
		var g = come("Rogue"+"abcdefghijkl"[i],YARD+Vector2(i%5*1.2,int(i/5)*1.2))
		all.append(g)
		w.gaol.jail(g.book.owner,g.who,60)
	var many := []
	for i in cells:
		many.append(all.filter(func(g): return here(g)==i).size())
	check(many.min()==2 and many.max()==3,"shared out evenly: %s" % [many])
	for a in all:
		for b in all:
			if a!=b and a.fight.motion.point.distance_to(b.fight.motion.point)<Motion.new().BODY-.01:
				check(false,"%s and %s stand on each other" % [a.who,b.who])
	# Another traveller of the same account does just as well.
	var second = come("Second",YARD,all[0].book.owner)
	seconds(1.2)
	check(here(second)==here(all[0]),"a sentence is for the account")
	# In again is not out: the place is the one they were first fetched from.
	var was: Array = w.gaol.back[all[1].who]
	w.gaol.jail(all[1].book.owner,all[1].who,90)
	check(w.gaol.back[all[1].who]==was and here(all[1])==1,"longer, in the same cell")
	w.gaol.release(all[0].book.owner)
	check(here(all[0])<0 and here(second)<0,"and both of them are let out")
	check(all.slice(1).all(func(g): return here(g)>=0),"and nobody else")

# Signing out, and back in, and the sentence running on meanwhile.
func leaving():
	var g = come("Mara",YARD)
	var was: Vector2 = g.fight.motion.point
	w.gaol.jail(g.book.owner,"Mara",60)
	var owner: String = g.book.owner
	g.dirty = true
	w.leave("Mara")
	check(not w.people.has("Mara"),"gone")
	check(w.join("Mara",9)=="","and back")
	g = w.people.Mara
	g.book.owner = owner
	check(here(g)==0,"still in the cell: %s" % g.fight.motion.point)
	g.dirty = true
	w.leave("Mara")
	w.gaol.ahead = 3601
	w.gaol.record()
	w.join("Mara",10)
	g = w.people.Mara
	g.book.owner = owner
	seconds(1.2)
	check(here(g)<0 and g.fight.motion.point.distance_to(was)<1.0,"whoever comes back after it is over is let out")
	# Sentenced while away.
	w.leave("Mara")
	w.gaol.jail(owner,"Mara",60,"something last week")
	w.join("Mara",11)
	g = w.people.Mara
	g.book.owner = owner
	w.notices.clear()
	seconds(1.2)
	check(here(g)==0 and said("Mara","You are in the gaol"),"and one sentenced while away is fetched on coming back")

func nowhere():
	# In a shut cell with no sentence and no place to go back to, however that came about.
	var g = come("Stray",Gaol.place(2))
	check(here(g)==2,"a stray in a cell")
	seconds(1.2)
	check(here(g)<0 and Gaol.in_house(g.fight.motion) and said("Stray","You can go"),"is let out into the guard room")
	# Somebody whose way out was another one is not sent back there next time.
	w.gaol.jail(g.book.owner,"Stray",10)
	g.fight.player.health = 0
	w.gaol.ahead = 601
	seconds(1.2)
	w.action(g,g.request+1,"return","","")
	seconds(1.2)
	check(here(g)<0 and w.gaol.back.is_empty(),"and no old place is kept for the next time")

# ------------------------------------------------------------ being kept, and the host's commands

func kept():
	var g = come("Mara",YARD)
	w.gaol.jail(g.book.owner,"Mara",60,"why not")
	var saved = JSON.parse_string(JSON.stringify(w.gaol.record()))
	var again := Gaol.new(w)
	again.restore(saved)
	check(again.held.size()==1 and absf(again.left(g.book.owner)-3600)<5 and again.held[g.book.owner].why=="why not" and again.held[g.book.owner].cell==0,"a sentence survives the server")
	check(again.back.Mara[2] is int and Vector2(again.back.Mara[0],again.back.Mara[1]).distance_to(YARD)<1,"and so does the way back")
	for spoilt in [null,[],{"held":[],"back":7},{"held":{"a":1,"b":{"who":"B"},"c":{"who":"C","why":"","from":"x","until":1,"cell":0}},"back":{"D":[1],"E":["a",1.0,0.0,false],"F":null}}]:
		var odd := Gaol.new(w)
		odd.restore(spoilt)
		check(odd.held.is_empty() and odd.back.is_empty(),"nonsense is left out: %s" % [spoilt])
	var far := Gaol.new(w)
	far.restore({"held":{"a":{"who":"A","why":"","from":1e9,"until":9e10,"cell":99}},"back":{}})
	check(far.held.a.until<=1e9+Gaol.MOST*60 and far.held.a.cell==Gaol.WALLS.size()-2,"and nobody is in for ever")
	check(Vault.backed_up("gaol.json"),"it is in every backup")

func people_of(vault):
	check(vault.prepare()=="" and vault.acquire() and vault.load_all()=="","a world to keep it in")
	vault.iterations = 2000
	for who in ["Mara","Thorn"]:
		var account: Dictionary = vault.create_account(who.to_lower(),who,vault.new_hash("a quiet harbor"))
		check(w.create(who,account.id),who)
	vault.load_all()

func orders():
	var vault = Vault.new("user://gaol-vault")
	w = World.new(Motion.new(),vault.characters_dir())
	w.habitat.only([])
	people_of(vault)
	var host := Host.new()
	host.world = w
	host.vault = vault
	host.started = true
	check(w.join("Mara",5,vault.owners.Mara)=="","Mara is here")
	var g = w.people.Mara
	check("No such" in Admin.run(host,vault,"jail nobody") and "jail NAME" in Admin.run(host,vault,"jail") and "solitary NAME" in Admin.run(host,vault,"solitary"),"somebody has to be meant")
	for bad in ["jail mara 2x","jail mara -5","jail mara 0"]:
		check("How long" in Admin.run(host,vault,bad) and w.gaol.held.is_empty(),"%s is asked about" % bad)
	check("30 days" in Admin.run(host,vault,"jail mara 40d") and w.gaol.held.is_empty(),"and for ever is refused")
	var line: String = Admin.run(host,vault,"jail mara 1h singing")
	check("Mara (mara) is behind bars in the gaol for 60 minutes. It holds" in line and Gaol.behind(g.fight.motion) and said("Mara","60 minutes: singing"),"jail: "+line)
	check("Mara (mara)  behind bars  60 minutes to go  singing" in Admin.run(host,vault,"jailed"),"and the list says which: "+Admin.run(host,vault,"jailed"))
	line = Admin.run(host,vault,"solitary mara 2h shouting at people")
	check("Mara (mara) is in solitary in the gaol for 2 hours, in cell 1" in line and here(g)==0 and said("Mara","2 hours: shouting at people"),"solitary: "+line)
	check("as soon as" in Admin.run(host,vault,"solitary thorn"),"and one who is away later")
	var list: String = Admin.run(host,vault,"jailed")
	check("Mara (mara)  solitary, cell 1  2 hours to go  shouting at people" in list and "Thorn (thorn)  solitary, cell 2  30 minutes to go" in list,"who is in: "+list)
	check(vault.gaol().held.size()==2,"on the disk at once")
	check("isn't" not in Admin.run(host,vault,"free mara") and here(g)<0,"free")
	check("isn't in the gaol" in Admin.run(host,vault,"free mara") and vault.gaol().held.size()==1,"and once is enough")
	# Nothing a client says has any part in it.
	for verb in ["jail","solitary","free","jailed","gaol"]:
		w.action(g,g.request+1,verb,"Thorn","30")
	check(w.gaol.held.size()==1 and here(g)<0,"and no traveller can do it")
	host.world = null
	host.free()
	vault.release()

# With the server stopped, on the world-data alone.
func stopped():
	var vault = Vault.new("user://gaol-vault")
	check(vault.load_all()=="","the same world again")
	check("as soon as" in Admin.run(null,vault,"solitary mara 1d") and "Mara (mara)  solitary, cell 1  24 hours to go" in Admin.run(null,vault,"jailed"),"jail with the server stopped")
	check("Thorn is free" in Admin.run(null,vault,"free thorn") and vault.gaol().held.size()==1,"and free")
	w.gaol.restore(vault.gaol())
	check(w.gaol.left(vault.owners.Mara)>86000,"and the server finds it when it starts")
