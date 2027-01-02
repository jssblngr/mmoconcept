extends SceneTree

# 0.45: rivers, surf and tide. The chart (tools/penobay/water.py) must agree
# with the painted banks, the current must run the way the rivers do, and none
# of it may move the shore anyone walks on. How it looks still needs eyes.
# XDG_DATA_HOME=$(mktemp -d /tmp/shared.XXXXXXXX) godot --headless -s tests/water.gd
const Ground = preload("res://world/ground.gd")
const Sea = preload("res://sea.gd")
const NARROWS := Vector2(2041,3720)
const OFFSHORE := Vector2(1180,3860)
var failures := 0

func check(ok: bool,what: String):
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://coast.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_process(false)
	scene.set_physics_process(false)
	same_numbers()
	banks(scene)
	rivers(scene.sea)
	tide(scene.sea)
	waves(scene.sea)
	feet(scene)
	boats(scene)
	pier(scene)
	shared_out(scene)
	seated(scene.sea)
	surface(scene)
	secret(scene)
	moon(scene)
	fish(scene)
	scene.queue_free()
	await process_frame
	print("Water failures ",failures)
	quit(1 if failures else 0)

# sea.gd repeats the shader's surface. Its numbers must be the shader's.
func same_numbers():
	var text := FileAccess.get_file_as_string("res://art/water.gdshaderinc")
	check("min(out_ * .078 + out_ * out_ * .0009, 4.2)" in text and "1.35 * (1. - exp(-out_ * .22))" in text,"the bed is laid the same in sea.gd and the shader")
	for name in ["OMEGA","LOW","RANGE","FLOOD","SHELF","RUNUP"]:
		var find := RegEx.create_from_string("const float %s = (-?[0-9.]+);" % name).search(text)
		check(find!=null and is_equal_approx(find.get_string(1).to_float(),(Sea as Script).get_script_constant_map()[name]),"%s is the same in sea.gd and the shader" % name)

# Every six metres of the walkable Reach: painted water is water on the chart.
# The renderer has room for about 250 things with a shader value of their own.
# What there are many of has to share its materials instead (0.56), or have one of its
# own (0.88.1): a crowd's hair, beards and clothes and the animals round it ran out of
# them, and then nobody was drawn right any more.
func shared_out(scene):
	for path in ["res://art/sunken.gdshader","res://art/footing.gdshader","res://art/fur.gdshader","res://art/painted_worn.gdshader",
			"res://art/painted/hair/hair.gdshader","res://art/painted/hair/crest.gdshader","res://art/painted/beards/beard.gdshader","res://art/painted/ornaments/ornament.gdshader"]:
		check(not FileAccess.get_file_as_string(path).contains("instance uniform"),"%s holds no value for each thing" % path.get_file())
	check(scene.sea._sunk.size()<=20,"what stands in the water shares %d materials" % scene.sea._sunk.size())

# A stone set on a lake's surface is let down to its bed (0.56). What was laid
# deep, stands in the sea or on land, or floats, stays where it was put.
func seated(sea):
	var stone := "res://props/rocks/standing_stone_a.tscn"
	var lake := Vector2(3080.83,5194.31)
	check(sea.seat(stone,0,lake)>.8,"Saint Jonn's stones stand on the bed (%.2f m down)" % sea.seat(stone,0,lake))
	check(sea.seat(stone,-.6,lake)==0,"a stone already laid deep stays")
	check(sea.seat(stone,0,Vector2(1440,3936))==0,"a stone on land stays")
	check(sea.seat("res://props/coastal/rowboat_a.tscn",0,lake)==0,"a boat floats")

func banks(scene):
	var map = scene.motion.map
	var wrong := []
	var seen := 0
	for n in range(1731,6528,6):
		for x in range(387,2490,6):
			var p := Vector2(x,n)
			if not map.has_chunk(Vector2i(int(p.x/192),int(p.y/192))):
				continue
			var d: float = scene.sea.chart_at(p).z
			if absf(d)<1.6:
				continue
			seen += 1
			if (map.kind_at(p) in [Ground.WATER,Ground.DECK])!=(d>0):
				wrong.append(p)
	print("Compared %d places with the painted banks: %d differ" % [seen,wrong.size()])
	check(seen>40000,"most of the Reach was compared (%d places)" % seen)
	check(wrong.size()<seen*.0005,"the chart follows the painted banks (%d differ, first %s). Run tools/penobay/water.py after painting water." % [wrong.size(),wrong.slice(0,4)])

func rivers(sea):
	var quick: Vector4 = sea.chart_at(NARROWS)
	check(quick.y<-3.0 and absf(quick.x)<1.0,"the Wend runs south and fast through the narrows (%.1f, %.1f)" % [quick.x,quick.y])
	var slack: Vector4 = sea.chart_at(Vector2(2160,2990))
	check(Vector2(slack.x,slack.y).length()<Vector2(quick.x,quick.y).length()*.4,"and slackens where it widens")
	var aroo: Vector4 = sea.chart_at(Vector2(1880,5600))
	check(aroo.x>1.0 and aroo.y<-.4,"the Aroo runs south-east out of Moonpool (%.1f, %.1f)" % [aroo.x,aroo.y])
	check(sea.chart_at(Vector2(2047,3657)).w<-.3 and sea.chart_at(Vector2(2100,3270)).w>-.1,"white among the boulders, smooth below them")
	for p in [Vector2(1250,5950),Vector2(1440,6020),Vector2(1330,6150)]:
		var still: Vector4 = sea.chart_at(p)
		check(Vector2(still.x,still.y).length()<.6 and still.w<=.02 and still.w>=-.05,"Moonpool has no swell, tide or rapids (%s)" % p)

func tide(sea):
	for pair in [[3.0,1.0],[9.0,0.0],[15.0,1.0],[21.0,0.0]]:
		check(absf(Sea.tide_at(pair[0])-pair[1])<.001,"the tide at %d is %d" % pair)
	var level := {}
	for h in [9.0,15.0]:
		sea.advance(h,0.0)
		var total := 0.0
		for i in 200:
			sea.seconds = i*1.37
			total += sea.height(OFFSHORE)
		level[h] = total/200
	check(absf(level[15.0]-level[9.0]-Sea.RANGE)<.05,"high water stands %.2f m above low" % (level[15.0]-level[9.0]))
	sea.advance(15.0,0.0)
	check(sea.rise(Vector2(1441,3932),4.0)==0 and sea.rise(Vector2(1360,3925),0.0)==0,"and never reaches the village")

func waves(sea):
	var low := INF
	var high := -INF
	sea.advance(15.0,0.0)
	for i in 400:
		sea.seconds = i*.31
		for d in [3.0,8.0,14.0,30.0,47.0]:
			var h: float = sea.sea_height(d,OFFSHORE,1.0)
			low = minf(low,h)
			high = maxf(high,h)
	print("Waves %.2f m above and %.2f below still water" % [high,-low])
	check(high<.7 and high>.25 and low>-.45,"waves stand %.2f above and %.2f below still water" % [high,-low])
	# A crest nearer the shore comes later: waves travel in, and slow down.
	sea.seconds = 100.0
	var far: float = sea.surf_phase(30.0,OFFSHORE)-sea.surf_phase(20.0,OFFSHORE)
	var near: float = sea.surf_phase(12.0,OFFSHORE)-sea.surf_phase(2.0,OFFSHORE)
	check(far>0 and near>far*1.8,"waves run toward the shore and close up in the shallows")

# Drawing only: the ground, and where anyone can stand, stay as they were.
func feet(scene):
	var sea = scene.sea
	sea.advance(9.0,0.0)
	check(sea.footing(Vector2(1441,3932),4.0)==0,"feet stay on dry ground")
	var ford: float = sea.footing(NARROWS,-.45)
	check(ford<-.25 and ford>-.45,"a traveller wades the ford (%.2f)" % ford)
	# In the lagoon they stand on the rocks while those are there, and wade home without.
	scene.lagoon.open = true
	var rocks: float = sea.footing(Vector2(1440,6020),-.45)
	scene.lagoon.open = false
	var home: float = sea.footing(Vector2(1440,6020),-.45)
	check(rocks<-.1 and rocks>-.3 and home<rocks-.05 and home>-.45,"shallower on the rocks in the lagoon than without them (%.2f, %.2f)" % [rocks,home])
	sea.advance(15.0,0.0)
	var before: float = scene.motion.map.height(OFFSHORE)
	sea.advance(9.0,1.0)
	check(scene.motion.map.height(OFFSHORE)==before,"the tide never changes the ground itself")
	var beach := Vector2(1318,3862)
	for i in 40:
		if scene.motion.map.kind_at(beach)==Ground.SAND:
			break
		beach.x += 1
	check(not scene.motion.map.blocked(beach),"the flooded beach can always be walked")

func boats(scene):
	var pier := Vector2(1322,3928)
	scene.motion.point = pier
	scene.motion.ensure_at(pier)
	scene.stream.update(pier,false)
	scene.sea.gather()
	check(scene.sea.boats.size()>=2,"the boats at the pier are afloat (%d)" % scene.sea.boats.size())
	var least := INF
	var most := -INF
	for h in [9.0,15.0]:
		for i in 60:
			scene.sea.advance(h,.21)
			for boat in scene.sea.boats:
				var moved: Vector3 = boat[0].global_position-boat[1].origin
				check(Vector2(moved.x,moved.z).length()<.001,"a boat stays at its mooring")
				check(boat[0].global_basis.y.y>.9,"and does not capsize")
				least = minf(least,moved.y)
				most = maxf(most,moved.y)
	print("%d boats ride from %.2f to %.2f m" % [scene.sea.boats.size(),least,most])
	check(most-least>Sea.RANGE*.9 and most<1.3,"they ride the tide (%.2f to %.2f m)" % [least,most])

# The West Pier (0.45): the sea rises and falls under it without reaching the
# boards, its piles stand in the lowest water, and it is walked from end to end.
func pier(scene):
	var map = scene.motion.map
	var sea = scene.sea
	var deck: float = map.height(Vector2(1300,3928))
	var top := -INF
	var bottom := INF
	for h in [15.0,9.0]:
		var level := 0.0
		for i in 240:
			sea.advance(h,.21)
			for x in [1288.0,1300.0,1312.0]:
				var y: float = sea.height(Vector2(x,3928))
				top = maxf(top,y)
				bottom = minf(bottom,y)
				level += y/720
		print("  at %d:00 the sea under the pier stands at %.2f m" % [h,level])
	print("  boards %.2f m, sea %.2f to %.2f m" % [deck,bottom,top])
	check(deck-top>.7,"the highest wave passes well under the boards (%.2f m)" % (deck-top))
	var built := []
	for tile in scene.stream.shown.values():
		for node in tile.find_children("WestPier*","Node3D",true,false):
			built.append(node)
	check(built.size()==2,"the pier and its landing are there")
	for node in built:
		var box: AABB = node.get_node("Built").global_transform*node.get_node("Built").mesh.get_aabb()
		check(box.position.y<bottom-.3,"its piles reach below the lowest water (%.2f m)" % box.position.y)
	var last: float = map.height(Vector2(1329,3928))
	var x := 1329.0
	while x>1288.0:
		x -= .25
		var y: float = map.height(Vector2(x,3928))
		check(absf(y-last)<.13 and not map.blocked(Vector2(x,3928)),"no step up the gangway at %.2f (%.2f m)" % [x,y-last])
		last = y
	check(is_equal_approx(last,deck),"the landing is level with the pier")
	check(scene.motion.clear_spot(Vector2(1289,3931)) and scene.motion.clear_spot(Vector2(1289,3925)),"both ends of the landing can be stood on")
	check(not scene.motion.clear_spot(Vector2(1319.2,3930.3)) and not scene.motion.clear_spot(Vector2(1320.4,3925.8)),"nobody climbs its sides from the beach")

# 0.54: a clear skin over a bed. One material for all of it, only where there is
# water, and the pictures it reads come in as they were painted.
func surface(scene):
	var skins := 0
	var dry := 0
	var patches := 0
	for tile in scene.stream.shown.values():
		for skin in tile.find_children("Water_*","MeshInstance3D",true,false):
			skins += 1
			check(skin.material_override==Ground.surface(),"all water shares one material")
			check(skin.mesh.get_surface_count()==1 and skin.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"and casts no shadow")
		patches += tile.find_children("Patch_*","MeshInstance3D",true,false).size()
	dry = patches-skins
	print("Water lies over %d of %d patches round the pier" % [skins,patches])
	check(skins>0 and dry>0,"there is a surface where there is water, and only there (%d wet, %d dry)" % [skins,dry])
	var foam: Image = load("res://art/foam.png").get_image()
	check(foam.has_mipmaps() and not foam.is_compressed(),"foam.png keeps its mipmaps and is never compressed into blocks")
	var wet := 0
	for tile in scene.stream.shown.values():
		for node in tile.find_children("WestPier*","Node3D",true,false):
			wet += int(node.get_node("Built").material_overlay!=null)
	check(wet==2,"the pier's piles fade with depth (%d)" % wet)

# The water is clear now, and what lies in Moonpool must still be a secret by day.
func secret(scene):
	var view = scene.lagoon_view
	view.advance(view.middle,false,0.0,0.0,20.0)
	check(not view.rocks.visible,"nothing can be seen in the lagoon by looking down by day")
	view.advance(view.middle,true,1.0,0.0,20.0)
	check(view.rocks.visible and view.rocks.position.y<view.surface-.1,"and by night it lies under the surface")
	view.advance(view.middle,false,0.0,0.0,20.0)

# The moon in the water is inside the ordinary view at its highest, whichever
# way the view is turned, and follows the clock.
func moon(scene):
	var sea = scene.sea
	scene.clock.moon = 14.0
	scene.vista.lift = 0.0
	scene.light.shelter = 0.0
	for view in scene.VIEWS.size():
		scene.view_index = view
		var ahead := Basis.from_euler(Vector3(deg_to_rad(-scene.motion.PITCH),deg_to_rad(scene.VIEWS[view]),0))
		for hour in [22.0,0.0,2.0]:
			var m: Vector4 = sea.moon_seen(hour)
			# What the eye must look along to see it in flat water.
			var look: Vector3 = ahead.inverse()*Vector3(m.x,-m.y,m.z)
			var up := rad_to_deg(atan2(look.y,-look.z))
			var side := rad_to_deg(atan2(look.x,-look.z))
			check(m.w>.5 and absf(up)<11 and absf(side)<19,"a full moon shows in the water at %d, view %d (%.0f up, %.0f across)" % [hour,view,up,side])
	check(sea.moon_seen(12.0).w<.01,"and not at noon")
	scene.clock.moon = 0.0
	check(sea.moon_seen(0.0).w<.01,"nor a new moon at midnight, which is under the world")
	scene.clock.moon = 14.0

# Fish keep to water that suits them, under the surface and over the bed, and
# make off when someone comes.
func fish(scene):
	var sea = scene.sea
	var life = sea.fish
	var most := 0
	for place in [["the beach",Vector2(1301,3880),"smelt"],["the Wend",Vector2(2080,3640),"trout"],["Moonpool",Vector2(1240,5941),"carp"]]:
		scene.motion.point = place[1]
		scene.motion.ensure_at(place[1])
		life.shoals.clear()
		life._clock = 9.0
		var kinds := {}
		var out := 0
		var high := 0
		for i in 900:
			sea.seconds = i/30.0
			life.advance(15.0,1.0/30)
			most = maxi(most,life.school.visible_instance_count)
			if i%30:
				continue
			for shoal in life.shoals.values():
				if shoal==null:
					continue
				kinds[shoal.kind] = true
				for one in shoal.fish:
					var w: Vector4 = sea.chart_at(one.at)
					out += int(w.z<1.0 or w.w<-.2)
					var level: float = sea.height(one.at) if w.w>.02 else scene.motion.map.height(one.at)
					high += int(one.y>level-.04 or one.y<level-sea.bed(w)-1.2)
		check(kinds.has(place[2]),"%s live at %s (%s)" % [place[2],place[1],kinds.keys()])
		check(out==0,"no fish at %s strays aground or into the rapids (%d)" % [place[0],out])
		check(high==0,"and none leaves the water (%d)" % high)
	check(most>8 and most<=life.MOST,"a few at a time (%d)" % most)
	# Walk up to one.
	var shoal = life.shoals.values().filter(func(s): return s!=null)[0]
	var was: Vector2 = shoal.at
	scene.motion.point = was+Vector2(1.5,0)
	for i in 45:
		life.advance(15.0,1.0/30)
	check(shoal.at.distance_to(scene.motion.point)>3.0,"they make off from a traveller (%.1f m)" % shoal.at.distance_to(scene.motion.point))
	# Where people fish, every fish they see is one they can catch.
	var Hands = load("res://making/hands.gd")
	var waters: Array = Hands.listed().filter(func(place): return place.kind=="fishing")
	check(waters.size()>1,"there are places to fish (%d)" % waters.size())
	var strays := 0
	for place in waters:
		var stand := Vector2(place.stand[0],place.stand[1])
		for x in range(-60,61,2):
			for y in range(-60,61,2):
				var p := stand+Vector2(x,y)
				if life.kind_at(p)=="" and not life.fits("smelt",p) and not life.fits("trout",p):
					continue
				for bank in place.tuning.banks:
					for post in bank:
						strays += int(p.distance_to(Vector2(post[0],post[1]))<=place.tuning.far+2)
				for d in place.tuning.decks:
					strays += int(Rect2(d[0],d[1],d[2]-d[0],d[3]-d[1]).grow(place.tuning.far+2).has_point(p) and p.distance_to(Vector2(clampf(p.x,d[0],d[2]),clampf(p.y,d[1],d[3])))<=place.tuning.far+2)
				for stock in place.tuning.stock:
					for post in stock.get("path",[])+stock.get("homes",[]):
						strays += int(p.distance_to(Vector2(post[0],post[1]))<=5)
	check(strays==0,"and none of these fish within a cast of them (%d)" % strays)
	check(life.kind_at(Vector2(2047,3657))=="" and life.kind_at(Vector2(1441,3932))=="","none in the rapids or on land")
