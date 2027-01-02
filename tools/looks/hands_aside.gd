extends SceneTree
# How far the arms have to be held from the side, so that the hands hang outside what is worn: the numbers of ASIDE in
# game/worn.gd. Run by hands_aside.sh. For each outfit: degrees, and how much of the left and the right hand is in the cloth then.
# The least that leaves nearly nothing in it is the one to take, over all outfits with trousers, and over all with a skirt.
const Traveler = preload("res://traveler.gd")
const Guise = preload("res://guise.gd")
const Book = preload("res://wardrobe.gd")
const Tests = preload("res://tests/worn.gd")
const MOST := 10
const OUTFITS := [["flax","slate"],["fine_shirt","slate"],["quilted_coat","slate"],["flax","skirt_short"],["flax","skirt_long"],
	["fine_shirt","skirt_short"],["common_dress",""]]

func _init():
	go()

func go():
	await process_frame
	var still = load("res://player.gd").new()
	var who := Array(OS.get_cmdline_user_args())
	for body in who if who else load("res://painted.gd").CAST.keys():
		if not Guise.offers(body,Guise.FACE):
			continue
		var actor := Traveler.new()
		actor.set_body(body)
		actor.geared = true
		root.add_child(actor)
		actor.set_guise(Guise.plain(body))
		for outfit in OUTFITS:
			if Book.barred(outfit[0],body) or outfit[1]!="" and Book.barred(outfit[1],body):
				continue
			actor.dress("","",outfit[0],outfit[1],"",false,false,"")
			var line := "%-11s %-24s" % [body," and ".join(outfit)]
			for turn in MOST+1:
				actor.skeleton.set_meta("aside",[turn,turn])
				for i in 5:
					actor.pose(Vector2.ZERO,1.0/60,still,false)
				var inside: Array = Tests.in_cloth(actor)
				line += "  %d: %2d %2d" % [turn,roundi(100*inside[0]),roundi(100*inside[1])]
			print(line)
		actor.free()
	quit()
