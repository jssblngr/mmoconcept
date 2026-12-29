# SPOILERS. What it is like to carry the Sun's fire to the kneeling company (sunfire.gd): a
# measurement, not a pass or fail suite. Bots of so many ranks on the real server world, with
# everything that lives there. They know the way.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/sunfire_walks.gd -- way.json hour=9 [party=F] [seed=1] [ranks=500] [fights=yes|no] [back=no|yes] [wood=1] [lane=1]
# way.json  where the way there is kept: found and written the first time
# hour      when they leave the lighthouse. The day goes on as it does in the game
# party     F alone, FF or FFH together. One of them carries it
# wood      begins in the fort and leaves the road out
# lane      from stone to stone, where otherwise they go wide of every den
# fights    whether they stop for what comes at them, or run on
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Sunfire = preload("res://sunfire.gd")
const Loan = preload("res://loan.gd")
const Training = preload("res://training.gd")
const Torch = preload("res://torch.gd")
const NAMES := ["Bo","Corin","Mara"]
# How wide of them somebody goes who can, as tools/stray_ways.gd.
const YARD := Vector2(5540,4186)
const BITES := {"wolf":46.0,"hound":42.0,"grafted":50.0,"bear":45.0,"moose":22.0,"mossback":75.0,"gulon":30.0,"lynx":30.0,"boar":24.0,"bristleback":36.0,"redjaw":16.0,"beetle":18.0,"stoat":18.0,"strider":18.0}

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var given := {"nights":"1","hour":"9","party":"F","seed":"1","ranks":"500","fights":"yes","back":"no"}
	var args := OS.get_cmdline_user_args()
	for arg in args:
		given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	var motion := Motion.new()
	motion.index_map()
	seed(int(given.seed))
	var w := World.new(motion,"user://sun/")
	var way := []
	if FileAccess.file_exists(args[0]):
		way = JSON.parse_string(FileAccess.get_file_as_string(args[0])).map(func(p): return Vector2(p[0],p[1]))
	else:
		# As far as the fort by the road, and from there wide of every den.
		way = find(motion,w.glass.centre+Vector2(0,-14),YARD,4,480,false)+(lane(motion) if "lane" in given else find(motion,YARD,Sunfire.gap(),2,90,true))
		var f := FileAccess.open(args[0],FileAccess.WRITE)
		f.store_string(JSON.stringify(way.map(func(p): return [p.x,p.y])))
		f.close()
	if "wood" in given:
		way = way.slice(way.find_custom(func(p): return p.x>=YARD.x and p.y>4150))
	var long := 0.0
	for i in range(1,way.size()):
		long += way[i].distance_to(way[i-1])
	print("The way: %d m, %d points" % [long,way.size()])
	if "find" in given:
		quit()
		return
	w.habitat.rng.seed = int(given.seed)
	w.habitat.spawn_rng.seed = int(given.seed)
	w.habitat.populate()
	w.clock.hour = float(given.hour)
	w.clock.moon = 14.0
	w.clock.running = false
	w.weather.start(w.clock,["weather=clear"])
	var party := []
	for i in given.party.length():
		w.join(NAMES[i],i+2)
		var g = w.people[NAMES[i]]
		g.book.file = ""
		g.book.profession = "Healer" if given.party[i]=="H" else "Fighter"
		var ranks := Loan.even(g.book.profession,int(given.ranks))
		for skill in ranks:
			g.book.lessons[skill] = Training.threshold(ranks[skill])
		g.book.stone = false
		g.book.apply_training()
		g.book.bag["torch"] = 3
		var p = g.fight.player
		p.health = p.vitality
		p.balance = p.capacity
		p.spirit = p.spirit_max
		g.fight.motion.ensure_at(way[0])
		g.fight.motion.point = motion.resume(way[0]+Vector2(i*1.2,0))
		g.set_meta("next",1)
		party.append(g)
	var bo = party[0]
	bo.book.hold("torch","Left")
	bo.book.fire.asked = true
	bo.book.fire.hers = true
	var t := 0
	var fort := 0.0
	var stuck := 0
	var bit := {}
	var last := {}
	var low := 1.0
	var burned := 0.0
	var had := 0.0
	while t<60*1700 and bo.fight.player.health>0 and (not bo.book.fire.done or given.back=="yes" and bo.fight.motion.point.x>5570):
		if bo.book.fire.done and burned==0:
			burned = t/60.0
			had = bo.fight.player.health/bo.fight.player.vitality
			way.reverse()
			for g in party:
				g.set_meta("next",1)
		t += 1
		for g in party:
			var p = g.fight.player
			if p.health<=0:
				continue
			var at: Vector2 = g.fight.motion.point
			if g.book.holding("torch") and g.book.torch_stage()==Torch.STUB:
				Torch.next(g.book)
			var foe = null
			if given.fights=="yes":
				for s in w.habitat.roster.list:
					if s.health>0 and s.alert and s.definition.bites and s.point.distance_to(at)<4.5 and (foe==null or s.point.distance_to(at)<foe.point.distance_to(at)):
						foe = s
			var to := Vector2.ZERO
			var next: int = g.get_meta("next")
			while next<way.size()-1 and at.distance_to(way[next])<1.6:
				next += 1
			g.set_meta("next",next)
			if foe:
				to = at.direction_to(foe.point)
			elif g!=bo:
				var beside: Vector2 = bo.fight.motion.point-bo.fight.player.facing.rotated(2.5 if party.find(g)==1 else -2.5)*2.4
				to = at.direction_to(beside) if at.distance_to(beside)>1.0 else Vector2.ZERO
			elif at.distance_to(way[next])>.5:
				to = at.direction_to(way[next])
				# Off a tree or a wall.
				if t%30==0:
					g.set_meta("still",g.has_meta("was") and at.distance_to(g.get_meta("was"))<.6)
					g.set_meta("was",at)
					if g.get_meta("still"):
						g.set_meta("next",maxi(1,next-1))
				if g.get_meta("still",false):
					stuck += 1
					to = to.rotated(sin(t*.02)*1.6)
			if g==bo and at.x>5560 and fort==0:
				fort = t/60.0
			w.steer(g,g.sequence+1,to,to!=Vector2.ZERO)
			if last.has(g) and p.health<last[g]-1:
				for s in w.habitat.roster.list:
					if s.alert and s.lunge>0 and s.point.distance_to(at)<4:
						bit[s.definition.id] = bit.get(s.definition.id,0)+1
						break
			last[g] = p.health
		low = minf(low,bo.fight.player.health/bo.fight.player.vitality)
		w.clock.hour = fposmod(float(given.hour)+t/60.0*24.0/w.clock.DAY,24.0)
		w.step()
		if "say" in given and t%60==0 and t<600:
			print("at: ",party.map(func(g): return [g.fight.motion.point.snapped(Vector2(.1,.1)),g.fight.motion.velocity.length(),g.active,g.get_meta("next")]))
	var at: Vector2 = bo.fight.motion.point
	if burned>0:
		print("SUN it burned after %d s, with Health %d%%, and then home:" % [burned,100*had])
	print("SUN hour=%s party=%s fights=%s seed=%s: %s after %d s (the fort's gate after %d, pressed against something for %d), at %s, at %.1f o'clock, still hers %s, torches left %d, Health %d%%, least %d%%, bitten by %s" % [given.hour,given.party,given.fights,given.seed,"it burns" if bo.book.fire.done else "down" if bo.fight.player.health<=0 else "not there",t/60,fort,stuck/60,at.round(),w.clock.hour,bo.book.fire.hers or bo.book.fire.done,bo.book.torches(),100*bo.fight.player.health/bo.fight.player.vitality,100*low,bit])
	quit()

# Along the middle lane, from stone to stone, as somebody goes who does what they were told.
const LANE := [[5700,4181],[5835,4209],[5866,4230],[5915,4232],[5945,4214],[5979,4180],[5993,4126],[6021,4083],[6062,4051],[6105,4041],[6155,4053],[6195,4121],[6223,4180],[6268,4226],[6258,4250],[6255,4285],[6262,4306],[6290,4316],[6306,4300]]
func lane(m) -> Array:
	var out := []
	var at := YARD
	for p in LANE+[[Sunfire.gap().x,Sunfire.gap().y]]:
		out += find(m,at,Vector2(p[0],p[1]),2,40,false)
		at = Vector2(p[0],p[1])
	return out

# By the trodden ground where there is any.
func find(m,from: Vector2,to: Vector2,cell: int,room: float,wide: bool) -> Array:
	var grid := AStarGrid2D.new()
	var box := Rect2(from,Vector2.ZERO).expand(to).grow(room)
	grid.region = Rect2i(Vector2i(box.position/cell),Vector2i(box.size/cell))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			var p := Vector2(x,y)*cell
			var kind: int = m.map.kind_at(p)
			var open: bool = m.clear_spot(p,0)
			var c := Vector2i(x,y)
			if not open:
				grid.set_point_solid(c)
				continue
			var tight := 0
			for off in [Vector2(1.4,0),Vector2(-1.4,0),Vector2(0,1.4),Vector2(0,-1.4)]:
				tight += int(not m.clear_spot(p+off,0))
			grid.set_point_weight_scale(c,(1.0 if kind in [1,2,6] else 1.6)*(1.0+tight*6.0))
	for d in m.map.dens if wide else []:
		var far: float = BITES.get(d.creature,0.0)
		if far<=0:
			continue
		var r := ceili(far/cell)
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				var c := Vector2i(d.at/cell)+Vector2i(x,y)
				var off := Vector2(x,y).length()*cell
				if off<far and grid.is_in_boundsv(c):
					grid.set_point_weight_scale(c,grid.get_point_weight_scale(c)+8.0*(1.0-off/far))
	var a := near(grid,Vector2i(from/cell))
	var b := near(grid,Vector2i(to/cell))
	var out := []
	for c in grid.get_id_path(a,b,true):
		out.append(Vector2(c)*cell)
	out.append(to)
	return out

func near(grid: AStarGrid2D,c: Vector2i) -> Vector2i:
	for r in 12:
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if not grid.is_point_solid(c+Vector2i(x,y)):
					return c+Vector2i(x,y)
	return c
