extends RefCounted

const Wardrobe = preload("res://wardrobe.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Voices = preload("res://voices.gd")
const Angling = preload("res://angling.gd")
const Needs = preload("res://needs.gd")
const Lean = preload("res://lean.gd")
const Coal = preload("res://coal.gd")
const Earth = preload("res://earth.gd")
const Fallow = preload("res://fallow.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Strays = preload("res://strays.gd")
const Refuge = preload("res://refuge.gd")
const Barley = preload("res://barley.gd")
const Supper = preload("res://supper.gd")
const Ailing = preload("res://ailing.gd")
const Hearsay = preload("res://hearsay.gd")
const Sunfire = preload("res://sunfire.gd")
const Named = preload("res://named.gd")
const ROD_TOPIC := "May I borrow a rod?"
const Archery = preload("res://archery.gd")
const Tools = preload("res://tools.gd")
const ARCHER := "fletcher"      # who lends the practice bow, to anybody
const BOW_TOPIC := "May I borrow a bow?"
const Toll = preload("res://toll.gd")
const Haul = preload("res://haul.gd")
const Content = preload("res://content.gd")
const Torch = preload("res://torch.gd")
const MAYOR := "chum"           # so they say
const SENDER := "quay"          # Tarn, who sends newcomers to him
const APPROVED := "approved"    # a mark on whoever has been, once Tarn has asked
static var chance := RandomNumberGenerator.new()
# Before a good's id, in what is said to Nib: every one of them, not just one.
const ALL := "all "
const ASK_MAP := "Did you say something about a map?"

static func glints(count: int) -> String:
	return "1 glint" if count==1 else "%d glints" % count

# Going to ground. Solo play and the server both come here; a Healer's raise
# does not. What it costs is hidden, and told in words beforehand (earth.gd).
static func depart(book):
	var fight = book.fight
	var motion = fight.motion
	var day: float = motion.weather.day if motion.weather else 0.0
	if motion.weather:
		motion.weather.new_stars.light(day)
	# And a Healer's ember goes dark (coal.gd).
	var gone := Coal.put_out(book)
	var from := Earth.nearest(book,motion.point)
	motion.storey = 0
	motion.crossed = false
	motion.point = motion.resume(Earth.lap(from))
	var prior = fight.player
	fight.player = Encounter.Player.new()
	fight.player.spirit = prior.spirit
	fight.player.quiet = prior.quiet
	fight.player.facing = from.at.direction_to(motion.point)
	fight.care.release()
	if fight.archery:
		fight.archery.lower()
	book.bind(fight)
	fight.player.balance = fight.player.capacity
	fight.player.health = Earth.DATA.health
	fight.engaged = null
	motion.velocity = Vector2.ZERO
	book.earth.mud = Earth.DATA.mud
	fight.log_event(Earth.WORDS.up)
	if gone:
		fight.log_event(gone)
	if Earth.owe(book,day)>0:
		fight.log_event(Earth.WORDS.owed)

# Once a second for whoever is on their feet: his statue under their hand, and
# what they owe him wearing off. True when it is worth saving.
static func grounded(book,seconds: float,busy: bool) -> bool:
	if book.fight.player.health<=0:
		return false
	var line := Earth.touch(book,book.fight.motion.point,book.fight.motion.storey)
	if line:
		book.fight.log_event(line)
	return Earth.wear(book,seconds,busy) or line!=""

# A lake and whoever is out on it, once a second: what its ice says before it
# goes, and when it does, the shore (motion.gd). Busy is in the middle of a fight,
# which nobody is taken out of while they have dry land. The line to tell them.
static func ice(book,busy: bool) -> String:
	var motion = book.fight.motion
	var line := ""
	if not busy or motion.adrift():
		line = motion.thaw()
		if motion.swept>0:
			soak(book,motion.swept,motion.dared)
	return line if line else motion.listen()

# What the water takes. A torch goes out in it, always. Whoever heard the ice and
# stayed out there all the same comes ashore winded and hurt, the worse the
# further out they were, but on their feet. Prototype tuning (docs/decisions.md).
const CHILL := Vector2(.1,.5)        # of their health, near the shore and far out
const FAR := 150.0                   # metres
const SPARED := 20.0                 # health the cold never takes
static func soak(book,metres: float,dared: bool):
	book.hold(Wardrobe.TORCH,"")
	var p = book.fight.player
	if not dared or p.health<=0:
		return
	p.balance = 0
	p.health = maxf(minf(p.health,SPARED),p.health-p.vitality*lerpf(CHILL.x,CHILL.y,clampf(metres/FAR,0,1)))

static func recover(fight,tending: bool,following: bool,safe: bool,dt: float) -> bool:
	if not tending:
		return false
	if following or not safe or fight.player.health<=0:
		return false
	if fight.player.health<fight.player.vitality:
		fight.player.glow()
	var rate := 10.0
	fight.player.health = minf(fight.player.vitality,fight.player.health+dt*rate)
	if fight.player.health>=fight.player.vitality:
		tending = false
		fight.log_event("The waters settle. You are well.")
	return tending

# Opening a conversation. Decided where the traveller's record lives (the
# server online, the game solo), because hidden teachers and the options a
# teacher offers depend on things the client is not told.
static func greet(book,id: String,context:={}) -> Dictionary:
	var person = Residents.PEOPLE[id]
	var message: String = person.hello
	if book.reviewing==Refuge.SLATE:
		book.reviewing = ""
	if not allowed(book,id,context) and not hidden(book,id):
		message = Training.COURSES[id].lines.refuse
	if id==Training.CHAMPION.resident:
		message = encourage(book)
	# One rat short of the first lesson (0.119): said out loud, since nothing else does.
	if id==BRAM and id in book.visits and one_short(book):
		message = Content.hint("bram_close")
	if id=="care" and book.profession=="Traveller":
		message = "You’ve seen a hunt. Will you stand in front or put someone back on their feet? Train with Bram, and Varn will make a Fighter of you. Healers begin with me." if book.practice else preload("res://content.gd").hint("sella_first_hunt")
		if Coal.lit(book):
			message = Coal.DATA.sella.lit
		elif Wardrobe.CALLED in book.visits:
			message = "You’ve been to the spring, haven’t you? Ask me about the Healer. I’ve something for you."
		elif Coal.awake(book):
			message = Coal.DATA.sella.ready
		elif Coal.carried(book):
			message = Coal.DATA.sella.waits[book.coal]
	elif id=="care" and book.profession=="Fighter":
		if Coal.carried(book):
			message = Coal.DATA.sella.ready if Coal.awake(book) else Coal.DATA.sella.waits[book.coal]
		else:
			var seen := Coal.shown_sella(book)
			if seen:
				message = seen
	if id=="care" and Coal.dark(book):
		message = Coal.DATA.sella.dark
	if Coal.keeps(id) and Coal.hello(book):
		message = Coal.hello(book)
	# "See the mayor," says Tarn, and nothing else. What it was about nobody asks.
	if id==MAYOR and SENDER in book.visits and id not in book.visits:
		message = Content.hint("mayor_found")
	elif id==SENDER and MAYOR in book.visits and APPROVED not in book.visits:
		book.visits.append(APPROVED)
		message = Content.hint("mayor_approved")
	var teaches := false
	if id in Wardrobe.Training.COURSES:
		var role = Wardrobe.Training.COURSES[id].role
		if id=="spring" and book.profession=="Traveller":
			message = "You can work on Endurance before you choose a path. It’ll help you survive the journey north."
		elif role and role!=book.profession and not book.heard.has(id+"/role") and (book.profession=="Traveller" or book.barehanded(id) or allowed(book,id,context)):
			# Once a session is enough; after that they have other things to say.
			book.heard[id+"/role"] = [role]
			teaches = true
			if book.profession=="Traveller":
				message = "I teach "+role+"s. Bram teaches everyone in the yard. Varn or Sella can help you choose a path."
			else:
				# They teach anybody now, and say first what it does (turning.gd).
				message = Training.TURNING.words.no_ember if book.barehanded(id) else Training.COURSES[id].lines.pulls
	if id==ARCHER:
		fill_quiver(book)
	var known: bool = id in book.visits
	if id in book.visits:
		# Guidance they still need is repeated as it stands. Otherwise a
		# returning traveller hears something new (0.43, voices.gd).
		# Whoever is missing something has that on their mind first (needs.gd).
		# Before that, whoever has been hurt (ailing.gd), and after it what they would like for supper.
		var missed := Ailing.on_their_mind(book,id,context)
		if not missed and context.has("day"):
			missed = Needs.on_their_mind(book,id,context.day,chance)
			if not missed and message==person.hello:
				missed = Supper.on_their_mind(book,id,context.day)
		if Coal.keeps(id) and Coal.hello(book):
			pass
		elif missed and teaches and missed.length()+message.length()>=Content.SAID:
			# Both won't fit. What they teach can wait until next time; nothing else here can.
			message = missed
			book.heard.erase(id+"/role")
		elif message!=person.hello:
			message = (missed if missed else "Welcome back.")+" "+message
		else:
			var noticed := Lean.notice(book,id) if context.get("chart",false) and not missed else ""
			var called := Refuge.hail(book,id,chance)+Barley.hail(book,id,context,chance) if not missed and not noticed else ""
			message = missed if missed else noticed if noticed else called if called else Voices.greeting(book,id,message,context,chance)
		var brought := Moonlight.brought(book,id,context)
		if brought:
			message = brought
	else:
		book.visits.append(id)
		var tale := Ailing.tale(book,id,context)
		if tale:
			message = tale
	var scolding := Moonlight.scolding(book,id,context)
	if not scolding and message!=Content.hint("mayor_approved"):
		var remark := Earth.remark(book,id,known)
		if not remark and known:
			remark = Named.remark(book,id)
		if not remark and known:
			remark = Fallow.remark(book,id)
		if not remark and known:
			remark = Barley.remark(book,id)
		if not remark and id==SENDER:
			remark = Angling.purse(book)
		if remark:
			message = remark
	if scolding:
		message = scolding
	else:
		# Nor is the shrine brought up in the middle of something longer. There is a next time.
		var full: bool = known and message.length()+Earth.DATA.reminders.get(id,"").length()>=Content.SAID
		var reminded := Earth.reminder(book,id) if not full else ""
		if reminded:
			message = reminded+" "+message
	var more := dearer(id,context)
	if more>0:
		message = Haul.PLAN.fort.dearer[0 if more==1 else 1]
	# After dark nobody who has no torch goes without (0.93, torch.gd).
	var kindly := Torch.give(book,id,context)
	if kindly:
		message = kindly
		book.fight.log_event("%s hands you a torch. F lights it." % person.title.get_slice(" ",0))
	var smoke := Sunfire.welcome(book,id)
	if smoke:
		message = smoke
	return {"message":message,"offers":offers(book,id,context)+errands(book,id,context),"review":"","dearer":more}

# Whether one more rat would finish their very first lesson.
const BRAM := "master"
static func one_short(book) -> bool:
	if book.practice<=0 or book.practice>=Training.threshold(1):
		return false
	var one: int = book.gain_for(Encounter.FORMS.rat)*(book.early if Wardrobe.Amulet.helps(book) else 1)
	return book.practice+one>=Training.threshold(1)

# What the fort asks on top while Barrow doesn't come (haul.gd). Nobody anywhere is paid
# more because of it.
static func dearer(id: String,context: Dictionary) -> int:
	return context.coach.dearer if id==Haul.PLAN.fort.seller and context.get("coach") else 0

static func errands(book,id: String,context: Dictionary) -> Array:
	var asked: Array = (Needs.offers(book,id,context.day) if context.has("day") else [])+Moonlight.questions(book,id)+Loan.offers(book,id)+Strays.offers(book,id)+Sunfire.offers(book,id)+Refuge.offers(book,id)+Barley.offers(book,id)+Hearsay.offers(book,id)+(Supper.offers(book,id,context.day) if context.has("day") else [])+Tools.offers(book,id)
	if id==SENDER and book.could_cross(context.get("births",false)):
		var words: Dictionary = Training.PEOPLES.crossing
		if book.reviewing==CROSS:
			return [[CROSS+" yes",words.go],[CROSS+" no",words.stay]]
		asked.append([CROSS,words.ask])
	return asked

# One more crossing (0.82): whoever came ashore before anybody was born to their
# people may sail once more, and choose again. Tarn says what it means, and it
# counts only straight after that. They keep all they have (wardrobe.gd land).
# context.births: whether this world has births at all (peoples.json online).
const CROSS := "cross"
static func cross(book,key: String,context: Dictionary) -> Dictionary:
	var warned: bool = book.reviewing==CROSS
	var words: Dictionary = Training.PEOPLES.crossing
	book.reviewing = ""
	if not book.could_cross(context.get("births",false)):
		return {}
	if key==CROSS:
		book.reviewing = CROSS
		return {"message":words.warns,"review":""}
	if key==CROSS+" yes" and warned:
		return {"sails":true,"close":true,"review":""}
	return {"message":words.later,"review":""}

# Said once, as they come into the world.
static func hail(book,births: bool):
	if book.could_cross(births) and HAILED not in book.visits:
		book.visits.append(HAILED)
		book.fight.log_event(Training.PEOPLES.crossing.news)
const HAILED := "hailed"

# Whoever has the practice bow gets its arrows for nothing, by saying hello.
static func fill_quiver(book):
	var archery = book.fight.archery
	if archery and book.owns(Archery.LOAN) and archery.arrows<Archery.QUIVER:
		archery.fill()
		book.fight.log_event("Linnet fills your quiver.")

# Varn (0.48) introduces himself, then says once a session what suits this
# traveller: their path, or how far a Fighter has come. Otherwise he talks as
# anybody does.
static func encourage(book) -> String:
	var varn: Dictionary = Training.CHAMPION
	var line: String = varn.healer
	if book.profession!="Healer":
		var fighter: bool = book.profession=="Fighter"
		var come: float = Training.standing(book.lessons,0) if fighter else float(Training.ranks_in(book.lessons))
		for step in varn.grown if fighter else varn.travellers:
			if come>=step[0]:
				line = step[1]
	if varn.resident not in book.visits or line in book.heard.get(varn.resident+"/grown",[]):
		return Residents.PEOPLE[varn.resident].hello
	book.heard[varn.resident+"/grown"] = [line]
	return line

# Whether a teacher will teach this traveller now (teachers.json requires).
# Decided where the record lives; the client is never told the rule.
# context.company: other travellers standing near (world.gd company()).
static func allowed(book,id: String,context:={}) -> bool:
	var course = Training.COURSES.get(id)
	if not course:
		return true
	var r: Dictionary = course.requires
	if hidden(book,id):
		return false
	if r.has("company") and context.get("company",0)<r.company:
		return false
	if r.has("standing") and Training.standing(book.lessons,0)<r.standing:
		return false
	if r.has("carrying") and book.bag.get(r.carrying,0)<=0:
		return false
	if r.has("trained_with") and Training.ranks_with(book.lessons,r.trained_with)<r.trained_ranks:
		return false
	return true

# Somebody who teaches, and never lets on to a traveller who has not found that
# out. Whatever a client asks them about it, they say nothing at all.
static func hidden(book,id: String) -> bool:
	return Training.COURSES.has(id) and Training.COURSES[id].requires.has("moonlit") and not Moonlight.been(book)

# What a teacher says when asked how you are doing: their remark for the
# ranks you have completed with them, and whether you need fresh materials
# or they have nothing more for you. Words only (content.gd checks).
static func remark(book,id: String) -> String:
	var course = Training.COURSES[id]
	var done := Training.ranks_with(book.lessons,id)
	var line := ""
	for pair in course.remarks:
		if done>=pair[0]:
			line = pair[1]
	var capped := true
	var spent := false
	for skill in course.skills:
		if Training.remaining(skill,book.lessons)!=0:
			capped = false
			if skill in book.materials and book.materials[skill]<=book.level(skill):
				spent = true
	if capped:
		line += " "+course.lines.done
	elif spent:
		line += " "+course.lines.fresh
	return line

# Two steps before the first set of a lesson that makes them forget: the teacher says what
# it costs, and only what they answer then counts. Once it is in their ledger that says so.
const PULLS := "pulls "
const Turning = preload("res://turning.gd")
static func lesson(book,id: String,key: String,was: String) -> String:
	var skill := key.trim_prefix(PULLS)
	var taken: Array = Turning.takes(book,skill)
	if taken[0]==Turning.NONE or key==PULLS+skill and was==key or skill in book.materials or Training.teacher(book.profession,skill)!=id or book.barehanded(id):
		return book.collect(id,skill)
	book.reviewing = PULLS+skill
	return Training.COURSES[id].lines.pulls+" "+Turning.warning(book,skill,taken)

# The lessons a teacher offers this traveller now: [key, label] pairs.
static func offers(book,id: String,context:={}) -> Array:
	var list := []
	if Coal.keeps(id):
		return Coal.offers(book)
	if id==Training.UNTRAINING.resident:
		# Two steps (0.40): ask, hear the warning, then confirm or not.
		if book.reviewing=="unlearn":
			return [["unlearn confirm",Training.UNTRAINING.confirm],["keep",Training.UNTRAINING.decline]]
		return [["unlearn",Training.UNTRAINING.ask]]
	if book.charts_due(id):
		return [["map",ASK_MAP]]
	if id not in Wardrobe.Training.COURSES:
		return Toll.offers(book,id)+Named.offers(book,id)
	var course = Wardrobe.Training.COURSES[id]
	if not allowed(book,id,context) or book.barehanded(id):
		return list
	if book.reviewing.begins_with(PULLS):
		var words: Dictionary = Training.TURNING.words
		return [[book.reviewing,words.anyway],["keep",words.keep]]
	for skill in course.skills:
		if Training.teacher(book.profession,skill)!=id:
			continue
		var label: String = course.skills[skill]
		if skill=="Vanguard" and not Wardrobe.Training.eligible(book.profession,skill,book.lessons):
			label = "Finish Bram’s Fitness"
		elif skill=="Fitness" and book.level(skill)>=Wardrobe.Training.FITNESS_CAP:
			label = "Mastered"
		elif Training.remaining(skill,book.lessons)==0:
			label = "Nothing more"
		elif skill in book.materials:
			label = "In ledger" if book.materials[skill]>book.level(skill) else "Renew materials"
		list.append([skill,Training.title(skill)+"  ·  "+label])
		# A third word when it would make them forget something: the row says so.
		if Turning.takes(book,skill)[0]!=Turning.NONE:
			list[-1].append("pulls")
	if id=="master":
		list.append(["hilt","Return the heavy hilt" if "weighted_hilt" in book.visits else "Borrow heavy hilt  ·  Costs more Balance"])
	if list and (course.role in ["",book.profession] or book.profession!="Traveller"):
		list.append(["progress",Training.DATA.progress])
	return list

# The unteacher (0.40). Decided where the record lives: the confirmation
# counts only straight after the warning, from someone standing at the
# unteacher (world.gd action checks the place), able to pay. Afterwards the
# font calls them home without any debt, since the way they came by may no
# longer open for them.
static func unpick(book,key: String) -> Dictionary:
	var u: Dictionary = Training.UNTRAINING
	var result := {"review":""}
	var warned: bool = book.reviewing=="unlearn"
	book.reviewing = ""
	if key=="unlearn":
		var pool := 0
		for skill in book.lessons:
			pool += int(book.lessons[skill])
		if pool<=0:
			result.message = u.nothing
		else:
			book.reviewing = "unlearn"
			result.message = u.warn
	elif key=="unlearn confirm" and warned:
		result.message = book.unlearn()
		if result.message==u.done and book.fight:
			var motion = book.fight.motion
			motion.storey = 0
			motion.point = motion.START
			motion.velocity = Vector2.ZERO
			book.fight.care.release()
			book.fight.engaged = null
			book.fight.log_event(u.home)
			result.close = true
	else:
		result.message = u.kept
	return result

# Give a traveller the maps that come with this resident's pay. Returns what
# is said with each.
const MAP_LINE := "%s is in your hands. M opens it."
static func hand_over(book,id: String) -> Array:
	var said := []
	for chart in book.charts_due(id):
		book.charts.append(chart)
		said.append(Wardrobe.CHARTS[chart].handed)
		book.fight.log_event(MAP_LINE % Wardrobe.CHARTS[chart].title)
	return said

static func answer(book,id: String,key: String,safe: bool,context:={}) -> Dictionary:
	var result := reply(book,id,key,safe,context)
	if context.get("chart",false) and allowed(book,id,context):
		var found := Lean.learn(book,id,key)
		if found:
			book.fight.log_event(found)
	result.offers = offers(book,id,context)+errands(book,id,context)
	result.dearer = dearer(id,context)
	if result.erase("drill"):
		result.offers = [["cover","Stand close and hold my swing"],["rush","Spend my last Balance attacking"]]
	return result

static func reply(book,id: String,key: String,safe: bool,context:={}) -> Dictionary:
	var result := {}
	var fight = book.fight
	var person = Residents.PEOPLE[id]
	# One person for each path (0.48): Varn makes Fighters, Sella makes Healers.
	var varn: Dictionary = Training.CHAMPION
	var path: String = {varn.resident:"Fighter","care":"Healer"}.get(id,"")
	if path and key=="pledge "+path:
		if book.choose(path):
			result.message = varn.welcome if path=="Fighter" else "White linen for you. Press into a hurt friend or practise on my hand. Your bar mends you too. Both at once double the Health cost. Then see Ena, by the green. She’ll tell you to breathe out. Do."
			fight.log_event(varn.joined if path=="Fighter" else "You are a Healer.")
		result.review = ""
		return result
	if id==Training.UNTRAINING.resident:
		return unpick(book,key)
	if Named.ours(key):
		result.merge(Named.answer(book,id,key))
		return result
	if id==SENDER and key.get_slice(" ",0)==CROSS:
		return cross(book,key,context)
	if key.begins_with(Loan.MARK):
		var told := Loan.answer(book,id,key)
		if told and told.message==Loan.ALL.flourish.soon:
			# And what it is waiting for (strays.gd).
			told.message += " "+Strays.tell(book)
		elif told and told.message==Loan.ALL.kindle.soon:
			told.message = Sunfire.tell(book)
		return told
	if Refuge.ours(key):
		return Refuge.answer(book,id,key)
	if Barley.ours(key):
		return Barley.answer(book,id,key)
	if Hearsay.ours(key):
		return Hearsay.answer(book,id,context.get("day",0),chance) if key==Hearsay.ASK else {}
	if Supper.ours(key):
		return Supper.answer(book,id,context.day) if key==Supper.GIVE and context.has("day") else {}
	if key==Sunfire.KEY:
		var what := Sunfire.answer(book,id,key)
		return {"message":what,"review":""} if what else {}
	if key.begins_with(Strays.KEY):
		var where := Strays.answer(book,id,key)
		return {"message":where,"review":""} if where else {}
	var was: String = book.reviewing
	book.reviewing = ""
	result.review = ""
	if Needs.is_ours(key) and context.has("day"):
		var pocket := Needs.pocket(book)
		var said := Needs.reply(book,id,key,context.day,chance)
		if said:
			result.message = said.message
			if said.has("sits"):
				result.sits = said.sits
			if said.has("met"):
				# The coal notices, if they have one (coal.gd).
				var felt := Coal.warm(book)
				if felt:
					fight.log_event(felt)
			if key.begins_with(Needs.FETCH) and Needs.pocket(book)!=pocket:
				fight.log_event("You pocket %s." % Needs.need_by(book.errands.held.keys().back())[1].title)
		return result
	var gate := Toll.answer(book,id,key)
	if gate:
		result.merge(gate)
		return result
	var told_ := Moonlight.answer(book,id,key)
	if told_:
		result.message = told_
		return result
	if Coal.keeps(id) and Coal.carried(book) and key in ["glass","how"]:
		result.merge(Coal.ask_keeper(book,key,context.get("glass",""),context.get("hour",-1.0)))
	elif path and key==path and book.profession=="Traveller":
		if key=="Healer" and not Coal.lit(book):
			var told := Coal.ask_sella(book,context.get("day",Coal.NO_DAY))
			result.review = "trial"
			result.message = told.message
			if told.log:
				fight.log_event(told.log)
		elif key=="Fighter" and not book.seasoned_enough():
			result.message = varn.not_yet if book.practice>0 else varn.before
		else:
			book.reviewing = key
			result.review = key
			result.message = varn.terms if key=="Fighter" else Coal.DATA.sella.terms
	elif id=="care" and key in ["coal","low"] and book.profession=="Fighter":
		# A Fighter who would like to mend as well (coal.gd).
		if key=="low" and book.has_ember():
			result.message = Coal.DATA.sella.low
		elif key=="coal" and not book.has_ember():
			var told := Coal.ask_sella(book,context.get("day",Coal.NO_DAY))
			result.message = told.message
			if told.log:
				fight.log_event(told.log)
	elif key=="alone" and book.profession=="Fighter" and book.has_ember() and Training.COURSES.get(id,{}).get("lines",{}).has("alone"):
		result.message = Training.COURSES[id].lines.alone
	elif key=="later":
		result.message = "No hurry. Bram will teach you either way."
	elif id=="ash" and key==Residents.ERRAND_TOPIC:
		if "root" not in book.visits:
			book.visits.append("root")
		result.message = person.topics[key]
	elif id=="quay" and key==ROD_TOPIC and not book.owns(Angling.LOAN):
		# Like every gift, it goes in the satchel however full that is.
		book.add(Angling.LOAN)
		result.message = Voices.topic(book,id,key,person.topics[key],chance)
		fight.log_event("Tarn lends you a rod. It’s in your satchel. Press E by the water.")
	elif id=="quay" and key==Angling.CRAFT and Angling.has_rod(book):
		result.message = Angling.remark(book)
	elif id==ARCHER and key==BOW_TOPIC and not book.owns(Archery.LOAN):
		# A loan like Tarn's rod, and straight into their hands.
		book.add(Archery.LOAN)
		if fight.archery:
			fight.archery.fill()
		book.take_tool(Archery.LOAN)
		result.message = Voices.topic(book,id,key,person.topics[key],chance)
		fight.log_event("Linnet lends you a practice bow. Q puts it in your satchel.")
	elif key.begins_with(Tools.BACK) and Tools.lends(id,key.trim_prefix(Tools.BACK)):
		var said := Tools.give_back(book,id,key)
		if said:
			result.message = said
	elif id=="loom" and key=="root" and "root" in book.visits and "pattern" not in book.visits:
		book.visits.append("pattern")
		book.glints += Wardrobe.ERRAND_PAY
		result.message = "Roots! I owe the beetles an apology. I’d put %s by for the next jar of them. You’d better have it." % glints(Wardrobe.ERRAND_PAY)
	elif key==Haul.PLAN.asked.question and Haul.PLAN.asked.has(id) and context.get("coach"):
		result.message = Haul.words(Haul.asked(id,context.coach),context.coach.day)
	elif person.topics.has(key):
		result.message = Voices.topic(book,id,key,person.topics[key],chance)
	elif context.get("chart",false) and allowed(book,id,context) and Lean.answer(id,key):
		result.message = Lean.answer(id,key)
	elif path=="Fighter" and key=="drill" and book.profession=="Traveller" and book.practice>0:
		result.message = "A hound turns on a wounded friend. Your Balance is low. What do you do?"
		result.drill = true
	elif path=="Fighter" and key in ["cover","rush"] and book.profession=="Traveller":
		result.message = "Stand close. A trained Challenge draws the bite. Face the hound and let Balance recover to soften it." if key=="cover" else "One more swing leaves you exposed. A trained Fighter can draw the hound close with Challenge and save Balance for the bite."
	elif id=="care" and key=="practice" and (fight.care.equipped(book) or book.profession=="Traveller"):
		fight.care.practice()
		fight.log_event("Press toward Sella to mend.")
		result.close = true
	elif id=="care" and key=="aid":
		if safe and fight.player.health<fight.player.vitality:
			result.tending = true
			fight.log_event("Sella cools your wounds.")
			result.close = true
		else:
			result.message = "Stand by the ring, just east of me." if not safe else "Nothing here that needs a stitch."
	elif hidden(book,id):
		pass
	elif id in Training.COURSES and not allowed(book,id,context):
		result.message = Training.COURSES[id].lines.refuse
	elif id in Training.COURSES and key=="progress" and (Training.COURSES[id].role in ["",book.profession] or book.profession!="Traveller"):
		result.message = remark(book,id)
	elif id in Training.COURSES and key.trim_prefix(PULLS) in Training.COURSES[id].skills:
		result.message = lesson(book,id,key,was)
	elif id in Training.COURSES and key=="keep":
		result.message = Training.TURNING.words.kept
	elif id=="master" and key=="hilt":
		if "weighted_hilt" in book.visits:
			book.visits.erase("weighted_hilt")
			result.message = "Back to your usual grip. Lighter on your Balance."
		else:
			book.visits.append("weighted_hilt")
			result.message = "Hit at almost full Balance for a heavy opening blow. Every swing costs more, even a miss. Bring it back whenever you like."
		book.apply_training()
	elif id=="host" and key=="pay" and book.wages():
		result.message = " ".join(["Three glints. And if anyone asks, those were very large rats."]+hand_over(book,id))
	elif key=="map" and book.charts_due(id):
		result.message = " ".join(hand_over(book,id))
	elif Wardrobe.CHARTS.has(key) and Wardrobe.CHARTS[key].seller==id:
		if book.buy_chart(id,key):
			result.message = Wardrobe.CHARTS[key].handed
			fight.log_event(MAP_LINE % Wardrobe.CHARTS[key].title)
		else:
			result.message = "You already have that one." if book.has_chart(key) else "A few glints short, I’m afraid."
	elif id==Refuge.DATA.buyer and Wardrobe.PRICES.has(key.trim_prefix(ALL)):
		var good := key.trim_prefix(ALL)
		var count: int = book.sellable(good) if key.begins_with(ALL) else Wardrobe.lot(good)
		var sold: int = count if book.trade(id,good,count) else 0
		result.message = Refuge.bought(sold,book.bag.get(good,0),Wardrobe.lot(good),glints(Wardrobe.worth(good,sold)))
	elif id=="factor" and Wardrobe.PRICES.has(key.trim_prefix(ALL)):
		var good := key.trim_prefix(ALL)
		var lot := Wardrobe.lot(good)
		var count: int = book.sellable(good) if key.begins_with(ALL) else lot
		if book.trade(id,good,count):
			result.message = "Good stock. I’ll take %s. You’ve earned %s." % ["it" if count==1 else "all "+str(count) if not book.bag.has(good) else "those "+str(count),glints(Wardrobe.worth(good,count))]
		elif lot>1 and book.bag.has(good):
			result.message = "I take those %d at a time. Bring me a few more." % lot
		else:
			result.message = "Bring some along next time."
	elif Wardrobe.RODS.has(key) and Wardrobe.RODS[key].seller==id:
		if book.buy_rod(id,key):
			result.message = "There. Ash, and silk on the reel. It forgives more than I do."
			fight.log_event("%s: yours from now on. It’s in your satchel. Press E by the water." % Wardrobe.RODS[key].title)
		elif book.owns(key):
			result.message = "You’ve got it already. Look after it."
		elif book.glints<Wardrobe.RODS[key].price:
			result.message = "A few glints short. The willow one’ll wait with you."
		else:
			result.message = "You’ve nowhere to put it. Make some room in that satchel first."
	elif key in Wardrobe.Weapons.sold_by(id):
		var arm: Dictionary = Wardrobe.Weapons.of(key)
		if key in book.arms:
			result.message = "You already have one."
		elif arm.sold[id].first and book.glints>=arm.sold[id].price and not book.heard.has(id+"/"+key):
			# What it is and isn't, before they pay for it.
			book.heard[id+"/"+key] = [key]
			result.message = arm.sold[id].first
		elif book.buy_arm(id,key):
			result.message = arm.sold[id].thanks
			fight.log_event(arm.taken+" Press its number again for your other one.")
		else:
			result.message = arm.sold[id].short
	elif Wardrobe.BAGS.has(key) and Wardrobe.BAGS[key].seller==id:
		var wants: String = book.bag_wants(key)
		if book.buy_bag(id,key):
			result.message = "%s, all yours. I moved your things across. Room for more now." % Wardrobe.BAGS[key].title
			fight.log_event("Your %s has %d spaces." % [Wardrobe.BAGS[key].title.to_lower(),book.spaces()])
		elif wants=="small":
			result.message = "The one on your back already holds as much."
		elif wants=="glints":
			result.message = "A few glints short, I’m afraid."
		else:
			result.message = "I’ll need %d %s for that. Bring them and I’ll stitch it while you wait." % [Wardrobe.BAGS[key].needs[wants],Wardrobe.ITEMS[wants].title.to_lower()]
	elif Wardrobe.ITEMS.has(key):
		var item = Wardrobe.ITEMS[key]
		var more := dearer(id,context)
		if item.get("hook",false) and Angling.unready(book,key):
			result.message = Angling.unready(book,key)
		elif book.trade(id,key,1,more):
			result.selected = key
			result.message = Refuge.DATA.sold if id==Refuge.DATA.buyer else item.get("sold",item.title+" is yours. Try it on in your satchel." if item.slot else Haul.PLAN.fort.sold)
		elif Wardrobe.STOCK.get(id,{}).has(key) and Wardrobe.barred(key,book.body):
			result.message = Content.hint(Wardrobe.barred(key,book.body))
		elif key==Torch.ITEM and book.has_enough(key):
			result.message = "Six is all a belt will hold. I’ve tried."
		elif item.slot and key!=Torch.ITEM and book.has_enough(key):
			result.message = "You already have one."
		elif Wardrobe.STOCK.get(id,{}).has(key) and book.glints>=Wardrobe.STOCK[id][key]+more and not book.room_to_buy(key):
			result.message = "You’ve nowhere to put it. Make some room in your satchel first."
		else:
			result.message = "A few glints short, I’m afraid."
	return result
