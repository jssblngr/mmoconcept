extends "res://tests/making/fellers.gd"

# A feller for tests/making/film.gd, which says which tree only through what is
# on the screen. way is a plan (fellers.gd), with ":north" and so on after it for
# the way the tree should fall: ":north" puts the front cut on the far side.
var way_ := ""

func _init(way: String,_seeded: int,_tuning: Dictionary):
	way_ = way

func act(sees: Dictionary) -> Array:
	if id=="":
		if sees.id=="":
			return [Vector2.ZERO,false,false]
		super._init(way_.get_slice(":",0),sees.id)
		if ":" in way_:
			want = {"north":Vector2(0,1),"south":Vector2(0,-1),"east":Vector2(1,0),"west":Vector2(-1,0)}[way_.get_slice(":",1)]
	return mind(sees)
