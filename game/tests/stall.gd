# A client whose game begins to run slowly still hears of everybody (server/door.gd
# steady). Two ends of ENet on this computer, where nothing is ever lost: first the
# client answers after some 36 ms every time, like a good line to somebody's home, for
# longer than ENet looks back. Then it takes three times as long, as a game does that
# has much to load or to draw.
#   godot --headless -s tests/stall.gd [-- bare]    bare: as ENet does it by itself
extends SceneTree

const Door = preload("res://server/door.gd")
const QUICK := 300           # rounds of 12 ms
const SLOW := 300
var failures := 0

func check(ok,what: String):
	if not ok:
		failures += 1
		printerr("FAIL "+what)

func _initialize():
	var bare := "bare" in OS.get_cmdline_user_args()
	for many: int in [2,4]:
		var port := 41000+OS.get_process_id()%8000+many
		var server := ENetConnection.new()
		var client := ENetConnection.new()
		check(server.create_host_bound("127.0.0.1",port,4,4)==OK and client.create_host(1,4)==OK,"two ends")
		client.connect_to_host("127.0.0.1",port,4)
		var peer: ENetPacketPeer
		var last := {}            # which of them -> the round it was last heard of
		var gap := 0
		var sent := 0
		var came := 0
		var lowest := 32.0
		for round: int in QUICK+SLOW:
			var slow := round>=QUICK
			if peer:
				for k in many:
					var bytes := PackedByteArray()
					bytes.resize(300)
					bytes[0] = k
					bytes.encode_u32(1,round)
					peer.send(0,bytes,Door.UNRELIABLE)
				if round%(12 if slow else 4)==0:
					peer.send(1,PackedByteArray([1]),Door.RELIABLE)
				server.flush()
				lowest = minf(lowest,peer.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE))
			OS.delay_msec(12)         # the way there and back
			for look in 3:
				if round%(12 if slow else 4)==(11 if slow else 3):
					while true:
						var heard := client.service(0)
						if heard[0]==ENetConnection.EVENT_NONE or heard[0]==ENetConnection.EVENT_ERROR:
							break
						if heard[0]!=ENetConnection.EVENT_RECEIVE:
							continue
						var bytes: PackedByteArray = heard[1].get_packet()
						if bytes.size()>4:
							last[bytes[0]] = bytes.decode_u32(1)
							came += int(slow)
					client.flush()
				var event := server.service(0)
				if event[0]==ENetConnection.EVENT_CONNECT:
					peer = event[1]
					peer.throttle_configure(1000,2,2)      # ENet's own way, but for looking back one second and not five
					if not bare:
						Door.steady(peer)
			sent += many if slow else 0
			if slow and round%12==11:
				for k in many:
					gap = maxi(gap,round-last.get(k,0))
		print("%d a round: %d of %d came while the client was slow, one of them silent for %d rounds, throttle at lowest %d of 32" % [many,came,sent,gap,lowest])
		check(came==sent and gap==0 and lowest==32,"with %d a round everything comes to a slow client" % many)
		server.destroy()
		client.destroy()
	print("Stall failures ",failures)
	quit(1 if failures else 0)
