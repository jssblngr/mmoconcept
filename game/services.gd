extends RefCounted

const Wardrobe = preload("res://wardrobe.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")
const Training = preload("res://training.gd")
const Voices = preload("res://voices.gd")
static var chance := RandomNumberGenerator.new()
# Before a good's id, in what is said to Nib: every one of them, not just one.
const ALL := "all "

static func glints(count: int) -> String:
	return "1 glint" if count==1 else "%d glints" % count

# Choosing to return to the font. Solo play and the server both come here;
# a Healer's raise does not. Departing adds hidden debt (wardrobe.gd owe()).
static func depart(book):
	var fight = book.fight
	var motion = fight.motion
	motion.storey = 0
	motion.point = motion.START
	var prior = fight.player
	fight.player = Encounter.Player.new()
	fight.player.spirit = prior.spirit
	fight.player.quiet = prior.quiet
	fight.care.release()
	book.bind(fight)
	fight.player.balance = fight.player.capacity
	fight.player.health = 25
	fight.engaged = null
	motion.velocity = Vector2.ZERO
	fight.log_event("The font calls you home.")
	if book.owe()>0:
		fight.log_event(Wardrobe.Training.DEPARTURE.on_depart)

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
	var elsewhere: bool = Training.COURSES.has(id) and Training.COURSES[id].others.has(book.profession)
	if elsewhere or not allowed(book,id,context):
		message = nudge(book,id)
	elif joins(book,id):
		# Said once, whether or not they met before (0.48).
		book.visits.append(id+JOINED)
		if id not in book.visits:
			book.visits.append(id)
		book.fight.log_event(Training.COURSES[id].lines.joined)
		return {"message":Training.COURSES[id].lines.welcome,"offers":offers(book,id,context),"review":"","joined":true}
	if id=="care" and book.profession=="Traveller":
		message = "You’ve seen a hunt. Will you stand in front or put someone back on their feet? Ask me about either path." if book.practice else preload("res://content.gd").hint("sella_first_hunt")
		if Wardrobe.RAW_STONE in book.visits:
			message = "A moonstone from Pip! Ask me about becoming a Healer when you’re ready to bind it."
		elif Wardrobe.CALLED in book.visits:
			message = "The spring knows your name. Find Pip’s pool atop the island, then bring your moonstone here."
	if id=="moonwright" and book.profession=="Traveller":
		if Wardrobe.RAW_STONE in book.visits:
			message = "It’s humming in your pocket. Sella can bind it at the font in Pebblewick."
		elif Wardrobe.CALLED not in book.visits:
			message = "I can’t hear your note. Stand at the spring while two friends hold the shore stones together. Then come back up."
	if id in Wardrobe.Training.COURSES:
		var role = Wardrobe.Training.COURSES[id].role
		if id=="spring" and book.profession=="Traveller":
			message = "You can work on Endurance before you choose a path. It’ll help you survive the journey north."
		elif role and role!=book.profession and not elsewhere and not book.heard.has(id+"/role"):
			# Once a session is enough; after that they have other things to say.
			book.heard[id+"/role"] = [role]
			message = "I teach "+role+"s. Bram teaches everyone in the yard. Sella can help you choose a path."
	if id in book.visits:
		# Guidance they still need is repeated as it stands. Otherwise a
		# returning traveller hears something new (0.43, voices.gd).
		message = Voices.greeting(book,id,message,context,chance) if message==person.hello else "Welcome back. "+message
	else:
		book.visits.append(id)
	return {"message":message,"offers":offers(book,id,context),"review":""}

# A guild within the path (0.48): a teacher with a welcome takes people in
# once, for good. Kept with the places and people they know.
const JOINED := "/joined"
static func joins(book,id: String) -> bool:
	var course = Training.COURSES.get(id)
	return course!=null and course.lines.has("welcome") and course.role==book.profession and id+JOINED not in book.visits

# What a teacher says to someone they won't teach yet: words for another
# path if they have any, else how far along they are, never as a number.
static func waiting(book,id: String) -> String:
	var course: Dictionary = Training.COURSES[id]
	if course.role and course.role!=book.profession:
		return course.others.get(book.profession,course.lines.refuse)
	var line: String = course.lines.refuse
	for step in course.towards:
		if Training.standing(book.lessons,0)>=step[0]*course.requires.standing:
			line = step[1]
	return line

# Those with words for the way there introduce themselves first. After that
# they say each once a session, and otherwise talk as anybody does.
static func nudge(book,id: String) -> String:
	var line := waiting(book,id)
	var course: Dictionary = Training.COURSES[id]
	if course.towards.is_empty() and course.others.is_empty():
		return line
	if id not in book.visits or line in book.heard.get(id+"/waiting",[]):
		return Residents.PEOPLE[id].hello
	book.heard[id+"/waiting"] = [line]
	return line

# Whether a teacher will teach this traveller now (teachers.json requires).
# Decided where the record lives; the client is never told the rule.
# context.company: other travellers standing near (world.gd company()).
static func allowed(book,id: String,context:={}) -> bool:
	var course = Training.COURSES.get(id)
	if not course:
		return true
	var r: Dictionary = course.requires
	if r.has("company") and context.get("company",0)<r.company:
		return false
	if r.has("standing") and id+JOINED not in book.visits and Training.standing(book.lessons,0)<r.standing:
		return false
	if r.has("carrying") and book.bag.get(r.carrying,0)<=0:
		return false
	if r.has("trained_with") and Training.ranks_with(book.lessons,r.trained_with)<r.trained_ranks:
		return false
	return true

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

# The lessons a teacher offers this traveller now: [key, label] pairs.
static func offers(book,id: String,context:={}) -> Array:
	var list := []
	if id=="moonwright" and book.profession=="Traveller" and Wardrobe.CALLED in book.visits:
		return [["harvest","Lift a moonstone from the pool"]]
	if id==Training.UNTRAINING.resident:
		# Two steps (0.40): ask, hear the warning, then confirm or not.
		if book.reviewing=="unlearn":
			return [["unlearn confirm",Training.UNTRAINING.confirm],["keep",Training.UNTRAINING.decline]]
		return [["unlearn",Training.UNTRAINING.ask]]
	if id not in Wardrobe.Training.COURSES:
		return list
	var course = Wardrobe.Training.COURSES[id]
	if not allowed(book,id,context):
		return list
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
		list.append([skill,skill+"  ·  "+label])
	if id=="master":
		list.append(["hilt","Return the heavy hilt" if "weighted_hilt" in book.visits else "Borrow heavy hilt  ·  Costs more Balance"])
	if list and course.role in ["",book.profession]:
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

static func answer(book,id: String,key: String,safe: bool,context:={}) -> Dictionary:
	var result := reply(book,id,key,safe,context)
	result.offers = offers(book,id,context)
	if result.erase("drill"):
		result.offers = [["cover","Stand close and hold my swing"],["rush","Spend my last Balance attacking"]]
	return result

static func reply(book,id: String,key: String,safe: bool,context:={}) -> Dictionary:
	var result := {}
	var fight = book.fight
	var person = Residents.PEOPLE[id]
	if id=="care" and key in ["pledge Fighter","pledge Healer"]:
		if book.choose(key.trim_prefix("pledge ")):
			result.message = "A Fighter, then. Keep pressing and watch your Balance. Guard a healer while they work." if not book.stone else "White linen for you. Press into a hurt friend or practise on my hand. M mends you too. Both double the Health cost."
			fight.log_event("You are a "+book.profession+".")
		result.review = ""
		return result
	if id==Training.UNTRAINING.resident:
		return unpick(book,key)
	book.reviewing = ""
	result.review = ""
	if id=="moonwright" and key=="harvest" and book.profession=="Traveller" and Wardrobe.CALLED in book.visits:
		book.visits.erase(Wardrobe.CALLED)
		book.visits.append(Wardrobe.RAW_STONE)
		result.message = "That one chose you. Carry it back to Sella in Pebblewick. Don’t let it hear any more of my singing."
		fight.log_event("Moonstone gathered. Return to Sella.")
	elif id=="care" and key in ["Fighter","Healer"] and book.profession=="Traveller":
		if key=="Healer" and Wardrobe.RAW_STONE not in book.visits:
			result.review = "trial"
			result.message = "Take two friends up the north beach to Moonpool. Stand at the spring as they hold one shore stone each. Cross and bring back a moonstone from Pip’s hilltop pool."
			if Wardrobe.CALLED in book.visits:
				result.message = "You’ve answered the spring. Find Pip at the top of the island and bring a moonstone here."
		elif key=="Fighter" and book.practice<=0:
			result.message = preload("res://content.gd").hint("sella_before_path")
		else:
			book.reviewing = key
			result.review = key
			result.message = "Fighters swing longer and recover Balance faster. No moonstone. Permanent even through untraining. Keep your training and gear." if key=="Fighter" else "Moonstone care costs Spirit and Health. Swings cost more as you train. Permanent even through untraining. Keep your training and gear."
	elif key=="later":
		result.message = "No hurry. Bram will teach you either way."
	elif id=="ash" and key==Residents.ERRAND_TOPIC:
		if "root" not in book.visits:
			book.visits.append("root")
		result.message = person.topics[key]
	elif id=="loom" and key=="root" and "root" in book.visits and "pattern" not in book.visits:
		book.visits.append("pattern")
		if not book.bag.has("ember") and book.worn.Mantle!="ember":
			book.add("ember")
		result.message = "Roots! I owe the beetles an apology. The Ember mantle is yours. Ula and I will cut other colours for you now."
		result.selected = "ember"
	elif person.topics.has(key):
		result.message = Voices.topic(book,id,key,person.topics[key],chance)
	elif id=="care" and key=="drill" and book.profession=="Traveller" and book.practice>0:
		result.message = "A hound turns on a wounded friend. Your Balance is low. What do you do?"
		result.drill = true
	elif id=="care" and key in ["cover","rush"] and book.profession=="Traveller":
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
	elif id in Training.COURSES and not allowed(book,id,context):
		result.message = waiting(book,id)
	elif id in Training.COURSES and key=="progress" and Training.COURSES[id].role in ["",book.profession]:
		result.message = remark(book,id)
	elif id in Wardrobe.Training.COURSES and key in Wardrobe.Training.COURSES[id].skills:
		result.message = book.collect(id,key)
	elif id=="master" and key=="hilt":
		if "weighted_hilt" in book.visits:
			book.visits.erase("weighted_hilt")
			result.message = "Back to your usual grip. Lighter on your Balance."
		else:
			book.visits.append("weighted_hilt")
			result.message = "Hit at almost full Balance for a heavy opening blow. Every swing costs more, even a miss. Bring it back whenever you like."
		book.apply_training()
	elif id=="host" and key=="pay" and book.wages():
		result.message = "Three glints. And if anyone asks, those were very large rats."
	elif id=="factor" and Wardrobe.PRICES.has(key.trim_prefix(ALL)):
		var good := key.trim_prefix(ALL)
		var count: int = book.bag.get(good,0) if key.begins_with(ALL) else 1
		if book.trade(id,good,count):
			var earned: int = Wardrobe.PRICES[good]*count
			result.message = "Good stock. I’ll take %s. You’ve earned %s." % ["it" if count==1 else "all "+str(count),glints(earned)]
		else:
			result.message = "Bring some along next time."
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
		if book.trade(id,key):
			result.selected = key
			result.message = item.title+" is yours. Try it on in your satchel."
		elif item.slot=="Mantle" and "pattern" not in book.visits:
			result.message = "For the carriers only. Bring Vey the secret of Iri’s red wool first."
		elif book.bag.has(key) or book.worn.values().has(key):
			result.message = "You already have one."
		elif item.slot and book.glints>=Wardrobe.STOCK.get(id,{}).get(key,INF) and not book.room_for(key):
			result.message = "You’ve nowhere to put it. Make some room in your satchel first."
		else:
			result.message = "A few glints short, I’m afraid."
	return result
