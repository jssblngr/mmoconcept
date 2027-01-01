# Going to a place on the list at once in shared play (0.106, world.gd go_at_once): only
# where the host allows it, only to places on the list, and only by somebody on their
# feet. On the authoritative world, without a network. tests/online.gd has it over one.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/teleport.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Content = preload("res://content.gd")
const Settings = preload("res://server/settings.gd")
const Lucid = preload("res://server/lucid.gd")
const FONT := "3:0"
const FORT := "0:3"
var failures := 0
var w
var number := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func ask(g,id: String) -> Dictionary:
	number += 1
	return w.action(g,number,"goto",id,"")

func at(id: String) -> Vector2:
	return w.landmark(id)[1]

func come(who: String):
	check(w.join(who,w.people.size()+2,"")=="",who+" comes")
	return w.people[who]

func rested(g):
	g.went = w.tick-w.GOES_EVERY

func run():
	setting()
	var motion := Motion.new()
	motion.index_map()
	w = World.new(motion,"user://teleport")
	var mara = come("Mara")
	var thorn = come("Thorn")
	w.step()
	var home: Vector2 = mara.fight.motion.point
	check(ask(mara,FORT).is_empty() and mara.fight.motion.point==home,"nobody goes anywhere unless the host allows it")
	w.teleports = true
	for id in ["","3","3:","3:0:0","-1:0","0:-1","99:0","0:99","a:b","1e1:0","99999999999999999999:0"]:
		check(ask(mara,id).is_empty() and mara.fight.motion.point==home,"no such place: “%s”" % id)
	everywhere(mara)
	crowd()
	# A moment between two of them.
	rested(mara)
	check(ask(mara,FORT).get("went","")==w.landmark(FORT)[0],"to the fort")
	check(ask(mara,FONT).is_empty() and mara.fight.motion.point.distance_to(at(FORT))<4,"but not on at once")
	for i in w.GOES_EVERY:
		w.step()
	check(ask(mara,FONT).has("went") and mara.fight.motion.point.distance_to(at(FONT))<4,"three seconds later")
	# Not two on one spot.
	check(ask(thorn,FONT).has("went") and thorn.fight.motion.point.distance_to(mara.fight.motion.point)>=Motion.BODY-.001,"two at one place stand side by side (%.2f m)" % thorn.fight.motion.point.distance_to(mara.fight.motion.point))
	# What they were at is over, and it is kept where they are.
	rested(mara)
	mara.active = true
	mara.tending = true
	mara.speaker = "care"
	mara.fight.motion.velocity = Vector2(3,0)
	check(ask(mara,FORT).has("went") and not mara.active and not mara.tending and mara.speaker=="" and mara.fight.motion.velocity==Vector2.ZERO,"they arrive standing still, at nothing")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check("%.0f" % mara.fight.motion.point.x in JSON.stringify(saved) or str(int(mara.fight.motion.point.x)) in JSON.stringify(saved),"and the save knows where")
	# Creatures about the new place, and steps in it, as if they had walked.
	for i in 120:
		w.step()
	check(mara.fight.motion.point.distance_to(at(FORT))<4 and mara.fight.player.health>0,"and the world goes on there")
	# A friend who walks with them in their sleep comes along (server/lucid.gd).
	thorn.book.owner = "account of Thorn"
	thorn.dirty = true
	w.checkpoint(thorn)
	w.leave("Thorn")
	w.people.erase("Thorn")
	w.lucids.met[Lucid.pair("Mara","Thorn")] = 1e6
	check(w.lucids.call_for(mara,"Thorn","account of Thorn")==Lucid.line("comes","Thorn"),"a friend comes in their sleep")
	rested(mara)
	var lucid = w.people.get("Thorn~Mara")
	check(ask(mara,FONT).has("went") and lucid and lucid.fight.motion.point.distance_to(at(FONT))<6,"and comes along")
	for i in 60:
		w.step()
	check(w.people.has("Thorn~Mara") and lucid.fight.motion.point.distance_to(mara.fight.motion.point)<8,"and stays")
	# The fallen wait for help, as ever.
	rested(mara)
	mara.fight.player.health = 0
	var lies: Vector2 = mara.fight.motion.point
	check(ask(mara,FORT).is_empty() and mara.fight.motion.point==lies,"nobody gets away by it once they are down")
	print("Teleport failures ",failures)
	quit(1 if failures else 0)

# Every one that a player can choose lands close to where it says, on a server that has
# only the land about its travellers ready.
func everywhere(g):
	var groups: Array = Content.data("landmarks").groups
	var went := 0
	var worst := 0
	for i in groups.size():
		for k in groups[i].stops.size():
			var stop: Array = groups[i].stops[k]
			rested(g)
			var before: Vector2 = g.fight.motion.point
			var began := Time.get_ticks_msec()
			var got := ask(g,"%d:%d" % [i,k])
			worst = maxi(worst,Time.get_ticks_msec()-began)
			if stop[2]:
				check(got.is_empty() and g.fight.motion.point==before,"%s is for solo play" % stop[0])
				continue
			went += 1
			check(got.get("went","")==stop[0] and g.fight.motion.point.distance_to(stop[1])<4 and g.fight.motion.clear_spot(g.fight.motion.point),"%s lands where it says (%.1f m off)" % [stop[0],g.fight.motion.point.distance_to(stop[1])])
			w.step()
	check(went>=50,"there is plenty to choose from (%d)" % went)
	print("%d places, the slowest took %d ms" % [went,worst])

# A full server sent there at once by a game master (server/gm.gd send): nobody lands on
# somebody else, in a wall or out of sight of the others.
func crowd():
	var all := []
	for i in 24:
		all.append(come("Pa"+char(97+i/26)+char(97+i%26)))
	var groups: Array = Content.data("landmarks").groups
	var worst := 0
	for group in groups:
		for stop in group.stops:
			if stop[2]:
				continue
			var began := Time.get_ticks_msec()
			for g in all:
				w.put_at(g,stop[1])
			worst = maxi(worst,Time.get_ticks_msec()-began)
			var far := 0.0
			var tight := 0
			for a in all.size():
				var m = all[a].fight.motion
				far = maxf(far,m.point.distance_to(stop[1]))
				tight += int(not m.clear_spot(m.point))
				for b in a:
					tight += int(m.point.distance_to(all[b].fight.motion.point)<Motion.BODY-.01)
			check(tight==0 and far<9,"%s holds a whole server (%d too close, %.1f m)" % [stop[0],tight,far])
	print("24 at each place, the slowest took %d ms" % worst)
	for g in all:
		w.leave(g.who)
		w.people.erase(g.who)

# server.cfg: off unless the host turns it on, and a file from before it still reads.
func setting():
	var path := "user://server.cfg"
	var fresh := Settings.new()
	check(fresh.load_from(path)=="" and fresh.values.teleport==false and "teleport=false" in FileAccess.get_file_as_string(path),"a new server.cfg has it, turned off")
	for pair in [["[server]\nname=\"Old\"\n",false,""],["[server]\nteleport=true\n",true,""],["[server]\nteleport=\"yes\"\n",null,"teleport"]]:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(pair[0])
		file.close()
		var read := Settings.new()
		var problem := read.load_from(path)
		check((pair[2]=="" or pair[2] in problem) and (pair[1]==null)==(problem!="") and (problem or read.values.teleport==pair[1]),"read as it should be: %s (%s)" % [pair[0].c_escape(),problem])
