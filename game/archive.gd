extends RefCounted

# A closed temporary is the newest candidate. Never rotate corrupt data over a good copy.
var primary_ok := false

func number(n,low:=0.0,high:=1e12) -> bool:
	return n is float and is_finite(n) and low<=n and n<=high

func count(n) -> bool:
	return number(n) and n==floor(n)

func valid(d,items,subjects) -> bool:
	if not d is Dictionary or not d.get("bag") is Dictionary or not d.get("worn") is Dictionary:
		return false
	var slots := ["Mantle","Head"]
	if d.get("version") in [4.0,5.0]:
		slots.append_array(["Shirt","Pants","Boots"])
		if not d.get("hood") is bool or (d.hood and not d.worn.get("Mantle")):
			return false
		if d.get("profession")!="Healer" and ("white" in d.bag or d.worn.get("Shirt")=="white"):
			return false
	if d.has("body") and not d.body is String:
		return false
	if not count(d.get("practice")) or d.worn.size()!=slots.size():
		return false
	for slot in slots:
		var id = d.worn.get(slot)
		if id!="" and (not items.has(id) or items[id].slot!=slot):
			return false
	for id in d.bag:
		var n = d.bag[id]
		if not items.has(id) or not count(n) or n<1:
			return false
		if items[id].slot and (items[id].slot not in slots or n>1 or d.worn.values().has(id)):
			return false
	if not d.has("version"):
		return d.size()==3 and d.practice<=10000
	if d.version not in [2.0,3.0,4.0,5.0] or not count(d.get("glints")) or not count(d.get("rats")) or not d.get("paid") is bool:
		return false
	if not d.get("visits") is Array or not d.get("lessons") is Dictionary or d.lessons.size()!=2:
		return false
	for id in d.visits:
		if not id is String:
			return false
	if d.get("focus")!="" and not d.get("focus") in subjects:
		return false
	var total := 0
	for subject in subjects:
		if not count(d.lessons.get(subject)):
			return false
		total += int(d.lessons[subject])
	if total!=(0 if d.focus=="" else int(d.practice)):
		return false
	var c = d.get("state")
	if not c is Dictionary or not number(c.get("x"),-10000,10000) or not number(c.get("n"),-10000,10000):
		return false
	if d.version>=3:
		if d.get("profession") not in ["Traveller","Fighter","Healer"] or not d.get("stone") is bool:
			return false
		if d.stone and d.profession!="Healer":
			return false
		if not number(c.get("spirit"),0,100) or not number(c.get("pulse"),0,.85) or not number(c.get("quiet"),0,3) or not number(c.get("blow")):
			return false
	elif d.has("profession") or d.has("stone"):
		return false
	for key in ["dx","dn","sx","sn"]:
		if not number(c.get(key),-1,1):
			return false
	return number(c.get("hp")) and number(c.get("balance")) and number(c.get("cooldown"),0,.85) and Vector2(c.dx,c.dn).length()>.99

func read(path,items,subjects):
	var missing := true
	primary_ok = false
	for suffix in [".new","",".bak"]:
		if not FileAccess.file_exists(path+suffix):
			continue
		missing = false
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path+suffix))!=OK:
			continue
		var d = parser.data
		if d is Dictionary and d.get("version",0) is float and d.version>5:
			return null
		if valid(d,items,subjects):
			if suffix==".new":
				# Keep the recovered record intact if the next save also fails.
				var base := ProjectSettings.globalize_path(path)
				primary_ok = DirAccess.rename_absolute(base+".new",base)==OK
			else:
				primary_ok = suffix==""
			return d
	return {} if missing else null

# Write text to base.new and confirm the whole of it reached the disk. A full
# disk can leave an empty file while every FileAccess call reports success.
static func put_checked(base: String,text: String) -> bool:
	var bytes := text.to_utf8_buffer()
	var temp := FileAccess.open(base+".new",FileAccess.WRITE)
	if not temp:
		return false
	temp.store_buffer(bytes)
	temp.flush()
	var ok := temp.get_error()==OK
	temp.close()
	if ok:
		var check := FileAccess.open(base+".new",FileAccess.READ)
		ok = check!=null and check.get_length()==bytes.size()
		if check:
			check.close()
	if not ok:
		DirAccess.remove_absolute(base+".new")
	return ok

func write(path,data) -> bool:
	var base := ProjectSettings.globalize_path(path)
	if not put_checked(base,JSON.stringify(data,"",true,true)):
		return false
	if primary_ok and DirAccess.rename_absolute(base,base+".bak")!=OK:
		return false
	primary_ok = DirAccess.rename_absolute(base+".new",base)==OK
	return primary_ok
