# What each weapon in data/weapons.json is worth, alone, against one den at a
# time, in the game's own combat code. The bot walks up and never steps back.
# Numbers for docs/crafting/weapons.md; nothing here passes or fails.
# godot --headless -s tests/arms.gd -- 0 | 100 | 300 | badly   [fights=40]
extends "res://tests/balance.gd"

const DENS := {
	0:[["mill_rat",1],["mill_rat",2],["vicious_rat",1],["shingle_crab",1],["bristleback",1]],
	100:[["mill_rat",3],["dusk_stoat",3],["bristleback",2],["black_bristleback",1],["holt_hound",2],["great_crab",1]],
	300:[["dusk_stoat",3],["holt_hound",3],["black_bristleback",2],["mossback",1],["gloam_hound",1],["sow",1]]}

func _initialize():
	var fights := 40
	for word in OS.get_cmdline_user_args():
		if word.begins_with("fights="):
			fights = int(word.trim_prefix("fights="))
	for word in OS.get_cmdline_user_args():
		if word=="badly":
			var held := []
			for well in [1.0,.5,0.0]:
				held.append(["Maul",well])
			table(100,held,fights)
		elif word.is_valid_int():
			table(int(word),(["Dagger","Short","Sword"] if word=="0" else Duel.Weapons.ALL.keys()).map(func(id): return [id,1.0]),fights)
	quit()

func table(ranks: int,held: Array,fights: int):
	print("| %d ranks: won, Health left, seconds | " % ranks+" | ".join(DENS[ranks].map(func(d): return "%s × %d" % [d[0].replace("_"," "),d[1]]))+" | All |")
	var xp := Duel.experience(spread("Fighter","even",ranks) if ranks else {})
	for h in held:
		Duel.arm = h[0]
		Duel.sits = h[1]
		var cells := []
		var sum := [0.0,0.0]
		for den in DENS[ranks]:
			var won := 0
			var left := 0.0
			var seconds := 0.0
			for i in fights:
				var r := Duel.fight("Fighter" if ranks else "Traveller",xp,den[0],den[1],i+1)
				won += int(not r.fell and not r.timeout)
				left += r.health/fights
				seconds += r.seconds/fights
			sum[0] += 100.0*won/fights/DENS[ranks].size()
			sum[1] += 100.0*left/DENS[ranks].size()
			cells.append("%d%%, %d%%, %.0f s" % [100*won/fights,roundi(left*100),seconds])
		print("| %s%s | %s | %d%%, %d%% |" % [h[0]," sits %.1f" % h[1] if h[1]<1 else ""," | ".join(cells),roundi(sum[0]),roundi(sum[1])])
