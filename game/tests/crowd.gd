extends SceneTree

# An empty place costs nothing (0.68). The creator: "we should keep that in mind as
# this world grows exponentially." So here it has grown a good deal already.
const Residents = preload("res://residents.gd")
const Neighbors = preload("res://neighbors.gd")
const Traveler = preload("res://traveler.gd")
const Folk = preload("res://folk.gd")
const Garb = preload("res://garb.gd")
const Face = preload("res://face.gd")
const Firsts = preload("res://firsts.gd")
const Motion = preload("res://motion.gd")
const Clock = preload("res://clock.gd")
const World = preload("res://world.gd")
const MANY := 5000
var HERE: Vector2 = Residents.PEOPLE.care.home      # by the font in Pebblewick
const RUN := 9.0                       # m/s, faster than anybody
var checks := 0
var failures := 0

func check(ok: bool,what: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("ERROR: FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	squares()
	bodies()
	await wardrobe()
	await approach()
	unseen()
	the_day()
	# From here on there are thousands.
	costs()
	print("Crowd: %d checks, failures %d" % [checks,failures])
	quit(1 if failures else 0)

func squares():
	for at in [HERE,Vector2(3764,3876),Vector2(-40,17)]:
		for reach in [2.65,30.0,110.0]:
			var slow := Residents.PEOPLE.keys().filter(func(id): return Residents.PEOPLE[id].place.distance_to(at)<=reach)
			var quick := Residents.near(at,reach)
			slow.sort()
			quick.sort()
			check(slow==quick,"near %s within %.0f m: %d, not %d" % [at,reach,quick.size(),slow.size()])
	var tarn: Dictionary = Residents.PEOPLE.quay
	Residents.put("quay",Vector2(9000,-9000))
	check(Residents.near(Vector2(9001,-9000),2)==["quay"] and "quay" not in Residents.near(tarn.home,50),"whoever moves is found where they went")
	Residents.put("quay",tarn.home)
	check("quay" in Residents.near(tarn.home,1),"and back")

# What a figure is made of is known before it is made, and nothing they have on is new to
# the renderer when they come along.
func wardrobe():
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame
	var all := pictures("res://art/")
	var lacking := {}
	var kinds := {}
	for id in Residents.PEOPLE:
		var need := Garb.files(Residents.PEOPLE[id].look)
		var with := {}
		for path in need:
			with[path] = true
			for part in ResourceLoader.get_dependencies(path):
				with[part.get_slice("::",2) if "::" in part else part] = true
		var before := {}
		for path in all:
			if ResourceLoader.has_cached(path):
				before[path] = true
		var actor := Traveler.new()
		Neighbors.likeness(actor,id)
		stage.add_child(actor)
		Neighbors.figure(actor,id)
		for path in all:
			if not before.has(path) and not with.has(path) and ResourceLoader.has_cached(path):
				lacking[path] = id
		var on := {}
		for thing in actor.find_children("*","MeshInstance3D",true,false):
			if thing.mesh and thing.mesh.get_surface_count()>0:
				on[look_of(thing)] = true
		kinds[id] = on
		actor.free()
	check(lacking.is_empty(),"read while somebody is made and not before (garb.gd files): %s" % lacking)
	var shown := {}
	for id in Firsts.PEOPLE:
		shown.merge(kinds[id])
	for id in kinds:
		for kind in kinds[id]:
			check(shown.has(kind),"%s has on something drawn like nothing behind the loading screen (firsts.gd PEOPLE): %s" % [id,kind])
	stage.free()

# The bodies without their heads are cut beforehand. Are they still those of the figures?
func bodies():
	for file in DirAccess.get_files_at(Face.FACES):
		if not file.ends_with("_bare.res"):
			continue
		var body: String = file.trim_suffix("_bare.res")
		var now: ArrayMesh = Face.cut_back(body.trim_suffix("_back")) if body.ends_with("_back") else Face.cut_head(body)
		var kept: ArrayMesh = load(Face.FACES+file)
		var same := now.get_blend_shape_count()==kept.get_blend_shape_count() and now.surface_get_format(0)==kept.surface_get_format(0)
		for kind in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_BONES,Mesh.ARRAY_INDEX]:
			same = same and now.surface_get_arrays(0)[kind]==kept.surface_get_arrays(0)[kind]
		check(same,"%s is not what its figure is now: run tools/looks/bare.gd" % file)
	for file in DirAccess.get_files_at(Face.FACES):
		file = file.trim_suffix(".import")
		if file.ends_with("_cut.png"):
			check(ResourceLoader.exists(Face.FACES+file.replace("_cut.png","_bare.res")),file+" has been cut")

func pictures(folder: String) -> Array:
	var out := []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["jpg","png","gdshader","tres"]:
			out.append(folder+file)
	for inner in DirAccess.get_directories_at(folder):
		out.append_array(pictures(folder+inner+"/"))
	return out

func look_of(thing: MeshInstance3D) -> String:
	var names := []
	for m in Firsts.materials(thing):
		names.append(m.shader.resource_path if m is ShaderMaterial else str([m.transparency,m.shading_mode,m.blend_mode,m.cull_mode,m.vertex_color_use_as_albedo,m.normal_enabled,m.emission_enabled]))
	return "%s %d" % [names,thing.mesh.surface_get_format(0) if thing.mesh is ArrayMesh else 0]

# Up to the village at a run, and away again, as fast as frames really pass.
func approach():
	var land := GDScript.new()
	land.source_code = "extends RefCounted\nfunc at(x,y): return Vector3(x,0,-y)\n"
	land.reload()
	var village := Neighbors.new()
	root.add_child(village)
	village.populate(land.new())
	check(village.actors.is_empty(),"nobody has a figure to begin with")
	var p := HERE+Vector2(170,0)
	var before := Time.get_ticks_usec()
	var worst := 0.0
	var late := {}
	var gap := 0.0
	while p.x>HERE.x:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := minf((now-before)/1e6,.1)
		before = now
		gap = maxf(gap,dt)
		p.x -= RUN*dt
		village.animate(p,dt)
		for id in Residents.near(p,Neighbors.SIGHT):
			if not village.actors.has(id):
				late[id] = snappedf(p.distance_to(Residents.PEOPLE[id].place),.1)
		await process_frame
	check(late.is_empty(),"everybody is there before they can be seen: %s" % late)
	var about := Residents.near(p,Neighbors.SIGHT)
	check(about.size()>=5 and about.all(func(id): return village.actors[id].visible),"and to be seen (%d)" % about.size())
	check(village.actors.size()<Residents.PEOPLE.size()*.8,"the others are not made (%d of %d)" % [village.actors.size(),Residents.PEOPLE.size()])
	# At once, somewhere else.
	p = Vector2(3764,3876)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec()-from<4000 and village.missing(p):
		village.animate(p,1.0/60)
		await process_frame
	check(village.missing(p).is_empty(),"after a jump they are all there within %d ms" % (Time.get_ticks_msec()-from))
	print("a jump to the halfway house: %d ms until all %d are there" % [Time.get_ticks_msec()-from,Residents.near(p,Neighbors.LATE).size()])
	p = Vector2(-9000,-9000)
	from = Time.get_ticks_msec()
	while Time.get_ticks_msec()-from<4000 and (village.actors or village._half or village._asked):
		village.animate(p,1.0/60)
		await process_frame
	check(village.actors.is_empty() and village._half.is_empty() and village._asked.is_empty() and village._kept.is_empty() and village.drawn.is_empty(),"with nobody about, nothing is left of them")
	await process_frame
	check(village.get_child_count()==0,"nor of their figures (%d)" % village.get_child_count())
	village.free()

# Somebody speaks who has no figure, or whose figure is put away while they speak: the
# server says who speaks, and knows nothing of figures (murmurs.gd).
func unseen():
	var stage := GDScript.new()
	stage.source_code = """extends Node3D
const Residents = preload("res://residents.gd")
const Coal = preload("res://coal.gd")
var neighbors
var camera
var motion = {"point":Vector2.ZERO,"storey":0}
var talk = {"visible":false,"speaker":""}
"""
	stage.reload()
	var coast = stage.new()
	root.add_child(coast)
	coast.motion.point = Residents.PEOPLE.quay.place
	coast.camera = Camera3D.new()
	coast.add_child(coast.camera)
	coast.neighbors = {"actors":{}}
	var murmurs = preload("res://murmurs.gd").new()
	coast.add_child(murmurs)
	murmurs.set_process(false)
	murmurs.build(coast)
	murmurs.say("quay","Mind the gangway.")
	murmurs.say("nobody","Mind the gangway.")
	var there = murmurs.bubbles.get("quay")
	check(there!=null and murmurs.bubbles.size()==1,"what somebody says is kept until they have a figure")
	if there:
		var left: float = there.remaining
		for i in 3:
			murmurs._process(.1)
		check(is_equal_approx(left-there.remaining,.3) and not there.visible,"and shown over nobody meanwhile")
		murmurs._process(100.0)
		check(murmurs.bubbles.is_empty(),"nor kept for ever")
	coast.free()

# Nobody sees them, and still everybody is where the hour has them.
func the_day():
	var folk := Folk.new(Motion.new())
	folk.start(5.0)
	var astray := {}
	for i in 24*60:
		var hour := fposmod(5.0+i/60.0,24.0)
		folk.step(2.0,hour,[],{})
		if i%60==30:
			for life in folk.lives.values():
				if life.hours and (life.hour_entry!=Folk.entry(life,hour) or life.path or life.spot not in life.hours[life.hour_entry].spots+["home"]):
					astray[life.id] = hour
	check(astray.is_empty(),"unseen, they keep their hours: %s" % astray)
	check(folk.awake.is_empty() and folk.motion.bodies.is_empty(),"and stand in nobody's way")
	# Somebody comes by for a moment, and somebody is there.
	folk.step(.05,12.0,[HERE],{})
	check(folk.awake.size()>5 and folk.awake.size()<folk.lives.size() and folk.motion.bodies.size()>3,"with a traveller there they are about (%d)" % folk.awake.size())
	folk.step(.05,12.0,[],{})
	check(folk.awake.is_empty(),"and gone again")
	folk.home()

# Thousands more, in villages of their own far away. What does a step cost, and what goes
# to each traveller?
# In the middle of the morning, when nobody is due anywhere. At noon the school lets six
# children out at once, and it would be their looking for a way that is timed.
const QUIET := 9.5
func costs():
	var folk := Folk.new(Motion.new())
	folk.start(QUIET)
	var few := cost(folk)
	folk.home()
	var known := Residents.PEOPLE.keys()
	var spots: Dictionary = Folk.ROUTINES.spots
	var own := spots.keys()
	for n in MANY:
		# Whole villages, each a copy of everything there is, with its own places to go.
		var village := n/known.size()
		var off := Vector2(20000+8000*(village%10),8000*(village/10))
		var like: String = known[n%known.size()]
		if n%known.size()==0:
			for name in own:
				var spot: Dictionary = spots[name].duplicate()
				spot.at += off
				spots["%s@%d" % [name,village]] = spot
		var person: Dictionary = Residents.PEOPLE[like].duplicate()
		person.home += off
		person.cell = Vector2i(1<<20,n)
		var id := "extra%d" % n
		Residents.PEOPLE[id] = person
		Residents._cells[person.cell] = [id]
		Residents.put(id,person.home)
		if Folk.ROUTINES.residents.has(like):
			Folk.ROUTINES.residents[id] = Folk.ROUTINES.residents[like].map(func(part):
				var there: Dictionary = part.duplicate()
				there.spots = part.spots.map(func(name): return name if name=="home" else "%s@%d" % [name,village])
				return there)
	folk = Folk.new(Motion.new())
	var began := Time.get_ticks_usec()
	folk.start(QUIET)
	began = Time.get_ticks_usec()-began
	var many := cost(folk)
	print("a step: %.3f ms with %d residents, %.3f ms with %d. With nobody about: %.3f and %.3f ms. Beginning the day: %.0f ms" % [few[0],known.size(),many[0],Residents.PEOPLE.size(),few[1],many[1],began/1000.0])
	check(many[0]<few[0]*2+.1,"%d more residents cost %.3f ms a step instead of %.3f" % [MANY,many[0],few[0]])
	check(many[1]<.05,"and nothing with nobody about (%.3f ms)" % many[1])
	var spent := Time.get_ticks_usec()
	for i in 200:
		Residents.near(HERE,World.INTEREST)
	check((Time.get_ticks_usec()-spent)/200.0<400,"who is near a traveller is known at once (%.0f µs)" % ((Time.get_ticks_usec()-spent)/200.0))
	folk.home()
	for id in Residents.PEOPLE.keys():
		if id.begins_with("extra"):
			Residents._cells.erase(Residents.PEOPLE[id].cell)
			Residents.PEOPLE.erase(id)
			Folk.ROUTINES.residents.erase(id)
	for name in spots.keys():
		if "@" in name:
			spots.erase(name)

# The middle one of many steps, with a traveller in Pebblewick and with none anywhere. Then a day
# goes by. ms.
func cost(folk) -> Array:
	var out := []
	for people in [[HERE],[]]:
		var took := []
		for i in 600:
			var began := Time.get_ticks_usec()
			folk.step(1.0/20,QUIET+i*.001,people,{})
			took.append(Time.get_ticks_usec()-began)
			# Looking for a way takes a set time, whoever looks.
			folk.seekers.clear()
			folk.search = null
		folk.said.clear()
		took.sort()
		out.append(took[300]/1000.0)
	return out
