# Listens for the script profiler of another Godot (tools/weigh.sh) and prints
# where its time went. port=N ticks=N top=N
extends SceneTree

func _initialize():
	listen.call_deferred()

func listen():
	var given := {"port":"6123","ticks":"600","top":"45"}
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			given[arg.get_slice("=",0)] = arg.get_slice("=",1)
	var server := TCPServer.new()
	server.listen(int(given.port),"127.0.0.1")
	while not server.is_connection_available():
		await process_frame
	var link := server.take_connection()
	var names := {}
	while true:
		link.poll()
		if link.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
			break
		if link.get_available_bytes()<4:
			await process_frame
			continue
		var said = link.get_var()
		if not said is Array or said.size()<3:
			continue
		if said[0]=="servers:function_signature":
			names[said[2][1]] = said[2][0]
		elif said[0]=="servers:profile_total":
			tell(said[2],names,float(given.ticks),int(given.top))
			break
	quit()

# Per tick: calls, ms of its own, ms with what it calls.
func tell(frame: Array,names: Dictionary,ticks: float,top: int):
	var at: int = 7
	for i in frame[6]:
		at += 2+int(frame[at+1])
	var rows := []
	var total := 0.0
	for i in range(at+1,at+1+int(frame[at]),5):
		rows.append([names.get(frame[i],"?"),frame[i+1]/ticks,frame[i+2]*1000.0/ticks,frame[i+3]*1000.0/ticks])
		total += rows[-1][2]
	rows.sort_custom(func(a,b): return a[2]>b[2])
	print("Per tick, slowed by the measuring itself. In all %.2f ms.\n     calls     own ms   with all it calls" % total)
	for r in rows.slice(0,top):
		var parts: PackedStringArray = r[0].split("::")
		print("%10.1f %10.3f %10.3f  %s:%s %s" % [r[1],r[2],r[3],parts[0].get_file(),parts[1] if parts.size()>1 else "",parts[-1]])
