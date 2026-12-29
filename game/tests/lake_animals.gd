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
const WAY := [[4700.0,5985.0],[4830.0,5877.0],[4990.0,5741.0]]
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
	for part in [data,caribou,bull,cost]:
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
