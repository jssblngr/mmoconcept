extends RefCounted

# Runs works without a server, a scene or a clock, for measuring a game against
# simulated players: careful, careless, hammering (docs/crafting/hands.md).
#
#   Bench.use({"fishing": block})              only when it isn't in making.json
#   var bench = Bench.new(7)                   the seed
#   var ann = bench.player("Ann",spot,careful,.15)
#   bench.run(60,func(): return done)
#
# A player is a Callable given what is on their screen and answering with
# [heading, walking, press]. sees holds: time, id, at_it, words, mine, shown
# (of the work they are at or could begin), works (id -> shown, all in sight),
# point, balance, health. Everything reaches them late by half their delay and by the
# moment the screen runs behind (stage.gd), and their hands reach the rules
# late by the other half, exactly as in shared play.

const Hands = preload("res://making/hands.gd")
const Stage = preload("res://making/stage.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Protocol = preload("res://protocol.gd")
const Content = preload("res://content.gd")
const Sea = preload("res://sea.gd")
const DT := 1.0/60

class Player:
	var who := ""
	var fight
	var book
	var mind: Callable
	var delay := 0.0
	var arriving := []       # [tick, frame] on their way to the screen
	var leaving := []        # [tick, answer] on their way to the rules
	var sees := {}
	var heading := Vector2.ZERO
	var active := false
	var log := []            # every line they were told
	var goods := {}          # item -> how many
	var news := []
	var spilled := []
	var most := 0            # largest message, bytes

static var _ground: Motion
var motion: Motion
var making: Hands
var people := {}
var tick := 0
var hour := 12.0
var moon := 14.0
var spots := []
var places := []

# Put activities in the world as if making.json said so. kinds is written as
# the file is. Returns what is wrong with it, in words.
static func use(kinds: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	Hands.KINDS = Content.build("making",{"making":{"kinds":kinds}},problems).get("kinds",{})
	return problems

func _init(seeded:=1):
	if not _ground:
		_ground = Motion.new()
		_ground.index_map()
	motion = Motion.new()
	motion.share_map(_ground)
	motion.made = {}
	making = Hands.new(motion,seeded)
	places = Hands.listed()
	spots = places.map(func(p): return p.at)

func player(who: String,at: Vector2,mind: Callable,delay:=0.0) -> Player:
	var p := Player.new()
	p.who = who
	p.fight = Encounter.new(Motion.new(),false)
	p.fight.motion.share_map(motion)
	p.fight.motion.point = at
	p.book = Wardrobe.new()
	p.book.bind(p.fight)
	p.mind = mind
	p.delay = delay
	people[who] = p
	return p

func work(id: String):
	return making.works[id]

# Until so many seconds are up, or enough says so. Returns the seconds it took.
func run(seconds: float,enough:=Callable()) -> float:
	var from := tick
	while tick-from<seconds*60:
		step()
		if enough.is_valid() and enough.call():
			break
	return (tick-from)*DT

func step():
	tick += 1
	making.settle(tick)
	for p in people.values():
		while p.leaving and p.leaving[0][0]<=tick:
			var answer: Array = p.leaving.pop_front()[1]
			p.heading = answer[0]
			p.active = answer[1]
			if answer[2]:
				making.ask(p.who,answer[3],"press" if answer[4] else "begin")
		if p.fight.player.health>0:
			p.fight.prepare(p.heading,p.active,DT)
			p.fight.motion.carry(making.tow(p.who)*DT)
		making.know(p.who,p.fight,p.book,p.heading,p.active,true,p.delay)
	making.step(DT,{"hour":hour,"moon":moon,"tide":Sea.tide_at(hour)})
	for p in people.values():
		p.news.append_array(making.gossip(p.who))
		p.fight.events.clear()
		making.settle_up(p.who,func(items): p.spilled.append_array(items))
		for line in p.fight.events:
			p.log.append(line)
		p.goods = p.book.bag
		if tick%Hands.EVERY==0 or making.hurried:
			var told := making.message(p.who)
			p.most = maxi(p.most,told.size())
			p.arriving.append([tick+roundi(p.delay*30)+Stage.BEHIND,Protocol.decode_work(told,spots) if told else {}])
		while p.arriving and p.arriving[0][0]<=tick:
			look(p,p.arriving.pop_front()[1])
		p.sees.time = tick*DT
		p.sees.point = p.fight.motion.point
		p.sees.balance = p.fight.player.balance
		p.sees.health = p.fight.player.health
		if p.sees.has("works"):
			var answer: Array = p.mind.call(p.sees)
			p.leaving.append([tick+roundi(p.delay*30)+1,[answer[0],answer[1],answer[2],p.sees.id,p.sees.at_it]])
	making.hurried = false

func look(p: Player,frame: Dictionary):
	var works := {}
	for w in frame.get("works",[]):
		works[places[w.place].id] = w.shown
	var about: int = frame.get("about",-1)
	p.sees.works = works
	p.sees.id = places[about].id if about>=0 else ""
	p.sees.at_it = frame.get("at_it",false)
	p.sees.words = frame.get("words","")
	p.sees.mine = frame.get("mine",[])
	p.sees.shown = works.get(p.sees.id,[])
