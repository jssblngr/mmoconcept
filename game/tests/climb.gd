# How a Healer gets on who strikes for themselves, which is what a new one does:
# they hunt easy creatures alone and mend themselves in between. In the game's
# own server code. Numbers for docs/economy.md; nothing here passes or fails.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/climb.gd -- Healer seed=1
#
# Fighter or Healer   alone, from nothing to sixty ranks
# at=80               what an hour brings at so many ranks: alone, and in a three
#                     whose Healer only mends, or strikes too while nobody is hurt
extends "res://tests/evenings.gd"

# Which, how many, and how far from the font (the middle one of the five nearest
# dens on the map). Alone one can take a single one of a pair or a pack.
const PREY := [["mill_rat",1,120.0],["mill_rat",2,120.0],["shingle_crab",1,660.0],["reed_stoat",1,460.0],["reed_stoat",2,460.0],["bristleback",1,540.0],["dusk_stoat",1,790.0]]
const BEYOND := [["pale_bristleback",1,736.0],["holt_hound",1,926.0],["black_bristleback",1,1159.0],["redjaw_scout",1,1393.0]]
const COMPANY := [["mill_rat",3,110.0],["shingle_crab",3,574.0],["reed_stoat",2,422.0],["dusk_stoat",3,711.0],["pale_bristleback",2,736.0],["holt_hound",2,926.0],["holt_hound",3,819.0],["sow",3,950.0],["black_bristleback",2,1159.0],["grey_wolf",3,1450.0],["redjaw_warrior",2,1628.0],["gloam_hound",2,1614.0]]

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
		elif between:
			if g.book.profession=="Healer" and p.health<p.vitality*.98 and p.spirit>2 and not f.care.self_active:
				request += 1
				w.action(g,request,"mend","","on")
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
	for word in OS.get_cmdline_user_args():
		if word in ["Fighter","Healer"]:
			role = word
		elif word.begins_with("seed="):
			base = int(word.trim_prefix("seed="))
		elif word.begins_with("at="):
			at = int(word.trim_prefix("at="))
	if at:
		hour(at,base)
	else:
		climb(role,base)
	quit(0)

func person(role: String,total: int) -> Array:
	return [role,fighter(total) if role=="Fighter" else healer(total)]

# One after another, alone, back to the well when they are too badly hurt.
func solo(me: Array,foe: Array,dens: int,seed_: int) -> Dictionary:
	var out := {"learned":0.0,"seconds":0.0,"homes":0}
	var states := []
	var trip: float = 2*foe[2]/PACE+20
	for i in dens:
		var r := hearth.den([me],[foe[0],foe[1]],seed_+i,states,minf(trip,90) if me[0]=="Healer" else 1.0)
		out.learned += r.learned[0]
		out.seconds += r.seconds+WALK
		if r.fit:
			states = r.states.map(func(s): return [s[0],minf(s[2],s[1]+s[3]*WALK)])
		else:
			out.homes += 1
			out.seconds += trip+(60 if not r.home else 0)
			states = []
	return out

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

func hour(total: int,base: int):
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
	var c := chain(members,foe,foe[2],dens,seed_)
	var hours: float = c.seconds/3600
	return {"F":(c.learned[0]+c.learned[1])/2.0/hours,"H":c.learned[2]/hours,"all":(c.learned[0]+c.learned[1]+c.learned[2])/hours,"fell":c.fell,"homes":c.homes}
