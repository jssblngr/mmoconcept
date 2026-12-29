# SPOILERS (docs/teachers.md). The pool on the hill and the light it lends:
# every condition by itself, midnight, no moon, others' torches, two at once,
# signing out, old and spoilt saves, a client that cheats, what is sent, the
# keeper's one line, and that an empty place costs nothing.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/moonlight.gd
extends SceneTree

const Abilities = preload("res://abilities.gd")
const PoolView = preload("res://moonpool_view.gd")
const Voices = preload("res://voices.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Moonlight = preload("res://moonlight.gd")
const Moonpool = preload("res://moonpool.gd")
const Protocol = preload("res://protocol.gd")
const Residents = preload("res://residents.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Services = preload("res://services.gd")
const Clock = preload("res://clock.gd")
const Training = preload("res://training.gd")
var w
var pool: Vector2
var failures := 0
var checks := 0
var number := 0
var evening := 400.0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run_all.call_deferred()

func run_all():
	var m := Motion.new()
	m.index_map()
	w = World.new(m,"user://trial")
	pool = w.pool.centre
	place(m)
	gift()
	conditions()
	tries()
	keeper()
	others()
	midnight()
	signing_out()
	saves()
	dishonest()
	sent()
	asked()
	taught()
	farther()
	own()
	town()
	cost()
	await solo()
	print("Moonlight checks ",checks,", failures ",failures)
	quit(1 if failures else 0)

# The world at an hour of a night, so many nights on, under a moon so many days old.
func at(hour: float,night:=0,moon:=14.0):
	w.clock.hour = hour
	w.clock.moon = moon
	w.clock.day = evening+night+hour/24.0+(1.0 if hour<12.0 else 0.0)

func come(who: String,to: Vector2):
	check(w.join(who,w.people.size()+2)=="","join "+who)
	var g = w.people[who]
	put(g,to)
	return g

func put(g,to: Vector2):
	g.fight.motion.storey = 0
	g.fight.motion.point = to
	g.halt()

func wait(seconds: float):
	for i in int(seconds*60):
		w.step()

# The pool alone, without the rest of the world: for the many tries.
func soak(seconds: float):
	for i in int(seconds*60):
		w.tick += 1
		w.steep()

func act(g,verb: String,id:="",key:="") -> Dictionary:
	number += 1
	return w.action(g,number,verb,id,key)

func lit(g) -> bool:
	return g.book.moon.left>0

func said(g,line: String) -> bool:
	return g.fight.events.any(func(e): return line in str(e))

# Back as if they had never been in it.
func dry(g):
	g.book.moon = Moonlight.blank()
	g.fight.events.clear()
	w.pool.bathing.erase(g.who)
	w.pool.eggs = 0.0

# ----------------------------------------------------------------

func place(m):
	check(w.pool.present(),"there is a pool")
	var stood := 0
	for i in 24:
		for far: float in [0.0,.5,1.0,1.3,1.55]:
			var p := pool+Vector2.from_angle(i*TAU/24)*far
			check(m.clear_spot(p),"it can be stood in at %s" % (p-pool))
	# And walked into from every side.
	var g = come("Walker",pool+Vector2(0,-4))
	for i in 12:
		var from := pool+Vector2.from_angle(i*TAU/12)*2.6
		if not m.clear_spot(from):
			continue
		put(g,from)
		for k in 240:
			if g.fight.motion.point.distance_to(pool)<.2:
				break
			w.steer(g,g.sequence+1,g.fight.motion.point.direction_to(pool)*.6,true)
			w.step()
		stood += int(g.fight.motion.point.distance_to(pool)<.2)
	check(stood>=9,"and waded into from nearly every side (%d of 12)" % stood)
	w.leave("Walker")
	w.people.erase("Walker")
	# Its keeper goes round it and never through it.
	var spots: Dictionary = w.folk.spots
	var round_: Array = [Residents.PEOPLE.moonwright.home]
	for hours in w.folk.lives.moonwright.hours:
		check(hours.get("potter",0.0)==0,"the keeper has places of their own")
		for name in hours.spots:
			if name!="home":
				round_.append(spots[name].at)
	for a: Vector2 in round_:
		for b: Vector2 in round_:
			check(Geometry2D.get_closest_point_to_segment(pool,a,b).distance_to(pool)>1.46,"the keeper’s way from %s to %s stays dry" % [a,b])

func gift():
	at(23.0)
	var g = come("Mara",pool)
	wait(4)
	check(w.pool.eggs>.15 and w.pool.climbed("Mara")==0,"first only the eggs (%.2f)" % w.pool.eggs)
	check(Moonlight.shown(g.book,w.pool.climbed("Mara")).is_empty(),"and nothing on them yet")
	wait(5)
	check(w.pool.climbed("Mara")>.03,"but soon there is (%.2f)" % w.pool.climbed("Mara"))
	# Both go on rising to the end, or people take the eggs for all there is.
	for i in 6:
		var had := [w.pool.eggs,w.pool.climbed("Mara")]
		wait(5)
		check(w.pool.eggs-had[0]>.05 and w.pool.climbed("Mara")-had[1]>.12,"after %d seconds there is more to see on both (%s, %.2f, %.2f)" % [14+i*5,had,w.pool.eggs,w.pool.climbed("Mara")])
	check(not lit(g) and not said(g,Moonlight.POOL.given),"and it is not theirs yet")
	wait(3)
	check(lit(g) and said(g,Moonlight.POOL.given),"then it is on them, and the log says so")
	check(g.fight.events.filter(func(e): return Moonlight.POOL.given in str(e)).size()==1,"once")
	check(Moonlight.level(g.book)==1.0,"all the way up")
	var left: float = g.book.moon.left
	put(g,pool+Vector2(0,-30))
	wait(60)
	check(absf(left-g.book.moon.left-60)<1.5,"it runs down by the second (%.1f)" % (left-g.book.moon.left))
	check(w.pool.eggs==0 and not w.pool.busy(),"and the pool is asleep again")
	# Not while there is some left, and then as often as they like.
	put(g,pool)
	wait(g.book.moon.left-7)
	check(w.pool.eggs==0 and Moonlight.level(g.book)<.6 and Moonlight.level(g.book)>.3,"at the end it sinks, and the pool does nothing for it (%.2f)" % Moonlight.level(g.book))
	put(g,pool+Vector2(0,-5))
	wait(9)
	check(not lit(g) and Moonlight.shown(g.book).is_empty(),"and is gone")
	for time in 2:
		put(g,pool)
		wait(44)
		check(lit(g) and g.book.moon.left>Moonlight.GIFT.lasts-8,"whoever gets in again has it again")
		g.book.moon.left = 0.0
		put(g,pool+Vector2(0,-5))
		wait(5)
	put(g,pool)
	wait(66)
	# The day ends it.
	at(12.0,1)
	wait(2)
	check(not lit(g),"by day nothing is left of it")
	w.leave("Mara")
	w.people.erase("Mara")

func conditions():
	at(23.0)
	var g = come("Thorn",pool)
	var tried := func(label: String,wanted:=false):
		dry(g)
		soak(44)
		check(lit(g)==wanted,label)
		dry(g)
	tried.call("with everything as it should be",true)
	# Where.
	for p: Vector2 in [Vector2(1.7,0),Vector2(0,-1.8),Vector2(-1.8,0)]:
		put(g,pool+p)
		tried.call("not from the edge, %s" % p)
	check(Moonlight.POOL.reach>PoolView.WIDE and Moonlight.POOL.reach<PoolView.WIDE+.15,"as far as the water goes, and hardly farther")
	for i in 8:
		put(g,pool+Vector2.from_angle(i*TAU/8)*PoolView.WIDE)
		tried.call("but anywhere in the water, up to the rim (%d)" % i,true)
	put(g,pool)
	# When.
	for hour in [12.0,18.0,20.0,20.4,5.3,6.0]:
		at(hour)
		tried.call("not at %.1f" % hour)
	for hour in [20.6,21.1,0.5,3.0,5.1]:
		at(hour)
		tried.call("at %.1f" % hour,true)
	# Under what moon. New is three days and a half of twenty-eight.
	for age in [0.0,1.0,1.7,26.4,27.5]:
		at(23.0,0,age)
		tried.call("no moon at all, %.1f days" % age)
	for age in [1.9,4.0,7.0,21.0,26.0]:
		at(23.0,0,age)
		tried.call("any other, %.1f days" % age,true)
	at(23.0)
	# With what in their hands.
	g.book.add("torch")
	for hand in ["Left","Right"]:
		g.book.hold("torch",hand)
		tried.call("not with a torch in the %s hand" % hand.to_lower())
	g.book.hold("torch","")
	tried.call("a torch in the satchel is no matter",true)
	g.book.profession = "Healer"
	g.book.show_stone(true)
	tried.call("not with an ember in the hand")
	g.book.dark = true
	tried.call("nor with a dark one")
	g.book.dark = false
	g.book.show_stone(false)
	tried.call("an ember put by is no matter",true)
	g.book.profession = "Fighter"
	tried.call("a Fighter as well",true)
	# Standing still.
	dry(g)
	for i in 70*60:
		w.steer(g,g.sequence+1,Vector2.from_angle(i*.05)*.35,true)
		w.step()
	check(g.fight.motion.point.distance_to(pool)<2.2 and not lit(g) and w.pool.climbed("Thorn")==0,"not while walking about in it")
	put(g,pool)
	dry(g)
	wait(33)
	var before: float = w.pool.climbed("Thorn")
	put(g,pool+Vector2(.6,0))
	wait(.9)
	check(w.pool.climbed("Thorn")==before,"a step to the side only holds it up (%.2f, %.2f)" % [before,w.pool.climbed("Thorn")])
	wait(4)
	check(w.pool.climbed("Thorn")>before+.08,"and it goes on")
	put(g,pool)
	dry(g)
	wait(35)
	g.fight.motion.point += Vector2(.03,0)
	wait(8)
	check(lit(g),"being nudged a little is no matter")
	# Alive.
	dry(g)
	g.fight.player.health = 0
	tried.call("not somebody who has fallen")
	g.fight.player.health = 100
	# On the ground there, and not on another floor.
	g.fight.motion.storey = 1
	tried.call("nor on another floor")
	g.fight.motion.storey = 0
	# Stepping out and in again.
	dry(g)
	wait(30)
	put(g,pool+Vector2(3,0))
	var held: float = w.pool.bathing.Thorn[0]
	wait(5)
	check(absf(held-w.pool.bathing.Thorn[0]-10)<.2,"walking out lets it sink, twice as fast as it came (%.1f, %.1f)" % [held,w.pool.bathing.Thorn[0]])
	wait(12)
	check(w.pool.eggs==0,"until it is dark (%.2f)" % w.pool.eggs)
	put(g,pool)
	wait(36)
	check(not lit(g),"and begins again")
	w.leave("Thorn")
	w.people.erase("Thorn")

# It answers whoever is nearly right: the eggs come up a little, and shrink back.
func tries():
	at(23.0)
	var g = come("Hazel",pool)
	g.book.add("torch")
	var watch := func(seconds: float) -> Array:
		var out := [0.0,0,0]     # how bright at the most, how often, how many steps dark
		var before := 0.0
		for i in int(seconds*60):
			w.tick += 1
			w.steep()
			out[0] = maxf(out[0],w.pool.eggs)
			out[1] += int(before<=0 and w.pool.eggs>0)
			out[2] += int(w.pool.eggs<=0)
			before = w.pool.eggs
		return out
	var nothing := func(label: String):
		dry(g)
		var out: Array = watch.call(30)
		check(out[0]==0,"%s, nothing at all (%s)" % [label,out])
	var answers := func(label: String):
		dry(g)
		check(watch.call(2.5)[0]==0,"%s: not at once" % label)
		var out: Array = watch.call(28)
		check(out[0]>.55 and out[0]<.66 and out[1]==4 and out[2]>28*60*.35,"%s: part of the way, and back, every seven seconds (%s)" % [label,out])
		check(not lit(g) and w.pool.climbed("Hazel")==0,"%s: and no more than that" % label)
	g.book.hold("torch","Left")
	answers.call("a torch in the hand")
	put(g,pool+Vector2(0,PoolView.WIDE))
	answers.call("at the rim")
	put(g,pool+Vector2(0,1.9))
	nothing.call("beside the water")
	put(g,pool)
	for hour in [12.0,20.0]:
		at(hour)
		nothing.call("at %.0f" % hour)
	at(23.0,0,0.5)
	nothing.call("without a moon")
	at(23.0)
	g.fight.player.health = 0
	nothing.call("fallen")
	g.fight.player.health = 100
	g.book.hold("torch","")
	g.book.profession = "Healer"
	g.book.show_stone(true)
	answers.call("an ember in the hand")
	g.book.dark = true
	answers.call("a dark one")
	g.book.dark = false
	g.book.show_stone(false)
	# Somebody else's.
	var b = come("Moss",pool+Vector2(6,0))
	b.book.add("torch")
	b.book.hold("torch","Right")
	answers.call("somebody’s torch close by")
	put(g,pool+Vector2(3,0))
	nothing.call("a torch, and nobody in the water")
	put(g,pool)
	# And put away in the middle of it, it goes on from there.
	b.book.hold("torch","")
	dry(g)
	soak(44)
	check(lit(g),"with the light put away it comes")
	var had: Array = watch.call(20)
	check(had[2]>17*60,"and with some of it on them it asks for nothing (%s)" % [had])
	for who in ["Hazel","Moss"]:
		w.leave(who)
		w.people.erase(who)

# The keeper's night lines begin and end with it, and nobody else's do.
func keeper():
	var rng := RandomNumberGenerator.new()
	var hint := "from inside the pool"
	for hour in [12.0,19.0,20.4,20.6,21.5,2.0,5.1,5.3,7.0]:
		var book := Wardrobe.new()
		book.bind(w.guest().fight)
		var heard := false
		for i in 60:
			book.greeted.erase("moonwright")
			heard = heard or hint in Voices.greeting(book,"moonwright","",{"hour":hour},rng)
		check(heard==Moonlight.nightfall(hour) and heard==(hour>20.5 or hour<5.2),"at %.1f the keeper %s it" % [hour,"says" if heard else "doesn’t say"])
	var seen := false
	for i in 60:
		var other := Wardrobe.new()
		other.bind(w.guest().fight)
		seen = seen or Voices.greeting(other,"host","",{"hour":20.6},rng) in Voices.VOICES.greetings.host.night
	check(not seen,"for everybody else it is still dusk")

func others():
	at(23.0)
	var a = come("Aster",pool+Vector2(-.6,0))
	var b = come("Briar",pool+Vector2(.6,0))
	wait(66)
	check(lit(a) and lit(b),"two at once, and both have it")
	dry(a)
	dry(b)
	var tried := func(label: String,wanted: bool):
		dry(a)
		soak(66)
		check(lit(a)==wanted,label)
	b.book.add("torch")
	b.book.hold("torch","Left")
	put(b,pool+Vector2(8,0))
	tried.call("somebody’s torch close by spoils it",false)
	put(b,pool+Vector2(0,11))
	tried.call("further off it doesn’t",true)
	put(b,pool+Vector2(5,0))
	b.book.hold("torch","")
	tried.call("nor does somebody with nothing lit",true)
	b.book.profession = "Healer"
	b.book.show_stone(true)
	tried.call("an ember spoils it as well",false)
	b.book.dark = true
	tried.call("a dark one doesn’t",true)
	b.book.dark = false
	b.book.show_stone(false)
	Moonlight.give(b.book,w.clock.day)
	tried.call("nor does the same light on somebody else",true)
	# Running past with a torch costs what the water had, and not the evening.
	dry(a)
	wait(35)
	var so_far: float = w.pool.bathing.Aster[0]
	b.book.hold("torch","Left")
	wait(3)
	b.book.hold("torch","")
	check(absf(so_far-w.pool.bathing.Aster[0]-6)<.2 and not lit(a),"a torch that goes by puts it back a little (%.1f, %.1f)" % [so_far,w.pool.bathing.Aster[0]])
	wait(40)
	check(lit(a),"and it comes again")
	# Whoever goes away takes what they had with them.
	dry(a)
	dry(b)
	put(b,pool+Vector2(.6,0))
	wait(30)
	w.leave("Briar")
	wait(.1)
	check(not w.pool.bathing.has("Briar"),"nobody who has left goes on standing in it")
	w.people.erase("Briar")
	w.leave("Aster")
	w.people.erase("Aster")

func midnight():
	at(23.95)
	var g = come("Night",pool)
	wait(30)
	at(0.05)
	wait(34)
	check(lit(g),"midnight in the middle of it is nothing")
	var night: int = g.book.moon.night
	wait(5)
	check(night==Moonlight.night_of(evening+23.0/24),"and the small hours belong to the evening before")
	at(4.9)
	wait(3)
	check(lit(g),"it is still on them just before dawn")
	at(22.0,1)
	wait(1.5)
	check(not lit(g),"but not the next evening")
	w.leave("Night")
	w.people.erase("Night")

func signing_out():
	at(22.0)
	var g = come("Reed",pool)
	wait(80)
	check(lit(g),"glowing")
	var left: float = g.book.moon.left
	w.leave("Reed")
	check(not w.people.has("Reed"),"gone")
	wait(30)
	g = come("Reed",pool+Vector2(0,-20))
	check(absf(g.book.moon.left-left)<1.1 and left<Moonlight.GIFT.lasts-10,"back the same night with what was left (%.0f, %.0f)" % [left,g.book.moon.left])
	put(g,pool)
	wait(40)
	check(g.book.moon.left<left-38 and w.pool.eggs==0,"and the pool gives no more for having been away")
	w.leave("Reed")
	at(22.0,1)
	g = come("Reed",pool+Vector2(0,-20))
	wait(1.1)
	check(not lit(g) and g.book.moon.night!=Moonlight.NEVER,"nothing is left of it a night later, but it has been")
	w.leave("Reed")
	w.people.erase("Reed")
	# A server that stops without a word loses a quarter of a minute at most.
	at(22.0,2)
	g = come("Reed",pool)
	wait(120)
	var on_disk = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Reed")))
	check(on_disk.has("moon") and on_disk.moon.left-g.book.moon.left<=15.5 and on_disk.moon.left>=g.book.moon.left-.1,"what is saved keeps up (%.0f, %.0f)" % [on_disk.moon.left,g.book.moon.left])
	w.leave("Reed")
	w.people.erase("Reed")

func reread(record: Dictionary) -> Wardrobe:
	var book := Wardrobe.new()
	book.bind(w.guest().fight)
	var text := JSON.stringify(record,"",true,true)
	var data = JSON.parse_string(text)
	check(book.archive.valid(data,Wardrobe.ITEMS,Wardrobe.LESSONS),"such a save opens")
	book.restore_record(data)
	return book

func saves():
	at(23.0)
	var g = come("Fern",pool+Vector2(0,-20))
	wait(1)
	g.book.save()
	var plain: Dictionary = g.book.record()
	check(not plain.has("moon"),"nothing is written for whoever has never been")
	check(Moonlight.bare(reread(plain).moon),"and an old save has never been")
	Moonlight.give(g.book,w.clock.day)
	g.book.moon.left = 93.5
	var kept: Dictionary = g.book.record()
	var again := reread(kept)
	check(again.moon.night==g.book.moon.night and again.moon.left==93.5 and again.moon.told==false,"what is written comes back")
	for spoilt in [null,7,"night",[],{},{"night":3},{"night":-4,"left":10,"told":false},{"night":3,"left":-1,"told":false},{"night":3,"left":1e9,"told":true},{"night":"3","left":1,"told":true},{"night":3,"left":1,"told":1}]:
		var bad: Dictionary = kept.duplicate(true)
		bad.moon = spoilt
		check(Moonlight.bare(reread(bad).moon),"a spoilt one is as if it had never been (%s)" % [spoilt])
	w.leave("Fern")
	w.people.erase("Fern")

func dishonest():
	at(23.0)
	var g = come("Sly",pool)
	var before: Dictionary = g.book.moon.duplicate()
	for ask in [["moon","","on"],["pool","","on"],["glow","moonlight","on"],["answer","moonwright","moonlight"],["wear","moonlight","on"],["find","",""],["work","moonpool","begin"],["ledger","Moonlight","train"]]:
		act(g,ask[0],ask[1],ask[2])
	check(g.book.moon==before,"nothing a client can say brings it")
	# As many messages as they like, and headings that lie about standing still.
	for i in 30*60:
		for k in 3:
			w.steer(g,g.sequence+1,Vector2.ZERO,true)
		w.step()
	check(not lit(g),"nor does saying a great deal bring it sooner")
	wait(30)
	check(lit(g),"it takes as long as it takes")
	# Taking out a torch while it is on them is no way to keep it.
	var left: float = g.book.moon.left
	for i in 6:
		act(g,"wear","torch","left")
		wait(1)
		act(g,"wear","torch","off")
		wait(1)
	check(absf(left-g.book.moon.left-12)<1.5,"and nothing they do makes it last")
	w.leave("Sly")
	w.people.erase("Sly")

func frame(viewer) -> Array:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(w.snapshot(viewer),w.habitat.actors),w.habitat.actors)

func size_of(viewer) -> int:
	return Protocol.encode_snapshot(w.snapshot(viewer),w.habitat.actors).size()

func sent():
	at(23.0)
	var a = come("Mica",pool)
	var b = come("Pearl",pool+Vector2(6,0))
	wait(.5)
	var told := frame(b)
	check(told.size()>13 and told[13]==0.0 and told[1].Mica[36]==[],"nothing is told of a pool asleep")
	var quiet := size_of(b)
	wait(32)
	told = frame(b)
	check(told[13]>.8 and told[1].Mica[36].size()==3 and not told[1].Mica[36][2] and absf(told[1].Mica[36][0]-w.pool.climbed("Mica"))<.01,"somebody near sees the eggs and how far it has climbed")
	check(size_of(b)-quiet==3,"which is three bytes (%d)" % (size_of(b)-quiet))
	wait(20)
	told = frame(b)
	check(told[1].Mica[36][0]==1.0 and absf(told[1].Mica[36][1]-Moonlight.GIFT.reach)<.06,"and then that it is all over them, and how far it reaches")
	check(frame(a)[1].Mica[36]==told[1].Mica[36],"and so do they")
	check(told[1].Pearl[36]==[],"and that nothing is on whoever only watched")
	# With a mantle, a dark ember and colours of their own, which share those bytes.
	a.book.worn.Mantle = "tide"
	a.book.profession = "Healer"
	a.book.stone = true
	a.book.dark = true
	a.book.guise = Wardrobe.Guise.tidy("human_m",[1,1,1,1,0,0,0,0,0,0])
	told = frame(b)
	var row: Array = told[1].Mica
	check(row[9]=="tide" and row[15]=="Healer" and row[35] and row[36][0]==1.0 and row[34]==a.book.shown_guise(),"nothing else in the row is disturbed")
	a.book.worn.Mantle = ""
	a.book.profession = "Traveller"
	a.book.stone = false
	a.book.dark = false
	check(not str(a.book.view()).to_lower().contains("moon"),"a client’s own record says nothing of it")
	put(b,pool+Vector2(80,0))
	check(not frame(b)[1].has("Mica") and frame(b)[13]==0.0,"nobody far off is told")
	# The one question that can be asked of a place.
	var p: Vector2 = a.fight.motion.point
	check(w.moonlit(p+Vector2(3,0)) and w.moonlit(p+Vector2(0,-Moonlight.GIFT.reach+.2)),"what is near them is lit by it")
	check(not w.moonlit(p+Vector2(Moonlight.GIFT.reach+.3,0)) and not w.moonlit(p+Vector2(2,0),1),"what is further off is not, nor another floor")
	a.book.moon.left = 3.0
	check(not w.moonlit(p+Vector2(3,0)),"nor by the last of it")
	a.book.moon.left = 0.0
	a.book.hold("torch","Left")
	check(not w.moonlit(p+Vector2(1,0)),"and a torch is not moonlight")
	for who in ["Mica","Pearl"]:
		w.leave(who)
		w.people.erase(who)

func asked():
	at(23.0)
	var g = come("Jet",pool)
	g.book.visits.append("moonwright")
	var keeper: Vector2 = Residents.PEOPLE.moonwright.place
	var near := pool.lerp(keeper,.4)
	put(g,near)
	var meet := func() -> String: return act(g,"meet","moonwright").get("message","")
	check(meet.call()!=Moonlight.POOL.scolds,"the keeper has nothing to say before")
	act(g,"bye")
	put(g,pool)
	wait(66)
	check(lit(g),"in it")
	put(g,near)
	at(0.5)
	check(meet.call()==Moonlight.POOL.scolds,"the same night, after midnight, they have")
	check(meet.call()!=Moonlight.POOL.scolds,"once")
	for topic in Residents.PEOPLE.moonwright.topics:
		check(not act(g,"answer","moonwright",topic).get("message","").contains("goose"),"and nothing else is said of it")
	# Too late the next night, and for somebody they have never met.
	g.book.moon = Moonlight.blank()
	g.book.moon.night = Moonlight.night_of(w.clock.day)
	at(23.0,1)
	check(meet.call()!=Moonlight.POOL.scolds,"by the next night it has been forgotten")
	Moonlight.give(g.book,w.clock.day)
	g.book.visits.erase("moonwright")
	check(meet.call()==Moonlight.POOL.scolds,"and it is the first thing a stranger hears")
	check("moonwright" in g.book.visits,"who is a stranger no more")
	w.leave("Jet")
	w.people.erase("Jet")

# What the keeper teaches, and to whom.
func taught():
	at(23.0)
	var skill: String = Moonlight.LESSON.skill
	var place: Dictionary = Moonlight.LESSON.place
	check(place.moon>place.earth and place.moon>place.sun and place.values().all(func(v): return v>=.25 and v<=.45),"close to the middle, a little towards the Moon (%s)" % [place])
	for role in ["Traveller","Fighter","Healer"]:
		var g = come("Pupil",pool+Vector2(-1.2,0))
		g.book.profession = role
		g.book.visits.append("moonwright")
		# Not a word of it before, to a client that asks either.
		var met: Dictionary = act(g,"meet","moonwright")
		check(met.offers.is_empty() and not met.message.to_lower().contains("lesson"),"%s: the keeper offers nothing before" % role)
		var plain: Dictionary = act(g,"answer","moonwright","nonsense")
		for key in [skill,"progress"]:
			check(act(g,"answer","moonwright",key)==plain,"%s: and gives nothing away to one who asks for %s" % [role,key])
		check(not g.book.materials.has(skill),"%s: nor any lessons" % role)
		for i in 20:
			var said_: String = act(g,"meet","moonwright").message
			check(not said_.contains(Training.COURSES.moonwright.lines.done) and Training.COURSES.moonwright.remarks.all(func(r): return r[1]!=said_),"%s: nor lets it slip" % role)
		Moonlight.give(g.book,w.clock.day)
		met = act(g,"meet","moonwright")
		check(met.message==Moonlight.POOL.scolds and met.offers.any(func(o): return o[0]==skill and o[1].begins_with(Training.title(skill))),"%s: afterwards they scold, and teach" % role)
		act(g,"answer","moonwright",skill)
		check(g.book.materials.get(skill)==4 and act(g,"ledger",skill,"train").is_empty() and g.book.focus==skill,"%s: anybody may commit to it" % role)
		check(act(g,"answer","moonwright","progress").message.begins_with(Training.COURSES.moonwright.remarks[0][1]),"%s: and ask how they are doing" % role)
		var other: Array = Training.COURSES.moonwright.remarks
		# Every rank is worth having.
		var had := [Moonlight.lasts(g.book),float(Moonlight.GIFT.reach)]
		check(had==[float(Moonlight.GIFT.lasts),float(Moonlight.GIFT.reach)],"%s: the first gift is the same for everybody" % role)
		for rank in range(1,10):
			if g.book.materials[skill]<rank:
				var fresh: String = act(g,"answer","moonwright","progress").message
				check(fresh.ends_with(Training.COURSES.moonwright.lines.fresh),"%s: the pages run out" % role)
				act(g,"answer","moonwright",skill)
				act(g,"ledger",skill,"train")
			g.book.absorb(Training.threshold(rank)-g.book.lessons[skill])
			var now := [Moonlight.lasts(g.book),float(Moonlight.GIFT.reach)]
			check(Moonlight.ranks(g.book)==rank and now[0]==had[0]+20 and now[1]==had[1],"%s: rank %d lasts longer, and that is all (%s)" % [role,rank,now])
			had = now
		check(had[0]==300,"%s: five minutes at the most" % role)
		check(not Moonlight.owns(g.book) and not g.book.view().has("light") and act(g,"light","","on").is_empty() and not g.book.moon.on,"%s: with nine there is nothing more to it" % role)
		for line in other.filter(func(r): return r[0]<10).map(func(r): return r[1])+Training.COURSES.moonwright.lines.values()+Training.COURSES.moonwright.skills.values():
			for word in ["more thing","not ready","isn’t ready","one day","yourself","alone","spell","without the pool","don’t need"]:
				check(not word in line.to_lower(),"nobody hints that there might be more (%s)" % line)
		check(said(g,Training.title(skill)+" lesson completed."),"%s: the log calls it by its name" % role)
		if role=="Fighter":
			# Kept, and an older game would leave such a traveller alone.
			g.book.save()
			var kept: Dictionary = g.book.record()
			check(kept.version>17 and Moonlight.ranks(reread(kept))==9,"the lesson is kept")
			var told: Dictionary = g.book.view()
			check(skill in told.known and not told.has("lessons"),"their own ledger names it, and counts nothing")
			# Taken out again by Ommet, but they have still been in the pool.
			g.book.glints = 99
			g.book.unlearn()
			check(Moonlight.ranks(g.book)==0 and Moonlight.been(g.book),"unpicked like any other, and the keeper still knows them")
		w.leave("Pupil")
		w.people.erase("Pupil")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Pupil")))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Pupil")+".bak"))

# The pool itself, for somebody who has trained.
func farther():
	at(23.0)
	var a = come("Lark",pool)
	var b = come("Wren",pool+Vector2(5,0))
	a.book.lessons[Moonlight.LESSON.skill] = Training.threshold(9)
	a.book.starts[Moonlight.LESSON.skill] = 0
	wait(44)
	check(absf(a.book.moon.left-300)<6,"the pool gives them more")
	check(absf(frame(b)[1].Lark[36][1]-Moonlight.GIFT.reach)<.06,"and nothing about it looks different to others")
	for who in ["Lark","Wren"]:
		w.leave(who)
		w.people.erase(who)

# From the tenth lesson on it is theirs.
func master(who: String,ranks:=10,role:="Fighter"):
	var g = come(who,pool+Vector2(0,-30))
	g.book.profession = role
	# Learned as anybody learns it, so that the archive will take it.
	var skill: String = Moonlight.LESSON.skill
	g.book.lessons[skill] = Training.threshold(ranks)
	g.book.materials[skill] = ranks
	g.book.starts[skill] = ranks-Training.batch(role,skill)
	g.book.practice += g.book.lessons[skill]
	g.book.moon.night = 1
	g.book.apply_training()
	g.fight.player.spirit = g.fight.player.spirit_max
	return g

func on(g) -> bool:
	return g.book.moon.on

func own():
	at(23.0)
	var g = master("Rook")
	var p = g.fight.player
	check(g.book.view().light==[false,false] and not g.book.view().light.any(func(v): return not v is bool),"the tenth lesson, and their own client is told that they can")
	# But for the news that a traveller from before may sail once more (0.91).
	var news: String = preload("res://training.gd").PEOPLES.crossing.news
	check(not said(g,"spell") and g.fight.events.all(func(e): return news in str(e)),"nobody else says a word")
	# On, and what others see.
	act(g,"light","","on")
	check(on(g) and p.cold and said(g,Moonlight.COLD.feels) and g.book.view().light==[true,true],"on, and cold")
	var b = come("Wren",pool+Vector2(4,-30))
	var row: Array = frame(b)[1].Rook[36]
	check(row[0]==1.0 and absf(row[1]-8.0)<.06,"others see it, as far as eight metres (%s)" % [row])
	check(w.moonlit(pool+Vector2(5,-30)) and not w.moonlit(pool+Vector2(8.5,-30)),"and it is moonlight")
	var other_view: Dictionary = b.book.view()
	check(not other_view.has("light") and not b.fight.player.cold,"standing in it makes nobody cold")
	# It costs half a point a second, and nothing comes back meanwhile.
	var before: float = p.spirit
	wait(20)
	check(absf(before-p.spirit-10)<.1,"twenty seconds cost ten (%.1f)" % (before-p.spirit))
	# Off again by their own hand.
	act(g,"light","","off")
	check(not on(g) and p.cold and g.book.moon.cold==Moonlight.COLD.lasts,"off, and still cold")
	before = p.spirit
	wait(33)
	check(absf(p.spirit-before-6)<.35,"Spirit comes back at a fifth of a point a second, after three seconds (%.1f)" % (p.spirit-before))
	check(p.spirit_rate>=Moonlight.COLD.returns*3,"where it was three or four times that before (%.2f)" % p.spirit_rate)
	# Never added up, only begun again.
	wait(60)
	var part: float = g.book.moon.cold
	check(part<520 and part>490,"the cold passes by the second (%.0f)" % part)
	act(g,"light","","on")
	act(g,"light","","off")
	check(g.book.moon.cold==600,"and begins again, no longer than before")
	check(g.fight.events.filter(func(e): return Moonlight.COLD.feels in str(e)).size()==1,"said to somebody warm, and not over and over")
	# To the last of it.
	p.spirit = 20
	act(g,"light","","on")
	wait(30)
	var low: Array = Moonlight.shown(g.book)
	check(on(g) and low[0]<.85 and low[0]>.5,"it sinks as Spirit runs out (%.2f)" % low[0])
	wait(11)
	check(not on(g) and p.spirit<.6 and Moonlight.shown(g.book).is_empty(),"and goes out by itself")
	act(g,"light","","on")
	check(not on(g) and said(g,Moonlight.OWN.empty),"with next to nothing left it doesn’t come")
	# The whole of the cold, and then as before.
	p.spirit = 1
	wait(598)
	check(p.cold and absf(p.spirit-119)<4 or p.cold and p.spirit==p.spirit_max,"ten minutes of it (%.0f)" % p.spirit)
	wait(5)
	check(not p.cold and g.book.moon.cold==0 and g.book.view().light==[false,false],"and it is over")
	p.spirit = 1
	wait(5)
	check(p.spirit>1+p.spirit_rate*4,"Spirit comes back as they have learned (%.1f)" % p.spirit)
	where_and_when(g,p)
	signing(g)
	gone("Rook")
	gone("Wren")
	others_too()
	ten_together()
	a_night()

# What it costs to tell somebody of ten people who all have it.
func ten_together():
	at(23.0)
	var crowd := []
	for i in 10:
		crowd.append(master("Moth"+"abcdefghij"[i]))
		put(crowd[i],pool+Vector2(0,-30)+Vector2(-2,0).rotated(i*.6)*(1+.04*i))
	for g in crowd:
		act(g,"light","","on")
	wait(1)
	check(crowd.all(on),"ten lights")
	# The very same moment with and without them: others come and go.
	var bright: int = size_of(crowd[0])
	for g in crowd:
		g.book.moon.on = false
	var dark_: int = size_of(crowd[0])
	for g in crowd:
		g.book.moon.on = true
	check(bright-dark_==20,"two bytes each (%d)" % (bright-dark_))
	print("Ten together: ",dark_," bytes, all of them alight ",bright)
	for g in crowd:
		gone(g.who)

func gone(who: String):
	w.leave(who)
	w.people.erase(who)

func where_and_when(g,p):
	p.spirit = 100
	at(12.0)
	act(g,"light","","on")
	check(not on(g) and said(g,Moonlight.OWN.day),"not by day")
	at(23.0)
	act(g,"light","","on")
	check(on(g),"by night")
	at(8.0)
	wait(1.5)
	check(not on(g) and said(g,Moonlight.OWN.dawn),"and the day puts it out")
	# In the hive it is dark at noon.
	at(12.0)
	var out: Vector2 = g.fight.motion.point
	g.fight.motion.point = Vector2(64.5*192,40*192)
	check(Moonlight.dark_enough(g.fight.motion,12.0),"under the ground it is dark at noon")
	g.fight.motion.point = out
	at(23.0)
	# While the pool's is still on them, theirs waits.
	g.fight.events.clear()
	Moonlight.give(g.book,w.clock.day)
	act(g,"light","","on")
	check(not on(g) and said(g,Moonlight.OWN.still),"not on top of the pool’s")
	g.book.moon.left = 0.0
	# In the pool with their own on they get the pool's all the same.
	p.spirit = 100
	act(g,"light","","on")
	p.health = 0
	wait(.1)
	check(not on(g),"it goes out with whoever falls")
	act(g,"light","","on")
	check(not on(g),"and the fallen light nothing")
	p.health = 100
	# No way round it for a client.
	for ask in [["light","","maybe"],["light","","ON"],["light","Moonlight",""]]:
		act(g,ask[0],ask[1],ask[2])
	check(not on(g),"nonsense does nothing")

func signing(g):
	g.fight.player.spirit = 100
	act(g,"light","","on")
	wait(5)
	w.leave("Rook")
	check(not g.book.moon.on,"signing out puts it out")
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Rook"))).moon
	check(on_disk.cold==600 and not on_disk.has("on"),"and the cold is kept (%s)" % [on_disk])
	w.people.erase("Rook")
	wait(40)
	var no: String = w.join("Rook",9)
	check(no=="","back again (%s)" % no)
	if no:
		return
	g = w.people.Rook
	check(g.book.moon.cold==600 and g.fight.player.cold,"as cold as they went, however long they were away")
	wait(30)
	check(absf(g.book.moon.cold-570)<2,"and it passes while they are here")
	# Nor does going home by the font warm anybody.
	g.fight.player.health = 0
	act(g,"return")
	check(g.fight.player.health>0 and g.fight.player.cold and g.book.moon.cold>500,"nor does departing")
	# Unpicked, the light is gone and the cold isn't.
	g.fight.player.spirit = 100
	act(g,"light","","on")
	check(on(g),"on once more")
	g.book.glints = 99
	g.book.unlearn()
	g.fight.events.clear()
	wait(1.5)
	check(not said(g,Moonlight.OWN.dawn),"at night nobody says it was the day")
	check(not on(g) and not g.book.view().has("light") and g.book.moon.cold>500,"Ommet takes it out like any lesson")

# Each kind of traveller, and what more ranks bring.
func others_too():
	at(23.0)
	for role in ["Traveller","Healer"]:
		var g = master("Finch",10,role)
		act(g,"light","","on")
		check(on(g),"%s: the same for anybody" % role)
		if role=="Healer":
			g.book.lessons.Kindling = Training.threshold(10)
			g.book.apply_training()
			check(g.fight.player.cold and g.fight.player.spirit_rate>5,"a Healer who learns stays cold")
			wait(1)
			act(g,"light","","off")
			g.fight.player.spirit = 10
			wait(13)
			check(absf(g.fight.player.spirit-12)<.4,"and has no more back than a Fighter (%.1f)" % g.fight.player.spirit)
			g.book.show_stone(true)
			check(on(g)==false and g.fight.care.equipped(g.book),"their ember is none the worse for it")
		gone("Finch")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Finch")))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Finch")+".bak"))
	var had := [INF,0.0]
	for ranks in [10,11,15,25,60,200,1000]:
		var g = master("Swift",ranks)
		var now := [Moonlight.cost(g.book),Moonlight.own_reach(g.book)]
		check(now[0]<had[0] and now[1]>had[1] and now[0]>=.35 and now[1]<=14,"%d ranks last longer and reach farther (%.2f a second, %.1f m)" % [ranks,now[0],now[1]])
		had = now
		gone("Swift")
	print("Their own light: 8.0 m at 10 ranks, and at 1,000 %.1f m for %.2f a second" % [had[1],had[0]])

# How much of a night each has light for, from dusk with all their Spirit, lit
# again as soon as there is some worth lighting. Torches must keep their worth.
func a_night():
	check(not Training.teacher("Fighter","Spirit"),"no Fighter ever has more Spirit than on the first day")
	var night := 0.0
	for i in 2400:
		night += float(Moonlight.moonlit_night(i/100.0,14.0))*2.5
	for kind in [["a Fighter with ten lessons",10,{},.27,.38],["a Fighter with forty",40,{},.27,.42],["a Fighter with three hundred",300,{},.27,.45],["a Healer of 150 ranks",10,{"Kindling":40,"Mending":40,"Stewardship":30,"Solace":10,"Endurance":20},.27,.55],["a Healer of 1,000 ranks",10,{"Kindling":250,"Mending":250,"Stewardship":240,"Wellspring":150,"Endurance":100},.27,.75]]:
		var shares := []
		for patience in [1.0,.3]:
			var g = master("Owl",kind[1],"Fighter" if kind[2].is_empty() else "Healer")
			for skill in kind[2]:
				g.book.lessons[skill] = Training.threshold(kind[2][skill])
			g.book.apply_training()
			var p = g.fight.player
			p.spirit = p.spirit_max
			var lit_for := 0.0
			var DT := .25
			for i in int(night/DT):
				if not g.book.moon.on and p.spirit>=p.spirit_max*patience-1e-3:
					g.book.moon.on = true
					Moonlight.chill(g.book)
				if g.book.moon.on:
					lit_for += DT
					Moonlight.burn(g.book,DT)
				g.fight.care.advance(p,DT)
				if i%4==0 and not g.book.moon.on and g.book.moon.cold>0:
					g.book.moon.cold = maxf(0,g.book.moon.cold-1)
					p.cold = g.book.moon.cold>0
			shares.append(lit_for/night)
			gone("Owl")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Owl")))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(w.path_for("Owl")+".bak"))
		print("%s has light for %.0f to %.0f%% of a night" % [kind[0],shares.min()*100,shares.max()*100])
		check(shares.min()>kind[3] and shares.max()<kind[4],"%s still needs a torch (%s)" % [kind[0],shares])

# What people call out, once each, and only for a light of their own.
func town():
	at(23.0)
	var g = master("Jay")
	var heard := []
	var by := func(id: String):
		w.folk.said.clear()
		put(g,Residents.PEOPLE[id].place+Vector2(2,0))
		wait(1.1)
		return w.folk.said.filter(func(l): return l==[id,Moonlight.DATA.town[id]]).size()
	g.book.moon.left = 60.0
	g.book.moon.night = Moonlight.night_of(w.clock.day)
	for id in Moonlight.DATA.town:
		check(by.call(id)==0,"%s says nothing about the pool’s" % id)
	g.book.moon.left = 0.0
	g.fight.player.spirit = 100
	act(g,"light","","on")
	for id in Moonlight.DATA.town:
		check(by.call(id)==1,"%s remarks on it" % id)
		check(by.call(id)==0,"%s does so once" % id)
	gone("Jay")

func cost():
	at(23.0)
	var crowd := []
	for i in 20:
		crowd.append(come("Crowd"+"abcdefghijklmnopqrst"[i],Vector2(1440,3925)+Vector2(i%5,i/5)*1.5))
	wait(1)
	check(w.bathers.is_empty() and not w.pool.busy() and w.pool.bathing.is_empty(),"with nobody near nothing is kept")
	var start := Time.get_ticks_usec()
	for i in 6000:
		w.tick += 1
		w.steep()
	var spent := (Time.get_ticks_usec()-start)/6000.0
	print("Twenty travellers in town: the pool takes %.2f µs a tick" % spent)
	check(spent<3.0,"and next to nothing done")
	for g in crowd:
		w.people.erase(g.who)

# The same rules alone, and what is drawn of it.
func solo():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var step := func(seconds: float):
		for i in int(seconds*60):
			scene.steps += 1
			scene.steep(1.0/60)
			if scene.steps%60==0:
				Moonlight.wane(scene.book,1.0,scene.clock.hour,scene.clock.day)
			scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
			scene.pool_view.advance(scene.motion.point,1.0/60)
	scene.clock.hour = 23.0
	scene.clock.moon = 14.0
	scene.clock.day = 500.0+23.0/24
	scene.motion.point = pool+Vector2(0,-30)
	step.call(2)
	check(not scene.hero.moon and scene.pool.bathing.is_empty(),"solo: nothing is made for somebody who never went")
	scene.motion.point = pool
	scene.sync_view()
	check(scene.motion.height_at(pool)-scene.hero.position.y>.2,"solo: they stand in the water, not on it")
	step.call(33)
	check(scene.pool_view.glow>.8 and scene.hero.moon and scene.hero.moon.level>.5 and scene.hero.moon.level<.9,"solo: the eggs, and the blue")
	check(scene.hero.moon._rising==1.0 and scene.hero.moon._crest==scene.hero.moon.CREST,"solo: which is plain to see while it climbs")
	step.call(9)
	check(scene.hero.moon._crest<scene.hero.moon.CREST,"solo: a wide ring when it is all on them")
	step.call(5)
	check(scene.hero.moon._crest==scene.hero.moon.CREST and scene.hero.moon._rising==0.0,"solo: once, and then it settles")
	check(scene.book.moon.left>100 and scene.hero.moon.level==1.0 and scene.hero.moon.visible,"solo: and it is on them")
	scene.lamps.advance(23.0,scene.hero.position,.6)
	check(scene.lamps.carried.any(func(p): return p.get("own",false) and p.look[1]==scene.lamps.MOON),"solo: it is a light to see by")
	check(scene.moonlit(pool+Vector2(4,0)) and not scene.moonlit(pool+Vector2(40,0)),"solo: and the question can be asked here too")
	var outfit = scene.hero.skeleton.get_node("Outfit")
	check(outfit.material_overlay==scene.hero.moon.skin,"solo: it lies over what they wear")
	scene.fight.player.mending = .24
	scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
	scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
	check(layers(outfit)==[scene.hero.moon.skin,scene.hero.rim],"solo: healing shines with it, and neither hides the other")
	for i in 40:
		scene.fight.player.mending = maxf(0,scene.fight.player.mending-1.0/60)
		scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
	check(layers(outfit)==[scene.hero.moon.skin],"solo: and it is there by itself again afterwards")
	both(scene,outfit)
	# Whoever comes back with it on them gets no ring for it.
	for shown in [[],[1.0,9.0]]:
		scene.hero.moonlit(shown)
		for i in 60:
			scene.hero.pose(Vector2.ZERO,1.0/60,scene.fight.player)
	check(scene.hero.moon._crest==scene.hero.moon.CREST and scene.hero.moon._rising==0.0,"solo: no ring for what was there already")
	scene.motion.point = pool+Vector2(0,-25)
	step.call(130)
	check(scene.book.moon.left==0 and not scene.hero.moon.visible and outfit.material_overlay==null,"solo: and then it has gone")
	scene.lamps.advance(23.0,scene.hero.position,.6)
	check(scene.lamps.carried.is_empty(),"solo: with its light")
	await solo_own(scene)
	scene.queue_free()
	await process_frame
	await whole()

# All of it as it is played, each step the scene's own: a Healer who comes with
# the ember in the hand, stands at the rim, wonders, and puts it away with its key.
func whole():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var play := func(seconds: float) -> float:
		var most := 0.0
		for i in int(seconds*60):
			scene._physics_process(1.0/60)
			most = maxf(most,scene.pool_view.glow)
		return most
	scene.clock.hour = 20.6
	scene.clock.moon = 14.0
	scene.clock.day = 500.0+20.6/24
	scene.book.profession = "Healer"
	scene.book.show_stone(true)
	scene.refresh()
	scene.motion.ensure_at(pool)
	scene.motion.storey = 0
	scene.motion.point = pool+Vector2(-1,1).normalized()*(PoolView.WIDE-.02)
	var tried: float = play.call(9)
	check(scene.book.stone and tried>.45 and tried<.7 and not scene.hero.moon,"played: with the ember in the hand the eggs try (%.2f)" % tried)
	scene.bar.number(scene.bar.key_of("stone"),false)
	play.call(.5)
	check(not scene.book.stone,"played: its key puts it away")
	tried = play.call(8)
	check(tried>.15,"played: and at once there is something to see (%.2f)" % tried)
	play.call(34)
	check(scene.book.moon.left>110 and scene.hero.moon.level==1.0,"played: and after forty seconds it is on them (%.0f)" % scene.book.moon.left)
	check(scene.fight.events.any(func(e): return Moonlight.POOL.given in str(e)),"played: and the log says so")
	scene.queue_free()
	await process_frame

# What lies over a part of somebody, one after the other.
func layers(part) -> Array:
	var out := []
	var next: Material = part.material_overlay
	while next:
		out.append(next)
		next = next.next_pass
	return out

# A Healer in moonlight who mends, gives of themselves and goes pale: every one
# of them shows, whichever came first and whichever ends first.
func both(scene,outfit):
	var hero = scene.hero
	var p = scene.fight.player
	var face = hero.skeleton.get_node_or_null("Face")
	check(face!=null,"solo: they have a face")
	var pose := func(seconds: float,mends: bool,gives: bool):
		for i in int(seconds*60):
			p.mending = .24 if mends else maxf(0,p.mending-1.0/60)
			p.giving = .24 if gives else maxf(0,p.giving-1.0/60)
			hero.pose(Vector2.ZERO,1.0/60,p)
	var health: float = p.health
	p.health = p.vitality*.2
	pose.call(2,true,true)
	check(layers(outfit)==[hero.moon.skin,hero.rim] and hero.giving==1.0,"solo: giving of oneself, red and blue")
	check(layers(face)==[hero._blanch,hero.moon.mask,hero.rim],"solo: and a pale face beneath both")
	check(hero.moon.mask.get_shader_parameter("strength")<hero.moon.skin.get_shader_parameter("strength")*.3,"solo: where the blue gives way to it")
	check(hero.moon.skin.get_shader_parameter("shared")==1.0 and hero.rim.get_shader_parameter("moonlit")==1.0,"solo: each keeps to its own part")
	# The moonlight ends first, and comes again.
	hero.moonlit([])
	pose.call(3,true,true)
	check(layers(outfit)==[hero.rim] and layers(face)==[hero._blanch,hero.rim] and hero.rim.get_shader_parameter("moonlit")==0.0,"solo: without the moonlight as it always was")
	hero.moonlit([1.0,9.0])
	pose.call(3,true,true)
	check(layers(outfit)==[hero.moon.skin,hero.rim],"solo: and it comes to somebody who is mending already")
	pose.call(1,false,false)
	check(layers(outfit)==[hero.moon.skin] and hero.moon.skin.get_shader_parameter("shared")==0.0,"solo: then the blue has all of them again")
	p.health = health
	pose.call(8,false,false)
	check(layers(face)==[hero.moon.mask] and hero.pale<=.004,"solo: and the colour comes back")

# Their own, on a key, with the scene's own steps.
func solo_own(scene):
	var book = scene.book
	var p = scene.fight.player
	var skill: String = Moonlight.LESSON.skill
	var run_ := func(seconds: float):
		for i in int(seconds*60):
			scene._physics_process(1.0/60)
	book.lessons[skill] = Training.threshold(9)
	book.materials[skill] = 10
	book.starts[skill] = 6
	book.focus = skill
	book.apply_training()
	p.spirit = p.spirit_max
	run_.call(.2)
	var bar = scene.bar
	check(bar.layout[5]=="still" and not bar.shown("still") and not scene.hud.lender and not Abilities.listed(scene,"deeds").has("still"),"solo: with nine nothing shows, anywhere")
	scene.fight.events.clear()
	bar.number(6,false)
	check(not book.moon.on and scene.fight.events.is_empty(),"solo: and the key says nothing (%s)" % [scene.fight.events])
	# The panel lends it for a try, in solo play alone, and leaves the save as it was.
	var before: String = JSON.stringify(book.record().lessons)
	scene.lend_light()
	run_.call(.2)
	check(bar.shown("still") and scene.hud.lender,"solo: lent, it is on the sixth key")
	bar.number(6,false)
	run_.call(.2)
	check(book.moon.on and Moonlight.own_reach(book)==Moonlight.OWN.reach and Moonlight.cost(book)==Moonlight.OWN.costs,"solo: and shines as with ten lessons")
	scene.lend_light()
	run_.call(.2)
	check(not Moonlight.lent and not book.moon.on and not bar.shown("still") and not scene.hud.lender,"solo: given back, it is gone")
	check(JSON.stringify(book.record().lessons)==before,"solo: and no lesson with it")
	scene.net = Node.new()
	scene.lend_light()
	check(not Moonlight.lent,"never online")
	scene.net.free()
	scene.net = null
	book.moon.cold = 0.0
	p.cold = false
	p.spirit = p.spirit_max
	book.absorb(Training.threshold(10)-book.lessons[skill])
	run_.call(.2)
	check(bar.shown("still") and scene.hud.lender and Abilities.listed(scene,"deeds").has("still"),"solo: with ten it is on the sixth key")
	check(Abilities.title(scene,"still")==Training.title(skill),"solo: called what the lesson is called")
	bar.number(6,false)
	check(book.moon.on and p.cold and Abilities.lit(scene,"still"),"solo: which lights it")
	run_.call(3)
	check(scene.hero.moon.level==1.0 and absf(scene.hero.moon.reach-8.0)<.1,"solo: on them, eight metres")
	check(scene.moonlit(scene.motion.point+Vector2(6,0)),"solo: and it is moonlight")
	bar.number(6,false)
	run_.call(3)
	check(not book.moon.on and p.cold and not scene.hero.moon.visible,"solo: and puts it out")
	scene.clock.hour = 12.0
	scene.fight.events.clear()
	bar.number(6,false)
	check(not book.moon.on and scene.fight.events.any(func(e): return Moonlight.OWN.day in str(e)),"solo: not by day")
	scene.clock.hour = 23.0
	bar.number(6,false)
	p.spirit = 1.0
	run_.call(3)
	check(not book.moon.on and p.spirit<.1,"solo: to the last of their Spirit")
