extends SceneTree

# 0.43: open questions (muse.gd) against a pretend service on this computer.
# Never contacts a real one, and needs no key.
const Muse = preload("res://muse.gd")
const Residents = preload("res://residents.gd")
var failures := 0
var server := TCPServer.new()
var port := 0
var peers := []
var requests := []          # [headers text, body]
var answer := [200,{},""]   # status, extra headers, body
var notes := []

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func serve():
	if server.is_connection_available():
		peers.append([server.take_connection(),PackedByteArray()])
	for p in peers.duplicate():
		p[0].poll()
		if p[0].get_status()!=StreamPeerTCP.STATUS_CONNECTED:
			peers.erase(p)
			continue
		if p[0].get_available_bytes()>0:
			p[1].append_array(p[0].get_data(p[0].get_available_bytes())[1])
		var text: String = p[1].get_string_from_utf8()
		var split := text.find("\r\n\r\n")
		if split<0:
			continue
		var length := 0
		for line in text.left(split).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = int(line.get_slice(":",1))
		if text.to_utf8_buffer().size()-text.left(split+4).to_utf8_buffer().size()<length:
			continue
		requests.append([text.left(split),JSON.parse_string(text.substr(split+4))])
		if answer[0]>0:
			var body: PackedByteArray = answer[2].to_utf8_buffer()
			var head := "HTTP/1.1 %d X\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n" % [answer[0],body.size()]
			for h in answer[1]:
				head += "%s: %s\r\n" % [h,answer[1][h]]
			p[0].put_data((head+"\r\n").to_utf8_buffer()+body)
		p[0].disconnect_from_host()
		peers.erase(p)

func message(text: String,stop:="end_turn") -> String:
	return JSON.stringify({"type":"message","stop_reason":stop,"content":[{"type":"thinking","thinking":"secret thoughts"},{"type":"text","text":text}]})

func write(values: Dictionary) -> String:
	var path := "user://voices-test.cfg"
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("voices",k,values[k])
	cfg.save(path)
	return path

func asked(muse,who: String,id: String,question: String,names:=[]) -> String:
	var got := []
	muse.ask(who,id,question,20.0,names,func(line): got.append(line))
	var until := Time.get_ticks_msec()+6000
	while got.is_empty() and Time.get_ticks_msec()<until:
		serve()
		await process_frame
	check(got.size()==1,"exactly one answer to: "+question)
	return got[0] if got else "?"

func fresh(values: Dictionary):
	var muse = Muse.new()
	root.add_child(muse)
	muse.report = func(line): notes.append(line)
	muse.configure(write(values))
	return muse

func run():
	for i in 20:
		port = 41000+randi()%9000
		if server.listen(port,"127.0.0.1")==OK:
			break
	var url := "http://127.0.0.1:%d/v1/messages" % port
	var on := {"enabled":true,"key":"test-key-123","url":url}
	# Off unless asked for, and an example is left to fill in.
	var path := "user://voices-new.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var muse = Muse.new()
	root.add_child(muse)
	muse.configure(path)
	check(not muse.enabled and muse.problem=="" and FileAccess.file_exists(path),"off by default, with an example")
	muse.configure(path)
	check(not muse.enabled and muse.problem=="","the example reads back, still off")
	muse.free()
	for bad in [{"enabled":true,"url":"http://example.com/v1/messages","key":"k"},{"enabled":true},{"enabled":true,"key":"a\nb","url":url},{"enabled":"yes"},{"enabled":true,"key":"k","url":url,"per_day":0}]:
		muse = fresh(bad)
		check(not muse.enabled and muse.problem!="","refused: %s" % [bad])
		muse.free()
	check(not Muse.safe_url("http://127.0.0.1.example.com/") and not Muse.safe_url("http://localhost@example.com/") and Muse.safe_url("http://localhost:11434/v1/messages"),"a key never leaves in the clear")
	# An answer.
	muse = fresh(on)
	check(muse.enabled,"on")
	answer = [200,{},message("“Fish, *mostly*.\nAnd rope.”")]
	var line: String = await asked(muse,"Mara","quay","What did Bo and mara catch?",["Mara","Bo"])
	check(line=="Fish, mostly. And rope.","tidied: "+line)
	var sent: Array = requests.back()
	check("x-api-key: test-key-123" in sent[0].to_lower(),"the key goes in its header")
	check(not "test-key" in JSON.stringify(sent[1]),"and nowhere else")
	check(not "Mara" in JSON.stringify(sent[1]) and not "Bo " in sent[1].messages[0].content and "a traveller" in sent[1].messages[0].content,"no traveller's name is sent: "+sent[1].messages[0].content)
	check("Tarn" in sent[1].system and Residents.PEOPLE.quay.hello in sent[1].system,"in Tarn's voice")
	check(sent[1].model==Muse.DEFAULTS.model and sent[1].output_config.effort=="low" and not sent[1].has("fallbacks"),"only plain settings to another service")
	# The next question carries the conversation; another resident starts afresh.
	line = await asked(muse,"Mara","quay","And the rope?")
	check(requests.back()[1].messages.size()==3 and requests.back()[1].messages[1].role=="assistant","a conversation is remembered")
	line = await asked(muse,"Mara","host","And the rope?")
	check(requests.back()[1].messages.size()==1,"but not told to someone else")
	muse.forget("Mara")
	check(muse.pasts.is_empty(),"and forgotten after")
	# Long, cut short, refused, or nonsense.
	answer = [200,{},message("This is a sentence that goes on. ".repeat(20))]
	line = await asked(muse,"Mara","host","Go on?")
	check(line.length()<=Muse.SAID and line.ends_with("."),"cut at a sentence (%d)" % line.length())
	answer = [200,{},message("I can’t","refusal")]
	check(await asked(muse,"Mara","host","Rude?")=="","a refusal is not shown")
	answer = [200,{},message("Half a","max_tokens")]
	check(await asked(muse,"Mara","host","Long?")=="","nor half an answer")
	answer = [200,{},"not json"]
	check(await asked(muse,"Mara","host","Odd?")=="" and muse.enabled,"nor nonsense")
	# It waits a while after trouble, and does not ask again meanwhile.
	var before := requests.size()
	check(await asked(muse,"Mara","host","Now?")=="" and requests.size()==before,"it rests after trouble")
	muse.rest_until = 0
	answer = [429,{"Retry-After":"120"},"{\"error\":{\"type\":\"rate_limit_error\"}}"]
	await asked(muse,"Mara","host","Busy?")
	check(muse.enabled and muse.rest_until>Time.get_ticks_msec()+100000,"as long as it is told to")
	muse.rest_until = 0
	answer = [302,{"Location":"http://127.0.0.1:%d/elsewhere" % port},""]
	before = requests.size()
	check(await asked(muse,"Mara","host","Where?")=="" and requests.size()==before+1,"never follows elsewhere with the key")
	muse.free()
	muse = fresh(on)
	answer = [401,{},"{\"error\":{\"type\":\"authentication_error\",\"message\":\"bad test-key-123\"}}"]
	await asked(muse,"Mara","host","Key?")
	check(not muse.enabled,"a refused key turns it off")
	check(not notes.any(func(n): return "test-key" in n or "Key?" in n),"no key or question in the notes: %s" % [notes])
	muse.free()
	# Limits.
	on.per_traveller_per_hour = 2
	on.per_day = 3
	muse = fresh(on)
	answer = [200,{},message("Aye.")]
	before = requests.size()
	for i in 4:
		await asked(muse,"Mara","host","One?")
	check(requests.size()==before+2,"two each")
	await asked(muse,"Bo","host","One?")
	await asked(muse,"Bo","host","Two?")
	check(requests.size()==before+3,"three in all")
	muse.free()
	for id in Residents.PEOPLE:
		var card := Muse.character(id,12.0)
		check(card.length()<9000 and not "%s" in card and not "{" in card,"a card for "+id)
	check(not "requires" in Muse.character("mauler",12.0) and Muse.tidy("a\u0007b"+"x".repeat(300)).length()<=Muse.ASKED,"tidy")
	server.stop()
	print(Muse.character("quay",20.0).left(1500))
	print("Muse failures ",failures)
	quit(1 if failures else 0)
