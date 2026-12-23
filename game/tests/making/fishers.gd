extends "res://tests/making/anglers.gd"

# An angler for tools/film.sh (docs/crafting/fishing.md):
#
#   sh tools/film.sh /tmp/trout.avi work=aroo_rocks mind=fishers way=careful fish=trout hour=15 seconds=45
#
# fish leaves only that kind in the water. fish=old puts a mackerel on the
# hook near the pier head, for the old one to take.

const SPOTS := {"chub":Vector2(2015.2,3757),"trout":Vector2(2015.2,3764),"eel":Vector2(2015.2,3760),
	"mackerel":Vector2(1315,3944),"flounder":Vector2(1315,3946),"pollock":Vector2(1300,3926.6),"old":Vector2(1288.6,3926.5)}
var rules
var seeded := 1
var began := false

func _init(way: String,seeded_: int,tuning: Dictionary):
	super(way,"",Vector2.ZERO,seeded_)
	seeded = seeded_
	sea = Vector2(tuning.open[0],tuning.open[1])
	still_water = tuning.holes.is_empty()

func prepare(scene,asked: Dictionary):
	work = asked.work
	rules = scene.making.works[work]
	at = rules.at
	rules.rng.seed = seeded
	if Fishing.ROD not in scene.book.visits:
		scene.book.visits.append(Fishing.ROD)
	var fish: String = asked.get("fish","")
	if fish:
		rules.stock = rules.stock.filter(func(e): return e[0].kind==fish or fish=="old" and e[0].kind=="mackerel")
		rules.shoal = []
		for entry in rules.stock:
			entry[0] = entry[0].duplicate()
			entry[0].always = entry[0].n
			rules.shoal.append_array(entry[1])
		scene.motion.point = SPOTS[fish]
		if fish=="pollock":
			sea = Vector2.DOWN
	if fish in ["pollock","old"]:
		ashore = Vector2(1321,3928)
	set_meta("fish",fish)

func act(sees: Dictionary) -> Array:
	if sees.at_it and not began and get_meta("fish")=="old":
		began = true
		var line = rules.lines.values()[0]
		var small = rules.shoal.filter(func(f): return f.kind=="mackerel")[0]
		small.arrive(Vector2(1281.5,3929),Vector2(1281.5,3929))
		small.state = Fish.TAKING
		rules.hooked(line,small)
	return mind(sees)
