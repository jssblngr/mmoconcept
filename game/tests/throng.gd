extends SceneTree

# A crowd on a real server (tools/throng.sh): how many people one server holds.
# Three jobs, by the first word after --:
#   prepare  writes a disposable world with accounts and landed travellers
#   play     signs in a share of them over DTLS and steers them, 60 times a
#            second as a client does, then says what reached them
# data=DIR port=N many=100 way=mixed|crowd|apart part=0 parts=1 seconds=20
const Protocol = preload("res://protocol.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Vault = preload("res://server/vault.gd")
const PASSWORD := "a-long-disposable-one"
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
	return "Bot"+char(97+i/26)+char(97+i%26)

# mixed: three in ten in Pebblewick and the rest in parties of five on the
# frontier. crowd: everybody in one place. apart: everybody by themselves.
static func spot(way: String,i: int,many: int) -> Vector2:
	if way=="crowd":
		return Motion.START+Vector2((i%10-5)*1.6,(i/10-5)*1.6)
	if way=="apart":
		return Vector2(1100+(i%10)*330,2700+(i/10)*330)
	var home := many*3/10
	if i<home:
		return Motion.START+Vector2((i%7-3)*2.5,(i/7-3)*2.5)
	var party := (i-home)/5
	return Vector2(1300+(party%4)*700,3000+(party/4)*650)+Vector2.from_angle((i-home)%5*TAU/5)*3

func prepare():
	var vault := Vault.new(given.data)
	if vault.prepare() or vault.load_all():
		printerr("ERROR: no storage")
		return
	vault.iterations = 10000
	var world := World.new(Motion.new(),vault.characters_dir())
	var hashed := vault.new_hash(PASSWORD)
	var many := int(given.many)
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
		g.fight.motion.point = g.fight.motion.resume(spot(given.way,i,many))
		g.book.save()
	print("Prepared %d travellers, %s" % [many,given.way])

class Bot:
	var tree: SceneTree
	var node := Node.new()
	var mp: SceneMultiplayer
	var number := 0
	var who := ""
	var port := 0
	var said := {}
	var entered := false
	var lost := false
	var heard := PackedInt64Array()     # when each snapshot came
	var first := 0                      # the server's tick in the first and last of them
	var last := 0
	var bytes := 0
	var biggest := 0
	var sequence := 0

	func open():
		said = {}
		lost = false
		if node.get_parent()==null:
			node.name = who
			tree.root.add_child(node)
		mp = SceneMultiplayer.new()
		mp.root_path = node.get_path()
		tree.set_multiplayer(mp,node.get_path())
		mp.auth_timeout = 25
		mp.auth_callback = func(_id,b):
			var a := Protocol.read_auth(b)
			said[a.get("op","")] = a
		mp.peer_authenticating.connect(func(_id): mp.send_auth(1,Protocol.auth_bytes({"op":"hello","protocol":Protocol.PROTOCOL,"version":Protocol.version(),"map":Protocol.map_digest()})))
		mp.connection_failed.connect(func(): lost = true)
		mp.server_disconnected.connect(func(): lost = true)
		mp.peer_packet.connect(func(_id,b): hear(b))
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1",port)
		peer.host.dtls_client_setup(Protocol.CERT_NAME,TLSOptions.client_unsafe())
		mp.multiplayer_peer = peer

	func hear(b: PackedByteArray):
		bytes += b.size()
		if b[0]==Protocol.S_ENTERED:
			entered = true
		elif b[0]==Protocol.S_PICTURE:
			biggest = maxi(biggest,b.size())
			if b[5]&1==0:
				return               # only a part of one
			heard.append(Time.get_ticks_usec())
			last = b.decode_u32(1)
			if not first:
				first = last
			biggest = maxi(biggest,b.size())

	func steer(at: int):
		sequence += 1
		# Party members keep more or less together; some stand about in town.
		var way := Vector2.RIGHT.rotated(at*.01+number/5)
		mp.send_bytes(Protocol.steer_bytes(sequence,way,at/240%4!=number%4),1,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,Protocol.CH_STEER)

func until(test: Callable,seconds: float) -> bool:
	var end := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<end:
		if test.call():
			return true
		await process_frame
	return false

func play():
	var bots: Array[Bot] = []
	var many := int(given.many)
	for i in range(int(given.part),many,int(given.parts)):
		var b := Bot.new()
		b.tree = self
		b.number = i
		b.who = called(i)
		b.port = int(given.port)
		bots.append(b)
	for b in bots:
		# One address may only try one password at a time, so they take turns.
		for attempt in 60:
			b.open()
			await until(func(): return b.said.has("welcome") or b.lost,10)
			if b.said.has("welcome"):
				b.mp.send_auth(1,Protocol.auth_bytes({"op":"login","account":b.who.to_lower(),"password":PASSWORD}))
				await until(func(): return b.said.has("accepted") or b.said.has("denied") or b.lost,10)
			if b.said.has("accepted"):
				break
			b.mp.multiplayer_peer.close()
			await create_timer(.15+.1*int(given.part)).timeout
		if not b.said.has("accepted"):
			printerr("ERROR: %s was not let in: %s" % [b.who,b.said])
			quit(1)
			return
		b.mp.complete_auth(1)
		await create_timer(.05).timeout
		b.mp.send_bytes(Protocol.json_bytes(["enter",b.who]),1,MultiplayerPeer.TRANSFER_MODE_RELIABLE,Protocol.CH_RELIABLE)
	if not await until(func(): return bots.all(func(b): return b.entered),20):
		printerr("ERROR: %d of %d entered" % [bots.filter(func(b): return b.entered).size(),bots.size()])
	# Wait for the other shares of the crowd, then measure everybody at once.
	var ready := FileAccess.open(given.data+"/in%s" % given.part,FileAccess.WRITE)
	ready.close()
	var at := 0
	while not range(int(given.parts)).all(func(k): return FileAccess.file_exists(given.data+"/in%d" % k)):
		at += 1
		for b in bots:
			b.steer(at)
		await physics_frame
	for k in 180+int(given.seconds)*60:
		if k==180:
			for b in bots:
				b.heard.clear()
				b.first = 0
				b.bytes = 0
				b.biggest = 0
		at += 1
		for b in bots:
			b.steer(at)
		await physics_frame
	var gaps := []
	var ticks := 0.0
	var bytes := 0
	var dropped := 0
	var biggest := 0
	for b in bots:
		dropped += int(b.lost)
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
		print("Heard by %d: world runs at %.1f of 60 ticks a second · %.1f pictures a second each · gap between them 50 ms wanted, middle %.0f, 95 in 100 under %.0f, 99 under %.0f · %.1f kB/s each · largest %d bytes" % [
			bots.size(),ticks,gaps.size()/float(bots.size())/float(given.seconds),gaps[gaps.size()/2],gaps[gaps.size()*95/100],gaps[gaps.size()*99/100],bytes/1000.0/bots.size()/float(given.seconds),biggest])
	quit(1 if dropped or gaps.is_empty() else 0)
