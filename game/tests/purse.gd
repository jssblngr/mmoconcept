# What a newcomer earns in an hour, alone, with nothing but what they carry off
# and sell to Nib: for what a first sword should cost (docs/crafting/weapons.md).
# Real fights, 25 seconds between two, and the way back to the well when hurt.
# Nothing for the way to Nib and back, for looking about, or for company, so an
# hour of play brings less than this. Nothing here passes or fails.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/purse.gd -- Dagger 0
extends "res://tests/climb.gd"

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	hearth = Keen.new()
	hearth.mend_below = .92
	var words := OS.get_cmdline_user_args()
	hearth.holds = words[0]
	var total := int(words[1])
	var me := person("Fighter",total)
	if total==0:
		me[0] = "Traveller"
	var pays: Dictionary = preload("res://wardrobe.gd").PRICES
	var line := []
	for foe in PREY:
		var worth_ := 0.0
		var drops: Dictionary = Encounter.FORMS[foe[0]].drops
		for id in drops:
			worth_ += drops[id]*pays.get(id,0)
		var r := solo(me,foe,30,7000)
		var hour: float = 3600.0/r.seconds
		line.append("%s x%d: %.1f glints, %d kills, home %d%%, falls %d" % [foe[0],foe[1],30*foe[1]*worth_*hour,30*foe[1]*hour,100*r.homes/30,r.fell])
	print("%s, %d ranks, an hour: " % [words[0],total]+" | ".join(line))
	quit()
