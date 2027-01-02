extends RefCounted

# One traveller as a work sees them (making/work.gd). Everybody in the world
# has one, at a work or not: a tree may fall on somebody who was only passing.
# hands.gd fills in the first part every tick. A work reads it, and changes a
# person only through the calls below.

var who := ""
var point := Vector2.ZERO
var velocity := Vector2.ZERO
var heading := Vector2.ZERO  # where the cursor pulls: direction, with length 0 to 1. Also while standing
var active := false          # walking, not only aiming
var torch := false           # a lit torch in hand
var player                   # player.gd, for Balance and Health
var book                     # wardrobe.gd, to look at (visits, profession). Never change it here
var delay := 0.0             # their connection there and back in seconds, .25 at most
var here := true             # connected
var level := 0               # the storey they are on
var close := true            # a work is within their sight, or not far beyond it
var fight                    # encounter.gd

var work                     # the work they are at, or null
var since := 0.0             # seconds at it
var tool := ""               # what is in both their hands for it, by its id, or "" (work.gd tool)
var tow := Vector2.ZERO      # metres a second something drags them (east, north), 3 at most

# What hands.gd empties: into their log, their satchel and the village's gossip.
var lines := []
var goods := []
var news := []
var taught := []             # [craft, points]
var spent := []              # goods used up, by their id
var seen := []               # what they will have seen for good, a mark among their visits
var chosen := ""             # what they have just put on their hook
var presses := 0
var rested := false          # has stood still since they began
var finished := false        # the work is through with them

func say(line: String):
	lines.append(line)

# Goods by their id in items.json. What does not fit lands at their feet.
func give(id: String,count:=1):
	for i in count:
		goods.append(id)

# How many of something they carry, less what this tick has already used.
func held(id: String) -> int:
	return maxi(0,book.bag.get(id,0)-spent.count(id))

# One of something they carry is gone: bait, a lure.
func use(id: String):
	if held(id)>0:
		spent.append(id)

# What is on their hook: bread, once they have no more of the other (wardrobe.gd).
func on_hook() -> String:
	var id: String = chosen if chosen else book.hook
	return id if held(id)>0 else book.Tools.BREAD

# What this has taught them of a craft (wardrobe.gd crafts).
func learn(craft: String,points: int):
	if points>0:
		taught.append([craft,points])

# Something the whole village will talk about. The kind and its words are
# listed under news in this activity's block of making.json.
func tell(kind_: String,words: Dictionary):
	news.append([kind_,words])

# Something they have seen once and for all (wardrobe.gd visits).
func recall(mark: String):
	if mark not in book.visits:
		seen.append(mark)

# There is nothing more for them to do here: the fish is in, the blade is
# quenched. They leave it within this tick, and part() hears "done".
func done():
	finished = true

# How long a moment that needs an answer stays open for this person.
func patience(seconds:=1.0) -> float:
	return maxf(1.0,seconds)+delay

# Turn somebody who stands still to face this way, for everyone to see.
func turn(direction: Vector2):
	if not direction.is_zero_approx() and player.health>0 and velocity.length()<.2:
		player.facing = direction.normalized()

# Spend Balance, as a swing does. False, and nothing spent, without enough.
func spend(balance: float) -> bool:
	if player.balance<balance:
		return false
	player.balance -= balance
	return true

# Hurt them. Leave spares: nobody with more than that much Health falls by it.
func hurt(amount: float,line:="",spares:=0.0):
	if player.health<=0 or amount<=0 or fight.invincible:
		return
	if player.health>spares:
		amount = minf(amount,player.health-spares)
	player.health = maxf(0,player.health-amount)
	player.flash = .2
	if line:
		say(line)
	if player.health<=0:
		# As a bite does (encounter.gd bite).
		player.blow = amount
		player.lain = 0
		player.hands.clear()
		player.mending = 0
		fight.care.release()
		fight.motion.velocity = Vector2.ZERO
		say("You fall.")
