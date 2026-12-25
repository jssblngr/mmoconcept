# Who can hunt what, and where it lives (0.77). For a lone traveller of so many
# ranks: how much each creature still teaches, how a fight with one of them and
# with a whole den of them goes in the real combat code (duel.gd), and how many
# live at each distance from Pebblewick. A measurement, not a suite.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/prey.gd -- role=Fighter
# Healer is the other. ranks=0,3,6 for only those. arm=Dagger is what a newcomer holds, the sword if left out. out= writes all of it as JSON. The tables in docs/hunting.md are made from it.
extends SceneTree

const Duel = preload("res://tests/duel.gd")
const Balance = preload("res://tests/balance.gd")
const Training = preload("res://training.gd")
const Encounter = preload("res://encounter.gd")
const Content = preload("res://content.gd")
const Ground = preload("res://world/ground.gd")
const RANKS := [0,3,6,10,20,35,50,75,100,150,200,300,500]
const RINGS := [250,420,650,1050,1500,2500,100000]
const SEEDS := 6
const RUNS := ["herd","flock","wary","prowler","skittish"]

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var role := ""
	var out := ""
	var wanted: Array = RANKS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="): role = a.substr(5)
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("arm="): Duel.arm = a.substr(4)
		if a.begins_with("ranks="): wanted = Array(a.substr(6).split(",")).map(func(n): return int(n))
	var map = preload("res://motion.gd").new().map
	var home := Vector2.ZERO
	for f in map.fonts:
		if f.name=="PebblewickFont":
			home = f.at
	var lives := {}      # variant: how many in each ring
	var size := {}       # and how many to a den, weighed by dens
	var bearing := {}
	for den in map.dens:
		if Ground.under(den.at):
			continue
		var kind: Dictionary = Encounter.KINDS[den.creature]
		var mix := Encounter.den_mix(kind,den.variant)
		var whole: float = mix.reduce(func(a,b): return a+b,0.0)
		var ring := 0
		while den.at.distance_to(home)>=RINGS[ring]:
			ring += 1
		for i in mix.size():
			if mix[i]<=0:
				continue
			var id: String = kind.forms[i].id
			if not lives.has(id):
				lives[id] = RINGS.map(func(_r): return 0.0)
				size[id] = [0.0,0.0]
			lives[id][ring] += den.count*mix[i]/whole
			size[id][0] += den.count*mix[i]/whole
			size[id][1] += mix[i]/whole
	var all := []
	for total in wanted:
		var ranks: Dictionary = Balance.spread(role if role else "Fighter","even",total)
		var xp := Duel.experience(ranks)
		var at := Training.standing(xp,0)
		for id in lives:
			var form: Dictionary = Encounter.FORMS[id]
			var teaches := Training.teaching(at,form.lesson)
			if form.lesson-at>9 or form.habit in ["lure","swarm"]:
				continue
			var row := {"role":role,"ranks":total,"standing":at,"id":id,"name":form.name,"lesson":form.lesson,"teaches":teaches,"xp":roundi(form.xp*teaches),"den":size[id][0]/size[id][1]}
			# What runs away is a matter of catching it, not of winning.
			if teaches>.05 and form.get("damage",0.0)>0 and form.habit not in RUNS:
				var one := Duel.many(role,xp,id,1,SEEDS)
				row["alone"] = [one.rate,one.taken,one.seconds]
				var many := maxi(1,roundi(row.den))
				if many>1:
					var pack := Duel.many(role,xp,id,many,SEEDS)
					row["pack"] = [pack.rate,pack.taken,pack.seconds]
			all.append(row)
	# Until how many ranks each teaches a third of what it could, and anything.
	var until := {}
	for total in range(0,1201):
		var at := Training.standing(Duel.experience(Balance.spread(role if role else "Fighter","even",total)),0)
		for id in lives:
			var teaches := Training.teaching(at,Encounter.FORMS[id].lesson)
			var e: Array = until.get_or_add(id,[0,0])
			if teaches>=Training.STANDING.little_below: e[0] = total
			if Encounter.FORMS[id].xp*teaches>=1: e[1] = total
	var text := JSON.stringify({"until":until,"rings":RINGS,"lives":lives,"rows":all})
	if out:
		FileAccess.open(out,FileAccess.WRITE).store_string(text)
	print(role," ",all.size()," rows")
	quit()
