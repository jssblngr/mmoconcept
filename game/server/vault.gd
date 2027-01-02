extends RefCounted

# Persistent server data under one portable directory:
#   server.cfg        settings, created with comments on first start
#   identity/         DTLS key (private) and certificate (public)
#   accounts/         one JSON file per account, keyed by lowercase name
#   characters/       one archive per traveler, keyed by display name
#   invites.json      outstanding invitation codes
#   sessions.json     who may come straight back in, for half a day. Not in backups
#   lucid.json        who has travelled with whom, and what sleepers have dreamt
#   gaol.json         who is shut in the gaol, until when, and where they were fetched from
#   backups/          automatic ZIP snapshots, newest kept
#   admin/inbox       commands from the admin tool while the server runs
#   connect.cfg       public address and certificate for client packages
#
# One process owns the directory at a time (server.lock). Every file write
# goes through the same flushed temporary and rename as character archives.

const Archive = preload("res://archive.gd")
const Content = preload("res://content.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Bundle = preload("res://server/bundle.gd")
const KDF := "pbkdf2-sha256"
const DEFAULT_ITERATIONS := 600000
const MIN_PASSWORD := 8
const MAX_PASSWORD := 128

var root := ""
var iterations := DEFAULT_ITERATIONS
var accounts := {}     # lowercase name -> account dictionary
var by_id := {}        # account id -> lowercase name
var owners := {}       # character display name -> account id
var invites := {}      # CODE -> {"uses": n, "expires": unix, "note": text}
var crypto := Crypto.new()

func _init(directory: String):
	root = directory if directory.ends_with("/") else directory+"/"

func path(relative: String) -> String:
	return root+relative

func characters_dir() -> String:
	return path("characters/")

func prepare() -> String:
	for sub in ["accounts","characters","identity","backups","admin/inbox","admin/outbox","logs"]:
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path(sub)))!=OK:
			return "Cannot create "+path(sub)
	return ""

# ---------------------------------------------------------------- locking

func lock_path() -> String:
	return ProjectSettings.globalize_path(path("server.lock"))

# The lock holds "pid unix-time". A running server refreshes the time every
# few seconds, so a lock left by a crash goes stale on its own. Process
# lookups are not portable (Godot only sees its own children).
#
# It does so on a thread of its own (hold). When the world's thread did, a world
# that stood still for longer than this looked like one that had crashed: the
# admin tool then changed its files, and the server gave up without saving.
const LOCK_STALE := 20
const LOCK_EVERY := 2000     # ms

var lost := false            # somebody else has taken the world over
var _holding := Thread.new()
var _over := false

func holder() -> int:
	if not FileAccess.file_exists(lock_path()):
		return 0
	var parts := FileAccess.get_file_as_string(lock_path()).strip_edges().split(" ")
	var pid := parts[0].to_int()
	var stamp := parts[1].to_int() if parts.size()>1 else 0
	if pid>0 and pid!=OS.get_process_id() and Time.get_unix_time_from_system()-stamp<LOCK_STALE:
		return pid
	return 0

func owns_lock() -> bool:
	return FileAccess.file_exists(lock_path()) and FileAccess.get_file_as_string(lock_path()).strip_edges().split(" ")[0].to_int()==OS.get_process_id()

func acquire() -> bool:
	if holder():
		return false
	return refresh_lock()

# Written over in place when it is ours already: whoever looks never finds it
# empty, and a full disk has room for it.
func refresh_lock() -> bool:
	var file := FileAccess.open(lock_path(),FileAccess.READ_WRITE if owns_lock() else FileAccess.WRITE)
	if not file:
		return false
	file.store_string("%d %d" % [OS.get_process_id(),int(Time.get_unix_time_from_system())])
	file.close()
	return true

# Keeps the lock fresh from now on, whatever the world is doing, until release().
func hold():
	lost = false
	_over = false
	_holding.start(_beat)

func _beat():
	var since := Time.get_ticks_msec()
	while not _over:
		OS.delay_msec(50)
		if Time.get_ticks_msec()-since<LOCK_EVERY:
			continue
		since = Time.get_ticks_msec()
		if not owns_lock():
			lost = true
			return
		refresh_lock()

func release():
	if _holding.is_started():
		_over = true
		_holding.wait_to_finish()
	if owns_lock():
		DirAccess.remove_absolute(lock_path())

# ---------------------------------------------------------------- files

static func write_json(file_path: String,data) -> bool:
	var base := ProjectSettings.globalize_path(file_path)
	if not Archive.put_checked(base,JSON.stringify(data,"\t",true,true)):
		return false
	# Only a readable current file becomes the fallback copy.
	var good := false
	if FileAccess.file_exists(base):
		var parser := JSON.new()
		good = parser.parse(FileAccess.get_file_as_string(base))==OK and parser.data is Dictionary
		if not good:
			DirAccess.remove_absolute(base)
	return Archive.take_place(base,good)

static func read_json(file_path: String):
	for suffix in [".new","",".bak"]:
		if FileAccess.file_exists(file_path+suffix):
			var parser := JSON.new()
			if parser.parse(FileAccess.get_file_as_string(file_path+suffix))==OK and parser.data is Dictionary:
				return parser.data
	return null

# ---------------------------------------------------------------- loading

func load_all() -> String:
	accounts.clear()
	by_id.clear()
	owners.clear()
	for file in DirAccess.get_files_at(path("accounts")):
		if not file.ends_with(".json"):
			continue
		var data = read_json(path("accounts/"+file))
		if not valid_account(data) or data.name!=file.get_basename():
			return "Unreadable account file "+file+". Restore it from backups/ before starting."
		accounts[data.name] = data
		by_id[data.id] = data.name
	for who in character_names():
		var data = read_json(characters_dir()+who+".json")
		var owner = data.get("owner","") if data else ""
		owners[who] = owner if owner is String else ""
	var saved = read_json(path("invites.json"))
	invites = saved if saved else {}
	load_tokens()
	return ""

func character_names() -> Array:
	var names := {}
	for file in DirAccess.get_files_at(characters_dir()):
		for suffix in [".json.new",".json.bak",".json"]:
			if file.ends_with(suffix):
				names[file.trim_suffix(suffix)] = true
				break
	return names.keys()

static func valid_account(d) -> bool:
	if not d is Dictionary:
		return false
	for key in ["id","name","display","created"]:
		if not d.get(key) is String:
			return false
	var h = d.get("hash")
	return h is Dictionary and h.get("kdf")==KDF and h.get("salt") is String and h.get("key") is String and h.get("iterations") is float and d.get("disabled") is bool

# ---------------------------------------------------------------- names

# Kept from travelers besides the names in the game: whoever runs it, what the server is
# called unless the host says otherwise, the town's ids, and the word for all of them
# (admin.gd reset-ranks).
const KEPT := ["admin","server","host","system","moderator","gm","gamemaster","everyone","kettlewick","gullcross","tallowquay"]

static func canonical(account: String) -> String:
	return account.strip_edges().to_lower()

# Windows treats these as devices, whatever the extension, so a server on a
# Windows PC could never save an account or traveler named after one.
static func device_name(text: String) -> bool:
	var base := text.to_lower().get_slice(".",0)
	if base in ["con","prn","aux","nul"]:
		return true
	return base.length()==4 and (base.begins_with("com") or base.begins_with("lpt")) and base[3] in "123456789"

static func valid_account_name(account: String) -> bool:
	if device_name(account):
		return false
	if account.length()<3 or account.length()>24 or not (account[0]>="a" and account[0]<="z" or account[0]>="0" and account[0]<="9"):
		return false
	for c in account:
		if not ((c>="a" and c<="z") or (c>="0" and c<="9") or c in ["_","-","."]):
			return false
	return true

# Nobody can pass for somebody who is in the game already, or for whoever runs it. Only
# the name itself is kept: Tarna is free, though Tarn isn't. This is asked when a traveler
# is made and never again (server/host.gd), so nobody loses theirs to somebody who is
# written into the game later.
static func reserved(who: String) -> bool:
	var asked := who.to_lower()
	return asked in KEPT or names_in_game().any(func(known): return asked in known.to_lower().split(" "))

# Everybody in the game who has a name, as the files in data/ have them now, and the town.
# Every word of it counts: Sergeant Lull is Lull to most people.
static func names_in_game() -> Array:
	var names := Content.names()
	var residents := Content.data("residents")
	var voyage := Content.data("voyage")
	var out := [names.places.tallowquay,voyage.captain.name,voyage.barber.name]
	for id in residents:
		out.append(residents[id].title.split("  ·")[0])
	for id in voyage.people:
		out.append(voyage.people[id].name)
	for id in Content.data("named").creatures:
		out.append(names.creatures[id])
	return out

func name_taken(who: String) -> bool:
	for existing in owners:
		if existing.to_lower()==who.to_lower():
			return true
	return false

func characters_of(account_id: String) -> Array:
	var list := []
	for who in owners:
		if owners[who]==account_id:
			list.append(who)
	list.sort()
	return list

# ---------------------------------------------------------------- passwords

func random_hex(bytes: int) -> String:
	return crypto.generate_random_bytes(bytes).hex_encode()

# PBKDF2-HMAC-SHA256 (RFC 8018) from Godot's mbedTLS HMAC. Verified against
# published test vectors in tests/accounts.gd. Runs on a worker thread.
static func pbkdf2(password: PackedByteArray,salt: PackedByteArray,rounds: int,length:=32) -> PackedByteArray:
	var c := Crypto.new()
	var out := PackedByteArray()
	var block := 1
	while out.size()<length:
		var s := salt.duplicate()
		s.append_array(PackedByteArray([block>>24&255,block>>16&255,block>>8&255,block&255]))
		var u := c.hmac_digest(HashingContext.HASH_SHA256,password,s)
		var words := u.to_int64_array()
		for i in rounds-1:
			u = c.hmac_digest(HashingContext.HASH_SHA256,password,u)
			var next := u.to_int64_array()
			for w in 4:
				words[w] ^= next[w]
		out.append_array(words.to_byte_array())
		block += 1
	return out.slice(0,length)

static func derive(password: String,salt_hex: String,rounds: int) -> String:
	return pbkdf2(password.to_utf8_buffer(),salt_hex.hex_decode(),rounds).hex_encode()

func new_hash(password: String) -> Dictionary:
	var salt := random_hex(16)
	return {"kdf":KDF,"iterations":iterations,"salt":salt,"key":derive(password,salt,iterations)}

# Equal-time comparison of two hex digests.
static func same(a: String,b: String) -> bool:
	if a.length()!=b.length():
		return false
	var diff := 0
	for i in a.length():
		diff |= a.unicode_at(i)^b.unicode_at(i)
	return diff==0

static func password_problem(account: String,password: String) -> String:
	if password.length()<MIN_PASSWORD:
		return "Use a password of at least %d characters." % MIN_PASSWORD
	if password.length()>MAX_PASSWORD:
		return "That password is too long."
	if password.to_lower()==account.to_lower():
		return "Choose a password different from the account name."
	return ""

# ---------------------------------------------------------------- accounts

func save_account(account: Dictionary) -> bool:
	return write_json(path("accounts/"+account.name+".json"),account)

# ---------------------------------------------------------------- friends

# Travelers this account keeps track of (0.47), by name, whichever of its own
# travelers is playing. One-way and private: nobody is told they were added,
# and only the account itself is ever sent its list.
const MAX_FRIENDS := 60

func friends_of(account: Dictionary) -> Array:
	var list = account.get("friends")
	return list.filter(func(who): return who is String and owners.has(who)) if list is Array else []

# Both return what to tell the traveller.
func befriend(account: Dictionary,who: String) -> String:
	if not owners.has(who):
		return "No traveler by that name has been here."
	if owners[who]==account.id:
		return "That’s one of your own travelers."
	var list := friends_of(account)
	if who in list:
		return who+" is already among your friends."
	if list.size()>=MAX_FRIENDS:
		return "Your friends list is full. Remove someone first."
	list.append(who)
	list.sort()
	return keep_friends(account,list,who+" is now among your friends.")

func unfriend(account: Dictionary,who: String) -> String:
	var list := friends_of(account)
	if who not in list:
		return "They aren’t among your friends."
	list.erase(who)
	return keep_friends(account,list,who+" is no longer among your friends.")

func keep_friends(account: Dictionary,list: Array,line: String) -> String:
	var before = account.get("friends")
	account.friends = list
	if save_account(account):
		return line
	if before is Array:
		account.friends = before
	else:
		account.erase("friends")
	return "The server could not save that. Tell your host."

# Called on the main thread with a hash computed on a worker.
func create_account(account: String,display: String,hashed: Dictionary,flags:={}) -> Dictionary:
	var name := canonical(account)
	if accounts.has(name):
		return {}
	var data := {"id":random_hex(8),"name":name,"display":display,"created":Time.get_datetime_string_from_system(true),
		"hash":hashed,"disabled":false,"last_login":""}
	data.merge(flags)
	if not save_account(data):
		return {}
	accounts[name] = data
	by_id[data.id] = name
	return data

func touch_login(account: Dictionary):
	account.last_login = Time.get_datetime_string_from_system(true)
	save_account(account)

# ---------------------------------------------------------------- coming back in

# Whoever has signed in may come straight back after a dropped connection, by a
# token that only their game knows, for half a day. It is kept here so that
# a restart does not send everybody to look for their password. Only its digest is, from
# which nobody can find the token.
const TOKENS := "sessions.json"
const TOKEN_HOURS := 12
const TOKENS_EACH := 4       # an account's newest

var tokens := {}             # sha256(token) -> {"account": name, "expires": unix}
var tokens_changed := false
var _token_file := Archive.new()

static func digest(text: String) -> String:
	return text.sha256_text()

func load_tokens():
	tokens.clear()
	tokens_changed = false
	_token_file.primary_ok = false
	var found = read_json(path(TOKENS))
	var saved: Dictionary = found if found else {}
	_token_file.primary_ok = FileAccess.file_exists(path(TOKENS)) and JSON.parse_string(FileAccess.get_file_as_string(path(TOKENS))) is Dictionary
	var now := Time.get_unix_time_from_system()
	for key in saved:
		var t = saved[key]
		if key.length()==64 and t is Dictionary and accounts.has(t.get("account")) and t.get("expires") is float and t.expires>now and t.expires<now+TOKEN_HOURS*3600+60:
			tokens[key] = {"account":t.account,"expires":t.expires}

func new_token(account_name: String) -> String:
	var token := random_hex(32)
	var theirs := tokens.keys().filter(func(key): return tokens[key].account==account_name)
	if theirs.size()>=TOKENS_EACH:
		theirs.sort_custom(func(a,b): return tokens[a].expires<tokens[b].expires)
		for key in theirs.slice(0,theirs.size()-TOKENS_EACH+1):
			tokens.erase(key)
	tokens[digest(token)] = {"account":account_name,"expires":Time.get_unix_time_from_system()+TOKEN_HOURS*3600}
	tokens_changed = true
	return token

# Whose token this is, or nothing. It is good for another half a day from now.
func returning(token: String):
	var t = tokens.get(digest(token))
	if not t or Time.get_unix_time_from_system()>t.expires or not accounts.has(t.account):
		return null
	t.expires = Time.get_unix_time_from_system()+TOKEN_HOURS*3600
	tokens_changed = true
	return accounts[t.account]

func revoke_tokens(account_name: String):
	for key in tokens.keys():
		if tokens[key].account==account_name:
			tokens.erase(key)
			tokens_changed = true
	keep_tokens()

func expire_tokens():
	var now := Time.get_unix_time_from_system()
	for key in tokens.keys():
		if now>tokens[key].expires:
			tokens.erase(key)
			tokens_changed = true

func keep_tokens():
	if not tokens_changed:
		return
	tokens_changed = false
	var scribe = Archive.scribe
	if scribe:
		scribe.put(path(TOKENS),TOKENS,tokens,_token_file)
	elif not _token_file.put(path(TOKENS),tokens):
		tokens_changed = true

# ---------------------------------------------------------------- invites

# The number the weather follows from (weather.gd), drawn once and kept with the
# world. It never leaves this computer: it would foretell every storm.
func weather_seed() -> int:
	var saved = read_json(path("weather.json"))
	if saved and str(saved.get("seed","")).is_valid_hex_number():
		return str(saved.seed).hex_to_int()
	var drawn := crypto.generate_random_bytes(6).hex_encode()
	write_json(path("weather.json"),{"seed":drawn})
	return drawn.hex_to_int()

# The stars that are out for a while (new_stars.gd).
func sky():
	return read_json(path("sky.json"))

func keep_sky(data: Dictionary) -> bool:
	return write_json(path("sky.json"),data)

# Since when Fort Rostock has gone without, and where Barrow lies (haul.gd dearer).
func coach():
	return read_json(path("coach.json"))

func keep_coach(data: Dictionary) -> bool:
	return write_json(path("coach.json"),data)

# How often each creature with a name has fallen for nothing (named.gd).
func named():
	return read_json(path("named.json"))

func keep_named(data: Dictionary) -> bool:
	return write_json(path("named.json"),data)

# Who has travelled with whom, and what sleepers have dreamt (server/lucid.gd).
func lucids():
	return read_json(path("lucid.json"))

func keep_lucids(data: Dictionary) -> bool:
	return write_json(path("lucid.json"),data)

# Who is shut in the gaol (server/gaol.gd).
func gaol():
	return read_json(path("gaol.json"))

func keep_gaol(data: Dictionary) -> bool:
	return write_json(path("gaol.json"),data)

func save_invites() -> bool:
	return write_json(path("invites.json"),invites)

func make_invite(uses:=1,days:=7.0,note:="") -> String:
	const LETTERS := "ACDEFGHJKLMNPQRTUVWXY3479"
	var code := ""
	var bytes := crypto.generate_random_bytes(12)
	for i in 12:
		code += LETTERS[bytes[i]%LETTERS.length()]
		if i%4==3 and i<11:
			code += "-"
	invites[code] = {"uses":uses,"expires":Time.get_unix_time_from_system()+days*86400,"note":note}
	save_invites()
	return code

static func clean_code(code: String) -> String:
	return code.strip_edges().to_upper().replace(" ","")

func invite_ok(code: String) -> bool:
	var entry = invites.get(clean_code(code))
	return entry is Dictionary and entry.uses>0 and Time.get_unix_time_from_system()<entry.expires

func spend_invite(code: String):
	var key := clean_code(code)
	invites[key].uses -= 1
	if invites[key].uses<=0:
		invites.erase(key)
	save_invites()

# One-time recovery code set by the host. Stored only as a digest.
func make_recovery(account: Dictionary) -> String:
	var code := make_invite(1,1,"recovery")
	invites.erase(code)
	save_invites()
	var digest := crypto.hmac_digest(HashingContext.HASH_SHA256,account.id.to_utf8_buffer(),code.to_utf8_buffer()).hex_encode()
	account.recovery = {"digest":digest,"expires":Time.get_unix_time_from_system()+86400}
	save_account(account)
	return code

func recovery_ok(account: Dictionary,code: String) -> bool:
	var r = account.get("recovery")
	if not r is Dictionary or Time.get_unix_time_from_system()>r.get("expires",0):
		return false
	var digest := crypto.hmac_digest(HashingContext.HASH_SHA256,account.id.to_utf8_buffer(),clean_code(code).to_utf8_buffer()).hex_encode()
	return same(digest,r.get("digest",""))

# ---------------------------------------------------------------- backups

static func stamp() -> String:
	return Time.get_datetime_string_from_system(true).replace(":","").replace("-","").replace("T","-")

# What a backup holds, and nothing else is put back from one.
const KEPT_FILES := ["server.cfg","invites.json","weather.json","sky.json","coach.json","named.json","lucid.json","gaol.json"]
const KEPT_FOLDERS := ["accounts","characters","identity"]

static func backed_up(file: String) -> bool:
	return not file.ends_with(".new") and (file in KEPT_FILES or file.get_base_dir() in KEPT_FOLDERS)

func backup_files() -> Array:
	var files := KEPT_FILES.duplicate()
	for dir in KEPT_FOLDERS:
		for file in DirAccess.get_files_at(path(dir)):
			files.append(dir+"/"+file)
	return files.filter(func(f): return backed_up(f) and FileAccess.file_exists(path(f)))

# At once, and whoever asks waits. A running server has better (host.gd begin_backup).
func backup(label:="") -> String:
	var bundle := Bundle.new(self,label)
	bundle.open(Archive.scribe)
	var name: String = bundle.run()
	if not name:
		push_error("Backup failed: "+bundle.problem)
	return name

const BACKUP_DAYS := 7

# The newest few stay, and beside them the last of each day for the newest days that have
# one. Those made at a start are counted apart from the others: a server that falls over
# and starts again by itself makes one every half minute, for as long as nobody looks, and
# those must not push out the ones from before.
# Not while one is being made: what is left of one that never got done goes too.
func prune_backups(keep: int):
	var all := Array(DirAccess.get_files_at(path("backups"))).filter(func(f): return f.begins_with("world-"))
	for part in all.filter(func(f): return f.ends_with(".zip.part")):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path("backups/"+part)))
	var zips := all.filter(func(f): return f.ends_with(".zip"))
	zips.sort()
	zips.reverse()
	var kept := zips.slice(0,keep)
	for starts in [true,false]:
		var days := {}     # "world-20270101" -> the last one of that day
		for zip in zips:
			if zip.ends_with("-start.zip")==starts and days.size()<BACKUP_DAYS:
				days.get_or_add(zip.left(14),zip)
		kept.append_array(days.values())
	for zip in zips:
		if zip not in kept:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path("backups/"+zip)))

# Server must be stopped. Current data moves aside, never deleted.
func restore(zip_path: String) -> String:
	if not FileAccess.file_exists(zip_path):
		return "Cannot open "+zip_path
	# All of it is unpacked once before anything here is touched.
	var files := []
	var sound := Bundle.unpack(zip_path,func(file: String,_bytes: PackedByteArray):
		files.append(file)
		return true)
	for f in files:
		if f.begins_with("/") or ".." in f or not (f in KEPT_FILES or f.get_base_dir() in KEPT_FOLDERS):
			return "Unexpected entry "+f+" in backup."
	if not sound:
		return "That archive is damaged, or is not a ZIP. Nothing here has changed."
	if not files.any(func(f): return f.begins_with("accounts/")) or not files.any(func(f): return f.begins_with("characters/")):
		return "That archive does not look like a world backup."
	var aside := "replaced-"+stamp()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path(aside)))
	# Nobody is signed in to the world as it was then.
	for entry in KEPT_FOLDERS+KEPT_FILES+[TOKENS,TOKENS+".bak"]:
		var from := ProjectSettings.globalize_path(path(entry))
		if FileAccess.file_exists(from) or DirAccess.dir_exists_absolute(from):
			DirAccess.rename_absolute(from,ProjectSettings.globalize_path(path(aside+"/"+entry)))
	tokens.clear()
	tokens_changed = false
	_token_file.primary_ok = false
	prepare()
	var failed := [""]
	Bundle.unpack(zip_path,func(file: String,bytes: PackedByteArray):
		var out := FileAccess.open(path(file),FileAccess.WRITE)
		if not out or not out.store_buffer(bytes) and bytes:
			failed[0] = "Could not write %s (%s). Previous data is in %s; move it back by hand." % [file,error_string(FileAccess.get_open_error()),path(aside)]
			return false
		out.close()
		return true)
	if failed[0]:
		return failed[0]
	return "Restored "+str(files.size())+" files. Previous data kept in "+path(aside)

# ---------------------------------------------------------------- import

# Copy a legacy archive onto an account. The source file is never modified.
func import_character(source: String,account_name: String,rename:="") -> String:
	var account = accounts.get(canonical(account_name))
	if not account:
		return "No account named "+account_name+"."
	var file := source.get_file()
	var who := rename if rename else file.trim_suffix(".json").capitalize()
	if file=="clearing-v1.json" and not rename:
		return "Give the solo traveler a name: import <file> <account> <Name>"
	if not preload("res://world.gd").valid_name(who) or device_name(who):
		return who+" is not a valid traveler name (2–16 letters, not CON, PRN, AUX or NUL)."
	if name_taken(who):
		return who+" already exists on this server."
	# Read only the named file. Archive.read could promote a sibling .new,
	# and the source directory must stay exactly as it was.
	var parser := JSON.new()
	if not FileAccess.file_exists(source) or parser.parse(FileAccess.get_file_as_string(source))!=OK:
		return "Could not read "+source+"."
	var data = parser.data
	if not Archive.new().valid(data,Wardrobe.ITEMS,Wardrobe.LESSONS) or data.get("version",0)>Archive.NEWEST:
		return "Could not read a valid traveler from "+source+"."
	if data.get("owner") is String and data.owner and data.owner!=account.id:
		return "That archive already belongs to another account."
	if not data.has("version"):
		return "Very old profiles have no position. Open them once in 0.35 solo before importing."
	data.owner = account.id
	data.imported = source.get_file()+" "+Time.get_datetime_string_from_system(true)
	var writer := Archive.new()
	if not writer.write(characters_dir()+who+".json",data):
		return "Could not write "+who+"."
	owners[who] = account.id
	return "Imported "+who+" for "+account.name+" from "+source+". The original file is unchanged."
