extends RefCounted

const Wardrobe = preload("res://wardrobe.gd")
const Residents = preload("res://residents.gd")
const Encounter = preload("res://encounter.gd")

static func depart(book):
	var fight = book.fight
	var motion = fight.motion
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

static func answer(book,id: String,key: String,safe: bool) -> Dictionary:
	var result := {}
	var fight = book.fight
	var person = Residents.PEOPLE[id]
	if id=="care" and key in ["pledge Fighter","pledge Healer"]:
		if book.choose(key.trim_prefix("pledge ")):
			result.message = "A Fighter, then. Keep pressing and watch your Balance. Guard a healer while they work." if not book.stone else "White linen for you. Press into a hurt friend or practise on my hand. M mends you too. Both double the Health cost."
			fight.log_event("You are a "+book.profession+".")
		result.review = ""
		return result
	book.reviewing = ""
	result.review = ""
	if id=="care" and key in ["Fighter","Healer"] and book.profession=="Traveller":
		if book.practice<=0:
			result.message = "First, head east past the well to the malt house. Steer into a rat until it falls. Then come back to me."
		else:
			book.reviewing = key
			result.review = key
			result.message = "Fighters swing longer and recover Balance faster. No moonstone. Permanent even through untraining. Keep all lessons and gear." if key=="Fighter" else "Moonstone care costs Spirit and Health. Swings cost more as you train. Permanent even through untraining. Keep all lessons and gear."
	elif key=="later":
		result.message = "No hurry. Bram will teach you either way."
	elif id=="ash" and key=="What makes that red?":
		if "root" not in book.visits:
			book.visits.append("root")
		result.message = "Madder roots. Tell Vey in Kettlewick. And for a quiet way back, look for twin white stones in the thorn bank. Keep south of the nests."
	elif id=="loom" and key=="root" and "root" in book.visits and "pattern" not in book.visits:
		book.visits.append("pattern")
		if not book.bag.has("ember") and book.worn.Mantle!="ember":
			book.add("ember")
		result.message = "Roots! I owe the beetles an apology. The Ember mantle is yours. Ula and I will cut other colours for you now."
		result.selected = "ember"
	elif person.topics.has(key):
		result.message = person.topics[key]
	elif id=="care" and key=="practice" and fight.care.equipped(book):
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
	elif id=="master" and key in Wardrobe.LESSONS:
		book.study(key)
		result.message = key+" it is. From here on, every hard fight counts toward it. "+book.lesson()+"."
	elif id=="master" and key=="review":
		result.message = book.lesson()+". "
		for subject in Wardrobe.LESSONS:
			var rank = book.rank_for(book.lessons[subject])
			result.message += subject+" — "+("untried" if not book.lessons[subject] else "a start" if not rank else "strong" if rank>2 else "improved")+". "
		if book.practice>=180:
			result.message += "You’ve outgrown the rats."
	elif id=="host" and key=="pay" and book.wages():
		result.message = "Three glints. And if anyone asks, those were very large rats."
	elif Wardrobe.ITEMS.has(key):
		var item = Wardrobe.ITEMS[key]
		if book.trade(id,key):
			if item.slot:
				result.selected = key
				result.message = item.title+" is yours. Try it on in your satchel."
			else:
				result.message = "Good stock. I’ll take it. You’ve earned %d glints."%Wardrobe.PRICES[key]
		elif item.slot=="Mantle" and "pattern" not in book.visits:
			result.message = "For the carriers only. Bring Vey the secret of Iri’s red wool first."
		elif book.bag.has(key) or book.worn.values().has(key):
			result.message = "You already have one."
		else:
			result.message = "A few glints short, I’m afraid." if item.slot else "Bring some along next time."
	return result
