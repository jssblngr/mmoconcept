extends RefCounted

# One backup: every file of the world as it stood at one moment, in a ZIP, made on
# a thread of its own while the world goes on (server/host.gd). It used to stop the
# world, for four seconds with a thousand accounts.
#
# The moment is when the world calls open(). Nothing is copied then. But from then on
# whoever is about to write over a file (archive.gd put_checked) has it kept here
# first, as it was. So no backup ever holds one traveller from before something
# happened between two of them, and the other from after.
const Archive = preload("res://archive.gd")

var vault
var label := ""
var problem := ""            # what went wrong, if anything did
var seconds := 0.0
var _lock := Mutex.new()
var _waiting := {}           # path -> a record the scribe had yet to write at that moment
var _kept := {}              # path -> the file as it was then, or null when there was none
var _packed := {}            # path -> true once it is in the ZIP

func _init(of_vault,with_label:=""):
	vault = of_vault
	label = with_label

# The moment. On the world's thread, which hands over everything beforehand. Only one
# is made at a time.
func open(scribe=null):
	if not scribe:
		Archive.bundle = self
		return
	scribe.lock.lock()
	_waiting = scribe.unwritten()
	Archive.bundle = self
	scribe.lock.unlock()

# This file is about to be written over. Any thread.
func keep(base: String):
	for path in [base,base+".bak"]:
		_lock.lock()
		if not _packed.has(path) and not _kept.has(path) and not _waiting.has(path):
			_kept[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
		_lock.unlock()

# Its name under the data directory, or nothing when it failed. Any thread.
func run() -> String:
	var began := Time.get_ticks_msec()
	var name: String = "backups/world-"+vault.stamp()+("-"+label if label else "")+".zip"
	var final := ProjectSettings.globalize_path(vault.path(name))
	var sizes := {}
	var zip := ZIPPacker.new()
	# Only a backup that has been read back gets the name of one.
	if zip.open(final+".part")!=OK:
		problem = "cannot create "+final
	else:
		_pack(zip,sizes)
		if zip.close()!=OK and not problem:
			problem = "cannot finish writing it"
	if Archive.bundle==self:
		Archive.bundle = null
	if not problem and not _whole(final+".part",sizes):
		problem = "it does not read back whole"
	if not problem and DirAccess.rename_absolute(final+".part",final)!=OK:
		problem = "cannot give it its name"
	if problem:
		DirAccess.remove_absolute(final+".part")
		name = ""
	seconds = (Time.get_ticks_msec()-began)/1000.0
	return name

func _pack(zip: ZIPPacker,sizes: Dictionary):
	var root := ProjectSettings.globalize_path(vault.root)
	var paths := []
	for file in vault.backup_files():
		paths.append(root+file)
	# A traveller whose very first save is still to be written.
	for path in _waiting:
		if path not in paths and vault.backed_up(path.trim_prefix(root)):
			paths.append(path)
	while paths:
		for path: String in paths:
			var bytes = _as_it_was(path)
			if bytes==null:
				continue
			var file := path.trim_prefix(root)
			if zip.start_file(file)!=OK or zip.write_file(bytes)!=OK or zip.close_file()!=OK:
				problem = "cannot write it"
				return
			sizes[file] = bytes.size()
		# What was in the middle of changing places when the files were listed.
		_lock.lock()
		paths = _kept.keys().filter(func(path): return not _packed.has(path) and _kept[path]!=null and vault.backed_up(path.trim_prefix(root)))
		_lock.unlock()

func _as_it_was(path: String):
	_lock.lock()
	var out
	if _packed.has(path):
		pass
	elif _waiting.has(path):
		out = Archive.text(bytes_to_var(_waiting[path])).to_utf8_buffer()
	elif _kept.has(path):
		out = _kept[path]
	else:
		out = FileAccess.get_file_as_bytes(path)
		if FileAccess.get_open_error()!=OK:
			out = null
			if not path.ends_with(".bak") and not problem:
				problem = "cannot read "+path
	_packed[path] = true
	_kept.erase(path)
	_lock.unlock()
	return out

# Everything in it unpacks to what went in: as many files, of those sizes, and each
# with the sum the ZIP says it has.
static func _whole(zip: String,sizes: Dictionary) -> bool:
	var seen := {}
	return unpack(zip,func(file: String,bytes: PackedByteArray):
		seen[file] = true
		return sizes.get(file,-1)==bytes.size()) and seen.size()==sizes.size()

# Hands each file in a ZIP to use(name, bytes), which may say false to stop.
# Returns whether all of it was sound. Godot's own reader looks through the whole
# list from the top for every file, so reading everything took it a hundred seconds
# for five thousand accounts. This goes through it once.
static func unpack(zip: String,use: Callable) -> bool:
	var b := FileAccess.get_file_as_bytes(zip)
	var end := b.size()-22
	while end>=0 and end>b.size()-22-65536 and b.decode_u32(end)!=0x06054b50:
		end -= 1
	if end<0 or b.decode_u32(end)!=0x06054b50:
		return false
	var at := b.decode_u32(end+16)
	var seen := 0
	while at+46<=end and b.decode_u32(at)==0x02014b50:
		var how := b.decode_u16(at+10)
		var packed := b.decode_u32(at+20)
		var size := b.decode_u32(at+24)
		var named := b.decode_u16(at+28)
		var local := b.decode_u32(at+42)
		var sum := b.slice(at+16,at+20)
		var file := b.slice(at+46,at+46+named).get_string_from_utf8()
		at += 46+named+b.decode_u16(at+30)+b.decode_u16(at+32)
		seen += 1
		if file.ends_with("/"):
			continue
		if local+30>b.size() or b.decode_u32(local)!=0x04034b50:
			return false
		var from := local+30+b.decode_u16(local+26)+b.decode_u16(local+28)
		if from+packed>b.size() or how not in [0,8]:
			return false
		var bytes := b.slice(from,from+packed)
		if how==8:
			if size==0:
				bytes = PackedByteArray()
			else:
				# The same thing in the wrapping of a .gz, which Godot unpacks, and refuses
				# if the sum is wrong.
				var gz := PackedByteArray([0x1f,0x8b,8,0,0,0,0,0,0,255])
				gz.append_array(bytes)
				gz.append_array(sum)
				gz.resize(gz.size()+4)
				gz.encode_u32(gz.size()-4,size)
				bytes = gz.decompress(size,FileAccess.COMPRESSION_GZIP)
		if bytes.size()!=size or not use.call(file,bytes):
			return false
	# So many files that their number has no room there are told by the sizes alone.
	return seen==b.decode_u16(end+10) or b.decode_u16(end+10)==0xffff and seen>=0xffff
