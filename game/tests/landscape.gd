# On the server's collision map, sample the trails down to half a metre.
extends SceneTree

const Motion = preload("res://motion.gd")
const Ground = preload("res://world/ground.gd")
var failures := 0

const ROUTES := {
	"Moonpool": [[1408,3955],[1345,4050],[1250,4200],[1209,4342],[1130,4475],
		[1101,4598],[1026,4720],[972,4845],[945,5008],[1009,5210],[997,5380],
		[1040,5520],[1215,5645],[1340,5700],[1412,5844],[1440,5994]],
	"Smuggler's Rest": [[1408,3915],[1310,3760],[1236,3560],[1200,3420],[1070,3270],
		[980,3135],[947,3020],[1036,2845],[922,2700],[977,2550],[1036,2460],[1110,2290],
		[1088,2195],[1050,2140],[983,2100],[955,2074],[934,2051],[930,2039],[914,2038]],
	"North Farms": [[1440,3972],[1460,4120],[1560,4340],[1680,4560],[1712,4618],
		[1748,4669],[1850,4780],[2080,4940],[2260,5030]],
	"South Farms": [[1440,3900],[1465,3720],[1560,3480],[1680,3220],[1830,3000],[1862,2990],
		[2100,2800],[2350,2680]],
}

func check(condition: bool, label: String):
	if not condition:
		printerr("FAIL ",label)
		failures += 1

func _initialize():
	var m := Motion.new()
	m.index_map()
	check(m.map.height(Vector2(1460,5260))>30,"North Bluff rises above the fields")
	check(m.map.height(Vector2(1440,3936))<5,"Font stays low")
	for transect in [[5570,1880,2080],[3720,2023,2054],[6100,1110,1340],[3928,1050,1280]]:
		for x in range(transect[1],transect[2]):
			var p := Vector2(x,transect[0])
			if m.map.kind_at(p)!=Ground.WATER:
				check(false,"water transect interrupted at %s" % p)
				break
	for p in [Vector2(1440,6045),Vector2(835,2038),Vector2(1412,6008),Vector2(1468,6008)]:
		check(not m.map.blocked(p),"dry landing %s" % p)
	for route in ROUTES:
		walk(m,route,ROUTES[route])
	print("Landscape failures ",failures)
	quit(1 if failures else 0)

func walk(m: Motion, label: String, path: Array):
	var length := 0.0
	var seconds := 0.0
	for j in range(1,path.size()):
		var a := Vector2(path[j-1][0],path[j-1][1])
		var b := Vector2(path[j][0],path[j][1])
		var steps := ceili(a.distance_to(b)*2)
		length += a.distance_to(b)
		for i in steps:
			var p := a.lerp(b,float(i)/steps)
			if not m.clear_spot(p):
				check(false,"%s blocked at %s" % [label,p])
				break
			seconds += a.distance_to(b)/steps/6.5/Motion.pace(m.grade(p,b-a))
	print("%s %.0f m, estimated %.2f minutes at full pace" % [label,length,seconds/60])
