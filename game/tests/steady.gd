# What a server for many people has to get right when nobody is looking (0.85): a
# backup while the world goes on, the lock while it stands still, coming back in
# after a restart, and a power cut.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/steady.gd
#   ... -- many=5000     how long a backup takes with so many accounts, and nothing else
extends SceneTree

const Vault = preload("res://server/vault.gd")
const Bundle = preload("res://server/bundle.gd")
const Scribe = preload("res://server/scribe.gd")
const Disk = preload("res://server/disk.gd")
const Archive = preload("res://archive.gd")
const Admin = preload("res://server/admin.gd")
const HASH := {"kdf":Vault.KDF,"iterations":2000.0,"salt":"00","key":"00"}

var checks := 0
var failures := 0

func check(ok,what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("ERROR: FAIL "+what)

func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/shared."):
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("many="):
			weigh(int(arg.trim_prefix("many=")))
			quit()
			return
	run.call_deferred()

func run():
	one_moment()
	damaged()
	standing_still()
	taken_over()
	coming_back()
	power_cut()
	asking_the_disk()
	print("Steady: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func world(name: String,many: int,filling:=40):
	var vault = Vault.new("user://"+name)
	vault.prepare()
	for i in many:
		vault.create_account("a%04d" % i,"A%04d" % i,HASH.duplicate())
	for i in many:
		put(vault,i,0,filling)
	return vault

func file(vault,i: int) -> String:
	return vault.characters_dir()+"T%04d.json" % i

func record(i: int,turn: int,filling:=40) -> Dictionary:
	return {"who":i,"turn":turn,"bag":range(filling).map(func(n): return "%d of %d" % [n*i,turn])}

func put(vault,i: int,turn: int,filling:=40):
	if Archive.scribe:
		Archive.scribe.put(file(vault,i),"T%04d" % i,record(i,turn,filling),archive(i))
	else:
		archive(i).put(file(vault,i),record(i,turn,filling))

var _archives := {}
func archive(i: int):
	if not _archives.has(i):
		_archives[i] = Archive.new()
	return _archives[i]

func turn_in(path: String) -> int:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK:
		return -1
	return int(parser.data.turn)

func contents(vault,zip: String) -> Dictionary:
	var out := {}
	check(Bundle.unpack(ProjectSettings.globalize_path(vault.path(zip)),func(name: String,bytes: PackedByteArray):
		out[name] = bytes
		return true),"it is sound")
	return out

# ---------------------------------------------------------------- backups

# The world goes on while the backup is made, as fast as it can. In the backup is
# nobody from before that moment and nobody from after it.
func one_moment():
	_archives.clear()
	var vault = world("moment",200)
	var scribe := Scribe.new()
	Archive.scribe = scribe
	scribe.start()
	for turn in 3:
		for i in 200:
			put(vault,i,turn+1)
	# Some of these are written by now, some wait, and one is just being written.
	for i in 200:
		put(vault,i,7)
	var bundle := Bundle.new(vault,"moment")
	bundle.open(scribe)
	var packer := Thread.new()
	packer.start(bundle.run,Thread.PRIORITY_LOW)
	var turn := 7
	var stranger := 200
	while packer.is_alive():
		turn += 1
		for i in 200:
			put(vault,i,turn)
		vault.accounts.a0007.last_login = "turn %d" % turn
		vault.save_account(vault.accounts.a0007)
		if turn==9:
			put(vault,stranger,turn)
			vault.create_account("late","Late",HASH.duplicate())
		OS.delay_msec(2)
	var zip: String = packer.wait_to_finish()
	check(zip!="" and bundle.problem=="","a backup beside a busy world: %s" % bundle.problem)
	check(turn>9,"which went on meanwhile (%d turns)" % (turn-7))
	check(Archive.bundle==null,"and nobody keeps anything for it any more")
	var had := contents(vault,zip)
	var turns := {}
	for i in 200:
		turns[int(JSON.parse_string(had["characters/T%04d.json" % i].get_string_from_utf8()).turn)] = true
	check(turns.keys()==[7],"every traveller is from the same moment: %s" % [turns.keys()])
	check(not had.has("characters/T%04d.json" % stranger) and not had.has("accounts/late.json"),"whoever came later is in the next one")
	check(JSON.parse_string(had["accounts/a0007.json"].get_string_from_utf8()).last_login=="","so is what became of an account")
	check(had.keys().filter(func(name): return name.begins_with("accounts/") and name.ends_with(".json")).size()==200,"all the accounts are there")
	scribe.flush()
	check(range(200).all(func(i): return turn_in(file(vault,i))==turn),"and nothing of the world is lost by it")
	# Put back, it is that world.
	Archive.scribe = null
	scribe.close()
	check(vault.restore(ProjectSettings.globalize_path(vault.path(zip))).begins_with("Restored"),"it can be put back")
	check(range(200).all(func(i): return turn_in(file(vault,i))==7) and vault.load_all()=="" and vault.accounts.size()==200,"and is what it was")
	# Beside nobody at all, and with the same in it.
	var again := contents(vault,vault.backup("quiet"))
	check(again.size()>=400 and again.keys().all(func(name): return again[name]==FileAccess.get_file_as_bytes(vault.path(name))),"a quiet one holds the files as they are")

func damaged():
	_archives.clear()
	var vault = world("damaged",5)
	var zip := ProjectSettings.globalize_path(vault.path(vault.backup("whole")))
	var bytes := FileAccess.get_file_as_bytes(zip)
	var sound := func(some: PackedByteArray) -> bool:
		var f := FileAccess.open(zip+".bad",FileAccess.WRITE)
		f.store_buffer(some)
		f.close()
		return Bundle.unpack(zip+".bad",func(_name,_bytes): return true)
	check(sound.call(bytes),"a whole one is sound")
	check(not sound.call(bytes.slice(0,bytes.size()/2)),"half of one is not")
	check(not sound.call(PackedByteArray()),"nor is nothing")
	var missed := 0
	Engine.print_error_messages = false
	for at in range(40,bytes.size()/2,maxi(1,bytes.size()/90)):
		var one := bytes.duplicate()
		one[at] = one[at]^0x10
		# A flipped bit in a name or a date in front of a file hurts nobody.
		if sound.call(one):
			var same := {"all":true}
			Bundle.unpack(zip+".bad",func(name,inside):
				if inside!=FileAccess.get_file_as_bytes(vault.path(name)):
					same.all = false
				return true)
			missed += int(not same.all)
	Engine.print_error_messages = true
	check(missed==0,"no damage to what is in it goes unseen (%d did)" % missed)
	sound.call(bytes.slice(0,bytes.size()/2))
	check(not vault.restore(zip+".bad").begins_with("Restored") and turn_in(file(vault,1))==0 and vault.load_all()=="","and a damaged one is not put back")
	DirAccess.remove_absolute(zip+".bad")

# ---------------------------------------------------------------- the lock

func stamp_age(vault) -> float:
	return Time.get_unix_time_from_system()-FileAccess.get_file_as_string(vault.lock_path()).get_slice(" ",1).to_int()

func standing_still():
	var vault = Vault.new("user://still")
	vault.prepare()
	check(vault.acquire(),"the lock is ours")
	vault.hold()
	# The world's thread does nothing at all for a while.
	OS.delay_msec(6500)
	check(stamp_age(vault)<=3.5,"a world that stands still keeps its lock fresh (%.1f s old)" % stamp_age(vault))
	check(not vault.lost,"and has not lost it")
	# Nobody ever finds it empty.
	var odd := 0
	var until := Time.get_ticks_msec()+2500
	while Time.get_ticks_msec()<until:
		odd += int(FileAccess.get_file_as_string(vault.lock_path()).split(" ").size()!=2)
	check(odd==0,"it always says whose it is")
	vault.release()
	check(not FileAccess.file_exists(vault.lock_path()),"and lets it go")

func taken_over():
	var vault = Vault.new("user://taken")
	vault.prepare()
	vault.acquire()
	vault.hold()
	var f := FileAccess.open(vault.lock_path(),FileAccess.WRITE)
	f.store_string("999999 %d" % int(Time.get_unix_time_from_system()))
	f.close()
	OS.delay_msec(2500)
	check(vault.lost,"a server knows when somebody else has the world")
	vault.release()
	check(FileAccess.file_exists(vault.lock_path()) and vault.holder()==999999,"and leaves their lock alone")

# ---------------------------------------------------------------- coming back in

func coming_back():
	_archives.clear()
	var vault = world("back",3)
	var token: String = vault.new_token("a0001")
	var other: String = vault.new_token("a0002")
	vault.keep_tokens()
	var written := FileAccess.get_file_as_string(vault.path(Vault.TOKENS))
	check(not token in written and Vault.digest(token) in written,"no token is ever written down, only its digest")
	var later = Vault.new("user://back")
	check(later.load_all()=="" and later.returning(token)==later.accounts.a0001,"a token is good after a restart")
	check(later.returning("0".repeat(64))==null and later.returning("")==null and later.returning(Vault.digest(token))==null,"and nothing else is")
	later.revoke_tokens("a0001")
	check(later.returning(token)==null and later.returning(other)!=null,"signing out ends one's own")
	later = Vault.new("user://back")
	later.load_all()
	check(later.returning(token)==null and later.returning(other)!=null,"for good")
	Admin.run(null,later,"disable a0002")
	Admin.run(null,later,"enable a0002")
	check(later.returning(other)==null,"so does being paused, with the server closed")
	# One account has a few, and no more however often it signs in.
	var all := []
	for n in 9:
		all.append(later.new_token("a0000"))
		for key in later.tokens:
			later.tokens[key].expires -= 1
	check(later.tokens.size()==Vault.TOKENS_EACH and later.returning(all[8])!=null and later.returning(all[0])==null,"an account keeps its newest few")
	later.tokens[Vault.digest(all[8])].expires = Time.get_unix_time_from_system()-1
	check(later.returning(all[8])==null,"half a day is all")
	later.expire_tokens()
	later.keep_tokens()
	# Whatever may be in that file, nobody gets in by it who should not.
	var f := FileAccess.open(later.path(Vault.TOKENS),FileAccess.WRITE)
	var good := Time.get_unix_time_from_system()+60
	f.store_string(JSON.stringify({Vault.digest("a"):{"account":"nobody","expires":good},Vault.digest("b"):{"account":"a0001","expires":good*2},
		Vault.digest("c"):{"account":"a0001","expires":"soon"},Vault.digest("d"):7,"short":{"account":"a0001","expires":good},Vault.digest("e"):{"account":"a0001","expires":good}}))
	f.close()
	check(later.load_all()=="" and later.tokens.keys()==[Vault.digest("e")],"odd entries are left out")
	check(not Vault.TOKENS in later.backup_files(),"and it is in no backup")

# ---------------------------------------------------------------- a power cut

class Slow:
	var asked := 0
	var willing := true
	func settle() -> bool:
		asked += 1
		return willing
	func close():
		pass

# What a disk looks like after a power cut in the worst case: every file written
# since it last finished is there, and blank.
func cut(vault):
	for base in Archive._unsure:
		var f := FileAccess.open(base,FileAccess.WRITE)
		f.close()
	return vault

func power_cut():
	_archives.clear()
	var vault = world("cut",4)
	var scribe := Scribe.new()
	var disk := Slow.new()
	Archive.scribe = scribe
	scribe.start(disk)
	for turn in range(1,4):
		for i in 4:
			put(vault,i,turn)
		scribe.flush()
	check(Archive.anything_unsure(),"nobody has asked the disk yet, or not since")
	scribe.confirm(true)
	check(disk.asked>=1 and not Archive.anything_unsure(),"now it has everything")
	for turn in range(4,30):
		for i in 4:
			put(vault,i,turn)
		scribe.flush()
	check(range(4).all(func(i): return turn_in(file(vault,i))==29),"the world goes on")
	check(range(4).all(func(i): return turn_in(file(vault,i)+".bak")==3),"and beside each is what the disk is known to have: %s" % [range(4).map(func(i): return turn_in(file(vault,i)+".bak"))])
	vault.touch_login(vault.accounts.a0001)
	vault.touch_login(vault.accounts.a0001)
	cut(vault)
	check(range(4).all(func(i): return turn_in(file(vault,i))==-1),"the power goes, and the newest are blank")
	check(range(4).all(func(i): return Vault.read_json(file(vault,i)).turn==3),"everybody is there as they were a moment before")
	var after = Vault.new("user://cut")
	check(after.load_all()=="" and after.accounts.size()==4,"with their accounts")
	Archive.scribe = null
	scribe.close()
	# Something with no copy before it does not wait its five seconds.
	scribe = Scribe.new()
	disk = Slow.new()
	scribe.start(disk)
	Archive.scribe = scribe
	scribe._asked = Time.get_ticks_msec()
	vault.create_account("brandnew","Brandnew",HASH.duplicate())
	scribe.nudge()
	OS.delay_msec(100)
	check(disk.asked==1 and not Archive.anything_unsure(),"a new account is made sure of at once")
	vault.touch_login(vault.accounts.brandnew)
	scribe.nudge()
	OS.delay_msec(100)
	check(disk.asked==1 and Archive.anything_unsure(),"and anything else in its turn")
	# A disk that no longer answers.
	print("(the next error is meant)")
	disk.willing = false
	scribe.confirm(true)
	check(not Archive.minding and scribe.disk==null,"without it everything is as it was before")
	Archive.scribe = null
	scribe.close()

func asking_the_disk():
	var disk := Disk.new()
	if OS.get_name()=="Windows":
		check(not disk.start("user://"),"Windows has no such command")
		return
	check(disk.start("user://"),"this computer can be asked")
	check(disk.settle() and disk.settle(),"and more than once")
	OS.kill(disk.pid)
	OS.execute("sh",["-c","kill -9 %d; sleep .2" % disk.pid])
	check(not disk.settle(),"when nobody is there to ask any more it says so")
	disk.close()

# ---------------------------------------------------------------- how long

func weigh(many: int):
	var began := Time.get_ticks_msec()
	var vault = world("weigh%d" % many,many,260)
	for i in many:
		put(vault,i,1,260)
		vault.touch_login(vault.accounts["a%04d" % i])
	print("%d accounts made in %.1f s, a traveller is %d bytes" % [many,(Time.get_ticks_msec()-began)/1000.0,FileAccess.get_file_as_bytes(file(vault,1)).size()])
	began = Time.get_ticks_msec()
	var zip: String = vault.backup("weigh")
	print("A backup of %d accounts: %.2f s, %.1f MB" % [many,(Time.get_ticks_msec()-began)/1000.0,FileAccess.get_file_as_bytes(vault.path(zip)).size()/1e6] if zip else "BACKUP FAILED")
	# The same beside a world of two hundred, who are each saved four times a second.
	# How long the world itself waits is what counts.
	var scribe := Scribe.new()
	Archive.scribe = scribe
	scribe.start()
	var records := range(200).map(func(i): return record(i,2,260))
	var tick := func(n: int) -> int:
		var t := Time.get_ticks_usec()
		for i in range(n%15,200,15):
			scribe.put(file(vault,i),"",records[i],archive(i))
		var spent := Time.get_ticks_usec()-t
		OS.delay_msec(14)
		return spent
	var alone := []
	for n in 60:
		alone.append(tick.call(n))
	var bundle := Bundle.new(vault,"beside")
	var packer := Thread.new()
	var opening := Time.get_ticks_usec()
	bundle.open(scribe)
	packer.start(bundle.run,Thread.PRIORITY_LOW)
	opening = Time.get_ticks_usec()-opening
	var beside := []
	while packer.is_alive():
		beside.append(tick.call(beside.size()))
	zip = packer.wait_to_finish()
	alone.sort()
	beside.sort()
	print("Beside the world: %.2f s, %s. The world waited %.2f ms for it to begin. Its saves took %.1f ms a tick and at worst %.1f, against %.1f and %.1f with no backup" % [
		bundle.seconds,"whole" if zip else "FAILED",opening/1000.0,beside[beside.size()/2]/1000.0,beside[-1]/1000.0,alone[30]/1000.0,alone[-1]/1000.0])
	Archive.scribe = null
	scribe.close()
