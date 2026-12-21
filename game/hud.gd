extends Control

var healer := false
var shared := false
var fight
const INK := Color("152724ef")
const GOLD := Color("d5b476")
const PAPER := Color("fff1cb")

func panel(rect: Rect2):
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	draw_style_box(style,rect)

func text_at(pos: Vector2, value: String, color:=PAPER):
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)

func gauge(y: float, title: String, amount: float, maximum: float, color: Color):
	panel(Rect2(20,y,248,29))
	text_at(Vector2(32,y+20),title)
	draw_rect(Rect2(108,y+9,147,11),Color("0e1615"))
	draw_rect(Rect2(108,y+9,147*amount/maximum,11),color)
	draw_rect(Rect2(108,y+9,147*amount/maximum,2),Color(1,1,1,.24))

func _draw():
	if not fight:
		return
	gauge(20,"Invincible" if fight.invincible else "Health",fight.player.health,
		fight.player.vitality,GOLD if fight.invincible else Color("c85342"))
	gauge(54,"Balance",fight.player.balance,fight.player.capacity,Color("dfa343"))
	draw_rect(Rect2(108+147*fight.player.swing_cost/fight.player.capacity,61,2,15),PAPER)
	if healer:
		gauge(88,"Spirit",fight.player.spirit,fight.player.spirit_max,Color("55c5cb"))
		draw_rect(Rect2(108+147*fight.care.RAISE_COST/fight.player.spirit_max,95,2,15),PAPER)
	if fight.player.exhausted:
		panel(Rect2(20,174,204,30))
		text_at(Vector2(32,194),"Recovering balance…",GOLD)
	if fight.message_time>0:
		var start: float = (315 if shared else size.y-36)-fight.events.size()*22
		panel(Rect2(20,start,320,22*fight.events.size()+16))
		for i in fight.events.size():
			text_at(Vector2(33,start+22+i*22),fight.events[i])
	if fight.player.health<=0:
		var p := size*.5+Vector2(-148,60)
		panel(Rect2(p,Vector2(296,72)))
		text_at(p+Vector2(24,28),fight.care.RAISING.wait if fight.player.fall==1 else fight.care.RAISING.alone,GOLD)
		text_at(p+Vector2(24,53),"E   ·   Return wounded to the font")
