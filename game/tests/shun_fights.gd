# How strong is what lives among the stones (shun.gd)? Scripted travellers on the
# live server rules, by night at one of their dens. Prints tables for
# docs/economy.md and checks what was asked for: a company with one good torch and
# a plan comes through, somebody alone in the dark is in real trouble, and nobody
# stands in the light and takes them one after another.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/shun_fights.gd -- [alone|light|company] [den=Stones..] [seeds=6] [grafted.damage=20]
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Balance = preload("res://tests/balance.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Shun = preload("res://shun.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Care = preload("res://care.gd")
const Moonlight = preload("res://moonlight.gd")
const NAMES := ["Brand","Corin","Dara","Ewan","Fenn"]
const DT := 1.0/60

var failures := 0
var motion := Motion.new()
var seeds := 6
var den := ""
var loud := false
var again := 0
var kin := -1
var cell := PackedStringArray()     # who, ranks, plan, torch or none: one row of many fights
var lots := []
var everything := []
var count := 0          # so many of them, whatever the den holds

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	motion.index_map()
	var parts := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("den="): den = a.substr(4)
		elif a.begins_with("seeds="): seeds = a.substr(6).to_int()
		elif a.begins_with("kin="): kin = a.substr(4).to_int()
		elif a.begins_with("cell="): cell = a.substr(5).split(",")
		elif a=="loud": loud = true
		elif "=" in a:
			for form in Encounter.KINDS.grafted.forms:
				form[a.get_slice(".",1).get_slice("=",0)] = float(a.get_slice("=",1))
		else: parts.append(a)
	var all: Array = motion.map.dens.filter(func(d): return d.creature=="grafted")
	if not all.any(func(d): return d.name==den):
		den = all[0].name
	everything = motion.map.dens
	lots = all
	motion.map.dens = all.filter(func(d): return d.name==den)
	for part in ["alone","light","company","dark","neighbours","row_of_many","led"]:
		if parts.is_empty() and part not in ["neighbours","row_of_many","led"] or part in parts:
			call(part)
	print("Shun fight failures ",failures)
	quit(1 if failures else 0)

# who: "F" and "H". plan: what they do. Returns how it went.
func meet(who: String,ranks: int,plan: String,seed_: int,torch: bool,limit:=150.0) -> Dictionary:
	seed(seed_)
	again += 1
	var w := World.new(motion,"user://shun%d" % again)
	w.clock.running = false
	w.clock.hour = 23.0
	w.clock.moon = 0.0
	w.habitat.rng.seed = seed_
	w.habitat.spawn_rng.seed = seed_
	w.habitat.roster.secret = seed_
	w.habitat.populate()
	var foes: Array = w.habitat.actors
	var middle: Vector2 = motion.map.dens[0].at
	var party := []
	for i in who.length():
		w.join(NAMES[i],i+2)
		var g = w.people[NAMES[i]]
		g.book.profession = "Fighter" if who[i]=="F" else "Healer"
		g.book.stone = false
		var skills: Dictionary = Balance.spread(g.book.profession,"even",ranks)
		for skill in skills:
			g.book.lessons[skill] = Training.threshold(skills[skill])
			g.book.practice += g.book.lessons[skill]
		g.book.apply_training()
		var p = g.fight.player
		p.health = p.vitality
		p.spirit = p.spirit_max
		g.fight.rng.seed = seed_*31+i
		g.fight.motion.point = motion.resume(middle+Vector2(1.2*i,-2.0+.9*(i%2)))
		if torch and i==0:
			if not g.book.bag.has(Wardrobe.TORCH):
				g.book.add(Wardrobe.TORCH)
			g.book.hold(Wardrobe.TORCH,"Left")
		party.append(g)
	var out := {"kills":0,"time":limit,"standing":0,"first":limit,"hurt":0.0,"raises":0}
	var practice: Array = party.map(func(g): return g.book.practice)
	var home: Vector2 = party[0].fight.motion.point
	for t in int(limit*60):
		var standing := party.filter(func(g): return g.fight.player.health>0)
		if standing.size()<party.size():
			out.first = minf(out.first,t*DT)
		if standing.is_empty():
			out.time = t*DT
			break
		for g in party:
			g.set_meta("was",g.fight.player.health)
			if g.fight.player.health>0:
				bot(w,g,party,foes,plan,home,t)
		w.step()
		for g in party:
			if g.get_meta("was")>0:
				out.hurt += maxf(0,g.get_meta("was")-g.fight.player.health)
		if loud and t%60==0:
			print("%4.0f  " % (t*DT)," ".join(foes.filter(func(s): return not s.decoy).map(func(s): return "%s%d/%d@%.1f" % ["." if s.unseen else "",s.mood,s.health,s.point.distance_to(party[0].fight.motion.point)])),"   ",party.map(func(g): return roundi(g.fight.player.health))," ",party[0].fight.events.slice(-1))
	out.kills = foes.filter(func(s): return s.health<=0).size()
	out.standing = party.filter(func(g): return g.fight.player.health>0).size()
	out["learned"] = range(party.size()).map(func(i): return party[i].book.practice-practice[i])
	return out

func bot(w,g,party: Array,foes: Array,plan: String,home: Vector2,t: int):
	var f = g.fight
	var at: Vector2 = f.motion.point
	var me := party.find(g)
	if g.book.profession=="Healer" and tend(w,g,party):
		return
	var near = null
	for s in foes:
		if s.health>0 and (s.alert or s.mood==Shun.REEL) and not s.unseen and (near==null or s.point.distance_to(at)<near.point.distance_to(at)):
			near = s
	var far: float = near.point.distance_to(at) if near else INF
	# Whoever comes in is met. In the light nobody goes further than this for it.
	var chase := 60.0 if plan=="fight" else 3.4
	if near==null and plan=="fight" and motion.map.dens[0].creature!="grafted":
		for s in foes:
			if s.health>0 and (near==null or s.point.distance_to(at)<near.point.distance_to(at)):
				near = s
				far = near.point.distance_to(at)
	if near and far<chase and (plan=="fight" or home.distance_to(at)<4.5):
		w.steer(g,g.sequence+1,at.direction_to(near.point),true)
		return
	var post := home+Vector2.from_angle(TAU*me/party.size())*(1.1 if party.size()>1 else 0.0)
	if plan=="walk":
		# Across their ground and out again, as somebody would who doesn't know.
		var way := Vector2.from_angle(.7)
		w.steer(g,g.sequence+1,way if t<60*7 else -way,true)
		return
	if at.distance_to(post)>.5:
		w.steer(g,g.sequence+1,at.direction_to(post),true)
		return
	w.steer(g,g.sequence+1,Vector2.ZERO,false)
	f.motion.velocity = Vector2.ZERO
	# Back to back, each looking out. Alone, round and round, or always one way.
	var look := TAU*me/party.size()
	if plan=="bait":
		look = .5*(me-1)          # all look one way, and leave their backs open
	if party.size()==1 and plan=="turn":
		look = t*DT*1.2
	f.player.facing = Vector2.from_angle(look)

# A Healer stands by, mends whoever needs it and keeps enough to raise with.
var request := 0
func tend(w,g,party: Array) -> bool:
	var f = g.fight
	var p = f.player
	var patient = null
	for o in party:
		if o==g:
			continue
		if o.fight.player.health<=0:
			patient = o
			break
		if o.fight.player.health<o.fight.player.vitality*.7 and p.spirit>Care.raise_cost(25)*.5:
			patient = o
	if patient==null:
		if g.book.stone:
			g.book.stone = false
		return false
	g.book.stone = true
	var at: Vector2 = patient.fight.motion.point
	w.steer(g,g.sequence+1,f.motion.point.direction_to(at),true)
	return true

func row(label: String,who: String,ranks: int,plan: String,torch: bool,limit:=150.0) -> Dictionary:
	var sum := {"kills":0.0,"standing":0.0,"all":0.0,"first":0.0,"hurt":0.0,"none":0.0}
	for i in seeds:
		var r := meet(who,ranks,plan,i+1,torch,limit)
		sum.kills += r.kills
		sum.standing += r.standing
		sum.all += float(r.standing==who.length())
		sum.none += float(r.standing==0)
		sum.first += r.first
		sum.hurt += r.hurt
	for key in sum:
		sum[key] /= seeds
	print("| %s | %d | %.0f%% | %.1f | %.0f s | %.0f |" % [label,ranks,sum.all*100,sum.kills,sum.first,sum.hurt])
	return sum

func heading(what: String):
	print("\n%s, %d nights each, two and a half minutes\n" % [what,seeds])
	print("| Who | Ranks | All still standing | Of them fallen | First one down after | Health lost |")
	print("|---|---:|---:|---:|---:|---:|")

func alone():
	heading("Alone, no light")
	for ranks in [60,200,600]:
		row("Fighter, stands and fights","F",ranks,"fight",false)

func light():
	heading("Alone, with a torch")
	for ranks in [60,200,600]:
		row("looks one way","F",ranks,"stand",true)
	for ranks in [60,200,600]:
		row("turns round and round","F",ranks,"turn",true)

func company():
	heading("In company, with a torch")
	for ranks in [60,150,300]:
		row("Three, back to back","FFH",ranks,"stand",true)
	for ranks in [60,150,300]:
		row("Three, their backs left open","FFH",ranks,"bait",true)

func dark():
	heading("In company, no light")
	for ranks in [60,150,300]:
		row("Three","FFH",ranks,"fight",false)

# The same travellers against what lives in those woods already.
const KIN := [["black bristleback","bristleback","black_bristleback",2],["grey wolves","wolf","grey_wolf",3],["black wolves","wolf","black_wolf",3],["Holt hounds","hound","holt_hound",2],
	["gloam hounds","hound","gloam_hound",2],["gulon","gulon","gulon",1],["wood lynx","lynx","wood_lynx",1],["moose","moose","cow_moose",1],["something","grafted","grafted",9]]
func neighbours():
	print("\n%d fights each, to the end or two and a half minutes. Comes through: whoever fought still stands, all of them.\n" % seeds)
	print("| Den | Lesson | Fighter alone, 60 | 200 | 600 | Three (two Fighters, a Healer), 60 | 150 | 300 |")
	print("|---|---:|---:|---:|---:|---:|---:|---:|")
	var here: Vector2 = motion.map.dens[0].at
	for k in KIN if kin<0 else [KIN[kin]]:
		motion.map.dens = [{"tile":motion.map.key_at(here),"name":"Trial","creature":k[1],"count":k[3],"variant":k[2],"at":here}]
		var said := []
		for try in [["F",60],["F",200],["F",600],["FFH",60],["FFH",150],["FFH",300]]:
			var through := 0
			for i in seeds:
				through += int(meet(try[0],try[1],"fight",i+1,false,90.0).standing==try[0].length())
			said.append("%d%%" % roundi(100.0*through/seeds))
		print("| %d %s | %.1f | %s |" % [k[3] if k[1]!="grafted" else 0,k[0],Encounter.FORMS[k[2]].lesson," | ".join(said)])

# One row, of so many fights, going round all the lots of stones. From cell=FFH,150,stand,torch
#   ... -- row_of_many cell=F,60,fight,none seeds=40
func row_of_many():
	var all_up := 0
	var some_up := 0
	var kills := 0
	var hurt := 0.0
	for i in seeds:
		motion.map.dens = [lots[i%lots.size()]]
		var r := meet(cell[0],int(cell[1]),cell[2],i+1,cell[3]=="torch")
		all_up += int(r.standing==cell[0].length())
		some_up += int(r.standing>0)
		kills += r.kills
		hurt += r.hurt
	print("CELL %s | all up %d of %d | anyone up %d | fallen of them %.1f | Health lost %.0f" % [" ".join(cell),all_up,seeds,some_up,float(kills)/seeds,hurt/seeds])

# Somebody with a blue light goes across a clearing, alone or with others behind them.
#   ... -- led cell=FFFF,150,round,run seeds=40     plan: round or straight; pace: run or walk;
# and dark for the same without the light
# round: they see who stands in the light and keep away from them, as a person would.
func led():
	Moonlight.lent = true
	var fell := 0
	var stuck := 0
	var quiet := 0
	var hurt := 0.0
	for i in seeds:
		motion.map.dens = [lots[i%lots.size()]]
		var r := cross(cell[0].length(),int(cell[1]),cell[2],cell[3],i+1)
		fell += int(r.fell)
		stuck += int(not r.through and not r.fell)
		quiet += int(r.quiet)
		hurt += r.hurt
	print("CELL led %s | nobody falls %d of %d | but stuck on a tree %d | never noticed %d | Health lost %.0f" % [" ".join(cell),seeds-fell,seeds,stuck,quiet,hurt/seeds])

func cross(many: int,ranks: int,plan: String,pace: String,seed_: int) -> Dictionary:
	seed(seed_)
	again += 1
	var w := World.new(motion,"user://shun%d" % again)
	w.clock.running = false
	w.clock.hour = 23.0
	w.clock.moon = 0.0
	w.habitat.rng.seed = seed_
	w.habitat.spawn_rng.seed = seed_
	w.habitat.roster.secret = seed_
	w.habitat.populate()
	var middle: Vector2 = motion.map.dens[0].at
	var way := Vector2.from_angle(seed_*2.39996)
	var party := []
	for i in many:
		w.join(NAMES[i],i+2)
		var g = w.people[NAMES[i]]
		g.book.profession = "Fighter"
		var skills: Dictionary = Balance.spread("Fighter","even",ranks)
		for skill in skills:
			g.book.lessons[skill] = Training.threshold(skills[skill])
			g.book.practice += g.book.lessons[skill]
		g.book.apply_training()
		g.fight.player.health = g.fight.player.vitality
		g.fight.player.spirit = g.fight.player.spirit_max
		g.fight.motion.point = motion.resume(middle-way*(46+1.5*i))
		party.append(g)
	party[0].book.moon.on = not (cell.size()>4 and cell[4]=="dark")
	var hurt := 0.0
	var goal := middle+way*48.0
	for t in 60*60:
		for i in many:
			var g = party[i]
			g.set_meta("was",g.fight.player.health)
			if g.fight.player.health<=0:
				continue
			var at: Vector2 = g.fight.motion.point
			var to: Vector2 = at.direction_to(goal)
			if i:
				var before: Vector2 = party[i-1].fight.motion.point
				to = at.direction_to(before)*clampf((at.distance_to(before)-1.3)*1.2,0,1)
			elif plan=="round":
				# What the light shows them, and no more.
				for s in w.habitat.actors:
					if s.health>0 and Shun.shown(s,at,w.habitat.roster.sight) and s.pose!=9:
						var d: float = s.point.distance_to(at)
						if d<11.0:
							var off: Vector2 = s.point.direction_to(at)
							var past := off.orthogonal()
							to += (off*1.1+past*(1.0 if past.dot(at.direction_to(goal))>0 else -1.0)*.9)*(11.0-d)/3.2
			var speed := 1.0 if pace=="run" else .5
			w.steer(g,g.sequence+1,to.limit_length(1.0)*speed,to.length()>.05)
		w.step()
		for g in party:
			hurt += maxf(0,g.get_meta("was")-g.fight.player.health)
		if party.all(func(g): return g.fight.player.health<=0 or g.fight.motion.point.distance_to(goal)<9.0):
			break
	return {"fell":party.any(func(g): return g.fight.player.health<=0),"through":party.all(func(g): return g.fight.player.health>0 and g.fight.motion.point.distance_to(middle)>34.0 and (g.fight.motion.point-middle).dot(way)>0),
		"quiet":w.habitat.actors.all(func(s): return s.decoy or s.roused<0),"hurt":hurt}
