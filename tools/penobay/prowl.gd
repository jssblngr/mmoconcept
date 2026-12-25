extends SceneTree

# Where one more den could be, as the game's own feet find it: run by prowl.py.
#   godot --headless -s ../tools/penobay/prowl.gd -- FILE
# Writes [east, north, height, sand by the water] for open spots in every tile above
# ground: dry, clear of trees and walls, and joined by dry land to a den there already.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const Motion = preload("res://motion.gd")
const Country = preload("res://country.gd")
const TRIES := 90
const ROOM := 4.0

func _initialize():
	run.call_deferred()

func run():
	var m := Motion.new()
	var map = m.map
	var dice := RandomNumberGenerator.new()
	var out := []
	for key: Vector2i in map.tile_keys:
		map.ensure_chunk(key)
	for key: Vector2i in map.tile_keys:
		if key.x>60:
			continue
		dice.seed = ("%d_%d" % [key.x,key.y]).hash()
		var known: Array = map.dens.filter(func(d): return maxi(absi(d.tile.x-key.x),absi(d.tile.y-key.y))<=1).map(func(d): return d.at)
		for i in TRIES:
			var p := Map.origin(key)+Vector2(dice.randi_range(6,186),dice.randi_range(6,186))+Vector2(.5,.5)
			if not Country.open(m,p,p) or map.building_at(p) or map.roofed(p):
				continue
			var clear := true
			for a in 12:
				clear = clear and m.clear_spot(p+Vector2.from_angle(a*TAU/12)*ROOM,0)
			if not clear or not known.any(func(q): return q.distance_to(p)<230 and Country.open(m,q,p)):
				continue
			var wet := false
			for a in 12:
				wet = wet or map.kind_at(p+Vector2.from_angle(a*TAU/12)*13)==Ground.WATER
			out.append([p.x,p.y,snappedf(map.height(p),.01),wet,map.kind_at(p)==Ground.SAND,snappedf(Country.quiet(p),1)])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	print("Open spots ",out.size())
	quit()
