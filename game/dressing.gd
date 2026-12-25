extends RefCounted

# A bandage (0.68), the only thing in the world that mends whoever has no Healer by, and
# mends them slowly and by half. docs/crafting: "only at rest, and they never raise the
# fallen". Decided where the traveller's record lives, as everything is: the server
# online, the game solo. The numbers are a first guess and nobody has played them yet.

const ITEM := "bandage"
const RATE := 1.0       # Health a second
const SHARE := .5       # of all their Health, and no further

# Why not, in words, or "".
static func refusal(book,threatened: bool) -> String:
	var p = book.fight.player
	if book.bag.get(ITEM,0)<1 or p.health<=0:
		return "You have no bandage."
	if p.dressed:
		return "You have one on already."
	if threatened:
		return "Not while something is after you."
	if p.health>=p.vitality*SHARE:
		return "A bandage won’t do more for you than that."
	return ""

static func apply(book,threatened: bool) -> bool:
	var no := refusal(book,threatened)
	if no:
		book.fight.log_event(no)
		return false
	book.spend(ITEM,1)
	book.fight.player.dressed = true
	book.fight.player.dressed_at = book.fight.player.health
	book.fight.log_event("Bandaged. Keep still and it will do some good.")
	return true

# Every step, for whoever has one on.
static func step(fight,moving: bool,threatened: bool,dt: float):
	var p = fight.player
	if not p.dressed:
		return
	# A bite, not what a Healer gives away.
	if p.health<p.dressed_at-1.0 or p.health<=0:
		p.dressed = false
		if p.health>0:
			fight.log_event("The bandage is torn off.")
		return
	if not moving and not threatened:
		p.health = minf(maxf(p.health,p.vitality*SHARE),p.health+RATE*dt)
		p.glow()
	p.dressed_at = p.health
	if p.health>=p.vitality*SHARE:
		p.dressed = false
		fight.log_event("The bandage has done what it can.")
