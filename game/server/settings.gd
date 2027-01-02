extends RefCounted

# server.cfg in the data directory. Created with defaults and comments on
# first start. Edit while the server is stopped, then start it again.

const Protocol = preload("res://protocol.gd")
const DEFAULTS := {
	"name":"Kettlewick",
	"public_address":"",
	"bind_address":"*",
	"port":Protocol.DEFAULT_PORT,
	"registration":"invite",
	"max_players":24,
	"max_connections":48,
	"doors":0,
	"characters_per_account":4,
	"idle_minutes":60,
	"backup_hours":6.0,
	"backup_keep":30,
	"auth_per_minute":8,
	"password_iterations":600000,
	"beta_bonus":1,
	"motd":"",
	"teleport":false,
}
const MOST_BONUS := 100
const NOTES := """; Thrice Owed dedicated server settings.
; Stop the server before editing. Lines starting with ; are comments.
;
; name                  Shown to players at the gate.
; public_address        Hostname or IP your friends type, written into
;                       connect.cfg for client packages. Leave empty to fill
;                       in when packaging.
; bind_address          * listens on every interface. 127.0.0.1 is local only.
; port                  UDP port. Forward or allow this port only once you
;                       have decided to put the server online.
; registration          invite (codes from the admin tool), open or closed.
; max_players           Travelers in the world at once.
; max_connections       Including people still at the gate.
; doors                 How many UDP ports to use, from port on. 0 chooses: one
;                       for every hundred of max_players. Forward all of them.
; characters_per_account
; idle_minutes          Save and sign out travelers with no input this long.
; backup_hours          Automatic backup interval. Backups also run at start
;                       and at a clean stop.
; backup_keep           How many of the newest backups to keep. Beside them stays
;                       the last of each day for a week, 14 more at most.
; auth_per_minute       Sign-in attempts allowed per address each minute.
; password_iterations   PBKDF2-SHA256 rounds for new or changed passwords.
; beta_bonus            For a closed beta: how many times over everything teaches
;                       whoever wears the moonstone amulet. 25 is about a week to the
;                       high end. 1 switches it off, and then the amulet is only a
;                       keepsake and nobody new gets one.
; motd                  Short welcome line shown at the gate.
; teleport              true lets everybody go anywhere at once, from a list
;                       of places under Shift+F12. For playtests: the list
;                       also names what there is to find. Nothing else on it.
"""

var values := DEFAULTS.duplicate()
var file := ""

func load_from(path: String,overrides:={}) -> String:
	file = path
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(path):
		if cfg.load(path)!=OK:
			return "Cannot read "+path+". Fix or remove it and start again."
		for key in DEFAULTS:
			var value = cfg.get_value("server",key,DEFAULTS[key])
			if typeof(value)!=typeof(DEFAULTS[key]) and not (DEFAULTS[key] is float and value is int):
				return "server.cfg: "+key+" should look like "+var_to_str(DEFAULTS[key])+"."
			values[key] = value
	else:
		save()
	values.merge(overrides,true)
	if values.registration not in ["invite","open","closed"]:
		return "server.cfg: registration must be invite, open or closed."
	if values.port<1024 or values.port>65535:
		return "server.cfg: port must be between 1024 and 65535."
	if values.auth_per_minute<1 or values.auth_per_minute>1000:
		return "server.cfg: auth_per_minute must be between 1 and 1000."
	if values.password_iterations<10000 or values.password_iterations>5000000:
		return "server.cfg: password_iterations must be between 10000 and 5000000."
	if values.beta_bonus<1 or values.beta_bonus>MOST_BONUS:
		return "server.cfg: beta_bonus must be between 1 and %d." % MOST_BONUS
	if values.max_players<1 or values.max_players>1000 or values.max_connections<values.max_players or values.max_connections>2000:
		return "server.cfg: use 1–1000 max_players and at least as many max_connections (up to 2000)."
	if values.doors<0 or values.doors>Protocol.MOST_DOORS:
		return "server.cfg: doors must be between 0 and %d." % Protocol.MOST_DOORS
	if values.characters_per_account<1 or values.characters_per_account>12 or values.idle_minutes<1 or values.backup_hours<=0 or values.backup_keep<1:
		return "server.cfg: characters_per_account, idle_minutes, backup_hours and backup_keep must be positive."
	if values.bind_address!="*" and not values.bind_address.is_valid_ip_address():
		return "server.cfg: bind_address must be * or an IP address on this computer."
	return ""

func save():
	var cfg := ConfigFile.new()
	for key in DEFAULTS:
		cfg.set_value("server",key,values[key])
	var text := NOTES+"\n"+cfg.encode_to_text()
	var out := FileAccess.open(file,FileAccess.WRITE)
	if out:
		out.store_string(text)
		out.close()

func get_value(key: String):
	return values[key]

# ---------------------------------------------------------------- identity

# A self-signed certificate identifies this server to clients that carry
# its public half in connect.cfg. The private key never leaves identity/.
static func identity(vault) -> Array:
	var key_path: String = vault.path("identity/server.key")
	var cert_path: String = vault.path("identity/server.crt")
	var key := CryptoKey.new()
	var cert := X509Certificate.new()
	if FileAccess.file_exists(key_path) and FileAccess.file_exists(cert_path):
		if key.load(key_path)!=OK or cert.load(cert_path)!=OK:
			return []
		return [key,cert]
	var crypto := Crypto.new()
	key = crypto.generate_rsa(2048)
	var start := Time.get_datetime_string_from_system(true).replace("-","").replace(":","").replace("T","")
	cert = crypto.generate_self_signed_certificate(key,"CN="+Protocol.CERT_NAME+",O=Thrice Owed,C=US",start,"20460101000000")
	if key.save(key_path)!=OK or cert.save(cert_path)!=OK:
		return []
	return [key,cert]

# The certificate as PEM text, read from the identity file. Reading the file
# avoids X509Certificate.save_to_string, which logs a spurious warning.
static func certificate_text(vault) -> String:
	return Protocol.clean_pem(FileAccess.get_file_as_string(vault.path("identity/server.crt")))

static func write_connect(vault,settings,cert: X509Certificate,address:=""):
	var cfg := ConfigFile.new()
	cfg.set_value("server","name",settings.values.name)
	cfg.set_value("server","address",address if address else settings.values.public_address)
	cfg.set_value("server","port",settings.values.port)
	cfg.set_value("server","certificate",certificate_text(vault))
	cfg.save(vault.path("connect.cfg"))
