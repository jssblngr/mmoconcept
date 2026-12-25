# The pull (docs/pull.md), tried outside the game: what a finished lesson takes
# from lessons that stand far from it, and what becomes of it. pull.sh lays the
# game's scripts in a temporary folder, lets everybody learn from everybody
# there, and runs this. The two functions at the top are what a builder needs.
# Everything under them is the test.
#
# turn    a Fighter who becomes a healer, beside tools/classes.py turn
# random  thousands of travellers doing whatever comes to mind
extends SceneTree

const PULL := 4.0/3
# Where a lesson stands: its share of Earth, Sun and Moon. In the game this
# belongs into teachers.json, one for each skill.
static var PLACES := {"Fitness":[1/3.0,1/3.0,1/3.0],"Renewal":[1/3.0,1/3.0,1/3.0],"Endurance":[1/3.0,1/3.0,1/3.0],"Pathfinding":[1/3.0,1/3.0,1/3.0],
	"Force":[1,0,0],"Vanguard":[1,0,0],"Fury":[1,0,0],"Aim":[.8,.1,.1],"Poise":[.7,.15,.15],"Footwork":[.7,.15,.15],"Dodge":[.7,.15,.15],"Challenge":[.6,.35,.05],
	"Mending":[0,1,0],"Solace":[0,1,0],"Stewardship":[0,1,0],"Raising":[0,1,0],"Kindling":[0,1,0],"Spirit":[.1,.8,.1],"Flow":[.1,.8,.1],"Reach":[.3,.65,.05],"Surge":[.3,.65,.05],
	"Circle":[.05,.65,.3],"Wellspring":[0,.5,.5],"Houndlore":[.5,.1,.4],"Tidewalking":[1/3.0,1/3.0,1/3.0],"Watch":[.5,.5,0],"Tending":[.5,.5,0],"Moonlight":[.28,.28,.44]}
# A pull weaker than this is none.
const SLACK := .25

const Training = preload("res://training.gd")
const Wardrobe = preload("res://wardrobe.gd")

# How many ranks of one skill a lesson in another takes, at most.
static func strength(on: String,by: String) -> float:
	var common := 0.0
	for i in 3:
		common += minf(PLACES[on][i],PLACES[by][i])
	var much := PULL*maxf(0,1-3*common)
	return much if much>=SLACK else 0.0

# One lesson was finished by hunting. Whole ranks go, the furthest first and
# the highest of those, and all the experience in them goes into book.kept.
# For each rank that goes one more may come, as far as book.kept pays for it.
# Nothing is ever made or lost: lessons, reserve and kept add up to practice.
# Returns the skills a rank was taken from.
static func lesson_done(book,skill: String) -> Array:
	var gone := []
	var far := furthest(book,skill)
	if not far and book.kept<=0:
		return gone
	book.tug += strength(far,skill) if far else PULL
	while book.tug>=1:
		book.tug -= 1
		far = furthest(book,skill)
		if far:
			take(book,far)
			gone.append(far)
		var rank: int = book.level(skill)
		if book.kept>0 and rank<book.lesson_end(skill):
			var paid := mini(book.kept,Training.threshold(rank+1)-book.lessons[skill])
			book.kept -= paid
			book.lessons[skill] += paid
	return gone

static func furthest(book,by: String) -> String:
	var best := ""
	for skill in book.lessons:
		if book.level(skill)<=0 or strength(skill,by)<.01:
			continue
		var more := strength(skill,by)-strength(best,by) if best else 1.0
		if more>.001 or (more>-.001 and [book.level(skill),skill]>[book.level(best),best]):
			best = skill
	return best

static func take(book,skill: String):
	var rank: int = book.level(skill)
	var left := Training.threshold(rank-1)
	# A lesson only half done goes along with the rank under it.
	book.kept += book.lessons[skill]-left
	book.lessons[skill] = left
	# An open book has as many lessons left in it as before.
	if book.materials.has(skill):
		book.materials[skill] = maxi(rank-1,book.materials[skill]-1)
		book.starts[skill] = mini(rank-1,book.starts[skill])
		# A spent one that has been forgotten back to its first page is gone.
		if book.starts[skill]>=book.materials[skill]:
			book.materials.erase(skill)
			book.starts.erase(skill)
			if book.exhausted==skill: book.exhausted = ""

# ------------------------------------------------------------------ the test

class Turner extends Wardrobe:
	var kept := 0
	var tug := 0.0
	var script_ref
	var taken := 0
	func absorb(gain: int) -> int:
		var studied := focus
		var before := level(focus) if focus else 0
		var earned := super.absorb(gain)
		if studied:
			for i in level(studied)-before:
				taken += script_ref.lesson_done(self,studied).size()
			if focus==studied and lesson_end(studied)<=level(studied):
				exhausted = studied
				focus = ""
			reconcile_lessons()
		return earned
	func unlearn() -> String:
		# What is kept is unpicked with the rest.
		reserve += kept
		kept = 0
		tug = 0
		return super.unlearn()

var faults := 0
func fault(what: String,book):
	faults += 1
	if faults<12:
		print("FAIL ",what," ",JSON.stringify({"l":book.lessons,"m":book.materials,"s":book.starts,"kept":book.kept,"reserve":book.reserve,"practice":book.practice,"focus":book.focus}))

func sound(book,when: String):
	var sum: int = book.kept+book.reserve
	for skill in book.lessons:
		sum += book.lessons[skill]
		if book.lessons[skill]<0: fault("below nothing "+when,book)
	if sum!=book.practice: fault("experience made or lost %d %s" % [sum-book.practice,when],book)
	if book.kept<0 or book.tug<0 or book.tug>=1: fault("kept or tug "+when,book)
	# The game's own check of a save, as a new version of it would read this one.
	var d: Dictionary = JSON.parse_string(JSON.stringify(book.record()))
	d.practice -= book.kept
	if not book.archive.valid_ledger(d): fault("the archive would refuse it "+when,book)

func turner() -> Turner:
	var book := Turner.new()
	book.script_ref = get_script()
	book.profession = "Healer"
	return book

func _initialize():
	var words := OS.get_cmdline_user_args()
	if "turn" in words: turn()
	if "random" in words: random(int(words[words.find("random")+1]) if words.size()>words.find("random")+1 else 1)
	print("faults: ",faults)
	quit(1 if faults else 0)

func give(book,ranks: Dictionary):
	for skill in ranks:
		book.lessons[skill] = Training.threshold(ranks[skill])
		book.practice += book.lessons[skill]

func turn():
	# As in classes.py: six skills at the Earth's corner, five at the Sun's.
	for skill in ["Aim","Footwork","Dodge"]: PLACES[skill] = [1,0,0]
	PLACES.Flow = [0,1,0]
	var sun := ["Mending","Solace","Stewardship","Spirit","Flow"]
	PLACES.Spirit = [0,1,0]
	for total in [100,300,600,1000]:
		var book := turner()
		for i in total:
			var skill: String = ["Force","Vanguard","Aim","Footwork","Dodge","Fury"][i%6]
			book.lessons[skill] = Training.threshold(book.level(skill)+1)
		for skill in book.lessons: book.practice += book.lessons[skill]
		var start: int = book.practice
		var earned := 0
		var paid := 0
		while furthest(book,"Mending") or book.kept>0:
			# The cheapest of the five, one lesson at a time.
			var next := "Mending"
			for skill in sun:
				if book.level(skill)<book.level(next): next = skill
			var rank: int = book.level(next)
			var need: int = Training.threshold(rank+1)-book.lessons.get(next,0)
			book.lessons[next] = Training.threshold(rank+1)
			book.practice += need
			paid += need
			book.materials[next] = rank+9
			book.starts[next] = rank
			lesson_done(book,next)
			earned += 1
			if earned>5000: break
		var healing := 0
		for skill in sun: healing += book.level(skill)
		var straight := 0
		var fund := start+paid
		while 20*5*(straight+1)*(straight+2)<=fund: straight += 1
		print("a Fighter of %d: %d healing lessons earned, a healer of %d. All those hours spent healing from the first day: %d to %d" % [total,earned,healing,straight*5,straight*5+5])

func random(seed_: int):
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_
	# Before 0.63 Ena taught Spirit and Flow, since then Kindling.
	var skills: Array = PLACES.keys().filter(func(skill): return Training.teacher("",skill)!="")
	var lessons := 0
	var taken := 0
	var saves := 0
	for who in 240:
		var book := turner()
		# Most people have a leaning, and change their mind now and then.
		var liking := luck.randi()%3
		for step in 400:
			var roll := luck.randf()
			if roll<.01: liking = luck.randi()%3
			if roll<.03 and book.materials:
				book.manage(book.materials.keys()[luck.randi()%book.materials.size()],"remove")
			elif roll<.032:
				book.glints = 1000
				book.unlearn()
			elif roll<.035:
				# A debt, as from going to ground.
				book.debt += luck.randi_range(1,2000)
			elif not book.focus:
				var skill: String = skills[luck.randi()%skills.size()]
				if PLACES[skill][liking]<.3 and luck.randf()<.8: continue
				var id := Training.teacher("",skill)
				if book.materials.size()>=Training.SLOTS and skill not in book.materials:
					for old in book.materials.keys():
						if book.lesson_end(old)<=book.level(old): book.manage(old,"remove")
				book.collect(id,skill)
				book.manage(skill,"train")
			var before: int = book.practice
			var ranks: int = book.ranks()
			book.absorb(luck.randi_range(1,60)*(1+int(ranks/10.0))*(1+luck.randi()%8))
			if book.practice<before: fault("a lesson cost experience",book)
			lessons += maxi(0,book.ranks()-ranks)
			sound(book,"at step %d" % step)
			if step%25==0:
				# Out of the world and in again.
				var data: Dictionary = JSON.parse_string(JSON.stringify(book.record()))
				var again := turner()
				again.kept = book.kept
				again.tug = book.tug
				again.restore_record(data)
				sound(again,"after a save")
				for skill in book.lessons:
					if again.lessons.get(skill)!=book.lessons[skill] or again.materials.get(skill)!=book.materials.get(skill): fault("a save changed "+skill,book)
				if again.reserve!=book.reserve: fault("a save changed the reserve",book)
				again.taken = book.taken
				book = again
				saves += 1
		taken += book.taken
	print("%d travellers, %d ranks gained, %d taken across, %d saves" % [240,lessons,taken,saves])
