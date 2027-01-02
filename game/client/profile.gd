extends RefCounted

# Client preferences in user://client.cfg. Never stores a password.
# A connect.cfg beside the game (from the host's client package) supplies the
# server address and its certificate. Without one it goes to HOME, and the first
# successful contact pins the certificate, like SSH, and later changes are refused.

const Protocol = preload("res://protocol.gd")
const FILE := "user://client.cfg"
# The friends' world, where a packaged game goes until it is told of another (the creator,
# 2 January 2027). Everybody can read this, so it is an address and nothing more: an
# invitation is still needed. It carries no certificate, so the first visit pins it.
const HOME := "216.155.129.67"
var cfg := ConfigFile.new()
var bundled := {}

func _init():
	cfg.load(FILE)
	for candidate in bundle_paths():
		var c := ConfigFile.new()
		if FileAccess.file_exists(candidate) and c.load(candidate)==OK and str(c.get_value("server","address","")).strip_edges():
			bundled = {"name":str(c.get_value("server","name","Kettlewick")),"address":str(c.get_value("server","address","")).strip_edges(),
				"port":int(c.get_value("server","port",Protocol.DEFAULT_PORT)),"certificate":str(c.get_value("server","certificate",""))}
			if bundled.certificate:
				pin(bundled.address,bundled.port,bundled.certificate)
			break

static func bundle_paths() -> Array:
	if not OS.has_feature("template"):
		return []
	var base := OS.get_executable_path().get_base_dir()
	var paths := [base.path_join("connect.cfg")]
	if base.ends_with(".app/Contents/MacOS"):
		paths.append(base.get_base_dir().path_join("Resources/connect.cfg"))
		paths.append(base.get_base_dir().get_base_dir().get_base_dir().path_join("connect.cfg"))
	return paths

func save():
	put_down(cfg)

# Whole or not at all: another window of the game may be reading the file just then, and
# would take half of it for all there is.
static func put_down(file: ConfigFile):
	var aside := "%s.%d.new" % [FILE,OS.get_process_id()]
	if file.save(aside)!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(aside),ProjectSettings.globalize_path(FILE))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(aside))
		file.save(FILE)

# Settings that belong to the whole game, solo too (sound, picture). An online
# session has its own copy of the file, here, and saves it later: give that the
# same values, or it would undo them.
static func keep(net,section: String,values: Dictionary):
	var file := ConfigFile.new()
	file.load(FILE)
	var copies := [file]
	if net and net.get("profile"):
		copies.append(net.profile.cfg)
	for copy in copies:
		for key_ in values:
			copy.set_value(section,key_,values[key_])
	put_down(file)

func server() -> Dictionary:
	var address := str(cfg.get_value("server","address",""))
	if address:
		return {"name":str(cfg.get_value("server","name","")),"address":address,"port":int(cfg.get_value("server","port",Protocol.DEFAULT_PORT))}
	if bundled:
		return bundled.duplicate()
	return usual(OS.has_feature("template"))

# Where it goes that nobody has said anything to.
static func usual(packaged: bool) -> Dictionary:
	if packaged:
		return {"name":"","address":HOME,"port":Protocol.DEFAULT_PORT}
	return {"name":"Local development","address":"127.0.0.1","port":Protocol.DEFAULT_PORT}

func set_server(address: String,port: int):
	if bundled and address==bundled.address and port==bundled.port:
		use_bundled()
	else:
		cfg.set_value("server","address",address)
		cfg.set_value("server","port",port)
		cfg.set_value("server","name","")
	save()

func use_bundled():
	if cfg.has_section("server"):
		cfg.erase_section("server")
	save()

func remembered_account() -> String:
	return str(cfg.get_value("account","name","")) if cfg.get_value("account","remember",true) else ""

func remember(account: String,enabled: bool):
	cfg.set_value("account","remember",enabled)
	cfg.set_value("account","name",account if enabled else "")
	save()

static func key(address: String,port: int) -> String:
	return address.to_lower()+"_"+str(port)

func pinned(address: String,port: int) -> String:
	return Protocol.clean_pem(str(cfg.get_value("pins",key(address,port),"")))

func pin(address: String,port: int,pem: String):
	cfg.set_value("pins",key(address,port),Protocol.clean_pem(pem))
	save()

func forget(address: String,port: int):
	if cfg.has_section_key("pins",key(address,port)):
		cfg.erase_section_key("pins",key(address,port))
		save()
