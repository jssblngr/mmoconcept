extends Node

const World = preload("res://world.gd")
const Prediction = preload("res://prediction.gd")
const Lobby = preload("res://hearth.gd")
var coast
var world
var sessions := {}
var address := "127.0.0.1"
var port := 32732
var who := ""
var online := false
var lobby
var prediction := Prediction.new()
var request := 0
var others := {}
var previous := Vector2.ZERO
var timeout := 0.0
var stop_file := ""

func start(args):
	coast = get_parent()
	for arg in args:
		if arg.begins_with("address="): address = arg.trim_prefix("address=")
		if arg.begins_with("port="): port = int(arg.trim_prefix("port="))
		if arg.begins_with("name="): who = arg.trim_prefix("name=").capitalize()
		if arg.begins_with("stop="): stop_file = arg.trim_prefix("stop=")
	if "server" in args:
		coast.set_physics_process(false)
		coast.set_process_unhandled_input(false)
		world = World.new(coast.motion,"friends" in args)
		var peer := ENetMultiplayerPeer.new()
		peer.set_bind_ip(address)
		multiplayer.server_relay = false
		if peer.create_server(port,100)!=OK:
			printerr("Cannot listen on ",address," ",port)
			get_tree().quit(1)
			return
		multiplayer.peer_disconnected.connect(depart)
		multiplayer.multiplayer_peer = peer
		print("Kettlewick listening ",address," UDP ",port)
		return
	lobby = Lobby.new()
	add_child(lobby)
	lobby.build(self,who,"guest" in args)
	multiplayer.connected_to_server.connect(func(): enter.rpc_id(1,who))
	multiplayer.connection_failed.connect(disconnect_user.bind("Could not reach Kettlewick."))
	multiplayer.server_disconnected.connect(disconnect_user.bind("The server closed."))
	coast.panel.request_change.connect(func(id,remove): send("wear",id,"off" if remove else "on"))
	coast.hud.shared = true
	coast.hud.hide()
	coast.bag_button.hide()
	if "auto" in args:
		connect_user(who)

static func private_address(ip: String) -> bool:
	var parts := ip.split(".")
	if parts.size()!=4:
		return false
	for part in parts:
		var n := part.to_int()
		if n<0 or n>255 or str(n)!=part:
			return false
	var second := parts[1].to_int()
	match parts[0]:
		"10": return true
		"100": return second>=64 and second<=127
		"172": return second>=16 and second<=31
		"192": return second==168
	return ip=="127.0.0.1"

func connect_user(value: String):
	if lobby.host_field:
		address = lobby.host_field.text.strip_edges()
		if not private_address(address):
			lobby.show_login("Enter a private IPv4 address without a port.")
			lobby.host_field.grab_focus()
			return
	who = value.strip_edges().capitalize()
	if not World.valid_name(who):
		lobby.show_login("Use 2–16 letters, A to Z.")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address,port)!=OK:
		lobby.show_login("Check the server address.")
		return
	lobby.waiting()
	timeout = 8
	multiplayer.multiplayer_peer = peer

func disconnect_user(reason: String):
	coast.survey(false)
	timeout = 0
	online = false
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	coast.stop()
	coast.fight.events.clear()
	coast.talk.hide()
	if coast.panel.visible:
		coast.panel.toggle()
	coast.action.hide()
	coast.stone.hide()
	coast.mend.hide()
	coast.hud.hide()
	coast.bag_button.hide()
	for other in others.values():
		other.queue_free()
	others.clear()
	prediction = Prediction.new()
	lobby.show_login(reason)

func depart(peer):
	if sessions.has(peer):
		print("Depart ",sessions[peer])
		world.leave(sessions[peer])
		sessions.erase(peer)

func _exit_tree():
	if world:
		for g in world.people.values():
			world.checkpoint(g)
		print("Kettlewick closed. Saves ",world.writes," total us ",world.write_usec)
	if is_inside_tree():
		multiplayer.multiplayer_peer.close()

func sender():
	if world:
		return world.people.get(sessions.get(multiplayer.get_remote_sender_id(),""))
	return null

@rpc("any_peer","reliable")
func enter(value: String):
	var peer := multiplayer.get_remote_sender_id()
	if not world or sessions.has(peer):
		return
	var reason: String = world.join(value,peer)
	if reason:
		rejected.rpc_id(peer,reason)
		return
	sessions[peer] = value
	print("Arrive ",value," #",peer)
	update_record.rpc_id(peer,world.people[value].book.record(),[],{},"")

@rpc("authority","reliable")
func rejected(reason: String):
	disconnect_user.call_deferred(reason)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func steer(seq: int,heading: Vector2,active: bool):
	var g = sender()
	if g:
		world.steer(g,seq,heading,active)

@rpc("any_peer","reliable")
func command(number: int,verb: String,id: String,key: String):
	var g = sender()
	if not g or number<=g.request:
		return
	if verb=="halt":
		g.request = number
		g.halt()
		return
	if verb=="say":
		g.request = number
		var line := key.strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ")
		if line.is_empty() or line.length()>160 or world.tick-g.speech<36:
			return
		g.speech = world.tick
		for listener in world.people.values():
			if listener.peer and g.fight.motion.point.distance_to(listener.fight.motion.point)<=16:
				hear.rpc_id(listener.peer,sessions[g.peer],line)
		return
	var result = world.action(g,number,verb,id,key)
	if result:
		update_record.rpc_id(g.peer,{},[],result,id)

func send(verb: String,id:="",key:=""):
	if online:
		request += 1
		command.rpc_id(1,request,verb,id,key)

@rpc("authority","reliable")
func hear(name_tag: String,line: String):
	lobby.hear(name_tag,line)

@rpc("authority","reliable")
func update_record(record: Dictionary,events: Array,result: Dictionary,id: String):
	if record:
		record.state = {}
		coast.book.restore_record(record)
		coast.refresh()
	for event in events:
		coast.fight.log_event(event)
	if result and coast.talk.visible and coast.talk.speaker==id:
		coast.apply_answer(result)

func _physics_process(dt):
	if not world:
		if timeout>0:
			timeout -= dt
			if timeout<=0:
				disconnect_user("No response. Try again.")
		return
	world.step()
	if world.tick%15==0 and stop_file and FileAccess.file_exists(stop_file):
		get_tree().quit()
	if world.tick%3!=0:
		return
	var state = world.snapshot()
	for g in world.people.values():
		if g.peer:
			if g.changed or g.fight.events:
				update_record.rpc_id(g.peer,g.book.record() if g.changed else {},g.fight.events,{},"")
			snapshot.rpc_id(g.peer,state)
		g.fight.events.clear()
		g.changed = false

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(frame: Array):
	var f = coast.fight
	if not prediction.accept(f,frame,who):
		return
	var row = frame[1][who]
	timeout = 6
	if not online:
		online = true
		previous = f.motion.point
		coast.hero.rotation.y = -atan2(row[2].x,row[2].y)
		coast.hero.fallen = 1 if row[3]<=0 else 0
		coast.hero.dye(who)
		coast.panel.actor.dye(who)
		coast.age = 0
		coast.hud.show()
		coast.bag_button.show()
		lobby.arrive(who)
		get_window().title = who+"  ·  Kettlewick"
	coast.neighbors.sella_glow = frame[4] if frame.size()>4 else 0.0
	coast.tending = row[13]
	f.care.self_active = row[18]
	if row[3]<=0:
		coast.stop()
	elif coast.hero.fallen>0:
		coast.hero.pose(Vector2.ZERO,0,f.player)
	for b in coast.bundles.duplicate():
		if not frame[3].has(b.serial):
			b.marker.queue_free()
			coast.bundles.erase(b)
	for n in frame[3]:
		if not coast.bundles.any(func(b): return b.serial==n):
			coast.mark_bundle(frame[3][n],[])
			coast.bundles.back().serial = n
	for name_tag in others.keys():
		if not frame[1].has(name_tag):
			others[name_tag].queue_free()
			others.erase(name_tag)
	for name_tag in frame[1]:
		if name_tag==who:
			continue
		var data = frame[1][name_tag]
		if not others.has(name_tag):
			var actor = preload("res://companion.gd").new()
			coast.add_child(actor)
			actor.setup(name_tag,data)
			others[name_tag] = actor
		others[name_tag].receive(data,frame[0])

func play(heading: Vector2,dt: float):
	if not online:
		return
	var f = coast.fight
	prediction.predict(f,heading,coast.following)
	steer.rpc_id(1,prediction.sequence,heading,coast.following)
	f.message_time -= dt
	f.player.cooldown = maxf(0,f.player.cooldown-dt)
	for s in f.actors:
		s.clock += dt
	for other in others.values():
		other.animate(coast,dt)
	var display: Vector2 = f.motion.point+prediction.offset
	var travel := display-previous
	previous = display
	coast.present(travel if travel.length()<.5 else Vector2.ZERO,dt)
