# 0.49.1 the draw for a rare find: who has taken part, who may reach, what
# the quickest hand can't have, and that every hand is as likely as the next.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/draw.gd -- client
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Protocol = preload("res://protocol.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Content = preload("res://content.gd")
const Draw = preload("res://server/draw.gd")
const Admin = preload("res://server/admin.gd")
const Host = preload("res://server/host.gd")
const AMBER := "queens_amber"
const NAMES := ["Mara","Thorn","Wren","Ash","Bracken","Pip","Sedge","Tansy"]
var failures := 0
var w
var her
var at: Vector2
var scene_no := 0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared.") or not "client" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	Encounter.FORMS.redjaw_queen.drops[AMBER] = 1.0
	marked()
	parts()
	real_blows()
	reaching()
	waiting()
	room()
	nobody()
	odds()
	practising()
	wire()
	await shown()
	print("Draw failures ",failures)
	quit(1 if failures else 0)

# So many travellers in the Queen's chamber, with her roused and nobody
# struck yet. Everything else that lives near by is put away; the rest of the
# world sleeps, and stays asleep if it is not touched.
func stage(count: int):
	scene_no += 1
	var motion := Motion.new()
	motion.index_map()
	w = World.new(motion,"user://draw%d" % scene_no)
	her = w.habitat.at_den("BroodQueensChamber")
	for s in w.habitat.actors:
		if s!=her and s.point.distance_to(her.point)<400:
			s.health = 0
			s.dead_time = -1e9
	at = her.point
	for i in count:
		check(w.join(NAMES[i],i+2)=="","%s joins" % NAMES[i])
		var g = w.people[NAMES[i]]
		g.fight.motion.point = motion.resume(at+Vector2.from_angle(i*TAU/count)*3.2)
		g.fight.player.health = g.fight.player.vitality
	her.alert = true
	w.notices.clear()

func who(n: int):
	return w.people[NAMES[n]]

# The fight in beats: which of them did something in each, with "-" for none.
func fought(rows: Array):
	for k in rows[0].length():
		w.tick += int(Draw.BEAT*60)
		for i in rows.size():
			if rows[i][k]!="-":
				w.draw.note(NAMES[i],at)

func fall():
	her.contributors[NAMES[0]] = w.tick
	her.health = 0
	w.award(her,who(0))
	her.alert = false
	her.dead_time = -1e9

func find() -> int:
	for n in w.drops:
		if w.drops[n].has("draw"):
			return n
	return -1

func act(n: int,verb: String,id:="",key:=""):
	var g = who(n)
	w.action(g,g.request+1,verb,id,key)

func reach(n: int,on:=true):
	act(n,"reach",str(find()),"on" if on else "off")

func seconds(s: float):
	for i in int(s*60):
		for g in w.people.values():
			g.received = w.tick
		w.step()

func heard(n: int,part: String) -> bool:
	return w.notices.any(func(l): return l[0]==NAMES[n] and l[1].contains(part)) or who(n).fight.events.any(func(l): return str(l).contains(part))

# ---------------------------------------------------------------- the tests

func marked():
	check(Wardrobe.ITEMS.keys().filter(Draw.rare)==[AMBER,"old_claw","bailiffs_reds"],"only the amber, a claw and a red undersuit are drawn for so far")
	stage(1)
	check(w.draw.keepers.size()==3 and her in w.draw.keepers and ["old_marrow","bailiff"].all(func(id): return w.draw.keepers.any(func(s): return s.definition.id==id)),"and only the Queen, Old Marrow and the Bailiff can leave them")
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	items.items[AMBER].rare = "yes"
	var bad: Array = Content.problems_in("items",items)
	check(bad.size()==1 and "true or false" in bad[0],"a mistake is named %s" % [bad])

func parts():
	stage(7)
	# A Fighter; a Healer who mends now and then; one bitten early who then
	# lies there; one late blow; one who comes for the last third; a guard who
	# misses beats; and one who only watches.
	fought(["xxxxxxxxxxxxxxxx",
			"x--x--x--x--x--x",
			"xx--------------",
			"---------------x",
			"----------xxxxxx",
			"x-x-x-------x---",
			"----------------"])
	check(w.draw.took_part(her)==["Mara","Thorn","Pip","Bracken"],"a fifth of the fight counts, one late blow does not %s" % [w.draw.took_part(her)])
	# The same again, but Wren was felled and lies beside her.
	stage(3)
	var wren = who(2)
	for k in 16:
		w.tick += int(Draw.BEAT*60)
		w.draw.note("Mara",at)
		if k<1:
			w.draw.note("Wren",at)
			wren.fight.player.health = 0
		w.draw.watch()
	check("Wren" in w.draw.took_part(her),"to lie where she felled you is to take part")
	check(not "Thorn" in w.draw.took_part(her),"to stand by is not")
	her.forget_fight()
	check(w.draw.took_part(her).is_empty() and her.began<0,"gone home whole, she remembers nobody")
	her.alert = false
	w.draw.note("Mara",at)
	check(her.part.is_empty(),"nothing counts before she is roused")
	her.alert = true
	w.draw.note("Mara",at+Vector2(60,0))
	check(her.part.is_empty(),"nor in some other chamber")

# Through the real rules: a blow, a bite, a mended wound, and her brood.
func real_blows():
	stage(3)
	w.tick = 600
	w.tally(her,who(0),1)
	check(her.part.has("Mara"),"a blow counts")
	w.credit_aid(who(1),who(0),2.0)
	check(her.part.has("Thorn"),"so does mending")
	var egg = w.habitat.at_den("BroodQueensChamber4")
	egg.health = 2
	w.tally(egg,who(2),1)
	check(her.part.has("Wren"),"and holding off her brood")
	stage(1)
	her.quarry = "Mara"
	her.cooldown = 0
	who(0).fight.motion.point = w.habitat.motion.resume(her.point+Vector2(0,-her.definition.hold_off))
	for i in 1800:
		who(0).received = w.tick
		w.step()
		if her.part.has("Mara"):
			break
	check(her.part.has("Mara") and who(0).fight.player.health<who(0).fight.player.vitality,"and being bitten")

func reaching():
	stage(4)
	fought(["xxxx","xxxx","xxxx","----"])
	fall()
	var n := find()
	check(n>0 and w.drops.size()==2,"the amber lies apart from the bundle (%d piles)" % w.drops.size())
	var plain: Array = w.drops.values().filter(func(b): return not b.has("draw"))[0].items
	check(not AMBER in plain and "chitin" in plain,"which holds the ordinary goods %s" % [plain])
	check(w.drops[n].point.distance_to(at)<1.5,"where she fell")
	check(heard(3,"glows where") and heard(0,"glows where"),"everyone near is told")
	for g in w.people.values():
		g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	act(3,"gather")
	check(who(3).book.bag.has("chitin") and not who(3).book.bag.has(AMBER),"a stranger may gather the bundle but not the amber")
	act(0,"gather")
	check(w.drops.has(n) and w.drops[n].draw.reached.is_empty(),"nor does gathering ever reach by mistake")
	reach(3)
	check(w.drops[n].draw.reached.is_empty() and heard(3,"those who fought"),"a stranger's hand is refused, and told why")
	who(1).fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(9,0))
	reach(1)
	check(w.drops[n].draw.reached.is_empty(),"nobody reaches from across the room")
	who(1).fight.motion.point = who(0).fight.motion.point
	who(1).fight.player.health = 0
	reach(1)
	check(w.drops[n].draw.reached.is_empty(),"nor lying down")
	who(1).fight.player.health = 50
	for junk in [["reach","",""],["reach","abc","on"],["reach",str(n),"yes"],["reach","-1","on"],["reach","99999999999999999999","on"]]:
		act(1,junk[0],junk[1],junk[2])
	check(w.drops[n].draw.reached.is_empty(),"nonsense reaches for nothing")
	reach(0)
	reach(0)
	check(w.drops[n].draw.reached==["Mara"],"one hand each")
	check(heard(1,"Mara reaches for") and heard(3,"Mara reaches for"),"the others see it")
	reach(0,false)
	check(w.drops[n].draw.reached==["Mara"],"a hand is not taken back in the same moment")
	seconds(1)
	reach(0,false)
	check(w.drops[n].draw.reached.is_empty() and heard(1,"steps back"),"but it can be")
	for i in 40:
		seconds(1)
		reach(0,i%2==0)
	check(w.drops[n].draw.turns.Mara[0]==Draw.TURNS,"nobody can go on for ever (%d)" % w.drops[n].draw.turns.Mara[0])

func waiting():
	stage(4)
	fought(["xxxx","xxxx","xxxx","----"])
	fall()
	var n := find()
	for g in w.people.values():
		g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	who(2).fight.player.health = 0
	reach(0)
	reach(1)
	seconds(20)
	check(w.drops.has(n) and w.drops[n].has("draw"),"the fallen are waited for")
	who(2).fight.player.health = 40
	reach(2)
	seconds(3)
	check(w.drops.has(n),"with every hand out there is a moment to think again")
	w.notices.clear()
	seconds(3)
	check(not w.drops.has(n),"and then it is drawn")
	var winners := range(4).filter(func(i): return who(i).book.bag.has(AMBER))
	check(winners.size()==1 and winners[0]<3,"one of them has it %s" % [winners])
	check(range(4).all(func(i): return heard(i,"amber comes to")),"and all hear who")
	# Somebody who keeps their hands to themselves holds nobody up for long.
	stage(3)
	fought(["xxxx","xxxx","xxxx"])
	fall()
	n = find()
	for g in w.people.values():
		g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	reach(1)
	seconds(80)
	check(w.drops.has(n) and w.drops[n].draw.won=="","the time runs its course")
	seconds(11)
	check(who(1).book.bag.has(AMBER),"and those who left it to a friend have done so")
	# Alone there is nothing to draw.
	stage(1)
	fought(["xxxx"])
	fall()
	who(0).fight.motion.point = w.habitat.motion.resume(w.drops[find()].point+Vector2(1.5,0))
	reach(0)
	seconds(.1)
	check(who(0).book.bag.has(AMBER),"one alone has it at once")

func room():
	stage(2)
	fought(["xxxx","xxxx"])
	fall()
	var n := find()
	var g = who(0)
	for id in Wardrobe.ITEMS:
		if g.book.used()<g.book.spaces() and Wardrobe.ITEMS[id].slot=="" and id!=AMBER:
			g.book.bag[id] = 5
	while g.book.used()<g.book.spaces():
		g.book.bag["grain"] = g.book.bag.get("grain",0)+5
	g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	who(1).fight.motion.point = g.fight.motion.point
	reach(0)
	seconds(91)
	check(w.drops.has(n) and w.drops[n].draw.won=="Mara" and heard(0,"no room"),"a winner with no room is told")
	reach(1)
	act(1,"gather")
	check(w.drops.has(n) and not who(1).book.bag.has(AMBER),"nobody else can take it")
	g.book.bag.erase("grain")
	act(0,"gather")
	check(g.book.bag.has(AMBER) and not w.drops.has(n),"until there is room")
	g.book.bag.clear()
	stage(2)
	fought(["xxxx","xxxx"])
	fall()
	n = find()
	w.drops[n].draw.won = "Mara"
	w.drops[n].until = w.tick+60
	seconds(2)
	check(w.drops.has(n) and not w.drops[n].has("draw"),"nor is it kept for ever")

func nobody():
	stage(3)
	fought(["xxxx","xxxx","----"])
	fall()
	var n := find()
	seconds(91)
	check(w.drops.has(n) and not w.drops[n].has("draw"),"with no hands out it becomes an ordinary bundle")
	who(2).fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1,0))
	act(2,"gather")
	check(who(2).book.bag.has(AMBER),"for anyone")
	# Whoever reached and then left the world is not drawn.
	stage(2)
	fought(["xxxx","xxxx"])
	fall()
	n = find()
	for g in w.people.values():
		g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	reach(0)
	seconds(1)
	reach(1)
	w.people.erase("Mara")
	seconds(8)
	check(who(1).book.bag.has(AMBER),"nor is anyone who has left the world")

# Every hand alike, however much or little of the fight was theirs.
func odds():
	stage(4)
	var won := {}
	for i in 4000:
		w.serial += 1
		var b := {"point":at,"items":[AMBER],"until":w.tick,"draw":{"item":AMBER,"for":NAMES.slice(0,4),"reached":NAMES.slice(0,4),"won":"","turns":{},"calm":-1}}
		w.drops[w.serial] = b
		w.draw.settle(w.serial,b)
		won[b.draw.won] = won.get(b.draw.won,0)+1
		w.people[b.draw.won].book.bag.erase(AMBER)
		w.notices.clear()
	# Four standard deviations of 1000 in 4000 is about 110.
	check(won.size()==4 and won.values().all(func(k): return absi(k-1000)<110),"even odds %s" % [won])

# The host's practice amber is a draw like any other, and leaves nothing.
func practising():
	check("not running" in Admin.run(null,null,"practice"),"practice needs a running server")
	stage(3)
	her.alert = false
	var host := Host.new()
	host.world = w
	host.started = true
	check("Nemo is not in the world" in Admin.run(host,null,"practice nemo"),"and somebody to set it by")
	for i in 2:
		who(i).fight.motion.point = w.habitat.motion.resume(at+Vector2(i,0))
	who(2).fight.motion.point = at+Vector2(80,0)
	var reply: String = Admin.run(host,null,"practice")
	var n := find()
	check("by Mara for Mara, Thorn." in reply and heard(1,"for practice") and not heard(2,"for practice"),"it is for those nearby: %s" % reply)
	var glad := Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(who(1)),w.habitat.actors),w.habitat.actors)
	check(glad[10].has(n) and glad[10][n][1]==Draw.MAY,"who see it as they would a real one")
	Admin.run(host,null,"practice thorn")
	check(w.drops.size()==1 and find()!=n,"one at a time")
	n = find()
	who(2).fight.motion.point = who(0).fight.motion.point
	seconds(.1)
	check(w.drops[n].draw["for"].size()==3,"latecomers may try it too")
	for i in 3:
		act(i,"gather")
		reach(i)
	check(w.drops[n].draw.reached.size()==3,"all three reach")
	seconds(6)
	check(w.drops.is_empty() and range(3).all(func(i): return heard(i,"amber comes to") and heard(i,"crumbles")),"one is drawn, by name, and it crumbles")
	Admin.run(host,null,"practice")
	seconds(91)
	check(w.drops.is_empty() and heard(0,"Nobody reached"),"so it does with no hands out")
	check(range(3).all(func(i): return not who(i).book.bag.has(AMBER)),"and nobody ever has any of it")
	host.world = null
	host.free()

func wire():
	stage(4)
	fought(["xxxx","xxxx","xxxx","----"])
	fall()
	var n := find()
	for g in w.people.values():
		g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	reach(0)
	for row in [[0,Draw.REACHING],[1,Draw.MAY],[3,Draw.WATCH]]:
		var frame: Array = w.snapshot(who(row[0]))
		var seen := Protocol.decode_snapshot(Protocol.encode_snapshot(frame,w.habitat.actors),w.habitat.actors)
		check(seen.size()==frame.size() and seen[10]==frame[10] and seen[10].has(n),"%s is told over the wire" % NAMES[row[0]])
		check(seen[10][n]==[AMBER,row[1],90,1],"each sees their own part %s" % [seen[10][n]])
	w.drops[n].draw.won = "Mara"
	check(w.snapshot(who(0))[10][n][1]==Draw.YOURS and w.snapshot(who(1))[10][n][1]==Draw.KEPT,"and whose it is")
	who(1).fight.motion.point += Vector2(0,-80)
	check(not w.snapshot(who(1))[10].has(n),"nobody far off is told")

# On the client: a light of its own, the right words, and one press one hand.
func shown():
	stage(3)
	fought(["xxxx","xxxx","----"])
	fall()
	var n := find()
	var g = who(0)
	g.fight.motion.point = w.habitat.motion.resume(w.drops[n].point+Vector2(1.5,0))
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_physics_process(false)
	scene.net.set_physics_process(false)
	scene.net.who = "Mara"
	scene.net.online = true
	act(0,"gather")
	look(scene,g)
	scene.present(Vector2.ZERO,.02)
	check(scene.bundles.size()==1 and scene.bundles[0].marker.has_meta("glow"),"a rare find looks like one")
	check(scene.action.visible and "Reach for Queen’s amber" in scene.action.text and not "reaching" in scene.action.text,"and says so: %s" % scene.action.text)
	reach(0)
	look(scene,g)
	scene.present(Vector2.ZERO,.02)
	check("Step back" in scene.action.text and "1 reaching" in scene.action.text,"then offers a way back: %s" % scene.action.text)
	scene.net.lobby.input.hide()
	var before: int = scene.net.request
	scene.interact()
	scene.interact()
	check(scene.net.request==before+1,"two quick presses are one (%d sent; online %s, typing %s, %s)" % [scene.net.request-before,scene.net.online,scene.net.lobby.input.visible,scene.action.text])
	w.drops[n].draw["for"] = ["Thorn"]
	w.drops[n].draw.reached = []
	look(scene,g)
	scene.present(Vector2.ZERO,2.0)
	before = scene.net.request
	scene.interact()
	check("for those who fought" in scene.action.text and scene.net.request==before,"a stranger can only look: %s" % scene.action.text)
	w.drops.erase(n)
	look(scene,g)
	check(scene.bundles.is_empty(),"and it goes when it is gone")
	scene.queue_free()
	await process_frame

func look(scene,g):
	w.tick += 3
	scene.net.snapshot(w.snapshot(g))
