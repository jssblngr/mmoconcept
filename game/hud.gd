extends Control

var healer := false          # whether they have an ember
var raises := true           # and whether it could lift anybody
var lender := false          # can call up a light of their own, which takes Spirit (moonlight.gd)
const SPIRIT := Color("55c5cb")
const CHILLED := Color("a3b1bf")
const BURNED := Color("b8aca0")
var adrift := false          # a small light, far from the body the words are about
var corner := Vector2.ZERO   # how far the gauges are moved into it, on a phone (touch.gd)
var notes := Vector2(20,174)  # where the short ones stand, one under another,
var counts := true           # and whether the arrows left are among them (dock.gd has them where there are fingers)
var fight
var hook := ""               # what is on it, while they have a rod in hand (tools.gd loaded)
var tidings := preload("res://tidings.gd").new()   # what is said and what happens, lower left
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

# Each heartbeat of a Healer giving their own Health (0.68, care.gd) is seen on
# the bar it comes from.
var beats := -1
var beat_at := -9000
func throb() -> float:
	var p = fight.player
	if p.giving>0:
		if beats!=p.beats:
			beats = p.beats
			beat_at = Time.get_ticks_msec()
	else:
		beats = -1
	return preload("res://traveler.gd").throb((Time.get_ticks_msec()-beat_at)/1000.0)

func gauge(y: float, title: String, amount: float, maximum: float, color: Color):
	panel(Rect2(20,y,248,29))
	text_at(Vector2(32,y+20),title)
	draw_rect(Rect2(108,y+9,147,11),Color("0e1615"))
	draw_rect(Rect2(108,y+9,147*amount/maximum,11),color)
	draw_rect(Rect2(108,y+9,147*amount/maximum,2),Color(1,1,1,.24))

func _draw():
	if not fight:
		return
	draw_set_transform(corner)
	gauge(20,"Unseen" if fight.unseen else "Invincible" if fight.invincible else "Health",fight.player.health,
		fight.player.vitality,GOLD if fight.invincible else Color("c85342"))
	var beat := throb()
	if beat>.02:
		var bar := Rect2(108,29,147*fight.player.health/fight.player.vitality,11)
		draw_rect(bar,Color(1,.93,.86,.85*beat))
		draw_rect(Rect2(104,25,155,19),Color(1,.32,.22,.9*beat),false,2.0)
	gauge(54,"Balance",fight.player.balance,fight.player.capacity,BURNED if fight.player.low<1 else Color("dfa343"))
	var next: float = fight.player.shot_cost if fight.archery and fight.archery.bow else fight.player.swing_cost
	draw_rect(Rect2(108+147*next/fight.player.capacity,61,2,15),PAPER)
	if healer or lender:
		gauge(88,"Spirit",fight.player.spirit,fight.player.spirit_max,CHILLED if fight.player.cold else SPIRIT)
	if healer and raises:
		draw_rect(Rect2(108+147*fight.care.RAISE_COST/fight.player.spirit_max,95,2,15),PAPER)
	draw_set_transform(Vector2.ZERO)
	if fight.player.exhausted:
		panel(Rect2(notes,Vector2(204,30)))
		text_at(notes+Vector2(12,20),"Recovering balance…",GOLD)
	if fight.archery and fight.archery.bow and counts:
		var left: int = fight.archery.arrows
		panel(Rect2(notes+Vector2(0,36),Vector2(204,30)))
		text_at(notes+Vector2(12,56),"%d arrow%s" % [left,"" if left==1 else "s"] if left else "No arrows left",PAPER if left else GOLD)
	elif hook:
		panel(Rect2(notes+Vector2(0,36),Vector2(204,30)))
		text_at(notes+Vector2(12,56),hook,PAPER)
	if fight.player.health<=0 and not adrift:
		var p := size*.5+Vector2(-148,60)
		panel(Rect2(p,Vector2(296,72)))
		text_at(p+Vector2(24,28),fight.care.RAISING.wait if fight.player.fall==1 else fight.care.RAISING.alone,GOLD)
		text_at(p+Vector2(24,53),"Wait for somebody, or go to ground.")
