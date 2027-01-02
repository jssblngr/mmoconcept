# What lives among the stones of the Blackspruce (shun.gd): what the light does,
# what the pack does, and above all what nobody's computer is told.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/shun.gd
extends SceneTree

const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Encounter = preload("res://encounter.gd")
const Shun = preload("res://shun.gd")
const Pose = preload("res://pose.gd")
const Picture = preload("res://picture.gd")
const Country = preload("res://country.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Moonlight = preload("res://moonlight.gd")
const DT := 1.0/60

var failures := 0
var motion := Motion.new()
var everything := []
var again := 0

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	motion.index_map()
	everything = motion.map.dens
	places()
	motion.map.dens = everything.filter(func(d): return d.creature=="grafted").slice(0,1)
	light()
	stones()
	mornings()
	dusk()
	told()
	edge()
	dark()
	one_for_a_light()
	ember()
	shot()
	called()
	cold()
	cold_undone()
	print("Shun failures ",failures)
	quit(1 if failures else 0)

func fresh(hour: float,who:=1) -> World:
	again += 1
	seed(again)
	var w := World.new(motion,"user://shun%d" % again)
	w.clock.running = false
	w.clock.hour = hour
	w.clock.moon = 0.0
	w.habitat.rng.seed = again
	w.habitat.spawn_rng.seed = again
	w.habitat.roster.secret = again
	w.habitat.populate()
	for i in who:
		var name_: String = ["Ada","Bo","Cy"][i]
		w.join(name_,i+2)
		var g = w.people[name_]
		# Their own dice as well: whether they evade a bite, and whether their blow lands.
		g.fight.rng.seed = again*10+i
		g.fight.motion.point = motion.resume(middle()+Vector2(1.5*i,-14))
		g.fight.player.vitality = 1e6
		g.fight.player.health = 1e6
	return w

func middle() -> Vector2:
	return motion.map.dens[0].at

func torch(g):
	if not g.book.bag.has(Wardrobe.TORCH):
		g.book.add(Wardrobe.TORCH)
	g.book.hold(Wardrobe.TORCH,"Left")

func run(w,seconds: float,each:=Callable()):
	for t in int(seconds*60):
		if each.is_valid():
			each.call()
		w.step()

func real(w) -> Array:
	return w.habitat.actors.filter(func(s): return not s.decoy)

# Off the roads, never by the fort, and with a trunk to come down.
func places():
	var dens := everything.filter(func(d): return d.creature=="grafted")
	var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/supply_road.json"))
	check(dens.size()>=8,"there are some of them (%d dens)" % dens.size())
	for d in dens:
		var near := INF
		for i in range(1,line.size()):
			near = minf(near,Geometry2D.get_closest_point_to_segment(d.at,Vector2(line[i-1][0],line[i-1][1]),Vector2(line[i][0],line[i][1])).distance_to(d.at))
		for id in motion.map.residents:
			near = minf(near,motion.map.residents[id].at.distance_to(d.at))
		check(near>=100,"%s is off the road and away from people (%.0f m)" % [d.name,near])
		check(d.at.distance_to(Vector2(5520,4175))>180,"%s is not at the fort" % d.name)
		check(d.at.x>5500,"%s is east of the river" % d.name)
		check(not Shun.pines(d.at,20.0).is_empty(),"%s has a bare pine by it" % d.name)
	# Nothing else that hunts lives on top of them, wherever its den has moved to.
	var e := Encounter.new(motion)
	e.spawn_rng.seed = 5
	e.populate()
	var close := []
	for d in dens:
		motion.ensure_at(d.at)
		for i in e.about(d.at,Encounter.SLEEP):
			var s = e.actors[i]
			if s.definition.bites and not Shun.is_one(s):
				e.settle(s)
				if s.point.distance_to(d.at)<30:
					close.append([s.definition.id,d.name])
	check(close.size()<=3,"other hunters keep off (%s)" % [close])
	check(Encounter.KINDS.grafted.forms.all(func(f): return f.name=="something" and f.drops.is_empty()),"it has no name, and leaves nothing yet")

# A torch reaches so far, rain makes it less, and a trunk throws a shadow.
func light():
	var sight := Shun.Sight.new()
	var at := middle()+Vector2(0,-14)
	sight.look(23.0,0.0,1.0,[[at,Vector2.UP,true,false,0.0]])
	check(sight.night and sight.fires.size()==1,"a torch is a fire")
	check(Shun.lit(motion,sight,at)>7,"whoever holds it stands in its light")
	check(Shun.lit(motion,sight,at+Vector2(0,30))==0,"and it doesn't reach for ever")
	var tree: Vector3 = Shun.pines(middle(),40.0)[0]
	var trunk := Vector2(tree.x,tree.y)
	sight.look(23.0,0.0,2.0,[[trunk+Vector2(3,0),Vector2.UP,true,false,0.0]])
	check(Shun.lit(motion,sight,trunk+Vector2(-3,0))==0,"behind a trunk it is dark")
	check(Shun.lit(motion,sight,trunk+Vector2(3,3))>0,"and beside it it isn't")
	sight.look(23.0,0.0,3.0,[[at,Vector2.UP,true,false,1.0]])
	check(Shun.lit(motion,sight,at+Vector2(0,Shun.TORCH-.5))==0,"in the rain it reaches less far")
	sight.look(12.0,0.0,4.0,[])
	check(not sight.night and sight.mornings==1,"and then it is morning")

# Lean on one by day.
func stones():
	var w := fresh(12.0)
	var g = w.people.Ada
	run(w,.5)
	var all: Array = w.habitat.actors
	check(all.all(func(s): return s.pose==Pose.HIDE and not s.alert and not s.unseen),"by day all of them are stones")
	check(real(w).size()>=3 and real(w).size()<=5 and real(w).size()*2<=all.size(),"three to five of them aren't (%d of %d)" % [real(w).size(),all.size()])
	for kind in [true,false]:
		var s = all.filter(func(m): return m.decoy==kind)[0]
		g.fight.motion.point = s.point+Vector2(0,-1.2)
		g.fight.motion.ensure_at(g.fight.motion.point)
		var lean := func(): w.steer(g,g.sequence+1,Vector2(0,1),true)
		run(w,.5,lean)
		check(g.fight.engaged==null,"nobody strikes a stone by walking into it")
		run(w,1.6,lean)
		check(g.fight.events.any(func(e): return "rings off the stone" in e),"lean on it and the blow rings off")
		run(w,1.0,lean)
		check(s.health==s.definition.health or not kind,"no harm comes to a stone")
		check(all.any(func(m): return m.alert)!=kind,"one that is only a stone does nothing" if kind else "one that isn't gets up")
		w.steer(g,g.sequence+1,Vector2.ZERO,false)
	run(w,1.5)
	check(g.fight.player.health<1e6,"and whoever struck it is sorry")
	g.fight.motion.point = middle()+Vector2(0,-45)
	run(w,40)
	check(all.all(func(s): return s.pose==Pose.HIDE and s.point==s.den),"then it is a stone again")

# They lie where they lay, and nobody can learn which is which.
func mornings():
	var w := fresh(12.0)
	run(w,.2)
	var lay: Array = w.habitat.actors.map(func(s): return s.point)
	var drawn := {}
	for day in 8:
		drawn[w.habitat.actors.map(func(s): return s.decoy)] = true
		w.clock.hour = 23.0
		w.people.Ada.fight.motion.point = middle()+Vector2(0,-14)
		run(w,6)
		w.clock.hour = 12.0
		# Nobody is by at sunrise, and then somebody comes walking.
		var south := [90.0]
		run(w,9,func():
			south[0] -= 6.5*DT
			w.people.Ada.fight.motion.point = middle()+Vector2(0,-south[0]))
		check(range(lay.size()).all(func(i): return w.habitat.actors[i].point.distance_to(lay[i])<.01),"on day %d they lie where they lay" % day)
	check(drawn.size()>=4,"but it isn't always the same ones (%d of 8)" % drawn.size())
	# The secret is the server's: two worlds with the same ground differ.
	var a: Array = w.habitat.actors.map(func(s): return s.id)
	var other := fresh(12.0)
	run(other,.2)
	check(other.habitat.actors.map(func(s): return s.id)==a,"what a client knows of them is the same in every world")

# While there is daylight to see by, none of them moves.
func dusk():
	var w := fresh(20.9)
	run(w,20)
	check(w.habitat.actors.all(func(s): return not s.unseen and s.pose==Pose.HIDE),"at dusk they still lie there, all of them")
	w.clock.hour = 23.0
	run(w,20)
	check(real(w).any(func(s): return s.mood!=Shun.STONE),"and later they don't")
	# Beaten in the dark, they stay away for a while.
	var first = Shun.lead(w.habitat,w.habitat.actors[0])
	first.wary_until = w.habitat.roster.clock+60.0
	first.wary_at = Vector2.INF
	run(w,30)
	check(real(w).all(func(s): return s.unseen),"when most of them have fallen the rest stay away")

# What is told, and what isn't.
func told():
	var w := fresh(12.0)
	var g = w.people.Ada
	run(w,.3)
	var rows := {}
	for s in w.habitat.actors:
		var row := Picture.beast_row(s,0,s.point)
		row.encode_u16(6,0)            # but for how it lies
		row.encode_u8(9,row.decode_u8(9)&0xF0)      # and how large it is
		rows[row] = true
	check(rows.size()==1,"by day a stone and one that isn't are told alike (%d)" % rows.size())
	w.clock.hour = 23.0
	g.fight.motion.point = middle()+Vector2(0,-16)
	run(w,DT*2)
	var leaks := [0,0,0]
	run(w,30,func():
		var frame: Array = w.snapshot(g)
		for i in frame[11]:
			var s = w.habitat.actors[i]
			leaks[0] += 1
			if s.unseen:
				leaks[1] += 1
			elif s.point.distance_to(g.fight.motion.point)>Shun.DARK_SIGHT:
				leaks[2] += 1)
	check(leaks[1]==0,"nobody is told of one up a tree (%d)" % leaks[1])
	check(leaks[2]==0,"nor of one too far off in the dark (%d)" % leaks[2])
	check(leaks[0]>0,"but whoever is near one sees it")
	# The same by the way the server really sends it.
	var seen := 0
	for i in 600:
		w.step()
		var board = Picture.board(w)
		for square in board.squares.values():
			seen += square.beast_rows.size()
		var dim = Picture.made_out(w,board,g.fight.motion.point)
		var here: int = w.habitat.actors.filter(func(s): return Shun.shown(s,g.fight.motion.point,w.habitat.roster.sight)).size()
		if (dim.about.size() if dim else 0)==0 and here>0:
			seen += 1
	check(seen==0,"by night they are in nobody's squares, only with those who see them (%d)" % seen)

# In the light: they keep to its edge, and come in only to strike once.
func edge():
	var w := fresh(23.0)
	var g = w.people.Ada
	torch(g)
	var log := {"deep":0.0,"stood":0,"struck":0,"faced":0}
	var was := {}
	run(w,90,func():
		g.fight.player.facing = Vector2.DOWN
		for s in real(w):
			if s.unseen or s.health<=0:
				continue
			var deep: float = Shun.lit(motion,w.habitat.roster.sight,s.point)
			if s.mood==Shun.GATHER and s.since>3.0:
				log.stood += 1
				log.deep = maxf(log.deep,deep)
			if s.lunge>.27 and was.get(s.id,0.0)<.2:
				log.struck += 1
				if g.fight.player.facing.dot(g.fight.motion.point.direction_to(s.point))>.9:
					log.faced += 1
			was[s.id] = s.lunge)
	check(log.stood>600,"they gather (%d)" % log.stood)
	check(log.deep<=Shun.CREEP+1.0,"at the edge of the light, and hardly further (%.1f m)" % log.deep)
	check(log.struck>=2 and log.struck<30,"now and then one runs in and strikes (%d in a minute and a half)" % log.struck)
	check(log.faced*3<=log.struck,"mostly from behind (%d of %d from before)" % [log.faced,log.struck])

# With no light all of them come, and a light sends them off.
func dark():
	var w := fresh(23.0)
	var g = w.people.Ada
	run(w,22)
	check(real(w).filter(func(s): return s.mood==Shun.RUSH).size()>=2,"in the dark they all come")
	check(g.fight.player.health<1e6,"and hurt")
	torch(g)
	run(w,3.5)
	check(real(w).all(func(s): return not s.alert or s.mood==Shun.DART),"light a torch and they let go")
	check(real(w).filter(func(s): return s.point.distance_to(g.fight.motion.point)<3.0 and not s.unseen and s.mood!=Shun.DART).is_empty(),"and are off")

# Nobody stands in the light and takes them one after another.
func one_for_a_light():
	var w := fresh(23.0)
	var g = w.people.Ada
	torch(g)
	run(w,20)
	var out: Array = real(w).filter(func(s): return not s.unseen and s.health>0)
	check(out.size()>=2,"some are down (%d)" % out.size())
	var s = out[0]
	s.point = g.fight.motion.point+Vector2(1.2,0)
	s.health = 0
	g.fight.fell(s)
	run(w,14)
	check(real(w).all(func(m): return m.health<=0 or m.unseen),"one falls by a light, and the others go up")
	run(w,60)
	check(real(w).all(func(m): return m.health<=0 or m.unseen),"and stay up while it burns there")
	g.fight.motion.point = motion.resume(g.fight.motion.point+Vector2(0,20))
	run(w,25)
	check(real(w).any(func(m): return m.health>0 and not m.unseen),"take it somewhere else and they try again")

# An ember draws them from further off.
func ember():
	for held in [false,true]:
		var w := fresh(23.0)
		var g = w.people.Ada
		g.book.profession = "Healer"
		g.book.dark = false
		g.fight.motion.point = motion.resume(middle()+Vector2(0,-50))
		run(w,.2)
		# Forty metres from the nearest that isn't a stone.
		var nearest: float = real(w).map(func(s): return s.den.distance_to(g.fight.motion.point)).min()
		g.fight.motion.point += Vector2(0,nearest-40)
		run(w,14,func(): g.book.stone = held)
		var came: bool = real(w).any(func(s): return s.post!=Vector2.INF or s.mood in [Shun.DOWN,Shun.GATHER,Shun.RUSH])
		check(came==held,"an ember in the hand is felt at 40 m" if held else "without it nobody that far is")

# Shot at, they are gone.
func shot():
	var w := fresh(23.0)
	var g = w.people.Ada
	torch(g)
	run(w,20)
	var out: Array = real(w).filter(func(s): return not s.unseen and s.mood==Shun.GATHER)
	if out:
		g.fight.pierce(out[0],.5,"Ada",w.tick)
		run(w,13)
		check(real(w).all(func(m): return m.unseen or m.health<=0),"they don't stand there to be shot")
	else:
		check(false,"none stood at the edge to be shot at")

# Somebody with a flame, or without, so far from every one of them: does any come?
func comes(far: float,carry: String) -> bool:
	var w := fresh(23.0)
	var a = w.people.Ada
	if carry=="torch":
		torch(a)
	if carry=="blue":
		moonlit(a)
	var at := middle()
	run(w,.1,func(): a.fight.motion.point = middle()+Vector2(0,-120))
	for i in 400:
		at += Vector2(0,-.25)
		if real(w).all(func(s): return s.den.distance_to(at)>far):
			break
	run(w,3.0,func(): a.fight.motion.point = at)
	return real(w).any(func(s): return s.roused>0)

func moonlit(g):
	Moonlight.lent = true
	g.book.moon.on = true
	g.fight.player.spirit_max = 1e5
	g.fight.player.spirit = 1e5

func called():
	check(not comes(36.0,"") and comes(29.0,""),"in the dark they mind whoever is within 32 m")
	check(comes(39.0,"torch") and not comes(44.0,"torch"),"a torch calls them from 42")
	# Between two lots of stones only the nearer hears the call.
	var sight := Shun.Sight.new()
	sight.homes = [Vector2(0,0),Vector2(60,0)]
	var one = Encounter.Creature.new(Encounter.KINDS.grafted.forms[0],Vector2(5,0))
	var other = Encounter.Creature.new(Encounter.KINDS.grafted.forms[0],Vector2(55,0))
	for s in [one,other]:
		s.home = s.point
	sight.look(23.0,0.0,1.0,[[Vector2(20,0),Vector2.UP,true,false,0.0]])
	check(Shun.heeds(one,Vector2(20,0),sight) and not Shun.heeds(other,Vector2(20,0),sight),"one torch never calls two lots of them")
	var w := fresh(23.0)
	run(w,1.0)
	check(w.habitat.roster.sight.homes.size()==1,"they know where their stones are")

# In the Moon's blue light: seen, turned after, and left alone but from near.
func cold():
	check(not comes(10.0,"blue"),"whoever stands in blue light at 10 m is not noticed")
	var w := fresh(23.0,3)
	var a = w.people.Ada
	var b = w.people.Bo
	var c = w.people.Cy
	moonlit(a)
	# Off to the side of the nearest of them, with a friend at the edge of the light.
	var where := [middle()+Vector2(0,-45)]
	var place := func():
		a.fight.motion.point = where[0]
		b.fight.motion.point = where[0]+Vector2(-3,-5)
		c.fight.motion.point = middle()+Vector2(0,-200)
	run(w,8.0,place)
	where[0] = middle()+Vector2(0,-32)
	run(w,8.0,place)
	var sight = w.habitat.roster.sight
	check(real(w).filter(func(s): return s.health>0).all(func(s): return s.mood==Shun.WAITS and not s.unseen),"with nobody warm about they stand and wait")
	check(real(w).all(func(s): return not Shun.shown(s,where[0],sight)),"and from afar nobody is told")
	# Nearer, until the first of them is at nine metres.
	for i in 200:
		if real(w).any(func(s): return s.point.distance_to(where[0])<9.0):
			break
		where[0] += Vector2(0,.2)
	run(w,10.0,place)
	var near = null
	for s in real(w):
		if near==null or s.point.distance_to(where[0])<near.point.distance_to(where[0]):
			near = s
	check(near.mood==Shun.WAITS and near.pose==Pose.WATCH and near.facing.dot(near.point.direction_to(where[0]))>.9,"at nine metres it lifts its head and turns after them")
	check(real(w).all(func(s): return s.roused<0),"and none has noticed anybody, the friend neither")
	check(Shun.shown(near,where[0],sight),"by blue light it is seen")
	check(real(w).all(func(s): return Shun.shown(s,where[0],sight)==(s.point.distance_to(where[0])<8.0+Shun.BEYOND or s.point.distance_to(where[0])<=Shun.DARK_SIGHT)),"as far as the light goes and a little further, and no more")
	for s in real(w):
		if s.point.distance_to(where[0])>8.0+Shun.BEYOND+1.0:
			var told: Array = w.snapshot(a)[11]
			check(not s.place in told,"nor told of")
	where[0] += where[0].direction_to(near.point)*(where[0].distance_to(near.point)-5.0)
	run(w,1.0,place)
	check(real(w).all(func(s): return s.roused>0),"at five it has, and so have all of them")
	where[0] = middle()+Vector2(0,-24)
	run(w,6.0,place)
	check(real(w).any(func(s): return s.mood in [Shun.GATHER,Shun.RUSH]),"and then blue light keeps nobody off")

# What undoes it: a flame in it, a blow, somebody warm.
func cold_undone():
	for what in ["torch","ember","blow","gone","day"]:
		var w := fresh(23.0,2)
		var a = w.people.Ada
		var b = w.people.Bo
		moonlit(a)
		var where := [middle()+Vector2(0,-45)]
		var place := func():
			a.fight.motion.point = where[0]
			b.fight.motion.point = where[0]+Vector2(3,0)
		run(w,6.0,place)
		where[0] = middle()+Vector2(0,-24)
		run(w,6.0,place)
		check(real(w).all(func(s): return s.mood==Shun.WAITS),what+": they wait")
		if what=="torch":
			torch(b)
		elif what=="ember":
			b.book.profession = "Healer"
			b.book.stone = true
		elif what=="blow":
			Shun.struck(a.fight,real(w)[0],"Bo")
		elif what=="gone":
			a.book.moon.on = false
		else:
			w.clock.hour = 9.0
		run(w,2.0,place)
		if what=="day":
			run(w,3.0,place)
			check(real(w).all(func(s): return s.mood==Shun.STONE and s.pose==Pose.HIDE),"by day they are stones again")
		else:
			check(real(w).all(func(s): return s.roused>0),what+": and that's the end of it")
	Moonlight.lent = false
