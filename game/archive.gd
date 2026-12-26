extends RefCounted

const Training = preload("res://training.gd")
const Coal = preload("res://coal.gd")

# The newest record this game writes and reads. Anything later is left alone.
# 30, and not 28: clothes and armour were made beside main, which numbers its own up to here. 28 and 29 were never written.
const NEWEST := 30

func valid_ledger(d) -> bool:
	if not d.get("materials") is Dictionary or d.materials.size()>Training.SLOTS or not count(d.get("reserve")):
		return false
	if not d.lessons.has_all(["Endurance","Poise"]) or not d.lessons.has_all(d.materials.keys()):
		return false
	if d.version>=7:
		if not d.get("starts") is Dictionary or d.starts.size()!=d.materials.size():
			return false
		if not d.get("exhausted") is String:
			return false
		if d.exhausted and (d.focus or d.exhausted not in d.lessons):
			return false
	var total := int(d.reserve)
	for skill in d.lessons:
		var xp = d.lessons[skill]
		var old := Training.melted(d.profession,skill,d.version)
		if not count(xp) or (skill not in ["Endurance","Poise"] and not old and not Training.teacher(d.profession,skill)):
			return false
		total += int(xp)
		var level := Training.rank(xp)
		if skill=="Fitness" and level>Training.FITNESS_CAP:
			return false
		if skill in d.materials:
			var end = d.materials[skill]
			# Accept previously issued sets. The ledger enforces effective
			# limits even for earlier archives with longer courses.
			var batch: int = Training.MELTED[skill] if old else Training.batch(d.profession,skill)
			var limit := level+batch if old else Training.limit(d.profession,skill,level)
			if skill in ["Renewal","Reach","Surge","Challenge","Pathfinding","Fury"]:
				limit = level+batch
				if skill=="Pathfinding" or skill=="Fury":
					limit = mini(limit,6 if skill=="Pathfinding" else 8)
			if not count(end) or end<level or end>limit:
				return false
			if d.version>=7:
				var start = d.starts.get(skill)
				if not count(start) or start>level or start>=end or end-start>batch:
					return false
			if end>level:
				continue
		if xp!=Training.threshold(level):
			return false
	if total!=d.practice:
		return false
	if "Vanguard" in d.lessons and not Training.eligible(d.profession,"Vanguard",d.lessons):
		return false
	return d.focus=="" or (d.focus in d.materials and not d.reserve and (Training.melted(d.profession,d.focus,d.version) or Training.eligible(d.profession,d.focus,d.lessons)) and d.materials[d.focus]>Training.rank(d.lessons[d.focus]))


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
	if d.get("version") in [4.0,5.0,6.0,7.0,8.0,9.0,10.0,11.0,12.0,13.0,14.0,15.0,16.0,17.0,18.0,19.0,20.0,21.0,22.0,23.0,24.0,25.0,26.0,27.0,30.0]:
		slots.append_array(["Shirt","Pants","Boots"])
		if not d.get("hood") is bool or (d.hood and not d.worn.get("Mantle")):
			return false
		if d.get("profession")!="Healer" and ("white" in d.bag or d.worn.get("Shirt")=="white"):
			return false
		# Two hands, from version 12.
		if d.version>=12:
			slots.append_array(["Left","Right"])
			if d.worn.get("Left") and d.worn.get("Left")==d.worn.get("Right"):
				return false
		# And a place at the neck, from version 22.
		if d.version>=22:
			slots.append("Neck")
		# And gloves, from version 30.
		if d.version>=30:
			slots.append("Gloves")
	if d.has("body") and not d.body is String:
		return false
	# Still aboard ship, what they carry, and who a hooded one is (0.58). Missing
	# means ashore, a sword and nobody. What a passage says is read with care
	# (wardrobe.gd passage), so a spoiled one never loses the traveller.
	if d.has("voyage") and not d.voyage is Dictionary:
		return false
	if d.has("sailed") and not d.sailed is bool:
		return false
	if (d.has("blade") and not d.blade is String) or (d.has("under") and not d.under is String):
		return false
	# Every weapon they have (0.83). Missing means only the one in their hand.
	if d.has("arms") and (not d.arms is Array or d.arms.size()>16 or not d.arms.all(func(id): return id is String)):
		return false
	# What they look like (0.60). Missing means as painted, and a number that
	# means nothing to them is left out (guise.gd tidy).
	if d.has("guise") and not d.guise is Array:
		return false
	# Whether their clothes show (0.66). Missing means their people's own outfit.
	if d.has("geared") and not d.geared is bool:
		return false
	# The larger bag (0.47). Missing means the one everyone starts with. How
	# full it is never makes a save invalid.
	if d.has("pack") and not d.pack is String:
		return false
	# The sea chest (0.73). Missing means an empty one. As with the bag, how full it
	# is never makes a save invalid, and something nobody knows does: better the
	# copy before it than a chest with less in it.
	if d.has("chest"):
		if not d.chest is Dictionary:
			return false
		for id in d.chest:
			if not items.has(id) or not count(d.chest[id]) or d.chest[id]<1:
				return false
	# Maps bought or earned (0.55). Missing means only what everyone has.
	if d.has("charts") and (not d.charts is Array or d.charts.any(func(id): return not id is String)):
		return false
	if not count(d.get("practice")) or d.worn.size()!=slots.size():
		return false
	for slot in slots:
		var id = d.worn.get(slot)
		if id!="" and (not items.has(id) or items[id].slot!=("Hand" if slot in ["Left","Right"] else slot)):
			return false
	for id in d.bag:
		var n = d.bag[id]
		if not items.has(id) or not count(n) or n<1:
			return false
		if items[id].slot and ((items[id].slot not in slots and not (items[id].slot=="Hand" and "Left" in slots)) or n>1 or d.worn.values().has(id)):
			return false
	if not d.has("version"):
		return d.size()==3 and d.practice<=10000
	if d.version not in [2.0,3.0,4.0,5.0,6.0,7.0,8.0,9.0,10.0,11.0,12.0,13.0,14.0,15.0,16.0,17.0,18.0,19.0,20.0,21.0,22.0,23.0,24.0,25.0,26.0,27.0,30.0] or not count(d.get("glints")) or not count(d.get("rats")) or not d.get("paid") is bool:
		return false
	if not d.get("visits") is Array or not d.get("lessons") is Dictionary or (d.version<6 and d.lessons.size()!=2):
		return false
	for id in d.visits:
		if not id is String:
			return false
	# Hidden departure debt, from version 8. Missing means none owed.
	if d.has("debt") and (not count(d.debt) or d.debt>1e6):
		return false
	# What they have fetched and for whom, and how warm their coal is (0.62),
	# are read with care instead (wardrobe.gd restore_record): a spoiled pocket
	# empties itself and never loses the traveller. So is moon (moonlight.gd).
	# Untraining, from version 10: times unpicked and the standing kept.
	if d.version>=10 and (not count(d.get("unlearned")) or d.unlearned>1000 or not number(d.get("seasoned"),0,1000)):
		return false
	if d.has("former_ranks") and not count(d.former_ranks):
		return false
	# Ranks that went into fewer, larger ones (0.68, wardrobe.gd melt).
	if d.has("melted") and not count(d.melted):
		return false
	# Tolls paid but not yet used (0.48).
	if d.has("tolls") and (not d.tolls is Array or d.tolls.size()>16 or not d.tolls.all(func(id): return id is String)):
		return false
	if not d.get("focus") is String:
		return false
	if d.version<6:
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
	if not c is Dictionary or not number(c.get("x"),-50000,50000) or not number(c.get("n"),-50000,50000):
		return false
	if c.has("storey") and (not number(c.storey,-128,127) or c.storey!=floor(c.storey)):
		return false
	if c.has("ice") and not c.ice is bool:
		return false
	if d.version>=3:
		if d.get("profession") not in ["Traveller","Fighter","Healer"] or not d.get("stone") is bool:
			return false
		# An ember in the hand: a Healer's, or from version 24 that of a Fighter who
		# has lit one (coal.gd).
		if d.stone and d.profession!="Healer" and not (d.version>=24 and d.profession=="Fighter" and Coal.LIT in d.visits):
			return false
		if d.version>=6 and not valid_ledger(d):
			return false
		# A number read back from JSON can come out a hair larger than it was
		# written, and a rested Healer is exactly full (wardrobe.gd clamps it).
		# Somebody may be born with more, or with less (0.82).
		var born: Dictionary = Training.birth(d.visits,d.get("body"),d.get("under","")) if d.version>=25 else {}
		var maximum := (maxf(Training.spirit_max(d.lessons),Training.spirit_max(d.lessons,born)) if d.version>=6 else 100.0)+.001
		if not number(c.get("spirit"),0,maximum) or not number(c.get("pulse"),0,.85) or not number(c.get("quiet"),0,3) or not number(c.get("blow")):
			return false
	elif d.has("profession") or d.has("stone"):
		return false
	for key in ["dx","dn","sx","sn"]:
		if not number(c.get(key),-1,1):
			return false
	return number(c.get("hp")) and number(c.get("balance")) and number(c.get("cooldown"),0,.85) and Vector2(c.dx,c.dn).length()>.99

# Who writes travellers down in the background, on a server (server/scribe.gd).
# Whatever waits there for a file is written before anybody here touches it.
static var scribe

func read(path,items,subjects):
	if scribe:
		scribe.settle(path)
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
		if d is Dictionary and d.get("version",0) is float and d.version>NEWEST:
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
	if scribe:
		scribe.settle(path)
	return put(path,data)

# On whichever thread. Nobody else may be at this file (scribe.gd sees to it).
func put(path,data) -> bool:
	var base := ProjectSettings.globalize_path(path)
	if not put_checked(base,JSON.stringify(data,"",true,true)):
		return false
	if primary_ok and DirAccess.rename_absolute(base,base+".bak")!=OK:
		return false
	primary_ok = DirAccess.rename_absolute(base+".new",base)==OK
	return primary_ok
