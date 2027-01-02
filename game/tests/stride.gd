extends SceneTree

# No key breaks your stride (0.59.1): pages, picking up, talking and changing
# places while running, in the scene (coast.gd), aboard (voyage.gd) and on the
# server (world.gd), and what a client sees of a swap made at a run.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/stride.gd

const Encounter = preload("res://encounter.gd")
const Archery = preload("res://archery.gd")
const Motion = preload("res://motion.gd")
const World = preload("res://world.gd")
const Protocol = preload("res://protocol.gd")
const Prediction = preload("res://prediction.gd")
const Residents = preload("res://residents.gd")
const SPOT := Vector2(1490.5,3927.0)    # open ground, 25 m of it to the west
const DT := 1.0/60
const FULL := 6.4                       # m/s, as good as flat out
# The game with a cursor the test can move: a headless one stays in the corner.
class Pointed extends "res://coast.gd":
	var at := Vector2.ZERO
	func cursor() -> Vector2:
		return at

var failures := 0
var checks := 0
var game
var size: Vector2

func check(ok,label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	game = Pointed.new()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.fight.only([])
	size = game.get_viewport().get_visible_rect().size
	pages()
	gathering()
	talking()
	pointing()
	standing()
	aboard()
	game.queue_free()
	await process_frame
	served()
	swapping()
	seen()
	print("Stride: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

# A real press of the button, which finds its own way to whatever takes it.
func press(at: Vector2,twice:=false):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.double_click = twice
	event.position = at
	event.global_position = at
	game.at = at
	root.push_input(event,true)

# ------------------------------------------------------------ the scene

# Flat out to the west from the open ground, the pointer well ahead.
func off(from:=SPOT):
	game.stop()
	game.motion.point = from
	game.at = size*.5+west()*size.y*.3
	game.following = true
	go(30)

func go(ticks: int):
	for i in ticks:
		game._physics_process(DT)

# Which way on the screen is west: the view is turned (coast.gd VIEWS).
func west() -> Vector2:
	var best := Vector2.LEFT
	for i in 64:
		var way := Vector2.from_angle(i*TAU/64)
		if game.screen_heading(way*size.y*.3,size.y).dot(Vector2.LEFT)>game.screen_heading(best*size.y*.3,size.y).dot(Vector2.LEFT):
			best = way
	return best

func running(label: String):
	go(2)
	check(game.following and game.motion.velocity.length()>FULL and game.motion.velocity.normalized().dot(Vector2.LEFT)>.99,"%s (%s, %s)" % [label,game.following,game.motion.velocity])

func pages():
	off()
	running("running")
	for page in [[KEY_I,"satchel"],[KEY_C,"character"],[KEY_K,"keys"],[KEY_L,"ledger"],[KEY_M,"map"]]:
		off()
		key(page[0])
		check(game.windows.showing(page[1]),"the %s opens" % page[1])
		running("and does not stop you")
		key(page[0])
		check(not game.windows.any(),"it closes")
		running("nor does closing it")
	off()
	key(KEY_I)
	key(KEY_ESCAPE)
	check(not game.panel.visible,"Esc closes a page")
	running("and lets you run on")
	key(KEY_ESCAPE)
	check(not game.following and game.motion.velocity==Vector2.ZERO and not game.system.visible,"Esc with nothing open stops you")
	key(KEY_ESCAPE)
	check(game.system.visible,"and then opens the System window")
	key(KEY_ESCAPE)
	for code in [KEY_F,KEY_Q,KEY_B,KEY_1,KEY_5,KEY_E]:
		off()
		key(code)
		running("%s stops nobody" % OS.get_keycode_string(code))
	# The view turns under you: you go on the same way over the screen.
	off()
	for i in 3:
		var before: Vector2 = game.motion.velocity
		key(KEY_V)
		go(20)
		check(game.following and game.motion.velocity.length()>FULL and before.normalized().dot(game.motion.velocity.normalized())<.999,"V turns you with the view, and you run on")
	game.stop()

func gathering():
	off()
	game.mark_bundle(game.motion.point+Vector2(-1,0),["grain"])
	key(KEY_E)
	check(game.bundles.is_empty(),"E picks it up")
	running("without stopping")
	game.set_down("grain",false)
	check(game.bundles.size()==1,"and setting it down")
	running("does not stop you either")
	for b in game.bundles:
		b.marker.queue_free()
	game.bundles.clear()

func talking():
	var nib: Dictionary = Residents.PEOPLE.factor
	var home: Vector2 = nib.place
	off()
	Residents.put("factor",game.motion.point+Vector2(-2.2,1.3))
	key(KEY_E)
	check(game.talk.visible and game.talk.speaker=="factor","E speaks to somebody")
	running("in passing")
	# In a conversation the pointer is busy, and the way you were going holds.
	var from: Vector2 = game.at
	var words: Vector2 = game.talk.get_global_rect().get_center()
	for i in 8:
		game.at = from.lerp(words,(i+1)/8.0)
		go(1)
	check(game.talk.visible and game.over_window(game.at),"the pointer is on what they say")
	go(6)
	running("and you are still going the way you were")
	off()
	Residents.put("factor",game.motion.point+Vector2(-2.2,1.3))
	key(KEY_E)
	key(KEY_E)
	check(game.talk.visible,"once more")
	var ticks := 0
	while game.talk.visible and ticks<600:
		go(1)
		game.update_actions(DT)
		ticks += 1
	check(ticks>45 and ticks<120,"they go on for about a second (%d ticks)" % ticks)
	var gone: float = game.motion.point.distance_to(nib.place)
	check(gone>Residents.LEASH and gone<Residents.LEASH+.2,"until you are too far off (%.2f m)" % gone)
	running("and you run on when it closes")
	# A click stops you beside them, and they go on talking.
	off()
	Residents.put("factor",game.motion.point+Vector2(-2.2,1.3))
	key(KEY_E)
	click(Vector2(200,600))
	check(not game.following and game.talk.visible,"a click stops you, still talking")
	go(90)
	game.update_actions(DT)
	check(game.motion.velocity==Vector2.ZERO and game.talk.visible and game.in_talk("factor"),"and you come to rest within hearing")
	click(Vector2(200,600))
	check(not game.talk.visible and not game.following,"a second click ends the talk, and does not set you off")
	# Clicking on somebody is a click: it stops you and speaks to them.
	off()
	Residents.put("factor",game.motion.point+Vector2(-1.5,1.0))
	game.neighbors.somebody("factor").position = Vector3(nib.place.x,game.motion.height_at(nib.place),-nib.place.y)
	game.sync_view()
	click(game.camera.unproject_position(game.neighbors.actors.factor.position+Vector3.UP))
	check(game.talk.visible and not game.following and game.motion.velocity==Vector2.ZERO,"a click on somebody stops you to talk")
	key(KEY_E)
	check(not game.talk.visible,"E ends it")
	Residents.put("factor",home)

# A window left open is glass on the run (satchel.gd give_way): seen, steered and
# clicked through. The first click ends the run, and only then is it solid again.
func pointing():
	off()
	key(KEY_I)
	var bag: Rect2 = game.panel.get_global_rect()
	var aim := bag.get_center()
	game.panel._process(1)
	game.at = aim
	check(bag.has_point(game.at) and not game.over_window(game.at),"the pointer is on the satchel, and not busy there")
	go(40)
	check(game.following and game.motion.velocity.normalized().dot(game.screen_heading(aim-size*.5,size.y).normalized())>.99,"it steers through it (%s)" % game.motion.velocity)
	check(is_equal_approx(game.panel.modulate.a,game.panel.SHEER) and game.panel.get_mouse_filter_with_override()==Control.MOUSE_FILTER_IGNORE,"which the world shows through")
	check(not game.bar.arranging() and game.windows.pointed()=="","and nothing happens to the bar")
	var cross: Vector2 = bag.position+game.panel.CLOSE.get_center()
	press(cross)
	check(game.panel.visible and not game.following,"a click on its cross ends the run, and no more")
	for i in 3:
		game.panel._process(.1)
	check(game.panel.modulate.a==1.0 and game.bar.arranging(),"standing, it is solid, and the bar can be changed")
	press(cross,true)
	check(game.panel.visible and not game.following,"the second of two quick clicks is spare")
	press(cross)
	check(not game.panel.visible and not game.following,"the next one closes it")
	# It doesn't come solid and then fade when it is opened on the run.
	off()
	game.panel._process(DT)
	key(KEY_I)
	check(game.panel.visible and is_equal_approx(game.panel.modulate.a,game.panel.SHEER),"opened on the run, it is glass at once")
	# A page left open is no reason not to mend yourself. To read one is.
	var book = game.book
	var was := [book.profession,book.stone,game.fight.player.health,game.fight.player.ember]
	book.profession = "Healer"
	book.stone = true
	game.fight.player.health = 50
	game.fight.player.ember = 100
	check(game.fight.care.equipped(book),"a Healer with their stone out")
	game.mend_self()
	check(game.fight.care.self_active,"mends on the run with the satchel open")
	game.steer(false)
	game.mend_self()
	check(not game.fight.care.self_active,"can leave off again after stopping")
	game.mend_self()
	check(not game.fight.care.self_active,"and not while standing and reading")
	book.profession = was[0]
	book.stone = was[1]
	game.fight.player.health = was[2]
	game.fight.player.ember = was[3]
	key(KEY_I)
	# The map as well.
	off()
	key(KEY_M)
	game.at = size*.5-west()*size.y*.3
	go(25)
	check(game.motion.velocity.normalized().dot(Vector2.RIGHT)>.99,"over the map the pointer still steers")
	key(KEY_M)
	# A course is never kept from an earlier run.
	off()
	game.stop()
	go(1)
	check(game.trail.is_empty(),"a stop forgets it")

# What is done standing still does stop you.
func standing():
	game.stop()
	game.motion.point = game.motion.map.font_point()+Vector2(1.6,0)
	game.motion.point = game.motion.resume(game.motion.point)
	game.fight.player.health = 40
	game.at = size*.5+west()*size.y*.3
	game.following = true
	go(1)
	check(game.safe(),"at the font")
	key(KEY_E)
	check(game.tending and not game.following,"E rests, and resting is done standing")
	go(30)
	check(game.fight.player.health>44,"it heals (%.1f)" % game.fight.player.health)
	game.stop()
	game.tending = false
	game.fight.player.health = game.fight.player.vitality
	game.following = true
	game.motion.velocity = Vector2(-3,0)
	key(KEY_E)
	check(game.following and not game.tending,"E at the font in good health is nothing")
	game.following = true
	game.dock.open.emit("system")
	check(game.system.visible and not game.following,"the System window stops you")
	key(KEY_ESCAPE)
	game.following = true
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not game.following,"and so does leaving the game's window")

func aboard():
	game.dev.use("sail")
	var ship = game.voyage
	check(ship!=null,"aboard")
	ship.busy = false
	ship.wash("f")
	ship.put_at(ship.people.elf.at+Vector2(1.2,0),ship.Plan.BELOW)
	game.following = true
	ship.advance(Vector2.ZERO,DT)
	key(KEY_E)
	check(ship.parley.visible and game.following,"E speaks aboard without stopping you")
	key(KEY_ESCAPE)
	check(not ship.parley.visible and game.following,"Esc ends the talk and not the run")
	key(KEY_E)
	click(Vector2(200,600))
	check(ship.parley.visible and not game.following,"a click ends the run and not the talk")
	click(Vector2(200,600))
	check(not ship.parley.visible and not game.following,"and the next one the talk")
	game.following = true
	key(KEY_E)
	ship.put_at(ship.people.elf.at+Vector2(0,ship.REACH+ship.LEASH+.3),ship.Plan.BELOW)
	ship.advance(Vector2.ZERO,DT)
	check(not ship.parley.visible and game.following,"walking off ends it by itself")
	key(KEY_ESCAPE)
	check(not game.following and not game.system.visible,"then Esc stops you")
	game.disembark()
	game.book.voyage = {}

func click(at: Vector2):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	game._unhandled_input(event)

func key(code: int):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

# ------------------------------------------------------------ the server

var ticks := {}
func party(names: Array):
	var server = World.new(Motion.new())
	server.habitat.only([])
	server.folk.active = false
	for i in names.size():
		check(server.join(names[i],i+2)=="","%s arrives" % names[i])
		server.people[names[i]].fight.motion.point = SPOT+Vector2(i*3,8)
		ticks[names[i]] = 0
	return server

# One tick, with whoever is in ways walking theirs.
func tick(server,ways: Dictionary):
	for who in ways:
		ticks[who] += 1
		server.steer(server.people[who],ticks[who],ways[who],ways[who]!=Vector2.ZERO)
	server.step()

func served():
	var server = party(["Mara"])
	var g = server.people.Mara
	var m = g.fight.motion
	m.point = SPOT
	for i in 40:
		tick(server,{"Mara":Vector2.LEFT})
	var slowest := INF
	var nib: Dictionary = Residents.PEOPLE.factor
	var home: Vector2 = nib.place
	server.drops[900] = {"point":m.point,"items":["grain"],"until":server.tick+999}
	server.action(g,1,"gather","","")
	check(g.book.bag.get("grain",0)>0,"the server hands it over")
	slowest = minf(slowest,m.velocity.length())
	tick(server,{"Mara":Vector2.LEFT})
	server.action(g,2,"drop","grain","one")
	check(server.drops.size()==1,"and takes it back")
	slowest = minf(slowest,m.velocity.length())
	tick(server,{"Mara":Vector2.LEFT})
	Residents.put("factor",m.point+Vector2(-1.5,1.3))
	var hello: Dictionary = server.action(g,3,"meet","factor","")
	check(hello.has("message") and g.speaker=="factor","somebody answers in passing")
	slowest = minf(slowest,m.velocity.length())
	Residents.put("factor",m.point+Vector2(4.5,0))
	check(server.in_talk(g,"factor"),"and still hears you a little way off")
	Residents.put("factor",m.point+Vector2(Residents.LEASH+.1,0))
	check(server.action(g,4,"answer","factor","leave").is_empty(),"but not from further")
	check(slowest>FULL,"and the server never slows you (%.2f m/s)" % slowest)
	Residents.put("factor",home)
	# Resting: steering sent before E and still on its way does not undo it.
	m.point = m.resume(m.map.font_point()+Vector2(1.6,0))
	g.fight.player.health = 40
	for i in 4:
		tick(server,{"Mara":Vector2.LEFT*.2})
	for i in 3:
		ticks.Mara += 1
		server.steer(g,ticks.Mara,Vector2.LEFT*.2,true)
	server.action(g,5,"rest","","")
	for i in 60:
		tick(server,{"Mara":Vector2.ZERO})
	check(g.fight.player.health>48,"E at the font on the run rests you (%.1f)" % g.fight.player.health)

# Up behind somebody, past them, and on.
func swapping():
	for ahead in [Vector2.ZERO,Vector2.LEFT*.5,Vector2.RIGHT]:
		var server = party(["Mara","Thorn"])
		var a = server.people.Mara
		var b = server.people.Thorn
		a.fight.motion.point = SPOT
		b.fight.motion.point = SPOT+Vector2(-7 if ahead.x>=0 else -4,0)
		a.pulled = -200
		b.pulled = -200
		var steps := 0
		while a.fight.motion.point.distance_to(b.fight.motion.point)>1.2 and steps<400:
			tick(server,{"Mara":Vector2.LEFT,"Thorn":ahead})
			steps += 1
		var from: Vector2 = a.fight.motion.point
		var to: Vector2 = b.fight.motion.point
		var pace: Vector2 = b.fight.motion.velocity
		check(a.fight.motion.velocity.length()>FULL,"she runs up behind them")
		server.action(a,1,"pull","","")
		check(a.fight.motion.point==to and b.fight.motion.point==from,"and they change places")
		check(a.fight.motion.velocity.length()>FULL and b.fight.motion.velocity==pace,"each at their own pace")
		var x: float = a.fight.motion.point.x
		for i in 30:
			tick(server,{"Mara":Vector2.LEFT,"Thorn":ahead})
		check(x-a.fight.motion.point.x>3.1,"she loses nothing by it (%.2f m in half a second, them at %s)" % [x-a.fight.motion.point.x,ahead])
		check((b.fight.motion.point.x-from.x)*signf(ahead.x)>=0 if ahead else b.fight.motion.point==from,"and they go on as they were")
	# Pressed up against somebody who will not move, too.
	var server = party(["Mara","Thorn"])
	var a = server.people.Mara
	a.fight.motion.point = SPOT
	server.people.Thorn.fight.motion.point = SPOT+Vector2(-1.4,0)
	a.pulled = -200
	server.people.Thorn.pulled = -200
	for i in 60:
		tick(server,{"Mara":Vector2.LEFT,"Thorn":Vector2.ZERO})
	var held: float = a.fight.motion.point.x
	server.action(a,1,"pull","","")
	for i in 30:
		tick(server,{"Mara":Vector2.LEFT,"Thorn":Vector2.ZERO})
	check(held-a.fight.motion.point.x>3.8,"held up and then past (%.2f m)" % (held-a.fight.motion.point.x))

# What the one who pressed P sees, with six ticks each way and a packet in
# nine lost: one step past the other, and no more corrections than that.
func seen():
	var server = party(["Mara","Thorn"])
	var g = server.people.Mara
	var other = server.people.Thorn
	g.fight.motion.point = SPOT
	other.fight.motion.point = SPOT+Vector2(-7,0)
	g.pulled = -200
	other.pulled = -200
	var mine := Encounter.new(Motion.new(),true)
	mine.archery = Archery.new()
	mine.archery.foreseen = true
	var guess := Prediction.new()
	guess.accept(mine,through(server,g,mine),"Mara")
	var up := []
	var down := []
	var pressed := -1
	var jolts := []
	var backwards := 0.0
	var drawn: Vector2 = mine.motion.point
	for i in 150:
		guess.predict(mine,Vector2.LEFT,true)
		up.append([guess.sequence,Vector2.LEFT,true])
		if pressed<0 and mine.motion.point.distance_to(other.fight.motion.point)<1.2:
			pressed = i
		if i==pressed+6 and pressed>=0:
			server.action(g,1,"pull","","")
		if up.size()>6:
			var p: Array = up.pop_front()
			if p[0]%9!=4:
				server.steer(g,p[0],p[1],p[2])
		server.step()
		if i%3==0:
			down.append(through(server,g,mine))
		if down.size()>2:
			guess.accept(mine,down.pop_front(),"Mara")
			if guess.correction>.35:
				jolts.append(guess.correction)
		var now: Vector2 = mine.motion.point+guess.offset
		if i>10:
			backwards = maxf(backwards,now.x-drawn.x)
		drawn = now
	check(pressed>0 and g.pulled>0,"P is pressed at a run")
	check(jolts.size()==1 and jolts[0]<2.5,"the swap is the one thing not foreseen %s" % [jolts])
	check(backwards<.03,"and is never seen as a step back (%.3f m)" % backwards)
	check(mine.motion.point.x<other.fight.motion.point.x-4,"and she is away")

func through(server,g,mine) -> Array:
	return Protocol.decode_snapshot(Protocol.encode_snapshot(server.snapshot(g),server.habitat.actors),mine.actors)
