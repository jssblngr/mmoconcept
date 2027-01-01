# The canoe on Talon Bend (canoe/): how it goes, what stops it, getting in and out, and
# that nothing of it is left afterwards. Solo play only.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless --fixed-fps 60 -s tests/canoe.gd
extends SceneTree

const Glide = preload("res://canoe/glide.gd")
const Motion = preload("res://motion.gd")
const Ground = preload("res://world/ground.gd")
const DT := 1.0/60
var failures := 0
var checks := 0
var scene

class Net extends Node:
	var online := true
	func send(_verb: String,_id:="",_key:=""): pass

class Coast extends "res://coast.gd":
	var way := Vector2.ZERO
	func screen_heading(_offset: Vector2,_height: float) -> Vector2:
		return way

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(code: int,shift:=false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.shift_pressed = shift
	scene._unhandled_input(event)

func steps(seconds: float):
	for i in roundi(seconds*60):
		await physics_frame

func run():
	var motion := Motion.new()
	motion.index_map()
	feel(motion)
	shores(motion)
	edges(motion)
	down_the_river(motion)
	unbuilt(motion)
	up_the_chain(motion)
	await outing()
	print("Canoe: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

# ---------------------------------------------------------------- how it goes

func out_there(at: Vector2,degrees: float):
	var g := Glide.new()
	g.at = at
	g.heading = deg_to_rad(degrees)
	return g

func feel(motion):
	var open := Vector2(5640,6110)
	var g = out_there(open,135)
	var north_west := Vector2.from_angle(deg_to_rad(135))
	var most := 0.0
	var seen := []
	for i in 720:
		g.step(motion,north_west,true,DT)
		most = maxf(most,g.velocity.length())
		if i==59:
			check(g.velocity.length()<Glide.TOP*.5,"it gathers way slowly (%.1f m/s after a second)" % g.velocity.length())
		if g.stroke>=Glide.IN and g.stroke<Glide.OUT and (seen.is_empty() or seen[-1]!=g.side):
			seen.append(g.side)
	check(most<=Glide.TOP+.01 and most>Glide.TOP*.9,"up to its top speed and no more (%.2f)" % most)
	check(seen.size()>=6,"one stroke right and one left (%s)" % [seen])
	var from: Vector2 = g.at
	var speed: float = g.velocity.length()
	for i in 120:
		g.step(motion,Vector2.ZERO,false,DT)
	check(g.velocity.length()>speed*.6,"let go of, it glides on (%.2f m/s two seconds later)" % g.velocity.length())
	for i in 1500:
		g.step(motion,Vector2.ZERO,false,DT)
	check(g.velocity.length()<.02,"and comes to rest in the end")
	check(g.at.distance_to(from)>12 and g.at.distance_to(from)<40,"a good way off (%.1f m)" % g.at.distance_to(from))
	# Round to the other way: an arc, not on the spot.
	g = out_there(open,135)
	for i in 480:
		g.step(motion,north_west,true,DT)
	var begins: Vector2 = g.at
	var wide := 0.0
	var turns := 0
	while absf(angle_difference(g.heading,deg_to_rad(-45)))>.1 and turns<900:
		g.step(motion,Vector2.from_angle(deg_to_rad(-44)),true,DT)
		wide = maxf(wide,absf((g.at-begins).dot(north_west.orthogonal())))
		turns += 1
	check(turns>150 and turns<600 and wide>3,"it turns about in an arc (%.1f s, %.1f m wide)" % [turns*DT,wide])
	# And with the cursor on the boat, it is held.
	for i in 480:
		g.step(motion,north_west,true,DT)
	begins = g.at
	for i in 300:
		g.step(motion,Vector2.ZERO,true,DT)
	check(g.velocity.length()<.1 and g.at.distance_to(begins)<9,"held, it stops sooner (%.1f m)" % g.at.distance_to(begins))
	# The same sums give the same way, or no server could run it.
	var a = out_there(open,20)
	var b = out_there(open,20)
	for i in 600:
		var want := Vector2.from_angle(sin(i*.02)*3)
		a.step(motion,want,i%200<150,DT)
		b.step(motion,want,i%200<150,DT)
	check(a.at==b.at and a.heading==b.heading,"twice the same way is the same")

# ---------------------------------------------------------------- what stops it

func lies_well(motion,g) -> bool:
	return Glide.fits(motion,g.at,g.heading)

func shores(motion):
	# Straight at the shore, from all sides of the big islet and at the mainland.
	for degrees in range(0,360,30):
		var g = out_there(Vector2(5464,6205)+Vector2.from_angle(deg_to_rad(degrees))*130,degrees+180)
		if not lies_well(motion,g):
			continue
		var well := true
		for i in 60*50:
			g.step(motion,(Vector2(5464,6205)-g.at).normalized(),true,DT)
			well = well and lies_well(motion,g)
		check(well,"never onto the islet, from %d°" % degrees)
		check(g.velocity.length()<.8,"and it stops there (%.2f)" % g.velocity.length())
		var there: Vector2 = g.at
		for i in 60*14:
			g.step(motion,Vector2.from_angle(deg_to_rad(degrees)),true,DT)
		check(g.at.distance_to(there)>12,"it comes away again, from %d° (%.1f m)" % [degrees,g.at.distance_to(there)])
	# Anywhere at all, along the shores, by whoever paddles without looking.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stuck := 0
	for go in 10:
		var g = out_there(Vector2(5640,6010),90)
		var way := rng.randf()*TAU
		var well := true
		for i in 60*60:
			if i%240==0:
				way = rng.randf()*TAU if i%720==0 else way+rng.randf_range(-.8,.8)
				if go%2:
					way = (Vector2(5664,5938)-g.at).angle()+rng.randf_range(-1.4,1.4)
			g.step(motion,Vector2.from_angle(way),true,DT)
			well = well and lies_well(motion,g)
		check(well,"always on open, still water (%d)" % go)
		var from: Vector2 = g.at
		var home := (Vector2(5560,6060)-from).normalized()
		for i in 60*20:
			g.step(motion,home,true,DT)
		if g.at.distance_to(from)<8 and from.distance_to(Vector2(5560,6060))>15:
			stuck += 1
	check(stuck==0,"and never stuck (%d)" % stuck)

func edges(motion):
	# North by the thoroughfare, to where the land ends.
	var g = out_there(Vector2(5590,6480),90)
	var well := lies_well(motion,g)
	for i in 60*180:
		g.step(motion,Vector2(0,1),true,DT)
		well = well and lies_well(motion,g)
	check(well,"nor over the edge of the land (%s)" % g.at.snappedf(1))

# ---------------------------------------------------------------- the river

func down_the_river(motion):
	# Every still lake is as it was: the river adds nothing there at all.
	var g = out_there(Vector2(5640,6110),40)
	for i in 900:
		g.step(motion,Vector2.from_angle(i*.004),true,DT)
	check(g.carried==Vector2.ZERO and g._veers==0.0 and g.turned_back==0.0,"on a lake there is no river in it")
	# Letting go of everything, from just below the lake: down to the end, by itself.
	g = out_there(Vector2(5012,5519),-80)
	var well := true
	var most := 0.0
	var far := 0.0
	for i in 60*60*2:
		var from: Vector2 = g.at
		g.step(motion,Vector2.ZERO,false,DT)
		most = maxf(most,g.at.distance_to(from)/DT)
		far += g.at.distance_to(from)
		well = well and lies_well(motion,g)
	check(well and far>380 and g.at.y<5250,"it is carried, and under the log bridge (%.0f m in two minutes)" % far)
	check(most<4.3,"as fast as the water and no faster (%.1f m/s)" % most)
	# With the river and against it.
	for up in [false,true]:
		g = out_there(Vector2(4711,3700),90 if up else -90)
		g.carried = Glide.runs(g.at)
		for i in 60*20:
			g.step(motion,-Glide.runs(g.at).normalized() if up else Glide.runs(g.at).normalized(),true,DT)
		var gone: float = absf(g.at.y-3700.0)
		check(gone<25 if up else gone>120,"paddling %s the river (%.0f m in twenty seconds)" % ["against" if up else "with",gone])
	# Right at the trunks of both bridges, and at the banks, and away again.
	for start in [[Vector2(5034,5440),Vector2(5042,5400)],[Vector2(4700,3875),Vector2(4700,3830)],[Vector2(4722,3875),Vector2(4722,3830)]]:
		for shift in [-2.0,-1.0,0.0,1.0,2.0]:
			g = out_there(start[0]+Vector2(shift,0),-90)
			well = lies_well(motion,g)
			var nearest := 9.0
			for i in 60*25:
				g.step(motion,(start[1]+Vector2(shift,0)-g.at).normalized() if g.at.y>start[1].y else Vector2(0,-1),true,DT)
				well = well and lies_well(motion,g)
				for post in Glide.posts(motion,g.at):
					var arm: Vector2 = g.ahead()*1.95
					nearest = minf(nearest,post.distance_to(Geometry2D.get_closest_point_to_segment(post,g.at-arm,g.at+arm)))
			check(well and g.at.y<start[1].y,"it gets past the bridge, from %s" % (start[0]+Vector2(shift,0)))
			check(nearest>.30,"and never through a trunk (%.2f m)" % nearest)
	# To the end of it, whatever they do: held back above the boardwalks, with land by.
	for how in 3:
		g = out_there(Vector2(4900+how*30,2170),-120)
		for i in 60*150:
			g.step(motion,Vector2(0,-1) if how else Vector2.ZERO,how>0,DT)
			well = well and lies_well(motion,g)
		check(well and not Glide.closed(g.at) and g.at.y<2000,"it ends above the white water (%s)" % g.at.snappedf(1))

# ---------------------------------------------------------------- an outing

func as_it_was() -> Dictionary:
	var h = scene.hero
	return {"tool":h.tool!=null,"acting":h.acting!=null,"shade":h.shade.visible,"tilt":Vector2(h.rotation.x,h.rotation.z),
		"shown":h.visible,"children":h.get_child_count(),"bones":h.skeleton.get_child_count(),"held":h.held.duplicate(),
		"torch":h.torch_hand,"bow":h.bow!=null,"scale":h.scale,"layers":h.skeleton.get_node("Outfit").layers,"bodies":scene.motion.bodies.size()}

func same(before: Dictionary,label: String):
	var now := as_it_was()
	for k in before:
		if k!="bodies":
			check(now[k]==before[k] or now[k] is Vector3 and now[k].is_equal_approx(before[k]),"%s: %s as before (%s, was %s)" % [label,k,now[k],before[k]])

func to_the_lake():
	scene.go_see("A canoe",list_stop()[1],"canoe")
	await steps(.2)

func list_stop() -> Array:
	for group in scene.landmarks.groups:
		for stop in group.stops:
			if stop[2]=="canoe":
				return stop
	return []

func paddle(seconds: float,degrees: float):
	scene.following = true
	scene.way = Vector2.from_angle(deg_to_rad(degrees))
	await steps(seconds)
	scene.following = false

func outing():
	scene = Coast.new()
	root.add_child(scene)
	await process_frame
	scene.clock.running = false
	scene.book.file = "user://canoe.json"
	var book = scene.book
	var motion = scene.motion
	check(scene.canoe==null and not ResourceLoader.has_cached("res://canoe/trip.gd"),"nothing of it is loaded before it is asked for")
	check(list_stop().size()==4 and "Talon Bend" in list_stop()[0],"the list of places has it")
	scene.arrive(Vector2(5236,5722))
	await steps(1)
	var before := as_it_was()

	await to_the_lake()
	check(scene.canoe!=null and motion.point.distance_to(list_stop()[1])<1,"it lies there, and they beside it")
	check(scene.action.text.begins_with("E") and "canoe" in scene.action.text,"E is offered (%s)" % scene.action.text)
	# On foot, as ever.
	var stood: Vector2 = motion.point
	await paddle(1,-60)
	check(motion.point.distance_to(stood)>2 and not scene.aboard(),"walking by it is walking")
	# Straight at it from all round: nobody walks through it, and nobody sticks to it.
	await to_the_lake()
	var hull = scene.canoe.glide
	for degrees in range(0,360,20):
		var there: Vector2 = hull.at+Vector2.from_angle(deg_to_rad(degrees))*3.4
		if not motion.clear_spot(there,0):
			continue
		motion.point = there
		motion.velocity = Vector2.ZERO
		var nearest := 9.0
		for i in 90:
			scene.following = true
			scene.way = (hull.at-motion.point).normalized()
			await physics_frame
			nearest = minf(nearest,scene.canoe.away(motion.point))
		check(nearest>=scene.canoe.STANDS-.03,"it is solid from %d° (%.2f m)" % [degrees,nearest])
		var held: Vector2 = motion.point
		scene.way = (there-hull.at).normalized()
		await steps(.8)
		check(motion.point.distance_to(held)>1.0,"and lets go again from %d°" % degrees)
	scene.following = false
	await to_the_lake()
	key(KEY_E)
	check(scene.aboard(),"E gets in")
	await steps(3)
	var trod: int = book.walks.hash() if book.walks is Dictionary else 0
	await paddle(8,150)
	check(motion.point.distance_to(stood)>14 and scene.aboard(),"and away it goes (%.1f m)" % motion.point.distance_to(stood))
	check(scene.hero.position.distance_to(scene.canoe.boat.position)<1.2,"they sit in it")
	check(absf(scene.hero.position.y+.45)<.2,"on the water and not under it (%.2f)" % scene.hero.position.y)
	check(scene.hero.speed<.05,"without walking")
	check(trod==(book.walks.hash() if book.walks is Dictionary else 0),"and leave no path on the map")
	# What the keys do out there.
	var out: Vector2 = motion.point
	key(KEY_E)
	check(scene.aboard(),"nobody steps out into the lake")
	key(KEY_SPACE)
	check(not scene.fight.archery.aiming,"nor draws a bow")
	key(KEY_Q)
	check(not scene.fight.archery.bow,"nor takes one up")
	scene.dev.use("helper")
	check(scene.helper==null,"nor leaves a helper on the water")
	scene.dev.use("daze")
	check(scene.dazing==null,"nor is dazed")
	key(KEY_I)
	check(scene.panel.visible,"the satchel opens")
	key(KEY_I)
	scene.toggle_torch(false)
	check(scene.canoe.light!=null and scene.hero.torch==null and book.holding(book.TORCH)!="","a torch burns at the bow and not in the hand")
	check(scene.canoe.light.told==1.0,"a fresh one gives all it has there")
	var began: float = book.burned
	book.burned = 33*60.0
	await steps(14)
	var bow = scene.canoe.light
	var lamp: Array = scene.lamps.carried.filter(func(p): return p.by==bow.get_instance_id())
	check(is_equal_approx(bow.told,book.torch_gives()) and bow.gives<.7,"and it burns down there as in the hand (%.2f)" % bow.gives)
	check(lamp.size()==1 and absf(lamp[0].gives-bow.gives)<.02,"its light sinks with it")
	check(scene.hero.torch==null,"and none comes to the hand meanwhile")
	book.burned = began
	await steps(1)
	await steps(.5)
	scene.play_as("zo_m")
	await steps(.3)
	check(scene.hero.tool!=null and scene.hero.acting!=null and scene.canoe.paddler.paddle!=null,"another body paddles on")
	scene.play_as(book.body)
	await steps(.3)
	scene.toggle_torch(false)
	check(scene.canoe.light==null,"and out it goes")
	# Every body, sitting: both hands on the paddle, all through a stroke.
	await everybody()
	check(motion.point.distance_to(out)<60,"meanwhile it drifts and no more")
	# The lake's own way of fetching people doesn't fetch them.
	for i in 3:
		scene.weathered()
	check(scene.aboard(),"the lake leaves them alone")

	# A save says the shore, wherever they are.
	scene.persist()
	var saved = JSON.parse_string(FileAccess.get_file_as_string("user://canoe.json"))
	var state: Dictionary = saved.get("state",{})
	var woke := Vector2(state.get("x",0),state.get("n",0))
	check(motion.map.kind_at(woke)!=Ground.WATER and motion.clear_spot(woke,0) and motion.mainland(woke),"a save says the shore (%s)" % woke)
	check(motion.point.distance_to(woke)>3 and scene.aboard(),"and they paddle on")
	check(not state.has("ice"),"and nothing about ice")
	# Quitting out there: the game is closed, and opened again.
	var other = load("res://wardrobe.gd").new()
	var fight2 = load("res://encounter.gd").new(Motion.new())
	fight2.motion.index_map()
	other.bind(fight2)
	check(other.restore("user://canoe.json") and fight2.motion.point.distance_to(woke)<.6 and fight2.motion.rescued=="","whoever quits out there wakes on the shore, and dry")

	# Back to land, and out.
	for i in 90:
		if scene.canoe.prompt():
			break
		scene.following = true
		scene.way = (Vector2(5664,5938)-motion.point).normalized()
		await steps(.5)
	scene.following = false
	check("ashore" in scene.canoe.prompt(),"by the shore E steps out")
	key(KEY_E)
	check(not scene.aboard() and motion.map.kind_at(motion.point)!=Ground.WATER,"onto dry land")
	await steps(1.2)
	same(before,"stepped out")
	check(scene.hero.position.distance_to(Vector3(motion.point.x,scene.hero.position.y,-motion.point.y))<.2,"drawn where they stand")
	var lies: Vector2 = scene.canoe.glide.at
	await steps(2)
	check(scene.canoe.glide.at==lies,"and it stays there")
	# In again, and jump away.
	key(KEY_E)
	check(scene.aboard(),"in again")
	await steps(1)
	await paddle(3,150)
	scene.toggle_torch(false)
	scene.go_see("elsewhere",Vector2(5236,5722))
	check(scene.canoe==null and motion.point.distance_to(Vector2(5236,5722))<3,"a jump leaves it behind")
	await steps(.3)
	check(not scene.has_node("Canoe"),"and it is gone")
	check(scene.hero.torch!=null,"with the torch in their hand again")
	scene.toggle_torch(false)
	await steps(.3)
	same(before,"jumped away")
	var at: Vector2 = motion.point
	await paddle(1,-90)
	check(motion.point.distance_to(at)>3,"walking is walking (%.1f m)" % motion.point.distance_to(at))
	# Fallen out there.
	await to_the_lake()
	key(KEY_E)
	await steps(2)
	await paddle(6,150)
	scene.fight.player.health = 0
	await steps(.2)
	check(not scene.aboard() and motion.map.kind_at(motion.point)!=Ground.WATER and motion.mainland(motion.point),"whoever falls lies on the shore")
	check(scene.hero.visible and scene.hero.tool==null,"to be seen, and without a paddle")
	scene.reset(false)
	await steps(.5)
	check(scene.canoe==null and scene.fight.player.health>0,"starting over leaves it behind")
	scene.arrive(Vector2(5236,5722))
	await steps(.8)
	same(before,"after a fall")
	# The list of places twice, out on the lake.
	await to_the_lake()
	key(KEY_E)
	await steps(2)
	await paddle(5,150)
	await to_the_lake()
	check(scene.find_children("Canoe*","Node3D",false,false).filter(func(n): return n.has_method("put_out") and not n.is_queued_for_deletion()).size()==1 and not scene.aboard(),"asked for again there is one, on the shore")
	# Fighting afterwards.
	scene.arrive(Vector2(5236,5722))
	scene.fight.player.balance = scene.fight.player.capacity
	check(scene.fight.player.health>0 and not scene.fight.invincible,"and they can be hurt as ever")
	# An islet: out and back in, and tomorrow on the far shore.
	await to_the_lake()
	key(KEY_E)
	await steps(2.5)
	scene.canoe.glide.at = Vector2(5608,6250)
	scene.canoe.glide.velocity = Vector2.ZERO
	for i in 60:
		if scene.canoe.prompt():
			break
		scene.following = true
		scene.way = (Vector2(5606,6288)-motion.point).normalized()
		await steps(.5)
	scene.following = false
	key(KEY_E)
	check(not scene.aboard() and not motion.mainland(motion.point),"an islet can be landed on")
	var stands: Vector2 = motion.point
	for i in 3:
		scene.weathered()
	check(motion.point==stands,"and they may stay")
	fight2.motion.index_map()
	check(other.restore("user://canoe.json") and fight2.motion.mainland(fight2.motion.point),"but wake on the far shore, where there is a way on")
	key(KEY_E)
	check(scene.aboard(),"and paddle off again")
	# The lake freezes under them, which only the weather panel can do so quickly.
	await steps(1)
	await paddle(5,-20)
	scene.weather.running = false
	for i in scene.weather.ice.size():
		scene.weather.ice[i] = 80.0
	scene.weather.bare = false
	await steps(.3)
	check(not scene.aboard() and motion.frozen(motion.point),"when it freezes they climb out onto the ice")
	check("frozen" in scene.canoe.prompt(),"and the canoe has to wait (%s)" % scene.canoe.prompt())
	key(KEY_E)
	check(not scene.aboard(),"frozen in, nobody gets it off")
	for i in scene.weather.ice.size():
		scene.weather.ice[i] = 0.0
	scene.weather.bare = true
	motion.thaw()
	check(motion.map.kind_at(motion.point)!=Ground.WATER and motion.mainland(motion.point),"and a thaw brings them ashore")
	scene.canoe.put_away()
	check(scene.canoe==null,"put away, it is gone")
	await down_there()
	await to_the_mist()
	# Shared play has none of it.
	scene.net = Net.new()
	var on_foot: Vector2 = scene.motion.point
	scene.go_see("A canoe",Vector2(5662,5937),"canoe","2:1")
	check(scene.canoe==null and scene.motion.point==on_foot,"none of it in shared play")
	scene.net.free()
	scene.net = null
	scene.free()

# The other line in the list: by the log bridge, with the river running.
func down_there():
	var motion = scene.motion
	scene.weather.start(scene.clock,[])
	scene.go_see("A canoe by the log bridge",Vector2(5005.7,5464.8),"river")
	await steps(.3)
	check(motion.point.distance_to(Vector2(5005.7,5464.8))<1.0 and "canoe" in scene.action.text,"one lies by the bridge as well (%s, %s)" % [motion.point,scene.action.text])
	key(KEY_E)
	await steps(2.5)
	await paddle(6,-10)
	check(scene.aboard() and motion.velocity.y<-2.0,"the river has it (%s)" % motion.velocity)
	var ducked := 0.0
	scene.toggle_torch(false)
	for i in 60*25:
		await physics_frame
		ducked = maxf(ducked,scene.canoe.paddler.duck)
		if Glide.boards(motion,motion.point):
			check(scene.canoe.paddler.duck>.8,"their head is down under the bridge (%.2f)" % scene.canoe.paddler.duck)
	check(ducked>.9 and motion.point.y<5410,"under it they went (%s)" % motion.point)
	check(scene.canoe.paddler.duck<.1,"and sit up again")
	scene.persist()
	var state: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://canoe.json")).state
	check(motion.clear_spot(Vector2(state.x,state.n),0),"a save says the shore here too")
	# Where one may land, by the land as it is.
	var Trip = scene.canoe.get_script()
	var bare := Vector2(5005.7,5464.8)
	var about := func(): return Trip.trunks_about(motion,bare,6.0)
	check(Trip.refuses(motion,bare,Vector2(-1,0),about.call())=="","open bank is a landing")
	for k in 3:
		motion.index_circle(Vector3(bare.x-1.5-k*.8,bare.y+k-1,.5),motion.props)
	check(Trip.refuses(motion,bare,Vector2(-1,0),about.call())==Trip.WOOD,"close trunks are none")
	for k in 3:
		motion._unindex_circle(Vector3(bare.x-1.5-k*.8,bare.y+k-1,.5),motion.props)
	scene.arrive(Vector2(5236,5722))
	await steps(.3)

# The third line: by the way to Keg Lake. And the mist on Longreach, where the land isn't built.
func to_the_mist():
	var motion = scene.motion
	scene.go_see("A canoe by the way to Keg Lake",Vector2(5671,6526.4),"narrows")
	await steps(.3)
	check(motion.point.distance_to(Vector2(5671,6526.4))<1.0 and "canoe" in scene.action.text,"one lies by the way to Keg Lake (%s, %s)" % [motion.point,scene.action.text])
	key(KEY_E)
	await steps(2.5)
	check(scene.aboard() and Glide.fits(motion,motion.point,scene.canoe.glide.heading),"and it goes off the bank there")
	check(scene.canoe.mist==null,"no mist on Talon Bend")
	# Over it, right to where it closes in, and with all they have straight on.
	var g = scene.canoe.glide
	g.at = Vector2(5900,10470)
	g.heading = PI*.5
	g.velocity = Vector2(0,3)
	motion.point = g.at
	scene.stream.update(g.at)
	scene.canoe._told = 0.0
	scene.fight.events.clear()
	var near := INF
	for i in 60*50:
		g.step(motion,Vector2(0,1),true,1/60.0)
		near = minf(near,Glide.to_the_mist(g.at))
	check(near>30 and near<70,"paddled straight at it, one gets no nearer than %.0f m" % near)
	scene.canoe.step(Vector2(0,1),true,1/60.0)
	scene.canoe.advance(1/60.0)
	check(scene.canoe.mist!=null,"mist lies there")
	check(scene.fight.events.any(func(line): return "mist closes in" in str(line)),"and it is said (%s)" % [scene.fight.events])
	scene.canoe.step(Vector2(0,1),true,1/60.0)
	check(scene.fight.events.filter(func(line): return "mist closes in" in str(line)).size()==1,"once")
	g.at = Vector2(5600,6560)
	scene.canoe.advance(1/60.0)
	check(scene.canoe.mist==null,"gone again behind them")
	g.at = Vector2(5610,6900)
	scene.canoe.advance(1/60.0)
	check(scene.canoe.mist==null and Glide.bears(motion,Vector2(5610,7000)),"and none on Keg Lake any more, which goes on")
	scene.arrive(Vector2(5236,5722))
	await steps(.3)
	# The two up the lakes (0.100).
	for group in scene.landmarks.groups:
		for stop in group.stops:
			if stop[2] in ["crosswind","refuge"]:
				scene.go_see(stop[0],stop[1],stop[2])
				await steps(.3)
				check(motion.point.distance_to(stop[1])<1.0 and "canoe" in scene.action.text,"%s lies there (%s, %s)" % [stop[0],motion.point,scene.action.text])
				key(KEY_E)
				await steps(2.5)
				check(scene.aboard() and Glide.fits(motion,motion.point,scene.canoe.glide.heading),"and goes off the bank (%s)" % motion.point)
	scene.arrive(Vector2(5236,5722))
	await steps(.3)

# Upstream from lake to lake, by the middles banks.py wrote down, and as far as the Jam.
func up_the_chain(motion):
	for written: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tests/banks.json")):
		if written.name in ["foot of Crosswind","way to Longreach","way to Mudpool"]:
			var rows: Array = written.points
			var g := Glide.new()
			g.at = Vector2(rows[0][1],rows[0][2])
			g.heading = Vector2(rows[0][3],rows[0][4]).angle()
			var lost := 0
			var got := 0
			for i in 60*200:
				while got<rows.size()-1 and g.at.distance_to(Vector2(rows[got][1],rows[got][2]))<16.0:
					got += 1
				if got==rows.size()-1:
					break
				motion.ensure_at(g.at)
				g.step(motion,(Vector2(rows[got][1],rows[got][2])-g.at).normalized(),true,1/60.0)
				lost += int(not Glide.fits(motion,g.at,g.heading))
			if written.name=="way to Mudpool":
				check(got<rows.size()-1 and not Glide.JAM.has_point(g.at),"nothing goes under the Jam (%s)" % g.at)
			else:
				check(got==rows.size()-1,"up the %s (%d of %d, %s)" % [written.name,got,rows.size(),g.at])
			check(lost==0,"and never through a bank there (%d)" % lost)

# Glide.UNBUILT is written by hand. It has to be where the map has nothing.
func unbuilt(motion):
	var wrong := 0
	for x in range(4700,7680,16):
		for y in range(9920,10752,16):
			var p := Vector2(x+3,y+3)
			if Ground.from_shore(p.x,p.y)>0 and motion.map.covers(p)==(Glide.to_the_mist(p)==0.0):
				wrong += 1
	check(wrong==0,"mist lies over all of Longreach that isn't built, and over nothing else (%d)" % wrong)
	# From everywhere that one can be, straight for the nearest edge.
	for from: Vector2 in [Vector2(5900,10470),Vector2(5500,10480),Vector2(5290,10490),Vector2(6180,10350),Vector2(6300,10420),Vector2(6780,10200),Vector2(7050,10280)]:
		motion.ensure_at(from)
		if not Glide.bears(motion,from):
			continue
		for way: Vector2 in [Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(1,-1)]:
			var g := Glide.new()
			g.at = from
			g.heading = way.angle()
			var off := 0
			for i in 60*45:
				g.step(motion,way.normalized(),true,1/60.0)
				if not Glide.fits(motion,g.at,g.heading) or Glide.to_the_mist(g.at)<Glide.SHORT:
					off += 1
			check(off==0,"from %s toward %s nobody gets past the mist (%s)" % [from,way,g.at])

func everybody():
	var glide = scene.canoe.glide
	var paddler = scene.canoe.paddler
	var h = scene.hero
	scene.set_physics_process(false)
	for body in scene.Wardrobe.BODIES:
		h.set_body(body)
		scene.canoe.dress()
		var worst := 0.0
		var passing := 0.0
		var dips := 9.0
		var clears := 9.0
		for side in [1,-1,0]:
			for k in 20:
				glide.paddling = true
				glide.side = 1
				glide.next_side = -1
				# Strokes on either side, and then from the one to the other.
				glide.stroke = k/20.0 if side else .75
				paddler._on = side if side else -1
				paddler._side = float(side) if side else 1.0-k/10.0
				paddler._strokes = 0
				paddler._last = glide.stroke
				paddler._busy = 1.0
				paddler._part = 1.0
				h.pose(Vector2.ZERO,DT,scene.fight.player)
				var s: Skeleton3D = h.skeleton
				var top: Vector3 = paddler.paddle.global_position
				var along: Vector3 = -paddler.paddle.global_basis.y.normalized()
				for hand in ["R","L"]:
					var fist: Vector3 = s.global_transform*s.get_bone_global_pose(s.find_bone("Hand"+hand))*(h.fist()*Vector3(1 if hand=="R" else -1,1,1))
					var off := ((fist-top)-along*(fist-top).dot(along)).length()
					if side:
						worst = maxf(worst,off if k<13 else off*.6)
					else:
						passing = maxf(passing,off)
				if side and k>=4 and k<=9:
					dips = minf(dips,(-.435)-paddler.blade.y)
				if not side and absf(h.to_local(paddler.blade).x)<.5:
					# Over the boat, and never through its side.
					clears = minf(clears,paddler.blade.y-(-.435+.25))
		check(clears>.05,"%s: the paddle comes over clear of the side (%.2f m)" % [body,clears])
		check(passing<.21,"%s: nor far from it as they change over (%.0f mm)" % [body,passing*1000])
		check(worst<.05,"%s: both hands stay on the paddle (%.0f mm off)" % [body,worst*1000])
		check(dips>.03,"%s: the blade is in the water when it pulls (%.2f m)" % [body,dips])
	h.set_body(scene.book.body)
	h.outfit_from(scene.book)
	scene.canoe.dress()
	glide.paddling = false
	glide.stroke = 0.0
	scene.set_physics_process(true)
