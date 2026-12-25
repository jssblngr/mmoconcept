# What a crowd costs the server, in one process and without a network: a
# measurement and a comparison, not a pass or fail suite. The travellers hunt,
# mend, fall, are raised, walk about and stand about.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/weigh.gd -- many=100 way=mixed
# way    mixed: three in ten in Pebblewick, half of them walking, and the rest in
#        parties of five among creatures. crowd: all in one place. hunt: all in parties.
# kinds= what the parties hunt, and ranks= how practised they are: with
#        kinds=bear,wolf ranks=8 many of them fall.
# ticks  how many are measured, after warm= ticks to settle.
# thrift=yes: as a server does that is short of time (World.thrifty).
# old=yes sends the whole picture as it was before picture.gd.
# trace= a file for a line of digests every tick of everything sent, and
#        in the end of everything saved. The same seed on two versions of the
#        game must give the same file when play has not been touched.
# tools/weigh.sh adds which functions the time goes to.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Training = preload("res://training.gd")
const Party = preload("res://tests/party.gd")
const Balance = preload("res://tests/balance.gd")
const KINDS := ["bristleback","boar","stoat","hound","fox","wolf","strider"]
var given := {"many":"100","way":"mixed","ticks":"600","warm":"600","seed":"1","trace":"","ranks":"60","watch":"","weather":"","kinds":",".join(KINDS),"thrift":"no","scribe":"yes","old":"no"}
var world
var bots := Party.new()
var parties := []            # {"den","people","foes"}
var idlers := []
var request := 0
var trace: FileAccess
var digest: HashingContext
var sent := 0                # bytes, and messages
var messages := 0
var spent := {"step":0,"look":0,"picture":0,"record":0,"works":0}
var fought := 0             # travellers with a creature before them, over all ticks
var fell := 0
var risen := 0

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		printerr("ERROR: only with disposable storage: XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX)")
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	run.call_deferred()

static func called(i: int) -> String:
	return "Bot"+char(97+i/26)+char(97+i%26) if i<676 else "Bud"+char(97+(i-676)/26)+char(97+(i-676)%26)

func run():
	var many := int(given.many)
	seed(int(given.seed))
	if given.trace:
		trace = FileAccess.open(given.trace,FileAccess.WRITE)
	world = World.new(Motion.new(),"user://weigh")
	var threat: Callable = world.making.threat
	world.making.close()
	world.making = World.Hands.new(world.habitat.motion,int(given.seed)+1)
	world.making.threat = threat
	world.habitat.rng.seed = int(given.seed)
	world.habitat.spawn_rng.seed = int(given.seed)
	world.clock.start(["hour=14"])
	world.weather.start(world.clock,Array(given.weather.split(",")) if given.weather else ["weather=fair"],7)
	world.folk.rng.seed = int(given.seed)
	world.coach.rng.seed = int(given.seed)
	world.draw.dice.seed = int(given.seed)
	world.named.dice.seed = int(given.seed)
	world.weather.new_stars.chance.seed = int(given.seed)
	world.folk.start(world.clock.hour)
	bots.motion = world.habitat.motion
	settle_in(many)
	if "thrifty" in world:
		world.thrifty = given.thrift=="yes"
	# As on a server, unless scribe=no.
	if given.scribe=="yes" and "scribe" in world:
		world.scribe = load("res://server/scribe.gd").new()
		load("res://archive.gd").scribe = world.scribe
		world.scribe.start()
	var warm := int(given.warm)
	var ticks := int(given.ticks)
	var each := PackedInt64Array()
	if EngineDebugger.is_active():
		EngineDebugger.set_meta("weigh",true)
	var yards := PackedInt64Array()
	for t in warm+ticks:
		if t>=warm and t%3==0:
			yards.append(yardstick())
		if t==warm:
			for k in spent:
				spent[k] = 0
			sent = 0
			messages = 0
			fought = 0
			fell = 0
			risen = 0
			world.writes = 0
			world.write_usec = 0
			if EngineDebugger.is_active():
				EngineDebugger.profiler_enable("servers",true,[2000,given.watch=="native"])
		steer_all()
		if trace:
			digest = HashingContext.new()
			digest.start(HashingContext.HASH_MD5)
		var began := Time.get_ticks_usec()
		world.step()
		var stepped := Time.get_ticks_usec()
		spent.step += stepped-began
		if world.tick%3==0:
			send_all()
		each.append(Time.get_ticks_usec()-began)
		world.notices.clear()
		for g in world.people.values():
			var stands: bool = g.fight.player.health>0
			fought += int(g.fight.engaged!=null)
			fell += int(g.get_meta("stood",true) and not stands)
			risen += int(stands and not g.get_meta("stood",true))
			g.set_meta("stood",stands)
		if trace:
			trace.store_line("%d %s" % [world.tick,digest.finish().hex_encode()])
	if EngineDebugger.is_active():
		EngineDebugger.profiler_enable("servers",false)
	if trace:
		for g in world.people.values():
			g.dirty = true
			world.checkpoint(g)
			if "scribe" in world and world.scribe:
				world.scribe.settle(world.path_for(g.who))
			trace.store_line("%s %s %s" % [g.who,FileAccess.get_md5(world.path_for(g.who)),g.fight.motion.point])
		trace.close()
	each = each.slice(warm)
	yards.sort()
	var pace := yards[yards.size()/2]/YARD
	var total := 0
	for v in each:
		total += v
	each.sort()
	print("%d %s, seed %s: at an even pace %.2f ms a tick, step %.2f, sending %.2f. As it went (x%.2f): %.2f ms a tick, middle %.2f, 95 in 100 under %.2f · step %.2f (saving %.2f of it, %.1f files) · look %.2f · pictures %.2f · records %.2f · works %.2f · %.1f kB/s each in %.1f messages · %d creatures up, %.0f in 100 people fighting, %d falls, %d risen" % [
		many,given.way,given.seed,total/1000.0/ticks/pace,spent.step/1000.0/ticks/pace,(total-spent.step)/1000.0/ticks/pace,pace,total/1000.0/ticks,each[ticks/2]/1000.0,each[ticks*95/100]/1000.0,spent.step/1000.0/ticks,world.write_usec/1000.0/ticks,world.writes/float(ticks),
		spent.look/1000.0/ticks,spent.picture/1000.0/ticks,spent.record/1000.0/ticks,spent.works/1000.0/ticks,
		sent/1000.0/many/(ticks/60.0),messages/float(many)/(ticks/60.0),world.habitat.roster.up.size(),100.0*fought/many/ticks,fell,risen])
	if "scribe" in world and world.scribe:
		print("  written in the background: %d files, %.2f ms each, %d still waiting" % [world.scribe.written,world.scribe.usec/1000.0/maxi(1,world.scribe.written),world.scribe.backlog()])
		world.scribe.close()
	# The debugger has to get the last word through.
	for i in 5:
		await process_frame
	quit()

func settle_in(many: int):
	var home := many*3/10 if given.way=="mixed" else many if given.way=="crowd" else 0
	var kinds: PackedStringArray = given.kinds.split(",")
	var dens: Array = world.habitat.motion.map.dens.filter(func(d): return d.creature in kinds and d.at.y>1200 and d.at.y<8000)
	var teams := ceili((many-home)/5.0)
	for i in many:
		var who := called(i)
		world.join(who,i+2)
		var g = world.people[who]
		var spot: Vector2
		var role := "Fighter"
		var town := i<home
		if town:
			var across := ceili(sqrt(home))
			spot = Motion.START+Vector2((i%across-across/2)*(1.6 if given.way=="crowd" else 2.5),(i/across-across/2)*(1.6 if given.way=="crowd" else 2.5))
			role = ["Fighter","Healer"][i%2]
			idlers.append(g)
		else:
			var n := (i-home)/5
			var place := (i-home)%5
			if place==0:
				var den: Dictionary = dens[n*dens.size()/teams]
				var tag := "%s/%s/" % [World.Encounter.Map.tile_name(den.tile),den.name]
				parties.append({"den":den,"people":[],"foes":[],"quiet":0,"own":world.habitat.actors.filter(func(s): return s.origin.begins_with(tag))})
			spot = parties[-1].den.at+Vector2(-9,0)+Vector2.from_angle(place*TAU/5)*1.6
			role = "Healer" if place==4 else "Fighter"
			parties[-1].people.append(g)
		g.book.profession = role
		g.book.stone = role=="Healer"
		var lessons := Balance.spread(role,"even",int(given.ranks))
		for skill in lessons:
			g.book.lessons[skill] = Training.threshold(int(lessons[skill]))
			g.book.practice += g.book.lessons[skill]
		g.book.apply_training()
		var p = g.fight.player
		p.health = p.vitality
		p.spirit = p.spirit_max
		p.balance = p.capacity
		g.fight.rng.seed = int(given.seed)*31+i
		g.book.rolls.seed = int(given.seed)*37+i
		g.fight.motion.point = g.fight.motion.resume(spot)

# The same bit of work every time, looked at now and then: how fast this
# computer happens to be just now. 0.97 ms is what it takes on the 2.1 GHz Xeon core
# where this was written.
class Peg:
	var place := Vector2.ZERO
	var next
var pegs := []
const YARD := 970.0
func yardstick() -> int:
	if pegs.is_empty():
		for i in 4000:
			pegs.append(Peg.new())
		for i in 4000:
			pegs[i].next = pegs[(i*1777+13)%4000]
	var from := Time.get_ticks_usec()
	var peg = pegs[0]
	var by := {}
	for i in 1500:
		peg.place += Vector2(.1,.2)
		by[i&63] = peg
		peg = peg.next
	return Time.get_ticks_usec()-from

func steer_all():
	var t: int = world.tick
	for i in idlers.size():
		var g = idlers[i]
		if g.fight.player.health<=0:
			request += 1
			world.action(g,request,"return","","")
			continue
		# Half stand about. The rest go round and stop now and then, as people do.
		var walks: bool = i%2==1 and (t/240+i)%4!=0
		world.steer(g,g.sequence+1,Vector2.RIGHT.rotated(t*.01+i/5) if walks else Vector2.ZERO,walks)
	for team in parties:
		if t%30==0:
			var at: Vector2 = team.people[0].fight.motion.point
			if at.distance_to(team.den.at)>70:
				at = team.den.at
			# Their den is never empty for long, or they would soon only stand there.
			var own: Array = team.own
			if own.all(func(s): return s.health<=0):
				team.quiet += 30
				if team.quiet>=60:
					for s in own:
						world.habitat.place_creature(s)
			else:
				team.quiet = 0
			team.foes = world.habitat.about(at,45.0).map(func(i): return world.habitat.actors[i]).filter(func(s): return s.definition.bites and s.health>0)
		for g in team.people:
			if g.has_meta("gone"):
				# Home by the font. Back to the others after a while, as if they had walked.
				if g.get_meta("since",0)==0:
					g.set_meta("since",t)
				if t-g.get_meta("since")>300:
					g.remove_meta("gone")
					g.remove_meta("since")
					g.fight.player.health = g.fight.player.vitality
					g.fight.motion.point = g.fight.motion.resume(team.den.at+Vector2(-9,0))
				world.steer(g,g.sequence+1,Vector2.ZERO,false)
				continue
			bots.bot(world,g,team.people,team.foes)

func say(bytes: PackedByteArray):
	sent += bytes.size()
	messages += 1
	if trace:
		digest.update(bytes)
		if given.has("deep"):
			trace.store_line("  %d %s" % [messages,bytes.hex_encode()])

# As server/host.gd run_tick does it.
func send_all():
	var telling: bool = world.making.hurried or world.tick%World.Hands.EVERY==0
	world.making.hurried = false
	var from := Time.get_ticks_usec()
	var anew: bool = world.has_method("board") and given.old=="no"
	var once = world.board() if anew else world.look()
	spent.look += Time.get_ticks_usec()-from
	for g in world.people.values():
		from = Time.get_ticks_usec()
		if g.changed or g.fight.events:
			say(Protocol.message(Protocol.S_RECORD,[g.book.view() if g.changed else {},g.fight.events,{},""]))
		var middle := Time.get_ticks_usec()
		if anew:
			var parts: Array = world.picture(g,once)
			for b in world.introductions(g):
				say(b)
			for b in parts:
				say(b)
		else:
			say(Protocol.encode_snapshot(world.snapshot(g,once),world.habitat.actors,once.packed))
		var later := Time.get_ticks_usec()
		var works: PackedByteArray = world.making.message(g.who) if telling and not g.light else PackedByteArray()
		if works:
			say(works)
		spent.record += middle-from
		spent.picture += later-middle
		spent.works += Time.get_ticks_usec()-later
	for g in world.people.values():
		g.fight.events.clear()
		g.changed = false
