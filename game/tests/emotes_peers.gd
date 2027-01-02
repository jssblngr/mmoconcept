# Emotes in shared play (docs/emotes.md): a real server and two real clients
# (tools/emotes.sh), each with the keys and the words a player has. Mara waves, sits and
# walks off, and Thorn bows back, drops out and returns. Each goes only by what their own
# client is told. Works over tools/netem.py as well.
extends SceneTree

const Emotes = preload("res://emotes.gd")
const BEACH := Vector2(1315,3944)
var coast
var net
var root_path := ""

func _initialize():
	root_path = OS.get_environment("XDG_DATA_HOME")
	if not root_path.begins_with("/tmp/shared.") or not OS.get_user_data_dir().begins_with(root_path+"/"):
		quit(2)
		return
	run.call_deferred()

func mark(label: String):
	FileAccess.open(root_path+"/"+label,FileAccess.WRITE).close()

func seen(label: String) -> bool:
	return FileAccess.file_exists(root_path+"/"+label)

func check(ok: bool,label: String):
	print("Pass " if ok else "FAIL ",label)
	if not ok:
		printerr("FAIL ",label)
		mark("failed")
		quit(1)

func until(test: Callable,label: String):
	for i in 1500:
		if seen("failed"):
			quit(1)
			await process_frame
			return
		if test.call():
			print("Pass ",label)
			return
		await physics_frame
	check(false,label)
	await process_frame

func still(steps: int):
	for i in steps:
		await physics_frame

func said(line: String) -> int:
	return net.lobby.lines.filter(func(one): return line in one).size()

# T held, and a number.
func chord(code: int,shift:=false):
	key(KEY_T)
	key(code,shift)
	key(KEY_T,shift,false)

func key(code: int,shift:=false,down:=true):
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = code
	event.shift_pressed = shift
	coast._unhandled_input(event)

func other(who: String):
	return net.others.get(who)

func run():
	change_scene_to_file("res://coast.tscn")
	await scene_changed
	coast = current_scene
	net = coast.net
	if net.world:
		await serve()
		return
	await until(func(): return net.online,"join")
	mark(net.who)
	await until(func(): return seen("placed") and coast.motion.point.distance_to(BEACH)<8 and net.others.size()==1 and net.others.values()[0].visible,"placed")
	await still(30)
	if net.who=="Mara":
		await mara()
	else:
		await thorn()
	quit()

func mara():
	await until(func(): return seen("thorn ready"),"Thorn is ready")
	coast.fight.player.facing = Vector2.LEFT
	net.slash("/wave thorn")
	check(coast.hero.mood!=null and coast.hero.mood.now==1,"her own shows at once")
	check(said("You wave to Thorn.")==1,"and says so")
	var toward: Vector2 = coast.motion.point.direction_to(other("Thorn").point)
	var turned_away := 0
	for i in 100:
		turned_away += int(coast.fight.player.facing.dot(toward)<.95)
		await physics_frame
	check(turned_away==0,"she turns to them and stays so, whatever is still on its way (%d)" % turned_away)
	await until(func(): return said("Thorn bows to you.")==1,"Thorn bows to her")
	await still(90)
	chord(KEY_6)
	check(coast.hero.mood!=null and coast.hero.mood.stays==Emotes.SIT,"she sits down")
	mark("sat")
	await until(func(): return seen("back"),"Thorn has been away and back")
	check(coast.hero.mood!=null and coast.hero.mood.stays==Emotes.SIT,"and she sits there still")
	net.slash("/me looks out to sea")
	await until(func(): return said("Mara looks out to sea")==1,"in her own words")
	# What no client of ours would send: several at once, and one there isn't.
	for id in ["nod","laugh","cheer","explode","clap"]:
		net.send("emote",id,"")
	await until(func(): return seen("heard one"),"one of them counts")
	await still(70)
	coast.steer(true)
	await still(40)
	coast.stop()
	check(coast.hero.mood==null or coast.hero.mood.stays==0,"she gets up to walk")
	mark("walked")
	await until(func(): return seen("done"),"done")

func thorn():
	mark("thorn ready")
	await until(func(): return said("Mara waves to you.")==1,"Mara waves to them, and they read it once")
	check(other("Mara").mood!=null and other("Mara").mood.now==1,"and see it")
	net.selected = "Mara"
	check(coast.emotes.whom()=="Mara","the twelve are for Mara")
	chord(KEY_1,true)
	check(said("You bow to Mara.")==1 and not coast.emotes.open,"Thorn bows to her")
	await until(func(): return seen("sat") and other("Mara").mood!=null and other("Mara").mood.stays==Emotes.SIT,"Mara sits down")
	check(said("Mara sits down.")==1,"which is read as well")
	await until(func(): return other("Mara").mood.part==1,"and is on the ground")
	# Gone and back: she sits there, and it is no news.
	net.disconnect_user("test")
	await create_timer(1.5).timeout
	net.quick_login("Thorn")
	await until(func(): return net.online and other("Mara")!=null and other("Mara").visible and other("Mara").mood!=null,"back")
	check(other("Mara").mood.stays==Emotes.SIT and other("Mara").mood.part==1,"she sits there, and doesn't sit down again")
	await still(40)
	check(said("Mara sits down.")<=1 and said("Mara waves")<=1,"nobody reads of it twice")
	mark("back")
	await until(func(): return said("Mara looks out to sea")==1,"in her own words")
	var turn: int = other("Mara").felt
	await until(func(): return other("Mara").felt!=turn,"one more")
	await still(60)
	check(other("Mara").felt==turn+1 and said("Mara nods.")==1 and said("Mara laughs.")==0,"and only one, however many are asked for (%d, %d)" % [turn,other("Mara").felt])
	check(other("Mara").mood!=null and other("Mara").mood.stays==Emotes.SIT,"sitting all the while")
	mark("heard one")
	await until(func(): return seen("walked") and (other("Mara").mood==null or other("Mara").mood.stays==0),"she gets up and walks off")
	mark("done")

func serve():
	await until(func(): return seen("Mara") and seen("Thorn"),"two joined")
	var w = net.world
	for s in w.habitat.actors:
		if s.point.distance_to(BEACH)<120:
			s.health = 0
			s.dead_time = -1e6
	for g in w.people.values():
		g.halt()
	w.people.Mara.fight.motion.point = BEACH
	w.people.Thorn.fight.motion.point = BEACH+Vector2(3,1)
	await create_timer(.6).timeout
	mark("placed")
