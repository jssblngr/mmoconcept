# Accounts, passwords, invitations, recovery, legacy import, backup and
# restore, all on a disposable data directory. Run with a disposable
# XDG_DATA_HOME: XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/accounts.gd
extends SceneTree

const Vault = preload("res://server/vault.gd")
const Settings = preload("res://server/settings.gd")
const Admin = preload("res://server/admin.gd")
const World = preload("res://world.gd")
const Motion = preload("res://motion.gd")
const Protocol = preload("res://protocol.gd")

var failures := 0

func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures += 1

# GDScript keeps temporaries alive until the function returns, so close
# files explicitly before reading them back.
func put(file_path: String,text: String):
	var f := FileAccess.open(file_path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

# Who a traveler cannot be called after, and that it is nobody else.
func names():
	for who in ["Tarn","tarn","TARN","Lull","Josune","Hesper","Rudd","Plash","Wren","Sedge","Marrow","Bailiff","Pebblewick","Gm","Gamemaster","Admin"]:
		check(Vault.reserved(who),who+" is kept")
	for who in ["Mara","Ember","Tarna","Brammel","Lulla","Marigold","Keeper","Fighter","Of","Xo"]:
		check(not Vault.reserved(who),who+" is free")
	# As the files themselves have it, so that whoever is added next is kept as well. A new
	# file of people who have a "name" each fails here until Vault.names_in_game reads it.
	var known := []
	for title in found("res://data/residents.json","title"):
		known.append(title.split("  ·  ")[0])
	check(known.size()>60,"residents are found")
	for file in DirAccess.get_files_at("res://data"):
		if file.ends_with(".json") and not file in NOT_PEOPLE:
			known.append_array(found("res://data/"+file,"name"))
	check("Hesper Rudd" in known,"and those aboard")
	for who in known:
		for word in who.split(" "):
			check(Vault.reserved(word),"%s is kept, of %s" % [word,who])

# Files in which a "name" is a path or a sign in the sky.
const NOT_PEOPLE := ["classes.json","zodiac.json"]

# Everything a data file has under a key, however deep.
func found(file: String,key: String) -> Array:
	var out := []
	var left := [JSON.parse_string(FileAccess.get_file_as_string(file))]
	while left:
		var part = left.pop_back()
		if part is Dictionary:
			if part.get(key) is String:
				out.append(part[key])
			left.append_array(part.values())
		elif part is Array:
			left.append_array(part)
	return out

# What is in the backup folder, oldest first.
func zips(vault) -> Array:
	var all := Array(DirAccess.get_files_at(vault.path("backups"))).filter(func(f): return f.ends_with(".zip"))
	all.sort()
	return all

# A backup as it would have been called then, and what the server does after each.
func pretend_backup(vault,at: int,label: String,keep:=30) -> String:
	var name := "world-"+Time.get_datetime_string_from_unix_time(at).replace("-","").replace(":","").replace("T","-")+"-"+label+".zip"
	put(vault.path("backups/"+name),"a world")
	vault.prune_backups(keep)
	return name

# However often a server starts, backups from before that stay (host.gd start).
func keeping_backups():
	const HOUR := 3600
	const DAY := 86400
	const WEEK := 7
	var noon := int(Time.get_unix_time_from_datetime_string("2026-11-10T12:00:00"))
	var vault = Vault.new("user://backups-test")
	vault.prepare()
	# Eleven quiet days, one every six hours.
	var good := []
	for i in 44:
		good.append(pretend_backup(vault,noon+i*6*HOUR,"auto"))
	check(zips(vault)==good.slice(-30),"a quiet server keeps its newest, and no more")
	# Then it falls over after every start, for an hour and then for twelve days.
	var crash := noon+44*6*HOUR
	for i in 180:
		pretend_backup(vault,crash+i*20,"start")
	var left := zips(vault).filter(func(f): return f in good)
	check(left.size()>=WEEK and good[-1] in left,"an hour of crashes leaves backups from before it (%d)" % left.size())
	for i in 12*24:
		pretend_backup(vault,crash+(i+1)*HOUR,"start")
	left = zips(vault).filter(func(f): return f in good)
	var days := {}
	for f in left:
		days[f.left(14)] = true
	check(days.size()==WEEK and good[-1] in left,"and so do twelve days of them (%d days)" % days.size())
	check(zips(vault).size()<=30+2*WEEK,"and the folder has an end (%d)" % zips(vault).size())
	# One made by the server itself counts among them.
	var real: String = vault.backup("start").get_file()
	vault.prune_backups(1)
	check(real in zips(vault) and zips(vault).size()<=1+2*WEEK and zips(vault).filter(func(f): return f in good)==left,"a real one takes the place of none of those")

	# A server that never ran for six hours or closed properly has only those from its
	# starts, and then a month without it. Those are worth as much.
	vault = Vault.new("user://backups-starts-test")
	vault.prepare()
	good = []
	for i in 5:
		for hour in 3:
			good.append(pretend_backup(vault,noon+i*DAY+hour*HOUR,"start"))
	for i in 180:
		pretend_backup(vault,noon+35*DAY+i*20,"start")
	left = zips(vault).filter(func(f): return f in good)
	check(left==range(5).map(func(i): return good[i*3+2]),"the last of each day it was up stays (%d)" % left.size())

	# Opened and closed all afternoon, as when trying something.
	vault = Vault.new("user://backups-stops-test")
	vault.prepare()
	good = []
	for i in 20:
		good.append(pretend_backup(vault,noon+i*6*HOUR,"auto"))
	for i in 60:
		pretend_backup(vault,noon+5*DAY+i*120,"start")
		pretend_backup(vault,noon+5*DAY+i*120+60,"stop")
	left = zips(vault).filter(func(f): return f in good)
	check(left.size()>=5,"an afternoon of restarts leaves the days before (%d)" % left.size())

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	run.call_deferred()

func run():
	# PBKDF2-HMAC-SHA256 against published test vectors (RFC 7914 §11 and
	# the widely used RFC 6070-style SHA-256 vectors).
	var p := "password".to_utf8_buffer()
	var s := "salt".to_utf8_buffer()
	check(Vault.pbkdf2(p,s,1).hex_encode()=="120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b","pbkdf2 c=1")
	check(Vault.pbkdf2(p,s,2).hex_encode()=="ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43","pbkdf2 c=2")
	check(Vault.pbkdf2(p,s,4096).hex_encode()=="c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a","pbkdf2 c=4096")
	check(Vault.pbkdf2("passwd".to_utf8_buffer(),"salt".to_utf8_buffer(),1,64).hex_encode()=="55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783","pbkdf2 two blocks (RFC 7914)")
	check(Vault.same("ab12","ab12") and not Vault.same("ab12","ab13") and not Vault.same("ab","abc"),"constant-time compare")

	var vault = Vault.new("user://accounts-test")
	vault.iterations = 2000
	check(vault.prepare()=="","prepare")
	check(vault.acquire(),"lock")
	var other = Vault.new("user://accounts-test")
	check(other.holder()==OS.get_process_id() or other.holder()==0,"own lock is not foreign")
	put(vault.lock_path(),"%d %d" % [999999,int(Time.get_unix_time_from_system())])
	check(other.holder()==999999 and not other.acquire(),"fresh foreign lock refuses")
	put(vault.lock_path(),"%d %d" % [999999,int(Time.get_unix_time_from_system())-60])
	check(other.holder()==0,"stale lock from a crash is ignored")
	check(vault.acquire() and vault.owns_lock(),"reacquire after crash")
	check(vault.load_all()=="","load empty")

	# Names
	for good in ["mara","thorn_2","a.b-c"]:
		check(Vault.valid_account_name(good),"accept account "+good)
	for bad in ["","ab","../etc","a/b","a b","x".repeat(25),"con\\x","...",".hidden","-dash"]:
		check(not Vault.valid_account_name(Vault.canonical(bad)),"reject account "+bad.c_escape())
	names()
	check(Vault.password_problem("mara","short")!="" and Vault.password_problem("mara","MARA")!="" and Vault.password_problem("mara","x".repeat(129))!="","weak passwords refused")
	check(Vault.password_problem("mara","a quiet harbor")=="","reasonable password")

	# Accounts and hashes. No plaintext reaches the disk.
	var hashed: Dictionary = vault.new_hash("a quiet harbor")
	var mara: Dictionary = vault.create_account("Mara","Mara",hashed)
	check(mara.name=="mara" and vault.accounts.has("mara"),"create account")
	check(vault.create_account("MARA","Mara",vault.new_hash("another one")).is_empty(),"account names are case-insensitive")
	var stored := FileAccess.get_file_as_string(vault.path("accounts/mara.json"))
	check(not "a quiet harbor" in stored and hashed.key in stored and hashed.salt.length()==32,"only salted hash stored")
	check(Vault.same(Vault.derive("a quiet harbor",hashed.salt,hashed.iterations),hashed.key),"password verifies")
	check(not Vault.same(Vault.derive("a quiet harbour",hashed.salt,hashed.iterations),hashed.key),"wrong password fails")
	check(vault.new_hash("a quiet harbor").salt!=hashed.salt,"fresh salt per hash")
	var thorn: Dictionary = vault.create_account("thorn","Thorn",vault.new_hash("lantern light"))

	# Invitations
	var code: String = vault.make_invite(2,7.0,"friends")
	check(code.length()==14 and vault.invite_ok(code) and vault.invite_ok(" "+code.to_lower()+" "),"invite accepted loosely")
	vault.spend_invite(code)
	check(vault.invite_ok(code),"second use remains")
	vault.spend_invite(code)
	check(not vault.invite_ok(code) and not vault.invites.has(code),"invite exhausted")
	var old: String = vault.make_invite(1,1.0)
	vault.invites[old].expires = Time.get_unix_time_from_system()-1
	check(not vault.invite_ok(old),"expired invite refused")
	check(not vault.invite_ok("") and not vault.invite_ok("AAAA-AAAA-AAAA"),"unknown invite refused")

	# Recovery codes are one-time digests tied to the account.
	var rescue: String = vault.make_recovery(mara)
	check(vault.recovery_ok(mara,rescue) and vault.recovery_ok(mara,rescue.to_lower()),"recovery code works")
	check(not vault.recovery_ok(thorn,rescue),"recovery code is per account")
	check(not vault.recovery_ok(mara,"AAAA-AAAA-AAAA"),"wrong recovery code")
	check(not rescue in FileAccess.get_file_as_string(vault.path("accounts/mara.json")),"recovery code not stored")
	mara.recovery.expires = Time.get_unix_time_from_system()-1
	check(not vault.recovery_ok(mara,rescue),"recovery code expires")

	# Characters carry their owner. Another account cannot open them.
	var map = Motion.new()
	var w = World.new(map,vault.characters_dir())
	check(w.create("Mara",mara.id),"create traveler")
	check(not w.create("mara".capitalize(),thorn.id),"traveler names unique")
	check(w.join("Mara",7,thorn.id)!="","other account cannot enter")
	check(w.join("Mara",7,mara.id)=="","owner enters")
	w.people.Mara.book.glints = 41
	w.leave("Mara")
	check(vault.load_all()=="" and vault.owners.get("Mara")==mara.id and vault.characters_of(mara.id)==["Mara"],"ownership index")

	# Friends (0.47): kept with the account, one-way, only travelers who exist.
	check(w.create("Pike",thorn.id),"another traveler")
	vault.load_all()
	mara = vault.accounts.mara
	thorn = vault.accounts.thorn
	check(vault.friends_of(mara).is_empty(),"no friends at first")
	check("now among" in vault.befriend(mara,"Pike") and vault.friends_of(mara)==["Pike"],"befriend")
	check("already" in vault.befriend(mara,"Pike") and "own" in vault.befriend(mara,"Mara") and "No traveler" in vault.befriend(mara,"Nobody") and "No traveler" in vault.befriend(mara,"../../etc") and vault.friends_of(mara)==["Pike"],"only others, only once, only real")
	check(vault.friends_of(thorn).is_empty() and not "mara" in FileAccess.get_file_as_string(vault.path("accounts/thorn.json")).to_lower(),"the other account is not told")
	check(vault.load_all()=="" and vault.friends_of(vault.accounts.mara)==["Pike"],"friends survive a restart")
	mara = vault.accounts.mara
	thorn = vault.accounts.thorn
	mara.friends = ["Pike",7.0,"Gone",null]
	check(vault.friends_of(mara)==["Pike"],"odd entries are passed over")
	mara.friends = "Pike"
	check(vault.friends_of(mara).is_empty() and Vault.valid_account(mara),"a damaged list never locks anyone out")
	mara.friends = []
	for i in Vault.MAX_FRIENDS:
		var made := "Aa"+char(97+i/26)+char(97+i%26)
		vault.owners[made] = "someone"
		vault.befriend(mara,made)
	check(vault.friends_of(mara).size()==Vault.MAX_FRIENDS and "full" in vault.befriend(mara,"Pike"),"a list has an end")
	check("no longer" in vault.unfriend(mara,"Aaaa") and "aren’t" in vault.unfriend(mara,"Aaaa") and vault.friends_of(mara).size()==Vault.MAX_FRIENDS-1,"unfriend")
	mara.erase("friends")
	vault.save_account(mara)
	vault.load_all()
	mara = vault.accounts.mara
	thorn = vault.accounts.thorn

	# Legacy import copies, never moves, and never claims another's traveler.
	var legacy := World.new(map,"user://legacy-test")
	legacy.join("Wren",3)
	legacy.people.Wren.book.glints = 17
	legacy.leave("Wren")
	var source := ProjectSettings.globalize_path("user://legacy-test/Wren.json")
	var before := FileAccess.get_file_as_string(source)
	check(vault.import_character(source,"mara").begins_with("Imported Wren"),"import legacy traveler")
	check(FileAccess.get_file_as_string(source)==before,"legacy file unchanged")
	check(vault.owners.get("Wren")==mara.id,"imported traveler owned")
	check(Vault.reserved("Wren") and w.join("Wren",8,mara.id)=="","whoever had a name before it was kept still has it")
	w.leave("Wren")
	check(not vault.import_character(source,"thorn").begins_with("Imported"),"cannot import a name twice")
	check(vault.import_character(source,"thorn","Wrenna").begins_with("Imported") and vault.owners.Wrenna==thorn.id,"import under a new name")
	check(not vault.import_character(source,"nobody").begins_with("Imported"),"import needs an account")
	check(not vault.import_character(source,"thorn","../Evil").begins_with("Imported"),"import name validated")
	var claimed = JSON.parse_string(FileAccess.get_file_as_string(vault.characters_dir()+"Wren.json"))
	claimed.owner = mara.id
	put("user://legacy-test/Claimed.json",JSON.stringify(claimed))
	check(vault.import_character(ProjectSettings.globalize_path("user://legacy-test/Claimed.json"),"thorn","Clem")=="That archive already belongs to another account.","owned archive stays owned")
	var w2 = World.new(map,vault.characters_dir())
	check(w2.join("Wren",4,mara.id)=="" and w2.people.Wren.book.glints==17,"imported possessions intact")
	w2.leave("Wren")

	# Mac save folders contain spaces, so admin words honour double quotes.
	check(Admin.split_words('import "/a b/Wren.json" mara  Fen')==PackedStringArray(["import","/a b/Wren.json","mara","Fen"]),"admin words keep quoted paths")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://Application Support"))
	DirAccess.copy_absolute(source,ProjectSettings.globalize_path("user://Application Support/Wren.json"))
	var spaced := ProjectSettings.globalize_path("user://Application Support/Wren.json")
	check(Admin.run(null,vault,'import "%s" thorn Wrensong' % spaced).begins_with("Imported"),"import a path with spaces")

	# Admin commands on files with the server stopped.
	check("Invitation code" in Admin.run(null,vault,"invite 3 2 cousins"),"admin invite")
	check("mara" in Admin.run(null,vault,"accounts") and "Wren" in Admin.run(null,vault,"accounts"),"admin accounts")
	check("not" in Admin.run(null,vault,"kick Mara").to_lower() or "running" in Admin.run(null,vault,"kick Mara").to_lower(),"kick needs a running server")
	var reset: String = Admin.run(null,vault,"recover thorn")
	check("thorn" in reset.to_lower() and vault.accounts.thorn.has("recovery"),"admin recovery code")
	Admin.run(null,vault,"disable thorn")
	check(vault.accounts.thorn.disabled,"admin disable")
	Admin.run(null,vault,"enable thorn")
	check(not vault.accounts.thorn.disabled,"admin enable")

	# Backup and restore keep everything and set aside, never delete.
	var archive: String = vault.backup("test")
	check(archive!="" and FileAccess.file_exists(vault.path(archive)),"backup written")
	var reader := ZIPReader.new()
	reader.open(ProjectSettings.globalize_path(vault.path(archive)))
	var entries := Array(reader.get_files())
	reader.close()
	check("accounts/mara.json" in entries and "characters/Wren.json" in entries and "invites.json" in entries,"backup contents")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(vault.characters_dir()+"Wren.json"))
	var restored: String = vault.restore(ProjectSettings.globalize_path(vault.path(archive)))
	check(restored.begins_with("Restored"),"restore "+restored)
	check(vault.load_all()=="" and vault.owners.has("Wren") and vault.accounts.has("thorn"),"restored world loads")
	var aside := Array(DirAccess.get_directories_at(ProjectSettings.globalize_path(vault.root))).filter(func(d): return d.begins_with("replaced-"))
	check(aside.size()==1,"previous data set aside")
	var bad := ZIPPacker.new()
	bad.open(ProjectSettings.globalize_path("user://evil.zip"))
	for entry in ["accounts/a.json","characters/b.json","../escape.txt"]:
		bad.start_file(entry)
		bad.write_file("{}".to_utf8_buffer())
		bad.close_file()
	bad.close()
	check(vault.restore(ProjectSettings.globalize_path("user://evil.zip")).begins_with("Unexpected entry"),"restore refuses path escape")
	for i in 5:
		vault.backup("n%d" % i)
	vault.prune_backups(3)
	check(Array(DirAccess.get_files_at(vault.path("backups"))).filter(func(f): return f.ends_with(".zip")).size()==3,"prune keeps newest")
	keeping_backups()

	# Server settings and identity
	var settings = Settings.new()
	check(settings.load_from(vault.path("server.cfg"))=="" and FileAccess.file_exists(vault.path("server.cfg")),"default settings written")
	var pair: Array = Settings.identity(vault)
	var again: Array = Settings.identity(vault)
	check(pair.size()==2 and Protocol.pem(pair[1])==Protocol.pem(again[1]),"stable server identity")
	check(Protocol.pem(pair[1]).ends_with("-----END CERTIFICATE-----"),"clean certificate text")

	# Windows device names cannot be files on a Windows server.
	for name in ["con","Nul","aux.x","com1","lpt9"]:
		check(Vault.device_name(name) and not Vault.valid_account_name(name.to_lower()),"device name refused "+name)
	for name in ["cone","nulla","com","com0","console","auxiliary"]:
		check(not Vault.device_name(name),"ordinary name allowed "+name)
	check(not vault.import_character(source,"mara","Aux").begins_with("Imported"),"import refuses a device name")

	# Hostile input helpers and safe writes
	check(Protocol.utf8_ok("Wren ✦ 🌿".to_utf8_buffer()),"utf8 accepts text")
	for bytes in [[0xC0,0x80],[0xED,0xA0,0x80],[0xFF],[0x61,0xE2,0x82],[0xF4,0x90,0x80,0x80]]:
		check(not Protocol.utf8_ok(PackedByteArray(bytes)),"utf8 refuses %s" % [bytes])
	check(Protocol.read_auth(PackedByteArray([0x7B,0xFF,0x7D])).is_empty(),"auth refuses invalid utf8")
	var Host = load("res://server/host.gd")
	check(Host.address_key("2001:db8:1:2:3:4:5:6")==Host.address_key("2001:db8:1:2::9"),"ipv6 limits share a /64")
	check(Host.address_key("2001:db8:1:2::9")!=Host.address_key("2001:db8:1:3::9"),"ipv6 limits separate /64s")
	check(Host.address_key("203.0.113.5")=="203.0.113.5","ipv4 limits per address")
	var probe: String = vault.path("probe.json")
	put(probe,"{broken")
	check(Vault.write_json(probe,{"a":1}) and Vault.read_json(probe).a==1.0,"write over unreadable file")
	check(not FileAccess.file_exists(probe+".bak"),"unreadable file never becomes the fallback")
	check(Vault.write_json(probe,{"a":2}) and Vault.read_json(probe+".bak").a==1.0,"good file becomes the fallback")
	check(not FileAccess.file_exists(probe+".new"),"no leftover temporary")

	vault.release()
	check(not FileAccess.file_exists(vault.lock_path()),"lock released")
	print("Account failures ",failures)
	quit(1 if failures else 0)
