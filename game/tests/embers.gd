# Do three Fighters with embers ever do better than two and a Healer (0.78)? They
# must not: docs/teachers.md. Measures, and passes or fails nothing. Bots play
# (evenings.gd, climb.gd); a run of this takes from half a minute to three.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/embers.gd -- at=60 FFH EEE:0.5
# at=ranks    of each of the three
# FFH, FFF, FFE:0.35, EEE:0.5:0.2, WWH:0:0.5   who goes: a Fighter, a Healer, a Fighter with an
#             ember of their own, a Fighter without one who keeps watch. The first number is
#             the part of their ranks in Tending, the second in Keeping watch.
# foe=holt_hound*2    without it, a hunt that suits so many ranks
# n=16 dens=12        so many hunts of so many dens in a row: what each learns in an hour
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

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth = Keen.new()
	hearth.strikes = true
	hearth.mend_below = .92
	var total := 60
	var n := 16
	var dens := 12
	var foe := []
	var hard := false
	var who := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("at="): total = int(a.trim_prefix("at="))
		elif a.begins_with("n="): n = int(a.trim_prefix("n="))
		elif a.begins_with("dens="): dens = int(a.trim_prefix("dens="))
		elif a.begins_with("foe="): foe = [a.trim_prefix("foe=").get_slice("*",0),int(a.get_slice("*",1))]
		elif a=="hard": hard = true
		else: who.append(a)
	if foe.is_empty():
		foe = (HARD if hard else SUITS).get(total,["holt_hound",2])
	for w in who:
		var band := []
		for c in w.get_slice(":",0):
			var mixed := with_ember(total,float(w.get_slice(":",1)),float(w.get_slice(":",2)) if w.get_slice_count(":")>2 else 0.0)
			band.append(["Fighter",fighter(total)] if c=="F" else ["Healer",healer(total)] if c=="H" else mixed if c=="E" else mixed.slice(0,2))
		if hard:
			come_home(total,w,band,foe,n)
		else:
			learn(total,w,band,foe,n,dens)
	quit(0)

func learn(total: int,w: String,band: Array,foe: Array,n: int,dens: int):
	hearth.fit_at = .5
	var away: float = COMPANY.filter(func(c): return c[0]==foe[0])[0][2]
	var rates := []
	var fell := 0
	var homes := 0
	var mean := 0.0
	for i in n:
		var one := chain(band,foe,away,dens,100+i)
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
