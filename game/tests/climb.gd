# How a Healer gets on who strikes for themselves, which is what a new one does:
# they hunt easy creatures alone and mend themselves in between. In the game's
# own server code. Numbers for docs/economy.md; nothing here passes or fails.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/climb.gd -- Healer seed=1
#
# Fighter or Healer   alone, from nothing to sixty ranks
# at=80               what an hour brings at so many ranks: alone, and in a three
#                     whose Healer only mends, or strikes too while nobody is hurt
#                     (with "alone", only the first)
# same                one kind of creature again and again, as the ranks go up
# lone at=150         everything they could hunt alone, as many at once as live in
#                     one den: a Fighter, a Healer, and one built for the road
extends "res://tests/evenings.gd"

# Which, how many, and how far from the font (the middle one of the five nearest
# dens on the map). Alone one can take a single one of a pair or a pack.
const PREY := [["mill_rat",1,120.0],["mill_rat",2,120.0],["shingle_crab",1,660.0],["reed_stoat",1,460.0],["reed_stoat",2,460.0],["bristleback",1,540.0],["dusk_stoat",1,790.0]]
const BEYOND := [["pale_bristleback",1,736.0],["holt_hound",1,926.0],["black_bristleback",1,1159.0],["redjaw_scout",1,1393.0]]
const COMPANY := [["mill_rat",3,110.0],["shingle_crab",3,574.0],["reed_stoat",2,422.0],["dusk_stoat",3,711.0],["pale_bristleback",2,736.0],["holt_hound",2,926.0],["holt_hound",3,819.0],["sow",3,950.0],["black_bristleback",2,1159.0],["grey_wolf",3,1450.0],["redjaw_warrior",2,1628.0],["gloam_hound",2,1614.0]]

const LANDS := [["mill_rat",1,120.0],["shingle_crab",1,574.0],["reed_stoat",2,422.0],["bristleback",1,464.0],["cove_crab",1,1614.0],["redjaw_forager",2,1030.0],["bog_toad",1,1137.0],["grey_strider",1,764.0],["dusk_stoat",3,711.0],["redjaw_worker",1,1089.0],["pale_bristleback",1,736.0],["redjaw_scout",1,1393.0],["sow",1,950.0],["grey_wolf",3,1450.0],["mossback",1,721.0],["crested_strider",1,1169.0],["holt_hound",2,926.0],["redjaw_broodling",5,2772.0],["black_bristleback",1,1159.0],["surf_hound",1,1225.0],["redjaw_warrior",2,1628.0],["gloam_hound",2,1614.0],["lichen_mossback",1,1541.0],["brown_bear",1,2234.0],["redjaw_guard",1,2218.0]]

class Keen extends Hearth:
	var strikes := true
	func nearest(f,foes: Array):
		var near = null
		for s in foes:
			if s.health>0 and (near==null or f.motion.point.distance_to(s.point)<f.motion.point.distance_to(near.point)):
				near = s
		return near

	func bot(w,g,party: Array,foes: Array) -> bool:
		var f = g.fight
		var p = f.player
		if party.size()>1:
			if g.book.profession!="Healer" or between or not strikes or p.health<=0:
				return super.bot(w,g,party,foes)
			for o in party:
				var q = o.fight.player
				if o!=g and not o.has_meta("gone") and (q.health<q.vitality*mend_below):
					return super.bot(w,g,party,foes)
			g.set_meta("patient",null)
		else:
			if g.book.profession=="Healer" and p.health<p.vitality*.95 and p.spirit>2 and not f.care.self_active:
				request += 1
				w.action(g,request,"mend","","on")
			if between:
				w.steer(g,g.sequence+1,Vector2.ZERO,false)
				return true
		var near = nearest(f,foes)
		if near:
			w.steer(g,g.sequence+1,f.motion.point.direction_to(near.point),true)
		return true

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth = Keen.new()
	hearth.mend_below = .92
	var role := "Fighter"
	var base := 1
	var at := 0
	var company := true
	var rats := false
	var all := false
	for word in OS.get_cmdline_user_args():
		if word in ["Fighter","Healer"]:
			role = word
		elif word.begins_with("seed="):
			base = int(word.trim_prefix("seed="))
		elif word=="alone":
			company = false
		elif word=="lone":
			all = true
		elif word=="same":
			rats = true
		elif word.begins_with("at="):
			at = int(word.trim_prefix("at="))
	if rats:
		for foe in [["mill_rat",1,120.0],["mill_rat",3,110.0],["reed_stoat",2,422.0]]:
			same(role,foe,base)
	elif all:
		lone(at)
	elif at:
		hour(at,base,company)
	else:
		climb(role,base)
	quit(0)

func person(role: String,total: int) -> Array:
	return [role,fighter(total) if role=="Fighter" else healer(total)]

# One after another, alone, with 25 seconds between two. A Healer mends in the
# fight and as they walk on, and waits only if that wasn't enough. Everybody goes
# on as long as another fight like the hardest so far would leave them something,
# and only then back to the well.
func solo(me: Array,foe: Array,dens: int,seed_: int) -> Dictionary:
	var out := {"learned":0.0,"seconds":0.0,"homes":0,"fell":0,"lost":0.0,"fought":0.0}
	var states := []
	var trip: float = 2*foe[2]/PACE+20
	var mends: bool = me[0]=="Healer" or me.size()>2 and me[2]     # or a Fighter with an ember
	var worst := 0.0
	hearth.linger = WALK if mends else 0.0
	for i in dens:
		var had: float = states[0][0] if states else 1.0
		hearth.fit_at = clampf(worst*1.2+.1,.2,.95) if mends else .02
		var r := hearth.den([me],[foe[0],foe[1]],seed_+i,states,WALK+minf(trip,90) if mends else 1.0)
		var spent: float = had-(r.after[0] if r.after else 0.0)
		worst = maxf(worst,spent)
		out.lost += maxf(0,spent)
		out.learned += r.learned[0]
		out.seconds += r.seconds+(0.0 if mends else WALK)
		out.fought += r.fought
		out.fell += int(not r.home)
		if r.fit and r.states[0][0]>worst*1.2+.1-.02:
			states = r.states.map(func(s): return [s[0],s[1]])
		else:
			out.homes += 1
			out.seconds += trip+(60 if not r.home else 0)
			states = []
	hearth.fit_at = .75
	hearth.linger = 0.0
	return out

# The same creature again and again, as the ranks go up.
func same(role: String,foe: Array,seed_: int):
	for total in [0,5,10,20,30,40,60]:
		var me := person(role,total)
		var n := 40
		var r := solo(me,foe,n,seed_*1000)
		print("%s, %d ranks, %s x%d: a fight %.1f s, costs %.0f%% of their Health, back to the well after %s fights, falls %d of %d, learns %d a fight, %d an hour" % [role,total,foe[0],foe[1],r.fought/n,100*r.lost/n,"%.1f" % (float(n)/r.homes) if r.homes else "no",r.fell,n,roundi(r.learned/n),r.learned/r.seconds*3600])

func lone(total: int):
	for me in [person("Fighter",total),person("Healer",total),["Healer",spread("Healer","wayfarer",total)]]:
		var rows := []
		for foe in LANDS:
			if teaches(me[1],Encounter.FORMS[foe[0]])>0:
				var r := solo(me,foe,8,5000)
				if r.fell<=2:
					rows.append([roundi(r.learned/r.seconds*3600),foe[0],roundi(r.fought/8)])
		rows.sort_custom(func(a,b): return a[0]>b[0])
		print("%d ranks, %s, experience an hour: %s" % [total,me[0]+(" for the road" if me[1].has("Tidewalking") and me[0]=="Healer" else ""),", ".join(rows.map(func(r): return "%s %d (%d s a fight)" % [r[1],r[0],r[2]])) if rows else "nothing that teaches them can be beaten"])

func climb(role: String,base: int):
	var xp := 0.0
	var t := 0.0
	var homes := 0
	var dens := 0
	var marks := [10,20,30,40,50,60]
	var line := []
	while marks and t<20*3600:
		var n: int = fighters(xp) if role=="Fighter" else healers(xp)
		while marks and n>=marks[0]:
			line.append("%d after %.0f min" % [marks.pop_front(),t/60])
		var me := person(role,n)
		var best := 0.0
		for foe in PREY:
			if teaches(me[1],Encounter.FORMS[foe[0]])<=0:
				continue
			var r := solo(me,foe,5,base*1000+int(xp)%977*10)
			homes += r.homes
			dens += 5
			best = maxf(best,r.learned/r.seconds)
		if best<=0:
			break
		var step := maxf(40.0,xp*.12)
		xp += step
		t += step/best
	print("%s %d: %s of hunting. To the well after %d%% of fights" % [role,base,", ".join(line),100.0*homes/maxi(1,dens)])

func hour(total: int,base: int,company: bool):
	var line := []
	for role in ["Fighter","Healer"]:
		var me := person(role,total)
		var best := {"rate":0.0,"where":"nothing"}
		for foe in PREY+BEYOND:
			if teaches(me[1],Encounter.FORMS[foe[0]])<=0:
				continue
			var r := solo(me,foe,10,base*1000)
			if r.learned/r.seconds*3600>best.rate:
				best = {"rate":r.learned/r.seconds*3600,"where":"%s x%d, to the well %d%%" % [foe[0],foe[1],r.homes*10]}
		line.append("%s alone %d (%s)" % [role,best.rate,best.where])
	if not company:
		print("%d ranks, seed %d, experience an hour: %s" % [total,base,"; ".join(line)])
		return
	var members := [person("Fighter",total),person("Fighter",total),person("Healer",total)]
	for strikes in [false,true]:
		hearth.strikes = strikes
		# Three dens of each kind they can learn from, then the best two for longer.
		var tried := []
		for foe in COMPANY:
			if worth(members,foe)>0:
				tried.append([together(members,foe,3,base*10).all,foe])
		tried.sort_custom(func(a,b): return a[0]>b[0])
		var best := {"all":-1.0}
		for row in tried.slice(0,2):
			var r := together(members,row[1],8,base*10+1)
			if r.all>best.all:
				best = r
				best.where = "%s x%d, falls %.1f, to the well %d%%" % [row[1][0],row[1][1],r.fell/8.0,r.homes*100/8]
		line.append("in a three, a Healer who %s: Fighter %d, Healer %d (%s)" % ["strikes too" if strikes else "only mends",best.F,best.H,best.where])
	print("%d ranks, seed %d, experience an hour: %s" % [total,base,"; ".join(line)])

func together(members: Array,foe: Array,dens: int,seed_: int) -> Dictionary:
	# They go on with half their Health, not only with three quarters.
	hearth.fit_at = .5
	var c := chain(members,foe,foe[2],dens,seed_)
	hearth.fit_at = .75
	var hours: float = c.seconds/3600
	return {"F":(c.learned[0]+c.learned[1])/2.0/hours,"H":c.learned[2]/hours,"all":(c.learned[0]+c.learned[1]+c.learned[2])/hours,"fell":c.fell,"homes":c.homes}
