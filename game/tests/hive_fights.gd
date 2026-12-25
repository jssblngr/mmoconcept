# How hard is the Redjaw Hive (0.49)? Scripted parties (party.gd's bots) on
# the live server rules, in the hive's own chambers with the dens that live
# there. Prints the tables for docs/economy.md and checks the slope: a hundred
# ranks can hunt the Runs, each deck asks for more, and the Queen for a group.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/hive_fights.gd -- runs
# Parts: runs, deep, queen. They share nothing, so run them side by side.
extends SceneTree

const World = preload("res://world.gd")
const Party = preload("res://tests/party.gd")
const Balance = preload("res://tests/balance.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Scent = preload("res://world/scent.gd")
const NAMES := ["Brand","Corin","Dara","Ewan","Fenn","Gale","Hollis","Ivo","Jory","Kestrel"]
const DT := 1.0/60

# Bots who follow the tunnels, and step aside when something is in the way.
class Delvers extends Party:
	# Whoever a sweeping creature is not looking at gets round behind it.
	var minded := true
	var sleeping
	func behind(g,at: Vector2) -> Vector2:
		var f = g.fight.engaged
		if not minded or f==null or f.definition.get("sweep",0.0)<=0 or f.quarry==g.who or not f.alert:
			return Vector2.ZERO
		var out: Vector2 = f.point.direction_to(at)
		if f.facing.dot(out)<-.1:
			return Vector2.ZERO
		return (out.orthogonal()*(-1.0 if f.facing.cross(out)<0 else 1.0)*-1.0-out*.15).normalized()
	func heading(g,goal: Vector2) -> Vector2:
		var at: Vector2 = g.fight.motion.point
		var way := route(g,at,goal)
		var last: Vector2 = g.get_meta("before",Vector2.INF)
		var held: int = g.get_meta("held",0)
		held = held+1 if last.distance_to(at)<.01 and at.distance_to(goal)>1.8 and not g.fight.engaged else maxi(0,held-1)
		g.set_meta("before",at)
		if held>30:
			held = 0
			g.set_meta("aside",30+hash(g.who)%30)
			g.set_meta("side",-g.get_meta("side",1))
		g.set_meta("held",held)
		var aside: int = g.get_meta("aside",0)
		if aside>0 and not g.fight.engaged:
			g.set_meta("aside",aside-1)
			way = way.rotated(PI/2*g.get_meta("side",1))
		return way

	func route(g,at: Vector2,goal: Vector2) -> Vector2:
		if minded and sleeping and not sleeping.alert and sleeping.health>0 and goal.distance_to(sleeping.point)>4:
			# Round the edge of her notice, not through it.
			var from: Vector2 = at-sleeping.point
			var keep: float = sleeping.definition.aggro_radius+2.5
			if from.length()<keep+4 and Geometry2D.get_closest_point_to_segment(sleeping.point,at,goal).distance_to(sleeping.point)<keep:
				var turn := signf(from.cross(goal-sleeping.point))
				return (from.normalized().rotated(PI/2*(turn if turn else 1.0))+from.normalized()*clampf(keep+1-from.length(),-1,1)).normalized()
		if g.book.profession=="Fighter":
			var round_it := behind(g,at)
			if round_it:
				return round_it
		return at.direction_to(goal if at.distance_to(goal)<3 else Scent.toward(at,goal))

# A group with a plan takes what comes at it, then the next in this order, one
# at a time, and lets eggs lie. A careless one goes for whatever is nearest.
const ORDER := ["redjaw_scout","redjaw_warrior","redjaw_worker","redjaw_forager","redjaw_warden","redjaw_guard","redjaw_maw","redjaw_queen"]
static func plan(foes: Array,people: Array) -> Array:
	var up := foes.filter(func(s): return s.health>0)
	var on_us := up.filter(func(s): return s.alert)
	if on_us:
		return on_us
	var kinds := up.map(func(s): return ORDER.find(s.definition.id)).filter(func(n): return n>=0)
	if kinds.is_empty():
		return up
	var next: Array = up.filter(func(s): return ORDER.find(s.definition.id)==kinds.min())
	var lead = people.filter(func(g): return g.fight.player.health>0 and not g.has_meta("gone"))
	if lead:
		next.sort_custom(func(a,b): return a.point.distance_to(lead[0].fight.motion.point)<b.point.distance_to(lead[0].fight.motion.point))
	return [next[0]]

var failures := 0
var party := Delvers.new()
var dens: Array
# Where a party comes in, for the rooms where that matters.
const DOORS := {"BroodQueensChamber":Vector2(0,-31),"BroodEggChamber":Vector2(22,17)}
var seeds := 6
var careless := false

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	party.mend_below = .9
	dens = party.motion.map.dens
	var args := OS.get_cmdline_user_args()
	# To try a number without writing it down: redjaw_queen.health=400
	for a in args:
		if a.contains("="):
			var id := a.get_slice(".",0)
			for kind in Encounter.KINDS.values():
				for form in kind.forms:
					if form.id==id:
						form[a.get_slice(".",1).get_slice("=",0)] = float(a.get_slice("=",1))
	for part in ["runs","deep","queen"]:
		if args.is_empty() or part in args:
			call(part)
	print("Hive fight failures ",failures)
	quit(1 if failures else 0)

# "F" or "H" for each of the party, all of the same ranks.
func band(who: String,ranks: int) -> Array:
	var out := []
	for letter in who:
		var role := "Fighter" if letter=="F" else "Healer"
		out.append([role,Balance.spread(role,"even",ranks)])
	return out

# Every den whose name starts so, met from the south, as one comes down.
func meet(who: String,ranks: int,room: String,seed: int,limit:=150.0) -> Dictionary:
	var here := dens.filter(func(d): return d.name.rstrip("0123456789")==room)
	party.motion.map.dens = here
	seed(seed)
	var w := World.new(party.motion,"user://hive")
	w.habitat.rng.seed = seed
	w.habitat.spawn_rng.seed = seed
	w.habitat.populate()
	var foes: Array = w.habitat.actors
	var queen: Array = foes.filter(func(s): return s.definition.get("brood_calls",0)>0)
	party.sleeping = queen[0] if queen else null
	var start: Vector2 = party.motion.resume(here[0].at+DOORS[room]) if DOORS.has(room) else entry(here[0].at,here)
	var people := []
	var roll := band(who,ranks)
	for i in roll.size():
		w.join(NAMES[i],i+2)
		var g = w.people[NAMES[i]]
		g.book.file = ""
		g.book.profession = roll[i][0]
		g.book.stone = roll[i][0]=="Healer"
		for skill in roll[i][1]:
			g.book.lessons[skill] = Training.threshold(int(roll[i][1][skill]))
			g.book.practice += g.book.lessons[skill]
		g.set_meta("initial",g.book.practice)
		g.book.apply_training()
		var p = g.fight.player
		p.health = p.vitality
		p.spirit = p.spirit_max
		p.balance = p.capacity
		g.fight.rng.seed = seed*31+i
		g.fight.motion.point = party.motion.resume(start+Vector2(1.1*((i%4)-1.5),-1.1*(i/4)))
		people.append(g)
	if "look" in OS.get_cmdline_user_args():
		for g in people:
			print("  ",g.book.profession," vitality ",g.fight.player.vitality," spirit ",g.fight.player.spirit_max," swing ",g.fight.player.swing_interval if "swing_interval" in g.fight.player else "")
	var seconds := limit
	var fell := 0
	var won := false
	for t in int(limit*60):
		var here_now := people.filter(func(g): return not g.has_meta("gone"))
		if here_now.all(func(g): return g.fight.player.health<=0):
			seconds = t*DT
			break
		won = queen.all(func(s): return s.health<=0) if queen else foes.all(func(s): return s.health<=0)
		if won and (queen or here_now.all(func(g): return g.fight.player.health>0) or not here_now.any(func(g): return g.book.profession=="Healer" and g.fight.player.health>0)):
			seconds = t*DT
			break
		for g in here_now:
			g.set_meta("was",g.fight.player.health)
			party.bot(w,g,people,foes if careless else plan(foes,people))
		w.step()
		if "trace" in OS.get_cmdline_user_args() and t%240==0:
			print("  %3d s  " % (t/60)," ".join(people.map(func(g): return "%s%d%s" % [g.book.profession[0],roundi(g.fight.player.health),"/%d" % g.fight.player.spirit if g.book.profession=="Healer" else ""])),"  at ",people.filter(func(g): return g.book.profession=="Healer" or g==people[0]).map(func(g): return "%.1f,%.1f v%.1f %s" % [g.fight.motion.point.x-here[0].at.x,g.fight.motion.point.y-here[0].at.y,g.fight.motion.velocity.length(),g.get_meta("aside",0)]),"  on us: ",", ".join(foes.filter(func(s): return s.health>0 and s.alert).map(func(s): return "%s %d>%s" % [s.definition.id.trim_prefix("redjaw_"),s.health,s.quarry.left(2)])))
		for g in here_now:
			fell += int(g.get_meta("was")>0 and g.fight.player.health<=0)
	# Who might reach for her amber (0.49.1, server/draw.gd).
	for b in w.drops.values():
		if b.has("draw"):
			var left_out: Array = people.filter(func(g): return g.who not in b.draw["for"]).map(func(g): return "%s the %s" % [g.who,g.book.profession])
			check(left_out.is_empty(),"everyone who brought her down may reach, not all but %s" % [left_out])
			finds += 1
	var alive := people.filter(func(g): return not g.has_meta("gone") and g.fight.player.health>0)
	party.motion.map.dens = dens
	var left := 0.0
	for s in queen:
		left += maxf(0,s.health)/float(s.definition.health)
	if "look" in OS.get_cmdline_user_args():
		for g in people:
			print("  ends ",g.book.profession," ",roundi(g.fight.player.health)," at ",g.fight.motion.point-here[0].at)
		print("  foes left ",foes.filter(func(s): return s.health>0).map(func(s): return [s.definition.id,s.health,(s.point-here[0].at).round(),s.alert]))
	return {"won":won,"home":float(alive.size())/people.size(),"seconds":seconds,"fell":fell,"left":left,
		"learned":people.map(func(g): return g.book.practice-g.get_meta("initial")).reduce(func(a,b): return a+b)/float(people.size())}

# Clear ground in sight of the room, beyond most creatures' notice.
func entry(at: Vector2,here: Array) -> Vector2:
	var best := at
	var most := -INF
	for k in 24:
		for far in [8.0,11.0,14.0,18.0]:
			var p: Vector2 = at+Vector2.from_angle(k*TAU/24)*far
			if not party.motion.clear_spot(p) or not Scent.clear(at,p):
				continue
			var nearest: float = here.map(func(d): return d.at.distance_to(p)).min()
			if minf(nearest,15.0)>most+.01:
				most = minf(nearest,15.0)
				best = p
	return best

func tally(who: String,ranks: int,room: String,limit:=150.0,n:=0) -> Dictionary:
	var out := {"won":0.0,"home":0.0,"seconds":0.0,"fell":0.0,"learned":0.0,"left":0.0}
	var rounds := n if n else seeds
	for i in rounds:
		var r := meet(who,ranks,room,i+1,limit)
		for k in out:
			out[k] += float(r[k])/rounds
	print("| %s | %s at %d | %d%% | %d%% | %.0f s | %.1f | %d |%s" % [room,who,ranks,roundi(out.won*100),roundi(out.home*100),out.seconds,out.fell,roundi(out.learned)," %d%% left" % roundi(out.left*100) if out.left>0 else ""])
	return out

func heading():
	print("| Chamber | party, ranks each | won | come home | takes | falls | each learns |")
	print("|---|---|---:|---:|---:|---:|---:|")

func runs():
	heading()
	var solo := tally("F",100,"RunsCrossing")
	check(solo.won>=.8,"a Fighter of a hundred ranks can begin alone in the Runs (%.2f)" % solo.won)
	var healer := tally("H",100,"RunsCrossing")
	check(healer.won>=.6,"so can a Healer (%.2f)" % healer.won)
	tally("F",40,"RunsWestRun")
	var workers := tally("F",100,"RunsTurnings")
	var pair := tally("FF",100,"RunsNookN")
	check(pair.won>=.8,"two of them can clear its far corners (%.2f)" % pair.won)
	tally("FH",100,"RunsRootHall")
	tally("FF",100,"GardensSorting")
	tally("FF",200,"GardensSorting")

func deep():
	seeds = 4
	heading()
	tally("FFH",200,"GardensGreatGarden")
	tally("FFH",300,"GardensStore")
	var low := tally("FF",100,"WarrensLowBarrack")
	var barrack := tally("FFFH",400,"WarrensWestBarrack")
	check(low.home<=.25,"the Warrens are no place for two of a hundred ranks (%.2f come home)" % low.home)
	check(barrack.won>=.75,"four of four hundred can fight there (%.2f)" % barrack.won)
	tally("FFFHH",500,"WarrensGuardGate")
	tally("FFFFH",500,"BroodThroat")
	tally("FFFH",500,"BroodEggChamber",150.0)

# The parties who should bring her down, and those who should not.
var finds := 0
# Ten of 300 bring her down about once in thirteen tries, so one win in three
# is luck and two are not. Four of 600 with one Healer win three times in ten:
# three tries would come up empty one time in three, twenty hardly ever.
const HERS := [["FFFFFHHH",550,.7,1.0,3],["FFFFH",600,.1,.6,20],["FFFFFFHHHH",300,0.0,.34,3],["FFFHH",400,0.0,.2,3]]
func queen():
	heading()
	# Always there, to see who may reach for it. It changes no fight.
	Encounter.FORMS.redjaw_queen.drops.queens_amber = 1.0
	careless = "careless" in OS.get_cmdline_user_args()
	party.minded = not careless
	var asked := false
	for a in OS.get_cmdline_user_args():
		if a.contains("@"):
			asked = true
			tally(a.get_slice("@",0),int(a.get_slice("@",1)),"BroodQueensChamber",300.0,3)
	if asked:
		return
	for row in HERS:
		var r := tally(row[0],row[1],"BroodQueensChamber",300.0,row[4])
		check(r.won>=row[2] and r.won<=row[3],"the Queen against %s of %d ranks: %.2f, wanted %.1f to %.1f" % [row[0],row[1],r.won,row[2],row[3]])
	check(finds>=4,"her amber was drawn for (%d times)" % finds)
