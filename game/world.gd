extends RefCounted

# One habitat clock. Each traveler has independent motion, combat and ledger,
# referencing the same collision arrays and living creatures.
const Encounter = preload("res://encounter.gd")
const Services = preload("res://services.gd")
const Residents = preload("res://residents.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Care = preload("res://care.gd")
static var HELPING: Dictionary = Care.Training.HELPING
static var MENDING: Dictionary = Care.Training.MENDING
const Lagoon = preload("res://lagoon.gd")
const Folk = preload("res://folk.gd")
const Coach = preload("res://coach.gd")
const Ailing = preload("res://ailing.gd")
const Hearsay = preload("res://hearsay.gd")
const Dressing = preload("res://dressing.gd")
const Named = preload("res://named.gd")
const Amulet = preload("res://amulet.gd")
const Barley = preload("res://barley.gd")
const Content = preload("res://content.gd")
const SeaChest = preload("res://sea_chest.gd")
const Clock = preload("res://clock.gd")
const Weather = preload("res://weather.gd")
const Hands = preload("res://making/hands.gd")
const Hand = preload("res://making/hand.gd")
const Tides = preload("res://sea.gd")
const Toll = preload("res://toll.gd")
const Needs = preload("res://needs.gd")
const Coal = preload("res://coal.gd")
const Sunglass = preload("res://sunglass.gd")
const Moonlight = preload("res://moonlight.gd")
const Loan = preload("res://loan.gd")
const Strays = preload("res://strays.gd")
const WellRead = preload("res://well_read.gd")
const Beckon = preload("res://beckon.gd")
const Beckons = preload("res://beckons.gd")
const Sunfire = preload("res://sunfire.gd")
const Upper = preload("res://upper.gd")
const Dragged = preload("res://dragged.gd")
const Furrows = preload("res://furrows.gd")
const Moonpool = preload("res://moonpool.gd")
const Torch = preload("res://torch.gd")
const DT := 1.0/60
# Where travellers rest: the font marker on the tiles (world/map.gd).
static var FONT: Vector2 = preload("res://world/map.gd").shared().font_point()
const ROOT := "user://shared-v1/"
const FRIENDS := "user://friends-v1/"
const Sharing = preload("res://server/sharing.gd")
const Draw = preload("res://server/draw.gd")
const Lucid = preload("res://server/lucid.gd")
const Fallows = preload("res://server/fallow.gd")
const Gaol = preload("res://server/gaol.gd")
const REST: float = preload("res://world/map.gd").REST
const Archery = preload("res://archery.gd")
const Tools = preload("res://tools.gd")
const Emotes = preload("res://emotes.gd")
const Wisp = preload("res://wisp.gd")
const Vicinity = preload("res://vicinity.gd")
const Trails = preload("res://trails.gd")
const Picture = preload("res://picture.gd")
# How near whoever fought a creature must be when it falls to learn from it:
# as far as a bow reaches, and a few steps more.
const CREDIT := 12.0
# Replicate travelers, creatures and bundles only within this distance of a
# viewer. It exceeds the farthest visible corner at maximum zoom (about 42 m)
# and keeps exact positions of distant travelers off other clients.
const INTEREST := 50.0
const DOORWAY := 30.0           # how near a doorway both sides of it are sent
const MAX_PENDING := 8    # steering inputs held at most; older ones are skipped
const SPARE := 2          # and as many are worth keeping, for those that come late
const GUESS_TICKS := 6    # repeat the last direction this long while inputs are late
var storage: String
var sharing = Sharing.new(self)
var lucids = Lucid.new(self)     # friends who walk along in their sleep
var fallow = Fallows.new(self)   # and those nobody can dream of (fallow.gd)
var gaol = Gaol.new(self)        # who is shut in at Fort Rostock (gaol.gd)
var draw
# [character name, line] for the host to deliver to that character only.
var notices := []
var habitat
var people := {}
var dev := false      # a development server (host.gd): bodies can be changed
var teleports := false   # everybody may go to any landmark at once (server.cfg, for playtests)
var drops := {}
var furrows = Furrows.new()     # where bodies were dragged
var strays := Strays.new()   # the lost lights that healers bring home
var sunfire := Sunfire.new()  # the kneeling company's fire
var upper := Upper.new()      # and what answers round the Upper Lakes
var adrift := {}      # who is a small light just now (wisp.gd): who -> Guest
var serial := 0
var tick := 0
var late := 0         # ticks it has yet to catch up with (server/beat.gd): steps for those wait too
var writes := 0
var write_usec := 0
# The hour and the residents' day (0.43). host.gd starts both; until then
# it is a calm afternoon with everyone at their marker, as fixtures expect.
var clock := Clock.new()
# One weather for everyone (0.59, weather.gd). host.gd starts it; until then it
# is fine and nothing lies on the ground.
var weather := Weather.new()
var folk
var named := Named.new()     # how often those with names have fallen for nothing
var early := 1               # what the moonstone amulet does, during a closed beta (amulet.gd, server.cfg beta_bonus)
var coach                    # Barrow, who is no traveller but may be bitten and raised like one
# What travellers did lately, for residents to gossip about (voices.gd).
# Kept in memory only, and only things the whole village could have seen.
var news := []
var ailing                   # whoever lies hurt in the farms and the woods, in the same way (ailing.gd)
var beckon                   # and the lights that fetch a Healer to them (beckons.gd)
var hill := Barley.Toll.new()      # how many of the red ones have fallen today (barley.gd)
var news_count := 0
const NEWS_KEPT := 16
const NOTABLE := 55          # what a creature must teach to be worth talking about
const NEWS_TICKS := 216000   # an hour
const PILE_TICKS := 5400     # ninety seconds, then whatever lies there is gone
const PILES := 6             # piles one traveller may leave lying about at once
const PILES_SEEN := 40       # the nearest piles sent to each traveller

class Guest:
	var fight = Encounter.new(preload("res://motion.gd").new(),false)
	var book = preload("res://wardrobe.gd").new()
	var who := ""
	var peer := 0
	var unseen := 0       # the peer of a game master of whom nobody is told (hide). Then peer is 0
	var dream             # whose lucid this is (server/lucid.gd), and then nobody is at the other end. Or null
	var expires := 0
	var sequence := 0     # newest steering input received
	var simulated := 0    # newest input the server's position accounts for
	var pending := {}     # received inputs waiting for their tick, by sequence
	var received := 0
	var request := 0
	var speech := -60
	var direction := Vector2.ZERO
	var active := false
	var let_go := 0       # times they have let a string go, as they count it
	var leads := []       # where they send the lucid they lead (server/lucid.gd): [way, pressing]
	var below := false    # whether they are in the Fallow (server/fallow.gd)
	var tending := false
	var step_origin := Vector2.ZERO
	var moved_tick := -1
	var step_level := 0
	var intent := Vector2.ZERO
	var beset: Array[Encounter.Creature] = []   # the creatures near them this tick
	var number := 0       # in the order they came, which is the order they act in
	var trod := Vector2.INF   # where the snow last heard of them (trails.gd walk)
	# What everybody else was last told of them (picture.gd): their row and for
	# how many rounds it has stood, where they were, and in which round they were
	# suddenly somewhere else. Then how they look, how often that has changed,
	# and the same with their name.
	var told := [null,0]
	var told_at := Vector2.INF
	var jumped := -100
	var look := PackedByteArray()
	var look_turn := 0
	var muddy := false
	var away := false         # what hangs at their hip, which a blow brings out by itself
	var sign := []            # [number, look_turn, their card], a new one whenever it changes
	# And what they have been told themselves.
	var reader := Picture.Reader.new()
	var afresh := false
	var changed := true
	var dirty := true
	var saved := []
	var speaker := ""
	var pulled := -120
	var went := -1000     # when they last went somewhere at once (put_at)
	var gm := false       # whether they are a game master (server/gm.gd), and when one who
	var spared_until := 0 # can be hurt again learns again
	var last_health := 1.0
	var idle_tick := 0
	var kindled := 0.0     # seconds a lit ember has been held to their dark one
	var furrowed := false # whether they have been told of any furrow (furrows.gd)
	var paths := {}       # what they have been told of trails.gd
	# Whom this traveller mended lately: who -> [tick, Health] (0.48).
	var mended := {}
	# While they lie: what raising them could still teach (credit_raise).
	var fall := {}
	# Wounds that creatures now fallen left on them, while still worth a
	# Healer's hand (credit_sores).
	var sores := []
	# The part of a helper's lesson too small to give yet.
	var helping := 0.0
	var hinted := -36000
	# The small light they are while their body lies there (wisp.gd), or null.
	var light
	# Seconds there and back to them, as the server measures it (host.gd).
	var delay := 0.0
	var mood := Emotes.Mood.new()  # how they show what they feel (emotes.gd)
	var hand: Hand         # as a work sees them, once hands.gd knows them
	var hand_at := Vector2.INF   # and where it last heard they were

	# What a tick finds out about them early on, so that nobody asks again who
	# has nothing to do with it (World.step).
	var nook := Vector2i(-1000000,0)   # the square of ELBOW metres they stand in
	var stood := Vector2i(-1000000,0)  # and stood in when the larger squares last heard of them
	var at := Vector2.INF    # where they are once everybody has moved
	var up := false          # and there for a creature to mind: alive, and not upstairs
	var taunt := 0.0         # Challenge, as in player.gd
	var challenge := 0.0
	var fights := false      # a creature before them, a blow on its way or the bow out
	var heals := false       # somebody with an ember (coal.gd), or a pupil
	var rests := false       # at the font, or bandaged

	func _init():
		fight.archery = preload("res://archery.gd").new()

	# Clients predict one move per input and send one input per tick, but packets
	# arrive in bursts: a display faster than 60 Hz sends two in one frame and none
	# in the next. Taking only the newest input each tick let the server move a
	# different number of times than the inputs it acknowledged, so the client
	# corrected by a whole step several times a second. Instead consume inputs in
	# order, one per tick. If the next one hasn't arrived, repeat the last direction
	# and count it as used; when walking straight the guess is exact. The server
	# still moves once per tick, so sending extra inputs gains no speed.
	func consume(world,tick: int):
		var next := simulated+1
		if pending.is_empty():
			if simulated>0 and tick-received<=GUESS_TICKS:
				simulated = next
			return
		if not pending.has(next):
			next = oldest()               # lost input, or a fresh sequence
		# Whoever signs in sends several at once while their game is still loading, and
		# those would wait ever after. Standing still, they are taken up together: steps
		# that go nowhere are the same one by one.
		while pending.size()>SPARE and pending.has(next+1) and idle(pending[next]) and fight.motion.velocity==Vector2.ZERO and not world.making.towing:
			pending.erase(next)
			next += 1
		var input: Array = pending[next]
		pending.erase(next)
		simulated = next
		heed(world,input)

	# Neither pressing, aiming, letting go of a string nor leading anybody.
	func idle(input: Array) -> bool:
		return not input[1] and not input[3] and (input[2].is_empty() or not input[2][0] and input[2][2]==let_go)

	# They are kept in the order they came, and none is taken that is not newer than
	# the last. So the first is the oldest.
	func oldest() -> int:
		for seq: int in pending:
			return seq
		return -1

	# Where they say they are going: [sequence, heading, active, aim, leads] of each
	# message, already looked at (protocol.gd read_steer). A server that has fallen
	# behind gets several from everybody each tick, so they are taken together.
	func told_to(world,steers: Array):
		if not ear():
			return
		var tick: int = world.tick
		for one: Array in steers:
			var seq: int = one[0]
			if seq<=sequence:
				continue
			var way: Vector2 = one[1]
			var pressing: bool = one[2]
			var aim: Array = one[3]
			if pressing!=active or aim and (aim[0] or aim[2]!=let_go) or way.distance_squared_to(direction)>.0004 and (pressing or world.making.busy(who)):
				idle_tick = tick
			sequence = seq
			received = tick
			var input := [way.limit_length(),pressing,aim,one.size()>4 and one[4]]
			if seq<=simulated:
				# Late: its tick already ran on a guess. Steer the next guesses instead.
				heed(world,input)
			else:
				pending[seq] = input
				if pending.size()>MAX_PENDING+world.late:
					pending.erase(oldest())

	# What creatures go by, once everybody has moved.
	func note():
		var m = fight.motion
		var player = fight.player
		at = m.point
		up = m.storey==0 and player.health>0
		taunt = player.taunt
		challenge = player.challenge

	# As hands.gd know, for whom it knows already.
	func show_hand():
		var h := hand
		var m = fight.motion
		h.player = fight.player
		h.point = m.point
		h.level = m.storey
		h.velocity = m.velocity
		h.heading = direction.limit_length()
		h.active = active
		h.here = peer!=0
		h.delay = clampf(delay,0.0,.25)

	# What they ask for on this tick. Whoever is aiming stands where they are.
	# How far the bow is drawn by now is counted here, never taken from them.
	func heed(world,input: Array):
		if unseen:
			# They only walk about: no bow, and nobody to lead.
			leads = []
			direction = input[0]
			active = input[1]
			return
		if input[3]:
			# Their eyes are closed, and somebody else goes there.
			leads = [input[0],input[1]]
			direction = Vector2.ZERO
			active = false
			fight.archery.lower()
			return
		leads = []
		direction = input[0]
		active = input[1]
		var aim: Array = input[2]
		if aim.is_empty():
			return
		var bow = fight.archery
		if aim[2]!=let_go:
			let_go = aim[2]
			bow.release(fight)
		elif not aim[0]:
			bow.lower()
		if not aim[0]:
			return
		if not bow.aiming and fight.player.health>0 and not world.making.busy(who):
			tending = false
			fight.care.release()
			bow.begin(fight)
		bow.aim(fight,direction,aim[1])
		direction = Vector2.ZERO
		active = false

	# Their part of a tick up to where everybody has moved. In a class of its own
	# because a person's own fields are ten times quicker to get at from here.
	func walk(world,tick: int):
		var f = fight
		var p = f.player
		var m = f.motion
		var bow = f.archery
		if speaker and (not world.in_talk(self,speaker) or threatened() or p.health<=0):
			speaker = ""
			book.reviewing = ""
		consume(world,tick)
		if book.moon.on:
			if Moonlight.burn(book,DT):
				changed = true
				dirty = true
			else:
				world.alight.append(self)
		if mood.stays and not Emotes.goes_on(world,self):
			mood.rise()
		if book.loan.on and Loan.run(book,DT):
			changed = true
			dirty = true
		if tick-received>20 and (active or f.care.self_active or bow.aiming):
			active = false
			f.care.release()
			bow.lower()
		if p.grows:
			world.grew(self)
		if p.health<=0:
			if m.storey==0:
				var lies: Vector2 = world.lagoon.bring(m,m.point,DT)
				if lies!=m.point:
					m.point = lies
					dirty = true
			if light:
				# Ice that has gone moves them too (thawed).
				light.home = m.point
				light.drift(m.map,direction,active and tick-received<=20,DT)
			active = false
			bow.drop()
			p.lain += DT
		if p.health>0:
			var origin: Vector2 = m.point
			step_level = m.storey
			if bow.aiming:
				m.velocity = Vector2.ZERO
			intent = f.prepare(direction,active,DT)
			if world.making.towing:
				m.carry(world.making.tow(who)*DT)
			var here: Vector2 = m.point
			if here!=origin:
				if world.elbows.at(here).size()>1:
					m.block(origin,world.bodies(self,true))
					here = m.point
			# It minds nobody who has not gone a stride since it last did.
			if not world.weather.bare and not unseen and not (here.distance_to(trod)<Trails.STRIDE):
				trod = here
				world.weather.trails.walk(who,here,m)
			if here!=origin:
				step_origin = origin
				moved_tick = tick
				book.walks.tread(here)
				if m.map.gates and (book.hailed or book.tolls or Toll.close(m.map,here)) and Toll.watch(book):
					changed = true
					dirty = true
		fights = f.engaged!=null or p.exhausted or p.raised!=null or not bow.idle()
		rests = tending or p.dressed
		if unseen:
			fights = false
			rests = false
		heals = (peer!=0 or dream!=null) and (book.has_ember() or f.care.practice_patient!=null)

	# Whatever their hands are at ends, and their feet go on (coast.gd).
	func free_hands():
		fight.care.release()
		fight.archery.lower()

	# Who is at the other end, seen or unseen, to be told what is seen and heard there.
	func ear() -> int:
		return peer if peer else unseen

	# Where they see and hear from.
	func eye() -> Vector2:
		return light.point if light else fight.motion.point

	func halt():
		free_hands()
		active = false
		# Steering sent before whatever stopped them must not set them off again.
		for input in pending.values():
			input[1] = false
		direction = Vector2.ZERO
		fight.motion.velocity = Vector2.ZERO

	func threatened() -> bool:
		if fight.motion.storey!=0:
			return false
		for i in fight.about(fight.motion.point,8.0):
			var s = fight.actors[i]
			if s.alert and s.health>0 and s.definition.bites and s.point.distance_to(fight.motion.point)<8:
				return true
		return false

	func safe() -> bool:
		return fight.motion.storey==0 and fight.motion.point.distance_to(fight.motion.map.near_font(fight.motion.point))<=REST and not threatened()

# The second argument is either the legacy friends flag or a directory path.
func _init(map,place=false):
	if place is String:
		storage = place if place.ends_with("/") else place+"/"
	else:
		storage = FRIENDS if place else ROOT
	habitat = Encounter.new(map)
	habitat.motion.weather = weather
	habitat.motion.point = Vector2(-100,-100)
	habitat.populate()
	draw = Draw.new(self)
	lagoon = Lagoon.new(habitat.motion.map)
	glass = Sunglass.new(habitat.motion.map)
	pool = Moonpool.new(habitat.motion.map)
	folk = Folk.new(habitat.motion)
	folk.clock = clock
	folk.weather = weather
	coach = Coach.new(habitat,folk,weather)
	ailing = Ailing.new(folk,habitat.motion)
	beckon = Beckons.new(folk,ailing)
	making = Hands.new(habitat.motion)
	# Not self: the runner holding the world that holds it would leak both.
	var here: WeakRef = weakref(self)
	making.threat = func(who): return here.get_ref().hunted(who)
	habitat.motion.map.open_sites.erase(Lagoon.SITE)
	habitat.motion.map.bearers.clear()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage))

static func valid_name(who: String) -> bool:
	if who.length()<2 or who.length()>16 or who!=who.capitalize():
		return false
	for c in who.to_lower():
		if c<"a" or c>"z":
			return false
	return true

func path_for(who: String) -> String:
	return storage+who+".json"

func guest() -> Guest:
	var g := Guest.new()
	var f = g.fight
	f.actors = habitat.actors
	f.spiders = habitat.spiders
	f.roster = habitat.roster
	f.motion.share_map(habitat.motion)
	f.motion.point = f.motion.resume(f.motion.map.guest_point(people.size()))
	g.book.bind(f)
	return g

# Write a fresh traveler owned by an account, aboard ship (0.58). Fails if the
# name is taken.
func create(who: String,owner: String) -> bool:
	if not valid_name(who) or FileAccess.file_exists(path_for(who)) or FileAccess.file_exists(path_for(who)+".new"):
		return false
	var g := guest()
	if not g.book.restore(path_for(who)):
		return false
	g.book.owner = owner
	g.book.voyage = Wardrobe.embark()
	return g.book.save()

# Someone who has not landed yet, read from their save, or null when they are
# ashore or in the world. They are kept by their session (server/host.gd) and
# are nowhere in the world: no creature, no traveller and no snapshot sees them.
func passenger(who: String,owner: String) -> Guest:
	if people.has(who):
		return null
	var g := guest()
	if not g.book.restore(path_for(who)) or g.book.owner!=owner or not g.book.voyage:
		return null
	g.who = who
	return g

# How far they say they have come, to carry on from next time. It is a bookmark
# and earns nothing: what they are given ashore is fixed (wardrobe.gd land).
func sail_on(g: Guest,at: Dictionary) -> bool:
	if not at or not g.book.voyage or at==g.book.voyage or not passenger(g.who,g.book.owner):
		return false
	g.book.voyage = at
	return g.book.save()

# Down the gangway and into the world, once.
func land(g: Guest,body: String,guise = null) -> bool:
	# What they are saved as decides, not what this session remembers: landing
	# from an old session would bring back everything they had when it began.
	if not passenger(g.who,g.book.owner) or not g.book.land(body,guise,births()):
		return false
	var spot: Vector2 = preload("res://voyage/plan.gd").ASHORE
	g.fight.motion.point = g.fight.motion.resume(spot)
	folk.welcome()
	return g.book.save()

# Owner is empty only for trusted local fixtures. Online play always passes
# the authenticated account so a name alone never opens a traveler.
# unseen: a game master who was so when they left (server/gm.gd). Nobody hears of them.
func join(who: String,peer: int,owner:="",unseen:=false) -> String:
	if not valid_name(who):
		return "Choose a name of 2–16 letters (A–Z)."
	var g: Guest = people.get(who)
	if g and g.ear():
		return "Already traveling. Choose another name or retry shortly."
	if g and owner and g.book.owner!=owner:
		return "That traveler belongs to another account."
	if not g:
		g = guest()
		var f = g.fight
		if not g.book.restore(path_for(who)):
			return "Cannot open this traveler. Check the server archive."
		if owner and g.book.owner!=owner:
			return "That traveler belongs to another account."
		if not g.book.save():
			return "Cannot open this traveler. Check the server archive."
		make_room(f.motion,g)
		if f.motion.rescued:
			f.log_event(f.motion.rescued)
		people[who] = g
		g.number = counted()
		Services.hail(g.book,births())
		g.book.early = early
		Amulet.greet(g.book)
	g.who = who
	g.peer = peer
	# Their own client has them on their feet.
	g.mood.rise()
	g.reader = Picture.Reader.new()
	g.request = 0
	g.sequence = 0
	g.simulated = 0
	g.pending.clear()
	g.speaker = ""
	g.paths.clear()
	g.furrowed = false
	g.book.reviewing = ""
	g.changed = true
	g.dirty = true
	g.idle_tick = tick
	g.last_health = g.fight.player.health
	g.halt()
	wake_around(g.fight.motion.point)
	if unseen:
		hide(g)
	else:
		lucids.wake(g)
	lucids.remember(g)
	fallow.wake(g)
	return ""

# A game master goes unseen (server/gm.gd). For everybody and everything else it is as if
# they had signed out: whatever looks for somebody asks for a peer, and there is none. They
# still walk, see and hear (ear), and nothing they do touches anything (action, heed).
var hidden := {}             # who -> true
func hide(g: Guest):
	if g.unseen or not g.peer:
		return
	var who := g.who
	give_back(who)
	sharing.leave(who)
	lucids.leave(who)
	interrupt(g)
	making.stop(who,"gone")
	paid(g)
	making.forget(who)
	g.hand = null
	g.tending = false
	g.kindled = 0.0
	g.speaker = ""
	g.book.reviewing = ""
	g.fight.engaged = null
	g.fight.player.raised = null
	# Nor does anybody's hand stay on them (care.gd keep_hold).
	for other: Guest in people.values():
		if other.fight.care.target==g.fight.get_instance_id():
			other.fight.care.end_contact()
	Moonlight.put_out(g.book)
	g.unseen = g.peer
	g.peer = 0
	hidden[who] = true
	weather.trails.forget(who)
	elbows.forget(g)
	hands.forget(g)
	vanished[g.number] = tick/Picture.ROUND
	if lucids.out:
		lucids.settle(g)
	g.changed = true
	g.dirty = true

# And is there again, as if they had just signed in.
func show(g: Guest):
	if not g.unseen:
		return
	g.peer = g.unseen
	g.unseen = 0
	hidden.erase(g.who)
	vanished.erase(g.number)
	# Introduced to everybody anew, and looked for where they stand now.
	g.look = PackedByteArray()
	g.told = [null,0]
	g.told_at = Vector2.INF
	g.nook = Vector2i(-1000000,0)
	g.stood = Vector2i(-1000000,0)
	g.trod = Vector2.INF
	make_room(g.fight.motion,g)
	g.changed = true
	lucids.wake(g)

func all_seen(those: Array) -> Array:
	return those if hidden.is_empty() else those.filter(func(g): return not g.unseen)

var arrivals := 0
func counted() -> int:
	arrivals += 1
	return arrivals

# urgent news (a fall, a sensed region) also reaches the event log.
func tell(who: String,line: String,urgent:=false):
	notices.append([who,line,urgent])

func checkpoint(g: Guest):
	if g.dream:
		return               # nothing of a lucid is ever kept
	var p = g.fight.player
	# A fall deepens while lying (0.40); save it a whole point at a time.
	var state := [g.fight.motion.point,g.fight.motion.storey,p.facing,p.health,p.balance,p.cooldown,p.spirit,p.quiet,floori(Care.depth(p))]
	if not g.dirty and state==g.saved:
		return
	var start := Time.get_ticks_usec()
	if scribe and g.book.file:
		scribe.put(g.book.file,g.who,g.book.as_they_stand(),g.book.archive)
		g.saved = state
		g.dirty = false
	elif g.book.save():
		g.saved = state
		g.dirty = false
	else:
		unsaved(g)
	writes += 1
	write_usec += Time.get_ticks_usec()-start

# On a server the files are written in the background (server/scribe.gd).
var scribe

func unsaved(g: Guest):
	push_error("Unable to checkpoint "+g.book.file)
	g.saved.clear()
	g.dirty = true
	g.fight.log_event("Save failed. Check server.")

func interrupt(g: Guest):
	g.halt()
	untended(g)

# Nobody goes on healing whoever has just been moved from under their hands.
func untended(g: Guest):
	for other in people.values():
		if other.fight.care.target==g.fight.get_instance_id():
			other.fight.care.release()

# A find or a necklace set down for somebody, and not taken, goes back to whoever
# set it down, when its time is up or when they leave. Ordinary goods don't.
func give_back(who: String):
	for n in drops.keys():
		if drops[n].get("who","")==who:
			hand_back(drops[n])
			if drops[n].items.is_empty():
				drops.erase(n)

func hand_back(b: Dictionary):
	var g: Guest = people.get(b.get("who",""))
	if not g:
		return
	for id in b.items.filter(func(item): return Named.precious(Wardrobe.ITEMS[item])):
		b.items.erase(id)
		var title: String = Wardrobe.ITEMS[id].title
		g.fight.log_event("Nobody took it. You have %s back." % title if g.book.recover(id) else "Nobody took it. %s is in your sea chest." % title)
		g.changed = true
		g.dirty = true

func leave(who: String):
	var g: Guest = people[who]
	give_back(who)
	sharing.leave(who)
	lucids.leave(who)
	interrupt(g)
	making.stop(who,"gone")
	paid(g)
	making.forget(who)
	var was_unseen := g.unseen>0
	g.peer = 0
	g.unseen = 0
	hidden.erase(who)
	g.kindled = 0.0
	g.tending = false
	Wisp.end(self,g)
	g.expires = tick+480
	# What is left of the Moon's light, and of the cold, goes with them. Their own
	# goes out.
	g.dirty = g.dirty or not Moonlight.idle(g.book) or g.book.holding(Wardrobe.TORCH)!=""
	Moonlight.put_out(g.book)
	g.fight.led = false
	# And what they had borrowed they owe (loan.gd).
	if g.book.loan.on or not Loan.idle(g.book):
		Loan.end(g.book)
		g.dirty = true
	checkpoint(g)
	fallow.leave(g)
	# Nobody saw them, so nobody sees them stand there for a while either.
	if was_unseen or not g.threatened():
		gone(g)

# Out of the world, and out of everybody's sight at once (picture.gd).
var vanished := {}           # their number -> in which round
func gone(g: Guest):
	people.erase(g.who)
	vanished[g.number] = tick/Picture.ROUND
	if lucids.out and not g.dream:
		lucids.settle(g)

# aim: [aiming, pull, times let go] (protocol.gd steer_bytes), or nothing.
func steer(g: Guest,seq: int,direction: Vector2,active: bool,aim:=[],leads:=false):
	if direction.is_finite() and direction.length_squared()<=1.001:
		g.told_to(self,[[seq,direction,active,aim,leads]])

# What touches nobody and nothing but themselves.
const UNSEEN_MAY := ["goto","wear","outfit","bye",WellRead.VERB]
func action(g: Guest,number: int,verb: String,id: String,key: String) -> Dictionary:
	if not g.ear() or number<=g.request:
		return {}
	g.request = number
	g.idle_tick = tick
	if g.unseen and verb not in UNSEEN_MAY:
		g.fight.log_event("You are unseen, and can only look.")
		return {}
	if lucids.out:
		lucids.look_up(g)
	var f = g.fight
	var result := {}
	if f.player.health<=0:
		if verb=="wisp":
			Wisp.ask(self,g,key)
			return {}
		if verb=="ground":
			# Said before they choose (earth.gd). "return" is the choice.
			return {"ground":Services.Earth.ask(g.book,weather.day)}
		if verb!="return":
			return {}
		interrupt(g)
		lucids.leave(g.who)
		Wisp.end(self,g)
		Services.depart(g.book)
		make_room(f.motion,g)
		g.last_health = f.player.health
		sharing.risen(g.who,true)
		up_again(g)
		g.sores.clear()
		remember("fell",{"who":g.who})
	elif verb=="bye":
		g.speaker = ""
		g.book.reviewing = ""
		return {}
	elif verb=="mend" and Coal.dark(g.book) and key=="on":
		f.log_event(Coal.DATA.again.cold)
	elif verb=="mend" and f.care.equipped(g.book) and key in ["on","off"]:
		g.tending = false
		f.care.self_care(g.book,key=="on")
	elif verb=="stone" and g.book.has_ember() and key in ["on","off"]:
		f.care.release()
		g.book.show_stone(key=="on")
	elif verb=="blade" and key in ["on","off"]:
		if making.tied(g.who) or not g.book.sheathe(key=="off"):
			return {}
		f.log_event(g.book.blade_line())
	elif verb=="light" and Moonlight.owns(g.book) and key in ["on","off"]:
		var word := Moonlight.turn(g.book,key=="on",Moonlight.dark_enough(f.motion,clock.hour))
		if word:
			f.log_event(word)
	elif verb=="borrow":
		# Whether they may, and whether they owe it still, is for the record to say.
		var word := Loan.begin(g.book,id)
		if not word:
			return {}
		f.log_event(word)
		g.dirty = true
	elif verb==WellRead.VERB:
		# They have come to the end of a book. Nothing is said of it, whatever comes of it.
		if WellRead.beside(f.motion,id) and WellRead.note(g.book,id):
			g.dirty = true
		return {}
	elif verb=="emote":
		# For company, and nothing else: no record changes, and nobody is told of it here.
		Emotes.ask(self,g,id,key)
		return {}
	elif verb=="tool" and key in ["on","off"]:
		# A rod or a bow in both hands, or back in the satchel (0.113, tools.gd).
		if making.tied(g.who) or not Tools.is_one(id):
			return {}
		if key=="on" and not g.book.bag.has(id):
			f.log_event(Tools.wanting(g.book,Tools.kit(id)))
			return {}
		var ready_: bool = g.book.stone
		if not (g.book.take_tool(id) if key=="on" else g.book.in_hands()==id and g.book.put_by()):
			return {}
		if ready_ and not g.book.stone:
			f.care.release()
		f.log_event(Tools.line(id,key=="on"))
	elif verb=="arm":
		# Another of their own weapons (0.83). How long it takes is theirs to wait.
		if making.tied(g.who) or not g.book.draw(key):
			return {}
		f.log_event(Wardrobe.Weapons.of(key).taken)
	elif verb=="work":
		# What comes of it is told by S_WORK and the log (making/hands.gd).
		if making.ask(g.who,id,key):
			g.halt()
			g.changed = true
			g.dirty = true
			g.tending = false
			g.speaker = ""
			g.book.reviewing = ""
		return {}
	elif verb==Upper.VERB:
		# The fire at the Open Camp (upper.gd): light it, or lay it for whoever is next.
		var word := upper.tend(f.motion.point,f.motion.storey,key)
		if word:
			f.log_event(word)
		return {}
	elif verb=="pull":
		pull(g)
		return {}
	elif verb=="ledger":
		if not g.book.manage(id,key):
			return {}
	elif verb=="wear" and id==Wardrobe.TORCH and key in ["left","right","off"]:
		# A torch in either hand (0.46). The left may have to give up a
		# moonstone, and with it whoever that was healing.
		var ready_: bool = g.book.stone
		if key!="off" and g.book.holding(id)=="" and Weather.refuses(f.motion.rain(),randf()):
			f.log_event(Weather.HISSES)
			return {}
		if not g.book.hold(id,"" if key=="off" else key.capitalize()):
			return {}
		if ready_ and not g.book.stone:
			f.care.release()
		f.log_event(g.book.torch_line())
	elif verb=="wear" and id==Wardrobe.TORCH and key=="next":
		# The next one, lit from this one while it still burns (torch.gd).
		if not Torch.next(g.book):
			return {}
		f.log_event(g.book.torch_line())
	elif verb=="wear" and key in ["on","off"]:
		if Wardrobe.ITEMS.get(id,{}).get("slot","")==Named.NECK and g.threatened():
			f.log_event(Content.hint("not_now"))
			return {}
		if not g.book.change(id,key=="off"):
			return {}
		f.log_event("Changed your attire.")
	elif verb=="use" and (Tools.baits(id) or id==Tools.BREAD):
		# Bait or a lure on the hook from now on, or off it again.
		var word := Tools.put_on(g.book,id)
		if not word:
			return {}
		f.log_event(word)
	elif verb=="use" and id==Dressing.ITEM:
		if not Dressing.apply(g.book,g.threatened()):
			return {}
	elif verb=="body" and dev and key==Wardrobe.MASTER:
		# As the host's own "cloak" gives it (server/admin.gd), to see it in two windows.
		g.book.cloak(true)
	elif verb=="body" and dev and Wardrobe.chosen(key) and key!=g.book.body:
		# Who somebody is was settled aboard ship (0.58). Only a development
		# server lets them change it here.
		g.book.cloak(false)
		g.book.guise = Wardrobe.Guise.carry(g.book.body,key,g.book.guise)
		g.book.body = key
		g.book.apply_training()
	elif verb=="goto":
		var stop := landmark(id)
		if not (teleports or g.gm) or stop.is_empty() or tick-g.went<GOES_EVERY:
			return {}
		if gaol.holds(g):
			f.log_event(Gaol.WORDS.goto)
			return {}
		go_at_once(g,stop)
		result = {"went":stop[0]}
	elif verb=="outfit" and key in ["gear","painted"] and g.book.geared!=(key=="gear"):
		g.book.geared = key=="gear"
		f.log_event(Wardrobe.outfit_line(g.book.geared))
	elif verb=="rest" and g.safe():
		making.stop(g.who,"left")
		g.halt()
		g.tending = true
	elif verb=="gather":
		var haul := {}
		var full := false
		for n in drops.keys():
			var b = drops[n]
			if not draw.free_to(b,g.who):
				continue
			if f.motion.storey==0 and f.motion.point.distance_to(b.point)<4.75:
				g.free_hands()
				# What does not fit, or is a second of something they wear,
				# stays for whoever comes next (0.47).
				var got: Dictionary = g.book.gather(b.items)
				for item in got.taken:
					haul[item] = haul.get(item,0)+got.taken[item]
				full = full or got.left.any(func(item): return not g.book.room_for(item))
				b.items = got.left
				if b.items.is_empty():
					drops.erase(n)
		for item in haul:
			f.log_event("+ %d  %s" % [haul[item],g.book.ITEMS[item].title])
		if full:
			g.book.warn_full()
		if haul.is_empty():
			return {}
	elif verb in ["stow","fetch"] and key in ["one","all"]:
		# Into their sea chest or out of it, standing beside it (sea_chest.gd).
		if not SeaChest.beside(f.motion) or g.threatened():
			return {}
		g.free_hands()
		if not (SeaChest.put(g.book,id,key=="all") if verb=="stow" else SeaChest.take(g.book,id,key=="all")):
			return {}
	elif verb==Beckon.VERB and key in ["follow","leave"]:
		making.stop(g.who,"left")
		beckon.ask(g.who,g.book,key)
	elif verb=="find":
		# Something that somebody in Pebblewick is missing (needs.gd). It goes
		# on lying there for everybody else.
		var line := Needs.find(g.book,today(),f.motion.point,f.motion.storey)
		if not line:
			return {}
		f.log_event(line)
	elif verb=="reach" and key in ["on","off"] and id.length()<=10 and id.is_valid_int():
		draw.reach(g,int(id),key=="on")
	elif verb=="drop" and key in ["one","all"]:
		# Set goods down for somebody else, or to make room (0.47).
		if f.motion.storey!=0:
			f.log_event("Set things down outside.")
			return {}
		var mine: Array = drops.values().filter(func(b): return b.get("who","")==g.who)
		var beside: Array = mine.filter(func(b): return b.point.distance_to(f.motion.point)<1.5)
		if beside.is_empty() and mine.size()>=PILES:
			f.log_event("Enough of your things are lying about already.")
			return {}
		var items: Array = g.book.set_down(id,key=="all")
		if items.is_empty():
			return {}
		g.free_hands()
		if beside:
			beside[0].items = beside[0].items+items
			beside[0].until = tick+PILE_TICKS
		else:
			serial += 1
			drops[serial] = {"point":f.motion.point,"items":items,"until":tick+PILE_TICKS,"who":g.who}
		f.log_event("Set down %d  %s" % [items.size(),g.book.ITEMS[id].title])
	elif verb in ["meet","answer"] and id and in_talk(g,id) and not g.threatened():
		making.stop(g.who,"left")
		g.free_hands()
		var path: String = g.book.profession
		if verb=="meet":
			g.speaker = id
			g.book.reviewing = ""
			result = Services.greet(g.book,id,context(g))
		elif g.speaker==id:
			var thanked := Barley.thanked(g.book)
			var told: bool = Barley.TOLD in g.book.visits
			result = Services.answer(g.book,id,key,g.safe(),context(g))
			if not thanked and Barley.thanked(g.book):
				remember("field",{"who":g.who})
			if not told and Barley.TOLD in g.book.visits:
				remember("bottom",{"who":g.who})
			if result.has("tending"):
				g.halt()
				g.tending = true
			if result.erase("turn"):
				glass.ask(g.who)
			if result.has("sits"):
				folk.sit(id,result.sits)
				result.erase("sits")
			if g.book.profession!=path:
				# Fighters are Varn’s news, Healers everybody’s.
				if g.book.profession=="Fighter":
					remember("joined",{"who":g.who})
				else:
					remember("pledge",{"who":g.who,"role":g.book.profession})
	else:
		return {}
	g.changed = true
	g.dirty = true
	checkpoint(g)
	return result

# What a resident may consider about who stands near (services.gd allowed):
# other living, connected travellers within COMPANY metres.
const COMPANY := 6.0
func context(g: Guest) -> Dictionary:
	var near := 0
	for other in people.values():
		if other!=g and other.peer and other.fight.player.health>0 and g.fight.motion.shares_space(other.fight.motion) and other.fight.motion.point.distance_to(g.fight.motion.point)<=COMPANY:
			near += 1
	return {"company":near,"hour":clock.hour,"moon":clock.moon,"health":g.fight.player.health/g.fight.player.vitality,"news":news,"me":g.who,"day":today(),"glass":glass.outlook(),"coach":coach.report(),"births":births(),"fewer":hill.so_far(today()),"ailing":ailing.report(clock.day),"gone":Barley.minds(g.speaker) and Barley.gone(habitat.roster)}

# Whether whoever lands here is born to their people (0.82).
static func births() -> bool:
	return Wardrobe.Training.ABROAD

# The day of the world, from midnight to midnight.
func today() -> int:
	return floori(clock.day)

# Opening a conversation takes the nearest resident. One already open goes
# on while they stay close, even if somebody else strolls nearer.
func in_talk(g: Guest,id: String) -> bool:
	var p: Vector2 = g.fight.motion.point
	if g.fight.motion.storey!=0:
		return false
	return Residents.within(p,id) if g.speaker==id else Residents.nearest(p)==id

func remember(kind: String,words: Dictionary):
	if news.any(func(n): return n.kind==kind and n.words==words):
		return
	news_count += 1
	news.append({"id":news_count,"kind":kind,"words":words,"tick":tick})
	if news.size()>NEWS_KEPT:
		news.pop_front()

# Once a second: what the weather does to a traveller. Rain puts a torch out
# sooner or later (weather.gd douses); snow never does. The Sun's own fire doesn't
# mind it (sunfire.gd).
const WEATHER_TICKS := 60
func rained_on(g: Guest):
	Sunfire.rained_on(g.book,g.fight.motion.rain())
	if g.fight.player.health<=0 or g.book.holding(Wardrobe.TORCH)=="" or g.book.fire.hers:
		return
	if Weather.douses(g.fight.motion.rain(),WEATHER_TICKS*DT,randf()) and g.book.hold(Wardrobe.TORCH,""):
		g.fight.log_event(Weather.DOUSED)
		g.changed = true
		g.dirty = true

# Their torch burns down while it is lit and they are here (torch.gd).
func burned_down(g: Guest):
	if Sunfire.tend(g.book):
		g.changed = true
		g.dirty = true
	if not g.peer or g.book.holding(Wardrobe.TORCH)=="":
		return
	var was: int = g.book.torch_stage()
	var line := Torch.burn(g.book,WEATHER_TICKS*DT*Encounter.Tales.thirst(habitat.roster,g.at))
	if line:
		g.fight.log_event(line)
	if line or g.book.torch_stage()!=was:
		g.changed = true
		g.dirty = true
	elif fposmod(g.book.burned,Torch.KEEPS_COUNT)<WEATHER_TICKS*DT:
		g.dirty = true

# Yesterday's errands are over (needs.gd).
func turned_over(g: Guest):
	var muddy: bool = g.book.earth.mud>0
	if Services.grounded(g.book,WEATHER_TICKS*DT,tick-g.idle_tick<Services.Earth.RESTS*60):
		g.dirty = true
	if g.book.earth.mud>0 and g.fight.motion.rain()>.3:
		g.book.earth.mud = maxf(.1,g.book.earth.mud-9.0*WEATHER_TICKS*DT)
	g.dirty = g.dirty or muddy!=(g.book.earth.mud>0)
	var over := Needs.tidy(g.book,today())
	if over[0]:
		g.changed = true
		g.dirty = true
	if over[1]:
		g.fight.log_event(over[1])
	# Where somebody said they ought to go and look (hearsay.gd).
	if g.peer and g.fight.player.health>0:
		var line := Hearsay.found(g.book,g.fight.motion.point)
		if line:
			g.fight.log_event(line)
			g.changed = true
			g.dirty = true

# The Moon's light on them runs down (moonlight.gd), and the cold passes, while
# they are here.
const KEEPS_COUNT := 15      # seconds of it a crash could give back
func waned(g: Guest):
	if not g.peer or Moonlight.idle(g.book):
		return
	if Moonlight.pass_by(g.book,WEATHER_TICKS*DT,clock.hour,clock.day):
		g.changed = true
		g.dirty = true
	elif fposmod(g.book.moon.left+g.book.moon.cold,KEEPS_COUNT)<WEATHER_TICKS*DT:
		g.dirty = true
	var said := Moonlight.noticed(g.book)
	if said:
		folk.said.append(said)

# What they owe the Sun is paid by the second, and like the cold only while they are here.
func repaid(g: Guest):
	if not g.peer or Loan.idle(g.book):
		return
	if Loan.pay(g.book,WEATHER_TICKS*DT):
		g.changed = true
		g.dirty = true
	elif fposmod(g.book.loan.sun,KEEPS_COUNT)<WEATHER_TICKS*DT:
		g.dirty = true

# A lake whose ice is going, and whoever is out on it or on an island in it.
func thawed(g: Guest):
	var from: Vector2 = g.fight.motion.point
	var line := Services.ice(g.book,g.threatened())
	if line:
		g.fight.log_event(line)
	if g.fight.motion.point!=from:
		interrupt(g)
		g.changed = true
		g.dirty = true

# The residents' day: who is near, and who is being spoken to.
func live():
	clock.advance()
	weather.trails.settle(weather,tick)
	if tick%WEATHER_TICKS==0:
		weather.follow(clock)
	# And where everybody stands now, whatever has moved them since the last tick.
	var near := []
	var held := {}
	var everybody := people.values()
	for g: Guest in everybody:
		# Once a second each, but not all on the same tick: several hundred at once
		# held up everybody's next step.
		if (tick+g.number)%WEATHER_TICKS==0:
			rained_on(g)
			burned_down(g)
			thawed(g)
			turned_over(g)
			waned(g)
			repaid(g)
			gaol.watch(g)
			if g.peer:
				lucids.meet(g)
				fallow.pass_by(g)
		var f = g.fight
		var m = f.motion
		var p: Vector2 = m.point
		var nook := Vector2i((p/ELBOW).floor())
		if nook!=g.nook:
			g.nook = nook
			if g.number==0:
				g.number = counted()
			if not g.unseen:
				elbows.follow(g,p)
		if g.peer:
			if m.storey==0 and f.player.health>0:
				near.append(p)
			if g.speaker:
				held[g.speaker] = p
	elbows.keep(all_seen(everybody))
	if strays.busy() or tick%30==0:
		bring_home(everybody)
	if not folk.active:
		return
	folk.step(DT,clock.hour,near,held)
	coach.step(DT,clock.day,near,held)
	ailing.step(DT,clock.day,near,healers)
	beckon.step(DT,near,book_of)
	for who in ailing.changed:
		if people.has(who):
			people[who].changed = true
			people[who].dirty = true
	ailing.changed.clear()
	if coach.fight and coach.fight.player.grows:
		grew(coach)
	if tick%3600==0:
		news = news.filter(func(n): return tick-n.tick<NEWS_TICKS)

# Every Healer who is here, for whoever lies hurt and waits for one (ailing.gd).
func healers() -> Dictionary:
	var out := {}
	for g: Guest in people.values():
		if g.peer and not g.dream and Ailing.able(g.book):
			out[g.who] = g.book
	return out

func book_of(who: String):
	var g: Guest = people.get(who)
	return g.book if g and g.peer else null

# A hand has brought one of them back. Everybody who had theirs in it has done it.
func brought_back(bed,lifted: Array):
	var hands_ := {}
	for h: Guest in people.values():
		if h.peer and h.fight.get_instance_id() in lifted and not Ailing.learned(h.book,today()):
			hands_[h.who] = h.book
			h.changed = true
			h.dirty = true
			draw.note(h.who,bed.at)
			remember("raised",{"who":Ailing.called(bed.id),"helper":h.who})
	ailing.raised(bed,hands_,clock.day)

# The kneeling company's fire (sunfire.gd): who stands there with what in their hand.
func rekindle(everybody: Array):
	if tick%30==0:
		for book in sunfire.pass_on(everybody.filter(func(g): return g.peer and g.up and g.book.fire.asked).map(func(g): return g.book)):
			for g: Guest in everybody:
				if g.book==book:
					g.changed = true
					g.dirty = true
	var there := []
	for g: Guest in hands.at(Sunfire.gap()):
		if g.peer and g.up and g.fight.motion.storey==0:
			there.append([g.who,g.book])
	if there.is_empty() and not sunfire.busy():
		return
	for who in sunfire.step(DT,there,habitat.roster):
		people[who].changed = true
		people[who].dirty = true
		checkpoint(people[who])

# What answers round the Upper Lakes (upper.gd).
const LOOKS_UP := 6
func look_up(everybody: Array):
	var here := []
	for g: Guest in everybody:
		if g.peer and g.up and g.fight.motion.storey==0 and g.fight.motion.point.distance_squared_to(Upper.island())<Upper.SEEN*Upper.SEEN:
			here.append([g.fight.motion.point,g.fight.motion.velocity.length()])
	if here or upper.busy():
		upper.step(DT*LOOKS_UP,clock.hour,here)

# The lost lights (strays.gd), for whoever is here.
func bring_home(everybody: Array):
	var here := []
	for g: Guest in everybody:
		if g.peer and g.book.strays.asked:
			here.append([g.who,g.book])
	if tick%30==0:
		strays.look_round(clock.hour,here,adrift.values().map(func(o): return o.light.number))
	for who in strays.step(DT,clock.hour,here,folk.said):
		people[who].changed = true
		people[who].dirty = true

# Who is where: with a hundred travellers, everybody asking after everybody
# was most of the server's work. The lists give the same answers as asking all
# of them did. Kept from tick to tick, for most people are where they were.
var heeded := Vicinity.new(Encounter.SLEEP)    # wide enough for any creature or Healer
var gathered := -1                             # the tick they were last looked over on
var elbows := Vicinity.new(ELBOW)              # for bodies in one another's way
var hands := Vicinity.new(HAND)                # for blows and bites and a Healer's touch
var beset: Array[Guest] = []                   # those with creatures near them this tick
const ELBOW := 3.0
const HAND := 15.0                             # further than any creature or sword reaches
const TOUCH := 10.0                            # and so is this
var challengers := 0                           # how many turn creatures to them just now

# With more to do than there is time for, the first thing to go is how often a
# creature thinks that has nothing on its mind: twenty times a second and not
# sixty, which is as often as anybody is told of it. The host says when.
var thrifty := false
const THRIFT := 3

func advance(s,dt:=DT):
	if s.health<=0:
		habitat.advance_respawn(s,dt)
		return
	if gathered!=tick:
		# Outside a step (tests), nobody has been looked at yet.
		challengers = 0
		for g: Guest in people.values():
			g.note()
			challengers += int(g.taunt>0)
	# Each creature attends to one traveller at a time: the one it is already
	# after while it keeps after them, else the nearest it heeds.
	var nearest := INF
	var closest := INF
	var choice := ""
	# Only people within SLEEP count here, and those are all in this list.
	var here: Vector2 = s.point
	var about: Array = round_about(here)
	# Whoever it is after already comes first, and if it keeps after them nobody else
	# is looked at. Struck from afar, it minds who did it, noticed or not (0.57).
	var after: Guest = people.get(s.quarry) if s.fright>0 or s.alert else null
	if after and (after.fight.unheeded or after.fight.led and after.fight.spares(s)):
		after = null
	if after and after.up and after.at.distance_to(here)<=Encounter.SLEEP and (s.fright>0 or Encounter.keeps(s,after.at)):
		choice = s.quarry
		closest = 0
	else:
		var horizon: float = s.horizon()
		for g: Guest in about:
			if not g.up:
				continue
			var d: float = g.at.distance_to(here)
			if d<closest:
				closest = d
			# Nothing notices or keeps after anyone this far.
			if d>horizon or g.fight.unheeded or g.fight.led and g.fight.spares(s):
				continue
			# Challenge (0.40): a challenger counts as nearer than they are.
			var seems: float = d-g.challenge
			if s.wild and Encounter.Shun.is_one(s):
				seems += Encounter.Shun.seems(g.fight,s,g.at,g.fight.player.facing)
			if seems<nearest and Encounter.heeds(s,g.at,g.fight.motion.velocity.length()):
				nearest = seems
				choice = g.who
	# Barrow is there to be bitten too, but nothing stays up for his sake.
	if coach.fight and closest>0 and coach.draws(s,nearest):
		choice = Coach.WHO
	# Far from every traveller (or with none in the world): asleep.
	s.asleep = Encounter.sleeps(s,closest)
	if s.asleep:
		s.quarry = ""
		return
	var taunter := taunting(s,about)
	if not s.alert or s.quarry!=choice or tick>s.intercept_until:
		s.intercept = ""
	if taunter:
		if choice and choice==s.quarry and taunter!=choice and soul(choice).peer:
			s.intercept = taunter
			s.intercept_until = tick+180
		choice = taunter
	s.quarry = choice
	var owner = habitat if choice=="" else soul(choice).fight
	owner.advance_creature(s,dt)
	if owner.cries:
		pass_on(owner)

# A traveller, or Barrow while he is about. Null for anybody else.
func soul(who: String):
	if who.begins_with("@"):
		if who==Coach.WHO:
			return coach if coach.fight else null
		for bed in ailing.bodies():
			if bed.who==who:
				return bed
		return null
	return people.get(who)

# What was heard by more than whoever a creature is after (encounter.gd cries).
func pass_on(owner):
	for cry in owner.cries:
		for g in people.values():
			if cry[2]==Dragged.DRAGGED and g.fight.player.health<=0:
				continue         # whoever it is knows already, and a light hears nothing
			if g.ear() and g.fight.motion.storey==0 and Encounter.in_hearing(cry,g.fight.motion.point):
				g.fight.log_event(cry[2])
	owner.cries.clear()

# Challenge (0.40): a roused creature turns to the nearest challenger who
# stands within their taunt, whoever it was after.
func taunting(s,about: Array) -> String:
	if not challengers or not s.alert or not s.definition.bites:
		return ""
	var best := INF
	var found := ""
	for g: Guest in about:
		if not g.up or g.taunt<=0 or g.fight.unheeded:
			continue
		var d: float = g.at.distance_to(s.point)
		if d<=g.taunt and d<best:
			best = d
			found = g.who
	return found

# Whose blows took a creature down, noted as they land so that leaving
# early changes nothing (0.48). A veteran's blows teach nobody.
func tally(s,g: Guest,dealt: int):
	draw.note(g.who,s.point)
	s.efforts[g.who] = s.efforts.get(g.who,0)+dealt
	s.wasted += dealt*(1-g.book.example_of(s.definition))

# What a kill teaches each traveller who fought or tended here (0.48):
# only the part of the fight fought by people it could still teach, and
# from a creature far above them only as far as their own blows reached.
const WASTED_EVERY := 5*60*60
func award(s,finisher):
	var total := 0.0
	for who in s.efforts:
		total += s.efforts[who]
	var taught: float = 1-s.wasted/total if total>0 else 1.0
	# What each has had from this creature, as a part of its lesson. Shared
	# with those it left lying, so nobody ever has more than one lesson of it.
	var had := {}
	var gains := {}
	for who in s.contributors:
		if not people.has(who) or not people[who].peer or tick-s.contributors[who]>600:
			continue
		var g: Guest = people[who]
		if g.fight.motion.storey!=0 or g.fight.motion.point.distance_to(s.point)>CREDIT:
			continue
		var own: float = 2*s.efforts.get(who,0)/total if total>0 else 0.0
		had[who] = maxf(g.book.grasp_of(s.definition),minf(1.0,own))
	for who in s.raisers:
		if people.has(who) and people[who].peer and people[who].fight.motion.storey==0 and people[who].fight.motion.point.distance_to(s.point)<=HELPING.near:
			had[who] = maxf(had.get(who,0.0),s.raisers[who])
	for who in had:
		# One whom nothing could hurt has done nothing that teaches (server/gm.gd).
		if not people[who].book.spared:
			gains[who] = roundi(people[who].book.gain_for(s.definition)*taught*had[who])
	for who in s.felled:
		var g = soul(who)
		if g and g.fight.player.health<=0:
			g.fall = {"kind":s.definition,"taught":taught,"blow":s.felled[who],"had":had}
	for who in s.bites:
		var g = soul(who)
		if g and g.fight.player.health>0 and tick-s.bites[who].tick<=600:
			var kept: Array = g.sores.filter(fresh_sore)
			kept.append({"kind":s.definition,"taught":taught,"had":had,"aid":s.bites[who].aid.duplicate(),"tick":tick})
			g.sores = kept
	for who in s.efforts:
		if not people.has(who):
			continue
		var g: Guest = people[who]
		if g.peer and tick-g.hinted>=WASTED_EVERY and g.book.example_of(s.definition)<.5 and gains.keys().any(func(o): return o!=who and people[o].book.gain_for(s.definition)>0):
			g.hinted = tick
			g.fight.log_event(HELPING.wasted)
	lucids.witness(s)
	if s.definition.id==Barley.DATA.bottom.kind:
		# Whoever kept at it for a good while, or did anything that taught them.
		for who in draw.took_part(s)+had.keys():
			if people.has(who) and people[who].peer and Barley.slew(people[who].book,s.definition):
				people[who].changed = true
				people[who].dirty = true
	if not finisher.book.spared:
		hill.fell(s.definition,today())
	# Whoever dreams a lucid did what the lucid did.
	if finisher.dream and people.has(finisher.dream.of):
		finisher = people[finisher.dream.of]
	var helpers := lend_hand(s,gains)
	for who in gains:
		var g: Guest = people[who]
		var first: bool = g.book.practice==0 and g.book.profession=="Traveller"
		var kept: int = sharing.divert(who,s.definition,gains[who],helpers)
		if g.book.learn(s.definition,kept)>0 and not g.book.exhausted:
			g.fight.log_event(Content.hint("satchel_choose_path")+"." if first else "You learn from the hunt.")
		g.changed = true
		g.dirty = true
	if finisher.book.spared:
		s.forget_fight()
		return
	if s.definition.xp>=NOTABLE:
		remember("hunt",{"who":finisher.who,"beast":s.definition.name})
	var items: Array = finisher.book.spoils(s.definition)
	# What a creature with a name leaves now and then, while it still teaches
	# somebody who was there (named.gd).
	var part := named.fell(s.definition.id,gains.values().any(func(gain): return gain>0),today())
	if part:
		items.append(part)
	for item in items.filter(Draw.rare):
		draw.open(s,item,finisher.who)
	items = items.filter(func(item): return not Draw.rare(item))
	if items:
		serial += 1
		drops[serial] = {"point":s.point,"items":items,"until":tick+PILE_TICKS}
	s.forget_fight()

# Raising teaches as mending does (0.48). The creature that felled them pays,
# never the fall: once it has fallen too, and each Healer one lesson of it at
# most, whatever they did. So being hurt or felled over and over earns nothing.
# From a creature far above them it is a Healer's own work only if their hand
# alone would have reached. Untrained hands together learn as far as they can
# grasp, or a few newcomers could follow strong friends and rise on their falls.
static func raise_part(g: Guest,kind: Dictionary,blow: float) -> float:
	return Care.raise_worth(blow)*(1.0 if g.fight.player.raise_depth+1e-9>=blow else g.book.grasp_of(kind))

func credit_raise(helpers: Array,patient):
	for s in patient.fight.spiders:
		if s.health>0 and s.felled.has(patient.who):
			for g in helpers:
				s.raisers[g.who] = maxf(s.raisers.get(g.who,0.0),raise_part(g,s.definition,s.felled[patient.who]))
			s.felled.erase(patient.who)
	var fall: Dictionary = patient.fall
	patient.fall = {}
	if fall.is_empty():
		return
	for g in helpers:
		var part := raise_part(g,fall.kind,fall.blow)
		var more: float = part-fall.had.get(g.who,0.0)
		if more<=0:
			continue
		fall.had[g.who] = part
		var gain := roundi(g.book.gain_for(fall.kind)*fall.taught*more)
		if g.book.absorb(sharing.divert(g.who,fall.kind,gain))>0:
			g.fight.log_event(Care.RAISING.learned)
		g.changed = true
		g.dirty = true

# On their feet, raised or home by the font: no longer anyone's to raise.
func up_again(g: Guest):
	g.fall = {}
	Wisp.end(self,g)
	for s in g.fight.spiders:
		s.felled.erase(g.who)

# The helping hand (0.48, teachers.json helping): travellers in easier
# country who drew this creature's bites, or lately mended a companion who
# shares with them. Their companions' shares reach them in full, and once
# per creature they learn a little of what it taught. Returns who they are.
func lend_hand(s,gains: Dictionary) -> Dictionary:
	var helpers := {}
	for who in people:
		var g: Guest = people[who]
		if not g.peer or g.book.spared or g.fight.player.health<=0 or g.fight.motion.storey!=0 or g.fight.motion.point.distance_to(s.point)>HELPING.near:
			continue
		var past: float = g.book.outgrown(s.definition)
		if past<=0:
			continue
		var most := 0
		for learner in gains:
			if learner!=who and who in sharing.outgoing(learner) and helped(g,learner,s):
				most = maxi(most,gains[learner])
		if most<=0:
			continue
		helpers[who] = past
		g.helping += most*HELPING.part*past
		var units := floori(g.helping)
		g.helping -= units
		if units>0 and g.book.absorb(units)>0:
			g.fight.log_event(HELPING.learned)
		g.changed = true
		g.dirty = true
	return helpers

func helped(g: Guest,learner: String,s) -> bool:
	if s.drew.has(g.who):
		return true
	var note: Array = g.mended.get(learner,[])
	return note.size()==2 and tick-note[0]<=HELPING.lately*60 and note[1]+1e-9>=Care.MIN_SUPPORT

# On-demand server chunking (0.42): wake 3x3 192 m chunks around active
# travellers and evict chunks idle for CHUNK_TTL ticks (30 s) with no alert
# creatures or uncollected drops.
const CHUNK_TTL := 1800
var active_chunks := {}   # Vector2i -> last active tick

func wake_around(p: Vector2):
	var m = habitat.motion
	if not m.map.lazy:
		return
	wake_chunks(chunks_around(p))

# Theirs, and that on the far side of any seam close by (0.49).
func chunks_around(p: Vector2,out:={}) -> Dictionary:
	var map = habitat.motion.map
	out[map.key_at(p)] = true
	for there: Vector2 in map.beyond_seams(p,40.0):
		out[map.key_at(there)] = true
	return out

func wake_chunks(middles: Dictionary):
	var m = habitat.motion
	for center: Vector2i in middles:
		for dy in [-1,0,1]:
			for dx in [-1,0,1]:
				var k := center+Vector2i(dx,dy)
				if m.map.has_chunk(k):
					m.index_chunk(k)
					active_chunks[k] = tick

func sync_chunks():
	var m = habitat.motion
	if not m.map.lazy:
		return
	var middles := {}
	for g: Guest in people.values():
		chunks_around(g.fight.motion.point,middles)
	wake_chunks(middles)
	var keep := {}
	for d in drops.values():
		keep[m.map.key_at(d.point)] = true
	for s in habitat.roster.list:
		if not s.asleep and s.health>0:
			keep[m.map.key_at(s.point)] = true
	for k in active_chunks.keys():
		if tick-active_chunks[k]>=CHUNK_TTL and not keep.has(k):
			m.evict_chunk(k)
			m.map.evict_chunk(k)
			active_chunks.erase(k)

func step():
	tick += 1
	if scribe and scribe.troubled:
		for who in scribe.failures():
			if people.has(who):
				unsaved(people[who])
			else:
				push_error("Unable to save %s." % who)
	making.settle(tick)
	if tick%30==0:
		sync_chunks()
	live()
	lead()
	draw.advance()
	for n in drops.keys():
		if tick>=drops[n].until:
			hand_back(drops[n])
			drops.erase(n)
	if lucids.out:
		lucids.advance()
	for who in people.keys():
		var g: Guest = people[who]
		if not g.ear() and not g.dream and tick>=g.expires:
			checkpoint(g)
			gone(g)
			weather.trails.forget(who)
			continue
		g.walk(self,tick)
	var everybody := people.values()
	var eyes := []
	challengers = 0
	for g: Guest in everybody:
		g.note()
		var p := g.at
		if g.taunt>0:
			challengers += 1
		eyes.append(p)
		# HAND and SLEEP are so many ELBOWs wide, so nobody can have come to another
		# of those squares without coming to another of these.
		var stood := Vector2i((p/ELBOW).floor())
		if stood!=g.stood:
			g.stood = stood
			heeded.follow(g,p)
			if not g.unseen:
				hands.follow(g,p)
	heeded.keep(everybody)
	hands.keep(all_seen(everybody))
	gathered = tick
	tide()
	shine()
	kindle()
	steep()
	rekindle(everybody)
	if tick%LOOKS_UP==0:
		look_up(everybody)
	# Only creatures near somebody are up (encounter.gd waken). Keep the
	# precise distance check in advance and the roster order.
	habitat.roster.hour = clock.hour
	habitat.roster.clock += DT
	look_about(everybody)
	var awake: Array[Encounter.Creature] = []
	alarmed.clear()
	for s in habitat.waken(eyes,heeded.squares):
		if thrifty and s.at_ease():
			if (s.place+tick)%THRIFT==0:
				advance(s,DT*THRIFT)
		else:
			advance(s)
		if not s.asleep and s.health>0:
			awake.append(s)
			if s.alert:
				alarmed.append(s)
	pair(everybody,eyes,awake)
	var n := -1
	for g: Guest in everybody:
		n += 1
		# With no creature near, no blow on its way and the bow put by, there is
		# nothing to fight.
		if not g.fights:
			continue
		var who := g.who
		var f = g.fight
		if f.player.health<=0:
			continue
		var origin: Vector2 = f.motion.point
		if melee:
			f.jostle(n,g.intent)
		else:
			f.contact(g.intent,DT,false,g.beset)
		if origin!=f.motion.point:
			f.motion.block(origin,bodies(g))
		var target = f.engaged
		var stood: int = target.health if target else 0
		var struck: Array = f.archery.advance(f,DT,who,tick)
		# A lucid told to keep out of it only finishes a blow already begun.
		if not (g.dream and g.dream.mind.holds_back()) or f.player.raised:
			f.strike(who,tick)
		if target and target.health<stood:
			struck.append([target,stood-target.health])
		for hit in struck:
			tally(hit[0],g,hit[1])
			if hit[0].health==0:
				award(hit[0],g)
				if f.cries:
					pass_on(f)
	n = -1
	for g: Guest in everybody:
		n += 1
		if not (g.fights or g.rests):
			continue
		var who := g.who
		var f = g.fight
		var hp: float = f.player.health
		if hp>0:
			f.retaliate(who,tick,at_hand(n,g) if melee else g.beset)
			g.tending = Services.recover(f,g.tending,g.active,g.safe(),DT)
			if f.player.dressed:
				Dressing.step(f,g.active,g.threatened(),DT)
			if hp>f.player.health:
				g.dirty = true
				draw.note(who,f.motion.point)
	coach.suffer(tick,awake)
	for s in awake:
		if s.swept:
			s.swept = false
			coach.brushed(s,tick)
			for who in people:
				var hp: float = people[who].fight.player.health
				people[who].fight.brushed(s,who,tick)
				people[who].dirty = true
				if people[who].fight.player.health<hp:
					draw.note(who,s.point)
	drag(everybody)
	make()
	helpers()
	look_for_wounds(everybody)
	offering = true
	for g: Guest in everybody:
		if g.heals and (g.fight.care.equipped(g.book) or g.fight.care.practice_patient):
			offer(g)
	credit_growth()
	offering = false
	hurting = null
	for g: Guest in everybody:
		var hp: float = g.fight.player.health
		if g.last_health>0 and hp<=0:
			sharing.fallen(g.who)
			g.dirty = true
		elif g.last_health<=0 and hp>0:
			sharing.risen(g.who,false)
			up_again(g)
		g.last_health = hp
	if tick%60==0:
		sharing.advance(1.0)
	elif sharing.pending:
		sharing.advance(0.0)
	if lucids.out:
		lucids.keep_apart()
	# Four times a second each, but not all on the same tick: writing a
	# hundred files at once held up everybody's next step.
	var turn := tick%15
	for g: Guest in everybody:
		turn = (turn+1)%15
		if g.dirty or turn==0 or g.fights and g.fight.player.cooldown==g.fight.player.interval:
			checkpoint(g)

# Whoever lies in the dark among the stones may be taken (dragged.gd). A body is moved
# only here and by the lagoon.
func drag(everybody: Array):
	var now: float = habitat.roster.clock
	var standing := []
	for g: Guest in everybody:
		if g.fight.player.health>0:
			if g.fight.hold:
				Dragged.over(g.fight)
		elif g.peer and g.fight.motion.storey==0:
			if not habitat.roster.sight.night and g.fight.hold==null:
				continue
			if standing.is_empty():
				standing = all_seen(everybody).filter(func(o): return o.up).map(func(o): return o.fight.motion.point)
			var m = g.fight.motion
			var lies: Vector2 = Dragged.advance(g.fight,m.point,standing,DT)
			if lies!=m.point:
				m.point = lies
				g.dirty = true
				# They have been there now, and their light has to be able to come back to them.
				g.book.walks.tread(lies)
				furrows.press(g.who,lies,now)
			if g.fight.cries:
				pass_on(g.fight)
	if furrows.lines and tick%60==0:
		furrows.tidy(now)

# Whose torch burns where, and who looks which way (shun.gd). Only for those out there.
func look_about(everybody: Array):
	var rows := []
	for g: Guest in everybody:
		if g.up and not g.unseen and g.fight.motion.storey==0:
			var f = g.fight
			rows.append([g.at,f.player.facing,g.book.torch_gives(),f.care.shines(g.book),f.motion.rain(),Encounter.Shun.blue(Moonlight.shown(g.book)) if not Moonlight.idle(g.book) else 0.0])
	habitat.roster.sight.look(clock.hour,clock.moonlight(clock.hour,clock.moon),habitat.roster.clock,rows)
	sunfire.shine(habitat.roster.sight)

# Each traveller fights with the creatures near them, in roster order.
func pair(everybody: Array,eyes: Array,awake: Array[Encounter.Creature]):
	if melee:
		var places := PackedInt32Array()
		var buried := PackedInt32Array()
		for s in awake:
			places.append(s.place)
			if s.pose and Encounter.Wild.out_of_reach(s):
				buried.append(s.place)
		for i in melee.pair(places,buried,PackedVector2Array(eyes),TOUCH):
			if not everybody[i].unseen:
				everybody[i].fights = true
		return
	for g: Guest in beset:
		g.beset.clear()
	beset.clear()
	for s in awake:
		for g: Guest in hands.at(s.point):
			# Beyond it nothing can touch the other this tick.
			if g.at.distance_squared_to(s.point)>TOUCH*TOUCH:
				continue
			if g.beset.is_empty():
				beset.append(g)
				g.fights = true
			g.beset.append(s)

# The native part, on a server that has it (server/melee.gd). It does the sums above and
# some of encounter.gd's, and comes to the same.
var melee: RefCounted
func rely_on(part: RefCounted):
	melee = part
	habitat.rely_on(part)

func at_hand(n: int,g: Guest) -> Array:
	return Array(melee.biters(n,g.fight.motion.point)).map(func(i): return habitat.actors[i])

# What people are doing with their hands (making/hands.gd).
var making
func make():
	if making.works.is_empty():
		return
	# Far from every work it is enough to be known four times a second.
	for g: Guest in people.values():
		if not g.hand or tick%15==0 or making.people.get(g.who)!=g.hand:
			making.know(g.who,g.fight,g.book,g.direction,g.active,g.peer!=0,g.delay)
			g.hand = making.people[g.who]
			g.hand.close = making.close_to(g.at)
			g.hand_at = g.at
		elif g.hand.close or g.at.distance_squared_to(g.hand_at)>9:
			g.show_hand()
	making.step(DT,{"hour":clock.hour,"moon":clock.moon,"tide":Tides.tide_at(clock.hour)})
	for g in people.values():
		if making.owed(g.who):
			paid(g)

# As Guest.threatened, from the few creatures that are after anybody.
var alarmed: Array[Encounter.Creature] = []
func hunted(who: String) -> bool:
	var m = people[who].fight.motion
	return m.storey==0 and alarmed.any(func(s): return s.alert and s.health>0 and s.point.distance_to(m.point)<8)

# Lines, goods and gossip from a work to the traveller who earned them.
func paid(g: Guest):
	for said in making.gossip(g.who):
		remember(said[0],said[1])
	if making.settle_up(g.who,func(items):
			serial += 1
			drops[serial] = {"point":g.fight.motion.point,"items":items,"until":tick+PILE_TICKS,"who":g.who}):
		g.changed = true
		g.dirty = true

# The way over the lagoon (lagoon.gd): only the hour and the moon count, the same for everybody.
# On a night without, somebody's own moonlight will do, for them and whoever keeps
# close. Nobody is asked about that but those who have one lit.
var lagoon
var alight := []             # guests with a light of their own, as of the last step
func tide():
	var map = habitat.motion.map
	if tick%LOOK_ROUND==0:
		lagoon.look(map,clock.hour,clock.moon)
		if map.bearers and not lagoon.open and Lagoon.moonless(clock.hour,clock.moon):
			for g in people.values():
				if g.fight.motion.shone_on(g.fight.motion.point)>0 and Lagoon.on_rocks(g.fight.motion):
					g.book.led = Moonlight.night_of(clock.day)

# Where they are now, before anybody takes another step: what everybody has been
# told, so that their own games foresee the same (prediction.gd shine).
func lead():
	if alight.is_empty() and habitat.motion.map.bearers.is_empty():
		return
	var there := []
	for g in alight:
		var m = g.fight.motion
		if m.lit>0 and m.storey==0 and g.peer and m.point.distance_squared_to(lagoon.centre)<Lagoon.NEAR*Lagoon.NEAR:
			there.append([m.point,m.lit])
	habitat.motion.map.bearers = there
	alight.clear()

# The glass on the lighthouse (0.62, sunglass.gd): who is up at it, who has a
# coal below, and the hour and the cloud over it. Only living, connected
# travellers turn anything or light anything.
var glass
const TOWER := 7.0
func shine():
	if not glass.present():
		return
	var near := []
	for g: Guest in hands.at(glass.centre) if gathered==tick else people.values():
		var f = g.fight
		if g.peer and f.player.health>0 and f.motion.point.distance_squared_to(glass.centre)<TOWER*TOWER:
			near.append([g.who,f.motion.point,f.motion.storey,Sunglass.brings(g.book)])
	for event in glass.advance(DT,clock.hour,Sunglass.hidden(weather,glass.centre),near):
		if event[0]=="call":
			var lines: Array = Coal.DATA.keeper.calls[event[1]]
			folk.said.append([Coal.DATA.keeper.resident,lines[folk.rng.randi()%lines.size()]])
			continue
		var g: Guest = people.get(event[1])
		if not g:
			continue
		if event[0] in ["lit","lamp","torch"]:
			if event[0]=="lit":
				Coal.light(g.book)
			elif event[0]=="torch":
				Sunfire.light(g.book)
			else:
				Coal.rekindle(g.book,"lamp")
			g.changed = true
			checkpoint(g)
		else:
			g.fight.log_event(Coal.DATA[event[0]])
		g.dirty = true

# The pool on the hill (moonpool.gd). Twice a second it is asked who has come
# near. As long as nobody has, that is all there is to do.
const LOOK_ROUND := 30
var pool
var bathers: Array = []
func steep():
	if tick%LOOK_ROUND==0:
		bathers = people.keys().filter(func(who): return pool.within(people[who].fight.motion.point,Moonlight.POOL.near))
	if bathers.is_empty() and not pool.busy():
		return
	var near := []
	for who in bathers:
		var g: Guest = people.get(who)
		if g and g.fight.motion.storey==0:
			var may: bool = g.peer!=0 and g.fight.player.health>0 and Moonlight.due(g.book)
			near.append([who,g.fight.motion.point,may,Moonlight.warm(g.book),Moonlight.empty_handed(g.book)])
	for who in pool.advance(DT,Moonlight.moonlit_night(clock.hour,clock.moon),near):
		var g: Guest = people[who]
		Moonlight.give(g.book,clock.day)
		g.changed = true
		g.dirty = true
		checkpoint(g)

# Whether a place is lit by moonlight, for whatever only shows in it.
func moonlit(p: Vector2,storey:=0) -> bool:
	var bearers := []
	for g in people.values():
		if (g.book.moon.left>0 or g.book.moon.on) and g.fight.motion.map.connected(p,storey,g.fight.motion.point,g.fight.motion.storey):
			bearers.append([g.fight.motion.point,Moonlight.shown(g.book)])
	return Moonlight.falls_on(p,bearers)

# One Healer lights another's ember from their own (0.62, coal.gd).
func kindle():
	for g in people.values():
		if not g.book.dark or not Coal.dark(g.book):
			continue
		var from: Guest = null
		if g.peer and g.fight.player.health>0:
			for other: Guest in hands.at(g.fight.motion.point) if gathered==tick else people.values():
				if other!=g and other.peer and other.fight.motion.shares_space(g.fight.motion) and Coal.holds_to(other.book,other.active,other.direction,other.fight.motion.point,g.fight.motion.point):
					from = other
		g.kindled = g.kindled+DT if from else maxf(0.0,g.kindled-DT)
		if g.kindled>=Coal.TAKES:
			g.kindled = 0.0
			Coal.rekindle(g.book,"given")
			from.fight.log_event(Coal.DATA.again.gave)
			from.dirty = true
			g.changed = true
			g.dirty = true
			checkpoint(g)

# 0.40: how deep the Healers near each fallen traveller could raise them
# together, and the band the fallen (and those near) are shown.
const HELP_NEAR := 24.0
func helpers():
	if coach.fight and coach.lies():
		coach.fight.player.help = Care.combined(hands_near(coach.fight))
	for bed in ailing.bodies():
		bed.fight.player.help = Care.combined(hands_near(bed.fight))
	for g in people.values():
		var p = g.fight.player
		if p.health>0:
			if p.fall or p.help:
				p.help = 0.0
				p.fall = 0
			continue
		p.help = Care.combined(hands_near(g.fight))
		var band: int = Care.band(p)
		# Far from their body they learn nothing of who has come to it.
		if band!=p.fall and g.peer and not g.light:
			g.fight.log_event(Care.RAISING.wait if band==1 else Care.RAISING.alone)
		p.fall = band

# Everybody a Healer's hand could concern from here, and some who are too far.
# All there are, where no step has just been made (tests).
func round_about(p: Vector2) -> Array:
	return heeded.at(p) if gathered==tick else people.values()

# How deep each Healer near somebody who lies there could reach.
func hands_near(fight) -> Array:
	var reaches := []
	for other: Guest in round_about(fight.motion.point):
		if other.fight!=fight and (other.peer or other.dream and fight!=coach.fight) and other.fight.motion.point.distance_to(fight.motion.point)<=HELP_NEAR and other.fight.care.equipped(other.book) and fight.motion.shares_space(other.fight.motion):
			reaches.append(other.fight.player.raise_depth)
	return reaches

# Everybody who is not whole, in their order. Most of the time nobody.
var wounded: Array[Guest] = []
func look_for_wounds(everybody: Array):
	wounded.clear()
	for g: Guest in everybody:
		var p = g.fight.player
		if p.health<p.vitality:
			wounded.append(g)

func offer(g: Guest):
	var f = g.fight
	var patients := []
	var close: Array[Guest] = []
	# Nobody else needs a hand, and nobody who doesn't press gives one (care.gd contact).
	if g.active and g.direction.length()>=.18:
		if gathered!=tick:
			for other: Guest in people.values():
				if other!=g and (other.peer or other.dream) and other.fight.player.health<other.fight.player.vitality:
					close.append(other)
		elif wounded:
			# Whoever is further off than a hand reaches, and what it gives spreads from
			# there, has no part in it.
			var here: Vector2 = f.motion.point
			var far: float = Care.REACH+f.player.reach+f.player.circle_radius+TOUCH
			var all: Array = hands.at(here)
			for other: Guest in wounded if wounded.size()<all.size() else all:
				if other!=g and (other.peer or other.dream) and other.at.distance_squared_to(here)<far*far and other.fight.player.health<other.fight.player.vitality:
					close.append(other)
		for other: Guest in close:
			patients.append(other.fight)
	# Barrow asks for real hands.
	if coach.fight and not g.dream:
		patients.append(coach.fight)
	# And so does whoever lies in the fields, of one Healer each day (ailing.gd).
	if ailing.beds and not g.dream and g.active and f.care.equipped(g.book):
		if not Ailing.learned(g.book,today()):
			for bed in ailing.bodies():
				patients.append(bed.fight)
		elif ailing.enough(g.book,f.motion.point,g.direction.normalized(),today()):
			g.changed = true
	if f.care.practice_patient:
		patients.append(f.care.practice_patient)
	var patient = f.care.press(g.book,g.direction,g.active,patients,DT)
	if not patient:
		return
	# A hand that gives is itself the poorer for it, for whoever comes after.
	if g not in wounded:
		wounded.append(g)
		wounded.sort_custom(func(a,b): return a.number<b.number)
	# Continuous transfers use the ordinary quarter-second checkpoint.
	# Save both sides of a raise immediately.
	var raised: bool = f.care.raised
	g.dirty = g.dirty or raised
	for bed in ailing.bodies():
		if bed.fight==patient:
			if raised:
				brought_back(bed,f.care.lifted)
			return
	for other in close+([coach] if coach.fight else []):
		if other.fight==patient:
			other.dirty = other.dirty or raised
			if raised:
				if not g.dream and (other==coach or not other.dream):
					remember("raised",{"who":Coach.NAME if other==coach else other.who,"helper":g.who})
				var lifters := people.values().filter(func(h): return h.peer and h.fight.get_instance_id() in f.care.lifted)
				for h in lifters:
					draw.note(h.who,other.fight.motion.point)
				credit_raise(lifters,other)
				if other==coach:
					for h in lifters:
						coach.teach(h.who,h.book)
						h.changed = true
						h.dirty = true
			credit_aid(g,other,f.care.last_amount)
		else:
			var amount: float = f.care.shared_care.get(other.fight.get_instance_id(),0.0)
			if amount>0:
				credit_aid(g,other,amount)

# Roused creatures with a wound to answer for. While hands are laid on, once a
# tick for all of them: nothing bites meanwhile.
var offering := false
var hurting = null
func biters() -> Array:
	if hurting!=null:
		return hurting
	var out := []
	for s: Encounter.Creature in habitat.roster.list:
		if s.alert and s.health>0 and s.bites:
			out.append(s)
	if offering:
		hurting = out
	return out

# Spend each point restored once. Close a substantial wound after eight
# effective Health, crediting each helper who supplied at least half.
func credit_aid(helper: Guest,patient,amount: float):
	if amount>0:
		draw.note(helper.who,patient.fight.motion.point)
	var note: Array = helper.mended.get(patient.who,[tick,0.0])
	if tick-note[0]>HELPING.lately*60:
		note[1] = 0.0
	helper.mended[patient.who] = [tick,note[1]+amount]
	var full: bool = patient.fight.player.health>=patient.fight.player.vitality
	for s in biters():
		var wound = s.bites.get(patient.who)
		if not wound or tick-wound.tick>600:
			continue
		var total := 0.0
		for hp in wound.aid.values():
			total += hp
		var given := minf(amount,Care.MIN_SUPPORT-total)
		if given>0:
			wound.aid[helper.who] = wound.aid.get(helper.who,0.0)+given
			amount -= given
			total += given
		if total+1e-9>=Care.MIN_SUPPORT:
			for who in wound.aid:
				if wound.aid[who]+1e-9>=Care.MIN_SUPPORT*.5:
					s.contributors[who] = tick
			s.bites.erase(patient.who)
		elif full:
			s.bites.erase(patient.who)
		if amount<=0 and not full:
			break
	if patient.sores:
		credit_sores(patient,helper,amount,full)

# Somebody goes on mending from a healer's hand that has let go (loan.gd grow). It
# teaches that healer as if they had held on, told in quarters of a second.
var growth := {}             # who -> {the healer's fight: Health}
func grew(soul_):
	var more := Loan.grow(soul_.fight,DT)
	if more:
		var by: Dictionary = growth.get_or_add(soul_.who,{})
		by[more[0]] = by.get(more[0],0.0)+more[1]

func credit_growth():
	if growth.is_empty() or tick%15!=0:
		return
	var healers := {}
	for g: Guest in people.values():
		healers[g.fight.get_instance_id()] = g
	for who in growth:
		var patient = soul(who)
		for id in growth[who]:
			if patient and healers.has(id):
				credit_aid(healers[id],patient,growth[who][id])
	growth.clear()

func fresh_sore(sore: Dictionary) -> bool:
	return tick-sore.tick<=MENDING.within*60

# Mending after the fight teaches too. Near home the creature has
# often fallen before a new Healer has closed one wound. It pays a part of its
# lesson, less than mending in the fight would, so nobody gains by leaving a
# friend hurt. The rest is as in a fight and as with a raise: eight Health
# close a wound, each point counts once, and a creature never pays anybody
# more than one lesson in all, whether for blows, mending or raising.
func credit_sores(patient,helper: Guest,amount: float,full: bool):
	var learned := {}
	for sore in patient.sores.duplicate():
		if not fresh_sore(sore):
			patient.sores.erase(sore)
			continue
		var total := 0.0
		for hp in sore.aid.values():
			total += hp
		var given := minf(amount,Care.MIN_SUPPORT-total)
		if given>0:
			sore.aid[helper.who] = sore.aid.get(helper.who,0.0)+given
			amount -= given
			total += given
		var closed: bool = total+1e-9>=Care.MIN_SUPPORT
		if closed or full:
			patient.sores.erase(sore)
		if not closed:
			if amount<=0 and not full:
				break
			continue
		for who in sore.aid:
			if sore.aid[who]+1e-9<Care.MIN_SUPPORT*.5 or not people.has(who) or not people[who].peer:
				continue
			var g: Guest = people[who]
			var part: float = g.book.grasp_of(sore.kind)*MENDING.after
			var more: float = part-sore.had.get(who,0.0)
			if more<=0:
				continue
			sore.had[who] = part
			var gain := roundi(g.book.gain_for(sore.kind)*sore.taught*more)
			if g.book.absorb(sharing.divert(who,sore.kind,gain))>0:
				learned[who] = g
			g.changed = true
			g.dirty = true
	for g in learned.values():
		g.fight.log_event(MENDING.learned)

# What is the same for everybody told of this moment, worked out once however
# many look. The server makes one for each round of sending and lets it
# go before the next step.
class Look:
	var beasts := {}         # square -> places of the creatures who are up
	var people := Vicinity.new(INTEREST)
	var piles := Vicinity.new(INTEREST)
	var rows := {}           # who -> how others see them
	var folk := {}           # and the same of each resident
	var glow := 0.0
	# Already as it is sent (protocol.gd encode_snapshot).
	var packed := {"rows":{},"beasts":{},"folk":{}}

func look() -> Look:
	var out := Look.new()
	for i in habitat.roster.up:
		var square := Vector2i((habitat.actors[i].point/INTEREST).floor())
		if out.beasts.has(square):
			out.beasts[square].append(i)
		else:
			out.beasts[square] = [i]
	for who in people:
		out.people.add(people[who].fight.motion.point,who)
	for n in drops:
		out.piles.add(drops[n].point,n)
	out.glow = sella_glow()
	return out

func sella_glow() -> float:
	var glow := 0.0
	for g: Guest in people.values():
		if g.peer and g.fight.care.practice_patient:
			glow = maxf(glow,g.fight.care.practice_patient.player.mending)
	return glow

# The creatures within INTEREST of a place, asleep or not.
func beasts_about(p: Vector2,once: Look) -> Array:
	if not once:
		return habitat.about(p,INTEREST)
	var out: Array = habitat.abed(p,INTEREST)
	var middle := Vector2i((p/INTEREST).floor())
	for x in range(middle.x-1,middle.x+2):
		for y in range(middle.y-1,middle.y+2):
			for i in once.beasts.get(Vector2i(x,y),Vicinity.NOBODY):
				if habitat.actors[i].point.distance_to(p)<=INTEREST:
					out.append(i)
	return out

# Who or what may be within INTEREST of any of these places, each once.
static func gathered_at(list: Vicinity,places: Array) -> Array:
	var out: Array = list.at(places[0])
	for k in range(1,places.size()):
		var more := list.at(places[k]).filter(func(x): return x not in out)
		if more:
			out = out+more
	return out

# Where a creature stands in the roster, which it mostly knows itself. To look
# for it among five thousand, for everybody and every time, took longer than
# all the rest of what is said about a traveller.
func place_of(s: Encounter.Creature) -> int:
	if not s:
		return -1
	return s.place if s.place>=0 and s.place<habitat.actors.size() and habitat.actors[s.place]==s else habitat.actors.find(s)

# Everything about a traveller, as they are told it themselves.
func row_of(who: String) -> Array:
	var g: Guest = people[who]
	var f = g.fight
	var p = f.player
	return [f.motion.point,f.motion.velocity,p.facing,p.health,p.balance,
		p.cooldown,p.swing_direction,p.flash,p.exhausted,g.book.worn.Mantle,
		g.book.worn.Head,g.simulated,place_of(f.engaged),g.tending,p.spirit,g.book.profession,g.book.stone,p.vitality,f.care.self_active,p.fall,p.mending,g.book.worn.Shirt,g.book.worn.Pants,g.book.worn.Boots,g.book.hood,g.book.body,f.motion.storey,g.book.worn.Left,g.book.worn.Right,
		f.archery.bow,f.archery.shown() if f.archery.bow else -1.0,f.archery.arrows,[],Wardrobe.Weapons.place(g.book.blade),g.book.shown_guise(),Coal.dark(g.book),Moonlight.shown(g.book,pool.climbed(who)),
		# Giving their own Health, 2 if it is to whoever sees this, and how
		# many heartbeats that has taken, so that both hear the same (0.68).
		1 if p.giving>0 else 0,p.beats if p.giving>0 else 0,g.book.earth.mud>0,p.ember,
		# Whether they show the clothes they wear, whether what hangs at their hip
		# is away, and their gloves.
		g.book.geared and g.book.body not in Wardrobe.VEILED,g.book.sheathed,g.book.worn.get("Gloves",""),
		# What a torch in their hand gives.
		g.book.torch_told(),Loan.shown(g.book),
		# And what is in both their hands in place of a weapon, but for a bow.
		Tools.place(p.tool),
		# How they feel, which they have shown themselves.
		[]]

# And as anybody else is told it.
func row_seen(who: String) -> Array:
	var g: Guest = people[who]
	var f = g.fight
	var p = f.player
	var row := row_of(who)
	# Only whether there is an arrow on the string, and their last
	# shot, which their own client has shown them already.
	row[31] = mini(1,f.archery.arrows)
	# A Traveller's coal is out in the lighthouse, for all to see.
	if Coal.carried(g.book) and glass.present() and f.motion.storey==0 and f.motion.point.distance_to(glass.centre)<Sunglass.HALL:
		row[16] = true
		row[40] = 1.0     # not an ember that burns low (companion.gd holds_coal)
	var shot: Dictionary = f.archery.latest
	if shot:
		row[32] = [shot.number&255,shot.from,shot.way,shot.far]
	# Others are seen in shares of their bars, never their maxima,
	# which follow from their training (0.40, tests/wire.gd).
	row[3] = 100.0*p.health/p.vitality
	row[4] = 100.0*p.balance/p.capacity
	row[14] = 100.0*p.spirit/p.spirit_max
	row[17] = 100.0
	row[47] = g.mood.told()
	return row

# Without a viewer, everything is included for in-process fixtures. With one,
# only nearby travelers, creatures and bundles are sent. frame[5] marks which
# roster creatures are present. With a Look (the server's own sends), frame[2]
# and frame[5] stay empty: frame[11] says who is there, and the creatures are
# packed straight from the roster.
func snapshot(viewer: Guest = null,once: Look = null) -> Array:
	var width: int = Encounter.Creature.WIDTH
	var beasts := PackedFloat32Array()
	var present := PackedByteArray()
	if not once:
		beasts.resize(habitat.actors.size()*width)
		present.resize(habitat.actors.size())
	var centre: Vector2 = viewer.eye() if viewer else Vector2.ZERO
	var reach := INTEREST*INTEREST
	# By a doorway of the hive also what is on its other side, which can be
	# seen from here (world/doorway.gd).
	var beyond: Array = viewer.fight.motion.map.beyond_seams(centre,DOORWAY) if viewer else []
	var shown := []
	if viewer and viewer.light:
		pass                     # no beast is warm enough to show in the mist
	elif viewer:
		# Whoever is about to be seen has to be settled first.
		for place: Vector2 in [centre]+beyond:
			for i in beasts_about(place,once):
				var s = habitat.actors[i]
				if s.bedded and (not s.settled or s.unplaced):
					habitat.settle(s)
				if s.point.distance_squared_to(place)<=reach and (not Encounter.Shun.is_one(s) or Encounter.Shun.shown(s,centre,habitat.roster.sight)):
					shown.append(i)
	else:
		shown = range(habitat.actors.size())
	if not once:
		for i in shown:
			habitat.actors[i].pack_into(beasts,i*width)
			present[i] = 1
	var players := {}
	var rows: Dictionary = once.rows if once else {}
	for who in gathered_at(once.people,[centre]+beyond) if once else people.keys():
		if not viewer or people[who]==viewer:
			players[who] = row_of(who)
			continue
		if hidden.has(who):
			continue
		var row = rows.get(who)
		if row==null:
			var there: Vector2 = people[who].fight.motion.point
			if there.distance_squared_to(centre)>reach and not near_any(there,beyond):
				continue
			row = row_seen(who)
			rows[who] = row
		elif centre.distance_squared_to(row[0])>reach and not near_any(row[0],beyond):
			continue
		if row[37] and people[who].fight.player.given_to==viewer.fight.get_instance_id():
			row = row.duplicate()
			row[37] = 2
		players[who] = row
	# Somebody who is a light sees from there, and is told where they lie.
	if viewer and people.has(viewer.who) and not players.has(viewer.who):
		players[viewer.who] = row_of(viewer.who)
	var extras := extras(viewer,once.piles if once else null,true)
	var residents := []
	for id in Residents.near(centre,sqrt(reach)) if viewer else Residents.PEOPLE.keys():
		var row = once.folk.get(id) if once else null
		if row==null:
			var r: Dictionary = Residents.PEOPLE[id]
			row = [id,r.place,r.heading,r.walking,r.solid,r.get("seated",false),r.get("fallen",false),r.get("hurt",false),r.get("mending",false)]
			if once:
				once.folk[id] = row
		residents.append(row)
	var frame := [tick,players,beasts,extras[0],once.glow if once else sella_glow(),present,lagoon.open,clock.hour,residents,clock.moon,extras[1],shown,extras[2],extras[3]]
	if viewer and viewer.light:
		return Wisp.veil(self,viewer,frame)
	frame.append({"lights":extras[4]} if adrift or strays.out or beckon and beckon.out() else {})
	if extras[5]>0:
		frame[14].hearth = extras[5]
	return frame

# What else there is to see from somewhere: piles, finds among them, the glass on
# the lighthouse, the eggs in the pool, and the lights that people are. Nothing
# at all when there is none of it, unless always. about: the piles by squares.
func extras(viewer: Guest,about: Vicinity = null,always:=false) -> Array:
	var centre: Vector2 = viewer.eye() if viewer else Vector2.ZERO
	var beyond: Array = viewer.fight.motion.map.beyond_seams(centre,DOORWAY) if viewer and drops else []
	var reach := INTEREST*INTEREST
	var piles := {}
	var heaps: Array = (gathered_at(about,[centre]+beyond) if about else drops.keys()).filter(func(n): return not viewer or drops[n].point.distance_squared_to(centre)<=reach or near_any(drops[n].point,beyond))
	if heaps.size()>PILES_SEEN:
		heaps.sort_custom(func(a,b): return drops[a].point.distance_squared_to(centre)<drops[b].point.distance_squared_to(centre))
		heaps.resize(PILES_SEEN)
	var finds := {}
	for n in heaps:
		piles[n] = drops[n].point
		if drops[n].has("draw"):
			finds[n] = draw.shown(drops[n],viewer)
	var shines: Array = glass.state() if glass.present() and (not viewer or glass.centre.distance_squared_to(centre)<Sunglass.SEEN*Sunglass.SEEN) and glass.busy() else []
	var eggs: float = pool.eggs if pool.eggs>0 and (not viewer or pool.within(centre,INTEREST)) else 0.0
	var lights: Array = Wisp.about(self,viewer,centre,reach_of(viewer)) if adrift else []
	if strays.out:
		lights += strays.about(centre,reach_of(viewer))
	if beckon and beckon.out():
		lights += beckon.about(viewer.who if viewer else "",centre,reach_of(viewer))
	var hearth: float = sunfire.high if sunfire.high>0 and (not viewer or Sunfire.hearth().distance_squared_to(centre)<Sunfire.SEEN*Sunfire.SEEN) else 0.0
	# The same byte tells of the fire at the Open Camp and of what lies in Mudpool.
	if viewer and hearth<=0:
		hearth = upper.told(centre)
	if not always and piles.is_empty() and shines.is_empty() and eggs<=0 and lights.is_empty() and hearth<=0:
		return []
	return [piles,finds,shines,eggs,lights,hearth]

# One round of telling everybody what is about (picture.gd), made once for all.
var folk_told := {}          # residents, by number: their row and for how many rounds it has stood
func board() -> Picture.Board:
	return Picture.board(self)

# What one of them is told: datagrams, unreliable. The looks they need for it are
# to be sent first, reliably. The host leaves this to the doors (server/door.gd).
func picture(g: Guest,round_: Picture.Board) -> Array[PackedByteArray]:
	return Picture.compose(Picture.letter(self,g,round_),round_,_kept(round_))

var _kept_for: Picture.Board
var _kept_squares := {}
func _kept(round_: Picture.Board) -> Dictionary:
	if _kept_for!=round_:
		_kept_for = round_
		_kept_squares = {}
	return _kept_squares

func introductions(g: Guest) -> Array[PackedByteArray]:
	if g.reader.strangers.is_empty():
		return []
	var out := Picture.looks(g.reader.strangers)
	g.reader.strangers = []
	return out

static func reach_of(viewer: Guest) -> float:
	return INTEREST if viewer else INF

static func near_any(p: Vector2,places: Array) -> bool:
	for there: Vector2 in places:
		if p.distance_squared_to(there)<=INTEREST*INTEREST:
			return true
	return false

func neighbors(guest,reserve:=false) -> Array:
	var points := []
	for g in people.values():
		if g!=guest and not g.unseen:
			if guest.fight.motion.shares_space(g.fight.motion):
				points.append(g.fight.motion.point)
			# A provisional step into a creature can still be pushed back
			# during contact. Don't let a following ally claim that space.
			if reserve and g.moved_tick==tick and guest.fight.motion.map.connected(guest.fight.motion.point,guest.fight.motion.storey,g.step_origin,g.step_level):
				points.append(g.step_origin)
	return points

# As neighbors, but only those near enough to be walked into: all that a step
# needs to know. Nobody gets further than ELBOW from their square in a tick.
func bodies(guest: Guest,reserve:=false) -> Array:
	var points := []
	if guest.unseen:
		return points            # and they walk through everybody (prediction.gd accept)
	var m = guest.fight.motion
	var here: Vector2 = m.point
	for g: Guest in elbows.at(here):
		# People walk through lucids, or one could be left in a doorway for good. But a
		# hand that mends has to lean on somebody (prediction.gd accept).
		if g==guest or g.dream and guest.peer and not (g.fight.player.health<g.fight.player.vitality and guest.fight.care.equipped(guest.book)):
			continue
		var there = g.fight.motion
		if here.distance_squared_to(there.point)<1.0 and m.shares_space(there):
			points.append(there.point)
		if reserve and g.moved_tick==tick and here.distance_squared_to(g.step_origin)<1.0 and m.map.connected(here,m.storey,g.step_origin,g.step_level):
			points.append(g.step_origin)
	return points

func make_room(m,guest):
	var points := neighbors(guest)
	if not points.any(func(p): return p.distance_to(m.point)<m.BODY):
		return
	for ring in range(1,12):
		for i in 24:
			var spot: Vector2 = m.point+Vector2.from_angle(i*TAU/24)*ring*.82
			if not points.any(func(p): return p.distance_to(spot)<m.BODY) and m.clear_spot(spot) and m.hold_gates(m.point,spot)==spot:
				m.point = spot
				return

# To a place on the list of landmarks at once, where the server allows it (teleports).
# A client only says which one, as "group:stop". Those with a canoe are for solo play.
const GOES_EVERY := 180       # ticks: new land is made ready each time
static func landmark(id: String) -> Array:
	var at := id.split(":")
	if id.length()>7 or at.size()!=2 or not at[0].is_valid_int() or not at[1].is_valid_int():
		return []
	var groups: Array = Content.data("landmarks").get("groups",[])
	var group := int(at[0])
	var n := int(at[1])
	if group<0 or group>=groups.size() or n<0 or n>=groups[group].stops.size() or groups[group].stops[n][2]:
		return []
	return groups[group].stops[n]

func go_at_once(g: Guest,stop: Array):
	put_at(g,stop[1])
	g.fight.log_event("Landmark · "+stop[0])

# Somewhere else at once, standing still and at nothing, with whoever walks with them.
func put_at(g: Guest,at: Vector2,storey:=0,iced:=false):
	g.went = tick
	carry(g,at,storey,iced)
	make_room(g.fight.motion,g)
	for l in lucids.with(g.who):
		lucids.appear(l,g)

# The same without them, and to that very spot, whoever stands on it.
func carry(g: Guest,at: Vector2,storey:=0,iced:=false):
	var m = g.fight.motion
	interrupt(g)
	making.stop(g.who,"left")
	g.tending = false
	g.speaker = ""
	g.book.reviewing = ""
	g.fight.engaged = null
	wake_around(at)
	m.point = m.resume(at,storey,iced)

func pull(g: Guest):
	var m = g.fight.motion
	var best := 1.32
	var partner: Guest
	for other in people.values():
		var d: float = m.point.distance_to(other.fight.motion.point)
		if other!=g and not other.unseen and other.fight.motion.storey==m.storey and d<best:
			partner = other
			best = d
	if not partner or tick-maxi(g.pulled,partner.pulled)<120:
		g.fight.log_event("Stand close, then try again.")
		return
	var dest = partner.fight.motion
	# Neither of them is handed over a barred gate.
	if m.hold_gates(m.point,dest.point)!=dest.point or dest.hold_gates(dest.point,m.point)!=m.point:
		return
	for i in range(1,16):
		var spot: Vector2 = m.point.lerp(dest.point,i/16.0)
		if not m.clear_spot(spot):
			return
		for other in people.values():
			if other!=g and other!=partner and not other.unseen and m.shares_space(other.fight.motion) and spot.distance_to(other.fight.motion.point)<m.BODY:
				return
	var old: Vector2 = m.point
	m.point = dest.point
	dest.point = old
	# Each keeps the way they had on them, so one who came running up behind
	# runs on in front, and the other walks or stands as they did (0.59.1).
	for guest in [g,partner]:
		guest.free_hands()
		untended(guest)
		guest.pulled = tick
		guest.fight.log_event("You swap places.")
		checkpoint(guest)
