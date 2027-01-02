extends Control

const Touch = preload("res://touch.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Deeds = preload("res://abilities.gd")
const GOLD := Color("d6ae64")
const PAPER := Color("fff1cc")
const INK := Color("10201efa")
const DARK := Color("0b1414")
const MUTED := Color("bcb599")
const RUST := Color("e8916c")       # something is being lost by it
var edging := 0.0               # a dark edge around words, where there is little behind them

func frame(rect: Rect2,fill: Color,border: Color):
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	draw_style_box(box,rect)

func title(value: String,y: int,font_size:=16,color:=PAPER,x:=0,width:=348):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

# Left-aligned by default; at is the start of the baseline.
func words(value: String,at: Vector2,width: float,font_size:=15,color:=PAPER,align:=HORIZONTAL_ALIGNMENT_LEFT):
	if edging>0:
		draw_string_outline(ThemeDB.fallback_font,at,value,align,width,font_size,4,Color(DARK,minf(1,edging*1.6)))
	draw_string(ThemeDB.fallback_font,at,value,align,width,font_size,color)

func measure(value: String,font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x

# The same, drawn a little smaller if that is what it takes to fit.
func snug(value: String,at: Vector2,width: float,font_size:=14,color:=PAPER):
	while font_size>10 and measure(value,font_size)>width:
		font_size -= 1
	words(value,at,width,font_size,color)

# Wrapped text. Returns how far down it went.
func passage(value: String,at: Vector2,width: float,font_size:=14,color:=PAPER,most:=-1) -> float:
	var font := ThemeDB.fallback_font
	draw_multiline_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,width,font_size,most,color)
	var tall := font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,width,font_size,most).y
	return at.y+tall

# A small heading with a rule running to the right of it.
func caption(value: String,x: float,y: float,width: float,color:=GOLD):
	words(value,Vector2(x,y),width,13,color)
	var from := x+measure(value,13)+10
	if from<x+width:
		draw_line(Vector2(from,y-4),Vector2(x+width,y-4),Color("615638"),1)

func press(rect: Rect2,label: String,hot: bool,live:=true,font_size:=14):
	frame(rect,Color("3b4f3b") if hot and live else Color("203630") if live else DARK,GOLD if live else Color("4d4836"))
	var y := rect.get_center().y+font_size*.36
	words(label,Vector2(rect.position.x,y),rect.size.x,font_size,PAPER if live else Color("8a8570"),HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- pictures

# The icon library (icons/, credited in CREDITS.md). White shapes, tinted
# here, with a dark edge so slate and dusk still read on a dark socket.
const PICTURES := {
	"flax":"garments/shirt","white":"garments/shirt","rust":"garments/shirt","slate":"garments/trousers","oat":"garments/trousers",
	"hide":"garments/boots","surf":"garments/boots","ember":"garments/mantle","fern":"garments/mantle","dusk":"garments/mantle-tails",
	"fine_shirt":"own/shirt-fine","skirt_short":"garments/skirt-short","skirt_long":"own/skirt-long","common_dress":"own/dress","quilted_coat":"garments/coat-quilted",
	"felt_hat":"garments/hat-felt","ankle_wraps":"garments/ankle-wraps",
	"hannas_wraps":"garments/wraps-hide","bishops_pin":"own/pin","nells_coat":"garments/coat-seal","knuckle_gloves":"garments/gloves-claws",
	"leather_chest":"armour/leather-chest","leather_legs":"armour/leather-legs","leather_gloves":"armour/leather-gloves","leather_boots":"armour/leather-boots",
	"mail_chest":"armour/mail-chest","mail_legs":"armour/mail-legs","mail_gloves":"armour/mail-gloves","mail_boots":"armour/mail-boots","mail_coif":"own/coif",
	"plate_chest":"armour/plate-chest","plate_legs":"armour/plate-legs","plate_gloves":"armour/plate-gloves","plate_boots":"armour/plate-boots","plate_helm":"armour/plate-helm",
	"requited_chest":"armour/requited-chest","requited_legs":"armour/plate-legs","requited_boots":"armour/plate-boots","sun_tabard":"own/sun-tabard",
	"tide":"garments/cape-short","crown":"garments/circlet","torch":"tools/torch","hood":"garments/hood",
	"grain":"goods/barley","silk":"goods/silk","hare_pelt":"creatures/rabbit","hound_hide":"materials/hide","shell":"creatures/crab",
	"stoat_fur":"materials/hide","quill":"materials/feather","scute":"materials/shell",
	"chitin":"materials/shell","ichor":"tools/remedy","queens_amber":"materials/crystals",
	"chub":"food/fish","mackerel":"food/fish","flounder":"food/fish","pollock":"food/fish","brook_trout":"food/fish","eel":"creatures/eel","landlocked_salmon":"food/fish","cusk":"creatures/eel","togue":"food/fish","bait":"tools/bucket","lure":"tools/fishing-hook",
	"venison":"food/meat","antler":"creatures/deer","fox_pelt":"creatures/fox","feather":"materials/feather","tusk":"creatures/bristleback",
	"bear_hide":"materials/hide","wolf_pelt":"creatures/wolf","seal_oil":"tools/remedy","toad_gland":"creatures/frog",
	"lynx_pelt":"materials/hide","gulon_pelt":"materials/hide","beetle_horn":"materials/shell","newt_skin":"creatures/eel",
	"wisplight":"materials/pearl","old_claw":"own/claw","marrows_claw":"own/claw-cord","moonstone_amulet":"own/amulet","bandage":"care/bandage",
	"glints":"goods/glints","stone":"own/ember","still":"own/crescent","kindle":"own/kindle","flourish":"own/flourish","sword":"goods/sword","knife":"tools/knife","maul":"tools/hammer","shield":"goods/shield",
	"Fitness":"skills/fitness","Renewal":"skills/renewal","Poise":"skills/poise","Footwork":"skills/footwork","Dodge":"skills/dodge",
	"Aim":"skills/aim","Force":"skills/force","Endurance":"skills/endurance","Vanguard":"skills/vanguard","Flow":"skills/flow","Kindling":"skills/flow",
	"Mending":"skills/mending","Solace":"skills/solace","Watch":"markers/watchtower","Tending":"markers/campfire","Stewardship":"skills/stewardship","Spirit":"hud/spirit",
	"Raising":"care/raise","Houndlore":"creatures/wolf","Pathfinding":"markers/signpost","Challenge":"goods/shield",
	"Traveller":"professions/traveller","Fighter":"professions/fighter","Healer":"professions/healer",
	"class_anchor":"dock/anchor","class_beacon":"own/ring-fire","class_wayfarer":"own/kettle","class_healer":"own/ember-hand",
	"ash_rod":"professions/fishing","willow_rod":"professions/fishing","bread":"food/bread","map":"hud/map","satchel":"hud/satchel","chest":"dock/crate","ledger":"hud/ledger","character":"hud/character","travelers":"hud/online","system":"hud/settings","speak":"hud/speak",
	"abilities":"hud/balance","where":"hud/facing",
	"close":"hud/close","leave":"hud/leave","aid":"care/bandage","root":"herbs/root","lesson":"hud/lesson-time","note":"hud/note",
	# How you feel (emotes.gd, emote_panel.gd).
	"emote_wave":"own/emote-wave","emote_nod":"own/emote-nod","emote_no":"own/emote-no","emote_laugh":"own/emote-laugh","emote_cheer":"own/emote-cheer","emote_sit":"own/emote-sit",
	"emote_bow":"own/emote-bow","emote_shrug":"own/emote-shrug","emote_point":"own/emote-point","emote_weep":"own/emote-weep","emote_clap":"own/emote-clap","emote_dance":"own/emote-dance",
	"share":"care/share","sense":"hud/sense","friend":"hud/letter",
	# What people in Pebblewick are missing (key_items.gd).
	"keys":"hud/key","key coal":"materials/coal","key pear":"food/pear","key net":"tools/fishing-net","key wax":"materials/beeswax","key thimble":"own/thimble",
	"key stool":"lost/stool","key spoon":"lost/spoon","key cup":"lost/mug","key ribbon":"lost/ribbon","key lunch":"lost/bundle","key knuckle":"lost/bone",
	"key whistle":"lost/whistle","key oilcan":"lost/oil-can","key plumb":"own/plumb","key chalk":"own/chalk","key honey":"food/honey","key flag":"markers/flag",
	"key maude":"lost/arrow","key gluepot":"lost/pot","key letter":"hud/letter","key whetstone":"materials/ingot","key bootlace":"tools/rope","key waterskin":"lost/waterskin",
	"key tally":"lost/tally","key weight":"own/weight","key shears":"tools/shears","key shellpurple":"lost/jar","key cord":"lost/knot","key sailcloth":"materials/cloth",
	"key hotcup":"lost/hot-cup",
}
const DRAWN := 96
static var pictures := {}

static func picture(id: String) -> Texture2D:
	if not PICTURES.has(id):  # A dyed garment has the picture of the one it was cut as.
		id = Wardrobe.ITEMS.get(id,{}).get("cut","")
	if not PICTURES.has(id):
		return null
	if not pictures.has(id):
		var source: Texture2D = load("res://icons/"+PICTURES[id]+".svg")
		# The files are 512 pixels across. Keep a small copy of the few in use.
		var image := source.get_image() if source else null
		if image and not image.is_empty():
			image.clear_mipmaps()
			image.resize(DRAWN,DRAWN,Image.INTERPOLATE_LANCZOS)
			image.generate_mipmaps()
			pictures[id] = ImageTexture.create_from_image(image)
		else:
			pictures[id] = source
	return pictures[id]

# False when there is no picture by that name.
func glyph(id: String,center: Vector2,across: float,tint:=PAPER,edge:=true) -> bool:
	var art := picture(id)
	if not art:
		return false
	var spot := Rect2(center-Vector2.ONE*across*.5,Vector2.ONE*across)
	if edge:
		for off in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1.4)]:
			draw_texture_rect(art,Rect2(spot.position+off,spot.size),false,Color(0,0,0,.55*tint.a))
	draw_texture_rect(art,spot,false,tint)
	return true

# Enough light to be seen by, whatever the dye.
static func lit(color: Color) -> Color:
	var glow := color.get_luminance()
	return color.lerp(Color.WHITE,(.34-glow)*.9) if glow<.34 else color

func hue(id: String) -> Color:
	return Color(Wardrobe.ITEMS[id].color)

func icon(id: String,center: Vector2,across:=36.0,fade:=1.0):
	if Wardrobe.ITEMS.has(id):
		var tint := lit(hue(id))
		tint.a = fade
		if Wardrobe.Tools.kit(id)==Wardrobe.Tools.BOW:
			draw_bow(center,across*.8,tint)
		elif not glyph(id,center,across,tint):
			sketch(id,center)
	elif Wardrobe.BAGS.has(id):
		glyph("satchel",center,across,Color(BAG_TINTS[mini(Wardrobe.BAGS.keys().find(id),BAG_TINTS.size()-1)],fade))

# Something from abilities.gd, for a hand or to do.
# shown: another picture of it, such as whatever weapon it is.
func emblem(id: String,center: Vector2,across: float,fade:=1.0,dull:=false,shown:=""):
	var about: Dictionary = Deeds.ALL[Deeds.plain(id)]
	var tint := Color(MUTED if dull else Color(about.tint),fade)
	if about.picture=="bow":
		draw_bow(center,across,tint)
	else:
		glyph(shown if shown else about.picture,center,across,tint)

# The icon library has no bow, so this one is drawn: a limb, its string and an
# arrow across it, leaning as the sword does.
func draw_bow(center: Vector2,across: float,tint: Color):
	var away := Vector2(1,-1).normalized()
	var hub := center-away*across*.30
	var ends := [hub+away.rotated(-1.15)*across*.62,hub+away.rotated(1.15)*across*.62]
	var tail := center-away*across*.52
	var tip := center+away*across*.56
	for pass_ in 2:
		var ink := Color(0,0,0,.55*tint.a) if pass_==0 else tint
		var more := 2.0 if pass_==0 else 0.0
		draw_arc(hub,across*.62,away.angle()-1.15,away.angle()+1.15,20,ink,across*.10+more,true)
		draw_line(ends[0],ends[1],ink,across*.035+more,true)
		draw_line(tail,tip,ink,across*.06+more,true)
		var barb := across*.17
		draw_colored_polygon([tip+away*barb*.6,tip-away*barb*.7+away.orthogonal()*barb*.75,tip-away*barb*.7-away.orthogonal()*barb*.75],ink)

# Two blunt arrows out of Linnet's basket.
func draw_arrows(center: Vector2,across: float,tint: Color):
	var away := Vector2(1,-1).normalized()
	var side := away.orthogonal()
	for pass_ in 2:
		var ink := Color(0,0,0,.55*tint.a) if pass_==0 else tint
		var more := 2.0 if pass_==0 else 0.0
		for k in [-1,1]:
			var middle: Vector2 = center+side*across*.13*k
			var tail: Vector2 = middle-away*across*.5
			var tip: Vector2 = middle+away*across*.44
			draw_line(tail,tip,ink,across*.05+more,true)
			draw_line(tip-away*across*.03,tip+away*across*.07,ink,across*.13+more,true)
			for i in 3:
				var at: Vector2 = tail+away*across*(.03+.08*i)
				for way in [-1,1]:
					draw_line(at,at+(side*way-away).normalized()*across*.12,ink,across*.04+more,true)

# Nor has it an arrow.
func draw_arrow(center: Vector2,across: float,tint: Color):
	var away := Vector2(1,-1).normalized()
	var side := away.orthogonal()
	var tail := center-away*across*.5
	var tip := center+away*across*.5
	var barb := across*.2
	for pass_ in 2:
		var ink := Color(0,0,0,.55*tint.a) if pass_==0 else tint
		var more := 2.0 if pass_==0 else 0.0
		draw_line(tail,tip-away*barb*.5,ink,across*.07+more,true)
		draw_colored_polygon([tip+away*barb*.4,tip-away*barb*.9+side*barb*.7,tip-away*barb*.9-side*barb*.7],ink)
		for i in 3:
			for half in [side,-side]:
				var at := tail+away*across*(.03+i*.09)
				draw_line(at,at+(half-away)*across*.13,ink,across*.05+more,true)

const BAG_TINTS := ["c9a56b","ddd3b4","b07a4b"]

# Drawn by hand, for anything the library has no picture of.
func sketch(id: String, center: Vector2):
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
