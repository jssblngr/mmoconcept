extends RefCounted

# One way into the server: a UDP port of its own, with a thread that looks after
# whoever came in by it (server/doors.gd has them all). It does the encryption,
# listens, sends, and composes what its people are told of each round (picture.gd),
# while the world goes on.
#
# Why several, and why not Godot's own multiplayer on this end: the engine's
# encrypted socket goes through every client it has for each packet that comes
# in, so its work grows with the square of how many there are. A bare server
# with 400 of them on one socket, sixty packets a second each, was past
# keeping up on a 2.1 GHz core; four doors with 100 each took half a core together
# (docs/multiplayer.md). To a client nothing is different: it speaks Godot's
# SceneMultiplayer over ENet as before, and this end answers in kind.
#
# Everything below "the thread" runs there and nowhere else. The two sides hand
# each other whole lists under the lock and share nothing else but finished boards.
const Protocol = preload("res://protocol.gd")
const Picture = preload("res://picture.gd")

# How SceneMultiplayer and ENetMultiplayerPeer write (Godot 4.7,
# modules/multiplayer/scene_multiplayer.h and modules/enet): the first byte says
# what a message is, and channels of one's own come after two of theirs.
const RAW := 3
const SYSTEM := 7
const KIND := 7
const AUTH := 0
const OWN_CHANNELS := 1
const RELIABLE := ENetPacketPeer.FLAG_RELIABLE
const UNRELIABLE := ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT      # and in order

const REST := 1500           # microseconds between one look and the next
const AT_MOST := 4000        # messages taken in at one look
const LET_IN := 30000        # ms for somebody to sign in
const STEERS := 90.0         # messages a second anybody may send about where they go,
const SAVED := 120.0         # and as many as this at once

class Link:
	var number := 0
	var peer: ENetPacketPeer
	var since := 0
	var ours := false        # we have let them in
	var theirs := false      # and they have said that they know
	var gone := false        # sent away, and not to be told anything more
	var budget := SAVED
	var filled := 0
	var strikes := 0
	var steers := []         # since the world last asked: [sequence, heading, active, aim]

var port := 0
var index := 0
var problem := ""
var _host := ENetConnection.new()
var _thread := Thread.new()
var _lock := Mutex.new()
var _closing := false
var _orders := []            # from the world, under the lock
var _heard := []             # for the world, under the lock
var _steered := {}           # number -> steers, likewise
var _busy := 0               # microseconds of work since last asked, likewise
var _skipped := 0            # rounds nobody was told of, for there was no time

# ---------------------------------------------------------------- the world's side

func open(address: String,port_: int,most: int,key: CryptoKey,cert: X509Certificate) -> String:
	port = port_
	if _host.create_host_bound(address,port,most)!=OK:
		return "Cannot listen on UDP %s %d. Is another server running?" % [address,port]
	if _host.dtls_server_setup(TLSOptions.server(key,cert))!=OK:
		_host.destroy()
		return "Cannot enable encryption."
	return ""

func start():
	_thread.start(_run,Thread.PRIORITY_HIGH)

func order(what: Array):
	_lock.lock()
	_orders.append_array(what)
	_lock.unlock()

# What has come in: [messages in the order they came, where people steer].
func collect() -> Array:
	_lock.lock()
	var out := [_heard,_steered]
	_heard = []
	_steered = {}
	_lock.unlock()
	return out

# [microseconds of work, rounds skipped] since this was last asked.
func effort() -> Array:
	_lock.lock()
	var out := [_busy,_skipped]
	_busy = 0
	_skipped = 0
	_lock.unlock()
	return out

func close():
	if _thread.is_started():
		_lock.lock()
		_closing = true
		_lock.unlock()
		_thread.wait_to_finish()

# ---------------------------------------------------------------- the thread

var links := {}              # number -> Link
var by_peer := {}            # ENetPacketPeer -> Link
var ids := {}                # what clients call themselves -> true
var count := 0
var news := []               # what the world is to hear of this look
var told_delays := 0

func _run():
	var over := false
	while not over:
		var began := Time.get_ticks_usec()
		_lock.lock()
		var orders := _orders
		_orders = []
		over = _closing
		_lock.unlock()
		obey(orders)
		listen()
		mind(began/1000)
		var steered := []
		for link: Link in links.values():
			if link.steers:
				steered.append([link.number,link.steers])
				link.steers = []
		var took := Time.get_ticks_usec()-began
		_lock.lock()
		_heard.append_array(news)
		for pair: Array in steered:
			if _steered.has(pair[0]):
				_steered[pair[0]].append_array(pair[1])
			else:
				_steered[pair[0]] = pair[1]
		_busy += took
		_lock.unlock()
		news = []
		if not over:
			OS.delay_usec(REST)
	# What was still to be said has gone out; let it arrive. Then nobody is left to
	# find out for themselves that there is no server.
	for i in 20:
		_host.service(0)
		OS.delay_msec(5)
	for link: Link in links.values():
		link.peer.peer_disconnect_now()
	_host.flush()
	_host.destroy()

func obey(orders: Array):
	# With several rounds waiting only the newest is worth telling.
	var newest := -1
	for i in orders.size():
		if orders[i][0]=="round":
			newest = i
	var any := false
	for i in orders.size():
		var o: Array = orders[i]
		if o[0]=="round":
			if i==newest:
				tell(o[1],o[2])
			else:
				_skipped += 1
			any = true
			continue
		var link: Link = links.get(o[1])
		if link==null or link.gone:
			continue
		any = true
		match o[0]:
			"send":
				say(link,o[3],PackedByteArray([RAW])+o[2],o[4])
			"auth":
				if not link.ours:
					say(link,0,PackedByteArray([SYSTEM,AUTH])+o[2],RELIABLE)
			"let in":
				if not link.ours:
					link.ours = true
					say(link,0,PackedByteArray([SYSTEM,AUTH]),RELIABLE)
					if link.theirs:
						news.append(["in",link.number])
			"send away":
				link.gone = true
				link.peer.peer_disconnect()
	if any:
		_host.flush()

func say(link: Link,channel: int,bytes: PackedByteArray,how: int):
	if link.peer.get_state()==ENetPacketPeer.STATE_CONNECTED:
		link.peer.send(channel,bytes,how)

# One round: what each of these is to be told of whoever and whatever is about.
func tell(board: Picture.Board,letters: Array):
	var kept := {}
	const LOOKS := Protocol.CH_RELIABLE
	const MOVES := Protocol.CH_SNAPSHOT+OWN_CHANNELS
	for pair: Array in letters:
		var link: Link = links.get(pair[0])
		if link==null or link.gone:
			continue
		var letter: Picture.Letter = pair[1]
		var parts := Picture.compose(letter,board,kept)
		if letter.reader.strangers:
			for cards in Picture.looks(letter.reader.strangers):
				say(link,LOOKS,PackedByteArray([RAW])+cards,RELIABLE)
			letter.reader.strangers = []
		for part in parts:
			say(link,MOVES,PackedByteArray([RAW])+part,UNRELIABLE)

func listen():
	for i in AT_MOST:
		var event := _host.service(0)
		var peer: ENetPacketPeer = event[1]
		match event[0]:
			ENetConnection.EVENT_NONE:
				return
			ENetConnection.EVENT_ERROR:
				return
			ENetConnection.EVENT_CONNECT:
				welcome(peer,event[2])
			ENetConnection.EVENT_DISCONNECT:
				farewell(by_peer.get(peer))
			ENetConnection.EVENT_RECEIVE:
				var bytes := peer.get_packet()
				var link: Link = by_peer.get(peer)
				if link and not link.gone:
					hear(link,bytes)

func welcome(peer: ENetPacketPeer,id: int):
	# As Godot does: whoever calls themselves nothing, or what another does, is
	# up to something.
	if id<2 or ids.has(id):
		peer.reset()
		return
	steady(peer)
	count += 1
	var link := Link.new()
	link.number = count*Protocol.MOST_DOORS+index
	link.peer = peer
	link.since = Time.get_ticks_msec()
	link.filled = Time.get_ticks_usec()
	peer.set_meta("id",id)
	ids[id] = true
	links[link.number] = link
	by_peer[peer] = link
	news.append(["knock",link.number,peer.get_remote_address()])

# Whoever's game runs slowly for a moment answers late, as when somebody in armour comes
# into sight and has to be loaded. ENet takes that for a crowded line and leaves out more
# and more of what may be lost, sometimes nearly all of it for many seconds, and always
# the same things: one friend is gone while the rest goes on (tests/stall.gd). How much is
# told is settled in picture.gd (BUDGET), so nothing is held back here.
static func steady(peer: ENetPacketPeer):
	peer.throttle_configure(5000,2,0)

func farewell(link: Link):
	if link==null:
		return
	links.erase(link.number)
	by_peer.erase(link.peer)
	ids.erase(link.peer.get_meta("id"))
	news.append(["out" if link.ours and link.theirs else "turned away",link.number])

func hear(link: Link,bytes: PackedByteArray):
	if bytes.is_empty():
		return
	var kind := bytes[0]&KIND
	if not (link.ours and link.theirs):
		if kind!=SYSTEM or bytes.size()<2 or bytes[1]!=AUTH:
			return
		if bytes.size()>2:
			news.append(["auth",link.number,bytes.slice(2)])
		else:
			link.theirs = true
			if link.ours:
				news.append(["in",link.number])
		return
	if kind!=RAW or bytes.size()<2:
		return
	if bytes[1]!=Protocol.C_STEER or bytes.size()>Protocol.MAX_CLIENT_BYTES:
		news.append(["said",link.number,bytes.slice(1)])
		return
	# By far the most of what comes in. The world gets it read and counted.
	var now := Time.get_ticks_usec()
	link.budget = minf(SAVED,link.budget+STEERS*(now-link.filled)/1000000.0)
	link.filled = now
	var steer := Protocol.read_steer(bytes.slice(1)) if link.budget>=1 else []
	if steer.is_empty():
		news.append(["strike",link.number])
		return
	link.budget -= 1
	link.steers.append(steer)

# Now and then: whoever takes too long to sign in, and how far off everybody is.
func mind(now: int):
	if now-told_delays<1000:
		return
	told_delays = now
	var delays := {}
	for link: Link in links.values():
		if link.ours and link.theirs:
			delays[link.number] = link.peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)/1000.0
		elif now-link.since>LET_IN and not link.gone:
			link.gone = true
			link.peer.peer_disconnect()
	news.append(["delays",delays])
