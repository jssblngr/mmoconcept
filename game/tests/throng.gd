extends SceneTree

# A crowd on a real server (tools/throng.sh): how many people one server holds.
# Three jobs, by the first word after --:
#   prepare  writes a disposable world with accounts and landed travellers
#   play     signs in a share of them over DTLS and steers them, 60 times a
#            second as a client does, then says what reached them
# way  mixed: three in ten in Pebblewick, half of them walking, and the rest in
#      parties of five among creatures, who hunt, mend and get up again.
#      crowd: everybody in one place. hunt: everybody in parties.
# The bots say how late they were themselves: when they are, the computer they
# share with the server is what has run out, and not the server.
# data=DIR port=N many=100 way=mixed|crowd|hunt part=0 parts=1 seconds=20
const Protocol = preload("res://protocol.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Vault = preload("res://server/vault.gd")
const Album = preload("res://album.gd")
const Training = preload("res://training.gd")
const Weigh = preload("res://tests/weigh.gd")
const Balance = preload("res://tests/balance.gd")
const PASSWORD := "a-long-disposable-one"
const AT_ONCE := 12          # how many of each share come in side by side
var given := {"data":"","port":"0","many":"100","way":"mixed","part":"0","parts":"1","seconds":"20"}

func _initialize():
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	if not given.data.begins_with("/tmp/"):
		printerr("ERROR: only in disposable storage under /tmp")
		quit(2)
		return
	if "prepare" in args:
		prepare()
		quit()
	else:
		Engine.max_fps = 60
		play.call_deferred()

static func called(i: int) -> String:
	return Weigh.called(i)

func prepare():
	var vault := Vault.new(given.data)
	if vault.prepare() or vault.load_all():
		printerr("ERROR: no storage")
		return
	vault.iterations = 20000     # as a development server has it, or each would be hashed again
	var world := World.new(Motion.new(),vault.characters_dir())
	var hashed := vault.new_hash(PASSWORD)
	var many := int(given.many)
	var home := many*3/10 if given.way=="mixed" else many if given.way=="crowd" else 0
	var dens: Array = world.habitat.motion.map.dens.filter(func(d): return d.creature in Weigh.KINDS and d.at.y>1200 and d.at.y<8000)
	var teams := ceili((many-home)/5.0)
	for i in many:
		var who := called(i)
		var account := vault.create_account(who.to_lower(),who,hashed)
		if not world.create(who,account.id):
			printerr("ERROR: could not write "+who)
			return
		var g = world.passenger(who,account.id)
		if not world.land(g,World.Wardrobe.BODIES[i%14]):
			printerr("ERROR: could not land "+who)
			return
		var town := i<home
		var across := maxi(1,ceili(sqrt(home)))
		var spot := Motion.START+Vector2((i%across-across/2)*2.0,(i/across-across/2)*2.0)
		var place := (i-home)%5
		if not town:
			spot = dens[(i-home)/5*dens.size()/teams].at+Vector2(-9,0)+Vector2.from_angle(place*TAU/5)*1.6
		var role := "Healer" if (i%2==1 if town else place==4) else "Fighter"
		g.book.profession = role
		g.book.stone = role=="Healer"
		var lessons := Balance.spread(role,"even",60)
		for skill in lessons:
			g.book.lessons[skill] = Training.threshold(int(lessons[skill]))
			g.book.practice += g.book.lessons[skill]
		g.book.apply_training()
		g.fight.player.health = g.fight.player.vitality
		g.fight.motion.point = g.fight.motion.resume(spot)
		g.book.save()
	print("Prepared %d travellers, %s" % [many,given.way])

class Bot:
	var tree: SceneTree
	var node := Node.new()
	var mp: SceneMultiplayer
	var number := 0
	var who := ""
	var town := false
	var healer := false
	var port := 0
	var door := 0
	var said := {}
	var entered := false
	var lost := false
	var heard := PackedInt64Array()     # when each picture came
	var first := 0                      # the server's tick in the first and last of them
	var last := 0
	var bytes := 0
	var biggest := 0
	var sequence := 0
	var album := Album.new()
	var places: Dictionary
	var way := Vector2.RIGHT
	var stands := false
	var asked := 0
	var fell := 0
	var fights := 0

	func open():
		said = {}
		lost = false
		if node.get_parent()==null:
			node.name = who
			tree.root.add_child(node)
		mp = SceneMultiplayer.new()
		mp.root_path = node.get_path()
		tree.set_multiplayer(mp,node.get_path())
		mp.auth_timeout = 40
		mp.auth_callback = func(_id,b):
			var a := Protocol.read_auth(b)
			said[a.get("op","")] = a
		mp.peer_authenticating.connect(func(_id): mp.send_auth(1,Protocol.auth_bytes({"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version(),"map":Protocol.map_digest(),"sent":door>0})))
		mp.connection_failed.connect(func(): lost = true)
		mp.server_disconnected.connect(func(): lost = true)
		mp.peer_packet.connect(func(_id,b): hear(b))
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1",door if door else port)
		peer.host.dtls_client_setup(Protocol.CERT_NAME,TLSOptions.client_unsafe())
		mp.multiplayer_peer = peer

	func hear(b: PackedByteArray):
		bytes += b.size()
		if b[0]==Protocol.S_ENTERED:
			entered = true
		elif b[0]==Protocol.S_NOTICE and number==0:
			print("Told: ",Protocol.read_message(b)[1])     # by the host (tools/hosting/inside.sh)
		elif b[0]==Protocol.S_LOOKS:
			if not town:
				album.learn(b)
		elif b[0]==Protocol.S_PICTURE:
			biggest = maxi(biggest,b.size())
			# Whoever hunts looks about them four times a second, which is often
			# enough to go after something. To look at all of it would be a client.
			var main := b[5]&1!=0
			if not town and (heard.size()+number)%5==0:
				var frame := album.take(b,places,who)
				if frame:
					choose(frame)
			if not main:
				return               # only a part of one
			heard.append(Time.get_ticks_usec())
			last = b.decode_u32(1)
			if not first:
				first = last

	# Where to: at the nearest creature, or for a Healer to whoever is worst hurt.
	func choose(frame: Array):
		var me: Array = frame[1][who]
		var here: Vector2 = me[0]
		if me[3]<=0:
			fell += 1
			asked += 1
			mp.send_bytes(Protocol.json_bytes(["act",asked,"return","",""]),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,Protocol.CH_RELIABLE)
			return
		if healer:
			var worst := 85.0
			var to := Vector2.INF
			for name_tag in frame[1]:
				var row: Array = frame[1][name_tag]
				if name_tag!=who and row[3]<worst and row[0].distance_to(here)<25:
					worst = row[3]
					to = row[0]
			if to.is_finite():
				way = here.direction_to(to)
				stands = false
				return
		var nearest := 34.0
		for i in frame[11]:
			var there := Vector2(frame[2][i*11],frame[2][i*11+1])
			if frame[2][i*11+4]>0 and there.distance_to(here)<nearest:
				nearest = there.distance_to(here)
				way = here.direction_to(there)
		stands = nearest>=34.0 and number%3==0
		fights += int(nearest<3)

	func steer(at: int):
		sequence += 1
		if town:
			# Half stand about. The rest go round and stop now and then.
			way = Vector2.RIGHT.rotated(at*.01+number/5)
			stands = number%2==0 or at/240%4==number%4
		mp.send_bytes(Protocol.steer_bytes(sequence,way,not stands),1,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,Protocol.CH_STEER)

func until(test: Callable,seconds: float) -> bool:
	var end := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<end:
		if test.call():
			return true
		await process_frame
	return false

# Through the first door, on to another if they are shown there, and in.
func come_in(b: Bot,done: Array):
	for attempt in 60:
		b.open()
		await until(func(): return b.said.has("welcome") or b.lost,15)
		if b.said.has("welcome") and b.said.welcome.has("door"):
			b.door = int(b.said.welcome.door)
			b.mp.multiplayer_peer.close()
			b.open()
			await until(func(): return b.said.has("welcome") or b.lost,15)
		if b.said.has("welcome"):
			b.mp.send_auth(1,Protocol.auth_bytes({"op":"login","account":b.who.to_lower(),"password":PASSWORD}))
			await until(func(): return b.said.has("accepted") or b.said.has("denied") or b.lost,20)
		if b.said.has("accepted"):
			break
		b.mp.multiplayer_peer.close()
		b.door = 0
		await create_timer(.2+randf()*.4).timeout
	if not b.said.has("accepted"):
		printerr("ERROR: %s was not let in: %s" % [b.who,b.said])
		done.append(b)
		return
	b.mp.complete_auth(1)
	await create_timer(.05).timeout
	b.mp.send_bytes(Protocol.json_bytes(["enter",b.who]),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,Protocol.CH_RELIABLE)
	await until(func(): return b.entered,20)
	done.append(b)

func play():
	var bots: Array[Bot] = []
	var many := int(given.many)
	var home := many*3/10 if given.way=="mixed" else many if given.way=="crowd" else 0
	var places: Dictionary = preload("res://encounter.gd").new(Motion.new()).roster.places
	for i in range(int(given.part),many,int(given.parts)):
		var b := Bot.new()
		b.tree = self
		b.number = i
		b.town = i<home
		b.healer = (i-home)%5==4 if not b.town else i%2==1
		b.who = called(i)
		b.port = int(given.port)
		b.places = places
		bots.append(b)
	var from := Time.get_ticks_msec()
	var done := []
	var next := 0
	var at := 0
	while done.size()<bots.size():
		while next<bots.size() and next-done.size()<AT_ONCE:
			come_in(bots[next],done)
			next += 1
		at += 1
		for b: Bot in done:
			if b.entered and not b.lost:
				b.steer(at)
		await physics_frame
	var in_: int = bots.filter(func(b): return b.entered).size()
	print("Share %s: %d of %d in after %.0f s" % [given.part,in_,bots.size(),(Time.get_ticks_msec()-from)/1000.0])
	if in_<bots.size():
		printerr("ERROR: %d of %d entered" % [in_,bots.size()])
	# Wait for the other shares of the crowd, then measure everybody at once.
	var ready := FileAccess.open(given.data+"/in%s" % given.part,FileAccess.WRITE)
	ready.close()
	while not range(int(given.parts)).all(func(k): return FileAccess.file_exists(given.data+"/in%d" % k)):
		at += 1
		for b in bots:
			b.steer(at)
		await physics_frame
	var began := 0
	for k in 180+int(given.seconds)*60:
		if k==180:
			began = Time.get_ticks_usec()
			for b in bots:
				b.heard.clear()
				b.first = 0
				b.bytes = 0
				b.biggest = 0
				b.fell = 0
				b.fights = 0
		at += 1
		for b in bots:
			if not b.lost:
				b.steer(at)
		await physics_frame
	var took := (Time.get_ticks_usec()-began)/1000000.0
	var gaps := []
	var ticks := 0.0
	var bytes := 0
	var dropped := 0
	var biggest := 0
	var fell := 0
	var fights := 0
	for b in bots:
		dropped += int(b.lost)
		fell += b.fell
		fights += b.fights
		if b.heard.size()<2:
			continue
		for k in range(1,b.heard.size()):
			gaps.append((b.heard[k]-b.heard[k-1])/1000.0)
		ticks += (b.last-b.first)*1000000.0/(b.heard[-1]-b.heard[0])/bots.size()
		bytes += b.bytes
		biggest = maxi(biggest,b.biggest)
	gaps.sort()
	if gaps.is_empty() or dropped:
		printerr("ERROR: %d of %d lost their connection" % [dropped,bots.size()])
	if gaps:
		print("Heard by %d: world runs at %.1f of 60 ticks a second · %.1f pictures a second each · gap between them 50 ms wanted, middle %.0f, 95 in 100 under %.0f, 99 under %.0f · %.1f kB/s each · largest %d bytes · %d falls · at a creature %.0f%% of the time" % [
			bots.size(),ticks,gaps.size()/float(bots.size())/took,gaps[gaps.size()/2],gaps[gaps.size()*95/100],gaps[gaps.size()*99/100],bytes/1000.0/bots.size()/took,biggest,fell,100.0*fights/maxf(1,bots.size()*took*4)])
		print("The bots themselves ran at %.1f of 60 steps a second%s" % [int(given.seconds)*60/took,"" if int(given.seconds)*60/took>57 else ": THEY were too slow, so this says less than it seems about the server"])
	quit(1 if dropped or gaps.is_empty() else 0)
