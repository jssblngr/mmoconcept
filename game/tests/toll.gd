extends SceneTree

# The guarded bridge at Chum's Toll (0.46, toll.gd): who may cross, what it
# costs the rest, that nobody is trapped behind it, that the server decides,
# and that a client is told only that the way is open.

const Motion = preload("res://motion.gd")
const World = preload("res://world.gd")
const Book = preload("res://wardrobe.gd")
const Services = preload("res://services.gd")
const Training = preload("res://training.gd")
const Residents = preload("res://residents.gd")
const Toll = preload("res://toll.gd")
const Content = preload("res://content.gd")
const Archive = preload("res://archive.gd")
const ID := "chums_toll"
var failures := 0
var gate: Dictionary

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	var m := Motion.new()
	m.index_map()
	check(m.map.gates.size()==1 and m.map.gates[0].gate==ID,"one gate, at the toll")
	gate = m.map.gates[0]
	var rule: Dictionary = Toll.GATES[ID]
	check(rule.ranks>=500 and rule.ranks<=700,"the creator's 500 to 700 ranks")
	check(["tollcaptain","tollspear","tollshield","tollbow"].all(func(id): return Residents.PEOPLE.has(id) and Residents.PEOPLE[id].home.distance_to(gate.at)<9),"soldiers stand at it")
	var road := Content.check().filter(func(line): return "gate" in line.to_lower())
	check(road.is_empty(),"the content check has nothing to say: %s" % [road])
	turned_away()
	strong()
	paid()
	swapping()
	saved()
	told()
	print("Toll failures ",failures)
	quit(1 if failures else 0)

func world() -> World:
	var w := World.new(Motion.new())
	w.habitat.only([])
	return w

func arrive(w: World,who: String,peer: int,at: Vector2):
	w.join(who,peer)
	var g = w.people[who]
	g.fight.motion.point = at
	return g

func train(book,ranks: int):
	book.lessons = {"Endurance":0,"Poise":0,"Aim":0,"Dodge":0}
	var each := ranks/4
	for skill in book.lessons:
		book.lessons[skill] = Training.threshold(each)
	book.lessons.Aim = Training.threshold(ranks-3*each)
	book.apply_training()

# Walk a heading for some seconds through the server's own tick.
var seq := {}
func walk(w: World,g,heading: Vector2,seconds: float):
	for i in int(seconds*60):
		seq[g.who] = seq.get(g.who,0)+1
		w.steer(g,seq[g.who],heading,true)
		w.step()

func past(g) -> float:
	return (g.fight.motion.point-gate.at).dot(gate.along)

func lines(g) -> String:
	return str(g.fight.events) if "events" in g.fight else ""

func turned_away():
	var w := world()
	for side in [-2.6,-1.0,0.0,1.0,2.6]:
		var g = arrive(w,"Weak"+"abcde"[int(side)+2],20+int(side),gate.at-gate.along*6+gate.along.orthogonal()*side)
		for heading in [gate.along,gate.along.rotated(.7),gate.along.rotated(-.7),gate.along.rotated(1.3),gate.along.rotated(-1.3)]:
			walk(w,g,heading,1.4)
			check(past(g)<=-Motion.BAR+.001,"turned away from %.1f heading %s (%.2f)" % [side,heading,past(g)])
		check(g.book.hailed.has(ID),"and told why")
		w.people.erase(g.who)
	# Somebody who came by another road may always leave, and not come back in.
	var g = arrive(w,"Outbound",3,gate.at+gate.along*5)
	walk(w,g,-gate.along,2.0)
	check(past(g)<-2,"coming out is free")
	walk(w,g,gate.along,2.0)
	check(past(g)<=-Motion.BAR+.001,"going back in is not")
	# Stopped on the line itself, one step either way is never a trap.
	g.fight.motion.point = gate.at-gate.along*.1
	walk(w,g,-gate.along,1.0)
	check(past(g)<-2,"nobody sticks to the bar")

func strong():
	var w := world()
	var g = arrive(w,"Green",2,gate.at-gate.along*5)
	train(g.book,Toll.GATES[ID].ranks-1)
	walk(w,g,gate.along,1.5)
	check(g.book.ranks()==Toll.GATES[ID].ranks-1 and past(g)<0,"one rank short is short")
	train(g.book,Toll.GATES[ID].ranks)
	check(Toll.offers(g.book,"tollkeeper").is_empty(),"nothing to pay when you may pass")
	walk(w,g,gate.along,2.0)
	check(past(g)>4,"the rank itself opens it")
	# Saved experience is not ranks: training is what counts.
	var saver = arrive(w,"Saver",4,gate.at-gate.along*5)
	saver.book.reserve = 5000000
	saver.book.apply_training()
	walk(w,saver,gate.along,1.5)
	check(past(saver)<0,"unspent experience does not open it")

func paid():
	var w := world()
	var g = arrive(w,"Payer",2,gate.at-gate.along*3.2)
	var price: int = Toll.GATES[ID].toll
	var n := 1
	for id in ["tollcaptain","tollkeeper"]:
		check(Services.offers(g.book,id).any(func(o): return o[0]=="gate pay" and str(price) in o[1]),id+" takes the toll")
	check(Services.offers(g.book,"tollspear").is_empty(),"soldiers do not")
	# From too far away, or for someone else, the server does nothing.
	g.book.glints = price*3
	w.action(g,n,"answer","tollkeeper","gate pay"); n += 1
	check(g.book.glints==price*3 and g.book.tolls.is_empty(),"no paying without a conversation")
	g.fight.motion.point = Residents.PEOPLE.tollcaptain.place+Vector2(-1.2,0)
	g.book.glints = price-1
	w.action(g,n,"meet","tollcaptain",""); n += 1
	var said: Dictionary = w.action(g,n,"answer","tollcaptain","gate pay"); n += 1
	check(said.message==Toll.GATES[ID].poor and g.book.glints==price-1 and g.book.tolls.is_empty(),"too poor")
	said = w.action(g,n,"answer","tollcaptain","gate judge"); n += 1
	check(said.message==Toll.GATES[ID].judged[0][1] and not RegEx.create_from_string("[0-9]").search(said.message),"her opinion, in words")
	g.book.glints = price*2+1
	said = w.action(g,n,"answer","tollcaptain","gate pay"); n += 1
	check(said.message==Toll.GATES[ID].thanks and g.book.glints==price+1 and g.book.tolls==[ID],"paid once")
	w.action(g,n,"answer","tollcaptain","gate pay"); n += 1
	check(g.book.glints==price+1,"and not twice")
	g.fight.motion.point = gate.at-gate.along*4
	walk(w,g,gate.along,2.0)
	check(past(g)>4 and g.book.tolls==[ID],"over the bar")
	walk(w,g,-gate.along,2.0)
	walk(w,g,gate.along,2.0)
	check(past(g)>4,"a step back does not cost another toll")
	walk(w,g,gate.along,7.0)
	check(past(g)>Toll.ACROSS and g.book.tolls.is_empty() and not g.fight.motion.passes.has(Toll.key(ID)),"used up on the far side (%.1f, %s)" % [past(g),g.book.tolls])
	walk(w,g,-gate.along,9.0)
	check(past(g)<-1,"home for nothing")
	walk(w,g,gate.along,3.5)
	check(past(g)<0,"the next crossing is another toll")

# Swapping places with someone (P) must not hand anyone across.
func swapping():
	var w := world()
	var a = arrive(w,"Strong",2,gate.at+gate.along*.3)
	var b = arrive(w,"Small",3,gate.at-gate.along*.6)
	train(a.book,Toll.GATES[ID].ranks)
	w.tick = 1000
	w.pull(a)
	check(past(b)<0 and past(a)>0,"no swapping across the bar")
	w.pull(b)
	check(past(b)<0 and past(a)>0,"from either side")

func saved():
	var book := Book.new()
	book.tolls = [ID]
	var data: Dictionary = JSON.parse_string(JSON.stringify(book.record()))
	var again := Book.new()
	check(data.tolls==[ID],"a paid toll is saved")
	again.restore_record(data)
	check(again.tolls==[ID],"and restored")
	check(not Book.new().record().has("tolls"),"nothing extra otherwise")

# The client learns that the way is open, and nothing about why.
func told():
	var w := world()
	var g = arrive(w,"Seen",2,gate.at-gate.along*5)
	check(g.book.view().ways.is_empty(),"closed")
	train(g.book,Toll.GATES[ID].ranks)
	var view: Dictionary = g.book.view()
	check(view.ways==[Toll.key(ID)],"open")
	check(not view.has("tolls") and not view.has("hailed") and not str(Toll.GATES[ID].ranks) in JSON.stringify(view),"no ranks, tolls or numbers")
	# Prediction uses that list alone and agrees with the server.
	for open in [true,false]:
		var mine := Motion.new()
		mine.share_map(w.habitat.motion)
		mine.point = gate.at-gate.along*3
		if open:
			mine.passes[Toll.key(ID)] = true
		for i in 90:
			mine.step(gate.along,true,1.0/60)
		check(((mine.point-gate.at).dot(gate.along)>1)==open,"prediction agrees when %s" % open)
	# Creatures are nobody's business.
	var beast := Motion.new()
	beast.share_map(w.habitat.motion)
	check(beast.constrain(gate.at-gate.along*.5,gate.at-gate.along*.3,false)==gate.at-gate.along*.3,"creatures pass")
