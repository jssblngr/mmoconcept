# Somebody and a friend's lucid, who hunt together by themselves: how most people will play
# alone. The creator, 2 January 2027: "we also need to consider a healer with a fighter,
# lucid, and vice versa. I feel like that's going to be the most common solo style."
#
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/pairs.gd -- at=60 n=10 F+H H+F T:0.5+H
#
# The lucid is a real one (server/lucid.gd and lucid_mind.gd), in the real world. Only
# whoever dreams them is a bot: they go for the nearest creature, a healer first sees to
# their friend, and both rest before the next. First whoever plays, then who is asleep:
# F, H          a Fighter, a Healer, as in embers.gd
# T:0.5, G:0.5  a Fighter with so much of their ranks in healing, a Healer in fighting
# K:0.3         a Healer with so much of theirs in Mab's Keeping watch
# 0             nobody
# What counts is what whoever plays learns in an hour, for the best hunt they find.
extends "res://tests/embers.gd"

const Lucid = preload("res://server/lucid.gd")
const Coal = preload("res://coal.gd")
const GAME := {60:[["holt_hound",1],["holt_hound",2],["pale_bristleback",2],["redjaw_scout",2]],150:[["sow",2],["holt_hound",3],["black_bristleback",2],["redjaw_warrior",1],["redjaw_broodling",5]],300:[["black_bristleback",2],["gloam_hound",1],["gloam_hound",2],["redjaw_warrior",2]]}
const REST := 90.0
const HOME := 180.0           # to the font and back, once somebody has fallen
var w
var lit := []
var number := 0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	go.call_deferred()

func go():
	hearth = Keen.new()
	var total := 60
	var n := 8
	var who := []
	var only := ""
	var every := false            # and what each hunt brings
	for a in OS.get_cmdline_user_args():
		if a.begins_with("at="): total = int(a.trim_prefix("at="))
		elif a.begins_with("n="): n = int(a.trim_prefix("n="))
		elif a.begins_with("foe="): only = a.trim_prefix("foe=")
		elif a=="every": every = true
		else: who.append(a)
	for pair in who:
		var me := one(total,pair.get_slice("+",0))
		var them := one(total,pair.get_slice("+",1)) if pair.get_slice("+",1)!="0" else []
		var best := []
		for foe in GAME[total]:
			if (not only or only=="%s*%d" % foe) and teaches(me[1],Encounter.FORMS[foe[0]])>0:
				var r := outing_of(me,them,foe,n)
				r.foe = "%s x%d" % foe
				if best.is_empty() or r.rate>best[0].rate:
					best = [r]
				if only or every:
					print("        %-14s %s: %d an hour, falls %d, their lucid %d, %.0f s a den" % [pair,r.foe,r.rate,r.fell,r.lost,r.each])
		if best:
			print("%d ranks, %-14s learns %d an hour with %s, falls %d of %d, their lucid %d, %.0f s a den" % [total,pair,best[0].rate,best[0].foe,best[0].fell,n,best[0].lost,best[0].each])
	quit(0)

func one(total: int,w_: String) -> Array:
	var part := float(w_.get_slice(":",1)) if ":" in w_ else 0.0
	match w_[0]:
		"F": return ["Fighter",fighter(total)]
		"H": return ["Healer",healer(total)]
		"K": return ["Healer",healer(total-roundi(total*part)).merged({"Watch":roundi(total*part)})]
		"T": return turned("Fighter",total,part)
	return turned("Healer",total,part)

# One den after another, each in a world of its own, as the bots' (evenings.gd). What is
# left of somebody goes along to the next.
func outing_of(me: Array,them: Array,foe: Array,n: int) -> Dictionary:
	var out := {"learned":0.0,"seconds":0.0,"fell":0,"lost":0}
	var states := []
	for i in n:
		var r := den(me,them,foe,i,states)
		states = r.states
		for key in out:
			out[key] += r[key]
	out.rate = out.learned/out.seconds*3600
	out.each = out.seconds/n
	return out

func come(name_: String,as_: Array,at: Vector2):
	w.join(name_,w.people.size()+2,"")
	var g = w.people[name_]
	g.book.owner = "account of "+name_
	g.book.profession = as_[0]
	if as_[0]=="Fighter" and name_ in lit:
		g.book.visits.append(Coal.LIT)
	g.book.stone = g.book.has_ember()
	for skill in as_[1]:
		g.book.lessons[skill] = Training.threshold(int(as_[1][skill]))
	g.book.practice = Lucid.worth(g.book.lessons)
	g.book.apply_training()
	g.fight.motion.point = g.fight.motion.resume(at)
	g.dirty = true
	w.checkpoint(g)
	return g

func whole(g,state:=[1.0,1.0]):
	var p = g.fight.player
	p.health = p.vitality*state[0]
	p.spirit = p.spirit_max*state[1]
	p.balance = p.capacity

func den(me: Array,them: Array,foe: Array,i: int,states: Array) -> Dictionary:
	var motion: Motion = hearth.motion
	var kind := ""
	for k in Encounter.KINDS:
		if Encounter.KINDS[k].forms.any(func(f): return f.id==foe[0]):
			kind = k
	motion.map.dens = [{"tile":motion.map.key_at(hearth.ground),"name":"Trial","creature":kind,"count":foe[1],"variant":foe[0],"at":hearth.ground}]
	seed(i*7+1)
	number += 1
	w = World.new(motion,"user://pairs-%d" % number)
	w.dev = true
	w.lucids.date = 100
	w.habitat.rng.seed = i*7+1
	w.habitat.spawn_rng.seed = i*7+1
	w.habitat.populate()
	var foes: Array = w.habitat.actors
	var start: Vector2 = motion.resume(foes[0].home+Vector2(-9,0))
	# A Fighter's ember comes along if they have begun to heal at all.
	lit = []
	for one_ in [["Mara",me],["Thorn",them]]:
		if one_[1] and one_[1][1].has("Mending"):
			lit.append(one_[0])
	if them:
		come("Thorn",them,start+Vector2(-1.5,0))
	var g = come("Mara",me,start)
	g.fight.rng.seed = i*31
	var l = null
	if them:
		w.lucids.met[Lucid.pair("Mara","Thorn")] = 1e6
		w.leave("Thorn")
		w.people.erase("Thorn")
		var said: String = w.lucids.call_for(g,"Thorn","account of Thorn")
		if not w.people.has("Thorn~Mara"):
			printerr("FAIL ",said)
			quit(1)
		l = w.people["Thorn~Mara"]
	if states:
		whole(g,states[0])
		if l:
			whole(l,states[1])
	else:
		whole(g)
	var had: int = g.book.practice
	var ticks := 0
	while ticks<150*60 and g.fight.player.health>0:
		var near = null
		for s in foes:
			if s.health>0 and (near==null or g.fight.motion.point.distance_to(s.point)<g.fight.motion.point.distance_to(near.point)):
				near = s
		if near==null:
			break
		play(g,l,near)
		w.step()
		ticks += 1
	var out := {"learned":float(g.book.practice-had),"fell":int(g.fight.player.health<=0 or ticks>=150*60),"lost":0,"states":[]}
	# Then they see to each other and themselves, and walk on.
	while ticks<(150+REST)*60 and g.fight.player.health>0 and not fit(g,l):
		play(g,l,null)
		w.step()
		ticks += 1
	out.seconds = ticks/60.0+WALK
	out.lost = int(l!=null and (not w.people.has(l.who) or l.fight.player.health<=0))
	if out.fell or out.lost:
		out.seconds += HOME
	else:
		out.states = [g,l].map(func(one_): return [one_.fight.player.health/one_.fight.player.vitality,one_.fight.player.spirit/one_.fight.player.spirit_max] if one_ else [])
	return out

func fit(g,l) -> bool:
	for one_ in [g,l]:
		if one_ and (one_.fight.player.health<one_.fight.player.vitality*.8):
			return false
	# A healer waits for half their Spirit as well. Nobody does for an ember that is only a glow.
	return not healing(g) or g.fight.player.spirit>g.fight.player.spirit_max*.5

func healing(g) -> bool:
	return g.fight.care.equipped(g.book) and g.fight.player.ember>=Training.EMBER.raises_from

func play(g,l,s):
	var m = g.fight.motion
	var p = g.fight.player
	var heals := healing(g)
	if g.fight.care.equipped(g.book) and (heals or not s) and p.health<p.vitality*(.6 if s else .95) and p.spirit>6 and not g.fight.care.self_active:
		g.fight.care.self_care(g.book,true)
	if heals and l and l.fight.player.health<l.fight.player.vitality*(.7 if s else .95) and p.spirit>6:
		w.steer(g,g.sequence+1,m.point.direction_to(l.fight.motion.point),true)
	elif s:
		w.steer(g,g.sequence+1,m.point.direction_to(s.point),true)
	else:
		w.steer(g,g.sequence+1,Vector2.ZERO,false)
