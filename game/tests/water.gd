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
	scene.queue_free()
	await process_frame
	print("Water failures ",failures)
	quit(1 if failures else 0)

# sea.gd repeats the shader's surface. Its numbers must be the shader's.
func same_numbers():
	var text := FileAccess.get_file_as_string("res://art/water.gdshaderinc")
	for name in ["OMEGA","LOW","RANGE","FLOOD","SHELF","RUNUP"]:
		var find := RegEx.create_from_string("const float %s = (-?[0-9.]+);" % name).search(text)
		check(find!=null and is_equal_approx(find.get_string(1).to_float(),(Sea as Script).get_script_constant_map()[name]),"%s is the same in sea.gd and the shader" % name)

# Every six metres of the walkable Reach: painted water is water on the chart.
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
	check(sea.footing(Vector2(1440,6020),-.45)==0,"and walks on top of the causeway's bar")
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
