extends Node

# Client session: gate, encrypted connection, character choice, prediction,
# remote travelers, chat, sharing and reconnection. The authority lives in
# server/host.gd. Names kept from 0.35 (world, prediction, others, lobby,
# send, play, snapshot, hear, update_record) are used by the test fixtures.

const World = preload("res://world.gd")
const Prediction = preload("res://prediction.gd")
const Lobby = preload("res://hearth.gd")
const Gate = preload("res://client/gate.gd")
const Roster = preload("res://client/roster.gd")
const Profile = preload("res://client/profile.gd")
const Updates = preload("res://client/updates.gd")
const Protocol = preload("res://protocol.gd")
const Album = preload("res://album.gd")
const Furrows = preload("res://furrows.gd")
const Cave = preload("res://world/pieces/cave.gd")
const Passing = preload("res://passing.gd")
const DEV_PASSWORD := "kettlewick-dev"
# Close reasons that should not trigger an automatic reconnect.
const FINAL := ["elsewhere","idle","kicked","disabled","logout","flood","protocol"]
const PATIENCE := 180.0      # seconds to go on knocking: a server that starts again needs a while

var coast
var world
var lobby
var gate
var roster
var profile
var updates
var who := ""
var online := false
var prediction := Prediction.new()
var album := Album.new()     # all this client has been told of whoever is about
var request := 0
var others := {}
var previous := Vector2.ZERO
var timeout := 0.0
var phase := "gate"   # gate, resolving, connecting, select, world, lost
var pending := {}
var token := ""
var target := {}
var override := {}
var welcome := {}
var character := ""
var closed := []
var quick := ""
var quick_step := ""
var selected := ""
var shares := {"names":[],"out":[],"in":[],"friends":[]}
var fallow := []             # which friends lie fallow (fallow.gd)
var gm := {}                 # what a game master has switched on, or nothing for anybody else
var solitary := false        # which kind of cell their list sends somebody to
var picking := false         # the Travelers page is open to choose somebody for them
var characters := {}
var resolving := -1
var resolve_left := 0.0
var lost_until := 0.0
var retry_in := 0.0
var probing := false
var auto_enter := ""
var sailing := {}      # a passage under way: what the server was last told
var told := 0.0        # and how long ago
var dev: bool:         # a development server, whose development panel has something on it (dev_list.gd)
	get: return welcome.get("dev",false)==true
var teleport: bool:    # whether this server lets everybody go anywhere at once (likewise)
	get: return welcome.get("teleport",false)==true

func start(args):
	coast = get_parent()
	profile = Profile.new()
	for arg in args:
		if arg.begins_with("address="): override.address = arg.trim_prefix("address=")
		if arg.begins_with("port="): override.port = int(arg.trim_prefix("port="))
		if arg.begins_with("quick="): quick = arg.trim_prefix("quick=").capitalize()
		if arg.begins_with("name=") and not quick: quick = arg.trim_prefix("name=").capitalize()
	lobby = Lobby.new()
	add_child(lobby)
	lobby.build(self)
	updates = Updates.new()
	updates.name = "Updates"
	add_child(updates)
	gate = Gate.new()
	add_child(gate)
	gate.build(self)
	roster = Roster.new()
	roster.build(self)
	coast.windows.social.guest = roster
	coast.windows.social.add_child(roster)
	coast.dock.fit()
	refresh_server()
	var mp: SceneMultiplayer = multiplayer
	mp.auth_callback = on_auth
	mp.auth_timeout = 40
	mp.peer_authenticating.connect(greet)
	mp.connected_to_server.connect(on_connected)
	mp.connection_failed.connect(on_failed)
	mp.server_disconnected.connect(on_lost)
	mp.peer_packet.connect(on_packet)
	coast.panel.request_change.connect(func(id,remove): send("wear",id,"off" if remove else "on"))
	coast.hud.hide()
	coast.dock.hide()
	if quick and target:
		quick_login(quick)
	elif target:
		gate.show_login()
	else:
		gate.show_server("Enter the server address your host gave you.")
	if Updates.can():
		updates.arrived()
	if asks() and not quick:
		look()

# Nothing is fetched on a phone. What it runs comes through Apple, and only through Apple
# (docs/ios.md). But it can say so before anybody has typed a password.
func asks() -> bool:
	return Updates.can() or coast.Touch.here()

# Ask the server which version it runs before anybody has typed a password (0.115).
# What goes wrong here is not worth a word: signing in will tell.
func look():
	if asks() and target and phase=="gate" and not pending:
		begin({"op":"look"},true)

func looking() -> bool:
	return pending.get("op")=="look"

func looked():
	close_peer()
	timeout = 0
	pending = {}
	phase = "gate"

# A method, not a lambda: a lambda that captured the SceneMultiplayer would
# keep it alive through its own signal and leak at exit.
func greet(_id: int):
	multiplayer.send_auth(1,Protocol.auth_bytes({"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version(),"map":Protocol.map_digest(),"lists":Protocol.lists(),"sent":sent}))

func refresh_server():
	target = profile.server()
	if override:
		target = {"name":"","address":override.get("address",target.get("address","127.0.0.1")),"port":override.get("port",target.get("port",Protocol.DEFAULT_PORT))}
	if target:
		var label: String = target.get("name","")
		gate.server_line = (label+"  ·  " if label else "")+target.address+("" if target.port==Protocol.DEFAULT_PORT else ":"+str(target.port))

func server_name() -> String:
	var called: String = welcome.get("name",target.get("name",""))
	return called if called else "Kettlewick"     # An address typed in has no name yet.

# ---------------------------------------------------------------- connect

var dial_ip := ""
var dial_attempts := 0
# A server for many has several doors, and shows whoever comes to its first to the
# one with the most room (Protocol MOST_DOORS). sent: we have been shown, and stay.
var door := 0
var sent := false

func begin(message: Dictionary,silent:=false):
	pending = message
	dial_attempts = 0
	door = 0
	sent = false
	if not target:
		return gate.show_server("Enter the server address first.")
	close_peer()
	if not silent:
		gate.show_busy("Knocking at the gate of %s…" % target.address)
	phase = "resolving" if phase!="lost" else "lost"
	if target.address.is_valid_ip_address():
		dial(target.address)
	else:
		resolving = IP.resolve_hostname_queue_item(target.address)
		resolve_left = 8

func dial(ip: String):
	dial_ip = ip
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip,door if door else target.port)!=OK:
		return fail("This computer could not open a network connection.")
	var pem: String = profile.pinned(target.address,target.port)
	var options := TLSOptions.client_unsafe()
	if pem and not probing:
		var cert := X509Certificate.new()
		if cert.load_from_string(pem)==OK:
			options = TLSOptions.client(cert,Protocol.CERT_NAME)
	peer.host.dtls_client_setup(Protocol.CERT_NAME,options)
	multiplayer.multiplayer_peer = peer
	if phase!="lost":
		phase = "connecting"
	timeout = 5 if door else 10

func cancel():
	close_peer()
	phase = "gate"
	pending = {}
	gate.show_login()

func close_peer():
	if resolving>=0:
		IP.erase_resolve_item(resolving)
		resolving = -1
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func on_auth(_id: int,data: PackedByteArray):
	var parser := JSON.new()
	if data.size()>8192 or parser.parse(data.get_string_from_utf8())!=OK or not parser.data is Dictionary:
		return fail("The server sent an unexpected reply.")
	var msg: Dictionary = parser.data
	match msg.get("op",""):
		"welcome":
			if msg.get("door") is float and not sent and not probing and not looking():
				close_peer()
				door = clampi(int(msg.door),1024,65535)
				sent = true
				return dial(dial_ip)
			welcome = msg
			gate.registration = str(msg.get("registration","invite"))
			var pem := Protocol.clean_pem(str(msg.get("certificate","")))
			if probing:
				probing = false
				var known: String = profile.pinned(target.address,target.port)
				close_peer()
				if known and pem!=known:
					return fail("This server’s identity has changed since your last visit. If your host moved or rebuilt it, ask them for a new download, or choose Forget saved identity under Server.",true)
				return fail("The server answered but refused a secure connection. Try again in a moment.",true)
			if not profile.pinned(target.address,target.port) and pem.begins_with("-----BEGIN CERTIFICATE"):
				profile.pin(target.address,target.port,pem)
			if looking():
				looked()
				# They could play as they are. But what has been put right since is small.
				var theirs := str(msg.get("version",""))
				if Updates.can() and Updates.Start.proper(theirs) and Updates.compare(theirs,Protocol.version())>0:
					updates.meet(theirs,false)
				return
			if pending:
				multiplayer.send_auth(1,Protocol.auth_bytes(pending))
		"accepted":
			token = str(msg.get("token",""))
			if pending.get("op")!="resume":
				pending = {}
			multiplayer.complete_auth(1)
		"denied":
			denied(str(msg.get("code","")),str(msg.get("text","The server refused.")))
			var theirs := str(msg.get("version",""))
			if msg.get("code")=="version" and theirs and asks():
				updates.meet(theirs)

func denied(code: String,text: String):
	if looking():
		return looked()
	var op: String = pending.get("op","")
	close_peer()
	if quick and code=="credentials" and quick_step=="login":
		quick_step = "register"
		return begin({"op":"register","account":quick.to_lower(),"password":DEV_PASSWORD,"invite":""},true)
	if op=="resume" or phase=="lost":
		token = ""
		return fail(text if code!="expired" else "Your session ended. Please sign in again.",true)
	phase = "gate"
	match op:
		"register": gate.show_register(text,true)
		"recover": gate.show_recover(text,true)
		_: gate.show_login(text,true)

func on_connected():
	timeout = 0
	if phase=="lost":
		lobby.status("")
	phase = "select"
	retry_in = 0

func on_failed():
	if looking():
		return looked()
	if phase=="lost" and door:
		door = 0
		return dial(dial_ip)
	if phase=="lost":
		# Not everybody at the same moment.
		retry_in = randf_range(1.5,3.5)
		return
	# A lost or reordered handshake packet fails the secure connection on
	# poor links. Retry quietly before blaming the server.
	dial_attempts += 1
	# Perhaps the host has not opened that port. Then there is room at the first.
	if door and dial_attempts>=2:
		door = 0
		dial_attempts = 0
	if dial_attempts<3 and not probing:
		get_tree().create_timer(.4*dial_attempts).timeout.connect(redial)
		return
	if profile.pinned(target.address,target.port) and not probing:
		probing = true
		return dial(dial_ip)
	probing = false
	fail("%s isn’t answering at %s. The server may be offline, or the address may have changed. Check with your host." % [server_name(),target.address],true)

func redial():
	if phase=="connecting" and pending and dial_ip:
		dial(dial_ip)

func on_lost():
	var code: String = closed[0] if closed else ""
	var text: String = closed[1] if closed else ""
	closed = []
	if code in FINAL or not token or phase not in ["world","select","voyage"]:
		token = token if code not in ["logout","elsewhere","disabled"] else ""
		return fail(text if text else "The connection to %s closed." % server_name(),code not in ["logout"])
	lose()
	if code=="shutdown":
		lobby.status(text+"\nIf it opens again soon, you come straight back in. "+("" if coast.touch else "Esc to stop waiting."))

# Keep the world on screen and retry with the session token.
func lose():
	close_peer()
	if phase in ["world","voyage"]:
		auto_enter = character
	phase = "lost"
	online = false
	coast.stop()
	lost_until = Time.get_ticks_msec()/1000.0+PATIENCE
	retry_in = randf_range(.3,1.5)
	lobby.status("Connection lost. Reconnecting…"+("" if coast.touch else "   Esc to stop."))

# Tired of waiting for a server that may not come back.
func give_up():
	if phase=="lost":
		token = ""
		fail("You can sign in again when %s is back." % server_name(),false)

func fail(text: String,warn:=true):
	if looking():
		return looked()
	var was := phase
	teardown()
	phase = "gate"
	pending = {}
	lobby.status("")
	gate.show_login(text,warn)
	# Perhaps it came back with a newer version. It says so and hangs up two seconds
	# later, and on a slow computer both can arrive at once. Then only this finds out.
	if was=="lost":
		look.call_deferred()

# ---------------------------------------------------------------- session

func linked() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.multiplayer_peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED and 1 in multiplayer.get_peers()

func send_json(message: Array):
	if linked() and phase in ["select","world"]:
		transmit(message)

func transmit(message: Array):
	if linked():
		multiplayer.send_bytes(Protocol.json_bytes(message),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,Protocol.CH_RELIABLE)

func send(verb: String,id:="",key:=""):
	if online:
		request += 1
		send_json(["act",request,verb,id,key])

# A new traveller's passage (voyage/voyage.gd) runs here, not on the server.
func tell_passage(trip: Dictionary):
	if linked() and phase=="voyage":
		sailing = trip
		told = 0.0
		transmit(["passage",trip.stage,trip.sex,trip.people,trip.rats,coast.Wardrobe.Guise.spell(trip.guise)])

func land(body: String,guise: Array):
	if phase=="voyage" and linked():
		transmit(["land",body,coast.Wardrobe.Guise.spell(guise)])
	elif coast.voyage:
		coast.voyage.stay()

func enter_character(name_tag: String):
	if name_tag:
		gate.show_busy("Stepping into the world as %s…" % name_tag)
		send_json(["enter",name_tag])

func create_character(name_tag: String):
	gate.show_busy("Writing %s into the ledger…" % name_tag)
	send_json(["create",name_tag])

func sign_out():
	send_json(["logout"])
	token = ""
	close_peer()
	phase = "gate"
	gate.show_login("Signed out.")

func return_to_select():
	if phase=="voyage":
		# Coming back to the gate signs in afresh; the bookmark is kept.
		transmit(["leave"])
		teardown_world()
		phase = "select"
		gate.show_busy("Returning to your travelers…")
		return
	if phase!="world":
		return
	send_json(["leave"])
	teardown_world()
	phase = "select"
	gate.show_busy("Returning to your travelers…")

func on_packet(_id: int,bytes: PackedByteArray):
	if bytes.is_empty():
		return
	if bytes[0]==Protocol.S_SNAPSHOT:
		if phase=="world":
			var frame := Protocol.decode_snapshot(bytes,coast.fight.roster.places)
			if frame:
				snapshot(frame)
		return
	if bytes[0]==Protocol.S_PICTURE:
		if phase=="world":
			var frame := album.take(bytes,coast.fight.roster.places,who)
			if frame:
				snapshot(frame)
		return
	if bytes[0]==Protocol.S_LOOKS:
		album.learn(bytes)
		return
	if bytes[0]==Protocol.S_WORK:
		if phase=="world" and online:
			var works := Protocol.decode_work(bytes,coast.stage.spots)
			if works:
				prediction.learn(works)
				coast.stage.receive(works)
		return
	if bytes[0]==Protocol.S_WEATHER:
		Protocol.read_weather(bytes,coast.weather)
		return
	if bytes[0]==Protocol.S_TRAILS:
		coast.weather.trails.take(bytes.slice(1))
		return
	if bytes[0]==Protocol.S_FURROWS:
		coast.furrowed = Furrows.unpack(bytes.slice(1))
		return
	if bytes[0]==Protocol.S_SKY:
		coast.weather.new_stars.take(bytes.slice(1))
		return
	var data = Protocol.read_message(bytes)
	match bytes[0]:
		Protocol.S_CHARACTERS:
			characters = data
			if phase=="world":
				return
			var names: Array = data.characters.map(func(c): return c.name)
			if quick:
				if quick in names:
					enter_character(quick)
				elif quick_step!="create":
					quick_step = "create"
					create_character(quick)
				else:
					gate.show_characters(data,"Could not create "+quick,true)
				return
			if auto_enter and auto_enter in names:
				enter_character(auto_enter)
				auto_enter = ""
				return
			gate.show_characters(data)
		Protocol.S_VOYAGE:
			if phase=="world":
				# Out of the world for one more crossing (services.gd cross).
				teardown_world()
				who = ""
			character = data.name
			phase = "voyage"
			timeout = 0
			sailing = data.voyage
			if data.has("hour") and data.has("moon"):
				coast.clock.follow(float(data.hour),float(data.moon))
			else:
				# A server from before it said. Its clock is this one's, as a rule.
				coast.clock.running = true
			told = 0.0
			gate.hide_gate()
			lobby.status("")
			if quick and not "aboard" in OS.get_cmdline_user_args() and coast.Wardrobe.passage(sailing).get("stage",0)<coast.Wardrobe.STAGES.size()-1:
				# The development shortcut has no time for breakfast. Whoever is in port
				# already sails again (wardrobe.gd sail_again) and is there to choose.
				land(coast.Wardrobe.PERSON,coast.Wardrobe.Guise.PLAIN)
			elif coast.voyage:
				# Back after a lost connection, further on than the server knew.
				tell_passage(coast.voyage.trip)
			else:
				get_window().title = character+"  ·  "+server_name()
				coast.sail(coast.Wardrobe.passage(sailing))
		Protocol.S_ENTERED:
			coast.disembark()
			coast.weather.trails.clear()
			coast.orders.hear([])
			who = data.name
			character = who
			phase = "world"
			request = 0
			prediction = Prediction.new()
			album = Album.new()
			timeout = 10
			gate.hide_gate()
			coast.talk.asking = data.get("asking",false)
			if data.get("motd",""):
				lobby.note(data.motd)
		Protocol.S_RECORD:
			update_record(data[0],data[1],data[2],data[3])
		Protocol.S_HEAR:
			hear(data[0],data[1],data.size()>2 and data[2]=="me")
		Protocol.S_MURMUR:
			if online and coast.murmurs:
				coast.murmurs.say(data[0],data[1])
		Protocol.S_CLOSE:
			closed = data
		Protocol.S_ORDERS:
			coast.orders.hear(data)
		Protocol.S_GM:
			gm = data
			coast.fight.invincible = gm.get("unhurt")==true      # which the health bar shows
			coast.fight.unseen = gm.get("unseen")==true          # and that, and prediction.gd goes by it
			coast.hero.seem(coast.fight.unseen)
		Protocol.S_FALLOW:
			fallow = data[0]
			Cave.asleep = Cave.LOCALS+data[1]
			roster.refresh()
		Protocol.S_ROSTER, Protocol.S_CAME, Protocol.S_SHARES:
			if bytes[0]==Protocol.S_ROSTER:
				shares = data
			elif bytes[0]==Protocol.S_SHARES:
				shares.out = data[0]
				shares.in = data[1]
			else:
				for one in data[0]:
					if one not in shares.names:
						shares.names.append(one)
				for one in data[1]:
					shares.names.erase(one)
				shares.names.sort()
			if selected and selected not in shares.names and selected not in shares.get("friends",[]):
				select("")
			roster.refresh()
			coast.dock.queue_redraw()
		Protocol.S_NOTICE:
			var kind: String = data[0]
			if kind in ["create","enter"]:
				coast.disembark()
				phase = "select"
				gate.show_characters(characters,data[1],true)
			elif kind=="host":
				lobby.note("Host · "+data[1],20)
			elif kind=="gm":
				lobby.note("%s, game master · %s" % [data[2],data[1]],20)
			elif kind=="alert":
				# The log shows it now. Both keep it.
				lobby.note(data[1],0)
				coast.fight.log_event(data[1])
			else:
				lobby.note(data[1])

func teardown_world():
	coast.disembark()
	coast.survey(false)
	online = false
	coast.stop()
	coast.fight.events.clear()
	coast.talk.hide()
	coast.windows.clear()
	coast.system.hide()
	coast.dev.hide()
	coast.reader.forget()
	if coast.landmarks:
		coast.landmarks.hide()
	coast.action.hide()
	coast.bar.hide()
	coast.orders.hear([])
	coast.hud.hide()
	coast.dock.hide()
	coast.panel.who = ""
	for other in others.values():
		other.queue_free()
	others.clear()
	if coast.passing:
		coast.passing.clear()
	unmade.clear()
	selected = ""
	gm = {}
	picking = false
	coast.fight.invincible = false
	coast.fight.unseen = false
	coast.hero.seem(false)
	if coast.murmurs:
		coast.murmurs.clear()
	coast.stage.clear()
	if coast.drift:
		coast.drift.clear()
	coast.motion.made = {}
	lobby.leave()
	prediction = Prediction.new()

func teardown():
	close_peer()
	timeout = 0
	teardown_world()

# Development shortcut: sign in, or register and create, with the shared
# development password. Only a dev server accepts registration without a code.
func quick_login(name_tag: String):
	quick = name_tag.capitalize()
	quick_step = "login"
	begin({"op":"login","account":quick.to_lower(),"password":DEV_PASSWORD})

# Development and compatibility shortcut: F6 used to reopen the gate.
func disconnect_user(reason: String):
	token = ""
	fail(reason,false)

# ---------------------------------------------------------------- social

func select(name_tag: String):
	selected = name_tag
	for tag in others:
		others[tag].set_selected(tag.get_slice("~",0)==selected)
	roster.refresh()
	if picking and selected:
		picking = false
		if not coast.dev.visible:
			coast.dev.toggle()

# ---------------------------------------------------------------- a game master

# One of the things on their list (dev_list.gd gm). The server decides (server/gm.gd).
func master(verb: String,what:=""):
	if online:
		send_json(["gm",verb,what])

# Who a game master sends off when they send everybody near them (server/gm.gd near).
func near_me() -> Array:
	var m = coast.motion
	var out := []
	for tag in about:
		if tag!=who and not "~" in tag and about[tag][26]==m.storey and about[tag][0].distance_to(m.point)<=Protocol.NEAR:
			out.append(tag)
	out.sort()
	return out

# Whom it is for: chosen on the Travelers page, which then gives way to the list again.
func pick():
	if not coast.windows.showing("travelers"):
		coast.open_page("travelers")
	picking = true
	roster.look()

# A line for everybody, written where speech is.
func call_out():
	coast.make_way()
	lobby.open(true)

# Whoever is there on the screen, or "".
func who_at(screen: Vector2) -> String:
	var best := 48.0
	var choice := ""
	for tag in others:
		var actor = others[tag]
		if not actor.visible:
			continue
		var anchor: Vector2 = coast.camera.unproject_position(actor.global_position+Vector3.UP*(.4 if actor.fallen else 1.0))
		if anchor.distance_to(screen)<best:
			best = anchor.distance_to(screen)
			choice = tag
	return choice

# Command-click on Mac or Control-click elsewhere, a tap with a finger. Empty ground clears.
func select_at(screen: Vector2):
	var choice := who_at(screen)
	# Somebody's lucid stands for the friend it is of.
	var asleep := "~" in choice
	choice = choice.get_slice("~",0)
	select(choice)
	if asleep:
		coast.fight.log_event("Selected "+choice+", who is fast asleep")
	elif choice:
		coast.fight.log_event("Selected "+choice+(" · S shares, U unshares" if choice not in shares.out else " · U unshares"))

var last_social := []   # the latest share, unshare or sense request

func toggle_share(name_tag: String,on: bool):
	if name_tag and online:
		last_social = ["share" if on else "unshare",name_tag]
		send_json(last_social)

# A friend is a name this account keeps. It is private and one-way.
func befriend(name_tag: String,on: bool):
	if name_tag and online:
		last_social = ["friend" if on else "unfriend",name_tag]
		send_json(last_social)

# A friend who is signed out walks along in their sleep, or is let go. Without a
# name whoever is there goes (server/lucid.gd). The server decides.
func dream(name_tag: String,on: bool):
	if online and (name_tag or not on):
		last_social = ["lucid" if on else "unlucid",name_tag]
		send_json(last_social)

func dreams_of(name_tag: String) -> bool:
	return others.has(name_tag+"~"+who)

func sense(name_tag: String):
	if name_tag and online:
		last_social = ["sense",name_tag]
		send_json(last_social)

# Clan Lord style commands typed into speech. Returns true when handled.
func slash(line: String) -> bool:
	if not line.begins_with("/"):
		return false
	var words := line.substr(1).split(" ",false)
	var verb := words[0].to_lower() if words else ""
	var name_tag := words[1].capitalize() if words.size()>1 else selected
	match verb:
		"share","unshare":
			if not name_tag:
				coast.fight.log_event("Select a traveler or type /"+verb+" Name")
			toggle_share(name_tag,verb=="share")
		"sense":
			sense(name_tag)
		"friend","unfriend":
			if not name_tag:
				coast.fight.log_event("Select a traveler or type /"+verb+" Name")
			befriend(name_tag,verb=="friend")
		"lucid":
			if not name_tag:
				coast.fight.log_event("Select a friend or type /lucid Name")
			dream(name_tag,true)
		"unlucid":
			dream(words[1].capitalize() if words.size()>1 else "",false)
		"who","travelers","friends":
			roster.toggle()
		"me":
			# Anything there is no gesture for, in words of their own.
			var told := line.strip_edges().substr(3).strip_edges()
			if told:
				send("say","me",told)
			else:
				coast.fight.log_event("Type /me and what you do: /me looks out to sea")
		"emotes","emote":
			coast.fight.log_event("/"+"  /".join(coast.feelings.Emotes.ALL.map(func(one): return one.id))+"  or T. And /me")
		_:
			# /wave, or /wave Thorn.
			var n: int = coast.feelings.Emotes.place(verb)
			if n:
				if words.size()>1 and not coast.feelings.near(name_tag):
					coast.fight.log_event("%s isn’t near enough to see it" % name_tag)
				else:
					coast.feelings.show(n,name_tag)
			else:
				coast.fight.log_event("Try /wave or /emotes, /me, /share, /sense, /friend, /lucid or /who")
	return true

# ---------------------------------------------------------------- frames

func hear(name_tag: String,line: String,me:=false):
	lobby.hear(name_tag,line,me)

func update_record(record: Dictionary,events: Array,result: Dictionary,id: String):
	if record:
		# Since 0.40 the server sends a view of the traveller, never the record.
		coast.book.restore_view(record)
		coast.refresh()
		coast.talk.queue_redraw()
	for event in events:
		coast.fight.log_event(event)
	if result and result.has("ground"):
		coast.drift.put(str(result.ground))
		return
	if result and coast.talk.visible and coast.talk.speaker==id:
		coast.apply_answer(result)

func _process(dt):
	if resolving>=0:
		resolve_left -= dt
		var state := IP.get_resolve_item_status(resolving)
		if state==IP.RESOLVER_STATUS_DONE:
			var ip := IP.get_resolve_item_address(resolving)
			IP.erase_resolve_item(resolving)
			resolving = -1
			dial(ip)
		elif state==IP.RESOLVER_STATUS_ERROR or resolve_left<=0:
			IP.erase_resolve_item(resolving)
			resolving = -1
			if phase=="lost":
				retry_in = 3
			else:
				fail("Couldn’t find a server called %s. Check the address with your host." % target.address)
	if phase=="lost":
		if Time.get_ticks_msec()/1000.0>lost_until:
			token = ""
			return fail("The connection to %s was lost. Sign in again when it’s back." % server_name())
		if retry_in>0:
			retry_in -= dt
			if retry_in<=0:
				begin({"op":"resume","token":token},true)

func _physics_process(dt):
	if phase=="voyage":
		# So the server knows there is still somebody there.
		told += dt
		if told>60:
			tell_passage(sailing)
	if timeout>0:
		timeout -= dt
		if timeout<=0:
			if door and phase in ["connecting","lost"]:
				# The way to the door we were shown is shut. The first one it is.
				door = 0
				close_peer()
				dial(dial_ip)
			elif phase in ["world"]:
				lose()
			elif phase=="lost":
				retry_in = 1
			elif phase=="connecting":
				probing = false
				close_peer()
				fail("%s isn’t answering at %s. The server may be offline, or the address may have changed. Check with your host." % [server_name(),target.address])

# A figure takes some milliseconds to make. A few are made at once. Out of a crowd
# the rest follow over the next steps, the nearest first, or the game would stand
# still for as long as they all take.
const MAKING := 6000         # microseconds of a step for that
var unmade := []             # the nearest first
var about := {}              # rows of whoever is about, as last told,
var about_tick := 0          # and when
func make_others():
	var began := Time.get_ticks_usec()
	while unmade and (others.size()<LIVELY or Time.get_ticks_usec()-began<MAKING):
		var name_tag: String = unmade.pop_front()
		var data = about[name_tag]
		var actor = preload("res://companion.gd").new()
		coast.add_child(actor)
		actor.setup(name_tag,data,who)
		actor.set_selected(name_tag.get_slice("~",0)==selected)
		actor.lively = others.size()<LIVELY
		actor.turn = others.size()
		others[name_tag] = actor
		actor.receive(data,about_tick)
		if coast.passing:
			coast.passing.greet(actor,data,"~" in name_tag)
		if name_tag.ends_with("~"+who):
			roster.refresh()

# How often the server has put this traveller right of late, and by how much. Each is
# seen as a small jerk, so F3 tells of them (coast.gd present). Going somewhere at once
# is none.
const FELT := .02
const OF_LATE := 60000       # ms
var corrected := []          # [when, metres]
func heed_correction(by: float):
	if online and by>FELT and by<=2.5:
		corrected.append([Time.get_ticks_msec(),by])

func reading() -> String:
	var now := Time.get_ticks_msec()
	while corrected and now-corrected[0][0]>OF_LATE:
		corrected.pop_front()
	var most := 0.0
	for one in corrected:
		most = maxf(most,one[1])
	return "%d steps ahead of the server    Put right %d times in a minute%s" % [prediction.history.size(),corrected.size(),", by %d cm at most" % ceili(most*100) if corrected else ""]

func snapshot(frame: Array):
	var f = coast.fight
	var stood: Vector2 = f.motion.point
	var a_light: bool = prediction.light!=null
	if not prediction.accept(f,frame,who):
		return
	heed_correction(prediction.correction)
	var row = frame[1][who]
	# Seen from somewhere else, everybody is new, and nobody has come or gone.
	if coast.passing and (not online or stood.distance_to(row[0])>Passing.LEAP or a_light or prediction.light):
		coast.passing.settle()
	timeout = 6
	if coast.drift and row.size()>39:
		coast.drift.earthy = row[39]
	if not online:
		online = true
		previous = f.motion.point
		coast.hero.rotation.y = -atan2(row[2].x,row[2].y)
		coast.hero.fallen = 1 if row[3]<=0 else 0
		coast.hero.feel(0)
		coast.hero.dye(who)
		coast.panel.actor.dye(who)
		coast.panel.who = who
		coast.age = 0
		coast.hud.show()
		coast.dock.show()
		coast.windows.back()
		lobby.arrive(who)
		get_window().title = who+"  ·  "+server_name()
		send_json(["roster"])
	coast.neighbors.sella_glow = frame[4] if frame.size()>4 else 0.0
	if frame.size()>6:
		coast.lagoon.heed(coast.motion.map,frame[6])
	if frame.size()>8:
		coast.clock.hour = frame[7]
		coast.clock.moon = frame[9]
		coast.settle_folk(frame[8])
	coast.set_glass(frame[12] if frame.size()>12 else [])
	coast.set_moonlight(row[36] if row.size()>36 else [],frame[13] if frame.size()>13 else 0.0)
	coast.hero.borrow(row[45] if row.size()>45 else 0)
	coast.hero.show_bow(f.archery.bow)
	coast.hero.show_tool(f.player.tool)
	if row.size()>44 and row[44]>0:
		coast.hero.show_torch(coast.hero.torch_hand,row[44])
	coast.tending = row[13]
	f.care.self_active = row[18]
	if row[3]<=0:
		if not prediction.light:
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
			coast.placed(coast.bundles.back())
	coast.settle_finds(frame[10] if frame.size()>10 else {})
	for name_tag in others.keys():
		if not frame[1].has(name_tag) or Passing.elsewhere(others[name_tag].samples.back()[1],frame[1][name_tag],frame[0]-others[name_tag].samples.back()[0]):
			if not (coast.passing and coast.passing.keep(others[name_tag],"~" in name_tag)):
				others[name_tag].queue_free()
			others.erase(name_tag)
			if name_tag.ends_with("~"+who):
				roster.refresh()
	unmade.clear()
	about = frame[1]
	about_tick = frame[0]
	for name_tag in frame[1]:
		if name_tag==who:
			continue
		if not others.has(name_tag):
			unmade.append(name_tag)
			continue
		# Whoever is not told of stands as they stood, or is told of less often.
		var every: int = frame[15].get(name_tag,0) if frame.size()>15 else 1
		if every:
			others[name_tag].receive(frame[1][name_tag],frame[0],every)
	if unmade:
		if unmade.size()>1:
			var from: Vector2 = f.motion.point
			unmade.sort_custom(func(a,b): return about[a][0].distance_squared_to(from)<about[b][0].distance_squared_to(from))
		make_others()

	var wisps: Dictionary = frame[14] if frame.size()>14 else {}
	if coast.drift and (wisps.get("lights",[]) or coast.drift.others):
		coast.drift.receive(wisps.get("lights",[]).map(func(l): return [l[0],row[0]+l[1]]),frame[0])
	# Whoever is a small light isn't told how that is.
	if coast.hearth_view and not wisps.has("own"):
		var burns: float = wisps.get("hearth",0.0)
		var upper: bool = coast.Upper.about(f.motion.point)
		coast.hearth_view.high = 0.0 if upper else burns
		coast.upper_view.told(f.motion.point,burns if upper else 0.0)

# In a crowd only the nearest are shown as well as can be, and whoever is selected
# (companion.gd lively).
const LIVELY := 12
const LOOK := 10             # steps between one look about and the next
static func look_about(there: Array,from: Vector2):
	if there.size()>LIVELY:
		there = there.duplicate()
		there.sort_custom(func(a,b): return a.point.distance_squared_to(from)<b.point.distance_squared_to(from))
	for i in there.size():
		there[i].lively = i<LIVELY or there[i].selected

func play(heading: Vector2,dt: float):
	if not online:
		return
	var f = coast.fight
	var bow = f.archery
	if bow.aiming:
		bow.point(f,heading,coast.from_hero()/coast.get_viewport().get_visible_rect().size.y)
	var walking: bool = coast.following and not bow.aiming
	# Whoever leads their lucid (orders.gd) stands still, and it goes where they steer.
	var leads: bool = coast.orders.leading()
	if leads:
		bow.lower()
	prediction.predict(f,Vector2.ZERO if leads else heading,walking and not leads,bow.aiming)
	if linked():
		multiplayer.send_bytes(Protocol.steer_bytes(prediction.sequence,heading,walking,bow.aiming,bow.pull,bow.let_go,leads),1,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,Protocol.CH_STEER)
	bow.advance(f,dt)
	f.message_time -= dt
	f.player.cooldown = maxf(0,f.player.cooldown-dt)
	for s in f.roster.list:
		s.clock += dt
	# The step may have led through a doorway of the hive.
	if coast.doorway:
		coast.doorway.look(coast.seen_at())
	if unmade:
		make_others()
	if prediction.sequence%LOOK==0:
		look_about(others.values(),coast.motion.point)
	for other in others.values():
		other.move(coast,dt)
	var display: Vector2 = f.motion.point+prediction.offset
	var travel := display-previous
	previous = display
	coast.present(travel if travel.length()<.5 else Vector2.ZERO,dt)

func _exit_tree():
	if is_inside_tree() and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
