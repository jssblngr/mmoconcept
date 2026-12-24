# Weapons that ask for training (docs/arms.md). Runs on the copy that trial.sh
# makes. Every weapon here is a trial: how much of a blow it does, how often it
# swings, what a swing costs in Balance and how many more go wide.
#
# dagger   a newcomer of each people with the sword of today and with a dagger,
#          untrained and with the first ten ranks
# weapons  a Fighter of 100 and of 300 ranks with each weapon, alone
extends "peoples.gd"

const ARMS := {
	"sword of today":{"blow":1.0,"every":.85,"cost":31.0},
	"dagger":{"blow":.5,"every":.5,"cost":16.0},
	"short sword":{"blow":.75,"every":.65,"cost":23.0},
	"battle axe, at ease":{"blow":2.0,"every":1.6,"cost":62.0},
	"battle axe, clumsy":{"blow":1.6,"every":2.1,"cost":72.0,"wide":.15},
	"battle axe, half learned":{"blow":1.8,"every":1.85,"cost":67.0,"wide":.07},
	"pike, at its length":{"blow":1.2,"every":1.05,"cost":37.0},
}

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	for word in OS.get_cmdline_user_args():
		if word in BORN:
			only = word
	for word in OS.get_cmdline_user_args():
		if word in ["dagger","weapons"]:
			call(word)
	quit()

func wield(name: String):
	Training.TRY = Training.TRY.duplicate()
	Training.TRY.arm = ARMS[name]

func dagger():
	const PREY := [["mill_rat",1],["mill_rat",2],["vicious_rat",1],["bristleback",1],["grey_strider",1]]
	print("| Alone: won, Health left | "+" | ".join(PREY.map(func(x): return "%s%s" % [x[0].replace("_"," ")," × %d" % x[1] if x[1]>1 else ""]))+" |")
	print("|---|"+"---|".repeat(PREY.size()))
	for total in [0,10]:
		for who in peoples():
			for name in ["sword of today","dagger"]:
				wield(name)
				var cells := []
				for x in PREY:
					var r := bouts(who,"Traveller",{"Fitness":5,"Endurance":5} if total else {},x[0],x[1],60)
					cells.append("%d%%, %d%%" % [roundi(r.won*100),roundi(r.left*100)])
				print("| %s, %d ranks, %s | %s |" % [who,total,name," | ".join(cells)])

func weapons():
	const PREY := {100:[["mill_rat",3],["dusk_stoat",3],["bristleback",2],["black_bristleback",1],["holt_hound",2]],300:[["dusk_stoat",3],["holt_hound",3],["black_bristleback",2],["mossback",1],["gloam_hound",1]]}
	for total in PREY:
		print("| A Fighter of %d ranks, alone: won, Health left, seconds | " % total+" | ".join(PREY[total].map(func(x): return "%s × %d" % [x[0].replace("_"," "),x[1]]))+" |")
		print("|---|"+"---|".repeat(PREY[total].size()))
		for name in ARMS:
			wield(name)
			var cells := []
			for x in PREY[total]:
				var r := bouts("Nobody","Fighter",spread("Fighter","even",total),x[0],x[1],24)
				cells.append("%d%%, %d%%, %.0f s" % [roundi(r.won*100),roundi(r.left*100),r.seconds])
			print("| %s | %s |" % [name," | ".join(cells)])
