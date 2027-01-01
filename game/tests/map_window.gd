extends SceneTree

# The map as something to keep in sight while running about (map_window.gd): taken by
# the top, pulled at its edges, made faint, left alone by whatever else opens, and out
# of the way of whoever steers. With real mouse events, sent through the viewport.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/map_window.gd

const Atlas = preload("res://atlas.gd")
const MapWindow = preload("res://map_window.gd")
const Book = preload("res://wardrobe.gd")
const SPOT := Vector2(1490.5,3927.0)    # open ground, 25 m of it to the west
const DT := 1.0/60
class Pointed extends "res://coast.gd":
	var at := Vector2.ZERO
	var aimed := 0
	var loosed := 0
	func cursor() -> Vector2:
		return at
	func take_aim():
		aimed += 1
	func let_go():
		loosed += 1

var failures := 0
var checks := 0
var game
var chart
var atlas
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
	# The smallest there is.
	game.get_window().size = Vector2i(1280,720)
	await process_frame
	await process_frame
	chart = game.windows.chart
	atlas = chart.atlas
	size = game.get_viewport().get_visible_rect().size
	in_the_row()
	await taken()
	left_alone()
	pulled()
	faint()
	steering()
	hidden_and_back()
	bought()
	kept()
	await any_screen()
	put_back()
	game.queue_free()
	await process_frame
	print("Map window: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

# ---------------------------------------------------------------- hands

func key(code: int):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

func button(at: Vector2,down: bool,which:=MOUSE_BUTTON_LEFT,twice:=false):
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.double_click = twice
	event.position = at
	event.global_position = at
	game.at = at
	root.push_input(event,true)

func move(from: Vector2,to: Vector2,steps:=4):
	for i in steps:
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to,(i+1.0)/steps)
		event.global_position = event.position
		event.relative = (to-from)/steps
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		game.at = event.position
		root.push_input(event,true)

func drag(from: Vector2,by: Vector2):
	button(from,true)
	move(from,from+by)
	button(from+by,false)

func click(at: Vector2,which:=MOUSE_BUTTON_LEFT):
	button(at,true,which)
	button(at,false,which)

func box() -> Rect2:
	return chart.get_global_rect()

func top() -> Vector2:
	return box().position+Vector2(60,24)

func middle() -> Vector2:
	return box().position+atlas.VIEW.get_center()

func inside(label: String):
	check(Rect2(Vector2.ZERO,game.get_viewport().get_visible_rect().size).grow(-MapWindow.MARGIN+.5).encloses(box()),"%s, it is on the screen (%s)" % [label,box()])

# ---------------------------------------------------------------- what is asked of it

func in_the_row():
	key(KEY_M)
	check(chart.visible and not chart.loose and game.windows.opened==[chart] and box().size==MapWindow.FIRST,"it opens among the others (%s)" % box())
	check(is_equal_approx(box().end.x,size.x-game.windows.EDGE),"at the right")
	click(top())
	check(not chart.loose,"a click on the top moves nothing")
	click(middle())
	check(not game.following,"and one on the painting sends nobody running")
	key(KEY_ESCAPE)
	check(not chart.visible,"Esc closes it there")
	check(chart.get_index()<game.talk.get_index() and chart.get_index()<game.panel.get_index(),"it lies under conversations and the other windows")

func taken():
	key(KEY_M)
	key(KEY_I)
	check(game.windows.opened.size()==2,"with the satchel beside it")
	var before := box()
	drag(top(),Vector2(-120,60))
	check(chart.loose and box().position.is_equal_approx(before.position+Vector2(-120,60)) and box().size==before.size,"the top moves it (%s, %s)" % [before,box()])
	check(game.windows.opened==[game.panel] and not chart.busy(),"out of the row")
	check(is_equal_approx(game.panel.get_global_rect().end.x,size.x-game.windows.EDGE),"where the satchel moves up")
	drag(top(),Vector2(-3000,-3000))
	check(box().position.is_equal_approx(Vector2.ONE*MapWindow.MARGIN),"never off the screen (%s)" % box())
	drag(top(),Vector2(4000,4000))
	check(box().end.is_equal_approx(size-Vector2.ONE*MapWindow.MARGIN),"on no side (%s)" % box())
	drag(top(),Vector2(-300,-40))
	await process_frame
	inside("moved about")
	key(KEY_ESCAPE)
	check(not game.panel.visible and chart.visible,"Esc closes the satchel, and the map stays")

func left_alone():
	check(not game.windows.any() and game.windows.showing("map") and game.dock.showing("map"),"nothing is open, and yet the map is there")
	var lies := box()
	for code in [KEY_I,KEY_L,KEY_K]:
		key(code)
	check(chart.visible and box()==lies and game.windows.opened.size()==2,"two others fit beside it (%s)" % [game.windows.opened.size()])
	key(KEY_ESCAPE)
	game.following = true
	key(KEY_ESCAPE)
	check(not game.following and chart.visible,"with only the map there, Esc stops you")
	key(KEY_ESCAPE)
	check(game.system.visible and chart.visible,"and then it is for the System window")
	key(KEY_ESCAPE)
	check(not game.system.visible and chart.visible,"which closes again")
	# In a conversation.
	game.motion.point = game.motion.map.residents.host.at+Vector2(1,0)
	game.converse(game.nearby_resident())
	check(game.talk.visible and chart.visible,"somebody to talk to doesn't take it away")
	key(KEY_M)
	check(game.talk.visible and not chart.visible,"M puts it away, and they talk on")
	key(KEY_M)
	check(game.talk.visible and chart.visible and box()==lies,"and brings it back where it was (%s)" % box())
	game.talk.hide()
	click(box().position+chart.CLOSE.get_center())
	check(not chart.visible,"its cross closes it")
	key(KEY_M)
	check(chart.visible and chart.loose and box()==lies,"and it remembers its place")

func pulled():
	chart.settle_at(Rect2(300,120,540,500))
	var was := box()
	# [where it is taken, by how much, what comes of it]
	for pull in [[was.end-Vector2(3,3),Vector2(40,30),Rect2(300,120,580,530)],[Vector2(was.position.x+2,was.end.y-3),Vector2(50,-60),Rect2(350,120,490,440)],
			[Vector2(was.position.x+2,350),Vector2(-60,80),Rect2(240,120,600,500)],[Vector2(was.end.x-2,350),Vector2(-70,0),Rect2(300,120,470,500)],
			[Vector2(520,was.end.y-2),Vector2(0,-50),Rect2(300,120,540,450)],[Vector2(520,was.position.y+2),Vector2(0,40),Rect2(300,160,540,460)]]:
		chart.settle_at(was)
		drag(pull[0],pull[1])
		check(box().is_equal_approx(pull[2]),"pulled at %s by %s it is %s (%s)" % [pull[0],pull[1],pull[2],box()])
		check(atlas.size==box().size and atlas.sheet.size==atlas.VIEW.size and atlas.pen.size==atlas.VIEW.size,"and the painting with it")
	# No further than there is any use, and than there is screen.
	chart.settle_at(was)
	drag(was.end-Vector2(3,3),Vector2(-900,-900))
	check(box()==Rect2(was.position,MapWindow.LEAST),"it gets no smaller than that (%s)" % box())
	check(not atlas.roomy() and range(3).all(func(i): return atlas.VIEW.encloses(atlas.button(i))),"and still has room for its buttons")
	check(chart.SLIDER.position.x>chart.LEFT+20 and chart.SLIDER.end.x<chart.CLOSE.position.x,"its slider and its cross")
	drag(Vector2(box().position.x+2,box().position.y+2),Vector2(700,700))
	check(box()==Rect2(was.position,MapWindow.LEAST),"from the other side either")
	drag(box().end-Vector2(3,3),Vector2(5000,5000))
	check(box().end.is_equal_approx(size-Vector2.ONE*MapWindow.MARGIN) and box().position==was.position,"and no larger than the screen (%s)" % box())
	# However it is cut, the whole painting can be seen in it.
	for shape in [Vector2(250,600),Vector2(1100,260),Vector2(540,500)]:
		chart.settle_at(Rect2(Vector2(20,20),shape))
		atlas.zoom = 0
		atlas.settle()
		var all := Rect2(atlas.on_view(Vector2.ZERO),Atlas.PAINTING*atlas.zoom)
		check(Rect2(Vector2.ZERO,atlas.VIEW.size).grow(.01).encloses(all),"all of it in %s (%s in %s)" % [shape,all,atlas.VIEW.size])
		atlas.zoom = Atlas.NEAR

func faint():
	var rail: Rect2 = chart.SLIDER
	var at := box().position+rail.position
	click(at+Vector2(rail.size.x*.5,10))
	check(absf(chart.strength-.6)<.06 and atlas.strength==chart.strength,"half way along the slider (%s)" % chart.strength)
	check(is_equal_approx(atlas.fog.get_shader_parameter("strength"),chart.strength),"the painting is told")
	button(at+Vector2(rail.size.x*.5,10),true)
	move(at+Vector2(rail.size.x*.5,10),at+Vector2(-400,300))
	check(is_equal_approx(chart.strength,MapWindow.FAINTEST) and chart.busy(),"dragged past its end it is as faint as it gets, and never gone")
	button(at+Vector2(-400,300),false)
	check(not chart.busy() and box().position==Vector2(20,20),"which doesn't move the window")
	click(at+Vector2(rail.size.x,10))
	check(chart.strength==1,"and it can be made solid again (%s)" % chart.strength)

# Flat out to the west, the pointer well ahead (as in tests/stride.gd).
func off():
	game.stop()
	game.motion.point = SPOT
	game.at = size*.5+west()*size.y*.3
	game.following = true
	go(30)

func go(ticks: int):
	for i in ticks:
		game._physics_process(DT)

func west() -> Vector2:
	var best := Vector2.LEFT
	for i in 64:
		var way := Vector2.from_angle(i*TAU/64)
		if game.screen_heading(way*size.y*.3,size.y).dot(Vector2.LEFT)>game.screen_heading(best*size.y*.3,size.y).dot(Vector2.LEFT):
			best = way
	return best

func heads(way: Vector2) -> bool:
	return game.following and game.motion.velocity.normalized().dot(way)>.99

func steering():
	# Over most of the screen, and so under the pointer all the time.
	chart.settle_at(Rect2(100,60,1000,600))
	off()
	check(box().has_point(game.at) and heads(Vector2.LEFT),"the pointer steers over it (%s)" % game.motion.velocity)
	game.at = size*.5-west()*size.y*.3
	go(25)
	check(box().has_point(game.at) and heads(Vector2.RIGHT),"whichever way (%s in %s, %s)" % [game.at,box(),game.motion.velocity])
	# While it is dragged, they keep to their way.
	off()
	var ahead: Vector2 = game.at
	button(ahead,true)
	var seen: Vector2 = atlas.middle
	for i in 12:
		var to := ahead.lerp(size*.5-west()*size.y*.25,(i+1)/12.0)
		move(ahead.lerp(size*.5-west()*size.y*.25,i/12.0),to,1)
		go(1)
	go(20)
	check(atlas.dragging and not atlas.following and not atlas.middle.is_equal_approx(seen),"the painting slides")
	check(heads(Vector2.LEFT),"and they run on as they were (%s)" % game.motion.velocity)
	button(game.at,false)
	check(game.following and not chart.busy(),"letting go of it is no click")
	go(25)
	check(heads(Vector2.RIGHT),"then the pointer steers again (%s)" % game.motion.velocity)
	atlas.press_button(2)
	off()
	button(top(),true)
	for i in 10:
		move(top(),top()+Vector2(-2,-1),1)
		go(3)
	check(chart.busy() and heads(Vector2.LEFT),"nor does moving the window turn them (%s)" % game.motion.velocity)
	button(game.at,false)
	# A click goes through to the world.
	chart.settle_at(Rect2(100,60,1000,600))
	off()
	click(game.at)
	check(not game.following,"a click on it stops them")
	click(size*.5+west()*size.y*.3)
	check(game.following,"and the next sends them off")
	game.stop()
	var at := middle()
	button(at,true)
	move(at,at+Vector2(2,1),1)
	button(at+Vector2(2,1),false)
	check(game.following and atlas.following,"with a hand that shakes too")
	game.stop()
	for i in 3:
		click(box().position+atlas.button(i).get_center())
	check(not game.following and atlas.offers(),"its buttons are buttons")
	atlas.mouse_exited.emit()
	check(not atlas.offers(),"which are only there with the pointer on it")
	click(top())
	check(not game.following,"and its top is its top")
	var before := [game.aimed,game.loosed]
	click(middle(),MOUSE_BUTTON_RIGHT)
	check([game.aimed,game.loosed]==[before[0]+1,before[1]+1],"a bow is drawn and loosed across it (%s)" % [[game.aimed,game.loosed]])
	var zoom: float = game.zoom
	var near: float = atlas.zoom
	button(middle(),true,MOUSE_BUTTON_WHEEL_UP)
	check(game.zoom==zoom and atlas.zoom>near,"the wheel is for the map")

func hidden_and_back():
	var lies := box()
	key(KEY_F4)
	check(game.surveying and not chart.visible,"F4 hides it")
	key(KEY_F4)
	check(chart.visible and box()==lies,"and brings it back")
	key(KEY_F4)
	key(KEY_M)
	check(not game.surveying and chart.visible,"M brings everything back, and the map with it")
	key(KEY_M)
	key(KEY_F4)
	key(KEY_F4)
	check(not chart.visible,"what was closed stays closed")
	key(KEY_M)
	game.windows.clear()
	check(not chart.visible,"a lost connection takes it away")
	game.windows.back()
	check(chart.visible and box()==lies,"until they are back")
	game.windows.back()

# A map bought while it is there.
func bought():
	chart.settle_at(Rect2(200,100,420,400))
	game.book.charts.append("north_farms")
	game.refresh()
	check(atlas.lifting==0 and not atlas.following and not atlas.fresh() and Atlas.part_at(atlas.middle)=="north_farms","its fog lifts before their eyes")
	for i in 30:
		atlas._process(.1)
	check(atlas.lifting<1 or not atlas.following,"for as long as it takes")
	for i in 40:
		atlas._process(.1)
	check(atlas.lifting==1 and atlas.following,"then it goes back to them")
	game.refresh()
	check(atlas.lifting==1 and atlas.following,"once")

func kept():
	chart.settle_at(Rect2(700,300,420,330))
	chart.fade(.45)
	var said: String = chart.spell()
	var other := MapWindow.new()
	root.add_child(other)
	other.read(said,.45)
	other.place()
	check(other.loose and other.atlas.loose and other.get_global_rect().is_equal_approx(box()) and is_equal_approx(other.strength,.45),"its place, size and strength are kept (%s, %s)" % [said,other.get_global_rect()])
	for wrong in ["","1,2,3","a,b,c,d","1,2,3,4,5"]:
		other.read(wrong,"much")
		check(not other.loose and not other.atlas.loose and other.strength==1,"“%s” is a map nobody moved" % wrong)
	other.read("-3,7,1,99999999",-4.0)
	other.place()
	check(other.size.x==MapWindow.LEAST.x and other.size.y<=size.y and is_equal_approx(other.strength,MapWindow.FAINTEST) and Rect2(Vector2.ZERO,size).encloses(other.get_global_rect()),"and no number is believed that puts it out of reach (%s)" % other.get_global_rect())
	other.queue_free()
	check(not FileAccess.file_exists(MapWindow.Profile.FILE),"a test writes nothing down")

func any_screen():
	chart.fade(1)
	for corner in [Vector2.ZERO,Vector2(1,0),Vector2(0,1),Vector2.ONE]:
		game.get_window().size = Vector2i(1280,720)
		await process_frame
		chart.settle_at(Rect2(Vector2.ONE*6+(size-Vector2(12,12)-Vector2(400,320))*corner,Vector2(400,320)))
		for shape in [Vector2i(1280,800),Vector2i(1720,720),Vector2i(2560,1080),Vector2i(1280,720)]:
			game.get_window().size = shape
			await process_frame
			await process_frame
			var all: Vector2 = game.get_viewport().get_visible_rect().size
			var want := Rect2(Vector2.ONE*6+(all-Vector2(12,12)-Vector2(400,320))*corner,Vector2(400,320))
			check(box().position.distance_to(want.position)<1.5 and box().size==want.size,"in its corner %s at %s (%s, %s)" % [corner,shape,box(),want])
			inside("at %s" % shape)
	# Too large for a smaller one, it is as large as that allows, and no longer.
	game.get_window().size = Vector2i(1720,720)
	await process_frame
	chart.settle_at(Rect2(10,10,1600,690))
	game.get_window().size = Vector2i(1280,720)
	await process_frame
	await process_frame
	inside("smaller than it was")
	check(chart.extent.x==1600,"and it isn't forgotten how large it was")

func put_back():
	check(chart.loose,"it is loose still")
	button(top(),true,MOUSE_BUTTON_LEFT,true)
	button(top(),false)
	check(not chart.loose and not atlas.loose and game.windows.opened==[chart] and box().size==MapWindow.FIRST and is_equal_approx(box().end.x,size.x-game.windows.EDGE),"two clicks on the top put it back (%s)" % box())
	check(chart.spell()=="","and that is kept as well")
	key(KEY_ESCAPE)
	check(not chart.visible,"where Esc closes it")
