extends Control

const Wardrobe = preload("res://wardrobe.gd")
const GOLD := Color("d6ae64")
const PAPER := Color("fff1cc")
const INK := Color("10201efa")
const DARK := Color("0b1414")
const MUTED := Color("bcb599")

func frame(rect: Rect2,fill: Color,border: Color):
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	draw_style_box(box,rect)

func title(value: String,y: int,font_size:=16,color:=PAPER,x:=0,width:=348):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

func icon(id: String, center: Vector2):
	var color := Color(Wardrobe.ITEMS[id].color)
	draw_set_transform(center)
	match id:
		"flax","rust","white":
			draw_colored_polygon([Vector2(-18,-5),Vector2(-10,-14),Vector2(10,-14),Vector2(18,-5),Vector2(12,0),Vector2(10,-3),Vector2(10,14),Vector2(-10,14),Vector2(-10,-3),Vector2(-12,0)],color)
			draw_circle(Vector2(0,-14),5,DARK)
			draw_line(Vector2(0,-9),Vector2(0,6),GOLD,2)
		"slate","oat","hide","surf":
			var shoes := id in ["hide","surf"]
			for side in [-1,1]:
				draw_line(Vector2(side*5,-13),Vector2(side*7,14),color,10)
				if shoes:
					draw_line(Vector2(side*7,10),Vector2(side*16,10),color,9)
			draw_line(Vector2(-11,-12),Vector2(11,-12),GOLD,3)
		"ember","tide","fern","dusk":
			var hem := 16 if id!="tide" else 6
			var outline := PackedVector2Array([Vector2(-6,-15),Vector2(-15,-7),Vector2(-18,hem),Vector2(0,hem+3),Vector2(18,hem),Vector2(15,-7),Vector2(6,-15)])
			draw_colored_polygon(outline,color)
			draw_polyline(outline,GOLD,2,true)
			draw_colored_polygon([Vector2(0,-11),Vector2(-7,hem+1),Vector2(7,hem+1)],color.darkened(.54))
			draw_circle(Vector2(0,-9),3,PAPER)
		"grain":
			draw_line(Vector2(-7,15),Vector2(6,-15),GOLD,2)
			for i in 7:
				draw_circle(Vector2(-8+i*2+8*(i%2),9-i*4),4,color)
		"silk":
			for i in 5:
				draw_arc(Vector2(i*2-4,i-2),12,0,TAU,22,color,1.5,true)
		"crown":
			draw_arc(Vector2(0,-5),16,0,PI,20,GOLD,4,true)
			for side in [-1,1]:
				draw_line(Vector2(16*side,-4),Vector2(19*side,-16),Color("df5726"),5,true)
		"torch":
			draw_line(Vector2(-7,16),Vector2(2,-3),Color("8a6040"),4,true)
			draw_line(Vector2(1,-1),Vector2(5,-9),Color("3a2c22"),9,true)
			draw_colored_polygon([Vector2(-1,-6),Vector2(-1,-12),Vector2(4,-15),Vector2(7,-21),Vector2(11,-14),Vector2(12,-8),Vector2(8,-4),Vector2(3,-3)],Color("e8602a"))
			draw_colored_polygon([Vector2(2,-6),Vector2(3,-10),Vector2(7,-15),Vector2(9,-9),Vector2(7,-5)],color.lightened(.35))
		"hare_pelt","hound_hide":
			var outline := PackedVector2Array([Vector2(-6,-14),Vector2(6,-14),Vector2(14,-10),Vector2(10,-4),Vector2(10,5),Vector2(15,12),Vector2(8,15),Vector2(3,11),Vector2(-3,11),Vector2(-8,15),Vector2(-15,12),Vector2(-10,5),Vector2(-10,-4),Vector2(-14,-10),Vector2(-6,-14)])
			draw_colored_polygon(outline,color)
			draw_polyline(outline,color.lightened(.48),1.4,true)
			if id=="hare_pelt":
				draw_circle(Vector2(0,8),4,PAPER)
				for side in [-1,1]:
					draw_line(Vector2(4*side,-8),Vector2(6*side,-17),color,4,true)
			else:
				for i in 4:
					draw_line(Vector2(-3,-9+5*i),Vector2(3,-6+5*i),GOLD,1.8,true)
		"shell":
			draw_circle(Vector2.ZERO,14,color)
			for side in [-1,1]:
				for i in 3:
					draw_line(Vector2(10*side,-7+i*6),Vector2(17*side,-11+i*8),PAPER,2,true)
				draw_arc(Vector2(2*side,3),10,PI,TAU,16,PAPER,1.4,true)
			draw_line(Vector2(-8,6),Vector2(8,6),color.darkened(.4),2)
		"stoat_fur":
			for i in 14:
				var at := Vector2(-8+1.3*i,11-i*1.8)
				draw_circle(at,6.0-i*.2,PAPER if i<4 else color)
				draw_circle(at+Vector2(-2,-2),2,color.lightened(.35))
		"quill":
			draw_colored_polygon([Vector2(-6,9),Vector2(-5,-4),Vector2(2,-12),Vector2(13,-16),Vector2(10,-5),Vector2(6,-3),Vector2(9,-3),Vector2(4,4)],color)
			draw_line(Vector2(-12,16),Vector2(10,-12),PAPER,2,true)
		"scute":
			var outline := PackedVector2Array([Vector2(-15,-9),Vector2(0,-15),Vector2(15,-9),Vector2(12,7),Vector2(0,16),Vector2(-12,7),Vector2(-15,-9)])
			draw_colored_polygon(outline,color)
			draw_polyline(outline,color.lightened(.42),2,true)
			draw_polyline([Vector2(-12,-7),Vector2(0,1),Vector2(12,-7)],color.darkened(.42),2,true)
			draw_line(Vector2(0,0),Vector2(0,14),color.darkened(.42),2,true)
		_:
			# Future trade goods stay visible until their art is ready.
			draw_circle(Vector2.ZERO,11,color)
			draw_arc(Vector2.ZERO,12,0,TAU,24,GOLD,2,true)
	draw_set_transform(Vector2.ZERO)
