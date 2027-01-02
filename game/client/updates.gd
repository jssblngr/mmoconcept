extends Node

# Fetches a newer version of the game, as much of it as has changed (0.115).
#
# A server tells which version it runs, and no more than that. Everything else comes from
# the game's own releases page, over HTTPS, at an address written down here. So a server
# can have a player go to another version that has been published, and never to anything
# else. Each release says in update.json which version it follows and what its pack must
# add up to. The packs are laid over the game at the next start (start.gd).

signal changed          # there is something else to show

const Start = preload("res://start.gd")
const RELEASES := "https://github.com/jssblngr/mmoconcept/releases"
const FORM := 1                # of update.json
const MOST := 60               # versions in one go
const TOO_MUCH := 600000000    # bytes: then the whole game is the better download
const STALL := 30.0            # seconds without a byte

# "" nothing · asking, fetching, done · back (the server's is older) · whole (can't be
# fetched piecemeal) · broken (fetched before, but it wouldn't start) · stuck (try again)
# same (called what ours is, and isn't) · store (a phone, where Apple brings it)
var state := ""
var must := true         # whether they can't play without it
var to := ""
var got := 0
var all := 0
var why := ""
var source := RELEASES
var _asking: HTTPRequest
var _before := 0         # bytes of the packs already fetched
var _quiet := 0.0
var _seen := 0
var _go := 0             # so that an errand given up doesn't come back later

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	# The tests have releases of their own. Never from another computer.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("releases=http://127.0.0.1:"):
			source = arg.trim_prefix("releases=")

static func can() -> bool:
	return Start.allowed()

# Nothing is fetched on a phone. What it runs comes through Apple, and only through Apple
# (docs/ios.md). But it can say so before anybody has typed a password.
static func asks() -> bool:
	return can() or preload("res://touch.gd").here()

static func page(version: String) -> String:
	return RELEASES+"/tag/v"+version if Start.proper(version) else RELEASES

# 1 if a is the later of the two, -1 if b is.
static func compare(a: String,b: String) -> int:
	var x := Array(a.split(".")).map(func(n): return int(n))
	var y := Array(b.split(".")).map(func(n): return int(n))
	return 0 if x==y else 1 if x>y else -1

# The game got as far as the gate, so what was laid over it works.
func arrived():
	if Start.version()!=Start.installed() and FileAccess.file_exists(Start.TRYING):
		DirAccess.remove_absolute(Start.TRYING)
	# What a whole new download has overtaken.
	for file in DirAccess.get_files_at(Start.PLACE) if DirAccess.dir_exists_absolute(Start.PLACE) else PackedStringArray():
		var version := file.get_basename()
		if Start.proper(version) and compare(version,Start.installed())<=0:
			DirAccess.remove_absolute(Start.PLACE+file)

# The server runs another version than we do. Forwards at once, and back only if asked,
# since that is for the player to say.
# needed: false where ours will do as well (protocol.gd together), and then whatever goes
# wrong is no matter to them.
func meet(version: String,needed:=true):
	stop()
	must = needed
	if not Start.proper(version):
		return turn("stuck","The server says that it runs a version which can't exist.")
	to = version
	# Else it would fetch nothing, open again, and find the same, for ever.
	if compare(to,Start.version())==0:
		return turn("same")
	if not can():
		return turn("store" if compare(to,Start.version())>0 else "older")
	if Start.tries(to)>=Start.TRIES:
		return turn("broken")
	if compare(to,Start.version())<0:
		return turn("back" if compare(to,Start.installed())>=0 else "older")
	fetch()

# Once more, from the beginning.
func afresh():
	for file in [Start.TRYING,Start.PLACE+to+".pck",Start.PLACE+to+".json"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	fetch()

func stop():
	_go += 1
	hang_up(HTTPRequest.RESULT_REQUEST_FAILED)
	turn("")

func turn(into: String,because:=""):
	if not must and into not in ["","asking","fetching","done"]:
		into = ""
	state = into
	why = because
	changed.emit()

func fetch():
	_go += 1
	var mine := _go
	got = 0
	all = 0
	turn("asking")
	DirAccess.make_dir_recursive_absolute(Start.PLACE)
	# From where we want to be back to what is installed, a version at a time.
	var packs := []
	var at := to
	while at!=Start.installed():
		if compare(at,Start.installed())<0 or packs.size()>=MOST:
			return turn("whole")
		var told = await tell(at)
		if mine!=_go:
			return
		if told is String:
			return turn("stuck",told)
		if not told.get("from") is String:
			return turn("whole")
		packs.push_front(told)
		at = told.from
	var wanted := packs.filter(func(p): return not Start.here(p))
	for pack in wanted:
		all += int(pack.size)
	if all>TOO_MUCH:
		return turn("whole")
	if all and DirAccess.open(Start.PLACE).get_space_left()<all*2:
		return turn("stuck","There is not enough room on this computer for the new version (%s)." % size(all))
	turn("fetching")
	_before = 0
	for pack in wanted:
		var wrong: String = await bring(pack)
		if mine!=_go:
			return
		if wrong:
			return turn("stuck",wrong)
		_before += int(pack.size)
		got = _before
	var now := {"version":to,"packs":packs}
	if not keep(Start.NOW,JSON.stringify(now)):
		return turn("stuck","The new version could not be written to this computer's disk.")
	turn("done")
	await get_tree().create_timer(2.5).timeout
	if mine==_go:
		Start.again(get_tree())

# What a release says of itself, or a sentence about why we don't know.
func tell(version: String):
	var kept = Start.read(Start.PLACE+version+".json")
	if sound(kept,version) and Start.here(kept):
		return kept
	var answer: Array = await ask(source+"/download/v%s/update.json" % version,"",65536)
	if answer[0]!=HTTPRequest.RESULT_SUCCESS or answer[1]>=500:
		return "The new version can't be reached right now. Is this computer online?"
	if answer[1]==404:
		return "Version %s hasn't been published, so your game can't fetch it. Ask your host about it." % version
	var told = JSON.parse_string(answer[3].get_string_from_utf8()) if answer[1]==200 else null
	# It says itself that it can't be had as an update, or is of a kind we don't know.
	if told is Dictionary and told.get("version")==version and not (told.get("form")==FORM and told.get("from") is String):
		return {}
	if not sound(told,version):
		return "What came back about version %s makes no sense. Try again in a while." % version
	if told.get("engine")!=engine():
		return {}
	return told

static func sound(told,version: String) -> bool:
	return (told is Dictionary and told.get("version")==version and told.get("from") is String and Start.proper(told.from)
		and compare(told.from,version)<0 and told.get("size") is float and told.size>0
		and told.get("sha256") is String and told.sha256.length()==64)

static func engine() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d" % [v.major,v.minor,v.patch]

# One pack, and "" when it is there and is what it should be.
func bring(pack: Dictionary) -> String:
	var path: String = Start.PLACE+pack.version
	# Two games on one computer may be doing this at the same time.
	var part := "%s.%d.part" % [path,OS.get_process_id()]
	var answer: Array = await ask(source+"/download/v%s/ThriceOwed-%s-Update.pck" % [pack.version,pack.version],part,int(pack.size))
	var wrong := ""
	if answer[0]!=HTTPRequest.RESULT_SUCCESS or answer[1]!=200:
		wrong = "The download stopped half way. Try again."
	elif FileAccess.get_sha256(part)!=pack.sha256:
		wrong = "What was downloaded isn't what it should be, so it has been thrown away. Try again."
	elif not keep(path+".json",JSON.stringify(pack)) or DirAccess.rename_absolute(part,path+".pck")!=OK:
		wrong = "The new version could not be written to this computer's disk."
	if wrong and FileAccess.file_exists(part):
		DirAccess.remove_absolute(part)
	return wrong

func ask(address: String,into: String,most: int) -> Array:
	var asking := HTTPRequest.new()
	_asking = asking
	_quiet = 0
	_seen = 0
	asking.use_threads = true
	asking.body_size_limit = most
	asking.download_file = into
	add_child(asking)
	if asking.request(address)!=OK:
		asking.queue_free()
		_asking = null
		return [HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray()]
	var answer: Array = await asking.request_completed
	if _asking==asking:
		_asking = null
	asking.queue_free()
	return answer

func _process(dt):
	if not _asking:
		return
	var so_far := _asking.get_downloaded_bytes()
	_quiet = 0.0 if so_far!=_seen else _quiet+dt
	_seen = so_far
	if state=="fetching":
		got = _before+so_far
	if _quiet>STALL:
		hang_up(HTTPRequest.RESULT_TIMEOUT)

# Whoever waits for the answer gets this one, or would wait for ever.
func hang_up(result: int):
	if _asking:
		var asking := _asking
		_asking = null
		asking.cancel_request()
		asking.request_completed.emit(result,0,PackedStringArray(),PackedByteArray())

static func keep(path: String,text: String) -> bool:
	var file := FileAccess.open(path+".new",FileAccess.WRITE)
	if not file or not file.store_string(text):
		return false
	file.close()
	return DirAccess.rename_absolute(path+".new",path)==OK

static func size(bytes: int) -> String:
	return "%.1f MB" % (bytes/1e6) if bytes<10000000 else "%d MB" % roundi(bytes/1e6)
