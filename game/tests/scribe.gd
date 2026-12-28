# The thread that puts travellers on disk (server/scribe.gd) keeps the promises
# a save made at once used to keep.
#   XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/scribe.gd
extends SceneTree

const World = preload("res://world.gd")
const Scribe = preload("res://server/scribe.gd")
const Archive = preload("res://archive.gd")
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
	var w := World.new(World.Encounter.Motion.new(),"user://scribe")
	var scribe := Scribe.new()
	w.scribe = scribe
	Archive.scribe = scribe
	scribe.start()
	newest(w,scribe)
	many(w,scribe)
	rejoin(w)
	refused(w,scribe)
	thrown_away(w,scribe)
	Archive.scribe = null
	scribe.close()
	check(not scribe.thread.is_alive(),"and its thread is gone")
	print("Scribe: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func glints_in(path: String) -> int:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return int(d.glints) if d is Dictionary else -1

func newest(w,scribe):
	w.join("Mara",2)
	var g = w.people.Mara
	for n in 500:
		g.book.glints = n
		g.dirty = true
		w.checkpoint(g)
	check(not g.dirty,"handed over is as good as saved")
	scribe.settle(w.path_for("Mara"))
	check(glints_in(w.path_for("Mara"))==499,"the newest is what is on disk (%d)" % glints_in(w.path_for("Mara")))
	check(scribe.written<500,"and the ones between were skipped (%d written)" % scribe.written)
	# What was handed over is that moment, whatever happens to them after.
	g.book.glints = 7
	g.book.bag = {"grain":3}
	g.dirty = true
	w.checkpoint(g)
	g.book.bag.grain = 90
	g.book.glints = 8
	scribe.settle(w.path_for("Mara"))
	var d = JSON.parse_string(FileAccess.get_file_as_string(w.path_for("Mara")))
	check(int(d.glints)==7 and int(d.bag.grain)==3,"a record is one moment")
	# The same text as a save made at once.
	g.book.glints = 8
	g.dirty = true
	w.checkpoint(g)
	scribe.settle(w.path_for("Mara"))
	var there := FileAccess.get_file_as_string(w.path_for("Mara"))
	check(there==JSON.stringify(g.book.as_they_stand(),"",true,true),"to the letter")
	# Somebody saves directly while an older record still waits.
	g.book.glints = 20
	g.dirty = true
	w.checkpoint(g)
	g.book.glints = 21
	check(g.book.save() and glints_in(w.path_for("Mara"))==21,"a direct save comes after what waited")
	scribe.flush()
	check(glints_in(w.path_for("Mara"))==21,"and is not undone by it")

func many(w,scribe):
	var names := []
	for a in 12:
		for b in 10:
			names.append("Many"+char(97+a)+char(97+b))
	for who in names:
		w.join(who,names.find(who)+10)
	for turn in 5:
		for who in names:
			w.people[who].book.glints = turn*1000+names.find(who)
			w.people[who].dirty = true
			w.checkpoint(w.people[who])
	scribe.flush()
	check(scribe.backlog()==0,"nothing waits after a flush")
	check(names.all(func(who): return glints_in(w.path_for(who))==4000+names.find(who)),"everybody has their own newest")
	check(names.all(func(who): return FileAccess.file_exists(w.path_for(who)+".bak")),"with the one before beside it")

# Gone and straight back in: nobody comes back poorer.
func rejoin(w):
	for n in 40:
		var g = w.people.Mara
		g.book.glints = 5000+n
		g.dirty = true
		w.leave("Mara")
		check(not w.people.has("Mara"),"gone")
		check(w.join("Mara",3)=="" and w.people.Mara.book.glints==5000+n,"back with everything, time %d" % n)

func refused(w,scribe):
	var g = w.people.Manyaa
	var path: String = w.path_for("Manyaa")
	scribe.flush()
	# A folder of that name stands where the new file would go.
	var real := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_absolute(real+".new")
	print("(the next errors are meant)")
	g.book.glints = 12
	g.dirty = true
	w.checkpoint(g)
	scribe.flush()
	check(scribe.troubled,"a save that fails is known")
	w.step()
	check(g.fight.events.has("Save failed. Check server."),"and said: %s" % [g.fight.events])
	# That step has tried again already, on the other thread. Once that has failed
	# as well, the next step knows, and not before.
	scribe.flush()
	DirAccess.remove_absolute(real+".new")
	w.step()
	scribe.flush()
	check(glints_in(path)==12,"and made good as soon as it can be (%d)" % glints_in(path))

# Another server has taken the world: nothing more may be written.
func thrown_away(w,scribe):
	scribe.flush()
	var before := glints_in(w.path_for("Manyab"))
	for who in w.people:
		w.people[who].book.glints = 99999
		w.people[who].dirty = true
		w.checkpoint(w.people[who])
	scribe.close(false)
	check(scribe.backlog()==0,"nothing waits")
	var late: Array = w.people.keys().filter(func(who): return glints_in(w.path_for(who))==99999)
	check(late.size()<w.people.size()/2 and before!=99999,"what had not begun is not written (%d of %d were)" % [late.size(),w.people.size()])
