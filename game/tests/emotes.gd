# How a traveller shows what they feel (emotes.gd, docs/emotes.md): what there is and the
# words for it, what the server lets a client do and tells the rest, how each of them looks
# on every body (gestures.gd), and the keys for it in the game (emote_panel.gd).
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/emotes.gd
# Parts to run side by side: -- rules, -- looks, -- keys.
extends SceneTree

const Emotes = preload("res://emotes.gd")
const Gestures = preload("res://gestures.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")
const Picture = preload("res://picture.gd")
const Album = preload("res://album.gd")
const Painted = preload("res://painted.gd")
const Guise = preload("res://guise.gd")
const Book = preload("res://wardrobe.gd")
const BEACH := Vector2(1315,3944)
var failures := 0
var n := 0
var w: World
var scene

func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or "rules" in args:
		what_there_is()
		asked()
		ended()
		told()
	if args.is_empty() or "looks" in args:
		looks()
		hands()
	if args.is_empty() or "keys" in args:
		await keys()
	print("Emotes failures ",failures)
	quit(1 if failures else 0)

# ------------------------------------------------------------ what there is

func what_there_is():
	check(Emotes.ALL.size()==2*Emotes.ROW,"two rows")
	check(Emotes.ALL[Emotes.SIT-1].id=="sit" and Emotes.ALL[Emotes.DANCE-1].id=="dance" and Emotes.ALL[Emotes.POINT-1].id=="point","the three with a name of their own are where that says")
	var all := []
	for one in Emotes.ALL:
		all.append(one.id)
		all.append_array(one.other)
	for word in all:
		check(all.count(word)==1,"“%s” is one thing only" % word)
		check(not word in ["me","who","share","sense","friend","lucid","emote","emotes"],"and “%s” no other command" % word)
	for i in Emotes.ALL.size():
		var id: String = Emotes.ALL[i].id
		check(Emotes.place(id)==i+1,"%s has its place" % id)
		check(preload("res://vellum.gd").PICTURES.has("emote_"+id),"%s has a picture" % id)
		for other in Emotes.ALL[i].other:
			check(Emotes.place(other)==i+1,"%s is %s" % [other,id])
	check(Emotes.place("")==0 and Emotes.place("explode")==0 and not Emotes.known(0) and not Emotes.known(13) and not Emotes.stays(0),"and there is no other")
	check(Emotes.words(1,"you","")=="You wave." and Emotes.words(1,"you","Thorn")=="You wave to Thorn.","one's own words")
	check(Emotes.words(3,"Mara","")=="Mara shakes their head." and Emotes.words(3,"Mara","you")=="Mara shakes their head at you." and Emotes.words(0,"Mara","")=="","and somebody else's")
	check(Emotes.PATIENCE*60>Emotes.PAUSE,"a client waits longer than the server would have it")

# ------------------------------------------------------------ what a client may ask

func act(g,id: String,key:=""):
	n += 1
	w.action(g,n,"emote",id,key)

func stand(g,at: Vector2):
	g.fight.motion.ensure_at(at)
	g.fight.motion.point = at
	g.fight.motion.storey = 0
	g.fight.motion.velocity = Vector2.ZERO

func rest(ticks:=Emotes.PAUSE+1):
	for i in ticks:
		w.step()

func begin():
	n += 1000
	w = World.new(Motion.new(),"user://emotes%d/" % n)
	w.habitat.only([])
	for who in ["Mara","Thorn","Wren"]:
		w.join(who,w.people.size()+1)
	stand(w.people.Mara,BEACH)
	stand(w.people.Thorn,BEACH+Vector2(4,0))
	stand(w.people.Wren,BEACH+Vector2(0,40))
	rest()

func asked():
	begin()
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var wren = w.people.Wren
	check(mara.mood.told()==[] and w.row_of("Mara")[47]==[] and w.row_seen("Mara")[47]==[],"nobody has shown anything yet")
	mara.fight.player.facing = Vector2.LEFT
	act(mara,"wave",str(thorn.number))
	check(mara.mood.told()==[0,1,1,thorn.number],"she waves to Thorn %s" % [mara.mood.told()])
	check(mara.fight.player.facing.distance_to(Vector2.RIGHT)<.01,"and turns to them (%s)" % mara.fight.player.facing)
	act(mara,"nod")
	check(mara.mood.last==1 and mara.mood.turn==1,"not two at once")
	rest()
	# What no client of ours would say.
	for what in [["hi",""],["explode",""],["",""],["WAVE",""]]:
		act(mara,what[0],what[1])
		check(mara.mood.turn==1,"“%s” is nothing" % what[0])
	for key in ["-1","99999999","Thorn","@","@x","@@4","1.5",str(mara.number),str(wren.number)]:
		mara.fight.player.facing = Vector2.UP
		act(mara,"wave",key)
		check(mara.mood.last==1 and mara.mood.toward==0 and mara.fight.player.facing==Vector2.UP,"“%s” is nobody near" % key)
		rest()
	act(mara,"point","@90")
	check(mara.mood.last==Emotes.POINT and mara.mood.toward==0 and mara.fight.player.facing.distance_to(Vector2(0,1))<.01,"she points where she likes (%s)" % mara.fight.player.facing)
	rest()
	act(mara,"point","@-990")
	check(absf(mara.fight.player.facing.length()-1)<.001,"whatever number that is")
	rest()
	# A friend who is down can be wept for, and can do nothing themselves.
	thorn.fight.player.health = 0
	act(mara,"weep",str(thorn.number))
	check(mara.mood.toward==thorn.number,"she weeps for Thorn")
	rest()
	act(thorn,"wave")
	check(thorn.mood.last==0,"who can't wave back")
	thorn.fight.player.health = 100
	# A game master whom nobody sees is not given away.
	w.hide(thorn)
	act(mara,"bow",str(thorn.number))
	check(mara.mood.last==7 and mara.mood.toward==0,"nobody bows to somebody unseen")
	rest()
	act(thorn,"wave")
	check(thorn.mood.last==0,"nor do they wave")
	# Round after 255, and never back to none.
	mara.mood.turn = 255
	act(mara,"wave")
	check(mara.mood.turn==1,"the count goes round")
	# Nothing of it is kept.
	check(not JSON.stringify(mara.book.as_they_stand()).contains("mood"),"no record says so")

# ------------------------------------------------------------ what ends it

func ended():
	begin()
	var mara = w.people.Mara
	var sit := func():
		rest()
		act(mara,"sit")
		check(mara.mood.stays==Emotes.SIT,"she sits down")
		rest(30)
	sit.call()
	check(mara.mood.stays==Emotes.SIT,"and goes on sitting")
	rest()
	act(mara,"wave")
	check(mara.mood.stays==Emotes.SIT and mara.mood.last==1,"and can wave from there")
	rest()
	var turn: int = mara.mood.turn
	act(mara,"sit")
	check(mara.mood.stays==0 and mara.mood.turn==turn,"asked again she gets up, without a word")
	sit.call()
	w.steer(mara,mara.sequence+1,Vector2.RIGHT,true)
	w.step()
	check(mara.mood.stays==0,"a step, and she is up")
	rest()
	w.steer(mara,mara.sequence+1,Vector2.RIGHT,true)
	rest(20)
	act(mara,"dance")
	check(mara.mood.stays==Emotes.DANCE and not mara.active,"she stops to dance")
	# The last of her steps comes in after that.
	w.steer(mara,mara.sequence+1,Vector2.RIGHT,true)
	w.step()
	check(mara.mood.stays==Emotes.DANCE,"a late step doesn't end it")
	w.steer(mara,mara.sequence+1,Vector2.RIGHT,false)
	rest(40)
	check(mara.mood.stays==Emotes.DANCE,"and she dances on")
	mara.fight.player.flash = .2
	w.step()
	check(mara.mood.stays==0,"a wound ends it")
	mara.fight.player.flash = 0
	sit.call()
	mara.fight.player.cooldown = mara.fight.player.interval
	w.step()
	check(mara.mood.stays==0,"and a blow of her own")
	mara.fight.player.cooldown = 0
	sit.call()
	mara.fight.motion.point += Vector2(1,0)
	w.step()
	check(mara.mood.stays==0,"and somebody who changes places with her")
	sit.call()
	# The line drops, and they are back before anybody has missed them.
	mara.peer = 0
	w.join("Mara",9)
	check(w.people.Mara.mood.stays==0,"and who comes back is on their feet")
	mara = w.people.Mara
	sit.call()
	mara.fight.player.health = 0
	w.step()
	check(mara.mood.stays==0,"and a fall")
	mara.fight.player.health = 100

# ------------------------------------------------------------ what the others are told

func told():
	begin()
	var mara = w.people.Mara
	var thorn = w.people.Thorn
	var album := Album.new()
	var places: Dictionary = w.habitat.roster.places
	var hear := func() -> Array:
		var parts: Array = w.picture(thorn,w.board())
		for b in w.introductions(thorn):
			album.learn(b)
		var frame := []
		for b in parts:
			check(b.size()<=Protocol.DATAGRAM,"it fits")
			frame = album.take(b,places,"Thorn")
		w.step()
		return frame
	var before := Picture.look_of(mara).size()
	check(hear.call()[1].Mara[47]==[],"Thorn is told of nothing")
	act(mara,"sit",str(thorn.number))
	check(Picture.look_of(mara).size()==before+5,"five bytes more")
	var frame: Array = hear.call()
	check(frame[1].Mara[47]==[6,6,1,thorn.number],"and then that she sits down with them %s" % [frame[1].Mara[47]])
	check(album.called(thorn.number,"Thorn")=="Thorn" and album.called(mara.number,"Thorn")=="Mara" and album.called(4321,"Thorn")=="","and knows who is who")
	check(album.number_of("Mara")==mara.number and album.number_of("Nobody")==-1,"both ways")
	# With everything that comes before and after it in the same bytes.
	mara.book.worn.Left = "torch"
	mara.changed = true
	var row: Array = hear.call()[1].Mara
	check(row[47]==[6,6,1,thorn.number] and row[27]=="torch" and absf(row[44]-w.row_seen("Mara")[44])<.02,"with a torch as well (%s)" % [row[44]])
	# The other way it is told, one row by itself (protocol.gd put_row).
	for mood in [[],[6,1,255,65535],[0,12,1,0]]:
		for tool in [0,1,2,3]:
			var one: Array = w.row_seen("Mara")
			one[46] = tool
			one[47] = mood
			one[45] = 5
			var s := StreamPeerBuffer.new()
			Protocol.put_row(s,one,[])
			s.put_u8(77)
			s.seek(0)
			var back: Array = Protocol.get_row(s,{})
			check(back[47]==mood and back[46]==tool and back[45]==5 and s.get_u8()==77,"%s and tool %d come through (%s, %d)" % [mood,tool,back[47],back[46]])
	check(preload("res://tools.gd").ALL.size()<16,"there is room for what they carry")

# ------------------------------------------------------------ how it looks

func actor(body: String):
	var a = preload("res://traveler.gd").new()
	a.set_body(body)
	root.add_child(a)
	return a

# As somebody is who has just come ashore (wardrobe.gd land): a new face, and their own
# plain clothes.
func dressed(a):
	if a.painted in ["cloaked","gamemaster"]:
		return
	a.set_guise(Guise.plain(a.painted))
	a.wear_gear(true)
	var book := Book.new()
	a.dress("","",book.worn.Shirt,book.worn.Pants,"" if book.barred(book.worn.Boots,a.painted) else book.worn.Boots)

func pose(a,still,times:=1,dt:=1/60.0):
	for i in times:
		a.pose(Vector2.ZERO,dt,still,false)

func bone(a,called: String) -> Transform3D:
	return a.skeleton.get_bone_global_pose(a.skeleton.find_bone(called))

# The lowest of all that is mostly of these bones, but for a thread or two.
class Under:
	var parts := []
	func _init(bones: Skeleton3D,which: Array):
		var figure: MeshInstance3D = bones.get_node("Outfit")
		for surface in figure.mesh.get_surface_count():
			var arrays := figure.mesh.surface_get_arrays(surface)
			var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var each: int = arrays[Mesh.ARRAY_BONES].size()/places.size()
			for v in range(0,places.size(),3):
				var mine := 0.0
				var by := []
				for k in each:
					var share: float = arrays[Mesh.ARRAY_WEIGHTS][v*each+k]
					if share<=0:
						continue
					var bind: int = arrays[Mesh.ARRAY_BONES][v*each+k]
					var called: String = figure.skin.get_bind_name(bind)
					if which.any(func(w): return called.begins_with(w)):
						mine += share
					by.append([bones.find_bone(called),figure.skin.get_bind_pose(bind)*places[v],share])
				if mine>.5:
					parts.append(by)
	func low(bones: Skeleton3D) -> float:
		var all := []
		for part in parts:
			var y := 0.0
			for one in part:
				y += (bones.get_bone_global_pose(one[0])*one[1]).y*one[2]
			all.append(y)
		all.sort()
		return all[all.size()/200]

func looks():
	var still = preload("res://player.gd").new()
	for body in Painted.CAST:
		var a = actor(body)
		dressed(a)
		pose(a,still,3)
		var at_rest := []
		for i in a.skeleton.get_bone_count():
			at_rest.append(a.skeleton.get_bone_pose(i))
		var stature: float = a.stature()
		Gestures.clock = 0.0
		# On the ground, and neither in it nor above it.
		var seat := Under.new(a.skeleton,["Hips","Thigh"])
		var boots := Under.new(a.skeleton,["Boot"])
		a.feel(Emotes.SIT,0,true)
		pose(a,still,2)
		var low := seat.low(a.skeleton)
		var toes := boots.low(a.skeleton)
		check(absf(low)<.03 and absf(toes)<.03,"%s sits on the ground (seat %.3f, boots %.3f)" % [body,low,toes])
		check(bone(a,"Head").origin.y<a.skeleton.get_bone_global_rest(a.skeleton.find_bone("Head")).origin.y*.75,"%s has sat down" % body)
		a.feel(0)
		pose(a,still,90)
		check(a.mood==null,"%s is up again" % body)
		# Who weeps has both hands in front of the face, and not in it.
		if a.skeleton.has_node("Face"):
			var nose := nose_of(a)
			check(absf(nose-Gestures.NOSES[body])<.02,"%s: the nose is where it is said to be (%.3f, %.3f)" % [body,nose,Gestures.NOSES[body]])
			a.feel(0,Emotes.place("weep"))
			pose(a,still,90)
			for side in ["L","R"]:
				var wrist := by_head(a,"Hand"+side)
				var fingers := by_head(a,"Middle1"+side)
				check(-wrist.z>nose+.02 and -wrist.z<nose+.10 and -fingers.z>nose-.02,"%s weeps into the %s hand (%s, nose %.3f)" % [body,side,wrist,nose])
				check(fingers.y>wrist.y+.03 and fingers.y>.0 and fingers.y<.16 and absf(fingers.x)<.11,"%s: and it covers the face (%s)" % [body,fingers])
			pose(a,still,150)
		# Each of them from beginning to end: every joint somewhere, no foot in the ground,
		# and a hand where it belongs at the best of it.
		for k in range(1,Emotes.ALL.size()+1):
			var id: String = Emotes.ALL[k-1].id
			if k==Emotes.SIT:
				continue
			a.feel(k if Emotes.stays(k) else 0,0 if Emotes.stays(k) else k)
			var high := 0.0
			var deep := 1.0
			for step in 48:
				Gestures.clock = step*.15
				pose(a,still,1,.075)
				high = maxf(high,maxf(bone(a,"HandR").origin.y,bone(a,"HandL").origin.y))
				deep = minf(deep,minf(bone(a,"BootL").origin.y,bone(a,"BootR").origin.y))
				for i in a.skeleton.get_bone_count():
					if not a.skeleton.get_bone_global_pose(i).is_finite():
						check(false,"%s: %s is nowhere in “%s”" % [body,a.skeleton.get_bone_name(i),id])
						return
			var shoulder: float = a.skeleton.get_bone_global_rest(a.skeleton.find_bone("ArmR")).origin.y
			if id in ["wave","cheer","dance"]:
				check(high>shoulder+.05*stature,"%s: a hand goes up in “%s” (%.2f, shoulder %.2f)" % [body,id,high,shoulder])
			var sole: float = a.skeleton.get_bone_global_rest(a.skeleton.find_bone("BootL")).origin.y
			check(deep>sole-.05*stature,"%s keeps its feet out of the ground in “%s” (%.3f, at rest %.3f)" % [body,id,deep,sole])
			if Emotes.stays(k):
				a.feel(0)
				pose(a,still,60)
			check(a.mood==null,"%s is through with “%s”" % [body,id])
		# And nothing of it is left: breath and balance apart, they stand as they did.
		a.time = 0
		pose(a,still,1,0.0)
		var first: Array = at_rest
		for i in a.skeleton.get_bone_count():
			check(a.skeleton.get_bone_pose_position(i).distance_to(first[i].origin)<.03,"%s: %s is back where it was" % [body,a.skeleton.get_bone_name(i)])
		a.free()
	Gestures.clock = -1.0

# Where a joint is as the head has it: up, and ahead of it where z is less.
func by_head(a,joint: String) -> Vector3:
	var head: Transform3D = bone(a,"Head")
	var rest: Basis = a.skeleton.get_bone_global_rest(a.skeleton.find_bone("Head")).basis.orthonormalized()
	return rest*(head.basis.orthonormalized().inverse()*(bone(a,joint).origin-head.origin))

func nose_of(a) -> float:
	var s: Skeleton3D = a.skeleton
	var face: MeshInstance3D = s.get_node("Face")
	var head := range(face.skin.get_bind_count()).filter(func(i): return face.skin.get_bind_name(i)=="Head")
	var arrays := face.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: int = arrays[Mesh.ARRAY_BONES].size()/at.size()
	var rest := s.get_bone_global_rest(s.find_bone("Head")).basis
	var out := 0.0
	for i in at.size():
		var held := 0.0
		for j in n:
			if arrays[Mesh.ARRAY_BONES][i*n+j] in head:
				held += arrays[Mesh.ARRAY_WEIGHTS][i*n+j]
		if held>.9:
			out = maxf(out,-(rest*(face.skin.get_bind_pose(head[0])*at[i])).z)
	return out*s.get_bone_pose_scale(s.find_bone("Head")).x

func hands():
	var still = preload("res://player.gd").new()
	var a = actor("human_f")
	a.held.Sword = 1.0
	a.held.Moonstone = 1.0
	a.carry(1.0,"Sword")
	a.carry(1.0,"Moonstone")
	a.feel(0,11)          # Clap
	pose(a,still,30)
	check(a.laid_by=={"Sword":1.0,"Moonstone":1.0} and a.grips("R")==0 and a.held.Sword>0,"both hands are free to clap %s" % a.laid_by)
	pose(a,still,150)
	check(a.mood==null and a.laid_by=={"Sword":0.0,"Moonstone":0.0},"and take up again what they had")
	a.feel(0,1)           # Wave
	pose(a,still,30)
	check(a.laid_by.Sword==1 and a.laid_by.Moonstone==0,"a wave is for one of them")
	pose(a,still,120)
	a.feel(0,5)           # Cheer
	pose(a,still,30)
	check(a.laid_by=={"Sword":0.0,"Moonstone":0.0},"and who cheers does it with the sword in hand")
	# A blow in the middle of it.
	still.cooldown = still.interval
	pose(a,still,20)
	check(a.mood==null,"which then falls")
	still.cooldown = 0
	a.feel(Emotes.DANCE)
	pose(a,still,60)
	still.flash = .2
	pose(a,still,1)
	check(a.mood.stays==0,"nobody dances on with a wound")
	still.flash = 0
	pose(a,still,60)
	# A torch is for others to see by. It stays, in whichever hand.
	a.show_torch("Right",1.0)
	pose(a,still,60)
	a.feel(0,1)
	pose(a,still,40)
	check(bone(a,"HandL").origin.y>a.skeleton.get_bone_global_rest(a.skeleton.find_bone("ArmL")).origin.y+.1 and a.laid_by.Sword==0,"with a torch in the right hand they wave with the left")
	pose(a,still,120)
	# On the move: a hand can wave, but nobody bows or sits at a run.
	a.feel(0,1)
	for i in 30:
		a.pose(Vector2(0,.08),1/60.0,still,false)
	check(a.mood and a.mood.now==1,"they wave at a run")
	a.feel(Emotes.SIT,7)
	for i in 60:
		a.pose(Vector2(0,.08),1/60.0,still,false)
	check(a.mood==null or a.mood.stays==0 and a.mood.now==0 and a.mood.part==0,"and neither sit nor bow")
	a.free()

# ------------------------------------------------------------ the keys

func key(code: int,shift:=false,down:=true):
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = code
	event.shift_pressed = shift
	scene._unhandled_input(event)

# Pressed, and let go of.
func tap(code: int):
	key(code)
	key(code,false,false)

# T held, and a number.
func chord(code: int,shift:=false):
	key(KEY_T)
	key(code,shift)
	key(KEY_T,shift,false)

func settle():
	scene.feelings.next = 0.0
	scene.refresh()
	for i in 3:
		await process_frame

func click(panel,at: Vector2):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	panel._gui_input(event)

func keys():
	scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.fight.roster.list.clear()
	await settle()
	var panel = scene.emotes
	check(not panel.open and not panel.visible and scene.bar.visible,"there is the bar, and no panel")
	tap(KEY_T)
	await settle()
	check(panel.open and panel.visible and scene.bar.visible,"T opens the panel, and the bar stays")
	# The numbers go on being the bar's.
	var before: Array = [scene.hero.mood,scene.book.sheathed]
	key(KEY_1)
	check(scene.hero.mood==null and scene.book.sheathed!=before[1],"1 is the sword, as ever")
	key(KEY_1)
	await settle()
	click(panel,panel.spot(3).get_center())
	check(scene.hero.mood.now==3 and panel.open,"a click shakes her head, and the panel stays")
	click(panel,panel.spot(1).get_center())
	check(scene.hero.mood.now==3,"not two at once")
	await settle()
	click(panel,panel.spot(Emotes.DANCE).get_center())
	check(scene.hero.mood.stays==Emotes.DANCE and panel.doing()==Emotes.DANCE,"she dances, which is marked")
	await settle()
	for i in 20:
		scene.present(Vector2.ZERO,1./60)
	click(panel,panel.spot(Emotes.DANCE).get_center())
	check(scene.hero.mood.stays==0,"and the same again ends it")
	# It goes with T, its cross, the button and Esc, and with nothing else.
	tap(KEY_T)
	check(not panel.open and not panel.visible,"T closes it")
	scene.hud.tidings.buttons.emotes.pressed.emit()
	check(panel.open and "▾" in scene.hud.tidings.buttons.emotes.text,"the button beside the log opens it")
	click(panel,panel.cross().get_center())
	check(not panel.open and "▴" in scene.hud.tidings.buttons.emotes.text,"its cross closes it")
	tap(KEY_T)
	key(KEY_ESCAPE)
	check(not panel.open and not scene.system.visible,"and so does Esc")
	tap(KEY_T)
	var steering := InputEventMouseButton.new()
	steering.button_index = MOUSE_BUTTON_LEFT
	steering.pressed = true
	steering.position = Vector2(700,300)
	scene._unhandled_input(steering)
	check(panel.open and scene.following,"it stays when she sets off")
	scene.fight.player.flash = .2
	await settle()
	check(panel.visible,"and through a blow")
	scene.fight.player.flash = 0
	# At a run it can be clicked, and the pointer on it steers nowhere.
	await settle()
	check(scene.over_window(panel.get_global_rect().get_center()),"the pointer on it holds the course")
	click(panel,panel.spot(1).get_center())
	check(scene.hero.mood and scene.hero.mood.now==1 and scene.following,"she waves as she runs")
	scene.stop()
	for page in ["satchel","abilities"]:
		scene.open_page(page)
		await settle()
		check(panel.visible and not panel.get_global_rect().intersects(scene.windows.of(page).get_global_rect()),"beside the %s" % page)
	scene.windows.close()
	tap(KEY_T)
	await settle()
	# In a hurry: T held, and a number.
	key(KEY_T)
	await settle()
	check(panel.visible and panel.held,"with T held it is there to be read")
	var sheathed: bool = scene.book.sheathed
	key(KEY_2)
	check(scene.hero.mood.now==2 and scene.book.sheathed==sheathed,"T and 2 nods, and the bar knows nothing of it")
	key(KEY_T,false,false)
	check(not panel.open,"and it is gone when T is up")
	await settle()
	chord(KEY_6,true)
	check(scene.hero.mood.stays==Emotes.DANCE and not panel.open,"with Shift she dances")
	scene.hero.feel(0)
	tap(KEY_T)
	await settle()
	chord(KEY_4)
	check(scene.hero.mood.now==4 and panel.open,"an open one stays open")
	key(KEY_T)
	panel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not panel.held,"who goes to another window has let go of it")
	panel.put(true)
	await settle()
	# Each has its place, its key and room for its name, six in a row and three.
	for many in [Emotes.ROW,panel.LEAST]:
		panel.across = many
		panel.fit()
		var taken := []
		for k in range(1,Emotes.ALL.size()+1):
			var spot: Rect2 = panel.spot(k)
			check(panel.at(spot.get_center())==k and Rect2(Vector2.ZERO,panel.size).encloses(spot),"%s is where it is drawn" % Emotes.ALL[k-1].id)
			check(not taken.any(func(other): return other.intersects(spot)),"and nothing else is")
			taken.append(spot)
			check(panel._get_tooltip(spot.get_center()).contains(panel.called(k)),"and says its key")
			check(panel.measure(Emotes.ALL[k-1].title,11)<=panel.WIDE-4,"with its name in it")
			if k>Emotes.ROW:
				check(is_equal_approx(spot.position.y,panel.spot(k-Emotes.ROW).end.y+panel.GAP) and spot.position.x==panel.spot(k-Emotes.ROW).position.x,"below its other half")
		check(panel.at(Vector2(panel.EDGE+panel.WIDE+2,panel.HEAD+5))==-1,"and nothing in between")
	panel.across = Emotes.ROW
	panel.fit()
	# Clear of the gauges, the log at its longest, and the bar.
	for i in 30:
		scene.hud.tidings.tell("log","Line %d" % i,0)
	scene.hud.tidings.turn("log")
	await settle()
	var rect: Rect2 = panel.get_global_rect()
	var low = scene.hud.tidings
	for other in [low.past,low.tabs,scene.bar,scene.dock]:
		check(other.is_visible_in_tree() and not rect.intersects(other.get_global_rect()),"clear of what stands round it (%s, %s)" % [rect,other.get_global_rect()])
	check(low.past.get_global_rect().position.y>=240 and low.past.get_global_rect().end.y<=rect.position.y and low.over(rect),"the log goes on above it, short of the gauges")
	check(panel.size==panel.custom_minimum_size and rect.end.x<=low.LEFT+low.WIDE,"as broad as it is drawn")
	scene.hud.tidings.turn("log")
	# The line that says how to steer gives way to it.
	var aged: float = scene.age
	scene.age = 1.0
	for open in [false,true]:
		panel.put(open)
		scene.hud.tidings.quiet()
		await settle()
		scene.present(Vector2.ZERO,1./60)
		await process_frame
		scene.present(Vector2.ZERO,1./60)
		check(scene.hint.visible!=open,"how to steer is %s" % ("away" if open else "there"))
	scene.age = aged
	# Who points does it where the pointer is. Who is at work, or down, does nothing.
	scene.fight.player.facing = Vector2.ZERO
	scene.feelings.show(Emotes.POINT)
	check(absf(scene.fight.player.facing.length()-1)<.01,"she turns to point")
	await settle()
	scene.stage.at_it = true
	var events: int = scene.fight.events.size()
	check(not scene.feelings.show(1) and scene.fight.events.size()==events+1,"not with the hands at work, and it says so")
	scene.stage.at_it = false
	scene.fight.player.health = 0
	check(not scene.feelings.show(1),"nobody waves who is down")
	scene.fight.player.health = 100
