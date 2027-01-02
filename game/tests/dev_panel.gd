# The development panel (dev_panel.gd, dev_list.gd): one key opens it, everything is on
# it, what is marked as kept is what the save keeps, erasing asks first, the keys it took
# over do nothing any more, and no server but a private development one has any of it. To
# a game master it is their own list (tests/gm.gd has what the server makes of it).
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/dev_panel.gd
extends SceneTree

const List = preload("res://dev_list.gd")
# Everything that had a key before 0.103, in the order of docs/dev-panel.md.
const ALL := ["hour","hour_back","moon","moon_back","weather","places","region","sail","invincible","fall","lesson","lessons","restart","erase",
	"errand","loan","light","torch","daze","daze_kind","named","helper","hurt","wood","body","study","look","look_back","clothes","weapon","training",
	"sword","hood","cloak","readout","survey"]
const KEPT := ["sail","lesson","lessons","erase","named"]
var failures := 0
var scene
var dev

class Net:
	extends Node
	var dev := false
	var teleport := false
	var online := true
	var sent := []
	var selected := ""
	var lobby := {"input":{"visible":false},"visible":true}
	var gm := {}
	var who := "Mara"
	var shares := {"names":["Mara","Thorn"]}
	var asked := []
	func master(verb: String,what:=""):
		asked.append([verb,what])
	var solitary := false
	var near := []
	func near_me() -> Array:
		return near
	func pick():
		asked.append(["pick"])
	func call_out():
		asked.append(["call"])
	func send(verb: String,a:="",b:=""):
		sent.append([verb,a,b])

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func key(code: int,shift:=false,ctrl:=false,echo:=false):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.shift_pressed = shift
	event.ctrl_pressed = ctrl
	event.echo = echo
	scene._unhandled_input(event)

func click(at: Vector2):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	dev._gui_input(event)

func items() -> Array:
	var out := []
	for column in List.of(scene):
		for group in column:
			for row in group[1]:
				out.append_array(row)
	return out

func run():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	dev = scene.dev
	await process_frame
	opens()
	complete()
	await fits()
	old_keys()
	saved()
	await erasing()
	await aboard()
	servers()
	await masters()
	scene.queue_free()
	await process_frame
	print("Development panel failures ",failures)
	quit(1 if failures else 0)

func opens():
	check(not dev.visible,"closed at first")
	key(KEY_F12)
	check(not dev.visible,"F12 alone is nothing")
	key(KEY_F12,true)
	check(dev.visible,"Shift+F12 opens it")
	key(KEY_F12,true,false,true)
	check(dev.visible,"held down, it stays")
	key(KEY_F12,true)
	check(not dev.visible,"and closes it")
	scene.following = true
	key(KEY_F12,true)
	check(scene.following,"whoever runs runs on")
	key(KEY_ESCAPE)
	check(not dev.visible and scene.following and not scene.system.visible,"Esc closes it and no more")
	scene.stop()
	# It takes turns with everything else.
	for page in ["satchel","map","system"]:
		key(KEY_F12,true)
		scene.open_page(page)
		check(not dev.visible,"the %s page takes its place" % page)
		key(KEY_F12,true)
		check(dev.visible and not scene.panel.visible and not scene.system.visible,"and gives it back")
		dev.hide()
	for pair in [["places",scene.landmarks],["weather",scene.forecast]]:
		key(KEY_F12,true)
		check(dev.use(pair[0]) and pair[1].visible and not dev.visible,"%s opens in its place" % pair[0])
		key(KEY_F12,true)
		check(dev.visible and not pair[1].visible,"and gives it back")
		dev.hide()
	key(KEY_F12,true)
	check(dev.use("survey") and scene.surveying and not dev.visible,"nothing is left over a picture")
	key(KEY_F4)
	check(not scene.surveying,"and F4 brings it back")
	key(KEY_F12,true)
	click(dev.CLOSE.get_center())
	check(not dev.visible,"the cross closes it")

func complete():
	var ids := items().map(func(i): return i.id)
	for id in ALL:
		check(ids.count(id)==1,"%s is on it once" % id)
	check(ids.size()==ALL.size(),"and nothing this test hasn't heard of (%d)" % ids.size())
	check(items().filter(func(i): return i.kept).map(func(i): return i.id).all(func(id): return id in KEPT) and items().filter(func(i): return i.kept).size()==KEPT.size(),"what is marked as kept")
	check(items().filter(func(i): return i.asks).map(func(i): return i.id)==["erase"],"only erasing asks")
	check(not dev.use("nonsense"),"nothing by another name")

# Every word has room, and the window stands clear of the dock and the bar.
func fits():
	var font: Font = ThemeDB.fallback_font
	for column in List.of(scene):
		for group in column:
			for row in group[1]:
				var wide: float = (dev.COLUMN-6*(row.size()-1))/row.size()
				for item in row:
					check(dev.measure(item.label,12)<=wide-(30 if item.kept else 10),"room for “%s”" % item.label)
					var lines := font.get_multiline_string_size(item.does+" "+item.no,HORIZONTAL_ALIGNMENT_LEFT,dev.WIDE-2*dev.LEFT,14).y
					check(lines<45,"two lines at most for “%s”" % item.does)
	for line in [List.KEPT,List.HELD,List.MASTERS]:
		check(dev.measure(line,13)<=dev.WIDE-2*dev.LEFT-14,"room for “%s”" % line)
	for size in [Vector2(1280,720),Vector2(1280,800),Vector2(1720,720)]:
		scene.get_window().size = size
		dev.hide()
		key(KEY_F12,true)
		await process_frame
		var view: Vector2 = scene.get_viewport().get_visible_rect().size
		var window := Rect2(dev.position,dev.size)
		check(Rect2(Vector2.ZERO,view).encloses(window) and not window.intersects(Rect2(scene.dock.position,scene.dock.size)) and not window.intersects(scene.bar.get_global_rect()) and not window.intersects(scene.action.get_global_rect()),"inside the screen, clear of dock, bar and prompt, at %s (%s)" % [size,window])
	dev.hide()

# What every key it took over did can be seen in one of these.
func signs() -> Array:
	return [scene.clock.hour,scene.clock.moon,scene.clock.day,scene.motion.point,scene.fight.get_instance_id(),scene.fight.player.health,scene.fight.invincible,scene.fight.events.duplicate(),
		scene.forecast.visible,scene.landmarks.visible,scene.panel.visible,dev.visible,scene.voyage,scene.named.sure,scene.Moonlight.lent,scene.helper,scene.dazing,scene.wood_show,scene.errand.size(),
		scene.hero.body,scene.hero.fern_preview,scene.hero.blade_stowed,scene.hero.hood_up,scene.hero.cloak_cut,scene.book.trying,scene.book.wielded(),scene.book.hurried.size(),JSON.stringify(scene.book.record())]

func old_keys():
	scene.fight.events.clear()
	var before := signs()
	for code in [KEY_T,KEY_Y,KEY_W,KEY_F9,KEY_N,KEY_K,KEY_X,KEY_S,KEY_R,KEY_D,KEY_F10,KEY_F7,KEY_J,KEY_U,KEY_Z,KEY_H]:
		for shift in [false,true]:
			for ctrl in [false,true]:
				if (code==KEY_K and not shift or code==KEY_T) and not ctrl:
					continue
				key(code,shift,ctrl)
				check(signs()==before,"%s%s%s does nothing alone any more" % ["Ctrl+" if ctrl else "","Shift+" if shift else "",OS.get_keycode_string(code)])
	# K by itself has another use since 0.109, and only that one.
	key(KEY_K)
	check(scene.panel.visible and scene.panel.page=="keys" and not scene.fight.invincible,"K opens the key items, and nobody is spared for it")
	key(KEY_K)
	check(signs()==before,"and closes them")
	# And T since 0.117: how they feel (emote_panel.gd). With Shift too, which may go down
	# first when it is for the lower row.
	check(not scene.emotes.open and not scene.emotes.held,"none of those opened the emotes")
	for shift in [false,true]:
		key(KEY_T,shift)
		scene.emotes.hold(false)
		check(scene.emotes.open and signs()==before,"T opens the emotes, and does what it did no more")
		key(KEY_T,shift)
		scene.emotes.hold(false)
		check(not scene.emotes.open and signs()==before,"and puts them away")
	for code in [KEY_E,KEY_B,KEY_L,KEY_C]:
		key(code,true)
		check(signs()==before,"nor Shift+%s" % OS.get_keycode_string(code))
	key(KEY_G)
	check(signs()==before,"nor G without Shift")

# What isn't marked leaves what is kept of them as it was; a lesson doesn't.
func saved():
	scene.fight.player.health = scene.fight.player.vitality
	var book = scene.book
	book.profession = "Fighter"
	book.collect("guard","Poise")
	book.manage("Poise","train")
	# Where they stand and how they are is always saved, so that is left out.
	var record := func():
		var kept: Dictionary = book.record()
		kept.erase("state")
		return JSON.stringify(kept)
	for item in items():
		if item.id in KEPT+["places","weather","survey","restart","fall"] or dev.find(item.id).no:
			continue
		var was: String = record.call()
		check(dev.use(item.id),"%s can be pressed" % item.id)
		# Those that lend something: on, until they have taken it back.
		var presses := 1
		if item.id=="clothes":
			check(record.call()==was,"not even while they are being tried")
		while item.id in ["loan","errand","clothes","torch","light","wood"] and dev.find(item.id).on and presses<20:
			if scene.wood_show and scene.wood_show.waiting:
				scene.wood_show.waiting = false
				scene.wood_show.next(scene)
			dev.use(item.id)
			presses += 1
		scene.persist()
		check(record.call()==was,"%s leaves the save as it was" % item.id)
	check(presses_do(),"and they do something")
	scene.fight.player.health = scene.fight.player.vitality
	var level: int = book.level("Poise")
	check(dev.use("lesson") and book.level("Poise")==level+1,"a lesson is kept")
	check(dev.use("lessons") and book.level("Poise")==level+11,"and ten")
	check(dev.use("fall") and scene.fight.player.health<=0,"down")
	check(not dev.use("lesson") and not dev.use("invincible") and book.level("Poise")==level+11,"and most of it waits until they are up")
	check(dev.use("restart") and scene.fight.player.health==scene.fight.player.vitality and book.level("Poise")==level+11,"at full strength, with what they know")

func presses_do() -> bool:
	var hour: float = scene.clock.hour
	dev.use("hour")
	var on: float = fposmod(scene.clock.hour-hour,24.0)
	dev.use("hour_back")
	return is_equal_approx(on,1.0) and absf(scene.clock.hour-hour)<.001

func erasing():
	scene.book.glints = 77
	key(KEY_F12,true)
	check(dev.use("erase") and scene.book.glints==77 and dev.asking=="erase","erasing asks")
	key(KEY_ESCAPE)
	key(KEY_F12,true)
	check(dev.asking=="" and not dev.sure() and scene.book.glints==77,"and has forgotten it once closed")
	dev.use("erase")
	dev.use("hour")
	check(dev.asking=="" and not dev.sure() and scene.book.glints==77,"or something else is pressed")
	await process_frame
	await process_frame
	var button = dev.controls.find_key("erase")
	check(button!=null,"there is a button for it")
	if button!=null:
		click(button.get_center())
		check(dev.asking=="erase","which asks")
		await process_frame
		await process_frame
		click(button.get_center())
		check(scene.book.glints==77,"twice on the same place is not yes")
		await process_frame
		await process_frame
		click(dev.controls.find_key("no").get_center())
		check(dev.asking=="" and scene.book.glints==77,"no is no")
		click(button.get_center())
		await process_frame
		await process_frame
		click(dev.controls.find_key("yes").get_center())
		check(scene.book.glints!=77 and not dev.visible and scene.book.level("Poise")==0,"and yes is yes")

func aboard():
	check(dev.use("sail") and scene.voyage!=null,"sailing in again")
	key(KEY_F12,true)
	check(dev.visible and dev.find("sail").is_empty() and not dev.find("skip").is_empty(),"aboard, it skips instead")
	check(not dev.use("invincible") and not dev.use("errand") and not dev.use("hour"),"and the rest waits for the shore")
	scene.voyage.busy = false
	var stage: int = scene.voyage.trip.stage
	check(dev.use("skip") and scene.voyage.trip.stage!=stage,"a step on")
	key(KEY_ESCAPE)
	check(not dev.visible and not scene.system.visible,"Esc closes it aboard as well")
	key(KEY_F12,true)
	scene.voyage.talk("closet")
	check(not dev.visible,"it makes way for whoever is spoken to")
	key(KEY_F12,true)
	check(dev.visible and not scene.voyage.parley.visible,"and they for it")
	scene.disembark()
	scene.book.voyage = {}
	dev.hide()
	await process_frame

# Shared play. A real server's players have no list, so nothing opens and nothing is done.
func servers():
	var net := Net.new()
	scene.net = net
	var before := signs()
	key(KEY_F12,true)
	check(not dev.visible and List.of(scene).is_empty(),"on a real server it does not open")
	for id in ALL+["skip"]:
		dev.use(id)
	check(signs()==before and net.sent.is_empty(),"nor does anything on it work, or reach the server")
	check(not scene.system.works(["Shift + F12","","dev"]),"and its key is grey on the Keys page")
	net.dev = true
	key(KEY_F12,true)
	check(dev.visible,"on a private development server it opens")
	check(items().map(func(i): return i.id)==["body","readout","survey"],"with what that server allows")
	for id in ["erase","lesson","hour","invincible","places"]:
		check(not dev.use(id),"%s is not on it" % id)
	check(dev.use("body") and net.sent==[["body","",scene.Wardrobe.BODIES[1]]] or net.sent.size()==1 and net.sent[0][0]=="body","and asks the server for the next body (%s)" % [net.sent])
	net.dev = false
	dev._process(.1)
	check(not dev.visible,"it closes if the server is another")
	# A server whose host lets everybody go anywhere (0.106).
	net.sent.clear()
	net.teleport = true
	key(KEY_F12,true)
	check(dev.visible and items().map(func(i): return i.id)==["places","readout","survey"],"where the host allows teleporting it opens, with the places and nothing else")
	for id in ALL+["skip"]:
		if id not in ["places","readout","survey"]:
			check(not dev.use(id),"%s is not on it" % id)
	check(net.sent.is_empty(),"and nothing was asked")
	# A client of its own makes its list when it is first opened.
	var own = scene.landmarks
	scene.landmarks = null
	check(dev.use("places") and scene.landmarks.visible and scene.landmarks.shared and not dev.visible,"the list opens")
	check(scene.landmarks.groups.all(func(g): return g.stops.all(func(s): return s[2]=="")),"without the canoes")
	var here: Vector2 = scene.motion.point
	scene.landmarks.choices = {Rect2(0,0,10,10):scene.landmarks.groups[1].stops[2]}
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(5,5)
	scene.landmarks._gui_input(press)
	check(net.sent==[["goto","1:3",""]] and scene.motion.point==here and not scene.landmarks.visible,"a click asks the server for that one by its place in the file (%s)" % [net.sent])
	scene.landmarks.queue_free()
	scene.landmarks = own
	net.teleport = false
	scene.net = null
	net.free()

# A game master's list, on a server with nothing else turned on.
func masters():
	var net := Net.new()
	scene.net = net
	key(KEY_F12,true)
	check(not dev.visible and not List.master(scene),"nobody is one until the server says so")
	net.gm = {"unhurt":false,"unseen":false,"cloak":false,"sky":"","hours":0,"gaol":[]}
	key(KEY_F12,true)
	check(dev.visible and List.heading(scene)=="Game master" and List.foot(scene)==List.MASTERS,"then it is their own list")
	var all := items().map(func(i): return i.id)
	check(all.size()==31 and "body" not in all and "erase" not in all and "lesson" not in all,"%d things, and nothing from development" % all.size())
	check(items().all(func(i): return not i.kept),"nothing of it is kept in a save")
	check(items().filter(func(i): return i.asks).map(func(i): return i.id)==["away","jail","jail_hours","jail_day"],"what is a punishment asks first")
	# Nobody chosen, and then somebody.
	for id in ["go","fetch","send","up","free","away","jail","jail_hours","jail_day","release"]:
		check(dev.find(id).no==List.NOBODY and not dev.use(id),"%s needs somebody" % id)
	net.selected = "Nell"
	check(dev.find("go").no=="Nell is not in the world.","who is here")
	net.selected = "Thorn"
	net.asked.clear()
	for id in ["unhurt","unseen","cloak","hour","sky_storm","choose","go","fetch","up","free","say"]:
		check(dev.use(id),id+" can be done")
	check(net.asked==[["unhurt","on"],["unseen","on"],["cloak",""],["hour",""],["sky","storm"],["pick"],["go","Thorn"],["fetch","Thorn"],["up","Thorn"],["free","Thorn"],["call"]],"and is asked of the server: %s" % [net.asked])
	check(net.sent.is_empty() and not scene.fight.invincible,"which decides")
	net.asked.clear()
	# Somebody, or everybody near, to a place on the list. The list says for whom it is.
	check(dev.find("send_near").no=="Nobody is near you.","nobody near")
	net.near = ["Ash","Thorn","Wren"]
	check("Ash, Thorn and Wren" in dev.find("send_near").does,"who is near: "+dev.find("send_near").does)
	check(List.crowd(["A","B","C","D","E","F","G","H"])=="A, B, C, D, E and 3 others" and List.crowd(["A"])=="A","told in short when they are many")
	for pair in [["send","Thorn"],["send_near","*"]]:
		dev.show()
		check(dev.use(pair[0]) and scene.landmarks.visible and scene.landmarks.whom==pair[1] and net.asked.is_empty(),"%s opens the list of places" % pair[0])
		scene.landmarks.hide()
		scene.landmarks.chosen.emit("The fort",Vector2.ZERO,"","0:3")
		check(net.asked==[["send","0:3 "+pair[1]]] and net.sent.is_empty(),"and the place chosen is where they go: %s" % [net.asked])
		net.asked.clear()
	dev.show()
	check(dev.use("places") and scene.landmarks.whom=="","their own list is for themselves")
	scene.landmarks.hide()
	scene.landmarks.chosen.emit("The fort",Vector2.ZERO,"","0:3")
	check(net.asked.is_empty() and net.sent==[["goto","0:3",""]],"and takes them there")
	net.sent.clear()
	dev.show()
	check(dev.use("away") and dev.asking=="away" and net.asked.is_empty(),"sending somebody away asks first")
	dev.queue_redraw()
	await process_frame
	await process_frame
	check(dev.controls.values().has("yes") and dev.controls.values().has("no"),"with two answers")
	click(dev.controls.find_key("no").get_center())
	check(dev.asking=="" and net.asked.is_empty(),"no is no")
	dev.use("away")
	check(dev.sure() and net.asked==[["away","Thorn"]],"yes is yes")
	# The gaol, for one of three lengths, and out again.
	net.asked.clear()
	check(not dev.use("release"),"nobody to let out")
	for id in ["jail","jail_hours","jail_day"]:
		dev.show()
		check(dev.use(id) and dev.asking==id and dev.sure(),id+" asks, and then")
	check(net.asked==[["jail","30 Thorn"],["jail","120 Thorn"],["jail","1440 Thorn"]],"so long: %s" % [net.asked])
	# Of which kind is chosen first, and the question says it.
	dev.show()
	check(dev.find("bars").on and not dev.find("solitary").on and "behind bars for 2 hours" in dev.find("jail_hours").asks,"behind bars, unless she says otherwise: "+dev.find("jail_hours").asks)
	net.asked.clear()
	check(dev.use("solitary") and net.asked.is_empty() and dev.find("solitary").on and not dev.find("bars").on and "in solitary for 2 hours" in dev.find("jail_hours").asks,"or in solitary: "+dev.find("jail_hours").asks)
	check(dev.use("jail_hours") and dev.sure() and net.asked==[["solitary","120 Thorn"]],"which is what is asked for: %s" % [net.asked])
	check(dev.use("bars") and dev.find("bars").on,"and back")
	net.gm.gaol = ["Thorn"]
	dev.show()
	check(["fetch","send","free"].all(func(id): return dev.find(id).no=="Thorn is in the gaol.") and not dev.find("go").no and not dev.find("jail_day").no,"whoever is in there stays there")
	net.asked.clear()
	check(dev.use("release") and net.asked==[["release","Thorn"]],"until they are let out")
	# Whom the host put there, only the host lets out.
	net.gm.hosts = ["Thorn"]
	check(["jail","jail_hours","jail_day","release"].all(func(id): return dev.find(id).no=="Your host put Thorn in the gaol." and not dev.use(id)),"and not whom the host has put there")
	net.gm.hosts = []
	net.gm.gaol = []
	net.online = false
	dev.toggle() if not dev.visible else null
	check(not List.master(scene) and not dev.use("unhurt"),"nor anything while the connection is lost")
	net.online = true
	# What is switched on is what the server says.
	check(not dev.use("time") and not dev.use("sky") and not dev.use("stand"),"nothing to take back yet")
	net.gm = {"unhurt":true,"cloak":true,"sky":"storm","hours":3}
	for id in ["unhurt","cloak","sky_storm"]:
		check(dev.find(id).on,id+" is lit")
	check(dev.use("time") and dev.use("sky") and dev.use("unhurt") and net.asked.slice(1)==[["time",""],["sky",""],["unhurt","off"]],"and can be taken back")
	net.gm.unseen = true
	check(dev.find("unseen").on and dev.find("unhurt").no and dev.use("unseen") and net.asked.back()==["unseen","off"],"unseen, nothing hurts them anyway")
	net.gm.unseen = false
	scene.fight.player.health = 0
	check(not dev.find("stand").no and dev.find("unhurt").no and dev.find("unseen").no and dev.find("go").no and dev.find("fetch").no and dev.find("send").no and dev.find("send_near").no and not dev.find("up").no,"down, they can get up and raise others")
	scene.fight.player.health = scene.fight.player.vitality
	net.dev = true
	check("body" in items().map(func(i): return i.id),"a development server adds its own")
	dev.hide()
	await fits()
	net.dev = false
	net.gm = {}
	dev._process(.1)
	check(not dev.visible and List.of(scene).is_empty(),"and it is gone when they are one no more")
	scene.net = null
	net.free()
