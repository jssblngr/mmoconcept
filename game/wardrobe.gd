extends RefCounted

const ITEMS := {
	"ember": {"title":"Ember mantle","slot":"Mantle","note":"Road wool with a long copper drape.","color":"ec7231"},
	"tide": {"title":"Tidekeeper’s cape","slot":"Mantle","note":"A grain porter’s short coat, edged in gold.","color":"39b9b7"},
	"crown": {"title":"Bristle circlet","slot":"Head","note":"Two lacquered spines in a brass band.","color":"f5a54e"},
	"grain": {"title":"Sun barley","slot":"","note":"Sweet grain from the ruined malt house.","color":"f6c269"},
	"silk": {"title":"Dusk silk","slot":"","note":"A fine coil with a faint violet sheen.","color":"cfb2ee"},
}
const SAVE := "user://clearing-v1.json"
var worn := {"Mantle":"ember","Head":""}
var bag := {}
var practice := 0
var file := ""
var rolls := RandomNumberGenerator.new()

func change(id: String, remove: bool) -> bool:
	if not ITEMS.has(id):
		return false
	var slot: String = ITEMS[id].slot
	if slot == "" or (remove and worn[slot]!=id) or (not remove and not bag.has(id)):
		return false
	if worn[slot] != "":
		add(worn[slot])
	worn[slot] = "" if remove else id
	if not remove:
		bag[id] -= 1
		if bag[id] == 0:
			bag.erase(id)
	return true

func add(id: String):
	bag[id] = bag.get(id,0)+1

func learn(kind: Dictionary) -> int:
	var gain := ceili(kind.xp*maxf(0,1.0-float(practice)/kind.limit))
	practice += gain
	return gain

# A wearable is unique. Supplies always drop, with a chance of a second.
func spoils(kind: Dictionary, pending: Array) -> Array[String]:
	var found: Array[String] = []
	for id in kind.drops:
		if ITEMS[id].slot!="":
			if not bag.has(id) and not worn.values().has(id) and not pending.has(id):
				found.append(id)
		else:
			found.append(id)
			if rolls.randf()<kind.drops[id]:
				found.append(id)
	return found

func lesson() -> String:
	if practice >= 180:
		return "The granary holds no more lessons."
	if practice >= 60:
		return "Your footing grows surer."
	return "Still learning the trails."

func save() -> bool:
	if file == "":
		return true
	var temp := FileAccess.open(file+".new",FileAccess.WRITE)
	if not temp:
		return false
	temp.store_string(JSON.stringify({"worn":worn,"bag":bag,"practice":practice}))
	temp.flush()
	var ok := temp.get_error()==OK
	temp.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".new"),ProjectSettings.globalize_path(file))==OK

func restore(path: String) -> bool:
	file = path
	if not FileAccess.file_exists(path):
		return true
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("bag") is Dictionary or not data.get("worn") is Dictionary:
		return false
	if typeof(data.get("practice"))!=TYPE_FLOAT or data.practice<0 or data.practice>10000:
		return false
	for slot in worn:
		var id = data.worn.get(slot)
		if id!="" and (not ITEMS.has(id) or ITEMS[id].slot!=slot):
			return false
	for id in data.bag:
		var count = data.bag[id]
		if not ITEMS.has(id) or typeof(count)!=TYPE_FLOAT or count<1 or count!=floor(count):
			return false
	bag.clear()
	for id in data.bag:
		bag[id] = int(data.bag[id])
	for slot in worn:
		worn[slot] = data.worn[slot]
	practice = int(data.practice)
	return true
