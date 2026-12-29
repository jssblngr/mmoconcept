extends SceneTree

# The animals of the Upper Lakes (lake_life.gd), by Talon Bend, where there is land and
# water for them already. godot --headless -s tests/lake_animals.gd [-- only=caribou]
const Encounter = preload("res://encounter.gd")
const Motion = preload("res://motion.gd")
const World = preload("res://world.gd")
const Life = preload("res://lake_life.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Ground = preload("res://world/ground.gd")
const DT := 1.0/60
# From open ground down to the west shore of Talon Bend, and grazing above it.
const WAY := [[4700.0,5985.0],[4830.0,5877.0],[4999.0,5734.0]]
const ROUND := [[4700.0,5985.0],[4640.0,6034.0],[4600.0,6060.0],[4640.0,6000.0]]
const SHORE := Vector2(4996,5737)
var motion: Motion
var failures := 0

func check(ok,label: String):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func run():
	motion = Motion.new()
	Life._herds = [Life.herd_of("test",{"round":ROUND,"way":WAY,"leaves":15.0,"stays":1.2,"pace":1.5})]
	var wanted := ""
	for arg in OS.get_cmdline_user_args():
		wanted = arg.trim_prefix("only=")
	for part in [data,caribou,bull,loon,night_calls,beaver,otter,camp_jay,on_tiles,cost]:
		if wanted and part.get_method()!=wanted:
			continue
		var began := Time.get_ticks_msec()
		part.call()
		print("%-8s %5d ms  %d failures so far" % [part.get_method(),Time.get_ticks_msec()-began,failures])
	print("Lake animals failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ helpers

# Dens like those on a tile, of a kind that has none yet: [[where, how many], ...].
static func settle(e: Encounter,kind: String,dens: Array,form:=0) -> Array:
	var all := []
	var known: Dictionary = Encounter.KINDS[kind]
	for d in dens.size():
		var pack := PackedInt32Array()
		var mates := []
		for i in dens[d][1]:
			var s := Encounter.Creature.new(known.forms[form],dens[d][0]+Vector2.from_angle(i*2.4)*(0.0 if i==0 else 2.0+i*.4))
			s.origin = "test/%s %d/%d" % [kind,d,i]
			s.id = Encounter.stable_id(s.origin,{})
			s.marker = dens[d][0]
			s.forms = known.forms
			s.mix = known.forms.map(func(f): return 1.0 if f.index==form else 0.0)
			s.form = form
			e.add(s)
			pack.append(s.place)
			mates.append(s)
		for s in mates:
			s.mates = pack
		all.append_array(mates)
	e.roster.treks = null
	return all

func scene(kind: String,dens: Array,form:=0) -> Array:
	var e := Encounter.new(motion,false)
	e.actors = []
	return [e,settle(e,kind,dens,form)]

func tick(e: Encounter,p: Vector2,velocity:=Vector2.ZERO):
	motion.point = p
	motion.velocity = velocity
	e.roster.clock += DT
	e.roster.hour = fposmod(e.roster.hour+DT/Life.HOUR,24.0)
	for s in e.waken([p]):
		if s.health<=0:
			e.advance_respawn(s,DT)
			continue
		s.asleep = Encounter.sleeps(s,s.point.distance_to(p))
		if not s.asleep:
			e.advance_creature(s,DT)
	motion.point = p

func middle(list: Array) -> Vector2:
	return list.reduce(func(sum,s): return sum+s.point,Vector2.ZERO)/list.size()

const HERD := [[Vector2(4700,5985),12],[Vector2(4690,5990),12],[Vector2(4680,5995),12],[Vector2(4670,6000),9]]

# ------------------------------------------------------------ one by one

func data():
	check(Life.check().is_empty(),"herds.json is sound: %s" % [Life.check()])
	var h: Life.Herd = Life.herds()[0]
	# Nobody leaps from one place to another, at any hour of the day.
	var s := Encounter.Creature.new(Encounter.KINDS.caribou.forms[0],Vector2.ZERO)
	for id in [5,77,1234567]:
		s.id = id
		var last: Vector2 = Life.station(h,s,0.0)[0]
		var most := 0.0
		for i in 6000:
			var at: Vector2 = Life.station(h,s,(i+1)*24.0/6000)[0]
			most = maxf(most,at.distance_to(last))
			last = at
		check(most<3.2,"a place in the herd never moves faster than one can walk after it (%.1f m/s)" % most)

func caribou():
	var got := scene("caribou",HERD)
	var e: Encounter = got[0]
	var herd: Array = got[1]
	# Nobody near: they go all the same.
	e.roster.hour = 12.0
	var far := Vector2(5300,5490)
	for i in 200: tick(e,far)
	check(herd.all(func(s): return s.bedded),"they sleep while nobody is near")
	var up := middle(herd)
	check(up.distance_to(Vector2(4640,6034))<70,"on the hills at noon (%s)" % up)
	e.roster.hour = 15.9
	for i in 200: tick(e,far)
	check(middle(herd).distance_to(up)>120,"and on their way in the afternoon, with nobody there (%s)" % middle(herd))
	# Somebody waits by the way. They come, and go by, and drink, and don't mind.
	e.roster.hour = 15.1
	var wait := Vector2(4836,5870)
	for i in 60: tick(e,wait)
	var nearest := 99.0
	var passed := {}
	var drank := {}
	var moods := {}
	for i in 60*330:
		tick(e,wait)
		for s in herd:
			if s.asleep: continue
			var d: float = s.point.distance_to(wait)
			nearest = minf(nearest,d)
			if d<25: passed[s.id] = true
			moods[s.mood] = true
	check(passed.size()>=43,"the whole herd goes by whoever waits at the way (%d of 45)" % passed.size())
	check(nearest>1.2 and nearest<9,"close by, and round them (%.1f m)" % nearest)
	check(not moods.has(Wild.BOLT),"and nobody runs from somebody who stands still")
	for i in 60*70:
		tick(e,SHORE+Vector2(-14,14))
		for s in herd:
			if s.pose==Pose.FEED and s.point.distance_to(SHORE)<45: drank[s.id] = true
	check(drank.size()>=40,"they drink (%d of 45)" % drank.size())
	check(herd.all(func(s): return motion.clear_spot(s.point,0)),"all of them on dry ground")
	var close := 0
	for a in herd:
		for b in herd:
			close += int(a!=b and a.point.distance_to(b.point)<.8)
	check(close<=12,"and hardly any inside another (%d)" % (close/2))
	# Struck, they are gone.
	var one = herd[3]
	var from: Vector2 = one.point+Vector2(-6,6)
	motion.point = from
	e.pierce(one,.9)
	for i in 240: tick(e,from)
	check(herd.filter(func(s): return s.point.distance_to(from)>18).size()>30,"one is struck and they all run")
	for i in 60*40: tick(e,from+Vector2(-60,60))
	check(herd.all(func(s): return s.mood!=Wild.BOLT),"and come to rest again")
	e.roster.hour = 23.0
	for i in 60*60: tick(e,Vector2(4640,6034)+Vector2(40,0))
	check(herd.filter(func(s): return s.pose==Pose.REST).size()>20,"at night they lie down")

func bull():
	var got := scene("caribou",[[Vector2(4700,5985),1]],1)
	var e: Encounter = got[0]
	var b = got[1][0]
	check(b.definition.id=="caribou_bull","a bull")
	e.roster.hour = 12.0
	for i in 60*20: tick(e,b.point+Vector2(8,0))
	check(b.mood==Wild.CALM or b.mood==Wild.LOOK,"a bull leaves alone whoever leaves him alone")
	for i in 60*8: tick(e,b.point+Vector2(1.6,0))
	check(b.mood not in [Wild.WIND,Wild.CHARGE,Wild.DAZED],"and whoever only stands there")
	var turned := false
	for i in 60*12:
		tick(e,b.point+Vector2(1.6,0),Vector2(1,0))
		turned = turned or b.mood in [Wild.WIND,Wild.CHARGE]
	check(turned,"somebody who won't let him go is turned on")
	var cow = scene("caribou",[[Vector2(4700,5985),1]])
	turned = false
	for i in 60*12:
		tick(cow[0],cow[1][0].point+Vector2(1.6,0),Vector2(1,0))
		turned = turned or cow[1][0].alert
	check(not turned,"a cow never")

func loon():
	var got := scene("loon",[[SHORE,2]])
	var e: Encounter = got[0]
	var one = got[1][0]
	e.roster.hour = 11.0
	var off := SHORE+Vector2(-22,18)
	var out := 0
	var under := 0
	for i in 60*90:
		tick(e,off)
		out += int(not Life.wet(e,one.point))
		under += int(one.pose==Pose.HIDE)
	check(out==0,"a loon keeps to the water")
	check(under>60 and under<60*50,"and fishes (%d s of 90 under)" % (under/60))
	check(not motion.clear_spot(one.point,0),"where nobody walks")
	for i in 60*30:
		if one.mood!=Wild.HIDDEN: break
		tick(e,off)
	for i in 60*3: tick(e,off)
	var before: Vector2 = one.point
	var from: Vector2 = SHORE
	for i in 60*40:
		tick(e,one.point+(from-one.point).limit_length(15),Vector2(6,0))
		if one.mood==Wild.HIDDEN: break
	check(one.mood==Wild.HIDDEN and Wild.out_of_reach(one),"it goes under when somebody comes running")
	before = one.point
	for i in 60*18:
		tick(e,from)
		if one.mood!=Wild.HIDDEN: break
	check(one.mood!=Wild.HIDDEN and one.point.distance_to(before)>5,"and comes up somewhere else (%.0f m)" % one.point.distance_to(before))

func night_calls():
	var places := [[11,Vector2(0,0),0],[22,Vector2(300,0),1],[33,Vector2(520,200),2],[44,Vector2(5000,0),3]]
	var heard := 0
	var last := -99.0
	var least := 999.0
	var apart := true
	for n in range(0,1500/60*4):
		for c in Life.calls(places,n):
			if c[0]==3: continue
			heard += 1
			check(Wild.by_night(c[1]/Life.HOUR),"only at night") if not Wild.by_night(c[1]/Life.HOUR) else null
			apart = apart and c[1]>last
			if c[1]>last: least = minf(least,c[1]-last)
			last = c[1]
	check(heard>14 and heard<70,"they call through the night, and not without end (%d)" % heard)
	check(apart and least>5.0,"one, and then another (%.1f s)" % least)
	check(str(Life.calls(places,90))==str(Life.calls(places,90)),"and everybody hears the same")
	# The bird that calls holds up its head for it.
	var got := scene("loon",[[SHORE,1],[SHORE+Vector2(-130,120),1]])
	var e: Encounter = got[0]
	var sang := 0
	for n in range(84,96):
		for c in Life.calls(Life.lakes(e.actors),n):
			var s = got[1][c[0]]
			e.roster.hour = c[1]/Life.HOUR
			s.mood = Wild.CALM
			sang += int(Life.calling(e,s))
	check(sang>2,"whoever calls is seen to")

func beaver():
	var got := scene("beaver",[[SHORE+Vector2(-3,3),2]])
	var e: Encounter = got[0]
	var b = got[1][0]
	var deer = settle(e,"deer",[[SHORE+Vector2(-14,22),2]])[0]
	e.roster.hour = 12.0
	var off := SHORE+Vector2(-34,-20)
	for i in 60*30: tick(e,off)
	check(b.pose==Pose.HIDE and Wild.out_of_reach(b),"by day it is in its lodge")
	e.roster.hour = 19.0
	var ashore := 0
	var swam := 0
	var wrong := 0
	for i in 60*150:
		tick(e,off)
		if b.pose==Pose.HIDE: continue
		if Life.wet(e,b.point): swam += 1
		elif Life.fits(e,b.point): ashore += 1
		else: wrong += 1
	check(swam>300 and ashore>300,"at dusk it is busy in the water and out of it (%d, %d s)" % [swam/60,ashore/60])
	check(wrong==0,"and nowhere else (%d)" % wrong)
	deer.mood = Wild.CALM
	var slapped := false
	for i in 60*8:
		tick(e,b.point+(SHORE+Vector2(-9,8)-b.point).limit_length(8),Vector2(6,0))
		if b.pose==Pose.CALL and not slapped:
			slapped = true
			check(Life.wet(e,b.point),"it slaps the water, not the ground")
			check(deer.mood in [Wild.LOOK,Wild.BOLT],"and a deer along the shore looks up")
	check(slapped,"it slaps its tail when somebody comes running")
	check(b.pose==Pose.HIDE,"and is gone")

func otter():
	var got := scene("otter",[[SHORE+Vector2(-3,3),4]])
	var e: Encounter = got[0]
	var pack: Array = got[1]
	e.roster.hour = 10.0
	var off := SHORE+Vector2(-30,26)
	var swam := 0
	var ran := 0
	var wrong := 0
	var still := 0
	var last := {}
	for i in 60*60:
		tick(e,off,Vector2(1.2,0))
		for s in pack:
			if Life.wet(e,s.point): swam += 1
			elif Life.fits(e,s.point): ran += 1
			else: wrong += 1
			if last.get(s.id,Vector2.INF).distance_to(s.point)<.001: still += 1
			last[s.id] = s.point
	check(swam>1500 and ran>1500 and wrong==0,"otters are in the water and out of it (%d, %d, %d)" % [swam/60,ran/60,wrong/60])
	check(still<60*60*4*.6,"and seldom still (%d s of 240)" % (still/60))
	check(middle(pack).distance_to(pack[0].point)<12,"and together")
	var stand := SHORE+Vector2(-10,8)
	var came := {}
	var upright := {}
	for i in 60*30:
		tick(e,stand)
		for s in pack:
			if s.point.distance_to(stand)<4: came[s.id] = true
			if s.mood==Wild.CREEP and s.pose==Pose.WATCH: upright[s.id] = true
	check(came.size()>=3 and upright.size()>=3,"they come to look at somebody who stands still (%d, %d)" % [came.size(),upright.size()])
	for i in 60*5: tick(e,stand,Vector2(6,0))
	check(pack.all(func(s): return s.pose==Pose.HIDE),"and run at them and they are gone")

func camp_jay():
	var fire := Vector2(4700,5985)
	var got := scene("camp_jay",[[fire,1]])
	var e: Encounter = got[0]
	var j = got[1][0]
	for i in 60*12: tick(e,fire+Vector2(20,-20),Vector2(1,0))
	check(j.point.distance_to(fire)>12,"it keeps to the trees while nobody rests")
	var seat := fire+Vector2(2,0)
	var flew := false
	for i in 60*22:
		tick(e,seat)
		flew = flew or j.pose==Pose.FLY
	check(flew and j.point.distance_to(seat)<4.5,"it comes to whoever sits by the fire (%.1f m)" % j.point.distance_to(seat))
	# Walking by one is no blow.
	j.mood = Wild.CALM
	j.point = seat+Vector2(1.0,0)
	e.player.facing = Vector2.RIGHT
	motion.point = seat
	e.roster.clock = 100.0
	e.contact(Vector2.RIGHT,DT,false)
	check(e.engaged==null,"nobody strikes it by walking into it")
	for i in 60:
		e.roster.clock += DT
		motion.point = seat
		e.contact(Vector2.RIGHT,DT,false)
	check(e.engaged==j,"but by going for it they do")
	var p = e.player
	p.health = p.vitality
	j.health = 3
	e.blow(j,false,"",0)
	while j.health==3: e.blow(j,false,"",0)
	check(is_equal_approx(p.health,p.vitality*(j.health/3.0)),"what they do to it happens to them (%d of 3, %.0f)" % [j.health,p.health])
	p.health = p.vitality
	j.health = 1
	while j.health==1: e.pierce(j,1.0)
	check(p.health<p.vitality*.7+1,"with an arrow as well")

# Placed as they will be, by markers on a tile, in a world that is lived in.
func on_tiles():
	var map = World.Encounter.Map.shared()
	var were: Array = map.dens.duplicate()
	# Without those that live up the lakes, so that the ones counted are these.
	map.dens.assign(were.filter(func(d): return d.creature not in ["caribou","loon","beaver","otter","camp_jay"]))
	var add := func(id: String,name: String,at: Vector2,count: int,mix := ""):
		map.dens.append({"tile":map.key_at(at),"name":name,"creature":id,"count":count,"variant":mix,"at":at})
	for d in 4:
		add.call("caribou","Herd %d" % d,HERD[d][0],HERD[d][1],"caribou: 8, caribou_bull: 1")
	add.call("loon","Loon",SHORE,2)
	add.call("beaver","Lodge",SHORE+Vector2(-3,3),2)
	add.call("otter","Holt",SHORE+Vector2(-6,9),4)
	add.call("camp_jay","Jay",Vector2(4836,5870),1)
	var w = World.new(Motion.new())
	map.dens.assign(were)
	w.habitat.populate()
	w.join("Ash",2)
	var g = w.people.Ash
	var mine := func(kind): return w.habitat.actors.filter(func(s): return s.definition.kind==kind)
	var herd: Array = mine.call("caribou")
	check(herd.size()==45 and herd.any(func(s): return s.definition.id=="caribou_bull"),"four dens are one herd, with bulls in it")
	w.clock.hour = 15.45
	g.fight.motion.point = Vector2(4836,5870)
	var passed := {}
	for i in 60*100:
		g.fight.player.health = g.fight.player.vitality
		w.clock.hour = 15.45+i*DT/Life.HOUR
		w.step()
		for s in herd:
			if s.point.distance_to(Vector2(4836,5870))<30: passed[s.id] = true
	check(passed.size()>=43,"on a server the herd goes by as well (%d of 45)" % passed.size())
	var jay = mine.call("camp_jay")[0]
	check(jay.point.distance_to(g.fight.motion.point)<5,"and the jay has come (%.1f m)" % jay.point.distance_to(g.fight.motion.point))
	w.clock.hour = 19.0
	g.fight.motion.point = SHORE+Vector2(-18,14)
	var looked := false
	for i in 60*30:
		g.fight.player.health = g.fight.player.vitality
		w.step()
		looked = looked or mine.call("otter").any(func(s): return s.point.distance_to(g.fight.motion.point)<4)
	for kind in ["loon","beaver","otter"]:
		var all: Array = mine.call(kind)
		check(all.all(func(s): return not s.asleep and Life.fits(w.habitat,s.point) and s.point.distance_to(SHORE)<45),"%s are at their shore" % kind)
	check(mine.call("loon").all(func(s): return Life.wet(w.habitat,s.point)),"the loons on the water")
	check(looked,"and the otters have come to look")
	# Whoever strikes the jay down goes down as well, and the world knows of it.
	var p = g.fight.player
	p.health = p.vitality
	jay.health = 1
	jay.definition = jay.definition.duplicate()
	jay.definition.health = 1
	while jay.health>0: g.fight.pierce(jay,1.0,"Ash",w.tick)
	check(p.health<=0,"who kills a jay goes down with it")
	for i in 30: w.step()
	check(p.health<=0,"and lies there")

# What a step of the world costs with the whole herd up, beside the same with nobody.
func cost():
	var w = World.new(motion)
	w.join("Ash",2)
	var g = w.people.Ash
	var spent := []
	for herd in [false,true]:
		if herd:
			settle(w.habitat,"caribou",HERD)
		w.clock.hour = 15.75
		g.fight.motion.point = Vector2(4836,5870)
		var times := []
		for i in 900:
			g.fight.player.health = g.fight.player.vitality
			var t := Time.get_ticks_usec()
			w.step()
			if i>=300: times.append(Time.get_ticks_usec()-t)
		times.sort()
		spent.append([times[300],times[570]])
	var up: int = w.habitat.roster.list.filter(func(s): return s.definition.kind=="caribou").size()
	print("  a step with one traveller: %d us, 95th %d; with %d caribou up: %d us, 95th %d" % [spent[0][0],spent[0][1],up,spent[1][0],spent[1][1]])
	check(up>=40,"the herd is up (%d)" % up)
	check(spent[1][0]-spent[0][0]<2500,"and costs little")
