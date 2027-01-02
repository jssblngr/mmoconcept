extends Node

# Dedicated authoritative server. Runs headless inside the ordinary scene so
# collision placement matches the clients exactly. Nothing here renders.
#
# Connection lifecycle
#   1. ENet + DTLS handshake with this server's certificate, at one of its
#      doors (server/doors.gd), which look after everybody's connection.
#   2. SceneMultiplayer authentication: hello (versions), then login,
#      register, recover or resume. No game message is accepted before this.
#   3. Character list, creation and entry.
#   4. In-world steering, commands, sharing and per-viewer snapshots.

const World = preload("res://world.gd")
const Protocol = preload("res://protocol.gd")
const Vault = preload("res://server/vault.gd")
const Settings = preload("res://server/settings.gd")
const Admin = preload("res://server/admin.gd")
const Muse = preload("res://muse.gd")
const Scribe = preload("res://server/scribe.gd")
const Archive = preload("res://archive.gd")
const Doors = preload("res://server/doors.gd")
const Disk = preload("res://server/disk.gd")
const Melee = preload("res://server/melee.gd")
const Bundle = preload("res://server/bundle.gd")
const Gm = preload("res://server/gm.gd")
const Beat = preload("res://server/beat.gd")
const DEV_PASSWORD := "kettlewick-dev"
const GATE_MINUTES := 15
const MOST_JOBS := 6            # passwords being checked at once, on a computer with cores to spare
const MAX_QUEUE := 64
const PATIENCE := 20000         # ms anybody may have to wait for their turn: the gate closes at 30 s (door.gd)
const MAX_GATE_MESSAGES := 6    # hello plus a few sign-in attempts per connection
const FRIEND_GAP := 30          # ticks between changes to a friends list, each of which is saved
const RETURN_TICKS := 3600      # back within a minute: friends are not told again
const MAX_AUTH_PER_MINUTE := 120 # passwords across every address, or as many as this computer can check if that is more
const ROSTER_EVERY := 30         # ticks between one word of who has come and gone and the next

class Session:
	var peer := 0
	var ip := ""
	var account: Dictionary
	var who := ""
	var since := 0
	var gate_tick := 0
	var command_budget := 20.0
	var strikes := 0
	var shared := []                 # whom they share with and who with them, as they were last told
	var sky := PackedByteArray()     # the last S_SKY they were sent
	var befriended := -FRIEND_GAP
	var fallow := []             # what they were last told of the Fallow
	var gm := {}                 # and of what a game master has switched on (server/gm.gd)
	var posed := false           # asked for that without being one
	# Their traveller who has not landed yet (world.gd passenger), and when the
	# passage was last written down.
	var passenger
	var logged := -FRIEND_GAP

var coast
var world
var gm = Gm.new(self)  # what game masters ask for
var muse               # open questions to residents, off unless voices.cfg says so
var vault
var settings = Settings.new()
var cert: X509Certificate
var cert_pem := ""
var dev := false
var stop_file := ""
var gates := {}        # peer -> {"ip","hello","busy","account","since"}
var refused := {}   # peer -> address, until it has read why and gone
var sessions := {}     # peer -> Session in the world or choosing a character
var by_character := {} # character -> peer
var jobs := []         # [{"peer","kind","task","result",...}]
var queue := []
var failures := {}     # account -> {"count", "until"}
var attempts := {}     # address key -> Array of msec
var all_attempts := [] # msec of every sign-in attempt, for the global cap
var drops := {}        # peer -> tick to disconnect
var doors := Doors.new()   # everybody's connections
var closing := -1
var close_reason := ""
var came := {}         # who has come into the world and
var went := {}         # who has left it since everybody was last told
var packing            # the backup being made just now (server/bundle.gd),
var packer: Thread     # on this thread,
var awaiting := []     # and who wants to hear that it is done: a reply's file, or "" for the console
var departed := {}     # character -> tick they last left the world
var last_backup := 0
var console := Thread.new()
var console_lines := []
var console_lock := Mutex.new()
var crypto := Crypto.new()
var online := false
var started := false

func log_line(text: String):
	print(Time.get_datetime_string_from_system(false,true)," ",text)

func fail(text: String):
	printerr(text)
	get_tree().quit(1)

# ---------------------------------------------------------------- start

static func default_root(dev_mode: bool) -> String:
	if OS.has_feature("template"):
		var base := OS.get_executable_path().get_base_dir()
		if base.ends_with(".app/Contents/MacOS"):
			base = base.get_base_dir().get_base_dir().get_base_dir()
		return base.path_join("world-data-dev" if dev_mode else "world-data")
	return "user://dev-world" if dev_mode else "user://server-world"

func start(args):
	coast = get_parent()
	coast.set_physics_process(false)
	coast.set_process_unhandled_input(false)
	dev = "dev" in args
	var root := default_root(dev)
	var overrides := {}
	if dev:
		overrides = {"bind_address":"127.0.0.1","registration":"open","password_iterations":20000}
	for arg in args:
		if arg.begins_with("data="): root = arg.trim_prefix("data=")
		if arg.begins_with("port="): overrides.port = int(arg.trim_prefix("port="))
		if arg.begins_with("address="): overrides.bind_address = arg.trim_prefix("address=")
		if arg.begins_with("stop="): stop_file = arg.trim_prefix("stop=")
	vault = Vault.new(root)
	var problem: String = vault.prepare()
	if problem:
		return fail(problem)
	if not vault.acquire():
		return fail("Another server (process %d) is using %s. Stop it first." % [vault.holder(),ProjectSettings.globalize_path(root)])
	vault.hold()
	# What was asked of a server that is no more is not asked of this one.
	for box in ["admin/inbox/","admin/outbox/"]:
		for file in DirAccess.get_files_at(vault.path(box)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(vault.path(box+file)))
	problem = settings.load_from(vault.path("server.cfg"),overrides)
	if not problem:
		problem = vault.load_all()
	if problem:
		vault.release()
		return fail(problem)
	if dev and not settings.values.bind_address in ["127.0.0.1","::1"]:
		vault.release()
		return fail("Development mode only listens on this computer, because its accounts share a known password. Start without dev to accept other players.")
	vault.iterations = settings.values.password_iterations
	var pair: Array = Settings.identity(vault)
	if pair.is_empty():
		vault.release()
		return fail("Cannot create or read the server identity in "+vault.path("identity"))
	cert = pair[1]
	cert_pem = Settings.certificate_text(vault)
	Settings.write_connect(vault,settings,cert)
	if dev:
		adopt_dev_travelers()
	if vault.accounts:
		if vault.backup("start"):
			vault.prune_backups(settings.values.backup_keep)
	last_backup = Time.get_ticks_msec()
	world = World.new(coast.motion,vault.characters_dir())
	world.dev = dev
	world.teleports = dev or settings.values.teleport
	world.scribe = Scribe.new()
	Archive.scribe = world.scribe
	var disk := Disk.new()
	world.scribe.start(disk if disk.start(vault.root) else null)
	if not world.scribe.disk:
		log_line("This computer can’t be asked to finish writing to the disk. A power cut may cost the last half minute of play.")
	world.clock.start(args)
	# weather=, cold= and snow= are for a development server (weather.gd).
	world.weather.start(world.clock,args if dev else [],vault.weather_seed())
	world.weather.new_stars.restore(vault.sky())
	world.coach.short = World.Coach.Haul.read(vault.coach())
	world.named.falls = World.Named.read(vault.named())
	world.lucids.restore(vault.lucids())
	world.gaol.restore(vault.gaol())
	world.early = settings.values.beta_bonus
	if world.early>1:
		log_line("Closed beta · the moonstone amulet teaches %d times as much (beta_bonus)" % world.early)
	log_line("Weather · "+world.weather.describe())
	if settings.values.teleport:
		log_line("Everybody may go anywhere at once (teleport in server.cfg).")
	var masters: Array = vault.accounts.keys().filter(func(name): return gm.may(vault.accounts[name]))
	if masters:
		log_line("Game masters: "+", ".join(masters))
	var native: Array = [null,""] if "native=off" in args else Melee.find()
	if native[0]:
		world.rely_on(native[0])
		log_line("The native part is here, for big battles.")
	elif native[1]:
		log_line(native[1]+" Big battles are slower without it. Nothing else changes.")
	world.folk.start(world.clock.hour)
	muse = Muse.new()
	add_child(muse)
	muse.report = log_line
	muse.configure(vault.path(Muse.FILE))
	if muse.problem:
		log_line(muse.problem)
	elif muse.enabled:
		log_line("Open questions on · %s · at most %d a day" % [muse.values.model,muse.values.per_day])
	doors.knocked.connect(arrive)
	doors.asked.connect(authenticate)
	doors.entered.connect(admit)
	doors.left.connect(depart)
	doors.turned_away.connect(unlink)
	doors.said.connect(receive)
	doors.steered.connect(steer)
	doors.struck.connect(func(peer):
		if sessions.has(peer):
			strike(sessions[peer]))
	var many: int = settings.values.doors if settings.values.doors>0 else Doors.wanted(settings.values.max_players)
	problem = doors.begin(many,settings.values.bind_address,settings.values.port,settings.values.max_connections,func(): return Settings.identity(vault))
	if problem:
		vault.release()
		return fail(problem)
	# With too much to do the world runs slow, and everybody stays in it.
	# Eight ticks in a row to catch up, which is usual, left the network alone
	# for so long that people were cut off.
	Engine.max_physics_steps_per_frame = 2
	if OS.get_stdin_type()!=OS.STD_HANDLE_INVALID and OS.get_stdin_type()!=OS.STD_HANDLE_UNKNOWN:
		console.start(read_console)
	started = true
	log_line("Kettlewick listening %s UDP %s · %s · %s registration · data %s" % [settings.values.bind_address,str(settings.values.port) if many==1 else "%d to %d" % [settings.values.port,settings.values.port+many-1],Protocol.version(),settings.values.registration,ProjectSettings.globalize_path(vault.root)])
	var tiles = preload("res://world/map.gd").shared()
	log_line("World tiles %d (%d awake) · tile check %s" % [maxi(tiles.tile_keys.size(),tiles.tiles.size()),tiles.tiles.size(),Protocol.map_digest().left(12)])
	if not vault.accounts and settings.values.registration=="invite":
		log_line("No accounts yet. Type invite and press Return to make the first invitation code.")
	log_line("Type help for commands. Type stop to save and close.")

# Loopback development only: give each 0.32–0.35 shared traveler an account
# of the same name with the development password. Copies, never moves.
func adopt_dev_travelers():
	if vault.accounts:
		return
	if not DirAccess.dir_exists_absolute("user://shared-v1"):
		return
	for file in DirAccess.get_files_at("user://shared-v1"):
		if not file.ends_with(".json"):
			continue
		var who := file.trim_suffix(".json")
		if not World.valid_name(who) or Vault.device_name(who) or vault.name_taken(who):
			continue
		var account = vault.create_account(who.to_lower(),who,vault.new_hash(DEV_PASSWORD),{"dev":true})
		if account:
			log_line(vault.import_character("user://shared-v1/"+file,account.name,who))

# ---------------------------------------------------------------- console

func read_console():
	while true:
		var line := OS.read_string_from_stdin(4096)
		if line.is_empty():
			return
		console_lock.lock()
		console_lines.append(line.strip_edges())
		console_lock.unlock()

func run_admin(line: String) -> String:
	return Admin.run(self,vault,line)

func poll_admin():
	console_lock.lock()
	var lines := console_lines.duplicate()
	console_lines.clear()
	console_lock.unlock()
	for line in lines:
		if line:
			answer(run_admin(line),"")
	if world.tick%30!=0:
		return
	for file in DirAccess.get_files_at(vault.path("admin/inbox")):
		if not file.ends_with(".cmd"):
			continue
		var source: String = vault.path("admin/inbox/"+file)
		var command := FileAccess.get_file_as_string(source).strip_edges()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
		answer(run_admin(command),vault.path("admin/outbox/"+file.get_basename()+".out"))

# To the console, or into a file for the admin tool. Whole, or not there yet.
func answer(text: String,where: String):
	if text==Admin.WHEN_DONE:
		awaiting.append(where)
	elif not where:
		print(text)
	else:
		var out := FileAccess.open(where+".new",FileAccess.WRITE)
		if out:
			out.store_string(text)
			out.close()
			DirAccess.rename_absolute(ProjectSettings.globalize_path(where+".new"),ProjectSettings.globalize_path(where))

# ---------------------------------------------------------------- gate

# Rate limits key IPv6 addresses on their /64, which one household or
# server usually holds whole.
static func address_key(ip: String) -> String:
	if not ":" in ip:
		return ip
	var halves := ip.split("::")
	var head := halves[0].split(":",false)
	var tail := halves[1].split(":",false) if halves.size()>1 else PackedStringArray()
	var groups := Array(head)
	for i in 8-head.size()-tail.size():
		groups.append("0")
	groups.append_array(Array(tail))
	return ":".join(groups.slice(0,4)).to_lower()+"::/64"

func unlink(peer: int):
	gates.erase(peer)
	refused.erase(peer)
	drops.erase(peer)

func arrive(peer: int,ip: String):
	var same := 0
	for g in gates.values():
		same += int(g.ip==ip)
	for s in sessions.values():
		same += int(s.ip==ip)
	same += refused.values().count(ip)
	if closing>=0 or (same>=6 and not ip in ["127.0.0.1","::1"]):
		drop(peer,0)
		return
	gates[peer] = {"ip":ip,"hello":false,"busy":false,"account":{},"since":Time.get_ticks_msec(),"messages":0}

func reply(peer: int,message: Dictionary):
	doors.reply(peer,Protocol.auth_bytes(message))

# Whether a game of that version can share this server's world. Another last number will do
# (Protocol.together), as long as both count people and things alike.
func like(version: String,lists) -> bool:
	return version==Protocol.version() or Protocol.together(version) and lists is String and lists==Protocol.lists()

func deny(peer: int,code: String,text: String,more:={}):
	reply(peer,{"op":"denied","code":code,"text":text}.merged(more))
	# Each attempt uses a fresh connection, and a client hangs up once it has
	# read the reply. A reply not yet read is lost with the connection, so one
	# long frame on the player's side must fit in before the drop.
	if gates.has(peer):
		refused[peer] = gates[peer].ip
	gates.erase(peer)
	drop(peer,120)

# The earliest deadline wins, so further messages cannot postpone a drop.
func drop(peer: int,ticks: int):
	var at: int = (world.tick if world else 0)+ticks
	drops[peer] = mini(drops.get(peer,at),at)

# Everything counts against the address it comes from. Only what has a password to
# check counts against everybody together.
func rate_ok(ip: String,costly:=true) -> bool:
	if ip in ["127.0.0.1","::1"] and dev:
		return true
	var now := Time.get_ticks_msec()
	var key := address_key(ip)
	var history: Array = attempts.get(key,[]).filter(func(t): return now-t<60000)
	attempts[key] = history
	all_attempts = all_attempts.filter(func(t): return now-t<60000)
	if history.size()>=settings.values.auth_per_minute or costly and all_attempts.size()>=maxi(MAX_AUTH_PER_MINUTE,int(at_once*60000/takes)):
		return false
	history.append(now)
	if costly:
		all_attempts.append(now)
	return true

# A household may sign in two people at once; more waits its turn.
func job_pending(ip: String) -> bool:
	if ip in ["127.0.0.1","::1"] and dev:
		return false
	var key := address_key(ip)
	var count := 0
	for job in queue+jobs:
		if gates.has(job.peer) and address_key(gates[job.peer].ip)==key:
			count += 1
	return count>=2

func authenticate(peer: int,data: PackedByteArray):
	var gate = gates.get(peer)
	if not gate or drops.has(peer):
		return
	gate.messages += 1
	if gate.messages>MAX_GATE_MESSAGES:
		gates.erase(peer)
		return drop(peer,0)
	var msg := Protocol.read_auth(data)
	if msg.is_empty() or not msg.get("op") is String:
		return deny(peer,"malformed","The server did not understand this client.")
	if gate.busy:
		return
	var op: String = msg.op
	if op=="hello":
		if gate.hello:
			return deny(peer,"malformed","The server did not understand this client.")
		var protocol = msg.get("protocol")
		var version = msg.get("version")
		if not protocol is float or int(protocol)!=Protocol.PROTOCOL or not version is String or not like(version,msg.get("lists")):
			var theirs: String = version.left(24) if version is String else "unknown"
			var text := "This game is version %s but the server runs %s. Ask your host for the matching download." % [theirs,Protocol.version()]
			# One of them was made from the source since (F5 on main), and has no number of its own yet.
			if version==Protocol.version():
				text = "This game and the server are both called %s, but one of them is newer than what was published (protocol %s here, %d there). Ask your host for the matching download." % [theirs,str(int(protocol)) if protocol is float else "unknown",Protocol.PROTOCOL]
			return deny(peer,"version",text,{"version":Protocol.version()})
		if msg.get("map")!=Protocol.map_digest():
			return deny(peer,"map","This game's world tiles differ from the server's, although both are %s. Ask your host for the matching download." % Protocol.version())
		gate.hello = true
		var better: int = doors.better(peer) if msg.get("sent")!=true else 0
		if better:
			# There is more room at another door. They are gone in a moment.
			return reply(peer,{"op":"welcome","name":settings.values.name,"version":Protocol.version(),"door":better})
		reply(peer,{"op":"welcome","name":settings.values.name,"motd":settings.values.motd,"version":Protocol.version(),
			"registration":settings.values.registration,"certificate":cert_pem,"dev":dev,"teleport":world.teleports})
		return
	if not gate.hello:
		return deny(peer,"malformed","Say hello first.")
	# Whoever was here a moment ago comes straight back in, however many do at once:
	# after a restart that is everybody. There is no password to check.
	if msg.op=="resume":
		var token := str(msg.get("token",""))
		var known = vault.returning(token)
		if known:
			return accept(peer,known,token)
		if not rate_ok(gate.ip,false):
			return deny(peer,"slow","Too many attempts from your connection. Wait a minute and try again.")
		return deny(peer,"expired","Please sign in again.")
	if job_pending(gate.ip) or not rate_ok(gate.ip):
		return deny(peer,"slow","Too many attempts from your connection. Wait a minute and try again.")
	if str(msg.get("password","")).length()>Vault.MAX_PASSWORD:
		return deny(peer,"credentials","That account name and password don’t match.")
	var account_name := Vault.canonical(str(msg.get("account","")))
	match op:
		"login":
			var lock = failures.get(account_name,{})
			if lock and Time.get_unix_time_from_system()<lock.until:
				return deny(peer,"locked","Too many attempts for this account. Wait a few minutes.")
			var account = vault.accounts.get(account_name)
			var h: Dictionary = account.hash if account else {"salt":vault.random_hex(16),"iterations":float(vault.iterations),"key":""}
			queue_job(peer,"login",{"account":account_name,"password":str(msg.get("password","")),"salt":h.salt,"iterations":int(h.iterations),"expect":h.key})
		"register":
			if settings.values.registration=="closed":
				return deny(peer,"closed","New accounts are closed on this server. Ask your host.")
			var display := str(msg.get("account","")).strip_edges()
			if not Vault.valid_account_name(account_name):
				return deny(peer,"account","Account names use 3–24 letters, numbers, dots, dashes or underscores.")
			var password := str(msg.get("password",""))
			# The invitation comes first so strangers cannot probe for account names.
			if settings.values.registration=="invite" and not vault.invite_ok(str(msg.get("invite",""))):
				return deny(peer,"invite","That invitation code isn’t valid. Check it with your host.")
			var problem := Vault.password_problem(account_name,password)
			if problem:
				return deny(peer,"password",problem)
			if vault.accounts.has(account_name):
				return deny(peer,"taken","That account name is taken.")
			queue_job(peer,"register",{"account":account_name,"display":display,"password":password,"invite":str(msg.get("invite",""))})
		"recover":
			var account = vault.accounts.get(account_name)
			var password := str(msg.get("password",""))
			if not account or not vault.recovery_ok(account,str(msg.get("code",""))):
				return deny(peer,"recovery","That recovery code isn’t valid for this account. Ask your host for a new one.")
			var problem := Vault.password_problem(account_name,password)
			if problem:
				return deny(peer,"password",problem)
			queue_job(peer,"recover",{"account":account_name,"password":password})
		_:
			deny(peer,"malformed","The server did not understand this client.")

# ---------------------------------------------------------------- hashing

# A core each, and always one for the world and one for the doors.
var at_once := clampi(OS.get_processor_count()-2,1,MOST_JOBS)
var takes := 1500.0          # ms for one, as it has been lately

func queue_job(peer: int,kind: String,data: Dictionary):
	# Nobody is left waiting for a turn that would come too late.
	if queue.size()>=clampi(int(PATIENCE*at_once/takes),4,MAX_QUEUE):
		return deny(peer,"busy","The server is busy. Try again in a moment.")
	gates[peer].busy = true
	data.peer = peer
	data.kind = kind
	queue.append(data)

# Each worker reads only its own copied arguments and writes only its own
# result array, which the main thread reads after the task completes.
func pump_jobs():
	while queue and jobs.size()<at_once:
		var job: Dictionary = queue.pop_front()
		if job.peer!=0 and not gates.has(job.peer):
			continue
		var rounds: int = job.get("iterations",vault.iterations)
		var salt: String = job.get("salt",vault.random_hex(16))
		var password: String = job.password
		var out := [""]
		job.salt = salt
		job.iterations = rounds
		job.out = out
		job.began = Time.get_ticks_msec()
		# As a pressing matter, or Godot does only a third as many at once as it has cores.
		job.task = WorkerThreadPool.add_task(func(): out[0] = Vault.derive(password,salt,rounds),true)
		jobs.append(job)
	var done := []
	for job in jobs:
		if WorkerThreadPool.is_task_completed(job.task):
			done.append(job)
	for job in done:
		WorkerThreadPool.wait_for_task_completion(job.task)
		jobs.erase(job)
		takes = lerpf(takes,maxf(1.0,Time.get_ticks_msec()-job.began),.3)
		job.result = job.out[0]
		finish_job(job)

func finish_job(job: Dictionary):
	var peer: int = job.peer
	var name: String = job.account
	if job.kind=="upgrade":
		# Apply only if the password has not changed while this ran.
		var account = vault.accounts.get(name)
		if account and account.hash.salt==job.old_salt:
			account.hash = {"kdf":Vault.KDF,"iterations":job.iterations,"salt":job.salt,"key":job.result}
			vault.save_account(account)
		return
	if not gates.has(peer):
		return
	match job.kind:
		"login":
			var account = vault.accounts.get(name)
			# Compare with the password as it is now, not as it was when queued.
			var current: bool = account and account.hash.salt==job.salt and int(account.hash.iterations)==job.iterations
			if not current or not job.expect or not Vault.same(job.result,job.expect):
				var lock: Dictionary = failures.get(name,{"count":0,"until":0})
				lock.count += 1
				lock.last = Time.get_unix_time_from_system()
				if lock.count>=5:
					lock.until = Time.get_unix_time_from_system()+mini(900,30*(1<<mini(lock.count-5,5)))
				failures[name] = lock
				log_line("Failed sign-in for %s from %s" % [name,gates[peer].ip])
				return deny(peer,"credentials","That account name and password don’t match.")
			failures.erase(name)
			if int(account.hash.iterations)<vault.iterations:
				queue.append({"peer":0,"kind":"upgrade","account":name,"password":job.password,"old_salt":account.hash.salt})
			accept(peer,account)
		"register":
			if vault.accounts.has(name):
				return deny(peer,"taken","That account name is taken.")
			if settings.values.registration=="invite" and not vault.invite_ok(job.invite):
				return deny(peer,"invite","That invitation code isn’t valid. Check it with your host.")
			var hashed := {"kdf":Vault.KDF,"iterations":job.iterations,"salt":job.salt,"key":job.result}
			var account = vault.create_account(name,job.display,hashed)
			if not account:
				return deny(peer,"storage","The server could not save the account. Tell your host.")
			if settings.values.registration=="invite":
				vault.spend_invite(job.invite)
			log_line("New account %s from %s" % [name,gates[peer].ip])
			accept(peer,account)
		"recover":
			var account = vault.accounts[name]
			account.hash = {"kdf":Vault.KDF,"iterations":job.iterations,"salt":job.salt,"key":job.result}
			account.erase("recovery")
			vault.save_account(account)
			failures.erase(name)
			vault.revoke_tokens(name)
			log_line("Password reset for %s" % name)
			accept(peer,account)

# With the token they came back by, or none when they have just given their password.
func accept(peer: int,account: Dictionary,token:=""):
	if account.disabled:
		return deny(peer,"disabled","This account is paused. Contact your host.")
	if gm.waits(account.id)>0:
		return deny(peer,"kicked","A game master has sent you away. You can come back in %d min." % gm.waits(account.id))
	for other in sessions.values():
		if other.account.id==account.id:
			close(other.peer,"elsewhere","You signed in from another place.")
			release(other)
	if not token:
		token = vault.new_token(account.name)
		vault.touch_login(account)
	gates[peer].account = account
	gates[peer].busy = false
	reply(peer,{"op":"accepted","account":account.display,"token":token})
	doors.let_in(peer)

func admit(peer: int):
	var gate = gates.get(peer)
	if not gate or not gate.account:
		drop(peer,0)
		return
	var s := Session.new()
	s.peer = peer
	s.ip = gate.ip
	s.account = gate.account
	s.since = Time.get_ticks_msec()
	s.gate_tick = world.tick
	sessions[peer] = s
	gates.erase(peer)
	log_line("Signed in %s #%d" % [s.account.name,peer])
	send_characters(s)

func depart(peer: int):
	unlink(peer)
	var s = sessions.get(peer)
	if s:
		release(s)
		sessions.erase(peer)
		log_line("Signed out %s #%d" % [s.account.name,peer])

# For everybody else they have left the world.
func out_of_sight(who: String):
	departed[who] = world.tick
	came.erase(who)
	went[who] = true

func release(s: Session):
	disembark(s)
	if s.who and by_character.get(s.who)==s.peer:
		log_line("Depart "+s.who)
		by_character.erase(s.who)
		if not world.hidden.has(s.who):
			out_of_sight(s.who)
		if world.people.has(s.who):
			world.leave(s.who)
		muse.forget(s.who)
	s.who = ""
	s.gm = {}

# ---------------------------------------------------------------- messages

# Sessions can outlive their connection by a frame or two.
func reachable(peer: int) -> bool:
	return doors.reachable(peer)

func send(peer: int,kind: int,payload,channel:=Protocol.CH_RELIABLE):
	doors.send(peer,Protocol.message(kind,payload),channel)

func close(peer: int,code: String,text: String):
	if sessions.has(peer):
		send(peer,Protocol.S_CLOSE,[code,text])
	drop(peer,20)

func send_characters(s: Session):
	var list := []
	for who in vault.characters_of(s.account.id):
		var data
		if world.people.has(who):
			data = world.people[who].book.record()
		else:
			world.scribe.settle(vault.characters_dir()+who+".json")
			data = Vault.read_json(vault.characters_dir()+who+".json")
		if data:
			list.append({"name":who,"profession":data.get("profession","Traveller"),"worn":data.get("worn",{}),"hood":data.get("hood",false),
				"aboard":not World.Wardrobe.passage(data.get("voyage",{})).is_empty()})
	send(s.peer,Protocol.S_CHARACTERS,{"account":s.account.display,"characters":list,"limit":settings.values.characters_per_account,"server":settings.values.name})

func receive(peer: int,bytes: PackedByteArray):
	var s = sessions.get(peer)
	if not s or drops.has(peer):
		return
	if bytes.size()>Protocol.MAX_CLIENT_BYTES or bytes.is_empty():
		log_line("Oversized message from "+s.account.name)
		return close(peer,"protocol","The connection sent something unexpected.")
	if bytes[0]!=Protocol.C_JSON or s.command_budget<1:
		return strike(s)
	s.command_budget -= 1
	var msg := Protocol.read_json(bytes)
	if msg.is_empty():
		return strike(s)
	handle(s,msg)

# Where they go. The door has read and counted it (server/door.gd hear).
func steer(peer: int,steers: Array):
	var s = sessions.get(peer)
	if not s or drops.has(peer) or not s.who:
		return
	var g = world.people.get(s.who)
	if g:
		g.told_to(world,steers)

func strike(s: Session):
	s.strikes += 1
	if s.strikes>300:
		log_line("Flooding from "+s.account.name+" "+s.ip)
		close(s.peer,"flood","Too many messages. Check your connection and sign in again.")

func text_arg(msg: Array,i: int) -> String:
	return msg[i] if msg.size()>i and msg[i] is String else ""

func handle(s: Session,msg: Array):
	var op: String = msg[0]
	var g = world.people.get(s.who) if s.who else null
	match op:
		"characters":
			send_characters(s)
		"create":
			var who := text_arg(msg,1).strip_edges().capitalize()
			var problem := ""
			if not World.valid_name(who):
				problem = "Use 2–16 letters, A to Z."
			elif Vault.reserved(who):
				problem = "That name is spoken for. Choose another."
			elif Vault.device_name(who):
				problem = "That name can’t be used. Choose another."
			elif vault.name_taken(who):
				problem = "Another traveler already has that name."
			elif vault.characters_of(s.account.id).size()>=settings.values.characters_per_account:
				problem = "This account already has its full company of travelers."
			elif not world.create(who,s.account.id):
				problem = "The server could not save that traveler."
			if problem:
				send(s.peer,Protocol.S_NOTICE,["create",problem])
				return
			vault.owners[who] = s.account.id
			world.lucids.forget(who)
			log_line("New traveler %s for %s" % [who,s.account.name])
			send_characters(s)
		"enter":
			enter(s,text_arg(msg,1))
		"passage":
			sailed(s,msg)
		"land":
			land(s,text_arg(msg,1),World.Wardrobe.Guise.read(text_arg(msg,2)))
		"leave":
			release(s)
			s.gate_tick = world.tick
			send_characters(s)
		"logout":
			vault.revoke_tokens(s.account.name)
			close(s.peer,"logout","Signed out.")
		"act":
			if g and msg.size()==5 and msg[1] is float:
				act(s,g,int(msg[1]),text_arg(msg,2),text_arg(msg,3),text_arg(msg,4))
		"gm":
			gm.ask(s,g,msg)
		"share","unshare","sense":
			if not g:
				return
			if g.light:
				# Sharing on and off is a way of speaking, and sensing one of asking.
				g.fight.log_event(World.Wisp.WORDS.voiceless)
				return
			var other := text_arg(msg,1).strip_edges().capitalize()
			var line := ""
			if op=="share": line = world.sharing.share(s.who,other)
			elif op=="unshare": line = world.sharing.unshare(s.who,other)
			else: line = world.sharing.sense(s.who,other)
			if line:
				world.tell(s.who,line)
			tell_shares(s)
		"friend","unfriend":
			if not g or world.tick-s.befriended<FRIEND_GAP:
				return
			s.befriended = world.tick
			var other := text_arg(msg,1).strip_edges().capitalize()
			world.tell(s.who,World.Sharing.MARK+(vault.befriend(s.account,other) if op=="friend" else vault.unfriend(s.account,other)))
			send_roster(s)
		"roster":
			if g:
				send_roster(s)
		"lucid","unlucid":
			if not g or world.tick-s.befriended<FRIEND_GAP:
				return
			s.befriended = world.tick
			var other := text_arg(msg,1).strip_edges().capitalize()
			var line: String = lucid(s,g,other) if op=="lucid" else world.lucids.let_go(s.who,other)
			if line:
				world.tell(s.who,World.Sharing.MARK+line)
		"order":
			# What those who walk with them are to do (server/lucid.gd).
			if not g or not world.lucids.ORDERS.has(text_arg(msg,1)):
				return
			g.idle_tick = world.tick
			var line: String = world.lucids.order(g,text_arg(msg,1))
			if line:
				g.fight.log_event(line)
		_:
			strike(s)

# A friend is to walk along in their sleep. That nobody of that account is up and
# about only the host knows for certain: they may still be aboard ship.
func lucid(s: Session,g,who: String) -> String:
	var Lucid := World.Lucid
	if g.light or g.fight.player.health<=0:
		return Lucid.line("down",who)
	if world.gaol.holds(g):
		return World.Gaol.WORDS.lucid
	var owner: String = vault.owners.get(who,"")
	if owner==s.account.id:
		return Lucid.line("own",who)
	if not owner or who not in vault.friends_of(s.account):
		return Lucid.line("stranger",who)
	for other in sessions.values():
		if other.account.id==owner and (other.who and not world.hidden.has(other.who) or other.passenger):
			return Lucid.line("awake",who)
	return world.lucids.call_for(g,who,owner)

func enter(s: Session,who: String):
	if s.who or s.passenger:
		return
	if vault.owners.get(who,"")!=s.account.id:
		send(s.peer,Protocol.S_NOTICE,["enter","That traveler is not on this account."])
		return
	if by_character.has(who):
		var other = sessions.get(by_character[who])
		if other:
			close(other.peer,"elsewhere","You signed in from another place.")
			release(other)
	for other in sessions.values():
		if other!=s and other.passenger and other.passenger.who==who:
			close(other.peer,"elsewhere","You signed in from another place.")
			release(other)
	# Someone new is still at sea (0.58), on their own machine and not in the
	# world, so they take up no place in it.
	var newcomer = world.passenger(who,s.account.id)
	if newcomer:
		s.passenger = newcomer
		s.gate_tick = world.tick
		log_line("Aboard %s (%s) #%d" % [who,s.account.name,s.peer])
		send(s.peer,Protocol.S_VOYAGE,{"name":who,"voyage":newcomer.book.voyage,"hour":world.clock.hour,"moon":world.clock.moon})
		return
	if by_character.size()>=settings.values.max_players:
		send(s.peer,Protocol.S_NOTICE,["enter","The world is full right now. Try again soon."])
		return
	# A game master who was unseen when they left comes back so, and nobody hears of it.
	var unseen: bool = gm.lurks(s.account)
	var reason: String = world.join(who,s.peer,s.account.id,unseen)
	if reason:
		send(s.peer,Protocol.S_NOTICE,["enter",reason])
		return
	s.who = who
	by_character[who] = s.peer
	log_line("Arrive %s (%s) #%d" % [who,s.account.name,s.peer])
	doors.send(s.peer,Protocol.weather_bytes(world.weather))
	s.sky = Protocol.sky_bytes(world.weather)
	doors.send(s.peer,s.sky)
	send(s.peer,Protocol.S_ENTERED,{"name":who,"motd":settings.values.motd,"asking":muse.enabled})
	send(s.peer,Protocol.S_RECORD,[world.people[who].book.view(),[],{},""])
	if unseen:
		gm.arrive(s,world.people[who])
	else:
		went.erase(who)
		came[who] = true
	send_roster(s)
	gm.tell(s)
	if not unseen:
		herald(who)

# How far a newcomer's passage has got: a bookmark for next time and a sign that
# somebody is there. Nothing aboard is worth anything ashore, so what it says is
# only checked for sense (wardrobe.gd passage).
func sailed(s: Session,msg: Array):
	if not s.passenger:
		return
	var at := {}
	if msg.size()==6:
		at = World.Wardrobe.passage({"stage":msg[1],"sex":msg[2],"people":msg[3],"rats":msg[4],"guise":World.Wardrobe.Guise.read(text_arg(msg,5))})
	if not at:
		return strike(s)
	s.gate_tick = world.tick
	if world.tick-s.logged>=FRIEND_GAP and world.sail_on(s.passenger,at):
		s.logged = world.tick

# Down the gangway. Who they are is one of the bodies a traveller may have, once
# and for good, in colours that body may have (guise.gd tidy); what they carry
# ashore is the same for everyone.
func land(s: Session,body: String,guise: Array):
	if not s.passenger:
		return
	var who: String = s.passenger.who
	if not World.Wardrobe.chosen(body):
		return strike(s)
	if not world.land(s.passenger,body,guise):
		send(s.peer,Protocol.S_NOTICE,["enter","The server could not save that traveler."])
		return disembark(s)
	log_line("Landed %s, %s" % [who,body])
	disembark(s)
	enter(s,who)

func disembark(s: Session):
	if s.passenger:
		s.passenger = null
		s.gate_tick = world.tick

func act(s: Session,g,number: int,verb: String,id: String,key: String):
	if number<=g.request:
		return
	if verb=="halt":
		g.request = number
		g.halt()
		return
	if verb=="say":
		g.request = number
		g.idle_tick = world.tick
		if g.light:
			# A light has no voice, whatever its client says.
			if world.tick-g.speech>=36:
				g.speech = world.tick
				g.fight.log_event(World.Wisp.WORDS.voiceless)
			return
		if g.unseen:
			g.fight.log_event(Gm.LINES.mute)
			return
		var line := key.strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ")
		if line.is_empty() or line.length()>160 or world.tick-g.speech<36:
			return
		g.speech = world.tick
		# "/me looks out to sea" is told of them and not said by them (shared.gd slash).
		var heard := [s.who,line,"me"] if id=="me" else [s.who,line]
		# At one of the two stones by Longreach it comes out of the other as well.
		var stone: Vector2 = World.Upper.across(g.fight.motion.point,g.fight.motion.storey) if id!="me" else Vector2.INF
		for listener in world.people.values():
			if not listener.ear():
				continue
			if world.gaol.muffled(g,listener):
				continue
			if hears(listener,g.fight.motion):
				send(listener.ear(),Protocol.S_HEAR,heard)
			elif stone.is_finite() and listener.fight.motion.storey==0 and World.Upper.hears(listener.eye(),stone):
				send(listener.ear(),Protocol.S_HEAR,[World.Upper.STONE,line])
		return
	if verb=="ask":
		g.request = number
		g.idle_tick = world.tick
		var question := Muse.tidy(key)
		if question and muse.enabled and g.speaker==id and World.Residents.within(g.fight.motion.point,id) and g.fight.player.health>0:
			muse.ask(s.who,id,question,world.clock.hour,world.people.keys().filter(func(who): return world.people[who].ear()),answered.bind(s.who,id))
		return
	var result: Dictionary = world.action(g,number,verb,id,key)
	if result.erase("sails"):
		cross(s,g)
		return
	if result.has("went"):
		log_line(("GM %s (%s) · goes to “%s”" % [s.who,s.account.name,result.went]) if g.gm else "%s went to “%s” at once" % [s.who,result.went])
		return
	if result:
		send(s.peer,Protocol.S_RECORD,[{},[],result,id])

# One more crossing (services.gd cross): out of the world and aboard, in port, with
# everything they have. They come back the way every newcomer does (land).
func cross(s: Session,g):
	var who: String = s.who
	if not g.book.sail_again():
		return
	g.dirty = true
	log_line("Crossing %s" % who)
	release(s)
	if world.people.has(who):
		# Something was after them all the same. They are only signed in again.
		world.people[who].book.voyage = {}
	enter(s,who)

# Whether somebody is near enough to hear what is said there. One who is a
# light hears what is said about the light, and not where their body lies.
static func hears(listener,from) -> bool:
	if listener.light:
		return from.storey==0 and listener.light.hears(from.point)
	return from.shares_space(listener.fight.motion) and from.point.distance_to(listener.fight.motion.point)<=16

# The answer to an open question, shown to whoever asked if they are still
# in that conversation. Words only.
func answered(line: String,who: String,id: String):
	var g = world.people.get(who)
	if g and g.peer and g.speaker==id:
		send(g.peer,Protocol.S_RECORD,[{},[],{"message":line if line else World.Services.Voices.shrug(g.book,World.Services.chance)},id])

# Everybody's name, once, on coming in, and whenever they ask. After that only who
# has come and gone (tell_who). It used to be every name to everybody each time.
func send_roster(s: Session):
	var names := by_character.keys().filter(func(who): return who==s.who or not world.hidden.has(who))
	names.sort()
	s.shared = [world.sharing.outgoing(s.who),world.sharing.incoming(s.who)]
	send(s.peer,Protocol.S_ROSTER,{"names":names,"out":s.shared[0],"in":s.shared[1],"friends":vault.friends_of(s.account)})
	tell_fallow(s,true)

# Which friends lie fallow (fallow.gd), so that nobody looks for them in vain, and how many
# there are down there, so that so many beds are taken. Nobody is told who the others are.
func tell_fallow(s: Session,always:=false):
	var now := [vault.friends_of(s.account).filter(world.fallow.lies),world.fallow.count()]
	if always or now!=s.fallow:
		s.fallow = now
		send(s.peer,Protocol.S_FALLOW,now)

func tell_who():
	if world.fallow.moved:
		world.fallow.moved = false
		for s in sessions.values():
			if s.who:
				tell_fallow(s)
	if not came and not went:
		return
	var news := Protocol.message(Protocol.S_CAME,[came.keys(),went.keys()])
	came.clear()
	went.clear()
	for s in sessions.values():
		if s.who:
			doors.send(s.peer,news)

# Whom they share with, if that has changed. Whenever it does, whoever it concerns
# has done it or has been told of it (server/sharing.gd).
func tell_shares(s: Session):
	var now := [world.sharing.outgoing(s.who),world.sharing.incoming(s.who)]
	if now!=s.shared:
		s.shared = now
		send(s.peer,Protocol.S_SHARES,now)

# Whoever counts this traveller as a friend hears that they have arrived.
# Not again when they are only back from a dropped connection.
func herald(who: String):
	if world.tick-departed.get(who,-RETURN_TICKS)<RETURN_TICKS:
		return
	for s in sessions.values():
		if s.who and s.who!=who and s.account.get("friends") is Array and who in s.account.friends:
			world.tell(s.who,World.Sharing.MARK+who+" has arrived.")

const LUCIDS_EVERY := 600        # ticks between two writes of what lucids have learned
var lucids_kept := 0
func keep_sky(whatever:=false):
	if world.weather.new_stars.changed:
		world.weather.new_stars.changed = not vault.keep_sky(world.weather.new_stars.record())
	if world.coach.changed:
		world.coach.changed = not vault.keep_coach(world.coach.short)
	if world.named.changed:
		world.named.changed = not vault.keep_named(world.named.falls)
	if world.gaol.changed:
		world.gaol.changed = not vault.keep_gaol(world.gaol.record())
	if world.lucids.changed and (whatever or world.tick-lucids_kept>=LUCIDS_EVERY):
		lucids_kept = world.tick
		world.lucids.changed = not vault.keep_lucids(world.lucids.record())

# ---------------------------------------------------------------- loop

const WEATHER_EVERY := 120       # ticks between one word of the weather and the next
const TRAILS_EVERY := 20         # and of the snow trodden down about each traveller

# How hard the server works: what each of the last ticks took and when it
# began, in millionths of a second, for the console's status. A tick may take a
# sixtieth of a second. When they take more the world falls behind.
const LOAD_TICKS := 600
const SHORT_OF_TIME := 13500     # microseconds a tick, over a second: from here on the world is thrifty,
const PLENTY := 9500             # and from here on it no longer has to be
const BEHIND := 57.0             # ticks a second, and fewer is worth a line in the log
var refilled := 0                # when the sessions' allowances last grew
var warned := -36000             # the tick of the last such line
var took := PackedInt64Array()
var began := PackedInt64Array()

var beat := Beat.new()           # and whether it owes the players a tick (beat.gd)

func _physics_process(_dt):
	if not started:
		return
	take_tick()
	if beat.again(Time.get_ticks_usec(),took[-1]) and started and closing<0:
		take_tick()

func take_tick():
	began.append(Time.get_ticks_usec())
	world.late = beat.late(began[-1])
	beat.ran(began[-1])
	doors.hear()
	run_tick()
	doors.pass_on()
	took.append(Time.get_ticks_usec()-began[-1])
	if took.size()>LOAD_TICKS:
		took.remove_at(0)
		began.remove_at(0)

# Before the world has to run slow, it thinks less often about what nobody can see
# the difference in (World.thrifty).
func spare_the_world():
	if took.size()<120:
		return
	var total := 0
	for i in range(took.size()-60,took.size()):
		total += took[i]
	if total>SHORT_OF_TIME*60:
		world.thrifty = true
	elif total<PLENTY*60:
		world.thrifty = false

func pace() -> float:
	return (began.size()-1)*1000000.0/(began[-1]-began[0]) if began.size()>1 else 60.0

func load_line() -> String:
	if took.size()<LOAD_TICKS:
		return "Load: measured ten seconds after the start."
	var sorted := took.duplicate()
	sorted.sort()
	var total := 0
	for t in took:
		total += t
	var out := "Load: %.1f ms a tick, 95 in 100 under %.1f, worst %.1f (%.1f is all there is) · %.1f of 60 ticks a second" % [
		total/1000.0/LOAD_TICKS,sorted[LOAD_TICKS*95/100]/1000.0,sorted[-1]/1000.0,1000.0/60,pace()]
	# What goes on beside it, each on a core of its own if there is one.
	var beside: Array = doors.effort()
	return out+"\nBeside it: %s of a core at the doors%s · %d saves waiting" % [
		", ".join(beside[0].map(func(p): return "%.0f%%" % p))," · %d rounds skipped" % beside[1] if beside[1] else "",world.scribe.backlog()]

func run_tick():
	pump_jobs()
	world.step()
	poll_admin()
	if world.tick%WEATHER_EVERY==0:
		var sky := Protocol.weather_bytes(world.weather)
		for s in sessions.values():
			if (s.who or s.passenger) and reachable(s.peer):
				doors.send(s.peer,sky)
	if world.tick%WEATHER_EVERY==0:
		world.weather.new_stars.tidy(world.weather.day)
		var stars := Protocol.sky_bytes(world.weather)
		for s in sessions.values():
			if s.who and s.sky!=stars and reachable(s.peer):
				s.sky = stars
				doors.send(s.peer,stars)
	if world.tick%60==0:
		keep_sky()
	if world.tick%TRAILS_EVERY==0:
		for s in sessions.values():
			if s.who and reachable(s.peer) and world.people.has(s.who) and not world.people[s.who].light:
				var g = world.people[s.who]
				var about: Array = world.weather.trails.news(g.fight.motion.point,g.paths)
				if about:
					doors.send(s.peer,PackedByteArray([Protocol.S_TRAILS])+world.weather.trails.pack(about))
	if world.tick%30==0:
		for s in sessions.values():
			var g = world.people.get(s.who) if s.who else null
			if g==null or not reachable(s.peer) or not (world.furrows.lines or g.furrowed):
				continue
			var shows: Array = [] if g.light or g.fight.motion.storey!=0 else world.furrows.about(g.fight.motion.point,world.habitat.roster.clock,world.habitat.roster.sight)
			if shows or g.furrowed:
				g.furrowed = not shows.is_empty()
				doors.send(s.peer,PackedByteArray([Protocol.S_FURROWS])+world.Furrows.pack(shows))
	for line in world.folk.said:
		var from: Vector2 = World.Residents.PEOPLE[line[0]].place
		for listener in world.people.values():
			# Nobody goes on asking for what this traveller has brought them.
			if listener.ear() and (listener.light.hears(from) if listener.light else from.distance_to(listener.fight.motion.point)<=16) and not World.Needs.settled(listener.book,line,world.today()):
				send(listener.ear(),Protocol.S_MURMUR,line)
	world.folk.said.clear()
	for note in world.notices:
		var peer = by_character.get(note[0])
		if peer:
			send(peer,Protocol.S_NOTICE,["alert" if note[2] else "social",note[1]])
			if sessions.has(peer):
				tell_shares(sessions[peer])
	world.notices.clear()
	for who in world.lucids.stirred:
		if by_character.has(who):
			send(by_character[who],Protocol.S_ORDERS,world.lucids.told(who))
	world.lucids.stirred.clear()
	if world.tick%ROSTER_EVERY==0:
		tell_who()
	for peer in drops.keys():
		if world.tick>=drops[peer]:
			drops.erase(peer)
			doors.send_away(peer)
	if world.tick%60==0:
		gm.step()
		housekeeping()
	if closing>=0:
		closing -= 1
		if closing<=0:
			get_tree().quit()
		return
	if world.tick%3!=0:
		return
	# By the clock and not by ticks: when those come late, nobody has sent more
	# than they should.
	var now := Time.get_ticks_usec()
	var gone := minf((now-refilled)/1000000.0,1.0)
	refilled = now
	for s in sessions.values():
		s.command_budget = minf(20,s.command_budget+12*gone)
		if s.strikes>0 and world.tick%180==0:
			s.strikes -= 1
	var telling: bool = world.making.hurried or world.tick%World.Hands.EVERY==0
	world.making.hurried = false
	var board = world.board()
	var letters := {}                # what each is told of whoever is about: the doors finish it
	var once                         # for whoever is a small light, if anybody is
	for s in sessions.values():
		if not s.who or not world.people.has(s.who):
			continue
		var g = world.people[s.who]
		if g.changed or g.fight.events:
			send(s.peer,Protocol.S_RECORD,[g.book.view() if g.changed else {},g.fight.events,{},""])
		if reachable(s.peer):
			if g.light:
				if not once:
					once = world.look()
				# They are told of everything afresh when they are on their feet again.
				g.afresh = true
				doors.send(s.peer,Protocol.encode_snapshot(world.snapshot(g,once),world.habitat.actors,once.packed),Protocol.CH_SNAPSHOT,false)
			else:
				letters[s.peer] = World.Picture.letter(world,g,board)
			# The works in sight go in a datagram of their own (Protocol.DATAGRAM).
			var works: PackedByteArray = world.making.message(s.who) if telling and not g.light else PackedByteArray()
			if works:
				doors.send(s.peer,works,Protocol.CH_WORK,false)
	if letters:
		doors.tell(board,letters)
	for g in world.people.values():
		g.fight.events.clear()
		g.changed = false

func housekeeping():
	var now := Time.get_ticks_msec()
	spare_the_world()
	if took.size()==LOAD_TICKS and pace()<BEHIND and world.tick-warned>=18000:
		warned = world.tick
		log_line("The world is running slow with %d in it. %s" % [by_character.size(),load_line().get_slice("\n",0)])
	if vault.lost:
		log_line("Another process took the world data lock. Closing without further saves.")
		started = false
		world.scribe.close(false)
		get_tree().quit(1)
		return
	world.scribe.nudge()
	if packer and not packer.is_alive():
		end_backup()
	for peer in gates.keys():
		if now-gates[peer].since>40000 and not drops.has(peer):
			drop(peer,0)
	for s in sessions.values():
		if s.who and world.people.has(s.who) and reachable(s.peer):
			world.people[s.who].delay = doors.delays.get(s.peer,0.0)
	var idle_ticks: int = settings.values.idle_minutes*3600
	for s in sessions.values():
		if drops.has(s.peer):
			continue
		if s.who and world.people.has(s.who) and world.tick-world.people[s.who].idle_tick>idle_ticks:
			log_line("Idle "+s.who)
			close(s.peer,"idle","You were still for a long while, so the server saved and signed you out.")
		elif not s.who and world.tick-s.gate_tick>GATE_MINUTES*3600:
			close(s.peer,"idle","Signed out after a long wait at the gate.")
	var unix := Time.get_unix_time_from_system()
	for key in attempts.keys():
		if attempts[key].is_empty() or now-attempts[key][-1]>60000:
			attempts.erase(key)
	for key in failures.keys():
		if unix>maxf(failures[key].until,failures[key].get("last",0))+900:
			failures.erase(key)
	vault.expire_tokens()
	vault.keep_tokens()
	if stop_file and FileAccess.file_exists(stop_file):
		stop_file = ""
		shutdown("The server is closing. Your traveler is saved.")
	if not packer and closing<0 and now-last_backup>settings.values.backup_hours*3600000:
		begin_backup("auto")

func save_all():
	for g in world.people.values():
		world.fallow.leave(g)
	world.lucids.changed = true      # and who has begun to know whom
	keep_sky(true)
	vault.keep_tokens()
	for g in world.people.values():
		g.dirty = true
		world.checkpoint(g)

# The world as it is at this moment, on a thread of its own, and nobody waits for it
# (server/bundle.gd). Everything that has changed is handed over first.
func begin_backup(label: String):
	keep_sky(true)
	for g in world.people.values():
		if g.dirty:
			world.checkpoint(g)
	last_backup = Time.get_ticks_msec()
	packing = Bundle.new(vault,label)
	packing.open(world.scribe)
	packer = Thread.new()
	packer.start(packing.run,Thread.PRIORITY_LOW)

# When it is done, or else this waits until it is.
func end_backup():
	var name: String = packer.wait_to_finish()
	packer = null
	if name:
		if not vault.lost:
			vault.prune_backups(settings.values.backup_keep)
		log_line("Backup %s in %.1f s" % [vault.path(name),packing.seconds])
	else:
		log_line("BACKUP FAILED: %s. Older backups were kept. Check free disk space." % packing.problem)
	for where in awaiting:
		answer("Backup written: "+vault.path(name) if name else "Backup failed: "+packing.problem,where)
	awaiting.clear()
	packing = null

# For the console and the admin tool, which hear of it when it is done.
func ask_backup() -> String:
	if packer:
		return "A backup is being made already. Ask again in a moment."
	begin_backup("manual")
	return Admin.WHEN_DONE

func shutdown(reason: String):
	if closing>=0:
		return
	log_line("Closing: "+reason)
	for s in sessions.values():
		send(s.peer,Protocol.S_CLOSE,["shutdown",reason])
	world.making.close()
	for g in world.people.values():
		world.paid(g)
		world.give_back(g.who)
	save_all()
	if packer:
		end_backup()
	begin_backup("stop")
	closing = 45

func _exit_tree():
	if world and started:
		save_all()
		world.scribe.close()
		if world.scribe.troubled:
			log_line("SAVE FAILED for %s. Check free disk space." % ", ".join(world.scribe.failures()))
		log_line("Kettlewick closed. Saves %d total us %d" % [world.writes,world.write_usec])
	if world and world.scribe:
		world.scribe.close()
		Archive.scribe = null
	if packer:
		end_backup()
	if vault:
		vault.release()
	doors.close()
