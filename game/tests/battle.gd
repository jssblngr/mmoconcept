# A great many people against one giant, or against a horde: what each step of it
# costs the server's world. A measurement, always the same fight, and not a pass or
# fail suite. No network and no drawing. tools/battle.sh runs the usual five.
#
# many=      people, a quarter of them Healers and the rest Fighters, all of them bots
#            who fight as well as tests/party.gd knows how
# foes=      creatures: 1 is a giant, more are a horde
# creature=  what they are, and variant= which sort of it
# ranks=     how practised the people are
# ticks=     how many steps are measured, after warm= steps for everybody to meet
# seed=      another fight
# native=    off: only the scripts, even if the native part is built (tools/native.sh)
# data=      an empty folder for the people's saves, which are written as on a server
#
# Nobody drops out, or the end of a battle would be cheaper than its beginning: whoever
# is nearly down is given strength, a giant never tires, and a fallen creature is
# replaced. So this says nothing about who would win.
#
# The last word on each line is a digest of where everybody stands in the end and how they
# are. A change that only makes the server faster leaves it as it was.
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Training = preload("res://training.gd")
const Archive = preload("res://archive.gd")
const Scribe = preload("res://server/scribe.gd")
const Melee = preload("res://server/melee.gd")
const Party = preload("res://tests/party.gd")
const Balance = preload("res://tests/balance.gd")
const FIELD := "HoltEast"    # a den with open ground all about it
const STEP := 1000.0/60      # ms there are for one

var given := {"many":"100","foes":"1","creature":"","variant":"","ticks":"180","warm":"180","ranks":"300","seed":"1","native":"","data":""}

# Other programs, and other computers, are faster or slower. The same small errand,
# done again and again between the steps, says by how much. It took 970 microseconds on
# the 2.1 GHz cloud core that docs/playtesting.md measures by.
const ERRAND := 970.0
class Peg:
	var place := Vector2.ZERO
	var next
var pegs := []
func errand() -> int:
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

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	if not given.data.is_absolute_path() or not DirAccess.get_files_at(given.data).is_empty() or not DirAccess.get_directories_at(given.data).is_empty():
		printerr("ERROR: data= has to be an empty folder of its own. sh tools/battle.sh makes one.")
		quit(2)
		return
	run.call_deferred()

static func called(i: int) -> String:
	return "Bot"+char(97+i/26)+char(97+i%26)

func field(motion) -> Vector2:
	for d in motion.map.dens:
		if d.name==FIELD:
			return d.at
	return Vector2.ZERO

# Three to a den, and the dens in a square.
func camp(map,ground: Vector2,foes: int,kind: String) -> Array:
	var dens := []
	var side := ceili(sqrt(foes/3.0))
	while dens.size()*3<foes:
		var n := dens.size()
		dens.append({"tile":map.key_at(ground),"name":"Battle%d" % n,"creature":kind,"count":mini(3,foes-n*3),"variant":given.variant,
			"at":ground+Vector2((n%side-side/2.0)*2.6,(n/side-side/2.0)*2.6)})
	return dens

func run():
	var many := clampi(int(given.many),1,676)
	var foes := maxi(1,int(given.foes))
	var giant := foes==1
	var kind: String = given.creature if given.creature else "mossback" if giant else "hound"
	seed(int(given.seed))
	var motion := Motion.new()
	motion.index_map()
	var ground := field(motion)
	var side := ceili(sqrt(foes/3.0))
	motion.map.dens = camp(motion.map,ground,foes,kind)
	var world := World.new(motion,given.data)
	# Every die there is, or it is another fight each time.
	var threat: Callable = world.making.threat
	world.making.close()
	world.making = World.Hands.new(motion,int(given.seed)+1)
	world.making.threat = threat
	for dice in [world.habitat.rng,world.habitat.spawn_rng,world.folk.rng,world.coach.rng,world.draw.dice,world.named.dice,world.weather.new_stars.chance]:
		dice.seed = int(given.seed)
	world.clock.start(["hour=14"])
	world.weather.start(world.clock,["weather=fair"],7)
	world.folk.start(world.clock.hour)
	world.scribe = Scribe.new()
	Archive.scribe = world.scribe
	world.scribe.start()
	var native: Array = [null,""] if given.native=="off" else Melee.find()
	if native[1]:
		printerr("ERROR: ",native[1])
	if native[0]:
		world.rely_on(native[0])
	var bots := Party.new()
	bots.motion = motion
	var people := []
	for i in many:
		people.append(soldier(world,motion,i,ground,4.0 if giant else 8.0+side*1.3))
	var all: Array = world.habitat.actors
	var warm := int(given.warm)
	var ticks := maxi(60,int(given.ticks))
	var steps := []              # microseconds each took, with telling everybody
	var telling := 0
	var bytes := 0
	var errands := []
	var reached := 0
	var hunting := 0
	for t in warm+ticks:
		if t==warm and EngineDebugger.is_active():
			EngineDebugger.profiler_enable("servers",true,[2000,false])
		stand(world,people,all,giant)
		steer(world,bots,people,all,t)
		var began := Time.get_ticks_usec()
		world.step()
		var stepped := Time.get_ticks_usec()
		var sent := tell(world,people) if world.tick%3==0 else 0
		var done := Time.get_ticks_usec()
		world.notices.clear()
		if t<warm:
			continue
		steps.append(done-began)
		telling += done-stepped
		bytes += sent
		if t%3==0:
			errands.append(errand())
		for g in people:
			reached += int(g.fight.engaged!=null)
		for s in all:
			hunting += int(s.alert and s.health>0)
	if EngineDebugger.is_active():
		EngineDebugger.profiler_enable("servers",false)
	var total := 0
	for s in steps:
		total += s
	steps.sort()
	errands.sort()
	var here: float = total/1000.0/ticks
	var slower: float = errands[errands.size()/2]/ERRAND
	print("%4d people · %3d %-9s %6.1f ms a step here (%.1f of it telling), 95 in 100 under %.1f · %5.1f on the cloud core · %3.0f%% of full speed here · %.0f fight, %.0f after somebody · %.0f kB/s each · %s" % [
		many,foes,kind,here,telling/1000.0/ticks,steps[ticks*95/100]/1000.0,here/slower,minf(100.0,100.0*STEP/here),reached/float(ticks),hunting/float(ticks),bytes/1024.0/many/(ticks/60.0),digest(people,all)])
	world.making.close()
	world.scribe.close()
	Archive.scribe = null
	for i in 5:
		await process_frame
	quit()

func soldier(world,motion,i: int,ground: Vector2,ring: float):
	world.join(called(i),i+2)
	var g = world.people[called(i)]
	g.fight.rng.seed = int(given.seed)*1000+i
	g.fight.motion.point = motion.resume(ground+Vector2.from_angle(TAU*i*.381966)*(ring+.75*sqrt(i)))
	arm(g,i)
	return g

# Practised, rested, and every fourth a Healer.
func arm(g,i: int):
	g.book.profession = "Healer" if i%4==0 else "Fighter"
	g.book.stone = i%4==0
	var lessons := Balance.spread(g.book.profession,"even",int(given.ranks))
	for skill in lessons:
		g.book.lessons[skill] = Training.threshold(int(lessons[skill]))
		g.book.practice += g.book.lessons[skill]
	g.book.apply_training()
	var p = g.fight.player
	p.health = p.vitality
	p.spirit = p.spirit_max
	p.balance = p.capacity

func stand(world,people: Array,all: Array,giant: bool):
	for g in people:
		var p = g.fight.player
		if p.health<p.vitality*.35:
			p.health = p.vitality*.6
		p.balance = maxf(p.balance,p.capacity*.4)
	for s in all:
		if s.unplaced:
			continue
		if giant:
			s.health = maxi(s.health,s.definition.health)
		elif s.health<=0:
			world.habitat.place_creature(s)

# In turns, ten times a second each. What a bot thinks is not measured.
func steer(world,bots,people: Array,all: Array,t: int):
	for i in people.size():
		var g = people[i]
		var back := called_back(g)
		if back:
			world.steer(g,g.sequence+1,back,true)
			continue
		if (i+t)%6!=0:
			world.steer(g,g.sequence+1,g.direction,g.active)
			continue
		var near: Array = world.habitat.about(g.fight.motion.point,60.0).map(func(k): return all[k]).filter(func(s): return s.health>0)
		bots.bot(world,g,people.slice(i/8*8,i/8*8+8),near)

# Which way for whoever has gone too far after something. Nobody here (battlefield.gd).
func called_back(_g) -> Vector2:
	return Vector2.ZERO

# As server/host.gd tells everybody, twenty times a second. How many bytes.
func tell(world,people: Array) -> int:
	var out := 0
	var board = world.board()
	for g in people:
		if g.changed or g.fight.events:
			out += Protocol.message(Protocol.S_RECORD,[g.book.view() if g.changed else {},g.fight.events,{},""]).size()
		for b in world.introductions(g):
			out += b.size()
		for b in world.picture(g,board):
			out += b.size()
	for g in people:
		g.fight.events.clear()
		g.changed = false
	return out

func digest(people: Array,all: Array) -> String:
	var state := []
	for g in people:
		state.append([g.fight.motion.point,g.fight.player.health,g.fight.player.balance,g.fight.player.spirit])
	for s in all:
		state.append([s.point,s.health])
	return var_to_bytes(state).hex_encode().sha256_text().left(8)
