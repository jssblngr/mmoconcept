# What everybody is told of whoever is about (picture.gd, album.gd) against the
# whole picture as it was (protocol.gd encode_snapshot): the same people and
# creatures, in the same places, doing the same, round for round. Then with
# datagrams lost, in a crowd far too large to be told of in full, and through a
# doorway of the hive.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/picture.gd
# Parts to run side by side: -- same, -- lost, -- crowd, -- rest.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Picture = preload("res://picture.gd")
const Album = preload("res://album.gd")
const Encounter = preload("res://encounter.gd")
const Weigh = preload("res://tests/weigh.gd")
var checks := 0
var failures := 0
var small := 0            # embers that burn low, of those compared
var dressed := 0          # and those who show their gloves and have their sword away
var world
var places: Dictionary

func check(ok,what: String):
	checks += 1
	if not ok:
		failures += 1
		if failures<12:
			printerr("ERROR: FAIL "+what)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	for part in ["same","lost","crowd","rest"]:
		if args.is_empty() or part in args:
			call(part)
	if args.is_empty() or "same" in args:
		check(small>100,"with small embers among them (%d)" % small)
		check(dressed>100,"and people in their own clothes (%d)" % dressed)
	print("Picture: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func begin(many: int,way: String,seed_: int,kinds:="bear,wolf,boar"):
	var w = Weigh.new()
	w.given.merge({"many":str(many),"way":way,"seed":str(seed_),"kinds":kinds,"ranks":"12"},true)
	seed(seed_)
	world = World.new(Motion.new(),"user://picture%d" % seed_)
	w.world = world
	world.habitat.rng.seed = seed_
	world.habitat.spawn_rng.seed = seed_
	world.clock.start(["hour=22","moon=full"])
	world.weather.start(world.clock,["weather=fair"],7)
	world.folk.start(world.clock.hour)
	w.bots.motion = world.habitat.motion
	w.settle_in(many)
	places = world.habitat.roster.places
	embers()
	clothes()
	return w

# Some of the Fighters have an ember of their own (coal.gd), out or put away, and
# one of them has let it go dark.
func embers():
	var n := 0
	for g in world.people.values():
		if g.book.profession!="Fighter":
			continue
		n += 1
		if n%3:
			continue
		g.book.visits.append(preload("res://coal.gd").LIT)
		g.book.lessons["Tending"] = g.book.Training.threshold(4+n) if n%2 else 0
		g.book.apply_training()
		g.book.show_stone(n%4!=0)
		g.book.dark = n==9
		g.changed = true

# And some show the clothes they wear, with gloves among them or a sword away.
func clothes():
	var n := 0
	for g in world.people.values():
		n += 1
		g.book.geared = n%2==0
		g.book.worn.Gloves = "leather_gloves" if n%3 else ""
		if n%4==0 and g.book.worn.Right=="":
			g.book.sheathe(true)
		g.changed = true

func after():
	for g in world.people.values():
		g.fight.events.clear()
		g.changed = false
	world.notices.clear()

# One client: what it holds after this round, and what it would have been told.
class Client:
	var g
	var album := Album.new()
	var lost := 0.0
	var bytes := 0
	var most := 0
	var parts := 0
	var rounds := 0
	func hear(world,board,places,dice) -> Array:
		var told: Array = world.picture(g,board)
		for b in world.introductions(g):
			album.learn(b)
			bytes += b.size()
		var frame := []
		rounds += 1
		for b in told:
			bytes += b.size()
			most = maxi(most,b.size())
			parts += 1
			if dice.randf()<lost:
				continue
			frame = album.take(b,places,g.who)
		return frame

const NAMES := ["point","velocity","facing","health","balance","cooldown","swing","flash","exhausted","mantle","head","simulated","engaged","tending","spirit","profession","stone","vitality","self care","fall","mending","shirt","pants","boots","hood","body","storey","left","right","bow","drawn","arrow","shot","dagger","guise","dark","moonlight","giving","beats","mud","ember","geared","sheathed","gloves","torch","own light","tool","mood"]
# How exact each is: what a byte or a half can hold.
func alike(k: int,a,b,row: Array) -> bool:
	match k:
		0: return a.distance_to(b)<.0004
		1: return row[36].is_empty() or a.distance_to(b)<.02      # only told where it is needed
		2: return a==b or absf(a.angle_to(b))<.0005
		6: return row[5]<=0 and row[7]<=0 or absf(a.angle_to(b))<.0005 or a==b
		3,4,14: return absf(a-b)<=.4 and (a<=0)==(b<=0) and (a>=100)==(b>=100)
		5,7,20: return absf(a-b)<.003
		11,12: return true                                       # one's own only
		30: return absf(a-b)<.005
		31: return a==b or not row[29]                           # nobody sees it without the bow
		32: return a.size()==b.size() and (a.is_empty() or a[0]==b[0] and a[1]==b[1] and absf(a[2].angle_to(b[2]))<.001 and absf(a[3]-b[3])<.001)
		36: return a.size()==b.size() and (a.is_empty() or absf(a[0]-b[0])<.005 and absf(a[1]-b[1])<.07 and a[2]==b[2])
		38: return row[37]==0 or a==b
		40: return absf(a-b)<.005
	return a==b

func compare(c: Client,frame: Array,where: String):
	var g = c.g
	var long := StreamPeerBuffer.new()
	Protocol.put_row(long,world.row_of(g.who),world.habitat.actors)
	check(Picture.own_row(world,g)==long.data_array,"%s, tick %d: one's own row, written directly\n %s\n %s" % [where,world.tick,Picture.own_row(world,g).hex_encode(),long.data_array.hex_encode()])
	var old: Array = Protocol.decode_snapshot(Protocol.encode_snapshot(world.snapshot(g),world.habitat.actors),places)
	check(frame.size()==16 and frame[0]==old[0],where+": a frame every round")
	if frame.size()!=16:
		return
	for name_tag in old[1]:
		if not frame[1].has(name_tag):
			check(false,"%s, tick %d: %s is not told of %s, %.1f m off" % [where,world.tick,g.who,name_tag,world.people[name_tag].fight.motion.point.distance_to(g.eye())])
			continue
		var a: Array = old[1][name_tag]
		var b: Array = frame[1][name_tag]
		small += int(a[40]<1.0)
		dressed += int(a[41] and a[42] and a[43]!="")
		for k in NAMES.size():
			var same: bool = a[k]==b[k] if name_tag==g.who else alike(k,a[k],b[k],a)
			if not same:
				check(false,"%s, tick %d: %s has %s of %s as %s and not %s" % [where,world.tick,g.who,NAMES[k],name_tag,b[k],a[k]])
		checks += 1
	for name_tag in frame[1]:
		if not old[1].has(name_tag):
			# Told of a moment ago, and gone out of sight since.
			check(world.people.has(name_tag) and world.people[name_tag].fight.motion.point.distance_to(g.eye())>World.INTEREST,"%s, tick %d: %s still sees %s" % [where,world.tick,g.who,name_tag])
	for i in old[11]:
		var off: bool = not frame[5][i]
		if off or Vector2(frame[2][i*11],frame[2][i*11+1]).distance_to(Vector2(old[2][i*11],old[2][i*11+1]))>.0004:
			check(false,"%s, tick %d: creature %d %s" % [where,world.tick,i,"is missing" if off else "is elsewhere"])
			continue
		var facing := Vector2(old[2][i*11+2],old[2][i*11+3])
		check(facing.length()<.5 or absf(facing.angle_to(Vector2(frame[2][i*11+2],frame[2][i*11+3])))<.002,"faces the same way")
		for k in range(4,11):
			if absf(old[2][i*11+k]-frame[2][i*11+k])>(.05 if k==8 and old[2][i*11+k]>16 else .004):
				check(false,"%s: creature %d has %s at %d and not %s" % [where,i,frame[2][i*11+k],k,old[2][i*11+k]])
	for i in frame[11]:
		if not old[5][i]:
			check(world.habitat.actors[i].point.distance_to(g.eye())>World.INTEREST-.01,"%s: creature %d is still seen, %.1f m off" % [where,i,world.habitat.actors[i].point.distance_to(g.eye())])
	var folk := {}
	for r in frame[8]:
		folk[r[0]] = r
	for r in old[8]:
		check(folk.has(r[0]) and folk[r[0]][1].distance_to(r[1])<.0004 and folk[r[0]].slice(2)==r.slice(2),"%s: %s as %s and not %s" % [where,r[0],folk.get(r[0]),r])
	for k in [3,4,6,7,9,10,12,13]:
		check(old[k]==frame[k],"%s: the rest, %d: %s and not %s" % [where,k,frame[k],old[k]])

func same():
	for go in [[60,"hunt",5],[70,"mixed",6]]:
		var bots = begin(go[0],go[1],go[2])
		var clients: Array[Client] = []
		for i in range(0,go[0],7):
			var c := Client.new()
			c.g = world.people[Weigh.called(i)]
			clients.append(c)
		var dice := RandomNumberGenerator.new()
		for t in 900:
			bots.steer_all()
			busy_hands(t)        # before the tick, as whatever people do comes in
			world.step()
			if world.tick%3==0:
				var board = world.board()
				for c in clients:
					if c.g.light==null:
						compare(c,c.hear(world,board,places,dice),go[1])
				after()
		var each := 0.0
		for c in clients:
			each += c.bytes/float(c.rounds)/clients.size()
			check(c.most<=Protocol.DATAGRAM,"nothing over one datagram (%d)" % c.most)
		print("%s: %.0f bytes a round each, %.1f kB a second" % [go[1],each,each*20/1000])

# Things that seldom happen, so that all of them do.
func busy_hands(t: int):
	var who: Array = world.people.keys()
	var g = world.people[who[(t*7)%who.size()]]
	if t%11==0:
		g.book.worn.Mantle = ["","flax","rust","tide"][t/11%4]
		g.changed = true
	if t%37==0:
		g.book.earth.mud = 5.0 if g.book.earth.mud<=0 else 0.0
	if t%53==0 and g.fight.player.health>0:
		g.fight.archery.bow = not g.fight.archery.bow
	if t%61==0 and g.fight.player.health>0:
		g.fight.archery.latest = {"number":t,"from":g.fight.motion.point,"way":Vector2.from_angle(t),"far":7.5,"left":.5}
	if t%71==0:
		g.book.moon.left = 200.0
	if t%83==0 and g.fight.player.health>1:
		g.fight.player.health = maxf(1.0,g.fight.player.health*.6)
		g.fight.player.flash = .2
	if t%97==0:
		# Somebody goes, and somebody comes back.
		var away = world.people[who[(t*3)%who.size()]]
		if away.fight.player.health>0:
			away.fight.motion.point += Vector2(40,3)
	if t%5==0:
		g.fight.player.giving = .24
		g.fight.player.beats = t&255
		var to = world.people[who[(t*13)%who.size()]]
		g.fight.player.given_to = to.fight.get_instance_id()

# One datagram in ten gone. Nobody is lost sight of for long, and nothing that
# stands still is left as it was.
func lost():
	var bots = begin(60,"mixed",9)
	var clients: Array[Client] = []
	for i in range(0,60,6):
		var c := Client.new()
		c.g = world.people[Weigh.called(i)]
		c.lost = .1
		clients.append(c)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var missing := {}
	var worst := 0
	var frames := 0
	var wrong := 0
	for t in 900:
		bots.steer_all()
		world.step()
		if world.tick%3!=0:
			continue
		var board = world.board()
		for c in clients:
			var frame := c.hear(world,board,places,dice)
			if frame.is_empty():
				continue
			frames += 1
			for name_tag in world.snapshot(c.g)[1]:
				var key := [c.g.who,name_tag]
				if frame[1].has(name_tag):
					missing.erase(key)
					var there: Vector2 = frame[1][name_tag][0]
					wrong += int(there.distance_to(world.people[name_tag].fight.motion.point)>1.5)
				else:
					missing[key] = missing.get(key,0)+1
					worst = maxi(worst,missing[key])
		after()
	check(frames>clients.size()*250,"nine in ten make a frame (%d)" % frames)
	check(worst<=6,"with one in ten lost nobody is out of sight for more than a moment (%d rounds)" % worst)
	check(wrong<frames/100,"nor far from where they are (%d of %d frames)" % [wrong,frames])

# Four hundred in one place: more than could be told of at once.
func crowd():
	var bots = begin(400,"crowd",12)
	var viewer = world.people[Weigh.called(210)]
	var c := Client.new()
	c.g = viewer
	var dice := RandomNumberGenerator.new()
	var told_at := {}
	var worst_near := 0
	var worst := 0
	for t in 300:
		bots.steer_all()
		# Nobody may stand still here, or it would be too easy.
		for g in world.people.values():
			g.fight.player.facing = Vector2.from_angle(t*.1+g.number)
		world.step()
		if world.tick%3!=0:
			continue
		var before := c.bytes
		var frame := c.hear(world,world.board(),places,dice)
		if t>60:
			check(c.bytes-before<Picture.BUDGET*1.35,"no more than may be told in a round (%d)" % (c.bytes-before))
			for name_tag in frame[15]:
				told_at[name_tag] = world.tick
			for g in world.people.values():
				if g==viewer:
					continue
				var d: float = g.fight.motion.point.distance_to(viewer.fight.motion.point)
				if d<World.INTEREST-2:
					check(frame[1].has(g.who),"%s, %.1f m off, is there at all" % [g.who,d])
					if t>120:
						var gap: int = world.tick-told_at.get(g.who,0)
						worst = maxi(worst,gap)
						if d<4:
							worst_near = maxi(worst_near,gap)
		after()
	check(c.most<=Protocol.DATAGRAM,"each fits a datagram (%d)" % c.most)
	print("four hundred in one place: %.1f kB a second, told of whoever is near within %d ticks and of anybody within %d" % [c.bytes/float(c.rounds)*20/1000,worst_near,worst])
	check(worst<=80,"everybody is told of now and then (%d)" % worst)
	check(worst_near<=20,"and of those close by often (%d)" % worst_near)

func rest():
	world = World.new(Motion.new(),"user://rest")
	places = world.habitat.roster.places
	for who in ["Mara","Thorn","Birch"]:
		world.join(who,world.people.size()+2)
	var a = world.people.Mara
	var b = world.people.Thorn
	var map = world.habitat.motion.map
	# Through a doorway: each on their own side of it, kilometres apart.
	var seam: Dictionary = map.seams[0]
	a.fight.motion.point = world.habitat.motion.free_spot(seam.at-seam["in"]*2)
	b.fight.motion.point = world.habitat.motion.free_spot(seam.at+seam.shift+seam["in"]*4)
	world.wake_around(a.fight.motion.point)
	world.wake_around(b.fight.motion.point)
	var dice := RandomNumberGenerator.new()
	var one := Client.new()
	one.g = a
	var frame := []
	for t in 60:
		world.step()
		if world.tick%3==0:
			frame = one.hear(world,world.board(),places,dice)
			compare(one,frame,"by a doorway")
			after()
	check(frame[1].has("Thorn"),"a friend beyond the doorway is told of")
	# Gone means gone, at once.
	b.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	for t in 12:
		world.step()
		if world.tick%3==0:
			frame = one.hear(world,world.board(),places,dice)
			after()
	check(frame[1].has("Thorn"),"and beside one")
	world.leave("Thorn")
	while world.tick%3!=2:
		world.step()
	world.step()
	frame = one.hear(world,world.board(),places,dice)
	after()
	check(not frame[1].has("Thorn"),"whoever signs out is gone in the same round")
	# Back again: known by a new number and still themselves.
	check(world.join("Thorn",9)=="","back")
	world.people.Thorn.fight.motion.point = a.fight.motion.point+Vector2(3,0)
	for t in 6:
		world.step()
		if world.tick%3==0:
			frame = one.hear(world,world.board(),places,dice)
			after()
	check(frame[1].has("Thorn") and frame[1].Thorn[15]==world.people.Thorn.book.profession,"and seen again")
	# A client that lost its line and came back is told everything afresh.
	world.leave("Mara")
	world.join("Mara",12)
	a = world.people.Mara
	one = Client.new()
	one.g = a
	for t in 6:
		world.step()
		if world.tick%3==0:
			frame = one.hear(world,world.board(),places,dice)
			compare(one,frame,"back again")
			after()
	# Cut or odd bytes are no crash.
	var bytes: PackedByteArray = world.picture(a,world.board())[-1]
	for n in range(8,bytes.size(),7):
		Album.new().take(bytes.slice(0,n),places,"Mara")
	check(true,"cut short")
