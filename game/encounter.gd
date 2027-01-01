extends RefCounted

# Times are seconds. Balance is spent once per commitment, including misses.
const Motion = preload("res://motion.gd")
const Player = preload("res://player.gd")
signal defeated(kind: Dictionary, position: Vector2)

const Content = preload("res://content.gd")
const Training = preload("res://training.gd")
const Weapons = preload("res://weapons.gd")
const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Scent = preload("res://world/scent.gd")
const Wild = preload("res://wild.gd")
const Pose = preload("res://pose.gd")
const Temper = preload("res://temper.gd")
const Country = preload("res://country.gd")
const Shun = preload("res://shun.gd")
const Tales = preload("res://tall_tales.gd")
const Loan = preload("res://loan.gd")
# Creature kinds live in data/creatures.json, names in data/names.json, dens
# on the workshop tiles (den markers). A kind is numbers plus a habit; every
# habit is implemented below and nothing here names a particular kind.
static var KINDS: Dictionary = Content.data("creatures").get("kinds",{})
# What the log says when a creature falls, by how much it taught.
static var KILL_LINES: Dictionary = Content.data("creatures").get("kill_lines",{})
# Every variant of every kind by its id (rat, bristleback, ...).
static var FORMS: Dictionary = forms_by_id()
const CONTACT := 1.25
const NORTH := Vector2(0,1)
# A chase leaves a crumb this often, so a creature can walk back the way it
# came (over a bridge or a ford) when the straight way home is blocked.
const CRUMB := 1.5
const CRUMBS := 160
# A calm creature farther than this from every traveller sleeps: it keeps
# its place and its respawn clock runs, but it costs nothing to keep. It
# lies beyond what any client is sent (world.gd INTEREST, 50 m), so nobody
# sees one stand still. The same rule on the server and in solo play.
const SLEEP := 60.0
# After so many seconds with nobody near, a den may be somewhere else (country.gd).
const MOVES_ON := 150.0
# Whom a creature can bump into is looked up this often, and this far round it.
const JOSTLE := .75
const ELBOWS := 14.0

# What a den of the swarm habit does as one (0.49). Most of the time nothing.
# Then, after a wait nobody can count on, it grows restless: a few seconds in
# which anyone near is told the walls are humming. Then all of it pours out
# along the tunnels to somewhere it has not chosen before, noticing travellers
# from much further off than it does at rest, and goes home. Holds no
# creatures, only what they share, so nothing keeps anything else alive.
enum {CALM,RESTLESS,SURGE}
const HUM := 3.5            # seconds of warning
const HEARD := 34.0         # metres along the tunnels it is heard

class Nest:
	var id := 0
	var every := 0.0        # average wait in seconds, 0 for never
	var lasts := 0.0
	var reach := 0.0
	var phase := CALM
	var left := 0.0
	var turn := 0
	var goal := Vector2.ZERO
	# The den-mate whose steps count its time, so it passes once a tick
	# however many are awake. Another takes over if that one falls.
	var leader := 0
	var idle := 0

	# Its own dice: the same rolls on every machine, and none taken from the
	# spawn or combat dice.
	func roll(salt: int) -> float:
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%d:%d:%d" % [id,turn,salt]).hash()
		return dice.randf()

	func wait() -> float:
		return every*(.35+1.3*roll(1))
# Who is up and who is asleep (0.48). The region holds thousands of
# creatures; only those near a traveller are looked at each tick. The rest
# lie in beds, by 60 m square. One roster is shared by every encounter in a
# world. It holds places in the roster, never the encounter, so nothing here
# keeps an encounter alive.
class Roster:
	var beds := {}            # square -> places of those asleep in it
	var up := {}              # places of those who are not
	var list: Array[Creature] = []   # the same creatures, in roster order
	var stirred := []         # places of sleepers somebody has touched
	var places := {}          # creature id -> place
	# Whether this world is lived in (populate): its dens move about while nobody is
	# near, and each creature has a temper of its own. Off in a bare encounter, where
	# tests want every creature at its marker and as its numbers say.
	var lived := false
	var eyes := []            # where the travellers were at the last waking
	var by_squares := {}      # who is up, by squares, and as of when (look_round)
	var listed := -1.0
	# The hour of the day, and seconds since this world began.
	var hour := 14.0
	var clock := 0.0
	# The great herds, by the places of their animals, and when they were last moved on (lake_life.gd).
	var treks = null
	var tended := -10.0
	var loons := []           # which stretch of the night, who calls in it, and all of them
	# Everybody's lights and eyes, for what can't bear them (shun.gd), and dice that
	# no client can roll after us.
	var sight := Shun.Sight.new()
	var secret := randi()
	# On a server that has it, the native part (server/melee.gd). It knows where every
	# creature is because each of them says so, whoever moves it.
	var melee: RefCounted
	# Those that go on with their day where nobody is (tall_tales.gd), by place.
	var walkers := PackedInt32Array()

class Creature:
	var home: Vector2
	var point: Vector2:
		set(value):
			point = value
			if melee:
				melee.stand(place,value)
			if bedded and not touched:
				touched = true
				stirred.append(place)
	var definition: Dictionary:
		set(value):
			definition = value
			if melee:
				melee.know(place,value.radius,value.hold_off,value.reach,value.underfoot)
	var melee: RefCounted     # as in the roster
	var health: int:
		set(value):
			health = value
			if melee:
				melee.live(place,value>0)
			if bedded and not touched:
				touched = true
				stirred.append(place)
	# Server only: what everybody was last told of it, and for how many rounds
	# that has stood (picture.gd due).
	var told := [null,0]
	# Its place in the roster, whether it lies in a bed there, and whether
	# somebody has moved or hurt it since it lay down.
	var place := -1
	var bedded := false
	var bed := Vector2i.ZERO
	var touched := false
	var stirred: Array
	# Whether its ground has been looked at (settle), and whether it still
	# has to be given a spot of its own (populate).
	var settled := true
	var unplaced := false
	var marker: Vector2
	# 0.48 (wild.gd): how it looks (pose.gd, sent to clients), what it is
	# about, for how long, and what it remembers of it.
	var wild := false
	var pose := 0
	var mood := 0
	var since := 0.0
	var aim := Vector2.ZERO
	var fled := Vector2.ZERO
	var shore := Vector2.ZERO
	var settled_shore := false
	var nerve := 0
	var felt := 0
	var chaser := -1          # the hunter after it, by place
	var quarry_place := -1    # what it is hunting, by place
	var dead_time := 0.0
	var clock := 0.0
	var skid := Vector2.ZERO  # what it slides with on snow, and since when
	var skidded := -1.0
	var habitat: Vector2
	var den: Vector2
	var returning := false
	var just_spawned := false
	var patrol_goal: Vector2
	var pause := 0.0
	var leg := 0
	var quarry := ""
	var intercept := ""
	var intercept_until := 0
	var contributors := {}
	var held := -1000000     # the tick at which a practised hand last had a go at it
	var bites := {}
	# Since it last stood whole at home (0.48, world.gd award): the Health
	# each traveller's blows took, how much of that came from travellers it
	# has nothing left to teach, whom it bit at, and the Health its small
	# bites have cost each since a Healer last had a wound to close.
	var efforts := {}
	var wasted := 0.0
	var drew := {}
	var nips := {}
	# Whom it felled and how hard the blow was, until they rise, and how
	# much each Healer has earned by raising them (world.gd credit_raise).
	var felled := {}
	var raisers := {}
	# Who has taken part, in beats of the fight, and the beat it began
	# (server/draw.gd). Only kept for what can leave something rare.
	var part := {}
	var began := -1
	var alert := false
	# Client only. Outside the server's interest radius for this viewer.
	var hidden := false
	# Placed by a den marker on a workshop tile (world/map.gd). Since 0.38c
	# every creature is.
	var tile := false
	# The same number on every client and the server for as long as its den
	# exists: from the tile, the den marker's name and its place in the den,
	# so a den added in one tile does not renumber the rest. Snapshots
	# address creatures by it. Never 0.
	var id := 0
	# "tile/den name/place in den", the text the id is made from. Tests and
	# tools find a den's creatures by it.
	var origin := ""
	# Every variant of its kind, in data order, and which one it is now.
	var forms: Array = []
	var form := 0
	# How often its den raises each variant; one per form.
	var mix: Array = []
	# Times it has been placed, so each return rolls its variant afresh.
	var generation := 0
	# Den-mates, for a pack, by place in the roster (actors). Places, not the
	# creatures themselves: creatures holding each other would keep each
	# other alive for ever (a reference cycle), and every encounter built for
	# a joining traveller would leak its whole roster.
	var mates := PackedInt32Array()
	# A roamer's round, walked out and back.
	var round_points := PackedVector2Array()
	var stop := 0
	var stop_step := 1
	# Where a chase went, to walk back along when the way home is blocked.
	var trail := PackedVector2Array()
	var retracing := false
	var stuck := 0.0
	# A skittish creature that cannot get away.
	var pinned := 0.0
	# Far from every traveller and left alone this tick (SLEEP).
	var asleep := false
	# Those it could bump into just now, by place in the roster, like mates.
	var near := PackedInt32Array()
	var looks := 0.0          # seconds until it looks again
	# Where the den has moved to (0.77, country.gd). fresh: it is to be given a place
	# before anybody sees it. moved: how often it has. slept: since when it has lain
	# down. seat: its own spot in the den, from the middle of it.
	var fresh := false
	var moved := 0
	var slept := 0.0
	var seat := Vector2.ZERO
	# Seconds it has run (temper.gd), and the den-mate whose temper a pack shares.
	var winded := 0.0
	var shared_mind := 0
	# The swarm habit (0.49). Its den; whether the den is restless; whether it
	# is out of its egg; how much further than usual it follows because it was
	# called or was already far out; the shriek it is drawing breath for, or
	# INF once given; how often it has called its brood; and where it is
	# heading just now on the way to somewhere behind a corner.
	var nest: Nest
	var restless := false
	var hatched := false
	var stretch := 0.0
	var breath := 0.0
	var calls := 0
	var step_goal := Vector2.INF
	var step_left := 0.0
	# It struck this tick with a blow wide enough for whoever stands beside.
	var swept := false
	# What lives among the stones (shun.gd). decoy: only a stone, and nobody but the
	# server knows. unseen: up in a tree, where nobody is told of it. bold: how near it
	# dares, from 0 to 1. post: where it is going. The rest is kept by the first of a
	# den for all of it: the morning the lots were drawn, the light they won't come
	# to again and until when, when they were last heard, and whose turn it is.
	var sight: RefCounted
	var decoy := false
	var unseen := false
	var reeled := false
	var last_by := ""
	var last_at := -100.0
	var bold := 0.0
	var post := Vector2.INF
	var looks_at := 0.0
	var roused := -100.0      # until when the cold of a blue light hides nobody from it
	var hauled := -100.0      # when it last had somebody in tow (dragged.gd), and when
	var moved_at := -100.0    # it was last moved with nobody on their feet to mind
	var tale := {}            # what only tall_tales.gd has to remember
	var cast := -1
	var wary_at := Vector2.INF
	var wary_until := 0.0
	var heard := -1000.0
	var quiet := 0.0
	# Struck from afar (archery.gd): the part of a blow not yet a whole one,
	# and how long whatever lived through it goes on minding who did it.
	var pierced := 0.0
	var fright := 0.0
	var cooldown: float
	var lunge := 0.0
	var flash := 0.0
	var facing := Vector2(0,-1)
	func _init(kind: Dictionary, start: Vector2):
		definition = kind
		health = kind.health
		cooldown = kind.get("wake_delay",0.0)
		home = start
		habitat = start
		den = start
		point = home
		reset_patrol()

	# How far off the furthest is that it could ever mind (content.gd NOTICING).
	func horizon() -> float:
		if _horizon_of!=definition:
			_horizon_of = definition
			_horizon = 1.0
			for key in Content.NOTICING:
				_horizon = maxf(_horizon,definition.get(key,0.0)+1.0)
		return _horizon
	var _horizon := 0.0
	var _horizon_of

	# A moment passes.
	func wear(dt: float):
		just_spawned = false
		flash = maxf(0,flash-dt)
		lunge = maxf(0,lunge-dt)
		fright = maxf(0,fright-dt)
		clock += dt
		looks -= dt

	# Nothing on its mind: after nobody, hunted by nobody, and not on its way home.
	func at_ease() -> bool:
		return not alert and quarry=="" and chaser<0 and quarry_place<0 and not returning and not restless and fright<=0 and lunge<=0 and flash<=0

	func forget_fight():
		contributors.clear()
		bites.clear()
		efforts.clear()
		wasted = 0.0
		drew.clear()
		nips.clear()
		felled.clear()
		raisers.clear()
		part.clear()
		began = -1
		calls = 0
		stretch = 0.0
		pierced = 0.0

	func hurt() -> bool:
		return health<definition.health or pierced>0

	func in_egg() -> bool:
		return not hatched and definition.get("lies_low",0.0)==2

	func reset_patrol():
		patrol_goal = home
		pause = 1.4+fposmod(home.x*.71+home.y*.17,2.2)

	# One fixed-width block per actor in roster order, without Variant
	# headers per field. Only presentation timers lose double precision.
	# Health is sent only as standing (1) or fallen (0).
	# The last two are the variant and the pose, which anyone can see by
	# looking at it. What it is about to do is not sent.
	const WIDTH := 11

	func pack_into(data: PackedFloat32Array, offset: int):
		data[offset] = point.x
		data[offset+1] = point.y
		data[offset+2] = facing.x
		data[offset+3] = facing.y
		# Only standing or fallen: how many hits are left is hidden (0.39).
		data[offset+4] = 1.0 if health>0 else 0.0
		# After someone, or restless, or still in its egg, or none of these.
		data[offset+5] = 1.0 if alert else .5 if restless else .25 if in_egg() else 0.0
		data[offset+6] = flash
		data[offset+7] = lunge
		data[offset+8] = dead_time
		data[offset+9] = form
		data[offset+10] = pose

	func read_from(data: PackedFloat32Array, offset: int):
		point = Vector2(data[offset],data[offset+1])
		facing = Vector2(data[offset+2],data[offset+3])
		health = int(data[offset+4])
		alert = data[offset+5]==1
		restless = data[offset+5]==.5
		hatched = data[offset+5]!=.25
		flash = data[offset+6]
		lunge = data[offset+7]
		dead_time = data[offset+8]
		var f := int(data[offset+9])
		if f!=form and f>=0 and f<forms.size():
			form = f
			definition = forms[f]
		pose = int(data[offset+10])

var roster := Roster.new()
var spiders: Array[Creature] = []
var actors: Array[Creature] = []
var spawn_rng := RandomNumberGenerator.new()
var rng := RandomNumberGenerator.new()
var hold                      # who has hold of them while they lie there (dragged.gd)
var care = preload("res://care.gd").new()
var player := Player.new()
# Solo playtest switch. Lives only for this encounter, outside player saves.
var invincible := false
var unheeded := false        # no creature minds them, whatever they do: a game master whom
                             # nothing can hurt (server/gm.gd), who would be somebody's shield
var unseen := false          # on a game master's own client: nobody else is told of them
# Turning on the spot, and a bow (archery.gd). Null for the habitat's own, and
# in tests that do not ask for one.
var archery
# Solo only: Barrow (coach.gd), whom a creature may take for a traveller. The server
# chooses for each creature itself (world.gd advance).
# Whether a lost light goes with them (strays.gd). Animals make way for that, but not
# for whoever has hurt them, and what lives in the Blackspruce for nobody.
var led := false
func spares(s: Creature) -> bool:
	return led and s.fright<=0 and s.health>=s.definition.health and not Shun.is_one(s)

# Playing alone, whoever a creature that spares them goes by: somebody who isn't there.
var _nobody
func nobody():
	if not _nobody:
		_nobody = new_one()
	_nobody.actors = actors
	_nobody.spiders = spiders
	_nobody.roster = roster
	return _nobody

func new_one():
	var out = get_script().new(Motion.new(),false)
	out.motion.share_map(motion)
	out.motion.storey = 1
	return out

var ward = null
var motion: Motion
var engaged: Creature
var events: Array[String] = []
# Things heard by everyone about, not only whoever a creature is after:
# [where, how far along the tunnels, what the log says]. world.gd passes them
# on; in solo play they go to the one traveller there is.
var cries := []
var message_time := 0.0
var unread := 0              # lines since the screen last took them (tidings.gd)
# Set by the traveller's book (wardrobe.gd bind): the line for a kill, which
# depends on hidden standing the encounter does not know.
var judge: Callable

static func forms_by_id() -> Dictionary:
	var out := {}
	for kind in KINDS.values():
		for f in kind.forms:
			out[f.id] = f
	return out

func _init(map_motion: Motion = Motion.new(),build_habitat:=true):
	motion = map_motion
	if not build_habitat:
		return
	var map = Map.shared()
	# The den markers on workshop tiles, in tile order. Identical on every
	# client and the server because they read the same baked files.
	var used := {}
	for den in map.dens:
		if not KINDS.has(den.creature) or not den.at.is_finite():
			continue
		var kind: Dictionary = KINDS[den.creature]
		if kind.forms.is_empty():
			continue
		var mix := den_mix(kind,str(den.get("variant","")))
		var count := clampi(den.count,1,12)
		var pack := PackedInt32Array()
		for i in count:
			var creature := Creature.new(kind.forms[0],den_ring(den,kind.forms[0],i,count))
			creature.place = actors.size()
			creature.stirred = roster.stirred
			creature.sight = roster.sight
			creature.settled = false
			creature.marker = den.at
			creature.wild = Wild.handles(kind.habit)
			creature.tile = true
			creature.origin = "%s/%s/%d" % [Map.tile_name(den.tile),den.name,i]
			creature.id = stable_id(creature.origin,used)
			creature.forms = kind.forms
			creature.mix = mix
			choose_form(creature)
			creature.health = creature.definition.health
			creature.cooldown = creature.definition.get("wake_delay",0.0)
			if kind.habit=="skittish":
				creature.clock = den.at.x*2.7+i
			roster.places[creature.id] = creature.place
			if kind.habit=="bailiff":
				roster.walkers.append(creature.place)
			pack.append(actors.size())
			actors.append(creature)
			creature.shared_mind = actors[pack[0]].id
			creature.seat = creature.habitat-den.at
			if kind.bites:
				spiders.append(creature)
		var nest: Nest
		if kind.habit=="swarm":
			nest = Nest.new()
			nest.id = actors[pack[0]].id
			for f in kind.forms.size():
				if mix[f]>0:
					nest.every = maxf(nest.every,kind.forms[f].stir_every)
					nest.lasts = maxf(nest.lasts,kind.forms[f].stir_for)
					nest.reach = maxf(nest.reach,kind.forms[f].surge_reach)
			nest.left = nest.wait()
		for i in pack:
			actors[i].mates = pack
			actors[i].nest = nest
	for s in actors:
		lie_down(s)

# Look at its ground for the first time: whether its spot on the ring is
# clear, its round if it roams, who its neighbours are, and a fresh spot if
# the habitat was populated or the den has moved. Reads the map around its den,
# which is why it waits until somebody is near.
func settle(s: Creature):
	if s.settled and not s.unplaced:
		return
	var by_hand := s.touched
	var kept := [s.point,s.health]
	if s.fresh:
		move_den(s)
		if not s.unplaced:
			return                  # placed with the rest of its den
	if not s.settled:
		s.settled = true
		var blocked: bool = s.habitat!=s.marker and not motion.clear_spot(s.habitat,0)
		if blocked and Shun.is_one(s):
			s.habitat = Shun.room(self,s)
		elif blocked:
			s.habitat = s.habitat-s.seat if s.moved else s.marker
		if blocked or s.moved:
			s.home = s.habitat
			s.den = s.habitat
			s.point = s.habitat
			s.reset_patrol()
		if s.definition.habit=="roamer":
			plan_round(s)
	if s.unplaced:
		s.unplaced = false
		place_creature(s)
	if by_hand:
		s.point = kept[0]
		s.health = kept[1]

# Where a den is living now (0.77, country.gd). All of a den goes together, those
# who have fallen too, and everybody still standing is placed afresh.
func move_den(s: Creature):
	var den: Array[Creature] = []
	for i in s.mates:
		den.append(actors[i])
	var by_hand := den.any(func(m): return m.touched)
	var at := s.marker
	if not by_hand:
		var far := 0.0
		var need := 0.0
		for f in s.forms.size():
			if s.mix[f]>0:
				far = maxf(far,s.forms[f].range)
				need = maxf(need,Country.room(s.forms[f]))
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%d:%d:%d:den" % [spawn_rng.seed,den[0].id,s.moved]).hash()
		at = Country.move(motion,s.marker,far,need,dice,roster.eyes)
	for m in den:
		m.fresh = false
		if by_hand:
			continue
		m.moved += 1
		m.habitat = at+m.seat
		m.home = m.habitat
		m.settled = false
		m.settled_shore = false
		m.unplaced = m.health>0
	if by_hand:
		return
	# All of them, not only whoever was woken: the rest lie in beds where the den was.
	for m in den:
		if m.health>0:
			settle(m)

# Nobody has been near for a good while, and the whole den lies asleep.
func moves_on(s: Creature) -> bool:
	if not roster.lived or s.touched or s.unplaced or not s.settled or s.definition.get("range",0.0)<=0:
		return false
	for i in s.mates:
		var m := actors[i]
		if m.health>0 and (not m.bedded or m.touched or roster.clock-m.slept<MOVES_ON):
			return false
	return true

# Every creature at once: for tests and tools that look at the whole region.
func settle_all():
	for s in actors:
		settle(s)

# One more creature than the dens hold, up at once: for tests and trials.
func add(s: Creature):
	s.place = actors.size()
	s.stirred = roster.stirred
	s.sight = roster.sight
	s.wild = Wild.handles(s.definition.habit)
	actors.append(s)
	roster.places[s.id] = s.place
	roster.up[s.place] = true
	roster.list.append(s)
	if roster.melee:
		rely_on(roster.melee)

# Nobody at all, and room to begin again: a ship's stores once the rats are
# dealt with (voyage/voyage.gd).
func clear():
	only([])
	actors.clear()
	roster.places.clear()

# Take everyone else out of the world, for good: for tests and trials that
# want a few creatures to themselves.
func only(keep: Array):
	roster.beds.clear()
	roster.up.clear()
	roster.list.clear()
	roster.stirred.clear()
	for s in actors:
		s.bedded = false
		s.touched = false
		s.asleep = false
		if s in keep:
			settle(s)
			roster.up[s.place] = true
			roster.list.append(s)
		else:
			s.health = 0
			s.dead_time = -1e9
	if roster.melee:
		rely_on(roster.melee)

func lie_down(s: Creature):
	s.bed = Vector2i((s.point/SLEEP).floor())
	var bed: PackedInt32Array = roster.beds.get(s.bed,PackedInt32Array())
	bed.append(s.place)
	roster.beds[s.bed] = bed
	roster.up.erase(s.place)
	s.quarry = ""
	s.asleep = true
	s.touched = false
	s.bedded = true
	s.slept = roster.clock
	s.mood = Wild.CALM
	s.pose = Pose.EASY
	s.since = 0
	if s.wild:
		s.chaser = -1
		s.quarry_place = -1

func get_up(s: Creature):
	var bed: PackedInt32Array = roster.beds.get(s.bed,PackedInt32Array())
	var i := bed.find(s.place)
	if i>=0:
		bed.remove_at(i)
	if bed.is_empty():
		roster.beds.erase(s.bed)
	else:
		roster.beds[s.bed] = bed
	# One struck down in its sleep is settled when it comes back.
	if s.health>0:
		if moves_on(s):
			move_den(s)
		settle(s)
	s.bedded = false
	s.touched = false
	s.asleep = false
	roster.up[s.place] = true

# Something from further off concerns it: a den-mate's alarm, a shriek, a
# Queen's call. It is given its ground if nobody has been near yet, and gets
# up on the next tick however far from every traveller it lies.
func disturb(s: Creature):
	settle(s)
	if s.bedded and not s.touched:
		s.touched = true
		roster.stirred.append(s.place)

# Whoever is up, in the order of the roster.
func list_up():
	var order := PackedInt32Array(roster.up.keys())
	order.sort()
	roster.list.clear()
	for i in order:
		roster.list.append(actors[i])
	if roster.melee:
		roster.melee.muster(order)

# Wake everyone within reach of these points, let the rest lie down where
# they are, and return those who are up, in roster order. The dead stay up
# until they are back, and so does anyone with business to finish.
func waken(points: Array,warm := {}) -> Array[Creature]:
	var changed := false
	roster.eyes = points
	Wild.LakeLife.tend(self)
	if roster.walkers:
		Tales.abroad(self)
	for i in roster.stirred:
		if actors[i].bedded:
			get_up(actors[i])
			changed = true
	roster.stirred.clear()
	if warm:
		var quiet := true
		for key in warm:
			if roster.beds.has(key):
				quiet = false
				break
		if quiet:
			points = []
		else:
			warm = {}
	for p: Vector2 in points:
		var cell := Vector2i((p/SLEEP).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				var key := cell+Vector2i(x,y)
				if warm.has(key):
					continue
				warm[key] = true
				# A copy: getting up takes each out of the bed being read.
				for i in roster.beds.get(key,PackedInt32Array()).duplicate():
					get_up(actors[i])
					changed = true
	for i in roster.up.keys():
		var s := actors[i]
		if s.health>0 and not s.alert and not s.returning and not warm.has(Vector2i((s.point/SLEEP).floor())):
			lie_down(s)
			changed = true
	if changed:
		list_up()
	return roster.list

# From here on the native part does the sums it can (server/melee.gd).
func rely_on(melee: RefCounted):
	roster.melee = melee
	for s in actors:
		s.melee = melee
		s.definition = s.definition
		melee.stand(s.place,s.point)
		melee.live(s.place,s.health>0)
	melee.muster(PackedInt32Array(roster.list.map(func(s): return s.place)))

# Everyone near a place, asleep or not, without waking them.
func about(p: Vector2,radius: float) -> Array:
	var out := []
	for i in roster.up:
		if actors[i].point.distance_to(p)<=radius:
			out.append(i)
	out.append_array(abed(p,radius))
	return out

# Those asleep near a place.
func abed(p: Vector2,radius: float) -> Array:
	var out := []
	var cell := Vector2i((p/SLEEP).floor())
	var around := ceili(radius/SLEEP)
	for x in range(-around,around+1):
		for y in range(-around,around+1):
			for i in roster.beds.get(cell+Vector2i(x,y),PackedInt32Array()):
				if actors[i].point.distance_to(p)<=radius:
					out.append(i)
	out.sort()
	return out

# How far from its den a creature of this kind can ever be: its round, its
# chase, its forays and where it comes back, whichever variant it is.
static func ground(s: Creature) -> float:
	var most := 0.0
	for f in s.forms if not s.forms.is_empty() else [s.definition]:
		var d: float = f.get("loop_radius",0.0)+maxf(f.get("leash",0.0),f.get("flee_leash",0.0))+f.get("patrol_reach",0.0)+f.get("forage_reach",0.0)+f.get("surge_reach",0.0)+f.spread+f.radius
		most = maxf(most,d)
	return most

# A den's weights for each variant of its kind. Empty text keeps the kind's
# own weights; one variant id raises only that; "a: 3, b: 1" mixes.
# world/map.gd reports a mix it cannot read; here it falls back.
static func den_mix(kind: Dictionary,text: String) -> Array:
	var parsed = read_mix(kind,text)
	return parsed if parsed is Array else kind.weights.duplicate()

# Null when the text names a variant the kind does not have, or a weight
# that is not a number. Shared with world/map.gd's check.
static func read_mix(kind: Dictionary,text: String):
	if text.strip_edges()=="":
		return kind.weights.duplicate()
	var ids: Array = kind.forms.map(func(f): return f.id)
	var weights := []
	weights.resize(ids.size())
	weights.fill(0.0)
	for part in text.split(",",false):
		var pair := part.split(":")
		var v := pair[0].strip_edges()
		if not v in ids or pair.size()>2:
			return null
		var w := 1.0
		if pair.size()==2:
			if not pair[1].strip_edges().is_valid_float():
				return null
			w = pair[1].strip_edges().to_float()
		weights[ids.find(v)] += maxf(0,w)
	return weights if weights.any(func(w): return w>0) else null

# Which variant a creature is this time it is placed: a roll on its id and
# how many times it has been placed, so every peer and every replay agrees
# without touching the spawn or combat dice.
func choose_form(s: Creature):
	var total := 0.0
	for w in s.mix:
		total += w
	var pick := 0
	if s.forms.size()>1 and total>0:
		# The text's hash alone moves little between one return and the
		# next, so it seeds a generator of its own to spread the rolls.
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%d:%d" % [s.id,s.generation]).hash()
		var roll := dice.randf()*total
		for i in s.mix.size():
			if s.mix[i]<=0:
				continue
			pick = i
			roll -= s.mix[i]
			if roll<0:
				break
	s.form = pick
	s.definition = s.forms[pick]

# Several creatures from one den don't share one spot: they live on a small
# ring around the marker (rats about 1.8 m out, bristlebacks about 3.8 m),
# as the old rat yard's five nests did. A ring spot on blocked ground falls
# back to the marker itself (settle).
func den_ring(den: Dictionary,kind: Dictionary,i: int,count: int) -> Vector2:
	if count==1:
		return den.at
	if kind.habit==Shun.HABIT:
		return den.at+Shun.scattered(str(den.name),i)
	var turn: float = (str(den.name).hash() & 1023)/1024.0
	return den.at+Vector2.from_angle((turn+float(i)/count)*TAU)*kind.spread*1.6

# A roamer's round: stops around its den, each reachable in a straight line
# from the one before over open ground, walked out and back. The same on
# every peer because it only reads the map.
func plan_round(s: Creature):
	var k := s.definition
	var points := PackedVector2Array([s.den])
	var turn: float = (s.origin.hash() & 1023)/1024.0*TAU
	for n in int(k.loop_points):
		var a: float = turn+n*TAU/k.loop_points
		for attempt in 6:
			var r: float = k.loop_radius*(.85-.13*attempt)*(.85+.15*sin(n*1.7+turn))
			var p: Vector2 = s.den+Vector2.from_angle(a)*r
			if open_line(points[points.size()-1],p):
				points.append(p)
				break
	s.round_points = points

func open_line(a: Vector2,b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/.5))
	for i in range(1,steps+1):
		if not motion.clear_spot(a.lerp(b,float(i)/steps),0):
			return false
	return true

# A positive 31-bit number from a den's name. Two dens hashing alike (very
# rare) are told apart in roster order, which every peer shares.
static func stable_id(text: String,used: Dictionary) -> int:
	var id := text.hash() & 0x7FFFFFFF
	while id==0 or used.has(id) or id<=64:
		id = (id*31+7) & 0x7FFFFFFF
	used[id] = true
	return id

# Creature id -> place in actors, for reading snapshots.
static func index_of_ids(list: Array) -> Dictionary:
	var out := {}
	for i in list.size():
		out[list[i].id] = i
	return out

# A den's creatures by the den marker's name (and optionally its tile).
static func from_den(list: Array,den_name: String,tile:="") -> Array:
	return list.filter(func(s): return s.origin.get_slice("/",1)==den_name and (tile=="" or s.origin.get_slice("/",0)==tile))

# One creature of a named den, for tests and tools that need a fixed one.
func at_den(den_name: String,i:=0) -> Creature:
	var found := den(den_name)
	return found[i] if i<found.size() else null

# All of them, settled at home.
func den(den_name: String,tile:="") -> Array:
	var found := from_den(actors,den_name,tile)
	for s in found:
		settle(s)
	return found

# Sample around the original habitat, never the last kill or the player.
func spawn_point(s: Creature) -> Vector2:
	if Shun.is_one(s):
		return s.habitat         # a stone lies where it always lay
	for attempt in 32:
		var distance: float = sqrt(spawn_rng.randf())*s.definition.spread
		var p := s.habitat+Vector2.from_angle(spawn_rng.randf()*TAU)*distance
		if not motion.clear_spot(p,0):
			continue
		# Never on the far side of a wall from its den.
		if Ground.under(p) and not Scent.clear(s.habitat,p):
			continue
		var occupied := false
		for i in s.near:
			var other := actors[i]
			if other.health>0 and (not other.unplaced or Shun.is_one(other)) and p.distance_to(other.point)<s.definition.radius+other.definition.radius+.25:
				occupied = true
				break
		if not occupied:
			return p
	# A crowded habitat must still repopulate on time.
	return motion.free_spot(s.habitat)

func place_creature(s: Creature):
	if not s.forms.is_empty():
		choose_form(s)
	s.generation += 1
	s.forget_fight()
	s.intercept = ""
	s.quarry = ""
	s.near = PackedInt32Array(about(s.habitat,s.definition.spread*2+6))
	s.near.erase(s.place)
	s.den = spawn_point(s)
	s.home = s.den
	s.reset_patrol()
	s.returning = false
	s.retracing = false
	s.trail.clear()
	s.stuck = 0
	s.pinned = 0
	s.stop = 0
	s.stop_step = 1
	s.restless = false
	s.hatched = false
	s.breath = 0
	s.step_left = 0
	s.swept = false
	s.fright = 0
	s.point = s.den
	roster.listed = -1.0       # it is suddenly somewhere else (look_round)
	s.health = s.definition.health
	s.alert = false
	s.cooldown = s.definition.get("wake_delay",0.0)
	s.dead_time = 0
	s.flash = 0
	s.lunge = 0
	s.pose = Pose.EASY
	s.mood = 0
	s.since = 0
	s.nerve = 0
	s.felt = s.health
	s.tale = {}
	s.chaser = -1
	s.quarry_place = -1
	s.winded = 0
	s.unseen = false
	s.bold = 0.0
	s.post = Vector2.INF
	if roster.lived:
		Temper.give(s)

# Everyone starts afresh, each at a new spot near its den. Since 0.48 each is
# given its spot when it is first woken, in the order they are met: a region
# this size would otherwise be read from end to end before anyone could play.
# Since 0.77 a den is given its place then too.
func populate():
	roster.lived = true
	for s in actors:
		s.unplaced = true
		s.fresh = true
		s.alert = false
		s.returning = false
		if s.bedded:
			s.touched = true      # no need to stir it
		s.health = s.definition.health
		s.touched = false
		if not s.bedded:
			lie_down(s)
	roster.stirred.clear()
	roster.list.clear()

# How long it stays away this time.
func away_for(s: Creature) -> float:
	var due: float = s.definition.respawn
	if s.definition.has("respawn_spread"):
		# Nobody can set a clock by it. A roll on its id and how often it has
		# been placed, as for its variant.
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%d:%d:back" % [s.id,s.generation]).hash()
		due *= 1.0+s.definition.respawn_spread*dice.randf()
	return due

func advance_respawn(s: Creature,dt: float):
	s.dead_time += dt
	if s.dead_time+1e-8>=away_for(s):
		s.unplaced = false
		settle(s)
		place_creature(s)
		s.just_spawned = true

func log_event(message: String):
	# What nobody has a name for is only ever "something".
	if "omething" in message:
		message = message.replace("The something","Something").replace("A something","Something").replace("the something","something").replace("a something","something")
	events.append(message)
	unread += 1
	if events.size()>3:
		events.pop_front()
	# Long enough to read it.
	message_time = maxf(message_time,clampf(message.length()*.065,4,9))

# Patrol by short out-and-back forays. Sample an open segment before
# committing, so a creature never plans to walk through a hedge or river.
# Den coordinates vary at spawn. No patrol consumes combat or spawn rolls.
func patrol(s: Creature,dt: float):
	if s.pause>0:
		s.pause -= dt
		return
	if s.point.distance_squared_to(s.patrol_goal)<.003:
		if s.patrol_goal!=s.home:
			s.patrol_goal = s.home
			s.pause = 1.15
			return
		var reach: float = s.definition.patrol_reach
		for attempt in 6:
			s.leg += 1
			var a := s.home.x*1.73+s.home.y*.61+s.leg*2.4
			var goal := s.home+Vector2.from_angle(a)*reach*(.86+.14*cos(a*3))
			var open := true
			for i in range(1,17):
				if not motion.clear_spot(s.home.lerp(goal,i/16.0),0):
					open = false
					break
			if open:
				s.patrol_goal = goal
				break
		if s.patrol_goal==s.home:
			s.pause = 1
			return
	var before := s.point
	move_creature(s,s.patrol_goal,s.definition.patrol_speed*dt)
	if before.is_equal_approx(s.point):
		s.patrol_goal = s.home
		s.pause = .75
	elif s.patrol_goal==s.home and s.point.distance_squared_to(s.home)<.003:
		s.pause = 1.5

# A roamer walks its round out and back, pausing at each stop. Where it is
# is its home for the moment, so a chase is measured from where it began.
func roam(s: Creature,dt: float):
	if s.pause>0:
		s.pause -= dt
		return
	if s.round_points.size()<2:
		return
	var goal: Vector2 = s.round_points[s.stop]
	var before := s.point
	move_creature(s,goal,s.definition.patrol_speed*dt)
	s.home = s.point
	var blocked: bool = before.distance_to(s.point)<s.definition.patrol_speed*dt*.25
	s.stuck = s.stuck+dt if blocked else 0.0
	if s.point.distance_to(goal)<.4 or s.stuck>2:
		s.stuck = 0
		if s.stop+s.stop_step<0 or s.stop+s.stop_step>=s.round_points.size():
			s.stop_step = -s.stop_step
		s.stop += s.stop_step
		s.pause = 1.2+fposmod(goal.x*.37+goal.y*.53,1.6)

# Who a creature pays attention to, from any traveller's point. The server
# offers each creature the nearest such traveller (world.gd).
# pace: how fast they are going. Wild things hear a runner sooner (0.48).
static func heeds(s: Creature,p: Vector2,pace:=6.5) -> bool:
	var k := s.definition
	if s.wild:
		return Wild.heeds(s,p,pace)
	var d := p.distance_to(s.point)
	if k.habit=="swarm":
		var reach := notice(s)
		return d<reach and p.distance_to(s.home)<maxf(k.wake_leash,reach)+roaming(s) and away(s,p)<reach
	if Temper.is_after(s):
		return d<=k.give_up_distance and p.distance_to(s.home)<=k.leash
	match k.habit:
		"skittish": return d<k.flee_radius
		"sentinel": return d<maxf(k.watch_radius,k.aggro_radius) and p.distance_to(s.home)<k.wake_leash
	return d<k.aggro_radius and p.distance_to(s.home)<k.wake_leash

# Whether a creature already after this traveller keeps after them.
static func keeps(s: Creature,p: Vector2) -> bool:
	var k := s.definition
	if s.wild:
		return Wild.keeps(s,p)
	if k.habit=="skittish":
		return p.distance_to(s.point)<k.flee_radius
	if k.habit=="swarm":
		return p.distance_to(s.point)<=k.give_up_distance+s.stretch and p.distance_to(s.home)<=k.leash+s.stretch and away(s,p)<=k.give_up_distance*1.4+s.stretch
	return p.distance_to(s.point)<=k.give_up_distance+s.stretch and p.distance_to(s.home)<=k.leash+s.stretch

# How far off a traveller is to a creature: along the tunnels underground.
static func away(s: Creature,p: Vector2) -> float:
	return Scent.distance(s.point,p) if Ground.under(s.point) else p.distance_to(s.point)

# How near a traveller must come to be noticed by one of a swarm just now.
static func notice(s: Creature) -> float:
	var k := s.definition
	return maxf(k.aggro_radius,k.surge_radius) if surging(s) else k.aggro_radius

static func surging(s: Creature) -> bool:
	return s.nest!=null and s.nest.phase==SURGE and not s.in_egg()

# How far out its den has taken it.
static func roaming(s: Creature) -> float:
	return s.nest.reach if surging(s) else 0.0

# Whether a creature this far from the nearest traveller may sleep.
static func sleeps(s: Creature,nearest: float) -> bool:
	return nearest>SLEEP and not s.alert and not s.returning

func advance_creature(s: Creature, dt: float):
	s.wear(dt)
	if s.looks<=0:
		s.looks = JOSTLE*(.7+.6*fposmod(s.id*.6180339,1.0))
		look_round(s)
	if s.wild:
		Wild.advance(self,s,dt)
	elif s.definition.habit=="skittish":
		skitter(s,dt)
	elif s.definition.habit=="swarm":
		swarm(s,dt)
	else:
		hunt(s,dt)

# Whom it could bump into before it next looks.
func look_round(s: Creature):
	if roster.melee:
		s.near = roster.melee.look(s.place,ELBOWS)
		return
	s.near.clear()
	if roster.list.size()<60:
		for m in roster.list:
			if m!=s and m.health>0 and m.point.distance_squared_to(s.point)<ELBOWS*ELBOWS:
				s.near.append(m.place)
		return
	# Among many, only those in the squares round about. Two metres to spare, for
	# they were listed when this second began and have moved since.
	const WIDE := ELBOWS+4.0
	if roster.listed!=roster.clock:
		roster.listed = roster.clock
		roster.by_squares.clear()
		for m in roster.list:
			var square := Vector2i((m.point/WIDE).floor())
			var there = roster.by_squares.get(square)
			if there==null:
				roster.by_squares[square] = [m]
			else:
				there.append(m)
	var middle := Vector2i((s.point/WIDE).floor())
	for x in range(middle.x-1,middle.x+2):
		for y in range(middle.y-1,middle.y+2):
			for m in roster.by_squares.get(Vector2i(x,y),[]):
				if m!=s and m.health>0 and m.point.distance_squared_to(s.point)<ELBOWS*ELBOWS:
					s.near.append(m.place)
	s.near.sort()

# Forage in short dashes; run from a traveller who comes near; turn on one
# who has it cornered. Foraging never consumes combat rolls.
func skitter(s: Creature,dt: float):
	var kind := s.definition
	# Something is hunting it (0.48, wild.gd): it jinks away as best it can.
	if s.chaser>=0:
		var hunter := actors[s.chaser]
		if hunter.health>0 and hunter.point.distance_to(s.point)<14 and kind.flee_speed>0:
			var run := hunter.point.direction_to(s.point).rotated(.8*signf(sin(s.clock*3.1)))
			var spot := s.den+(s.point+run*3-s.den).limit_length(kind.flee_leash)
			move_creature(s,spot,kind.flee_speed*dt)
			return
		s.chaser = -1
	var distance := s.point.distance_to(motion.point) if motion.storey==0 else INF
	if distance<kind.flee_radius or s.fright>0:
		if s.alert:
			s.cooldown = maxf(0,s.cooldown-dt)
			s.facing = s.point.direction_to(motion.point)
			# Given room, it bolts again.
			if distance>kind.hold_off+.9:
				s.alert = false
			return
		var away := motion.point.direction_to(s.point)
		if away.is_zero_approx():
			away = s.facing
		var goal := s.point+away*maxf(1,kind.flee_speed)
		if goal.distance_to(s.den)>kind.flee_leash:
			goal = s.den+(goal-s.den).limit_length(kind.flee_leash)
		var before := s.point
		move_creature(s,goal,kind.flee_speed*dt)
		s.facing = away
		var cornered: bool = before.distance_to(s.point)<kind.flee_speed*dt*.35
		s.pinned = s.pinned+dt if cornered else maxf(0,s.pinned-dt)
		if s.pinned>.45 and distance<kind.hold_off+.6 and kind.bites:
			s.alert = true
			s.pinned = 0
			s.cooldown = kind.wake_delay
			log_event("The %s turns on you." % kind.name)
		return
	s.alert = false
	s.pinned = 0
	var beat := floorf(s.clock/kind.forage_beat)
	s.home = s.den + Vector2.from_angle(beat*2.4)*kind.forage_reach
	move_creature(s,s.home,kind.return_speed*dt)

# Wake, chase, give up and go home: territorial, pack, ambusher, roamer and
# sentinel, each with its own way of passing the time.
func hunt(s: Creature,dt: float):
	var kind := s.definition
	var distance := s.point.distance_to(motion.point) if motion.storey==0 else INF
	s.since += dt
	if s.alert and (motion.storey!=0 or not keeps(s,motion.point)):
		s.alert = false
		Temper.calm(s)
		s.reset_patrol()
		s.returning = true
		log_event("The %s retreats." % kind.name)
	elif not s.alert and not Temper.is_after(s) and distance<kind.aggro_radius and motion.point.distance_to(s.home)<kind.wake_leash:
		s.trail.clear()
		if Temper.meet(self,s):
			s.alert = true
			s.cooldown = kind.wake_delay
	if s.alert and kind.habit=="pack":
		rally(s)
	if not s.alert:
		if Temper.idle(self,s,dt,distance):
			return
	if not s.alert and not s.returning and not s.hurt():
		if kind.habit=="roamer":
			roam(s,dt)
			return
		if kind.get("patrol_speed",0.0)>0 and kind.habit!="roamer":
			patrol(s,dt)
			return
		if kind.habit=="sentinel" and distance<kind.watch_radius:
			s.facing = s.point.direction_to(motion.point)
	if s.alert:
		s.cooldown = maxf(0,s.cooldown-dt)
		s.facing = s.point.direction_to(motion.point)
		leave_crumb(s)
		if not Temper.apart(self,s,dt,distance) and distance>kind.hold_off:
			move_creature(s,Temper.goal(self,s,distance),minf(Temper.speed(self,s,distance,dt)*dt,maxf(0,distance-kind.hold_off)))
	else:
		go_home(s,kind.return_speed*dt)
	if not s.alert and s.point.distance_to(s.home)<.1:
		s.health = kind.health
		s.returning = false
		s.retracing = false
		s.trail.clear()
		s.forget_fight()

func leave_crumb(s: Creature):
	if s.trail.is_empty() or s.trail[s.trail.size()-1].distance_to(s.point)>CRUMB:
		s.trail.append(s.point)
		if s.trail.size()>CRUMBS:
			s.trail.remove_at(0)

# Straight home, unless that way is blocked (a river between, a bridge or
# ford behind): then back along the chase's own trail.
func go_home(s: Creature,step: float):
	var goal := s.home
	if s.retracing and not s.trail.is_empty():
		goal = s.trail[s.trail.size()-1]
	var before := s.point.distance_to(goal)
	move_creature(s,goal,step)
	if s.retracing and not s.trail.is_empty() and s.point.distance_to(goal)<.6:
		s.trail.remove_at(s.trail.size()-1)
		if s.trail.is_empty():
			s.retracing = false
	var progress := before-s.point.distance_to(goal)
	if step>0 and before>.1 and progress<step*.25:
		s.stuck += 1.0/60
		if s.stuck>.35 and not s.trail.is_empty():
			s.retracing = true
			s.stuck = 0
	else:
		s.stuck = 0

# A pack's den-mates nearby join a chase, if the quarry is near enough
# for them to keep after it.
func rally(s: Creature):
	for i in s.mates:
		var m := actors[i]
		if m!=s and not m.just_spawned and m.health>0 and not m.alert and not m.returning and m.point.distance_to(s.point)<=s.definition.call_radius and keeps(m,motion.point):
			if m.nest:
				rouse(m,s.quarry,s.stretch)
				continue
			disturb(m)
			Temper.calm(m)
			m.winded = 0.0
			m.alert = true
			m.cooldown = m.definition.wake_delay
			m.quarry = s.quarry
			m.stretch = s.stretch
			m.trail.clear()

# Struck by an arrow: whatever it is, it knows where that came from. What
# fights comes for the archer, further than it would follow anybody else, and
# what runs, runs (wild.gd has the wild things' own answers).
const VENGEFUL := 12.0       # metres past its usual limits
const FRIGHT := 2.5
func provoke(s: Creature,who:=""):
	if unheeded:
		return
	# Never drawn off somebody it is already after: a few blunt arrows from
	# across the field must not undo what Challenge is for (world.gd advance).
	if s.alert and s.quarry and s.quarry!=who:
		return
	s.quarry = who
	s.fright = FRIGHT
	if s.wild:
		Wild.provoke(self,s)
	elif s.definition.habit=="skittish":
		pass
	elif s.alert:
		s.stretch = maxf(s.stretch,VENGEFUL)
	else:
		if s.nest:
			rouse(s,who,VENGEFUL)
		else:
			s.stretch = VENGEFUL
			Temper.calm(s)
			s.winded = 0.0
			s.alert = true
			s.returning = false
			s.retracing = false
			s.cooldown = s.definition.wake_delay
			s.trail.clear()
		log_event("The %s comes for you." % s.definition.name)

# ------------------------------------------------------------ the swarm

# The creatures of a hive (0.49), from the forager that barely looks up to the
# Queen. One habit, told apart by its numbers: how far each notices, how fast it
# is, whether it shrieks for the others, whether its den boils over, whether it
# lies low until someone is on top of it, and whether it can call its eggs.
func swarm(s: Creature,dt: float):
	var kind := s.definition
	stir(s,dt)
	var here := motion.storey==0
	var distance := away(s,motion.point) if here and s.point.distance_squared_to(motion.point)<SLEEP*SLEEP else INF
	if s.alert and (not here or not keeps(s,motion.point)):
		calm(s)
		log_event("The %s gives up the chase." % kind.name)
	elif not s.alert and here and distance<notice(s) and heeds(s,motion.point):
		log_event("The %s breaks open." % EGG if s.in_egg() else "A %s has noticed you." % kind.name)
		rouse(s,s.quarry)
	if s.alert:
		s.cooldown = maxf(0,s.cooldown-dt)
		s.facing = s.point.direction_to(motion.point)
		if not Ground.under(s.point):
			leave_crumb(s)
		rally(s)
		# It needs a moment to draw breath. Fell it before then and nobody comes.
		if kind.scream_radius>0 and kind.brood_calls<=0 and s.breath<INF:
			s.breath += dt
			if s.breath>=kind.scream_delay:
				s.breath = INF
				cries.append([s.point,HEARD,"The %s shrieks!" % kind.name])
				summon(s)
		if kind.brood_calls>0 and s.calls<kind.brood_calls and s.health<=kind.health*(1.0-(s.calls+1.0)/(kind.brood_calls+1.0)):
			s.calls += 1
			cries.append([s.point,HEARD*1.5,"The %s calls, and her brood answers." % kind.name])
			summon(s,true)
		if distance>kind.hold_off:
			tread(s,motion.point,minf(kind.chase_speed*dt,maxf(0,distance-kind.hold_off)),dt)
		return
	if s.nest.phase==SURGE and s.nest.every>0 and not s.in_egg() and kind.surge_reach>0:
		# Out with the rest of them, each to its own place in the throng.
		s.returning = true
		s.restless = false
		var place := s.nest.goal+(s.den-s.habitat)*.7
		if s.point.distance_to(place)>.6:
			tread(s,place if Scent.clear(s.nest.goal,place) or not Ground.under(place) else s.nest.goal,kind.chase_speed*.85*dt,dt)
		return
	s.restless = s.nest.phase==RESTLESS and not s.in_egg()
	if s.returning or s.hurt() or s.point.distance_to(s.home)>kind.patrol_reach+1.5:
		if Ground.under(s.point):
			tread(s,s.home,kind.return_speed*dt,dt)
		else:
			go_home(s,kind.return_speed*dt)
		if s.point.distance_to(s.home)<.15:
			s.health = kind.health
			s.returning = false
			s.retracing = false
			s.trail.clear()
			s.reset_patrol()
			s.forget_fight()
		return
	if not s.restless and kind.lies_low==0 and kind.patrol_speed>0:
		patrol(s,dt)

const EGG := "egg beside you"

# After somebody, from now on.
func rouse(s: Creature,quarry: String,further:=0.0):
	disturb(s)
	s.alert = true
	s.quarry = quarry
	s.stretch = maxf(further,roaming(s))
	s.cooldown = s.definition.wake_delay+(HATCHING if s.in_egg() else 0.0)
	s.hatched = true
	s.restless = false
	s.returning = false
	s.breath = 0
	s.step_left = 0
	s.trail.clear()
const HATCHING := .5

func calm(s: Creature):
	s.alert = false
	s.returning = true
	s.step_left = 0
	s.reset_patrol()

# A den's time, passed on by one of its own.
func stir(s: Creature,dt: float):
	var nest := s.nest
	if nest.every<=0:
		return
	if nest.leader!=s.id:
		nest.idle += 1
		if nest.idle<40:
			return
		nest.leader = s.id
	nest.idle = 0
	nest.left -= dt
	if nest.left>0:
		return
	match nest.phase:
		CALM:
			nest.phase = RESTLESS
			nest.left = HUM
			cries.append([s.habitat,HEARD,"The walls begin to hum…" if Ground.under(s.point) else "The clay begins to hum…"])
		RESTLESS:
			nest.turn += 1
			nest.phase = SURGE
			nest.left = nest.lasts
			var far := nest.reach*(.6+.4*nest.roll(2))
			nest.goal = Scent.along(s.habitat,far*.6,far,nest.roll(3)) if Ground.under(s.point) else s.habitat+Vector2.from_angle(nest.roll(3)*TAU)*far*.8
			cries.append([s.habitat,HEARD,"The nest boils over!"])
		SURGE:
			nest.phase = CALM
			nest.left = nest.wait()

# Every one of its kind in hearing comes, from other dens too. A Queen's call
# also hatches eggs, those nearest her first, even where one was broken before,
# and sends them at everybody who has struck her in turn. The number grows with
# the square of how many that is, so a crowd is no answer to her: five for five
# travellers, thirteen for eight, all twenty for ten.
const CLUTCH := .2
func summon(s: Creature,brood:=false):
	var reach: float = s.definition.scream_radius
	var after: Array = s.contributors.keys()
	if after.is_empty():
		after = [s.quarry]
	var eggs := []
	var n := 0
	for m in actors:
		if m==s or m.alert or m.just_spawned or m.definition.get("kind","")!=s.definition.kind or m.habitat.distance_to(s.point)>reach:
			continue
		settle(m)
		if m.forms and m.forms[m.form].lies_low==2:
			if brood and (m.health<=0 or m.in_egg()) and Scent.distance(m.habitat,s.point)<=reach:
				eggs.append(m)
		elif m.health>0 and away(m,s.point)<=reach:
			rouse(m,after[n%after.size()] if brood else s.quarry,reach)
			n += 1
	eggs.sort_custom(func(a,b): return a.habitat.distance_squared_to(s.point)<b.habitat.distance_squared_to(s.point) if a.habitat!=b.habitat else a.id<b.id)
	for m in eggs.slice(0,ceili(CLUTCH*after.size()*after.size())):
		if m.health<=0:
			place_creature(m)
		rouse(m,after[n%after.size()],reach)
		n += 1

# One step toward somewhere, round whatever corners lie between.
func tread(s: Creature,goal: Vector2,step: float,dt: float):
	if not Ground.under(s.point):
		move_creature(s,goal,step)
		return
	s.step_left -= dt
	if s.step_left<=0 or s.point.distance_squared_to(s.step_goal)<.1:
		s.step_left = .2
		s.step_goal = Scent.toward(s.point,goal)
	# Straight for it once it is in sight: it may be moving.
	move_creature(s,goal if s.step_goal.distance_squared_to(goal)<4.0 else s.step_goal,step)

func move_creature(s: Creature,goal: Vector2,step: float):
	if goal==s.point and not s.definition.underfoot:
		return
	# Creatures climb and descend at the same pace as travellers (motion.gd).
	var ease: float = motion.pace(motion.grade(s.point,goal-s.point))
	if ease<motion.STAIR and motion.map.on_stair(s.point):
		ease = motion.STAIR
	step *= ease
	var next := s.point.move_toward(goal,step)
	if motion.weather!=null and not motion.weather.bare:
		next = slither(s,goal,step)
	if not s.alert and step < goal.distance_to(s.point):
		s.facing = s.point.direction_to(goal)
	if roster.melee:
		next = roster.melee.settle(s.place,next,s.near)
	else:
		for i in s.near:
			var other := actors[i]
			var spacing: float = s.definition.radius + other.definition.radius
			if other.health>0 and next.distance_to(other.point)<spacing:
				next = other.point + other.point.direction_to(next)*spacing
	if next != s.point:
		s.point = motion.constrain(s.point,next,false)

# A creature on snow wades and slides as travellers do (motion.gd footing). It
# keeps no speed of its own, so what it slides with is remembered from its last
# step: SKID seconds of it on bare ice, less on snow. It swings wide of its
# turns, and runs on a little past whoever steps aside.
const SKID := .85
const TICK := 1.0/60
func slither(s: Creature,goal: Vector2,step: float) -> Vector2:
	var way := goal-s.point
	var foot: Array = motion.footing(s.point,way,motion.grade(s.point,way))
	if not foot:
		s.skid = Vector2.ZERO
		return s.point.move_toward(goal,step)
	var lag: float = SKID*foot[0].y
	var last: Vector2 = s.skid if roster.clock-s.skidded<.1 else Vector2.ZERO
	s.skid = way.limit_length(step*foot[0].x).lerp(last,lag/(lag+TICK))
	s.skidded = roster.clock
	return s.point+s.skid+foot[1]*TICK

func bite(s: Creature, direction: Vector2,share:=1.0):
	s.cooldown = s.definition.bite_interval
	s.lunge = .28
	if invincible:
		return
	var guard := player.balance/player.capacity
	var exposure := (1-player.facing.dot(direction))*.5
	var lore = player.lore.get(s.definition.get("kind",""))
	if rng.randf()<.06+.24*guard*(1-exposure)+player.dodge+(lore[0] if lore else 0.0)-s.definition.get("accuracy",0.0):
		log_event("You evade the bite.")
		return
	var damage: float = (s.definition.damage-s.definition.guard_reduction*guard)*(1+.4*exposure)*share
	player.health = maxf(0,player.health-damage)
	if player.health<=0:
		player.blow = damage
		player.lain = 0
		player.hands.clear()
		player.raised = null
		player.mending = 0
		care.release()
	player.flash = .2
	log_event("You fall." if player.health<=0 else "Something strikes you." if Shun.is_one(s) else "The %s bites you." % s.definition.name)

# Absorb sideways drift only while actively pressing into the same opponent.
# Keep the original speed for a natural coast after releasing the toggle.
func _move(heading: Vector2, active: bool, dt: float):
	if active and engaged and engaged.health>0 and not heading.is_zero_approx():
		var axis: Vector2 = motion.point.direction_to(engaged.point)
		var alignment := axis.dot(heading.normalized())
		if alignment>.8 and motion.point.distance_to(engaged.point)<=engaged.definition.reach:
			var grip := smoothstep(.8,.965,alignment)
			heading = heading.lerp(axis*heading.length(),grip)
			motion.velocity -= motion.velocity.slide(axis)*grip
	motion.step(heading,active,dt)

func step(heading: Vector2, active: bool, dt: float):
	roster.clock += dt
	if archery and archery.aiming:
		# Feet planted, whatever the cursor is doing.
		heading = Vector2.ZERO
		active = false
		motion.velocity = Vector2.ZERO
	if player.health<=0:
		player.lain += dt
		if archery:
			archery.drop()
		for s in waken([motion.point]):
			if s.health<=0:
				advance_respawn(s,dt)
		return
	var intent := prepare(heading,active,dt)
	contact(intent,dt,true)
	if archery:
		archery.advance(self,dt)
	strike()
	retaliate()
	if ward:
		ward.suffer(0)

# Whom a creature is about: the hero, or Barrow.
func minded(s: Creature):
	var here := motion.storey==0
	var mine: bool = here and s.alert and s.quarry!=ward.WHO and keeps(s,motion.point)
	var near := s.point.distance_to(motion.point) if here and heeds(s,motion.point,motion.velocity.length()) else INF
	if not mine and ward.draws(s,near):
		s.quarry = ward.WHO
		return ward.fight
	if s.quarry==ward.WHO:
		s.quarry = ""
	return self

func prepare(heading: Vector2,active: bool,dt: float) -> Vector2:
	_move(heading,active,dt)
	care.advance(player,dt)
	message_time -= dt
	player.steady(dt)
	return orient(heading,active)

# Prediction and the server turn from the same intent, even at a solid body.
func orient(heading: Vector2,active: bool) -> Vector2:
	# Releasing the toggle preserves momentum. Active braking cancels intent.
	var intent: Vector2 = heading if active else motion.velocity
	if not intent.is_zero_approx():
		player.facing = intent.normalized()
	return intent

var leaned := -1             # the stone they lean on, since when, and until when
var leaned_from := 0.0
var leaned_at := -1.0

# Whom they are fighting, once everybody near has been looked at.
func take_on(target: Creature):
	# Nobody means to hit a stone by walking into it. Lean on one and you do.
	if target and Shun.is_one(target) and target.pose==Pose.HIDE:
		if leaned!=target.place or roster.clock-leaned_at>.2:
			leaned = target.place
			leaned_from = roster.clock
		leaned_at = roster.clock
		if leaned_at-leaned_from<Shun.PRESSED:
			target = null
	if target and Wild.LakeLife.spared(self,target):
		target = null            # a camp jay is not walked into
	if archery and archery.bow:
		target = null            # the sword is away
	engaged = target
	player.exhausted = target!=null and player.balance<player.swing_cost

# contact() for the n-th traveller of this tick, among the creatures the native part has
# found near them (world.gd step). It says who shoves them, and they are shoved here.
func jostle(n: int,intent: Vector2):
	var melee := roster.melee
	melee.face(n,player.facing,intent,intent.is_zero_approx(),engaged.place if engaged else -1)
	while motion.storey==0:
		var i: int = melee.meet(motion.point)
		if i<0:
			break
		var s := actors[i]
		motion.move_to(motion.constrain(motion.point,s.point-(s.point-motion.point).normalized()*s.definition.hold_off))
	var found: int = melee.target()
	take_on(actors[found] if found>=0 else null)

# nearby: the creatures to look at; by default everyone who is up.
func contact(intent: Vector2,dt: float,advance:=false,nearby=null):
	if nearby==null:
		nearby = waken([motion.point])
	var best := .55
	var target: Creature
	for s: Creature in nearby:
		if s.health<=0:
			if advance:
				advance_respawn(s,dt)
			continue
		# The server put it to sleep this tick: beyond anyone's reach.
		if s.asleep and not advance:
			continue
		var direction: Vector2 = s.point-motion.point
		if advance:
			s.asleep = sleeps(s,direction.length())
			if s.asleep:
				continue
			var owner = nobody() if led and spares(s) else minded(s) if ward and ward.fight else self
			owner.advance_creature(s,dt)
			if owner!=self and owner.cries:
				cries.append_array(owner.cries)
				owner.cries.clear()
			direction = s.point-motion.point
		if motion.storey!=0:
			continue
		# In the air, down its hole or under the water (0.48).
		if s.pose and Wild.out_of_reach(s):
			continue
		var kind := s.definition
		# A small creature can slip past a stationary traveler. Keep swing reach
		# independent of body clearance so pursuing a tiny target is forgiving.
		if kind.underfoot:
			if direction.length()<kind.hold_off and intent.dot(direction)>0:
				motion.move_to(motion.constrain(motion.point,s.point-direction.normalized()*kind.hold_off))
		elif direction.length()<kind.hold_off:
			motion.move_to(motion.constrain(motion.point,s.point-direction.normalized()*kind.hold_off))
		var score := player.facing.dot(direction.normalized())
		if s == engaged:
			score += .09
		if direction.length()<=kind.reach and score>best and not intent.is_zero_approx():
			target = s
			best = score
	take_on(target)
	if advance:
		for cry in cries:
			if motion.storey==0 and in_hearing(cry,motion.point):
				log_event(cry[2])
		cries.clear()

static func in_hearing(cry: Array,p: Vector2) -> bool:
	return (Scent.distance(cry[0],p) if Ground.under(cry[0]) else p.distance_to(cry[0]))<=cry[1]

# An evasive animal sidesteps just after its bite. Aim reads that turn.
# Creatures well beyond a traveller's hand are harder to hit (0.48).
# Those glance off it; without glances only the misses that anybody has. A weak
# hand has it much easier while a practised one keeps the creature busy.
const BUSY := 300
func miss_chance(target: Creature,glances:=true,tick:=0) -> float:
	var kind := target.definition
	if kind.get("elusive",0.0)>0:
		return 1-Training.finds(player.hand,kind.elusive)
	var miss := player.miss
	if player.awry>0:
		miss = 1-(1-miss)*(1-player.awry)
	if kind.has("evade") and target.cooldown>kind.bite_interval-1.1:
		miss += kind.evade/(1.0+player.precision)
	var wide := Training.wide(player.hand,kind.lesson,tick-target.held<=BUSY) if glances and Tales.open(target)<=1 else 0.0
	return miss if wide<=0 else 1-(1-miss)*(1-wide)

func strike(who:="",tick:=0):
	if player.raised:
		if player.due<=0:
			come_down(who,tick)
		return
	var target := engaged
	if target and target.health>0 and player.cooldown<=0 and player.drawing<=0 and not player.exhausted:
		player.swing_direction = motion.point.direction_to(target.point)
		var opening := player.hilt and player.balance>=.95*player.capacity
		player.balance -= player.swing_cost
		player.cooldown = player.interval
		player.sheathed = false
		player.tool = ""
		if player.lag>0:
			player.raised = target
			player.due = player.lag
		else:
			blow(target,opening,who,tick)

# A heavy weapon takes its time to get there (weapons.gd lag). It falls on what it
# was meant for, or on nothing when that has gone from there or is dead by then.
const SLACK := .4             # metres further off than a blow could begin from
func come_down(who: String,tick: int):
	var target: Creature = player.raised
	player.raised = null
	if target.health<=0 or motion.storey!=0 or (target.pose and Wild.out_of_reach(target)) or target.point.distance_to(motion.point)>target.definition.reach+SLACK:
		log_event("Your blow comes down on nothing.")
		return
	blow(target,false,who,tick)

func blow(target: Creature,opening: bool,who: String,tick: int):
	if Shun.rung(self,target,who):
		return
	var roll := rng.randf()
	if Training.able(player.hand):
		target.held = tick
	if roll<miss_chance(target,false):
		log_event("Your swing misses.")
		return
	# What glances off does no harm, but it turns the creature on them. So
	# anybody can step in for somebody.
	if target.definition.bites and not unheeded and target.point.distance_to(motion.point)<=target.definition.reach:
		target.quarry = who
	if roll<miss_chance(target,true,tick):
		log_event("Your blow glances off the %s." % target.definition.name)
	elif player.feeble>0 and rng.randf()<player.feeble:
		# It landed, but there was nothing behind it (0.82, training.gd birth).
		log_event(Training.PEOPLES.hardly)
	else:
		if who:
			target.contributors[who] = tick
		var sure := Training.sure(player.hand,target.definition.lesson)
		# A weapon may do part of a blow, or more than one. What is left over
		# stays in the wound, as with an arrow.
		var soft := Shun.softened(self,target)
		target.pierced += (2 if opening or rng_double(target,sure) else 1)*Weapons.force(player,target.definition)*soft*Loan.force(player,soft>=Shun.SOFT[1])*Tales.open(target)
		var damage := floori(target.pierced+1e-6)
		target.pierced = maxf(0,target.pierced-damage)
		target.health = maxi(0,target.health-damage)
		target.flash = .16
		if target.health==0:
			fell(target)
		else:
			log_event("You strike the %s." % target.definition.name)
			if Shun.is_one(target):
				Shun.struck(self,target,who)
		Wild.LakeLife.returned(self,target,damage)

func fell(target: Creature):
	engaged = null
	# defeat, little or slaughter (creatures.json kill_lines), by
	# what it teaches this traveller; the plain line without a book.
	log_event(judge.call(target.definition) if judge.is_valid() else "The %s falls." % target.definition.name)
	if target.definition.get("brood_calls",0.0)>0:
		hush(target)
	if Shun.is_one(target):
		Shun.fallen(self,target)
	defeated.emit(target.definition,target.point)

# An arrow finds a creature. force is how much of a blow it does, twice that
# when it is a lucky one. Aim decides whether it meets anything, so there is no
# roll to miss, but it glances off a creature well beyond the archer's hand as
# often as a swing goes wide of one. Returns the whole blows it has made up:
# only those take Health, and only those count toward what a kill teaches.
const BLUNTED := .25         # below this it barely marks what it hits

# Whether an arrow goes by something elusive, for whoever watches no more than
# any arrow that finds nothing. It only makes the thing run.
func dodges(target: Creature) -> bool:
	if target.definition.get("elusive",0.0)<=0 or rng.randf()>=miss_chance(target):
		return false
	target.fright = FRIGHT
	return true

func pierce(target: Creature,force: float,who:="",tick:=0) -> int:
	if Shun.folded(target):
		log_event("Your arrow skips off a stone.")
		return 0
	var wide := Training.wide(player.hand,target.definition.lesson,tick-target.held<=BUSY) if Tales.open(target)<=1 else 0.0
	if Training.able(player.hand):
		target.held = tick
	force *= Tales.open(target)
	var dealt := 0
	if wide>0 and target.definition.get("elusive",0.0)<=0 and rng.randf()<wide:
		log_event("Your arrow glances off the %s." % target.definition.name)
	else:
		if player.kindled>1:
			force *= Loan.force(player,Shun.softened(self,target)>=Shun.SOFT[1])
		target.pierced += force*(2 if rng_double(target) else 1)
		target.flash = .16
		if target.pierced>=1-1e-6:
			# On borrowed warmth one arrow may do more than one.
			dealt = floori(target.pierced+1e-6) if player.kindled>1 else 1
			target.pierced = maxf(0,target.pierced-dealt)
			target.health = maxi(0,target.health-dealt)
			if who:
				target.contributors[who] = tick
		if target.health==0:
			fell(target)
			Wild.LakeLife.returned(self,target,dealt)
			return dealt
		Wild.LakeLife.returned(self,target,dealt)
		log_event(("Your blunt arrow bounces off the %s." if force<BLUNTED else "Your arrow strikes the %s.") % target.definition.name)
	provoke(target,who)
	return dealt

# With their Queen dead the rest of them have nothing to fight for just now.
func hush(queen: Creature):
	cries.append([queen.point,HEARD*1.5,"The humming stops. The hive falls silent."])
	for m in actors:
		if m!=queen and m.health>0 and m.definition.get("kind","")==queen.definition.kind and m.point.distance_to(queen.point)<=queen.definition.scream_radius:
			calm(m)
			m.stretch = 0
			m.nest.phase = CALM
			m.nest.left = m.nest.wait()+20

# A second blow: Force, Vanguard and Fitness always; Fury when badly hurt
# and a creature study against its kind (0.40). With the sword, extra is what a
# trained hand has over an easy creature (Training.sure). Draws from the generator only
# when there is a chance, so seeded replays without them are unchanged.
func rng_double(target: Creature,extra:=0.0) -> bool:
	var chance := player.bonus_hit
	if player.fury>0 and player.health<player.vitality*player.fury_below:
		extra = 1-(1-extra)*(1-player.fury)
	var lore = player.lore.get(target.definition.get("kind",""))
	if lore:
		extra = 1-(1-extra)*(1-lore[1])
	if extra>0:
		chance = 1-(1-chance)*(1-extra)
	return chance>0 and rng.randf()<chance

func retaliate(who:="",tick:=0,nearby=null):
	if motion.storey!=0:
		return
	if nearby==null:
		nearby = roster.list
	for s: Creature in nearby:
		if s.quarry==who and s.health>0 and s.alert and s.cooldown<=0 and s.point.distance_to(motion.point)<s.definition.hold_off+.12:
			var before := player.health
			bite(s,motion.point.direction_to(s.point))
			s.swept = s.definition.get("sweep",0.0)>0
			# Challenge earns credit only when the redirected attack arrives.
			if who and s.intercept==who and tick<=s.intercept_until:
				s.contributors[who] = tick
			s.intercept = ""
			wounded(s,who,tick,before)
			if player.health<=0:
				return

# What a bite that has just landed is remembered for.
func wounded(s: Creature,who: String,tick: int,before: float):
	if who:
		s.drew[who] = tick
		# A wound worth a Healer's hand: eight Health in one bite, or in
		# several small ones (0.48). Further bites may land before the
		# first eight Health flow back.
		s.nips[who] = s.nips.get(who,0.0)+before-player.health
		if s.nips[who]>=care.MIN_SUPPORT:
			s.nips.erase(who)
			if not s.bites.has(who) or tick-s.bites[who].tick>600:
				s.bites[who] = {"tick":tick,"aid":{}}
			s.bites[who].tick = tick
	if player.health<=0:
		if who:
			s.felled[who] = player.blow
		motion.velocity = Vector2.ZERO

# A blow wide enough for more than one (0.49): anyone else standing before a
# creature that has just bitten takes the edge of it. Beside or behind it they
# are safe, so who holds its eye, and where they stand, decides who is hurt.
const EDGE := .65
func brushed(s: Creature,who:="",tick:=0):
	if motion.storey!=0 or player.health<=0 or s.quarry==who:
		return
	var there: Vector2 = motion.point-s.point
	if there.length()>s.definition.hold_off+s.definition.sweep or s.facing.dot(there.normalized())<.35:
		return
	var before := player.health
	bite(s,-there.normalized(),EDGE)
	wounded(s,who,tick,before)
