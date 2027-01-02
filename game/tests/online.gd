# Adversarial and account checks against a real dedicated server process.
# Started by tools/online.sh, which runs a production-mode server (invites,
# real DTLS, rate limits) on loopback with disposable storage.
#   godot --headless -s tests/online.gd -- port=N data=DIR phase=first|second
extends SceneTree

const Protocol = preload("res://protocol.gd")

var failures := 0
var port := 0
var data := ""
var phase := "first"
var pem := ""
const Residents = preload("res://residents.gd")
const Clock = preload("res://clock.gd")
const Weather = preload("res://weather.gd")
const NewStars = preload("res://new_stars.gd")
var serial := 0

class Conn:
	var tree: SceneTree
	var node: Node
	var mp := SceneMultiplayer.new()
	var auths := []
	var packets := []
	var state := "connecting"   # connecting, connected, failed, closed
	var greet := true
	var hello := {}

	func open(owner: SceneTree,label: String,port: int,pem: String,dtls:=true):
		tree = owner
		node = Node.new()
		node.name = label
		tree.root.add_child(node)
		mp.root_path = node.get_path()
		tree.set_multiplayer(mp,node.get_path())
		mp.auth_timeout = 20
		mp.auth_callback = func(_id,b): auths.append(Protocol.read_auth(b))
		mp.peer_authenticating.connect(on_authenticating)
		mp.connected_to_server.connect(func(): state = "connected")
		mp.connection_failed.connect(func(): state = "failed")
		mp.server_disconnected.connect(func(): state = "closed")
		mp.peer_packet.connect(func(_id,b): packets.append([b[0],b if b[0] in [Protocol.S_PICTURE,Protocol.S_LOOKS,Protocol.S_WEATHER,Protocol.S_SKY] else Protocol.read_message(b)]))
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1",port)
		if dtls:
			var options := TLSOptions.client_unsafe()
			if pem:
				var cert := X509Certificate.new()
				cert.load_from_string(pem)
				options = TLSOptions.client(cert,Protocol.CERT_NAME)
			peer.host.dtls_client_setup(Protocol.CERT_NAME,options)
		mp.multiplayer_peer = peer

	func on_authenticating(_id):
		if greet:
			auth(hello if hello else {"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version(),"map":Protocol.map_digest()})

	func auth(message: Dictionary):
		mp.send_auth(1,Protocol.auth_bytes(message))

	func raw_auth(bytes: PackedByteArray):
		mp.send_auth(1,bytes)

	func complete():
		mp.complete_auth(1)

	func json(message: Array):
		mp.send_bytes(Protocol.json_bytes(message),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,Protocol.CH_RELIABLE)

	func raw(bytes: PackedByteArray,channel:=Protocol.CH_RELIABLE):
		mp.send_bytes(bytes,1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,channel)

	func last_auth(op: String) -> Dictionary:
		for a in auths:
			if a.get("op")==op:
				return a
		return {}

	func of(kind: int) -> Array:
		return packets.filter(func(p): return p[0]==kind).map(func(p): return p[1])

	func shut():
		if mp.multiplayer_peer:
			mp.multiplayer_peer.close()
		mp.multiplayer_peer = null
		tree.set_multiplayer(null,node.get_path())
		node.queue_free()

func check(ok,label):
	if ok:
		print("Pass ",label)
	else:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("port="): port = int(arg.trim_prefix("port="))
		if arg.begins_with("data="): data = arg.trim_prefix("data=")
		if arg.begins_with("phase="): phase = arg.trim_prefix("phase=")
	if not port or not data.begins_with("/tmp/"):
		quit(2)
		return
	run.call_deferred()

func wait(test: Callable,seconds:=6.0) -> bool:
	var until := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<until:
		if test.call():
			return true
		await process_frame
	return false

func open(dtls:=true,pin:=true) -> Conn:
	serial += 1
	var c := Conn.new()
	c.open(self,"c%d" % serial,port,pem if pin else "",dtls)
	return c

# Fresh connection through welcome, then one auth request.
func attempt(message: Dictionary) -> Array:
	var c := open()
	await wait(func(): return c.last_auth("welcome") or c.last_auth("denied") or c.state=="failed")
	c.auth(message)
	await wait(func(): return c.last_auth("accepted") or c.last_auth("denied") or c.state!="connecting",12)
	return [c,c.last_auth("accepted") if c.last_auth("accepted") else c.last_auth("denied")]

func sign_in(account: String,password: String) -> Conn:
	var result: Array = await attempt({"op":"login","account":account,"password":password})
	var c: Conn = result[0]
	if result[1].get("op")!="accepted":
		printerr("sign-in refused ",account," ",result[1])
		return c
	c.complete()
	await wait(func(): return c.of(Protocol.S_CHARACTERS).size()>0)
	return c

# The way over from the mainland (0.58), as a client that cannot be trusted.
func passage(c: Conn):
	# Not aboard yet: nothing to say and nowhere to land.
	c.json(["land","zo_f"])
	c.json(["passage",7,"f","zo",5,"0 0 0 0 0 0 0 0 0 0"])
	c.json(["enter","Ember"])
	await wait(func(): return c.of(Protocol.S_VOYAGE).size()>0)
	var berth: Dictionary = c.of(Protocol.S_VOYAGE).back()
	check(berth.name=="Ember" and berth.voyage=={"stage":0,"sex":"","people":"","rats":0,"guise":[0,0,0,0,0,0,0,0,0,0]},"a new traveler starts at sea")
	check(berth.get("hour") is float and berth.hour>=0 and berth.hour<24 and berth.get("moon") is float,"and is told the hour ashore, for when they land")
	await create_timer(.4).timeout
	check(c.of(Protocol.S_ENTERED).is_empty() and c.of(Protocol.S_PICTURE).is_empty(),"and is told nothing of the world")
	# Neither nobody, nor the hood, nor something else.
	for body in ["cloaked","gamemaster","giant"]:
		c.json(["land",body])
		await create_timer(.2).timeout
	c.json(["passage",7,"","zo",5,""])
	c.json(["passage",3,"f","zo",0,"0 3 0 4 0 0 2 900 7 0"])
	# Written down at once, and there when they come back.
	await wait(func(): return saved("Ember").get("voyage",{}).get("stage",0)==3)
	check(saved("Ember").voyage.people=="zo" and saved("Ember").body=="human_m","only the bookmark is written")
	check(saved("Ember").voyage.guise.map(func(n): return int(n))==[1,3,0,4,0,0,0,0,0,0],"with the colours a zo could have, and no others: %s" % [saved("Ember").voyage.guise])
	check(c.of(Protocol.S_ENTERED).is_empty(),"a bookmark is not a landing")
	# The pier has the world's weather, so they are told that much aboard.
	await wait(func(): return c.of(Protocol.S_WEATHER).size()>0,4)
	check(c.of(Protocol.S_WEATHER).size()>0,"and the weather ashore, before they land")
	c.json(["land","zo_f","0 3 0 4 0 5 0 2 7 0"])
	await wait(func(): return c.of(Protocol.S_ENTERED).size()>0)
	c.json(["land","elf_m","0 1 0 1 0 0 0 1 0 0"])
	c.json(["passage",0,"","",0,""])
	await wait(func(): return c.of(Protocol.S_RECORD).size()>0)
	await create_timer(.4).timeout
	var after := saved("Ember")
	check(after.body=="zo_f" and not after.has("voyage") and after.blade=="Dagger" and after.glints==4 and after.sailed,"landed once, with a dagger and four glints: %s" % [[after.body,after.get("voyage"),after.get("blade"),after.glints]])
	check(after.guise.map(func(n): return int(n))==[1,3,0,4,0,0,0,2,0,0],"in colours a zo may have: %s" % [after.guise])

# One weather for everyone (0.59). The server alone works it out, from a number
# that stays with it, and says it to each on the way in and every two seconds.
func weathers(one: Conn,other: Conn):
	var shared := func(): return other.of(Protocol.S_WEATHER).filter(func(b): return b in one.of(Protocol.S_WEATHER))
	await wait(func(): return shared.call().size()>1,8)
	var both: Array = shared.call()
	check(both.size()>=2,"two travelers are told the same weather, byte for byte: %d words" % both.size())
	forecast(other,"the weather told is the one that the world's number gives")
	# A client that would like it otherwise changes nothing.
	one.raw(both.back())
	one.json(["weather","storm"])
	one.json(["act",90000,"weather","storm",""])
	await create_timer(.3).timeout
	var words: int = other.of(Protocol.S_WEATHER).size()
	await wait(func(): return other.of(Protocol.S_WEATHER).size()>words,4)
	check(other.state=="connected" and one.state=="connected","saying it back does no harm")
	forecast(other,"and nobody makes the weather but the server")
	one_sky(one,"one traveler's sky")
	one_sky(other,"another's")
	check(one.of(Protocol.S_SKY).back()==other.of(Protocol.S_SKY).back(),"the same byte for byte")

# What the server said last, worked out again here from the number on its disk.
func forecast(c: Conn,label: String):
	var number := str(JSON.parse_string(FileAccess.get_file_as_string(data+"/weather.json")).seed)
	var told := Weather.new()
	var made := Weather.new()
	check(number.length()==12 and Protocol.read_weather(c.of(Protocol.S_WEATHER).back(),told),"a word of weather can be read")
	made.start(Clock.new(),[],number.hex_to_int())
	made.run(told.day)
	check(made.pack()==told.pack(),label+": "+told.describe())
	check(c.packets.all(func(p): return not number in str(p[1])) and c.auths.all(func(a): return not number in str(a)),"and the number is never told")

# One sky for everyone: the stars that are out, and nothing of those to come.
func one_sky(c: Conn,label: String):
	check(c.of(Protocol.S_SKY).size()>0,label+": told")
	if c.of(Protocol.S_SKY).is_empty():
		return
	var told: PackedByteArray = c.of(Protocol.S_SKY).back()
	var kept: Array = JSON.parse_string(FileAccess.get_file_as_string(data+"/sky.json")).stars
	var sky := NewStars.new()
	check(told.size()==17 and sky.take(told.slice(1)),label+": two stars of the three, in 17 bytes, not %d" % told.size())
	check(kept.size()==3 and sky.lit.all(func(s): return kept.any(func(k): return k.map(func(n): return int(n))==s)),label+": as they are on the server's disk")

func saved(who: String) -> Dictionary:
	var found = JSON.parse_string(FileAccess.get_file_as_string("%s/characters/%s.json" % [data,who]))
	return found if found is Dictionary else {}

func code_from(file: String) -> String:
	return FileAccess.get_file_as_string(data+"/"+file).strip_edges() if FileAccess.file_exists(data+"/"+file) else ""

func run():
	pem = FileAccess.get_file_as_string(data+"/identity/server.crt")
	pem = Protocol.clean_pem(pem)
	if phase=="second":
		await second()
	else:
		await first()
	print("Online failures ",failures)
	quit(1 if failures else 0)

func first():
	# Transport: no plain connections, and a pinned client refuses an impostor.
	var plain := open(false)
	await wait(func(): return plain.state!="connecting",4)
	check(plain.state!="connected" and plain.auths.is_empty(),"plain UDP client refused")
	plain.shut()
	var crypto := Crypto.new()
	var fake := crypto.generate_self_signed_certificate(crypto.generate_rsa(2048),"CN="+Protocol.CERT_NAME,"20250101000000","20450101000000")
	var saved := pem
	pem = Protocol.pem(fake)
	var impostor := open()
	await wait(func(): return impostor.state!="connecting" or impostor.auths.size()>0,6)
	check(impostor.auths.is_empty() and impostor.state!="connected","pinned client rejects another certificate")
	impostor.shut()
	pem = saved
	var unpinned := open(true,false)
	await wait(func(): return unpinned.last_auth("welcome"),6)
	check(Protocol.clean_pem(str(unpinned.last_auth("welcome").get("certificate","")))==pem,"welcome carries the certificate for first-use pinning")
	check(not unpinned.last_auth("welcome").has("token") and unpinned.last_auth("welcome").get("dev")==false,"welcome reveals nothing private")
	check(unpinned.last_auth("welcome").get("teleport")==false,"and that nobody can teleport here, unless the host says so")
	unpinned.shut()

	# Version and malformed handshakes
	var old := Conn.new()
	old.hello = {"op":"hello","protocol":1.0,"version":"0.35.0"}
	serial += 1
	old.open(self,"c%d" % serial,port,pem)
	await wait(func(): return old.last_auth("denied") or old.state=="failed")
	var denial := old.last_auth("denied")
	check(denial.get("code")=="version" and Protocol.version() in str(denial.get("text")) and "0.35.0" in str(denial.get("text")),"version mismatch explained")
	check(denial.get("version")==Protocol.version(),"and which version to fetch")
	await wait(func(): return old.state!="connecting",3)
	check(old.state!="connected","mismatched client disconnected")
	old.shut()
	# Same version, different workshop tiles (0.38.1): refused and explained.
	var changed: String = ("1" if Protocol.map_digest().begins_with("0") else "0")+Protocol.map_digest().substr(1)
	for tiles in [changed,""]:
		var other := Conn.new()
		other.hello = {"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version()}
		if tiles:
			other.hello["map"] = tiles
		serial += 1
		other.open(self,"c%d" % serial,port,pem)
		await wait(func(): return other.last_auth("denied") or other.state=="failed")
		var refusal := other.last_auth("denied")
		check(refusal.get("code")=="map" and "tiles" in str(refusal.get("text")),"different world tiles refused "+("(changed)" if tiles else "(none sent)"))
		await wait(func(): return other.state!="connecting",3)
		check(other.state!="connected","client with other tiles disconnected")
		other.shut()
	# The last number of a version is for what only one side needs to know of (Protocol.together):
	# a phone that waits for Apple plays on. Nobody else does.
	var parts := Protocol.version().split(".")
	var fix := "%s.%s.%d" % [parts[0],parts[1],int(parts[2])+1]
	var greeting := {"op":"hello","protocol":Protocol.PROTOCOL,"map":Protocol.map_digest()}
	for one in [
			["a later fix",{"version":fix,"lists":Protocol.lists()},""],
			["one that doesn't say how it counts",{"version":fix},"version"],
			["one that counts otherwise",{"version":fix,"lists":"0123456789abcdef"},"version"],
			["and is odd about it",{"version":fix,"lists":7},"version"],
			["a fix with other rules",{"version":fix,"lists":Protocol.lists(),"protocol":Protocol.PROTOCOL+1},"version"],
			["another release",{"version":"%s.%d.0" % [parts[0],int(parts[1])+1],"lists":Protocol.lists()},"version"],
			["a fix on another map",{"version":fix,"lists":Protocol.lists(),"map":changed},"map"],
			["the same number with other rules",{"version":Protocol.version(),"lists":Protocol.lists(),"protocol":Protocol.PROTOCOL+1},"version"]]:
		var guest := Conn.new()
		guest.hello = greeting.merged(one[1],true)
		serial += 1
		guest.open(self,"c%d" % serial,port,pem)
		await wait(func(): return guest.last_auth("denied") or guest.last_auth("welcome") or guest.state=="failed")
		var answer := guest.last_auth("denied")
		check(answer.get("code","")==one[2] and guest.last_auth("welcome").is_empty()==(one[2]!=""),"%s %s: %s" % [one[0],"is turned away" if one[2] else "is let in",answer])
		guest.shut()
	var rude := Conn.new()
	rude.greet = false
	serial += 1
	rude.open(self,"c%d" % serial,port,pem)
	await wait(func(): return rude.mp.get_authenticating_peers().size()>0)
	rude.auth({"op":"login","account":"ash","password":"whatever1"})
	await wait(func(): return rude.last_auth("denied"))
	check(rude.last_auth("denied").get("code")=="malformed","must say hello first")
	rude.shut()
	var noisy := Conn.new()
	noisy.greet = false
	serial += 1
	noisy.open(self,"c%d" % serial,port,pem)
	await wait(func(): return noisy.mp.get_authenticating_peers().size()>0)
	var junk := PackedByteArray()
	junk.resize(3000)
	junk.fill(91)
	noisy.raw_auth(junk)
	await wait(func(): return noisy.last_auth("denied") or noisy.state!="connecting")
	check(noisy.last_auth("denied").get("code","malformed")=="malformed","oversized handshake refused")
	noisy.shut()
	for message in [{"op":"hello","protocol":"2","version":[]},{"op":"hello","protocol":"2","version":"x"},{"op":"hello","protocol":true,"version":36},{"op":7},{"nested":{"a":1}},{"op":"login","account":1e300,"password":true}]:
		var odd := Conn.new()
		odd.greet = false
		serial += 1
		odd.open(self,"c%d" % serial,port,pem)
		await wait(func(): return odd.mp.get_authenticating_peers().size()>0)
		odd.auth(message)
		await wait(func(): return odd.last_auth("denied") or odd.state!="connecting")
		check(odd.last_auth("denied") or odd.state!="connected","odd handshake "+JSON.stringify(message))
		odd.shut()

	# A refused handshake is disconnected promptly, and nothing it sends
	# afterwards is processed or postpones that.
	var pest := open()
	await wait(func(): return pest.last_auth("welcome"))
	pest.auth({"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version(),"map":Protocol.map_digest()})
	for i in 6:
		pest.raw_auth(PackedByteArray([0x7B,0xFF,0xFE,0x7D]))
	await wait(func(): return pest.state!="connecting",4)
	check(pest.last_auth("denied").get("code")=="malformed","second hello refused")
	check(pest.state in ["closed","failed"] and pest.auths.size()<=2,"refused connection closed promptly")
	pest.shut()
	var long: Array = await attempt({"op":"login","account":"ash","password":"x".repeat(1500)})
	check(long[1].get("code")=="credentials","oversized password refused before hashing")
	long[0].shut()

	# Registration needs a valid invitation and a sound password.
	var invite := code_from("invite.txt")
	var r: Array = await attempt({"op":"register","account":"ash","password":"embers in the grate"})
	check(r[1].get("code")=="invite","registration needs an invitation")
	r[0].shut()
	r = await attempt({"op":"register","account":"ash","password":"embers in the grate","invite":"AAAA-BBBB-CCCC"})
	check(r[1].get("code")=="invite","invented invitation refused")
	r[0].shut()
	r = await attempt({"op":"register","account":"ash","password":"short","invite":invite})
	check(r[1].get("code")=="password","weak password refused")
	r[0].shut()
	r = await attempt({"op":"register","account":"../ash","password":"embers in the grate","invite":invite})
	check(r[1].get("code")=="account","path-like account refused")
	r[0].shut()
	r = await attempt({"op":"register","account":"Ash","password":"embers in the grate","invite":invite.to_lower()})
	check(r[1].get("op")=="accepted" and str(r[1].get("token","")).length()==64,"registered with invitation")
	r[0].shut()
	r = await attempt({"op":"register","account":"ash2","password":"embers in the grate","invite":invite})
	check(r[1].get("code")=="invite","single-use invitation spent")
	r[0].shut()
	r = await attempt({"op":"register","account":"birch","password":"birch bark letters","invite":code_from("invite2.txt")})
	check(r[1].get("op")=="accepted","second account")
	r[0].shut()
	r = await attempt({"op":"register","account":"ASH","password":"embers in the grate","invite":code_from("invite2.txt")})
	check(r[1].get("code")=="taken","account names unique regardless of case")
	r[0].shut()

	# Sign-in failures are generic, then the account locks for a while.
	r = await attempt({"op":"login","account":"nobody","password":"embers in the grate"})
	var unknown: Dictionary = r[1]
	r[0].shut()
	r = await attempt({"op":"login","account":"birch","password":"wrong password"})
	check(unknown.get("code")=="credentials" and r[1].get("code")=="credentials" and unknown.get("text")==r[1].get("text"),"unknown account and wrong password look alike")
	r[0].shut()
	for i in 4:
		r = await attempt({"op":"login","account":"birch","password":"wrong password"})
		r[0].shut()
	r = await attempt({"op":"login","account":"birch","password":"birch bark letters"})
	check(r[1].get("code")=="locked","account locks after repeated failures")
	r[0].shut()

	# Characters belong to accounts.
	var ash := await sign_in("ash","embers in the grate")
	check(ash.of(Protocol.S_CHARACTERS).back().characters.is_empty(),"new account has no travelers")
	ash.json(["create","Tarn"])
	await wait(func(): return ash.of(Protocol.S_NOTICE).size()>0)
	check(ash.of(Protocol.S_NOTICE).back()[0]=="create","resident names reserved")
	for who in ["lull","GM","Pebblewick"]:
		var heard := ash.of(Protocol.S_NOTICE).size()
		ash.json(["create",who])
		await wait(func(): return ash.of(Protocol.S_NOTICE).size()>heard)
		check(ash.of(Protocol.S_NOTICE).size()==heard+1 and "spoken for" in ash.of(Protocol.S_NOTICE).back()[1],"nobody can be called "+who)
	ash.json(["create","Ember"])
	await wait(func(): return ash.of(Protocol.S_CHARACTERS).size()>1)
	check(ash.of(Protocol.S_CHARACTERS).back().characters.map(func(c): return c.name)==["Ember"],"create traveler")
	check(ash.of(Protocol.S_CHARACTERS).back().characters[0].aboard,"who is still at sea")
	await passage(ash)
	check(ash.of(Protocol.S_ENTERED).size()==1,"enter owned traveler")
	await wait(func(): return ash.of(Protocol.S_PICTURE).size()>3)
	check(ash.of(Protocol.S_PICTURE).size()>3,"snapshots flow")
	await ask(ash)

	var ash_token: String = ""
	# A second sign-in on the same account takes over; one traveler exists.
	var again: Array = await attempt({"op":"login","account":"ash","password":"embers in the grate"})
	ash_token = str(again[1].get("token",""))
	var ash2: Conn = again[0]
	ash2.complete()
	await wait(func(): return ash.of(Protocol.S_CLOSE).size()>0 and ash2.of(Protocol.S_CHARACTERS).size()>0)
	check(ash.of(Protocol.S_CLOSE).size()==1 and ash.of(Protocol.S_CLOSE)[0][0]=="elsewhere","earlier session told it was replaced")
	ash2.json(["enter","Ember"])
	await wait(func(): return ash2.of(Protocol.S_ENTERED).size()>0)
	check(ash2.of(Protocol.S_ENTERED).size()==1,"takeover enters the same traveler")
	await wait(func(): return ash.state!="connected",4)
	check(ash.state!="connected","replaced connection closed")
	ash.shut()

	# Birch cannot see or enter Ember, and cannot take the name.
	await create_timer(1.0).timeout
	var birch_lock := true
	for i in 12:
		var probe: Array = await attempt({"op":"login","account":"birch","password":"birch bark letters"})
		birch_lock = probe[1].get("code")=="locked"
		if not birch_lock:
			probe[0].complete()
			var birch: Conn = probe[0]
			await wait(func(): return birch.of(Protocol.S_CHARACTERS).size()>0)
			birch.json(["enter","Ember"])
			birch.json(["create","ember"])
			await wait(func(): return birch.of(Protocol.S_NOTICE).size()>=2)
			var notes: Array = birch.of(Protocol.S_NOTICE)
			check(notes.size()>=2 and notes[0][0]=="enter" and notes[1][0]=="create","another account cannot enter or rename onto Ember")
			check(birch.of(Protocol.S_ENTERED).is_empty(),"no entry into another's traveler")
			birch.json(["create","Fennel"])
			await wait(func(): return birch.of(Protocol.S_CHARACTERS).size()>1)
			# Ember counts Fennel as a friend, and hears of the arrival.
			ash2.json(["friend","Fennel"])
			await wait(func(): return ash2.of(Protocol.S_ROSTER).any(func(e): return e.friends==["Fennel"]))
			birch.json(["enter","Fennel"])
			await wait(func(): return birch.of(Protocol.S_VOYAGE).size()>0)
			check(ash2.of(Protocol.S_NOTICE).all(func(n): return not "Fennel has arrived" in n[1]),"nobody has arrived who is at sea")
			birch.json(["land","fen_m"])
			await wait(func(): return birch.of(Protocol.S_ENTERED).size()>0)
			await wait(func(): return ash2.of(Protocol.S_NOTICE).any(func(n): return "Fennel has arrived" in n[1]))
			check(ash2.of(Protocol.S_NOTICE).filter(func(n): return "Fennel has arrived" in n[1]).size()==1,"a friend's arrival is told")
			# Everybody's name once, and then only who has come and gone (0.87).
			await wait(func(): return ash2.of(Protocol.S_CAME).any(func(n): return "Fennel" in n[0]))
			check(ash2.of(Protocol.S_CAME).any(func(n): return "Fennel" in n[0] and n[1]==[]),"everybody hears who has come")
			check(ash2.of(Protocol.S_ROSTER).size()==2 and birch.of(Protocol.S_ROSTER).size()==1 and birch.of(Protocol.S_ROSTER)[0].names==["Ember","Fennel"],"and is sent all the names only on coming in, or when they ask")
			ash2.json(["share","Fennel"])
			await wait(func(): return ash2.of(Protocol.S_SHARES).size()>0 and birch.of(Protocol.S_SHARES).size()>0)
			check(ash2.of(Protocol.S_SHARES)==[[["Fennel"],[]]] and birch.of(Protocol.S_SHARES)==[[[],["Ember"]]],"both hear of a share")
			check(not birch.of(Protocol.S_NOTICE).any(func(n): return "Ember" in n[1] and "friend" in n[1]) and birch.of(Protocol.S_ROSTER).all(func(e): return e.friends==[]),"nobody learns who added them")
			await weathers(birch,ash2)
			# Malformed and hostile messages after sign-in. The server
			# ignores them, and repeated abuse ends the session.
			birch.raw(PackedByteArray([99,1,2,3]))
			birch.raw(PackedByteArray([Protocol.C_JSON])+"{\"op\":1}".to_utf8_buffer())
			birch.raw(PackedByteArray([Protocol.C_JSON])+"[\"act\",\"x\",{},[]]".to_utf8_buffer())
			birch.raw(PackedByteArray([Protocol.C_JSON])+"[\"act\",1e308,\"wear\",\"crown\",\"on\"]".to_utf8_buffer())
			var nan := Protocol.steer_bytes(5,Vector2.ZERO,true)
			nan.encode_float(5,NAN)
			birch.raw(nan,Protocol.CH_STEER)
			birch.raw(Protocol.steer_bytes(6,Vector2(5,5),true),Protocol.CH_STEER)
			birch.json(["say","x".repeat(199)])
			birch.json(["share","../../etc"])
			birch.json(["sense","Ember"])
			birch.json(["act",1.0,"wear","crown","on"])
			await create_timer(.5).timeout
			check(birch.state=="connected" and birch.of(Protocol.S_CLOSE).is_empty(),"bad messages ignored without harm")
			var roster := false
			birch.json(["roster"])
			await wait(func(): return birch.of(Protocol.S_ROSTER).size()>1)
			for entry in birch.of(Protocol.S_ROSTER):
				roster = entry.names==["Ember","Fennel"] and not "ash" in JSON.stringify(entry) and not "point" in JSON.stringify(entry)
			check(roster,"player list names travelers only")
			# Friends (0.47): private to the account that keeps them.
			birch.json(["friend","Ember"])
			await wait(func(): return birch.of(Protocol.S_ROSTER).any(func(e): return e.friends==["Ember"]))
			check(birch.of(Protocol.S_ROSTER).back().friends==["Ember"],"befriend over the network")
			await create_timer(.6).timeout
			var told: int = birch.of(Protocol.S_NOTICE).size()
			birch.json(["friend","../../etc"])
			await create_timer(.6).timeout
			birch.json(["friend",{"a":1}])
			birch.json(["friend"])
			await create_timer(.6).timeout
			check(birch.state=="connected" and birch.of(Protocol.S_ROSTER).back().friends==["Ember"],"odd names change nothing")
			check(birch.of(Protocol.S_NOTICE).slice(told).all(func(n): return not "etc" in n[1].to_lower()),"and are not repeated back")
			for k in 900:
				birch.raw(PackedByteArray([Protocol.C_JSON])+"[\"roster\"]".to_utf8_buffer())
			await wait(func(): return birch.of(Protocol.S_CLOSE).size()>0,6)
			check(birch.of(Protocol.S_CLOSE).size()>0 and birch.of(Protocol.S_CLOSE)[0][0]=="flood","flooding ends the session")
			var huge := PackedByteArray([Protocol.C_JSON])
			huge.resize(1500)
			birch.raw(huge)
			birch.shut()
			await wait(func(): return ash2.of(Protocol.S_CAME).any(func(n): return "Fennel" in n[1]))
			check(ash2.of(Protocol.S_CAME).any(func(n): return "Fennel" in n[1] and n[0]==[]),"everybody hears who has gone")
			break
		probe[0].shut()
		await create_timer(5.0).timeout
	check(not birch_lock,"lockout expires")

	# Resume with the token after an abrupt drop; a forged token fails.
	ash2.shut()
	await create_timer(.5).timeout
	r = await attempt({"op":"resume","token":ash_token})
	check(r[1].get("op")=="accepted","resume after network loss")
	var resumed: Conn = r[0]
	resumed.complete()
	await wait(func(): return resumed.of(Protocol.S_CHARACTERS).size()>0)
	resumed.json(["enter","Ember"])
	await wait(func(): return resumed.of(Protocol.S_ENTERED).size()>0)
	for i in 60:
		resumed.raw(Protocol.steer_bytes(i+1,Vector2(0,-1),true),Protocol.CH_STEER)
		await physics_frame
	await create_timer(1).timeout
	resumed.json(["logout"])
	await wait(func(): return resumed.of(Protocol.S_CLOSE).size()>0)
	check(resumed.of(Protocol.S_CLOSE).size()>0 and resumed.of(Protocol.S_CLOSE)[0][0]=="logout","logout")
	resumed.shut()
	r = await attempt({"op":"resume","token":ash_token})
	check(r[1].get("code")=="expired","logout revokes resume tokens")
	r[0].shut()
	r = await attempt({"op":"resume","token":"0".repeat(64)})
	check(r[1].get("code")=="expired","forged token refused")
	r[0].shut()
	# Signed in when the server closes, for second().
	r = await attempt({"op":"login","account":"ash","password":"embers in the grate"})
	var kept := FileAccess.open(data+"/token.txt",FileAccess.WRITE)
	kept.store_string(r[1].get("token",""))
	kept.close()
	r[0].shut()

	# Address rate limit (lowered for this run in server.cfg).
	var slowed := false
	for i in 60:
		r = await attempt({"op":"resume","token":"bad"})
		r[0].shut()
		if r[1].get("code")=="slow":
			slowed = true
			break
	check(slowed,"too many attempts from one address slowed")
	var mark := FileAccess.open(data+"/first-done",FileAccess.WRITE)
	mark.close()

# Open questions (0.43): the server asks a pretend service on this computer
# and only the traveller in the conversation hears the answer.
# Sella: she never leaves the font, and it is a straight walk from the pier.
const WHO := "care"

func ask(c: Conn):
	var service := TCPServer.new()
	check(service.listen(port+1,"127.0.0.1")==OK,"a pretend service listens")
	check(c.of(Protocol.S_ENTERED)[0].get("asking")==true,"the client is told that questions are open")
	c.json(["act",1.0,"ask",WHO,"Who are you?"])
	await create_timer(.4).timeout
	check(not service.is_connection_available(),"no question outside a conversation")
	# Walk to them from the pier: travelers arrive a little apart, so steer by the
	# snapshot.
	var number := 1.0
	var steps := 0
	for i in 1800:
		steps = i
		var away: Vector2 = Residents.PEOPLE[WHO].place-place(c.of(Protocol.S_PICTURE).back(),"Ember")
		# Right up to her: in the evening somebody else sits a step west of the
		# font, and whoever is nearest is the one who answers.
		if away.length()<1.0:
			break
		c.raw(Protocol.steer_bytes(i+1,away.normalized(),true),Protocol.CH_STEER)
		await physics_frame
	for verb in ["halt","meet"]:
		number += 1
		c.json(["act",number,verb,WHO,""])
	await wait(func(): return c.of(Protocol.S_RECORD).any(func(r): return r[2].has("message") and r[3]==WHO))
	var greeted: bool = c.of(Protocol.S_RECORD).any(func(r): return r[2].has("message") and r[3]==WHO)
	if not greeted:
		print("After %d steps at %s; Sella is at %s" % [steps,place(c.of(Protocol.S_PICTURE).back(),"Ember"),Residents.PEOPLE[WHO].place])
	check(greeted,"Sella greets")
	c.json(["act",number+1,"ask",WHO,"Is Ember a good name?"])
	await wait(func(): return service.is_connection_available())
	var body := await answer(service,"It keeps a night warm.")
	check("a traveller" in body and not "Ember" in body,"the traveller's name stays home")
	await wait(func(): return c.of(Protocol.S_RECORD).any(func(r): return r[2].get("message")=="It keeps a night warm."))
	check(c.of(Protocol.S_RECORD).any(func(r): return r[2].get("message")=="It keeps a night warm." and r[3]==WHO),"and the answer comes back")
	c.json(["act",number+2,"bye","",""])
	service.stop()
	# Whoever asks to be moved where the host has not allowed it stays where they are (0.106).
	var here := place(c.of(Protocol.S_PICTURE).back(),"Ember")
	c.json(["act",number+3,"goto",FORT,""])
	var seen: int = c.of(Protocol.S_PICTURE).size()
	await wait(func(): return c.of(Protocol.S_PICTURE).size()>seen+20)
	check(here.is_finite() and here.distance_to(place(c.of(Protocol.S_PICTURE).back(),"Ember"))<1.0,"a client that asks to teleport is not moved")
	# Nor does one do anything that asks for what a game master may do (0.110, server/gm.gd).
	for pair in [["unhurt","on"],["unseen","on"],["send","3:0 *"],["hour",""],["sky","storm"],["say","I am in charge now."],["away","Ember"],["gm","ash"]]:
		c.json(["gm",pair[0],pair[1]])
	seen = c.of(Protocol.S_PICTURE).size()
	await wait(func(): return c.of(Protocol.S_PICTURE).size()>seen+20)
	check(c.state=="connected" and c.of(Protocol.S_GM).is_empty() and not c.of(Protocol.S_NOTICE).any(func(n): return n[0]=="gm"),"nor is one a game master for asking")

# Fort Rostock, inside: a place on the list of landmarks (data/landmarks.json).
const FORT := "0:3"

# The same server with teleport=true in its server.cfg (tools/online.sh).
func teleported(c: Conn):
	var to: Vector2 = preload("res://content.gd").data("landmarks").groups[0].stops[3][1]
	await wait(func(): return c.of(Protocol.S_PICTURE).size()>3)
	var from := place(c.of(Protocol.S_PICTURE).back(),"Ember")
	c.json(["act",1.0,"goto","0:99",""])
	c.json(["act",2.0,"goto","../../etc",""])
	c.json(["act",3.0,"goto",FORT,""])
	await wait(func(): return place(c.of(Protocol.S_PICTURE).back(),"Ember").distance_to(to)<5)
	check(from.distance_to(to)>1000 and place(c.of(Protocol.S_PICTURE).back(),"Ember").distance_to(to)<5,"where the host allows it they are there at once (from %s)" % from)
	check(c.state=="connected" and c.of(Protocol.S_CLOSE).is_empty(),"and still connected")
	await sent_down(c,to)

# The host's own commands, as the admin tool hands them to a running server, and the gaol
# at Fort Rostock (server/gaol.gd). Nothing a client sends has any part in it.
const Gaol = preload("res://server/gaol.gd")
func command(line: String):
	serial += 1
	var file := data+"/admin/inbox/test%d" % serial
	var out := FileAccess.open(file+".tmp",FileAccess.WRITE)
	out.store_string(line)
	out.close()
	DirAccess.rename_absolute(file+".tmp",file+".cmd")

func sent_down(c: Conn,from: Vector2):
	var at := func() -> Vector2: return place(c.of(Protocol.S_PICTURE).back(),"Ember")
	for verb in ["jail","solitary","free"]:
		c.json(["act",4.0,verb,"Ember","30"])
		c.json([verb,"Ember","30"])
	await wait(func(): return false,1.5)
	check(at.call().distance_to(from)<5,"nobody is jailed by asking for it")
	command("solitary Ember 5 testing the door")
	await wait(func(): return at.call().distance_to(Gaol.place(0))<.5)
	check(at.call().distance_to(Gaol.place(0))<.5,"the host sends somebody to a cell: %s" % at.call())
	check(c.of(Protocol.S_NOTICE).any(func(n): return "5 minutes: testing the door" in str(n)),"and they are told for how long and why")
	c.json(["act",5.0,"goto",FORT,""])
	await wait(func(): return false,2)
	check(at.call().distance_to(Gaol.place(0))<.5,"and can't leave as they could before")
	check(FileAccess.file_exists(data+"/gaol.json"),"and it is written down")
	command("free Ember")
	await wait(func(): return at.call().distance_to(from)<5)
	check(at.call().distance_to(from)<5,"and the host lets them out again, where they were: %s" % at.call())
	check(c.state=="connected" and c.of(Protocol.S_CLOSE).is_empty(),"connected all the while")

# Where a traveller stands, from the raw snapshot (Protocol.put_row).
func place(b: PackedByteArray,_who: String) -> Vector2:
	return Vector2(b.decode_float(10),b.decode_float(14)) if b.size()>18 and b[5]&1 else Vector2.INF

func answer(service: TCPServer,words: String) -> String:
	var s := service.take_connection()
	if not s:
		return ""
	var got := PackedByteArray()
	var until := Time.get_ticks_msec()+4000
	while Time.get_ticks_msec()<until:
		s.poll()
		if s.get_available_bytes()>0:
			got.append_array(s.get_data(s.get_available_bytes())[1])
		var text := got.get_string_from_utf8()
		var split := text.find("\r\n\r\n")
		if split>0 and JSON.new().parse(text.substr(split+4))==OK:
			break
		await process_frame
	var reply := JSON.stringify({"type":"message","stop_reason":"end_turn","content":[{"type":"text","text":words}]}).to_utf8_buffer()
	s.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % reply.size()).to_utf8_buffer()+reply)
	s.disconnect_from_host()
	return got.get_string_from_utf8()

# After a server restart, accounts, travelers and position persist.
func second():
	# Straight back in, with no password, and more often than anybody may try one.
	var token := FileAccess.get_file_as_string(data+"/token.txt")
	var back := 0
	for i in 45:
		var again: Array = await attempt({"op":"resume","token":token})
		back += int(again[1].get("op")=="accepted" and again[1].get("token")==token)
		again[0].shut()
	check(token.length()==64 and back==45,"back in after a restart without a password (%d of 45)" % back)
	check(not token in FileAccess.get_file_as_string(data+"/sessions.json"),"the server never writes a token down")
	var r: Array = await attempt({"op":"login","account":"ash","password":"embers in the grate"})
	check(r[1].get("op")=="accepted","account survives restart")
	var c: Conn = r[0]
	check(c.last_auth("welcome").get("teleport")==true,"the welcome says that everybody can teleport here")
	c.complete()
	await wait(func(): return c.of(Protocol.S_CHARACTERS).size()>0)
	var list = c.of(Protocol.S_CHARACTERS).back().characters
	check(list.size()==1 and list[0].name=="Ember","traveler survives restart")
	c.json(["enter","Ember"])
	await wait(func(): return c.of(Protocol.S_ENTERED).size()>0)
	forecast(c,"the same weather after a restart")
	one_sky(c,"the sky after a restart")
	await teleported(c)
	c.shut()
