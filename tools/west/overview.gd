extends SceneTree

# Draws docs/art/west-overview.png: the whole region from above, from the
# baked tiles, with the tile grid, every tile's name and the named regions.
# This is how to find which tile to open in the editor.
#
#   sh tools/west.sh is not needed; from the repository root run
#   cd game && godot --headless -s "$PWD/../tools/west/overview.gd"
#
# One pixel is one metre. North is up.

const Map = preload("res://world/map.gd")
const Ground = preload("res://world/ground.gd")
const OUT := "../docs/art/west-overview.png"
const MARGIN := 28
const COLOURS := [Color8(118,150,84),Color8(150,118,82),Color8(168,164,156),Color8(222,206,150),Color8(64,104,150),Color8(70,66,62),Color8(140,104,68)]

# Region ids drawn with a place name of their own.
const LABEL := {"square":"brassring","north_shore":"","south_shore":""}

var image: Image

func _initialize():
	var map = Map.shared()
	if map.tiles.is_empty():
		printerr("No baked tiles.")
		quit(1)
		return
	var area: Rect2 = map.extent
	var w := int(area.size.x)+MARGIN*2
	var h := int(area.size.y)+MARGIN*2+24
	image = Image.create(w,h,false,Image.FORMAT_RGB8)
	image.fill(Color8(28,30,34))
	var top := 24+MARGIN
	# Ground, one sample per metre.
	for key in map.tiles:
		var tile = map.tiles[key]
		var corner := Map.origin(key)-area.position
		for y in 64:
			for x in 64:
				var k: int = tile.kinds[(127-(y*2))*128+x*2]
				var shade: float = 1.0+(tile.posts[(64-y)*65+x]-1.5)*.06
				var c: Color = COLOURS[k]*shade
				image.set_pixel(int(corner.x)+x+MARGIN,top+int(area.size.y)-1-(int(corner.y)+y),c)
	# What blocks: props darker, shores lighter.
	for c in map.circles:
		var p := to_image(Vector2(c.x,c.y),area,top)
		var r: float = c.z-Map.BODY
		var shore: bool = absf(r-Map.SHORE)<.01
		if shore:
			continue
		dot(p,maxf(r,.6),Color8(40,36,34))
	# Tile grid and names.
	for key in map.tiles:
		var corner := to_image(Map.origin(key)+Vector2(0,64),area,top)
		for i in 64:
			blend(corner+Vector2i(i,0),Color(1,1,1),.22)
			blend(corner+Vector2i(0,i),Color(1,1,1),.22)
		text(Map.tile_name(key),corner+Vector2i(3,3),1,Color8(255,236,160),Color8(20,20,20))
	# Markers: the font, residents, dens and the reserved encounter site.
	for f in map.fonts:
		ring(to_image(f.at,area,top),5,Color8(80,240,220))
	for id in map.residents:
		dot(to_image(map.residents[id].at,area,top),2.2,Color8(80,170,255))
	for d in map.dens:
		dot(to_image(d.at,area,top),2.6,Color8(235,70,50))
	# Region names at the middle of their markers.
	var names: Dictionary = preload("res://content.gd").names()
	var spots := {}
	for r in map.regions:
		if not spots.has(r.region):
			spots[r.region] = []
		spots[r.region].append(r.at)
	for id in spots:
		var sum := Vector2.ZERO
		for p in spots[id]:
			sum += p
		var mid: Vector2 = sum/spots[id].size()
		# The nearest marker of its own, so a curved region keeps its label inside.
		var best: Vector2 = spots[id][0]
		for p in spots[id]:
			if p.distance_to(mid)<best.distance_to(mid):
				best = p
		var place: String = LABEL.get(id,id)
		var words: String = names.places.get(place,id.replace("_"," ")) if place else id.replace("_"," ")
		words = words.trim_prefix("the ").to_upper()
		var at := to_image(best,area,top)
		text(words,at-Vector2i(words.length()*6,7),2,Color8(255,255,255),Color8(10,10,10))
	text("WEST REGION  ·  TILES ARE EAST_NORTH, 64 M EACH  ·  NORTH UP  ·  BLUE RESIDENTS  RED DENS  CYAN FONT",Vector2i(MARGIN,8),1,Color8(230,230,230),Color8(28,30,34))
	var path := ProjectSettings.globalize_path("res://").path_join(OUT).simplify_path()
	image.save_png(path)
	print("Wrote %s (%d x %d)" % [path,w,h])
	quit(0)

func to_image(p: Vector2,area: Rect2,top: int) -> Vector2i:
	return Vector2i(int(p.x-area.position.x)+MARGIN,top+int(area.size.y)-1-int(p.y-area.position.y))

func inside(p: Vector2i) -> bool:
	return p.x>=0 and p.y>=0 and p.x<image.get_width() and p.y<image.get_height()

func blend(p: Vector2i,c: Color,a: float):
	if inside(p):
		image.set_pixelv(p,image.get_pixelv(p).lerp(c,a))

func dot(p: Vector2i,r: float,c: Color):
	var n := ceili(r)
	for dy in range(-n,n+1):
		for dx in range(-n,n+1):
			if dx*dx+dy*dy<=r*r and inside(p+Vector2i(dx,dy)):
				image.set_pixelv(p+Vector2i(dx,dy),c)

func ring(p: Vector2i,r: float,c: Color):
	for k in 64:
		var q := p+Vector2i(Vector2.from_angle(TAU*k/64.0)*r)
		dot(q,1.0,c)

# ------------------------------------------------------------ a tiny font

const GLYPHS := {
	"A":["01110","10001","10001","11111","10001","10001","10001"],
	"B":["11110","10001","10001","11110","10001","10001","11110"],
	"C":["01111","10000","10000","10000","10000","10000","01111"],
	"D":["11110","10001","10001","10001","10001","10001","11110"],
	"E":["11111","10000","10000","11110","10000","10000","11111"],
	"F":["11111","10000","10000","11110","10000","10000","10000"],
	"G":["01111","10000","10000","10011","10001","10001","01111"],
	"H":["10001","10001","10001","11111","10001","10001","10001"],
	"I":["11111","00100","00100","00100","00100","00100","11111"],
	"J":["00111","00010","00010","00010","00010","10010","01100"],
	"K":["10001","10010","10100","11000","10100","10010","10001"],
	"L":["10000","10000","10000","10000","10000","10000","11111"],
	"M":["10001","11011","10101","10101","10001","10001","10001"],
	"N":["10001","11001","10101","10011","10001","10001","10001"],
	"O":["01110","10001","10001","10001","10001","10001","01110"],
	"P":["11110","10001","10001","11110","10000","10000","10000"],
	"Q":["01110","10001","10001","10001","10101","10010","01101"],
	"R":["11110","10001","10001","11110","10100","10010","10001"],
	"S":["01111","10000","10000","01110","00001","00001","11110"],
	"T":["11111","00100","00100","00100","00100","00100","00100"],
	"U":["10001","10001","10001","10001","10001","10001","01110"],
	"V":["10001","10001","10001","10001","10001","01010","00100"],
	"W":["10001","10001","10001","10101","10101","10101","01010"],
	"X":["10001","10001","01010","00100","01010","10001","10001"],
	"Y":["10001","10001","01010","00100","00100","00100","00100"],
	"Z":["11111","00001","00010","00100","01000","10000","11111"],
	"0":["01110","10011","10101","10101","11001","10001","01110"],
	"1":["00100","01100","00100","00100","00100","00100","01110"],
	"2":["01110","10001","00001","00010","00100","01000","11111"],
	"3":["11110","00001","00001","01110","00001","00001","11110"],
	"4":["00010","00110","01010","10010","11111","00010","00010"],
	"5":["11111","10000","11110","00001","00001","10001","01110"],
	"6":["00110","01000","10000","11110","10001","10001","01110"],
	"7":["11111","00001","00010","00100","01000","01000","01000"],
	"8":["01110","10001","10001","01110","10001","10001","01110"],
	"9":["01110","10001","10001","01111","00001","00010","01100"],
	"_":["00000","00000","00000","00000","00000","00000","11111"],
	".":["00000","00000","00000","00000","00000","01100","01100"],
	",":["00000","00000","00000","00000","01100","00100","01000"],
	"-":["00000","00000","00000","11111","00000","00000","00000"],
	"·":["00000","00000","00000","01100","01100","00000","00000"],
	"'":["00100","00100","01000","00000","00000","00000","00000"],
	" ":["00000","00000","00000","00000","00000","00000","00000"],
}

func text(words: String,at: Vector2i,scale: int,ink: Color,edge: Color):
	for pass_ in 2:
		var x := at.x
		for ch in words:
			var rows: Array = GLYPHS.get(ch,GLYPHS[" "])
			for r in 7:
				for c in 5:
					if rows[r][c]!="1":
						continue
					for sy in scale:
						for sx in scale:
							var p := Vector2i(x+c*scale+sx,at.y+r*scale+sy)
							if pass_==0:
								for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
									if inside(p+d):
										image.set_pixelv(p+d,edge)
							elif inside(p):
								image.set_pixelv(p,ink)
			x += 6*scale
