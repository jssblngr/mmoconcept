@tool
extends "res://world/prop.gd"

# White threads of the deep Blackspruce, made here (tools/penobay/deep_art.py
# drew what is on them). bark: on the east side of a trunk 0.31 m thick at the
# knee, and over the needles before it. linen: from one trunk to another five
# metres off. curtain: from wall to wall, and the only one that stops anybody.

@export_enum("bark_a","bark_b","bark_c","linen_a","linen_b","curtain") var kind := "bark_a":
	set(value):
		kind = value
		set_up()
## Metres from side to side, and how high: a curtain's only.
@export var width := 26.0:
	set(value):
		width = value
		set_up()
@export var high := 11.0:
	set(value):
		high = value
		set_up()

static var _made := {}
static var _looks := {}

func automatic() -> Array:
	if kind!="curtain":
		return []
	var out := []
	var many := ceili(width/.8)
	for row in 3:
		for i in many+1:
			out.append(Vector3(-width*.5+i*width/many,-.6+row*.6,.55))
	return out

func _ready():
	set_up()
	super()

static func look(sways: float,thin: float) -> ShaderMaterial:
	var key := Vector2(sways,thin)
	if not _looks.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://art/threads.gdshader")
		m.set_shader_parameter("sheet",load("res://art/deep/threads.png"))
		m.set_shader_parameter("sways",sways)
		m.set_shader_parameter("thin",thin)
		_looks[key] = m
	return _looks[key]

func set_up():
	if not is_inside_tree():
		return
	var key := "%s %.1f %.1f" % [kind,width,high] if kind=="curtain" else kind
	if not _made.has(key):
		_made[key] = curtain(width,high) if kind=="curtain" else linen(3 if kind=="linen_a" else 7) if kind.begins_with("linen") else bark("abc".find(kind.right(1)))
	var body: MeshInstance3D = get_node_or_null("Threads")
	if not body:
		body = MeshInstance3D.new()
		body.name = "Threads"
		add_child(body)
	body.mesh = _made[key]
	body.material_override = look(.10,.34) if kind.begins_with("linen") else look(.16,.30) if kind=="curtain" else look(0.0,.36)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# One square of the sheet: which, and where on it.
static func uv(which: int,u: float,v: float) -> Vector2:
	return Vector2((which+clampf(u,.006,.994))*.25,clampf(v,.006,.994))

static func add(st: SurfaceTool,at: Vector3,place: Vector2,loose: float,there: float,out: Vector3):
	st.set_color(Color(loose,there,0))
	st.set_uv(place)
	st.set_normal(out)
	st.add_vertex(at)

static func weave(st: SurfaceTool,from: int,cols: int,rows: int):
	for j in rows:
		for i in cols:
			var a := from+j*(cols+1)+i
			for k in [a,a+1,a+cols+2,a,a+cols+2,a+cols+1]:
				st.add_index(k)

static func bark(which: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40+which
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = [1.15,1.6,.85][which]
	var turned: float = [0.0,.25,-.2][which]
	const COLS := 7
	const ROWS := 3
	for j in ROWS+1:
		var y := top*j/ROWS
		for i in COLS+1:
			var a := lerpf(-1.65,1.65,float(i)/COLS)+turned
			# A trunk is thicker at the foot.
			var r := lerpf(.42,.335,sqrt(float(j)/ROWS))+.015
			var out := Vector3(cos(a),0,sin(a))
			# Thinnest round the sides and at the top.
			var there := (1.0-.55*pow(absf(i*2.0/COLS-1),3))*lerpf(1.35,.72,float(j)/ROWS)
			add(st,out*r+Vector3(0,y-.03,0),uv(0,float(i)/COLS,1.0-.98*j/ROWS),0.0,there,out)
	weave(st,0,COLS,ROWS)
	# Over the needles, out to the east.
	var from := (COLS+1)*(ROWS+1)
	var long: float = [1.5,1.9,1.1][which]
	for j in 5:
		for i in 5:
			var x := .22+long*i/4.0
			var z := (j-2)*.5*(.42+long*.62*i/4.0)
			add(st,Vector3(x,.075-.03*i/4.0,z),uv(1,i/4.0,j/4.0),0.0,1.15-.55*i/4.0,Vector3.UP)
	weave(st,from,4,4)
	return st.commit()

static func linen(seed_: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 10
	const ROWS := 4
	var a := dice.randf_range(1.9,2.6)
	var b := dice.randf_range(1.6,2.4)
	var deep := dice.randf_range(1.1,1.5)
	for j in ROWS+1:
		for i in COLS+1:
			var t := float(i)/COLS
			var d := float(j)/ROWS
			var hang := 4.0*t*(1.0-t)
			var y := lerpf(a,b,t)-hang*.45-d*deep*lerpf(.62,1.0,hang)
			var p := Vector3((t-.5)*5.0,y,sin(t*PI)*.16*sin(t*9.0+seed_)*d)
			add(st,p,uv(2,t,d),hang*d,1.2-.4*d,Vector3.BACK)
	weave(st,0,COLS,ROWS)
	return st.commit()

# Three sheets, one behind the other, each in lengths of about six metres.
static func curtain(wide: float,tall: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := 0
	for layer in 3:
		var many := maxi(1,roundi(wide/(5.0+layer)))
		for k in many:
			var x0 := -wide*.5+wide*k/many-.8
			var x1 := -wide*.5+wide*(k+1)/many+.8
			var flip := dice.randf()<.5
			var deep := dice.randf_range(-.18,.18)
			for j in 7:
				for i in 5:
					var t := i/4.0
					var d := j/6.0
					# Gathered above, and spreading over the ground.
					var mid := (x0+x1)*.5
					var x := lerpf(lerpf(x0,x1,t),mid,.0+.22*sin(d*PI))
					var y := tall*(1.0-d)*(1.0-.22*absf(x)/(wide*.5)*0.0)-.05
					var z := (layer-1)*.55+deep+sin(t*7.0+k*2.1+layer)*.22*d+(.9*pow(d,6)*(layer-.3) if j==6 else 0.0)
					add(st,Vector3(x,y,z),uv(3,1.0-t if flip else t,d),sin(d*PI)*.8,1.35-.3*sin(d*PI)*(layer%2),Vector3.BACK)
			weave(st,from,4,6)
			from += 35
	return st.commit()
