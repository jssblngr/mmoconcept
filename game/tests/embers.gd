# Do three Fighters with embers ever do better than two and a Healer (0.80)? They
# must not: docs/teachers.md. Measures, and passes or fails nothing. Bots play
# (evenings.gd, climb.gd); a run of this takes from half a minute to three.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/embers.gd -- at=60 FFH EEE:0.5
# at=ranks    of each of the three
# FFH, FFF, FFE:0.35, EEE:0.5:0.2, WWH:0:0.5   who goes: a Fighter, a Healer, a Fighter with an
#             ember of their own, a Fighter without one who keeps watch. The first number is
#             the part of their ranks in Tending, the second in Keeping watch.
# FFT:0.5, TTT:0.5, FFG:0.5   and since anybody may learn either (turning.gd): T is a Fighter with an
#             ember who has so much of their ranks in healing, G a Healer with so much in fighting.
#             K is a Healer with so much in Mab's Keeping watch, which costs them nothing.
#             As many ranks in two halves took less experience than in one, so this flatters them.
# foe=holt_hound*2    without it, a hunt that suits so many ranks
# n=16 dens=12        so many hunts of so many dens in a row: what each learns in an hour
# others              Fighters with embers never mend themselves, only each other
# born=zo             all three are born to a people (0.82); without it to none
# alone               the first of each by themselves, and the hunt that teaches them most
# hard                one den at a time from full, and how often all of them come home
extends "res://tests/climb.gd"

const SUITS := {60:["holt_hound",2],150:["holt_hound",3],300:["black_bristleback",2]}
const HARD := {60:["black_bristleback",3],150:["gloam_hound",3],300:["gloam_hound",4]}

func with_ember(total: int,tending: float,watch: float) -> Array:
	var t := roundi(total*tending)
	var k := roundi(total*watch)
	var ranks: Dictionary = fighter(total-t-k) if total>t+k else {}
	if t:
		ranks["Tending"] = t
	if k:
		ranks["Watch"] = k
	return ["Fighter",ranks,true]

# So many ranks of the other side, and the rest of their own.
func turned(role: String,total: int,part: float) -> Array:
	var over := roundi(total*part)
	var ranks: Dictionary = fighter(total-over) if role=="Fighter" else healer(total-over)
	var learned: Dictionary = healer(over) if role=="Fighter" else fighter(over)
	for skill in learned:
		var n: int = ranks.get(skill,0)+learned[skill]
		ranks[skill] = mini(n,Training.cap(skill)) if Training.cap(skill)>0 else n
	return [role,ranks]

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth = Keen.new()
	hearth.strikes = true
	hearth.mend_below = .92
	hearth.alone_too = "others" not in OS.get_cmdline_user_args()
	var total := 60
	var n := 16
	var dens := 12
	var foe := []
	var hard := false
	var people := ""
	var who := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("at="): total = int(a.trim_prefix("at="))
		elif a.begins_with("n="): n = int(a.trim_prefix("n="))
		elif a.begins_with("dens="): dens = int(a.trim_prefix("dens="))
		elif a.begins_with("foe="): foe = [a.trim_prefix("foe=").get_slice("*",0),int(a.get_slice("*",1))]
		elif a=="hard": hard = true
		elif a=="alone": pass
		elif a=="others": pass
		elif a.begins_with("born="): people = a.trim_prefix("born=")
		else: who.append(a)
	if people:
		print("born: "+people)
	if foe.is_empty():
		foe = (HARD if hard else SUITS).get(total,["holt_hound",2])
	for w in who:
		var band := []
		for c in w.get_slice(":",0):
			if c in ["T","G"]:
				band.append(turned("Fighter" if c=="T" else "Healer",total,float(w.get_slice(":",1)))+[c=="T",people])
				continue
			if c=="K":
				var over := roundi(total*float(w.get_slice(":",1)))
				band.append(["Healer",healer(total-over).merged({"Watch":over}),false,people])
				continue
			var mixed := with_ember(total,float(w.get_slice(":",1)),float(w.get_slice(":",2)) if w.get_slice_count(":")>2 else 0.0)
			band.append(["Fighter",fighter(total)] if c=="F" else ["Healer",healer(total)] if c=="H" else mixed if c=="E" else mixed.slice(0,2))
			band[-1] = [band[-1][0],band[-1][1],band[-1].size()>2,people]
		if "alone" in OS.get_cmdline_user_args():
			by_self(total,w,band[0],n)
		elif hard:
			come_home(total,w,band,foe,n)
		else:
			learn(total,w,band,foe,n,dens)
	quit(0)

# So many dens in a row, 25 seconds apart. Whoever can mend does so as they walk,
# and they wait only if that wasn't enough to bring everybody to half their Health.
func hunt_on(band: Array,foe: Array,away: float,dens: int,seed_: int) -> Dictionary:
	var out := {"seconds":0.0,"learned":[0,0,0],"fell":0,"homes":0}
	var trip := 2*away/PACE+20
	var states := []
	hearth.fit_at = .5
	hearth.linger = WALK
	for i in dens:
		var r := hearth.den(band,foe,seed_*100+i,states,WALK+minf(trip,240))
		out.seconds += r.seconds
		out.fell += r.fell
		for k in 3:
			out.learned[k] += r.learned[k]
		if r.fit:
			states = r.states.map(func(s): return [s[0],s[1]])
		else:
			# Back to Sella's well and out again.
			out.homes += 1
			out.seconds += trip+(60 if not r.home else 0)
			states = []
	hearth.linger = 0.0
	return out

func learn(total: int,w: String,band: Array,foe: Array,n: int,dens: int):
	var away: float = COMPANY.filter(func(c): return c[0]==foe[0])[0][2]
	var rates := []
	var fell := 0
	var homes := 0
	var mean := 0.0
	for i in n:
		var one := hunt_on(band,foe,away,dens,100+i)
		rates.append((one.learned[0]+one.learned[1]+one.learned[2])/3.0*3600/one.seconds)
		mean += rates[-1]/n
		fell += one.fell
		homes += one.homes
	var off := 0.0
	for r in rates:
		off += (r-mean)*(r-mean)
	print("%d ranks, %s x%d, %-14s each learns %d an hour ±%d   falls a den %.2f, back to the well %d%%" % [total,foe[0],foe[1],w,mean,sqrt(off/maxi(1,n-1)/n),float(fell)/n/dens,100*homes/n/dens])

func come_home(total: int,w: String,band: Array,foe: Array,n: int):
	hearth.fit_at = .75
	var home := 0
	var fell := 0
	for i in n:
		var r := hearth.den(band,foe,i+1,[],120.0)
		home += int(r.home)
		fell += r.fell
	print("%d ranks, %s x%d, %-14s all home %d of %d   falls a den %.1f" % [total,foe[0],foe[1],w,home,n,float(fell)/n])

# One of them by themselves. A Healer's own hand, and that of a Fighter with an ember, mends them.
func by_self(total: int,w: String,me: Array,n: int):
	var best := {"rate":0.0,"where":"nothing"}
	for foe in (PREY+BEYOND if total<100 else LANDS):
		if teaches(me[1],Encounter.FORMS[foe[0]])<=0:
			continue
		var r := solo(me,foe,n,4000)
		if r.learned/r.seconds*3600>best.rate:
			best = {"rate":r.learned/r.seconds*3600,"where":"%s x%d, %.0f s a fight, falls %d of %d" % [foe[0],foe[1],r.fought/n,r.fell,n]}
	print("%d ranks, %-10s alone learns %d an hour at best: %s" % [total,w,best.rate,best.where])
